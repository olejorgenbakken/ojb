import Foundation

/// What the strength training is for. One at a time decides how heavy, how many and how often.
///
/// Muscular endurance is not here: the ACSM position stand of 2026 (10.1249/mss.0000000000003897)
/// found too few comparisons to say how it is best trained.
nonisolated enum Goal: String, Codable, CaseIterable, Sendable {
  case size, strength, power
}

/// The goal that is chosen, and what comes on top of it.
nonisolated struct Aim: Codable, Hashable, Sendable {
  var goal = Goal.size
  /// Flexibility and mobility, at the end of every session.
  var stretches = false
  /// The longest a session may be, once it has been chosen.
  var minutes: Int?
  /// The plans as they were when the length was accepted. Nothing means that all of it fits.
  var fitted: [Plan]?
  var since = Date.distantPast
}

/// How one exercise is done. Nothing means that it is done for size.
nonisolated enum Way: String, Codable, Sendable {
  /// Three to five repetitions with two left, which is a little over 80 % of what can be lifted once.
  case heavy
  /// Half of what can be lifted once, as fast as it goes, and never near failure.
  case fast
  /// Held still. The repetitions are seconds.
  case stretch
}

/// What a plan comes to in a week, to compare one with another before choosing.
nonisolated struct Outlook: Sendable {
  var sessions: [Workout]
  /// The longest, since that is the one there has to be room for.
  var minutes: Int { sessions.map(\.minutes).max() ?? 0 }
  var entries: [Workout.Entry] { sessions.flatMap(\.entries) }

  /// Hard sets, where one that only helps counts half.
  func sets(of group: Set<String>) -> Double {
    entries.reduce(0) { $0 + Double($1.sets) * $1.lift.share(of: group) }
  }
  /// The exercises done in one way, each once, and how many days a week.
  func lifts(_ way: Way) -> [(entry: Workout.Entry, days: Int)] {
    var seen: Set<String> = []
    let all = entries.filter { $0.lift.way == way }
    return all.filter { seen.insert($0.lift.id).inserted }.map { entry in
      (entry, all.count { $0.lift.id == entry.lift.id })
    }
  }
}

nonisolated extension Log {
  var aim: Aim { chosen ?? Aim() }
  var plans: [Plan] { aim.fitted ?? Program.plans(for: aim) }

  /// What a week would be with another goal, with the weights it would start at.
  func outlook(_ aim: Aim, in library: [String: Exercise], now: Date) -> Outlook {
    let log = settled(aim)
    return Outlook(sessions: log.plans.indices.map { log.session($0, in: library, now: now) })
  }
  /// The sets the plans give a group in a week, before pain and easy weeks take any away.
  func planned(_ group: Set<String>, in library: [String: Exercise]) -> Double {
    plans.indices.flatMap(parts).reduce(0) { sum, part in
      sum + (library[part.id].map { Lift($0, part.way).share(of: group) } ?? 0) * Double(part.sets)
    }
  }
}

nonisolated extension Exercise {
  /// Whether it is one to choose for a goal.
  func suits(_ goal: Goal) -> Bool {
    switch goal {
    case .size: kind == .strength && isHeld != true
    case .strength:
      kind == .strength && isHeld != true && joints == "compound"
        && !["body", "band", "suspension"].contains(load)
    case .power: kind == .power || ["olympic", "jump", "throw"].contains(movement)
    }
  }
  /// Stretching, and strength through the whole range with a load, which gives about as much
  /// (10.1007/s40279-022-01804-x).
  var stretches: Bool { kind == .stretch || kind == .mobility || length == .long }
}
