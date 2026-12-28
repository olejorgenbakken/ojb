import Foundation

/// A set that is done.
nonisolated struct Done: Codable, Hashable, Sendable {
  var kg: Double, reps: Int
  /// Repetitions that were left. Four means four or more.
  var left: Int
  var at: Date
  var isWarmup = false
  /// What the watch felt, when it counted the set.
  var felt: Felt?
  var id: UUID?
  var revision: UUID?
  var ancestors: [String]?
  var machine: Apparatus?
  var enteredWeight: Double?
  var unit: WeightUnit?
  var alternatives: [Done]?
  var isRemoved: Bool?

  var key: String { id?.uuidString ?? "legacy-\(at.timeIntervalSince1970)" }
  var version: String {
    revision?.uuidString
      ?? "\(kg)-\(reps)-\(left)-\(isWarmup)-\(machine?.id.uuidString ?? "")-\(isRemoved == true)"
  }

  /// `body` is what is lifted besides the weight, so the lighter set is found without a weight too.
  func merged(with other: Done, body: Double = 0) -> Done {
    func rank(_ set: Done) -> (Double, Int, String) {
      let done = set.reps + set.left
      return (set.strength + body * (1 + Double(done) / 30), done, set.version)
    }
    let all = (alternatives ?? [self]) + (other.alternatives ?? [other])
    let unique = Dictionary(all.map { ($0.version, $0) }, uniquingKeysWith: { first, _ in first })
    let kept = unique.values.filter { candidate in
      !unique.values.contains { ($0.ancestors ?? []).contains(candidate.version) }
    }.sorted { $0.version < $1.version }
    guard
      var result = kept.filter({ $0.isRemoved != true }).min(by: { rank($0) < rank($1) })
        ?? kept.first
    else { preconditionFailure("A set merge must retain a version") }
    result.alternatives =
      kept.count > 1
      ? kept.map {
        var version = $0
        version.alternatives = nil
        return version
      } : nil
    return result
  }
  mutating func revise(kg: Double, reps: Int, left: Int, value: Double, unit: WeightUnit) {
    ancestors = Array(
      Set(
        (ancestors ?? []) + [version]
          + (alternatives ?? []).flatMap { ($0.ancestors ?? []) + [$0.version] })
    ).sorted()
    revision = UUID()
    (self.kg, self.reps, self.left, enteredWeight, self.unit) = (kg, reps, left, value, unit)
    alternatives = nil
  }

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
    /// The same exercise in another way than last time.
    case newWay
    case fast, hold
  }
  var kg: Double, reps: Int, reason: Reason
}

/// One time an exercise was done.
nonisolated struct Exposure: Sendable {
  var date: Date, sets: [Done], isEasy = false
  var way: Way?
  /// The heaviest there was, when that is what was lifted. It says little about how much is possible.
  var limit: Double?
  /// What is lifted besides the weight, when that is one's own body.
  var body = 0.0
  var strength: Double {
    (sets.map { $0.strength + body * (1 + Double($0.reps + $0.left) / 30) }.max()) ?? 0
  }
  /// The strength as it is shown: kilos lifted once, or repetitions without a weight.
  var best: Double { body > 0 ? 30 * (strength / body - 1) : strength }
}

