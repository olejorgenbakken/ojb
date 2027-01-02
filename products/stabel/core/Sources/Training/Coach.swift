import Foundation

/// A set that is done.
nonisolated struct Done: Codable, Hashable, Sendable {
  var kg: Double, reps: Int
  /// What `left` is in the file. An older version cannot read the log without a number, and 0 makes
  /// it keep the weight.
  private var fileLeft: Int
  private var isLeftUnknown: Bool?
  var at: Date
  var isWarmup = false
  /// What the watch felt, when it counted the set.
  var felt: Felt?
  var id: UUID?
  var revision: UUID?
  var ancestors: [String]?
  var machine: Apparatus?
  /// Where it was done, since the same number is another weight on another machine. Only for what is
  /// done on one, and older files have none.
  var place: UUID?
  var enteredWeight: Double?
  var unit: WeightUnit?
  var alternatives: [Done]?
  var isRemoved: Bool?

  private enum CodingKeys: String, CodingKey {
    case kg, reps, isLeftUnknown, at, isWarmup, felt, id, revision, ancestors, machine, place
    case enteredWeight, unit, alternatives, isRemoved
    case fileLeft = "left"
  }

  init(
    kg: Double, reps: Int, left: Int?, at: Date, isWarmup: Bool = false, felt: Felt? = nil,
    id: UUID? = nil, revision: UUID? = nil, machine: Apparatus? = nil,
    enteredWeight: Double? = nil, unit: WeightUnit? = nil
  ) {
    (self.kg, self.reps, self.at, self.isWarmup, self.felt) = (kg, reps, at, isWarmup, felt)
    (self.id, self.revision, self.machine) = (id, revision, machine)
    (self.enteredWeight, self.unit) = (enteredWeight, unit)
    (fileLeft, isLeftUnknown) = (left ?? 0, left == nil ? true : nil)
  }

  /// Repetitions that were left. Four means four or more, and nil that it was not answered.
  var left: Int? {
    get { isLeftUnknown == true ? nil : fileLeft }
    set { (fileLeft, isLeftUnknown) = (newValue ?? 0, newValue == nil ? true : nil) }
  }
  /// The repetitions that are sure to have been possible.
  var able: Int { reps + (left ?? 0) }
  var key: String { id?.uuidString ?? "legacy-\(at.timeIntervalSince1970)" }
  var version: String {
    revision?.uuidString
      ?? "\(kg)-\(reps)-\(left.map(String.init) ?? "unknown")-\(isWarmup)-\(machine?.id.uuidString ?? "")-\(isRemoved == true)"
  }

  /// `body` is what is lifted besides the weight, so the lighter set is found without a weight too.
  func merged(with other: Done, body: Double = 0) -> Done {
    func rank(_ set: Done) -> (Double, Int, String) {
      return (set.strength + body * (1 + Double(set.able) / 30), set.able, set.version)
    }
    // A set does not move, and an older app on the other device leaves out where it was done.
    let known = place ?? other.place
    let all = ((alternatives ?? [self]) + (other.alternatives ?? [other])).map {
      var set = $0
      set.place = set.place ?? known
      return set
    }
    func joined(_ set: Done, _ other: Done) -> Done {
      var set = set
      let older = Set((set.ancestors ?? []) + (other.ancestors ?? []) + [other.version])
        .subtracting([set.version])
      set.ancestors = older.isEmpty ? nil : older.sorted()
      return set
    }
    let unique = Dictionary(all.map { ($0.version, $0) }, uniquingKeysWith: joined)
    var kept = unique.values.filter { candidate in
      !unique.values.contains { ($0.ancestors ?? []).contains(candidate.version) }
    }.sorted { $0.version < $1.version }
    // Undone on both is no disagreement.
    let undone = kept.filter { $0.isRemoved == true }
    if undone.count > 1 {
      kept.removeAll { $0.isRemoved == true }
      kept.append(undone.dropFirst().reduce(undone[0], joined))
      kept.sort { $0.version < $1.version }
    }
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
  mutating func revise(kg: Double, reps: Int, left: Int?, value: Double, unit: WeightUnit) {
    replace()
    (self.kg, self.reps, self.left, enteredWeight, self.unit) = (kg, reps, left, value, unit)
  }
  /// It is a new version, which counts before those it knows of.
  private mutating func replace(_ others: [Done] = []) {
    var known = Set(ancestors ?? [])
    known.insert(version)
    for set in (alternatives ?? []) + others {
      known.formUnion((set.ancestors ?? []) + [set.version])
    }
    ancestors = known.sorted()
    revision = UUID()
    alternatives = nil
  }
  /// What tells the other device that it was taken away.
  var gone: Done {
    var set = self
    set.replace()
    set.isRemoved = true
    return set
  }
  /// The same set after it was taken away. Versions that disagreed do so again.
  func back(after gone: Done) -> Done {
    let all = (alternatives ?? [self]).map {
      var set = $0
      set.replace([gone])
      return set
    }
    return all.dropFirst().reduce(all[0]) { $0.merged(with: $1) }
  }

  /// The most that could have been lifted once: Epley's formula, with those left counted as done.
  var strength: Double { kg * (1 + Double(able) / 30) }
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
  /// All of it was done with pain, or it was the first time after it.
  var isHurt = false
  /// What is lifted besides the weight, when that is one's own body.
  var body = 0.0
  /// Whether strength is only from the repetitions that were done, as when what was left is unknown.
  /// It is then the least it can be.
  var isFromRepsDone = false
  var kg: Double { sets.map(\.kg).max() ?? 0 }
  var isLeftUnknown: Bool { sets.contains { $0.left == nil } }
  var strength: Double {
    let isDone = isFromRepsDone || isLeftUnknown
    return sets.map { ($0.kg + body) * (1 + Double(isDone ? $0.reps : $0.able) / 30) }.max() ?? 0
  }
  /// The strength as it is shown: kilos lifted once, or repetitions without a weight. It is shown in
  /// whole numbers, which a weight typed by mistake would be too large for.
  var best: Double { min(body > 0 ? 30 * (strength / body - 1) : strength, 1_000_000) }
}

/// Decides the next set from the ones before it. Double progression, steered by repetitions left:
/// first more repetitions at the same weight, then more weight.
nonisolated enum Coach {
  /// Repetitions to have left. Near enough to failure to grow, far enough to do it again.
  static let aim = 2
  /// The share of what can be lifted once that is lifted fast.
  static let speed = 0.5
  private static let day: TimeInterval = 86_400

  /// The first set today. `history` is oldest first, and holds only sets that were hard.
  static func start(
    _ lift: Lift, _ history: [Exposure], now: Date, isEasy: Bool = false, guess: Double? = nil
  ) -> Target {
    // Light weights on a journey do not count once there are heavier ones again.
    let free = history.filter { ($0.limit ?? .infinity) >= lift.heaviest }
    let target = begin(lift, free.isEmpty ? history : free, now: now, isEasy: isEasy, guess: guess)
    return fitted(target, to: lift, isEasy: isEasy)
  }
  /// The same set with a weight there is.
  static func fitted(_ target: Target, to lift: Lift, isEasy: Bool = false) -> Target {
    guard lift.way != .stretch, lift.heaviest < .infinity, target.kg != lift.round(target.kg) else {
      return target
    }
    var target = target
    let kg = lift.round(target.kg)
    // What is missing in weight is made up for in repetitions, but not when it is to be easy.
    // What is lifted fast stays far from failure, so it gets none.
    let able = reps(at: kg + lift.body, (target.kg + lift.body) * (1 + Double(target.reps + aim) / 30))
    if kg < target.kg, !isEasy, lift.isHard { target.reps = min(max(target.reps, able), most) }
    target.kg = kg
    return target
  }
  /// More repetitions than this train something else.
  private static let most = 30
  /// The weight to come back to, before it is rounded. The longer the break, the more is lost
  /// (10.1111/sms.12047). No study gives a curve, so the steps are our own.
  static func back(to kg: Double, _ lift: Lift, last: Date, now: Date, isEasy: Bool) -> Double {
    let days = now.timeIntervalSince(last) / day
    // After so long it is a new exercise.
    if days > 5 * 365 { return min(kg * 0.7, lift.opening) }
    return kg * (days > 365 ? 0.7 : days > long ? 0.8 : isEasy || days > 21 ? 0.9 : 1)
  }
  /// Days after which the front of the thigh got as sore as the first time in young men
  /// (10.1111/sms.70381). That it holds for every muscle is our own judgement.
  static let long = 91.0
  private static func begin(
    _ lift: Lift, _ history: [Exposure], now: Date, isEasy: Bool, guess: Double?
  ) -> Target {
    var target = settled(lift, history, now: now, isEasy: isEasy, guess: guess)
    guard target.reason == .newWay || target.reason == .fast,
      let last = history.last(where: { !$0.isEasy })
    else { return target }
    let isAway = now.timeIntervalSince(last.date) > 21 * day
    if isEasy || isAway {
      target.kg = lift.lighter(
        back(to: target.kg, lift, last: last.date, now: now, isEasy: isEasy))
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
    if !isOther, isEasy || now.timeIntervalSince(last.date) > 21 * day {
      return Target(
        kg: lift.lighter(back(to: kg, lift, last: last.date, now: now, isEasy: isEasy)),
        reps: low, reason: isEasy ? .easy : .away)
    }
    let reps = sets.map(\.reps).min()!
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
    let known = sets.compactMap(\.left)
    guard known.count == sets.count, let left = known.min() else {
      return settledFromRepsDone(lift, sets, at: kg)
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
        kg: kg,
        reps: min(max(reps, low), isStuck(lift, sets[0], strength) ? max(high, reps) : high),
        reason: .same)
  }

  /// The next time, when it is not known how many were left. Only what was done counts, and the next
  /// time is taken to be about as hard. The limits are our own.
  private static func settledFromRepsDone(_ lift: Lift, _ sets: [Done], at kg: Double) -> Target {
    let low = lift.reps.lowerBound
    let high = lift.reps.upperBound
    let least = sets.map(\.reps).min()!
    if least >= high {
      let more = lift.growsInReps(at: kg) ? kg : min(kg + lift.step, max(kg, lift.heaviest))
      let able = repsDone(at: more + lift.body, as: least, at: kg + lift.body)
      guard more > kg, able >= low || kg == 0 else {
        return Target(kg: kg, reps: min(least + 1, max(most, least)), reason: .moreReps)
      }
      return Target(kg: more, reps: min(max(able, low), high), reason: .up(more - kg))
    }
    if sets.allSatisfy({ $0.reps < low }) {
      let less = down(lift, from: kg)
      if less < kg { return Target(kg: less, reps: low, reason: .down(kg - less)) }
    }
    return least < low
      ? Target(kg: kg, reps: low, reason: .same)
      : Target(kg: kg, reps: least + 1, reason: .moreReps)
  }

  /// The next set today, when it is not known how many were left.
  private static func nextFromRepsDone(_ lift: Lift, after done: Done) -> Target {
    let low = lift.reps.lowerBound
    let high = lift.reps.upperBound
    // So many over the range shows that the range would have left enough.
    if done.reps >= high + aim, !lift.growsInReps(at: done.kg) {
      let more = min(done.kg + lift.step, max(done.kg, lift.heaviest))
      let able = repsDone(at: more + lift.body, as: done.reps, at: done.kg + lift.body)
      if more > done.kg, able >= low || done.kg == 0 {
        return Target(kg: more, reps: min(max(able, low), high), reason: .up(more - done.kg))
      }
      return Target(kg: done.kg, reps: min(done.reps, max(most, high)), reason: .same)
    }
    if done.reps <= low - 2 {
      let less = down(lift, from: done.kg)
      if less < done.kg { return Target(kg: less, reps: low, reason: .down(done.kg - less)) }
    }
    // As many left as was asked for, since it is not known.
    let strength = (done.kg + lift.body) * (1 + Double(done.reps + aim) / 30)
    let top = isStuck(lift, done, strength) ? max(high, done.reps) : high
    return Target(kg: done.kg, reps: min(max(done.reps, low), top), reason: .same)
  }

  /// How much of the weight from another machine to begin with. A cable over two pulleys is half as
  /// heavy as the number says, so there it can be twice as heavy at the next place. Our own judgement.
  static func share(_ lift: Lift) -> Double { lift.load == "cable" ? 0.5 : 0.9 }

  /// The next set today, after one that is done. `isHalf` is after half the weight from another cable.
  static func next(
    _ lift: Lift, after done: Done, isFirst: Bool = false, isHalf: Bool = false
  ) -> Target {
    let low = lift.reps.lowerBound
    let high = lift.reps.upperBound
    // Speed and stretching are not driven by how many were left.
    if lift.way == .fast { return Target(kg: done.kg, reps: high, reason: .fast) }
    if lift.way == .stretch { return Target(kg: 0, reps: high, reason: .hold) }
    guard let left = done.left else { return nextFromRepsDone(lift, after: done) }
    let able = done.reps + left - aim
    if left >= 4 {
      // Nothing is known the first time, so it goes faster towards what is right.
      let jump = isHalf ? 1.5 : 1.15
      let kg = lift.round(isFirst ? max(done.kg * jump, done.kg + lift.step) : done.kg + lift.step)
      let more =
        lift.growsInReps(at: done.kg)
        ? done.kg : min(kg > done.kg ? kg : done.kg + lift.step, max(done.kg, lift.heaviest))
      guard more > done.kg else {
        return Target(kg: done.kg, reps: min(able, max(Self.most, done.reps)), reason: .moreReps)
      }
      // Four left means four or more, so only a step this large is stopped.
      if !isHalf, done.kg > 0, more > done.kg * 1.34,
        reps(at: more + lift.body, lift.strength(done)) < low
      {
        return Target(kg: done.kg, reps: min(able, max(Self.most, done.reps)), reason: .moreReps)
      }
      return Target(
        kg: more,
        reps: isFirst ? high : min(max(reps(at: more + lift.body, lift.strength(done)), low), high),
        reason: .up(more - done.kg))
    }
    if able < low - 1 {
      let less = down(lift, from: done.kg, able: done.reps + left, lift.strength(done))
      if less < done.kg { return Target(kg: less, reps: low, reason: .down(done.kg - less)) }
    }
    let top = isStuck(lift, done, lift.strength(done)) ? max(high, done.reps) : high
    return Target(kg: done.kg, reps: min(max(able, low), top), reason: .same)
  }

  /// There is no weight to go up to, or the next one is too heavy, so repetitions are all there is.
  private static func isStuck(_ lift: Lift, _ done: Done, _ strength: Double) -> Bool {
    let more = min(done.kg + lift.step, max(done.kg, lift.heaviest))
    return lift.growsInReps(at: done.kg) || more <= done.kg
      || done.kg > 0 && reps(at: more + lift.body, strength) < lift.reps.lowerBound
  }
  /// One step when it was nearly right, and straight to the right weight when it was far off.
  private static func down(_ lift: Lift, from kg: Double, able: Int, _ strength: Double) -> Double {
    let low = lift.reps.lowerBound
    let step = down(lift, from: kg)
    return able < low - 2
      ? lift.round(min(step, strength / (1 + Double(low + aim) / 30) - lift.body)) : step
  }
  private static func down(_ lift: Lift, from kg: Double) -> Double {
    lift.round(min(kg - lift.step, kg * 0.95))
  }

  /// Lighter sets before a heavy one. They are not counted.
  static func warmup(_ lift: Lift, to kg: Double) -> [Target] {
    guard lift.isHeavy, kg > lift.lightest * 1.5 else { return [] }
    var sets: [Target] = []
    // What is lifted fast is half of what can be lifted, so it is light in itself.
    for (part, reps) in lift.way == .fast ? [(0.7, 5)] : [(0.5, 8), (0.7, 5), (0.85, 2)] {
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
    return whole(30 * (strength / kg - 1)) - aim
  }

  /// Repetitions at another weight that are as hard as the ones that were done.
  private static func repsDone(at kg: Double, as reps: Int, at old: Double) -> Int {
    guard kg > 0 else { return 0 }
    return whole(30 * (old * (1 + Double(reps) / 30) / kg - 1))
  }

  /// Rounded down. A weight typed by mistake can give a number too large to count with.
  static func whole(_ reps: Double) -> Int { Int(min(reps.rounded(.down), 1_000)) }

  /// No stronger over 16 weeks: the line through the strength is flat or falling. Fewer sessions are
  /// only chance. A break starts it over, since being weaker after one is not standing still.
  static func standsStill(_ history: [Exposure]) -> Bool {
    let all = sinceBreak(history).filter { !$0.isEasy }
    guard let last = all.last, last.strength > 0 else { return false }
    let known = all.filter { last.date.timeIntervalSince($0.date) <= 119 * day }
    guard known.count >= 10, last.date.timeIntervalSince(known[0].date) >= 111 * day
    else { return false }
    let days = known.map { $0.date.timeIntervalSince(known[0].date) / day }
    let middle = days.reduce(0, +) / Double(days.count)
    let strengths = known.comparable.map(\.strength)
    // From the first strength, so that what never changed gives exactly nothing.
    return zip(days, strengths).reduce(0) { $0 + ($1.0 - middle) * ($1.1 - strengths[0]) } <= 0
  }

  private static func sinceBreak(_ history: [Exposure]) -> ArraySlice<Exposure> {
    let first = history.indices.dropFirst().last {
      history[$0].date.timeIntervalSince(history[$0 - 1].date) > 21 * day
    }
    return history[(first ?? 0)...]
  }

  /// Several exercises are weaker at once, which is tiredness and not one bad day. Being
  /// weaker after a break is neither.
  static func needsEasyWeek(_ histories: [[Exposure]], now: Date) -> Bool {
    if histories.joined().contains(where: { $0.isEasy && now.timeIntervalSince($0.date) < 21 * day }
    ) {
      return false
    }
    let changes = histories.compactMap { history -> Double? in
      let known = sinceBreak(history).filter { !$0.isEasy }.suffix(3).comparable.map(\.strength)
      guard known.count == 3, now.timeIntervalSince(history.last!.date) < 10 * day else {
        return nil
      }
      let before = (known[0] + known[1]) / 2
      return before > 0 ? known[2] / before - 1 : nil
    }.sorted()
    return changes.count >= 4 && changes[changes.count / 2] <= -0.03
  }
}
