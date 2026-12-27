import Foundation

/// A set that is done.
nonisolated struct Done: Codable, Hashable, Sendable {
  var kg: Double, reps: Int
  /// Repetitions that were left. Four means four or more.
  var left: Int
  var at: Date
  var isWarmup = false

  /// The most that could have been lifted once: Epley's formula, with those left counted as done.
  var strength: Double { kg * (1 + Double(reps + left) / 30) }
}

/// A set to do, and why it is that one.
nonisolated struct Target: Hashable, Sendable {
  enum Reason: Hashable, Sendable {
    case first
    case up(Double)
    case moreReps, same
    case down(Double)
    case easy, away, warmup
  }
  var kg: Double, reps: Int, reason: Reason
}

/// One time an exercise was done.
nonisolated struct Exposure: Sendable {
  var date: Date, sets: [Done], isEasy = false
  var strength: Double { sets.map(\.strength).max() ?? 0 }
}

/// Decides the next set from the ones before it. Double progression, steered by repetitions left:
/// first more repetitions at the same weight, then more weight.
nonisolated enum Coach {
  /// Repetitions to have left. Near enough to failure to grow, far enough to do it again.
  static let aim = 2
  private static let day: TimeInterval = 86_400

  /// The first set today. `history` is oldest first.
  static func start(
    _ lift: Lift, _ history: [Exposure], now: Date, isEasy: Bool = false, guess: Double? = nil
  ) -> Target {
    let low = lift.reps.lowerBound
    let high = lift.reps.upperBound
    guard let last = history.last(where: { !$0.isEasy && !$0.sets.isEmpty }) else {
      return Target(kg: lift.round(guess ?? lift.opening), reps: high, reason: .first)
    }
    let kg = last.sets.map(\.kg).max()!
    let sets = last.sets.filter { $0.kg == kg }
    if isEasy { return Target(kg: lift.round(kg * 0.9), reps: low, reason: .easy) }
    if now.timeIntervalSince(last.date) > 21 * day {
      return Target(kg: lift.round(kg * 0.9), reps: low, reason: .away)
    }
    let reps = sets.map(\.reps).min()!
    let left = sets.map(\.left).min()!
    let strength = sets.map(\.strength).min()!
    if left >= 4 || (reps >= high && left >= 1) {
      let more = kg + lift.step
      let able = self.reps(at: more, strength)
      // Two kilos more is a lot on a light dumbbell, so then the repetitions go on.
      guard able >= low || kg == 0 else { return Target(kg: kg, reps: reps + 1, reason: .moreReps) }
      return Target(kg: more, reps: min(max(able, low), high), reason: .up(lift.step))
    }
    if reps + left < low {
      let less = lift.round(min(kg - lift.step, kg * 0.95))
      return less < kg
        ? Target(kg: less, reps: low, reason: .down(kg - less))
        : Target(kg: kg, reps: low, reason: .same)
    }
    return left >= aim
      ? Target(kg: kg, reps: min(reps + 1, max(high, reps)), reason: .moreReps)
      : Target(kg: kg, reps: min(max(reps, low), high), reason: .same)
  }

  /// The next set today, after one that is done.
  static func next(_ lift: Lift, after done: Done, isFirst: Bool = false) -> Target {
    let low = lift.reps.lowerBound
    let high = lift.reps.upperBound
    let able = done.reps + done.left - aim
    if done.left >= 4 {
      // Nothing is known the first time, so it goes faster towards what is right.
      let kg = lift.round(isFirst ? max(done.kg * 1.15, done.kg + lift.step) : done.kg + lift.step)
      let more = kg > done.kg ? kg : done.kg + lift.step
      return Target(
        kg: more, reps: isFirst ? high : min(max(reps(at: more, done.strength), low), high),
        reason: .up(more - done.kg))
    }
    if able < low - 1 {
      let less = lift.round(min(done.kg - lift.step, done.kg * 0.95))
      if less < done.kg { return Target(kg: less, reps: low, reason: .down(done.kg - less)) }
    }
    return Target(kg: done.kg, reps: min(max(able, low), high), reason: .same)
  }

  /// Lighter sets before a heavy one. They are not counted.
  static func warmup(_ lift: Lift, to kg: Double) -> [Target] {
    guard lift.isHeavy, kg > lift.lightest * 1.5 else { return [] }
    var sets: [Target] = []
    for (part, reps) in [(0.5, 8), (0.7, 5), (0.85, 2)] {
      let light = lift.round(kg * part)
      if light < kg, light > sets.last?.kg ?? 0 {
        sets.append(Target(kg: light, reps: reps, reason: .warmup))
      }
    }
    return sets
  }

  /// Repetitions with `aim` left, from the same formula turned around.
  private static func reps(at kg: Double, _ strength: Double) -> Int {
    guard kg > 0 else { return 0 }
    return Int((30 * (strength / kg - 1)).rounded(.down)) - aim
  }

  /// No better for three weeks, and tried at least three times in them. Fewer is only chance, and
  /// while losing weight it is good to be as strong as before.
  static func standsStill(_ history: [Exposure]) -> Bool {
    let known = history.filter { !$0.isEasy }
    guard let last = known.last, let best = known.map(\.strength).max(), best > 0,
      let at = known.firstIndex(where: { $0.strength == best })
    else { return false }
    return known.count - 1 - at >= 3 && last.date.timeIntervalSince(known[at].date) >= 21 * day
  }

  /// Several exercises are weaker at once, which is tiredness and not one bad day.
  static func needsEasyWeek(_ histories: [[Exposure]], now: Date) -> Bool {
    if histories.joined().contains(where: { $0.isEasy && now.timeIntervalSince($0.date) < 21 * day }
    ) {
      return false
    }
    let changes = histories.compactMap { history -> Double? in
      let known = history.filter { !$0.isEasy }.suffix(3).map(\.strength)
      guard known.count == 3, now.timeIntervalSince(history.last!.date) < 10 * day else {
        return nil
      }
      let before = (known[0] + known[1]) / 2
      return before > 0 ? known[2] / before - 1 : nil
    }.sorted()
    return changes.count >= 4 && changes[changes.count / 2] <= -0.03
  }
}