/// Decides the next set from the ones before it. Double progression, steered by repetitions left:
/// first more repetitions at the same weight, then more weight.
nonisolated enum Coach {
  /// Repetitions to have left. Near enough to failure to grow, far enough to do it again.
  static let aim = 2
  /// The share of what can be lifted once that is lifted fast.
  static let speed = 0.5
  /// How much over the best one that counted a new best must be. Less can come from changing pounds
  /// to kilos, and small steps add up. The limit is our own.
  private static let better = 1.005
  private static let day: TimeInterval = 86_400

  /// The first set today. `history` is oldest first, and holds only sets that were hard.
  static func start(
    _ lift: Lift, _ history: [Exposure], now: Date, isEasy: Bool = false, guess: Double? = nil
  ) -> Target {
    // Light weights on a journey do not count once there are heavier ones again.
    let free = history.filter { ($0.limit ?? .infinity) >= lift.heaviest }
    var target = begin(lift, free.isEmpty ? history : free, now: now, isEasy: isEasy, guess: guess)
    guard lift.way != .stretch, lift.weights != nil, target.kg != lift.round(target.kg) else {
      return target
    }
    let kg = lift.round(target.kg)
    // What is missing in weight is made up for in repetitions.
    let able = reps(at: kg, target.kg * (1 + Double(target.reps + aim) / 30))
    if kg < target.kg { target.reps = min(max(target.reps, able), most) }
    target.kg = kg
    return target
  }
  /// More repetitions than this train something else.
  private static let most = 30
  private static func begin(
    _ lift: Lift, _ history: [Exposure], now: Date, isEasy: Bool, guess: Double?
  ) -> Target {
    var target = settled(lift, history, now: now, isEasy: isEasy, guess: guess)
    guard target.reason == .newWay || target.reason == .fast,
      let last = history.last(where: { !$0.isEasy })
    else { return target }
    let isAway = now.timeIntervalSince(last.date) > 21 * day
    if isEasy || isAway {
      target.kg = lift.round(target.kg * 0.9)
      target.reason = isEasy ? .easy : .away
    }
    return target
  }
  private static func settled(
    _ lift: Lift, _ history: [Exposure], now: Date, isEasy: Bool, guess: Double?
  ) -> Target {
    let low = lift.reps.lowerBound
    let high = lift.reps.upperBound
    if lift.way == .stretch { return Target(kg: 0, reps: high, reason: .hold) }
    guard let last = history.last(where: { !$0.isEasy && !$0.sets.isEmpty }) else {
      return Target(kg: lift.round(guess ?? lift.opening), reps: high, reason: .first)
    }
    let kg = last.sets.map(\.kg).max()!
    let sets = last.sets.filter { abs($0.kg - kg) <= 0.05 }
    let isOther = last.way != lift.way || lift.way == .fast
    if isEasy, !isOther { return Target(kg: lift.round(kg * 0.9), reps: low, reason: .easy) }
    if !isOther, now.timeIntervalSince(last.date) > 21 * day {
      return Target(kg: lift.round(kg * 0.9), reps: low, reason: .away)
    }
    let reps = sets.map(\.reps).min()!
    let left = sets.map(\.left).min()!
    let strength = sets.map(lift.strength).min()!
    // The best set was done fresh, so it says most about what can be lifted once.
    let most = sets.map(lift.strength).max()!
    if lift.way == .fast {
      return Target(kg: lift.round(max(0, most * speed - lift.body)), reps: high, reason: .fast)
    }
    if last.way != lift.way {
      // The same strength in other repetitions. Rounded down, since the formula is only an average.
      let able = most / (1 + Double(high + aim) / 30) - lift.body
      let kg = max(lift.lightest, (able / lift.step + 0.001).rounded(.down) * lift.step)
      return Target(kg: kg, reps: high, reason: .newWay)
    }
    if left >= 4 || (reps >= high && left >= 1) {
      let more = lift.growsInReps(at: kg) ? kg : min(kg + lift.step, max(kg, lift.heaviest))
      guard more > kg else {
        return Target(kg: kg, reps: min(reps + 1, max(Self.most, reps)), reason: .moreReps)
      }
      let able = self.reps(at: more + lift.body, strength)
      // Two kilos more is a lot on a light dumbbell, so then the repetitions go on.
      guard able >= low || kg == 0 else { return Target(kg: kg, reps: reps + 1, reason: .moreReps) }
      return Target(kg: more, reps: min(max(able, low), high), reason: .up(more - kg))
    }
    if reps + left < low {
      let less = down(lift, from: kg, able: reps + left, strength)
      return less < kg
        ? Target(kg: less, reps: low, reason: .down(kg - less))
        : Target(kg: kg, reps: low, reason: .same)
    }
    return left >= aim
      ? Target(kg: kg, reps: min(reps + 1, max(high, reps)), reason: .moreReps)
      : Target(
        kg: kg, reps: min(max(reps, low), lift.growsInReps(at: kg) ? max(high, reps) : high),
        reason: .same)
  }

  /// The next set today, after one that is done.
  static func next(_ lift: Lift, after done: Done, isFirst: Bool = false) -> Target {
    let low = lift.reps.lowerBound
    let high = lift.reps.upperBound
    let able = done.reps + done.left - aim
    // Speed and stretching are not driven by how many were left.
    if lift.way == .fast { return Target(kg: done.kg, reps: high, reason: .fast) }
    if lift.way == .stretch { return Target(kg: 0, reps: high, reason: .hold) }
    if done.left >= 4 {
      // Nothing is known the first time, so it goes faster towards what is right.
      let kg = lift.round(isFirst ? max(done.kg * 1.15, done.kg + lift.step) : done.kg + lift.step)
      let more =
        lift.growsInReps(at: done.kg)
        ? done.kg : min(kg > done.kg ? kg : done.kg + lift.step, max(done.kg, lift.heaviest))
      guard more > done.kg else {
        return Target(kg: done.kg, reps: min(able, max(Self.most, done.reps)), reason: .moreReps)
      }
      // Four left means four or more, so only a step this large is stopped.
      if done.kg > 0, more > done.kg * 1.34, reps(at: more + lift.body, lift.strength(done)) < low {
        return Target(kg: done.kg, reps: min(able, max(Self.most, done.reps)), reason: .moreReps)
      }
      return Target(
        kg: more,
        reps: isFirst ? high : min(max(reps(at: more + lift.body, lift.strength(done)), low), high),
        reason: .up(more - done.kg))
    }
    if able < low - 1 {
      let less = down(lift, from: done.kg, able: done.reps + done.left, lift.strength(done))
      if less < done.kg { return Target(kg: less, reps: low, reason: .down(done.kg - less)) }
    }
    let top = lift.growsInReps(at: done.kg) ? max(high, done.reps) : high
    return Target(kg: done.kg, reps: min(max(able, low), top), reason: .same)
  }

  /// One step when it was nearly right, and straight to the right weight when it was far off.
  private static func down(_ lift: Lift, from kg: Double, able: Int, _ strength: Double) -> Double {
    let low = lift.reps.lowerBound
    let step = min(kg - lift.step, kg * 0.95)
    return lift.round(
      able < low - 2 ? min(step, strength / (1 + Double(low + aim) / 30) - lift.body) : step)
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
    guard let last = known.last else { return false }
    var at = 0
    for index in known.indices where known[index].strength > known[at].strength * better {
      at = index
    }
    return known[at].strength > 0 && known.count - 1 - at >= 3
      && last.date.timeIntervalSince(known[at].date) >= 21 * day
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
