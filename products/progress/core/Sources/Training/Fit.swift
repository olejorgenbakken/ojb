import Foundation

/// What a wanted length does to one session, so it can be seen before anything is changed.
nonisolated struct Fitting: Identifiable, Sendable {
  struct Part: Identifiable, Sendable {
    var id: String, from: Int, to: Int
  }
  var id: Int
  var name: String, from: Int, to: Int, parts: [Part]
}

/// Makes the sessions fit the time there is, where it costs the least.
///
/// Growth follows the square root of the sets in a week (10.1007/s40279-025-02344-w), so what a
/// set is worth can be worked out, and so can what is lost for each second saved.
nonisolated enum Fit {
  static let usual = 60
  static let lengths = 30...90

  /// Under four sets a week, no growth can be counted on. Over eighteen, more gives little.
  private static let least = 4.0
  private static let most = 18.0
  /// Chest and arms count double, since they are what matters most here.
  private static let areas: [(muscles: Set<String>, weight: Double)] = [
    (["chest"], 2), (["biceps"], 2), (["triceps"], 2), (["upper-back"], 1), (["deltoids"], 1),
    (["quadriceps"], 1), (["hamstring"], 1), (["gluteal"], 1), (["calves"], 1), (["abs"], 1),
  ]

  /// The sets of every exercise in every session, where none means that it is left out.
  static func sets(_ week: [Workout], minutes: Int) -> [[Int]] {
    var week = week
    let limit = Double(minutes * 60)
    let isOver = week.map { $0.seconds > limit }
    let whole = week.map { $0.entries.map(\.sets) }
    while let best = best(
      of: week, where: { $0.seconds > limit }, cuts,
      isAllowed: { old, new in
        zip(old, new).allSatisfy { $1 >= min(least, $0) }
      }, by: { $0.worth / $0.time < $1.worth / $1.time }, over: limit)
    {
      week[best.session] = best.workout
    }
    // A whole exercise may have saved more than was needed, and then some of it comes back.
    while let best = best(
      of: week, where: { isOver[$0.plan] },
      { workout in
        additions(workout).filter { new in
          zip(new.entries, whole[workout.plan]).allSatisfy { $0.sets <= $1 }
        }
      }, isAllowed: { _, _ in true }, by: { $0.worth / $0.time > $1.worth / $1.time }, limit: limit)
    {
      week[best.session] = best.workout
    }
    // The plans are made for an hour. With more than that, there is room for more.
    guard minutes > usual else { return week.map { $0.entries.map(\.sets) } }
    while let best = best(
      of: week, where: { !isOver[$0.plan] }, additions,
      isAllowed: { old, new in
        zip(old, new).allSatisfy { $1 <= max(most, $0) }
      }, by: { $0.worth / $0.time > $1.worth / $1.time }, limit: limit)
    {
      week[best.session] = best.workout
    }
    return week.map { $0.entries.map(\.sets) }
  }

  private struct Choice {
    var session: Int, workout: Workout, worth: Double, time: Double
  }
  private static func best(
    of week: [Workout], where isOpen: (Workout) -> Bool, _ choices: (Workout) -> [Workout],
    isAllowed: ([Double], [Double]) -> Bool, by isBetter: (Choice, Choice) -> Bool,
    limit: Double = .infinity, over: Double = 0
  ) -> Choice? {
    let old = volumes(week)
    let (oldWorth, oldHeld) = (worth(old), held(week))
    var best: Choice?
    for (index, workout) in week.enumerated() where isOpen(workout) {
      let (before, seconds) = (volumes([workout]), workout.seconds)
      for choice in choices(workout) where choice.seconds <= limit {
        // Only this session changes, so only this session is counted again.
        let after = volumes([choice])
        let new = old.indices.map { old[$0] - before[$0] + after[$0] }
        guard isAllowed(old, new) else { continue }
        var changed = week
        changed[index] = choice
        let found = Choice(
          session: index, workout: choice,
          worth: abs(oldWorth - worth(new)) + abs(oldHeld - held(changed)),
          // Saving more than what is needed is worth nothing.
          time: min(abs(seconds - choice.seconds), seconds - over))
        if best.map({ isBetter(found, $0) }) ?? true { best = found }
      }
    }
    return best
  }
  private static func volumes(_ week: [Workout]) -> [Double] {
    let entries = week.flatMap(\.entries)
    return areas.map { area in
      entries.reduce(0) { $0 + Double($1.sets) * $1.lift.share(of: area.muscles) }
    }
  }
  private static func worth(_ volumes: [Double]) -> Double {
    zip(areas, volumes).reduce(0) { $0 + $1.0.weight * $1.1.squareRoot() }
  }
  /// The minutes a week each side is stretched, on the same curve. No study compares the two, so
  /// that they weigh the same is a choice.
  private static func held(_ week: [Workout]) -> Double {
    var minutes: [String: Double] = [:]
    for entry in week.flatMap(\.entries) where entry.lift.way == .stretch {
      minutes[entry.lift.id, default: 0] += Double(entry.sets) * entry.lift.work / 120
    }
    return minutes.values.sorted().reduce(0) { $0 + $1.squareRoot() }
  }

  /// One round less, or one exercise less. The first in a session is what it is built around, so it
  /// is never left out, even if warming up makes it slow. What the goal is about stays: every fast
  /// set, and three heavy ones (the ACSM position stand of 2026 says two or three).
  private static func cuts(_ workout: Workout) -> [Workout] {
    let rounds = units(workout).compactMap { unit -> Workout? in
      var new = workout
      for index in unit {
        let step = workout.entries[index].lift.way == .stretch ? 2 : 1
        new.entries[index].sets -= step
        guard new.entries[index].sets >= fewest(workout.entries[index].lift) else { return nil }
      }
      return new
    }
    let without = workout.entries.indices.compactMap { index -> Workout? in
      let entry = workout.entries[index]
      guard index > 0, entry.lift.way == nil, entry.sets > 0 else { return nil }
      var new = workout
      new.entries[index].sets = 0
      return new
    }
    return rounds + without
  }
  private static func fewest(_ lift: Lift) -> Int {
    switch lift.way {
    case .fast: .max
    case .heavy: 3
    case .stretch, nil: 2
    }
  }
  /// One round more, up to five.
  private static func additions(_ workout: Workout) -> [Workout] {
    units(workout).compactMap { unit in
      guard unit.allSatisfy({ workout.entries[$0].lift.way == nil && workout.entries[$0].sets < 5 })
      else { return nil }
      var new = workout
      for index in unit { new.entries[index].sets += 1 }
      return new
    }
  }
  /// What is done in turn changes together, so nobody waits for the other half of a pair.
  private static func units(_ workout: Workout) -> [[Int]] {
    let kept = workout.entries.indices.filter { workout.entries[$0].sets > 0 }
    return kept.compactMap { index in
      guard let letter = workout.entries[index].together else { return [index] }
      let unit = kept.filter { workout.entries[$0].together == letter }
      return unit.first == index ? unit : nil
    }
  }
}

