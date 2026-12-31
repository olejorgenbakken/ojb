import Foundation

/// How a session is done, whatever is in it. The plan, its sets and its weights stay the same.
nonisolated struct Options: Codable, Hashable, Sendable {
  /// How long to rest after a set, against what the exercise needs.
  enum Rest: String, Codable, CaseIterable, Sendable {
    case shorter, planned, longer
  }
  var rest = Rest.planned
  var warmsUp = true
  /// When it was chosen. The newest counts on both devices.
  var since = Date.distantPast

  func rest(after lift: Lift) -> TimeInterval {
    // Between two stretches is only the time it takes to turn around.
    guard lift.way != .stretch else { return lift.rest }
    switch rest {
    // Muscles may grow a little more with over a minute (10.3389/fspor.2024.1429789). The rest is
    // judgement.
    case .shorter: return max(lift.isCompound || lift.way != nil ? 90 : 60, lift.rest * 2 / 3)
    case .planned: return lift.rest
    case .longer: return lift.rest * 4 / 3
    }
  }
}

nonisolated extension Log {
  /// Counts from now on, also for the rests and the exercises that are left in a session that is on.
  mutating func choose(_ new: Options, at now: Date) {
    var new = new
    // The clock of the other device may be ahead, and this is still the newest.
    new.since = max(now, (options?.since ?? .distantPast).addingTimeInterval(0.001))
    options = new
    active?.follow(new, at: now)
  }
}
nonisolated extension Workout {
  mutating func follow(_ new: Options, at now: Date) {
    let old = options ?? Options()
    (options, changed) = (new, now)
    guard new.warmsUp != old.warmsUp else { return }
    let all = rewarmed
    for index in entries.indices where entries[index].done.isEmpty {
      entries[index].start.warmups = all.entries[index].start.warmups
    }
  }
}
