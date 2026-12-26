import OJBTokens
import Supabase
import SwiftUI

/// Data on screen, read again whenever one of the tables behind it changes.
@Observable
final class Live<Value> {
  /// Stays when a later read fails.
  private(set) var value: Value?
  private(set) var error: String?
  private(set) var liveError: String?

  /// Runs until the calling task is cancelled. A view cannot be watched, so
  /// `tables` are the ones behind the views that are read.
  func follow(_ tables: [String], read: () async throws -> Value) async {
    error = nil
    // Holds one waiting read at most, so a burst of changes is one read.
    let (stale, continuation) = AsyncStream.makeStream(
      of: Void.self, bufferingPolicy: .bufferingNewest(1))
    continuation.yield()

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
          for await _ in changes { continuation.yield() }
        }
      }
      group.addTask { await self.report(statuses, to: continuation) }
      group.addTask {
        // A failure also arrives as a status, which is where it is shown.
        try? await channel.subscribe()
      }
      for await _ in stale {
        do {
          let next = try await read()
          if !Task.isCancelled { (value, error) = (next, nil) }
        } catch {
          if !Task.isCancelled { self.error = String(describing: error) }
        }
      }
    }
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
}

struct ReadFailure: Error, CustomStringConvertible {
  let description: String
}

/// Names the view in the error, which the error itself does not.
func read<Rows>(_ view: String, _ request: () async throws -> Rows) async throws -> Rows {
  do {
    return try await request()
  } catch {
    throw ReadFailure(description: describe("Read \(view)", error))
  }
}

struct Fetched<Value, Content: View>: View {
  let live: Live<Value>
  let noun: String
  let content: (Value) -> Content

  /// - Parameter noun: What is being fetched, in the plural.
  init(_ live: Live<Value>, _ noun: String, @ViewBuilder content: @escaping (Value) -> Content) {
    self.live = live
    self.noun = noun
    self.content = content
  }

  var body: some View {
    if let error = live.liveError {
      Text(error)
    }
    if let error = live.error {
      Text(error)
    }
    if let value = live.value {
      content(value)
    } else if live.error == nil {
      Text("Fetched 0 \(noun)")
    }
  }
}