nonisolated extension Log {
  /// The goal with the sessions made to fit. Nothing is changed before it is chosen.
  func fitted(_ aim: Aim, in library: [String: Exercise], now: Date) -> Aim {
    var aim = aim
    aim.fitted = nil
    let minutes = aim.minutes ?? Fit.usual
    let whole = settled(aim)
    let week = whole.plans.indices.map { whole.session($0, in: library, now: now) }
    let plans = zip(whole.plans, zip(week, Fit.sets(week, minutes: minutes))).map { plan, new in
      var plan = plan
      // An exercise the library does not have is in no session.
      let ids = whole.parts(of: new.0.plan).map(\.id)
      let known = plan.parts.indices.filter { library[ids[$0]] != nil }
      for (at, sets) in zip(known, new.1) { plan.parts[at].sets = sets }
      plan.parts.removeAll { $0.sets == 0 }
      for at in plan.parts.indices {
        let letter = plan.parts[at].together
        if plan.parts.count(where: { $0.together == letter }) == 1 { plan.parts[at].together = nil }
      }
      return plan
    }
    if plans != whole.plans { aim.fitted = plans }
    return aim
  }
  /// What the length changed, compared with the whole plan for the goal.
  func fittings(_ aim: Aim, in library: [String: Exercise], now: Date) -> [Fitting] {
    var full = aim
    full.fitted = nil
    let (old, new) = (settled(full), settled(aim))
    return old.plans.indices.compactMap { plan in
      let left = Dictionary(
        new.plans[plan].parts.map { ($0.id, $0.sets) }, uniquingKeysWith: { $0 + $1 })
      let parts = zip(old.plans[plan].parts, old.parts(of: plan)).compactMap { original, part in
        let sets = left[original.id] ?? 0
        return sets == part.sets
          ? nil : Fitting.Part(id: part.id, from: part.sets, to: sets)
      }
      guard !parts.isEmpty else { return nil }
      return Fitting(
        id: plan, name: old.plans[plan].name,
        from: old.session(plan, in: library, now: now).minutes,
        to: new.session(plan, in: library, now: now).minutes, parts: parts)
    }
  }
  /// The log with a goal, and without what passes: pain and an easy week make any plan look small.
  func settled(_ aim: Aim) -> Log {
    var log = self
    log.chosen = aim
    log.pains = []
    log.changes = log.changes.filter {
      if case .easyWeek = $0.kind { false } else { true }
    }
    return log
  }
}
