import OJBTokens
@_spi(Experimental) import Supabase
import SwiftUI

struct SubscriptionsPage: View {
  @State private var live = Live<(totals: SubscriptionTotalsNok, list: [SubscriptionsNok])>()

  var body: some View {
    Page("Subscriptions") {
      Fetched(live, "subscriptions") { SubscriptionList(totals: $0.totals, list: $0.list) }
    }
    .task {
      await live.follow(["subscriptions", "exchange_rates"]) {
        async let totals = read("subscription_totals_nok") {
          try await supabase.from(SubscriptionTotalsNok.self).select().execute().value
        }
        async let list = read("subscriptions_nok") {
          try await supabase.from(SubscriptionsNok.self).select()
            // The same rows the totals view counts.
            .where { $0.status.in(["active", "trial"]) }
            .order { $0.service.asc() }
            .execute().value
        }
        guard let first = try await totals.first else {
          throw ReadFailure(description: "Read subscription_totals_nok failed: 0 rows (no code)")
        }
        return (first, try await list)
      }
    }
  }
}

private struct SubscriptionList: View {
  let totals: SubscriptionTotalsNok
  let list: [SubscriptionsNok]

  var body: some View {
    if list.isEmpty {
      Text("No subscriptions")
    } else {
      Section {
        ForEach(list, id: \.id) {
          Row(
            title: $0.service, details: $0.details,
            amount: $0.priceNok.map(kroner) ?? "Unknown")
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

extension SubscriptionsNok {
  fileprivate var details: String {
    [
      plan,
      "billed \(billed)",
      renewalDate?.date().map { day in "renews \(dayAndMonth(day))" },
    ]
    .compactMap(\.self)
    .joined(separator: ", ")
  }

  private var billed: String {
    switch billingPeriod {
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

nonisolated private func dayAndMonth(_ day: Date) -> String {
  day.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "en_GB")))
}
