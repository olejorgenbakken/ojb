import Foundation

/// A walk, run, ride or the like that was recorded, here or in another app.
nonisolated struct Effort: Hashable, Sendable {
  var at: Date, minutes: Double, isHard: Bool
  var mets: Double
  /// The steps show it too, so it does not raise how active someone is.
  var hasSteps: Bool

  /// How hard it was is told by METs, which are times the energy used at rest. Under 3 is light
  /// and does not count, and 6 or more is hard (10.1136/bjsports-2020-102955). Without METs the
  /// energy goes by 6, and the caller gives what is known of the kind (pacompendium.com).
  init?(at: Date, minutes: Double, mets: Double?, hasSteps: Bool = false) {
    if let mets, mets < 3 { return nil }
    (self.at, self.minutes, self.hasSteps) = (at, minutes, hasSteps)
    // Counting too little is safer than counting too much.
    isHard = mets ?? 0 >= 6
    // A broken recording is not to give any amount of food.
    self.mets = min(16, mets ?? 6)
  }
}

/// A strength session recorded in another app.
nonisolated struct Lifting: Hashable, Sendable {
  var at: Date, minutes: Double
  /// Core training takes less, and does not count as a session.
  var isCore = false
}

/// The training of heart and lungs, against what the World Health Organization advises.
nonisolated struct Cardio: Hashable, Sendable {
  /// Moderate minutes a week. One hard minute is worth two.
  static let most = 150
  /// The oldest first, and none over another.
  private(set) var efforts: [Effort] = []
  /// The highest uptake of oxygen, as Apple Watch estimates it, in ml/kg/min.
  var fitness: Vital.Day?
  /// Strength from other apps, which is no cardio. It counts only towards the food plan.
  private(set) var lifting: [Lifting] = []

  init(_ all: [Effort] = [], lifting: [Lifting] = [], fitness: Vital.Day? = nil) {
    (self.fitness, self.lifting) = (fitness, lifting)
    // Two apps may have the same session.
    var end = Date.distantPast
    for var one in all.sorted(by: { $0.at < $1.at }) {
      let last = one.at + one.minutes * 60
      guard last > end else { continue }
      one.at = max(one.at, end)
      one.minutes = one.at.distance(to: last) / 60
      end = last
      efforts.append(one)
    }
  }
  /// What was done in other apps in the last four weeks, for the food plan: the energy over that at
  /// rest in a day for each kilo, and the sessions a week that steps do not show. Our own judgement:
  /// 45 minutes is a session, and no strength session counts for more than 90.
  func besides(_ log: Log, at now: Date) -> (energy: Double, sessions: Double) {
    let from = now - 28 * Diary.day
    // What was also logged here counts only there.
    let own = (log.workouts + [log.active].compactMap(\.self)).filter(\.hasSets).map { workout in
      let last = workout.entries.flatMap(\.working).map(\.at).max() ?? workout.began
      return (from: workout.began, to: max(workout.began + workout.seconds, last))
    }
    let cardio = efforts.filter { one in
      let middle = one.at + one.minutes * 30
      return one.at > from && one.at <= now && !own.contains { middle >= $0.from && middle <= $0.to }
    }
    var strength = lifting.filter { one in
      let end = one.at + one.minutes * 60
      // The same session may have been started a little apart on another device.
      return one.at > from && one.at <= now && !own.contains { one.at < $0.to && end > $0.from }
        && !efforts.contains { one.at < $0.at + $0.minutes * 60 && end > $0.at }
    }.sorted { $0.at < $1.at }
    // Two apps may have the same session. It is cut only now, so that no part of one that was also
    // logged here is left over.
    var done = Date.distantPast
    for index in strength.indices {
      let one = strength[index]
      let last = one.at + one.minutes * 60
      strength[index].at = max(one.at, done)
      strength[index].minutes = max(0, strength[index].at.distance(to: last) / 60)
      done = max(done, last)
    }
    guard let first = (cardio.map(\.at) + strength.map(\.at)).min() else { return (0, 0) }
    // At least two weeks, so that one session is not taken for a habit.
    let days = min(28, max(14, first.distance(to: now) / Diary.day))
    // Lifting is 3.5 METs and core training 2.8 (pacompendium.com), of which one is rest.
    let energy =
      cardio.reduce(0) { $0 + $1.minutes / 60 * ($1.mets - 1) }
      + strength.reduce(0) { $0 + min($1.minutes, 90) / 60 * ($1.isCore ? 1.8 : 2.5) }
    let minutes =
      cardio.filter { !$0.hasSteps }.reduce(0) { $0 + $1.minutes }
      + strength.filter { !$0.isCore }.reduce(0) { $0 + min($1.minutes, 90) }
    return (energy / days, minutes / 45 / (days / 7))
  }
  /// The moderate and the hard minutes of the last seven days.
  func week(at now: Date) -> (easy: Int, hard: Int) {
    let some = efforts.filter { $0.at > now - 7 * Diary.day && $0.at <= now }
    func sum(_ isHard: Bool) -> Int {
      Int(some.filter { $0.isHard == isHard }.reduce(0) { $0 + $1.minutes }.rounded())
    }
    return (sum(false), sum(true))
  }
  func counted(at now: Date) -> Int {
    let week = week(at: now)
    return week.easy + 2 * week.hard
  }
  /// The minutes to go for in a week now. For one who does less it is a fifth more than in the
  /// three weeks before this one, as it is advised to begin with little and add to it
  /// (10.1136/bjsports-2020-102955). How much to add is our own judgement.
  func goal(at now: Date) -> Int {
    let old = (1...3).map { counted(at: now - Double($0) * 7 * Diary.day) }.reduce(0, +)
    guard old > 0 else { return Self.most }
    return min(Self.most, max(30, Int((Double(old) / 3 * 1.2 / 10).rounded(.up)) * 10))
  }
  /// Finding nothing does not mean that nothing was done, so four weeks without any say nothing.
  func isKnown(at now: Date) -> Bool {
    efforts.contains { $0.at > now - 28 * Diary.day && $0.at <= now }
  }
}

