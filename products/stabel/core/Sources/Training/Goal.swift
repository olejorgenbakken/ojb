import Foundation

/// What the strength training is for. One at a time decides how heavy, how many and how often.
///
/// Muscular endurance is not here: the ACSM position stand of 2026 (10.1249/mss.0000000000003897)
/// found too few comparisons to say how it is best trained.
nonisolated enum Goal: String, Codable, CaseIterable, Sendable {
  case size, strength, power
}

/// A muscle that can come before the others. These are the ones the plans train and count.
nonisolated enum Area: String, Codable, CaseIterable, Sendable {
  case chest
  case shoulders = "deltoids"
  case biceps, triceps
  case back = "upper-back"
  case abs
  case quads = "quadriceps"
  case hamstrings = "hamstring"
  case glutes = "gluteal"
  case calves

  static let legs: Set<Area> = [.quads, .hamstrings, .glutes, .calves]
}

/// The goal that is chosen, and what comes on top of it.
nonisolated struct Aim: Codable, Hashable, Sendable {
  var goal = Goal.size
  /// Flexibility and mobility, at the end of every session.
  var stretches = false
  /// Standing on one leg at the end of every session, once it has been chosen.
  var balance: Bool?
  /// What comes first. Nothing means that it has not been chosen, and then it is chest and arms.
  var focus: Set<Area>?
  /// The longest a session may be, once it has been chosen.
  var minutes: Int?
  /// How many sessions there are in a week, once that has been chosen.
  var days: Int?
  /// What the exercises should be without, and why is nobody's business.
  var without: Set<Without>?
  /// Exercises by their ID that are always in the plan, and that never are.
  var always: Set<String>?
  var never: Set<String>?
  /// The plans as they were when they were accepted. Nothing means the usual ones from before they
  /// were always stored, which are in `Program.before`.
  var fitted: [Plan]?
  var since = Date.distantPast

  /// What the usual week is made for.
  static let usual: Set<Area> = [.chest, .biceps, .triceps]
  var areas: Set<Area> { focus ?? Self.usual }
  var plans: [Plan] { fitted ?? Program.before(for: self) }
  /// Whether the same was asked for, whatever plans came of it.
  func asks(_ other: Aim) -> Bool {
    goal == other.goal && stretches == other.stretches && areas == other.areas
      && (minutes ?? Fit.usual) == (other.minutes ?? Fit.usual)
      && (balance ?? false) == (other.balance ?? false)
      && (days ?? Program.usual) == (other.days ?? Program.usual)
      && (without ?? []) == (other.without ?? []) && (always ?? []) == (other.always ?? [])
      && (never ?? []) == (other.never ?? [])
  }
  /// Whether anything was said about which exercises there are.
  var isPicky: Bool {
    !(without ?? []).isEmpty || !(always ?? []).isEmpty || !(never ?? []).isEmpty
  }
  /// Whether an exercise may be in the plan. One that is asked for by name always may.
  func allows(_ exercise: Exercise) -> Bool {
    if always?.contains(exercise.id) == true { return true }
    return never?.contains(exercise.id) != true
      && !(without ?? []).contains { $0.covers(exercise) }
  }
}

