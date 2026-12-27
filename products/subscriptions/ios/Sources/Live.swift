import OJBTokens
import Supabase
import SwiftUI

/// One question to the database.
struct Query {
  /// What it is called in an error.
  let name: String
  /// The same question has the same key.
  let key: String
  let fetch: () async throws -> Data

  init(_ name: String, function: String, _ parameters: some Encodable & Sendable) {
    self.name = name
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let written = (try? encoder.encode(parameters)).map { String(decoding: $0, as: UTF8.self) }
    key = "\(function) \(written ?? "")"
    fetch = { try await supabase.rpc(function, params: parameters).execute().body }
  }

  init(view: String, columns: String, order: String) {
    name = view
    key = "\(view) \(columns)"
    fetch = {
      try await supabase.from(view).select(columns).order(order).execute().body
    }
  }
}

/// Data on screen, read again whenever one of the tables behind it changes.
@Observable
final class Live<Value: Sendable> {
  /// Stays when a later read fails.
  private(set) var value: Value?
  /// When `value` came from the database.
  private(set) var date: Date?
  private(set) var error: String?
  private(set) var liveError: String?

  @ObservationIgnored private var keys: [String] = []
  @ObservationIgnored private var update: (() async -> Void)?

  func refresh() async {
    await update?()
  }

  /// Runs until the calling task is cancelled. A view cannot be watched, so
  /// `tables` are the ones behind the views that are read.
  func follow(
    _ tables: [String], _ queries: [Query],
    decode: @escaping @Sendable ([Data]) throws -> Value
  ) async {
    error = nil
    if keys != queries.map(\.key) {
      keys = queries.map(\.key)
      // An answer in an older form cannot be read, and is then not used.
      if let kept = try? await kept(keys, decode), !Task.isCancelled {
        (value, date) = kept
      }
    }
    let update = {
      do {
        let next = try await self.read(queries, decode)
        if !Task.isCancelled { (self.value, self.date, self.error) = (next, .now, nil) }
      } catch {
        if !Task.isCancelled { self.error = String(describing: error) }
      }
    }
    self.update = update

    // Holds one waiting read at most, so a burst of changes is one read.
    let (stale, continuation) = AsyncStream.makeStream(
      of: Void.self, bufferingPolicy: .bufferingNewest(1))
    continuation.yield()

    let (changed, change) = AsyncStream.makeStream(
      of: Void.self, bufferingPolicy: .bufferingNewest(1))

    // A name of its own, because removing the last one takes a round trip.
    let channel = await supabase.channel(UUID().uuidString) {
      // Without it the channel counts as subscribed before changes are delivered.
      $0.postgresChanges.waitsForSubscription = true
    }
    var changes: [AsyncStream<PostgresChange>] = []
    for table in tables {
      changes.append(await channel.postgresChanges(table: table))
    }
    let statuses = await channel.statusChanges()

    await withTaskGroup { group in
      for changes in changes {
        group.addTask {
          for await _ in changes { change.yield() }
        }
      }
      group.addTask {
        // An import changes one row at a time. The first change is read at once,
        // and those that follow are read together.
        for await _ in changed {
          continuation.yield()
          try? await Task.sleep(for: .seconds(10))
        }
      }
      group.addTask { await self.report(statuses, to: continuation) }
      group.addTask {
        // A failure also arrives as a status, which is where it is shown.
        try? await channel.subscribe()
      }
      for await _ in stale { await update() }
    }
    await supabase.removeChannel(channel)
  }

  private func read(
    _ queries: [Query], _ decode: @escaping @Sendable ([Data]) throws -> Value
  ) async throws -> Value {
    var bodies: [Data] = []
    for query in queries {
      do {
        bodies.append(try await query.fetch())
      } catch {
        // Names what was read, which the error itself does not.
        throw ReadFailure(description: describe("Read \(query.name)", error))
      }
    }
    do {
      let next = try await decoded(bodies, decode)
      // Nothing is kept for someone who has signed out in the meantime.
      if !Task.isCancelled { await keep(bodies, for: queries.map(\.key)) }
      return next
    } catch {
      throw ReadFailure(description: describe("Read \(queries[0].name)", error))
    }
  }
}

extension JSONDecoder {
  /// Reads a moment as the database writes it.
  nonisolated static var database: JSONDecoder {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .custom {
      let text = try $0.singleValueContainer().decode(String.self)
      // Postgres leaves the fraction out when there is none.
      return try (try? Date(text, strategy: .iso8601.time(includingFractionalSeconds: true)))
        ?? Date(text, strategy: .iso8601)
    }
    return decoder
  }
}

extension Live where Value: Decodable {
  func follow(_ tables: [String], _ query: Query) async {
    await follow(tables, [query]) { try JSONDecoder().decode(Value.self, from: $0[0]) }
  }
}

// Away from the main thread, because a list can be thousands of rows.
@concurrent nonisolated private func decoded<Value: Sendable>(
  _ bodies: [Data], _ decode: @Sendable ([Data]) throws -> Value
) async throws -> Value {
  try decode(bodies)
}

@concurrent nonisolated private func kept<Value: Sendable>(
  _ keys: [String], _ decode: @Sendable ([Data]) throws -> Value
) async throws -> (Value, Date)? {
  let answers = keys.compactMap(Cache.answer)
  guard answers.count == keys.count, let oldest = answers.map(\.date).min() else { return nil }
  return (try decode(answers.map(\.body)), oldest)
}

@concurrent nonisolated private func keep(_ bodies: [Data], for keys: [String]) async {
  for (body, key) in zip(bodies, keys) { Cache.keep(body, for: key) }
}

extension Live {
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
}

nonisolated struct ReadFailure: Error, CustomStringConvertible {
  let description: String
}

/// What has been read, or its shape until then.
struct Fetched<Value: Sendable, Content: View, Placeholder: View>: View {
  let live: Live<Value>
  let noun: String
  let saysConnection: Bool
  let content: (Value) -> Content
  let placeholder: Placeholder

  /// - Parameters:
  ///   - noun: What is being fetched, in the plural.
  ///   - saysConnection: Whether it says that live updates are lost. There is one
  ///     connection, so a page says it once.
  init(
    _ live: Live<Value>, _ noun: String, saysConnection: Bool = true,
    @ViewBuilder content: @escaping (Value) -> Content,
    @ViewBuilder placeholder: () -> Placeholder
  ) {
    self.live = live
    self.noun = noun
    self.saysConnection = saysConnection
    self.content = content
    self.placeholder = placeholder()
  }

  var body: some View {
    if saysConnection, let error = live.liveError {
      Text(error)
    }
    if let error = live.error {
      Text(error)
      if let date = live.date {
        // What is on screen may be old, so it says how old.
        Text("Fetched \(date.formatted(date: .abbreviated, time: .shortened))")
          .foregroundStyle(Color("fg-muted", bundle: .tokens))
      }
    }
    if let value = live.value {
      content(value)
    } else if live.error == nil {
      placeholder
        .redacted(reason: .placeholder)
        .accessibilityElement()
        .accessibilityLabel("Fetched 0 \(noun)")
    }
  }
}
