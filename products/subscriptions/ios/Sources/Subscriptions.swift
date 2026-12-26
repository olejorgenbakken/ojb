import OJBTokens
@_spi(Experimental) import Supabase
import SwiftUI

/// The subscriptions of the signed-in user, fetched again when the database changes.
@Observable
final class LiveSubscriptions {
  enum Result {
    case fetching
    case failed(String)
    case fetched(SubscriptionTotalsNok, [SubscriptionsNok])
  }

  private(set) var result = Result.fetching
  private(set) var liveError: String?

  /// Runs until the calling task is cancelled.
  func follow() async {
    // Holds one waiting fetch at most, so a burst of changes is one fetch.
    let (stale, continuation) = AsyncStream.makeStream(
      of: Void.self, bufferingPolicy: .bufferingNewest(1))
    continuation.yield()

    let channel = await supabase.channel("subscriptions") {
      // Without it the channel counts as subscribed before changes are delivered.
      $0.postgresChanges.waitsForSubscription = true
    }
    // The views cannot be watched, so these are the tables behind them.
    let changes = [
      await channel.postgresChanges(table: "subscriptions"),
      await channel.postgresChanges(table: "exchange_rates"),
    ]
    let statuses = await channel.statusChanges()

    await withTaskGroup { group in
      for changes in changes {
        group.addTask {
          for await _ in changes { continuation.yield() }
        }
      }
      group.addTask { await self.report(statuses, to: continuation) }
      group.addTask {
        // A failure also arrives as a status, which is where it is shown.
        try? await channel.subscribe()
      }
      for await _ in stale {
        let fetched = await fetch()
        if !Task.isCancelled { result = fetched }
      }
    }
    result = .fetching
    liveError = nil
    await supabase.removeChannel(channel)
  }

  private func report(
    _ statuses: AsyncStream<RealtimeChannelStatus>, to stale: AsyncStream<Void>.Continuation
  ) async {
    for await status in statuses {
      if status.isSubscribed {
        liveError = nil
        // Changes made while disconnected are never sent.
        stale.yield()
      } else if let error = status.error {
        liveError = describe("Live updates", error)
      }
    }
  }

  private func fetch() async -> Result {
    async let totals = supabase.from(SubscriptionTotalsNok.self).select().execute().value
    async let list = supabase.from(SubscriptionsNok.self).select()
      // The same rows the totals view counts.
      .where { $0.status.in(["active", "trial"]) }
      .order { $0.service.asc() }
      .execute().value

    do {
      guard let totals = try await totals.first else {
        return .failed("Read subscription_totals_nok failed: 0 rows (no code)")
      }
      do {
        return .fetched(totals, try await list)
      } catch {
        return .failed(describe("Read subscriptions_nok", error))
      }
    } catch {
      return .failed(describe("Read subscription_totals_nok", error))
    }
  }
}

struct FetchedSubscriptions: View {
  let subscriptions: LiveSubscriptions

  var body: some View {
    if let error = subscriptions.liveError {
      Text(error)
    }
    switch subscriptions.result {
    case .fetching:
      Text("Fetched 0 subscriptions")
    case .failed(let error):
      Text(error)
    case .fetched(let totals, let list):
      SubscriptionList(totals: totals, list: list)
    }
  }
}

struct SubscriptionList: View {
  let totals: SubscriptionTotalsNok
  let list: [SubscriptionsNok]

  var body: some View {
    if list.isEmpty {
      Text("No subscriptions")
    } else {
      Section {
        ForEach(list, id: \.id) { subscription in
          SubscriptionRow(subscription: subscription)
        }
      }
      Section {
        LabeledContent("Total per month", value: kroner(totals.monthlyPriceNok ?? 0))
        LabeledContent("Total per year", value: kroner(totals.yearlyPriceNok ?? 0))
      } footer: {
        VStack(alignment: .leading) {
          if totals.incompleteCount > 0 {
            Text(
              "\(totals.incompleteCount) of \(totals.subscriptionCount) not in the total: price, currency, rate or billing period missing"
            )
          }
          if let day = totals.rateQuotedOn?.date() {
            Text("Exchange rate from \(dayAndMonth(day))")
          }
        }
        .step(.sm)
      }
    }
  }
}

private struct SubscriptionRow: View {
  let subscription: SubscriptionsNok

  @Environment(\.dynamicTypeSize) private var size

  var body: some View {
    // Not `LabeledContent`: it moves the price below a label that wraps, and the
    // prices then no longer line up.
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    layout {
      VStack(alignment: .leading) {
        Text(subscription.service).step(.base, emphasis: true)
        Text(details).step(.sm)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Text(subscription.priceNok.map(kroner) ?? "Unknown")
    }
    .accessibilityElement(children: .combine)
  }

  private var details: String {
    [
      subscription.plan,
      "billed \(billed)",
      subscription.renewalDate?.date().map { "renews \(dayAndMonth($0))" },
    ]
    .compactMap(\.self)
    .joined(separator: ", ")
  }

  private var billed: String {
    switch subscription.billingPeriod {
    case "one_time": "once"
    case let period: period ?? "unknown"
    }
  }
}

private func kroner(_ amount: Decimal) -> String {
  amount.formatted(
    .currency(code: "NOK").precision(.fractionLength(0)).locale(Locale(identifier: "nb_NO"))
  )
}

private func dayAndMonth(_ day: Date) -> String {
  day.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "en_GB")))
}
