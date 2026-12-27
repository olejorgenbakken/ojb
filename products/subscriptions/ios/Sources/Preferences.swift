import Supabase
import SwiftUI

/// What he has chosen, the same on every device.
nonisolated struct Choices: Codable, Equatable {
  var hiddenSections: [String] = []
  var showsDetails = true
  var fetchesDetails = true
  /// The kinds of news not to be notified of, by the start of their id.
  var muted: [String] = []
  /// No hour is no summary.
  var summaryHour: Int? = 18

  enum CodingKeys: String, CodingKey, CaseIterable {
    case muted
    case hiddenSections = "hidden_sections"
    case showsDetails = "shows_details"
    case fetchesDetails = "fetches_details"
    case summaryHour = "summary_hour"
  }
}

/// Follows the choices for as long as someone is signed in, also without a
/// window.
@Observable
final class Preferences {
  static let shared = Preferences()

  private var live = Live<[Choices]>()
  /// What was just chosen is shown at once, and until it has been read back.
  private var chosen: Choices?
  private var saveError: String?
  @ObservationIgnored private var saving = 0
  @ObservationIgnored private var last: Task<Void, Never>?
  @ObservationIgnored private var following: Task<Void, Never>?

  /// The same as in the database, for as long as nothing has been chosen.
  var value: Choices { chosen ?? live.value?.first ?? Choices() }

  /// Whether `value` is his, and not what holds until it is read.
  var isRead: Bool { live.value != nil }

  var error: String? { saveError ?? live.error ?? live.liveError }

  func start() {
    Task {
      for await change in supabase.auth.events() {
        switch change.status {
        case .loading: continue
        case .signedIn:
          if following == nil { following = Task { [live] in await follow(live) } }
        case .signedOut:
          following?.cancel()
          following = nil
          (live, chosen, saveError) = (Live(), nil, nil)
        }
      }
    }
  }

  private func follow(_ live: Live<[Choices]>) async {
    let columns = Choices.CodingKeys.allCases.map(\.rawValue).joined(separator: ", ")
    await live.follow(
      ["settings"], Query(view: "settings", columns: columns, order: "summary_hour"))
  }

  func save<Value: Encodable & Sendable>(
    _ path: WritableKeyPath<Choices, Value>, _ column: Choices.CodingKeys, _ choice: Value
  ) {
    var next = value
    next[keyPath: path] = choice
    chosen = next
    saving += 1
    // In the order they were chosen.
    last = Task { [last] in
      await last?.value
      await write([column.rawValue: choice])
    }
  }

  private func write(_ change: [String: some Encodable & Sendable]) async {
    do {
      try await supabase.from("settings").upsert(change).execute()
      saveError = nil
    } catch {
      saveError = describe("Save settings", error)
    }
    await live.refresh()
    saving -= 1
    if saving == 0 { chosen = nil }
  }
}