/// A time asleep, as a watch or a phone saw it.
nonisolated struct Slept: Hashable, Sendable {
  var from: Date, to: Date
  /// Where it was, as the clock may have been moved since.
  var zone: TimeZone?
}
nonisolated extension Vital {
  /// The hours asleep and the time they began, by the day that was woken up to. What two devices
  /// saw counts once.
  static func nights(_ all: [Slept], in calendar: Calendar = .current) -> (hours: Vital, bed: Vital)
  {
    var hours: [Date: Double] = [:]
    // A nap is not a night, so the longest sleep of the day says when bedtime was.
    var longest: [Date: (from: Slept, hours: Double)] = [:]
    var sleep: (from: Slept, hours: Double)?
    var end = Date.distantPast
    for one in all.sorted(by: { $0.from < $1.from }) where one.to > end {
      let start = max(end, one.from)
      let length = start.distance(to: one.to) / 3600
      // What begins after four in the afternoon belongs to the next day. The limit is our own judgement.
      hours[calendar.startOfDay(for: one.from + 8 * 3600), default: 0] += length
      let isSame = end.distance(to: one.from) < 2 * 3600
      let whole = isSame ? sleep.map { ($0.from, $0.hours + length) } : nil
      let now = whole ?? (one, length)
      sleep = now
      let day = calendar.startOfDay(for: now.0.from + 8 * 3600)
      if now.1 > longest[day]?.hours ?? 0 { longest[day] = now }
      end = one.to
    }
    func vital(_ days: [Date: Double]) -> Vital {
      Vital(days: days.map { .init(date: $0.key, value: $0.value) }.sorted { $0.date < $1.date })
    }
    return (
      vital(hours),
      vital(
        longest.mapValues { night in
          var local = calendar
          local.timeZone = night.from.zone ?? calendar.timeZone
          let clock = local.dateComponents([.hour, .minute], from: night.from.from)
          // Counted from six in the evening, and from noon as less than nothing, so that neither
          // midnight nor an early night is a jump.
          return Double((clock.hour! + 12) % 24 - 6) + Double(clock.minute!) / 60
        })
    )
  }
  /// How far the last two weeks are from their average, as a standard deviation. A week of days
  /// is the least that says it.
  func spread(at now: Date) -> Double? {
    let some = values(14, at: now, withToday: true)
    guard some.count >= 7 else { return nil }
    let mean = some.reduce(0, +) / Double(some.count)
    return (some.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(some.count - 1)).squareRoot()
  }
}
