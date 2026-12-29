import Foundation

/// A walk, run, ride or the like that was recorded, here or in another app.
nonisolated struct Effort: Hashable, Sendable {
  var at: Date, minutes: Double, isHard: Bool

  /// How hard it was is told by METs, which are times the energy used at rest. Under 3 is light
  /// and does not count, and 6 or more is hard (10.1136/bjsports-2020-102955).
  init?(at: Date, minutes: Double, mets: Double?) {
    if let mets, mets < 3 { return nil }
    (self.at, self.minutes) = (at, minutes)
    // Counting too little is safer than counting too much.
    isHard = mets ?? 0 >= 6
  }
}

/// The training of heart and lungs, against what the World Health Organization advises.
nonisolated struct Cardio: Hashable, Sendable {
  /// Moderate minutes a week. One hard minute is worth two.
  static let most = 150
  /// The oldest first, and none over another.
  private(set) var efforts: [Effort] = []
  /// The highest uptake of oxygen, as Apple Watch estimates it, in ml/kg/min.
  var fitness: Vital.Day?

  init(_ all: [Effort] = [], fitness: Vital.Day? = nil) {
    self.fitness = fitness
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