/// A kind of exercise to leave out. It says what the exercise is, and never what a body can do.
nonisolated enum Without: String, Codable, CaseIterable, Sendable {
  case overhead, squats, back, hanging, oneLeg, jumping

  func covers(_ exercise: Exercise) -> Bool {
    let movement = exercise.movement ?? ""
    // Stretches are chosen by themselves.
    guard exercise.kind == .strength || exercise.kind == .power else { return false }
    return switch self {
    case .overhead: ["overhead-press", "olympic"].contains(movement)
    // The front squat with a clean grip is among the olympic lifts.
    case .squats: ["squat", "lunge", "olympic"].contains(movement)
    case .back:
      exercise.back == 2 || exercise.load == "barbell" && ["squat", "lunge"].contains(movement)
    case .hanging: exercise.needs.contains("pull-up-bar")
    case .oneLeg: exercise.oneSided == true && ["squat", "lunge", "hinge"].contains(movement)
    case .jumping: movement == "jump"
    }
  }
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
  /// With the warm-up there is once the weights have grown, so it stays true.
  var minutes: Int { sessions.map(\.grown.minutes).max() ?? 0 }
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

/// What a choice comes to, before it is followed.
nonisolated struct Proposal: Sendable {
  var choice: Aim, aim: Aim
  /// There is nothing to gain from making the plan again.
  var isFitted: Bool
  var new: Outlook, now: Outlook, changes: [Fitting]
  /// What was chosen and gets no more for it.
  var unmoved: [Area]
  /// What gets no set at all, since every exercise for it is left out.
  var untrained: [Area] = []
}

nonisolated extension Log {
  var aim: Aim { chosen ?? (isNew ? Self.first : Aim()) }
  private static let first = Aim(fitted: Program.plans(for: Aim()))
  /// The goal to join with another device. Someone who has trained without choosing one follows the
  /// week they began with, and it wins over the one an empty device assumes.
  var followed: Aim? {
    if let chosen { return chosen }
    guard !isNew else { return nil }
    // Before any goal that somebody chose, and after what `keepPlan` stores.
    return Aim(fitted: Program.before(for: Aim()), since: Date(timeIntervalSince1970: 0))
  }
  /// The first session is about to begin, so the plan it is from is the one to keep.
  mutating func keepPlan() {
    if isNew { chosen = aim }
  }
  /// Nothing is chosen and nothing is trained, so the goal is only what the app assumes.
  var isNew: Bool { chosen == nil && workouts.isEmpty && active == nil }
  /// How many repetitions were left has not been answered yet, so what it asks has to be said.
  var hasNeverAnswered: Bool {
    (workouts + [active].compactMap(\.self)).flatMap(\.entries)
      .allSatisfy { $0.working.isEmpty || !$0.lift.isHard }
  }
  var plans: [Plan] { aim.plans }

  /// Days since the last session, when they are at least twice as many as the plan has between two,
  /// and five or more. That limit is our own judgement.
  func daysAway(at now: Date, _ calendar: Calendar = .current) -> Int? {
    guard active == nil, let last = workouts.last?.began,
      let days = calendar.dateComponents(
        [.day], from: calendar.startOfDay(for: last), to: calendar.startOfDay(for: now)
      ).day
    else { return nil }
    return days >= max(5, (14 + plans.count - 1) / max(1, plans.count)) ? days : nil
  }
  /// Fewer sessions than the plan has, when that is what was done in each of the last four weeks. A
  /// week with none is a break, and says nothing about how many there is time for.
  func fewer(at now: Date) -> Int? {
    let days = aim.days ?? Program.usual
    guard chosen != nil, aim.since <= now - 28 * Self.day else { return nil }
    let done = lastWeeks(at: now).map(\.count)
    guard let most = done.max(), let least = done.min(), least > 0, most < days else { return nil }
    let fewer = max(most, Program.counts.lowerBound)
    return fewer < days ? fewer : nil
  }

  /// The last four weeks that are over by now, the first one first, with how many sessions each had.
  func lastWeeks(at now: Date) -> [(from: Date, count: Int)] {
    (1...4).reversed().map { week in
      let from = now - Double(week) * 7 * Self.day
      return (from, workouts.count { $0.began > from && $0.began <= from + 7 * Self.day })
    }
  }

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
        && !["body", "band", "suspension"].contains(load) && Self.lifts.contains(movement ?? "")
    case .power:
      kind == .power || ["olympic", "jump", "throw"].contains(movement)
        || Program.fast.contains(id)
    }
  }
  /// The movements of the main lifts, and what is done in place of them.
  private static let lifts: Set<String> = [
    "squat", "lunge", "hinge", "hip-extension", "press", "overhead-press", "row", "pulldown",
  ]
  /// Stretching, and strength with a load, which gives about as much (10.1007/s40279-022-01804-x).
  /// Choosing those where the muscle is long is our own judgement.
  var stretches: Bool { kind == .stretch || kind == .mobility || length == .long }
}
