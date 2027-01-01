import Foundation

/// What sleep and food have to do with how strong someone is, learned from their own sessions.
///
/// It is a Bayesian linear regression that begins at no effect, so a few odd sessions move it
/// little and it knows how sure it is. Everything stays on the device. It finds what goes together,
/// which is not the same as a cause.
nonisolated struct Findings: Hashable, Sendable {
  enum Factor: Int, CaseIterable, Sendable {
    /// Hours, the night before.
    case sleep
    /// Grams for each kg, the day before.
    case carbs
    /// kcal for each kg a day, the week before.
    case energy
    /// Hours since the last meal.
    case gap

    /// Which way each is thought to go. For sleep it is 10.1007/s40279-022-01706-y. For the others
    /// it is our own judgement.
    var sign: Double { self == .gap ? -1 : 1 }
  }
  struct Session: Hashable, Sendable {
    var date: Date
    /// How far the strength was from where it was heading, in percent.
    var result: Double
    var values: [Factor: Double]
    /// Days since the exercises were last done. It has a say, but nothing is said about it.
    var rest: Double?
  }
  struct Finding: Hashable, Identifiable, Sendable {
    var factor: Factor
    /// Percent of strength between a low and a high day.
    var effect: Double
    /// A quarter of the sessions were below the first, and a quarter above the last.
    var usual: ClosedRange<Double>
    var sessions: Int
    var id: Factor { factor }
    /// The better end of what is usual.
    var good: Double { factor.sign > 0 ? usual.upperBound : usual.lowerBound }
    func isShort(_ value: Double) -> Bool {
      factor.sign > 0
        ? value < usual.lowerBound + (usual.upperBound - usual.lowerBound) / 2
        : value > usual.lowerBound + (usual.upperBound - usual.lowerBound) / 2
    }
  }

  /// The sessions a factor must be known for before anything is said. Our own judgement.
  static let least = 20
  private(set) var sessions: [Session] = []
  private(set) var findings: [Finding] = []

  init() {}
  init(_ sessions: [Session]) {
    self.sessions = sessions
    findings = Self.find(sessions)
  }
  /// How it has been before the last five sessions.
  func recent(_ factor: Factor) -> Double? {
    let last = sessions.compactMap { $0.values[factor] }.suffix(5)
    return last.isEmpty ? nil : last.reduce(0, +) / Double(last.count)
  }
  /// What would give most now: the strongest finding where the last sessions were on the worse
  /// side. It never says to eat more than the plan does.
  func tip(_ targets: Nutrients?, kg: Double?, among factors: [Factor] = Factor.allCases)
    -> Finding?
  {
    findings.first { one in
      guard factors.contains(one.factor), let recent = recent(one.factor), one.isShort(recent)
      else { return false }
      return switch one.factor {
      case .sleep, .gap: true
      case .carbs: targets.flatMap { all in kg.map { recent * $0 < all.carbs * 0.95 } } ?? false
      case .energy: targets.flatMap { all in kg.map { recent * $0 < all.kcal * 0.95 } } ?? false
      }
    }
  }
  func known(_ factor: Factor) -> Int { sessions.count { $0.values[factor] != nil } }

  // MARK: Learning

  /// Before anything is seen, one step in a factor is thought to change the strength by less than
  /// one percent. That is our own judgement.
  private static let prior = 1.0
  private static func find(_ all: [Session]) -> [Finding] {
    let factors = Factor.allCases.filter { factor in
      all.count { $0.values[factor] != nil } >= least
    }
    guard !factors.isEmpty, let model = Model(all, factors) else { return [] }
    // It must also have been right about sessions it had not seen.
    let cut = all.count * 7 / 10
    let later = all[cut...]
    guard let early = Model(Array(all[..<cut]), factors),
      later.reduce(0, { $0 + pow($1.result - early.guess($1), 2) })
        < later.reduce(0, { $0 + pow($1.result - early.mean, 2) })
    else { return [] }
    return factors.enumerated().compactMap { at, factor in
      let values = all.compactMap { $0.values[factor] }.sorted()
      let low = values[values.count / 4]
      let high = values[values.count * 3 / 4]
      let effect = model.weights[at] / model.spreads[at] * (high - low)
      let sureness = factor.sign * model.weights[at] / model.doubt[at]
      // Looked at after every session, so each look has to be surer than 99 in 100. One percent is
      // the least that is worth doing something about.
      guard sureness >= 3, abs(effect) >= 1 else { return nil }
      return Finding(factor: factor, effect: abs(effect), usual: low...high, sessions: values.count)
    }.sorted { $0.effect > $1.effect }
  }

  private struct Model {
    var mean = 0.0
    var means: [Double] = [], spreads: [Double] = []
    var weights: [Double] = [], doubt: [Double] = []
    private var factors: [Factor]

    /// Every factor and the rest, on the same scale. One that is not known counts as usual.
    private func row(_ session: Session) -> [Double] {
      (factors.map { session.values[$0] } + [session.rest]).enumerated().map { at, value in
        value.map { ($0 - means[at]) / spreads[at] } ?? 0
      }
    }
    func guess(_ session: Session) -> Double {
      mean + zip(row(session), weights).reduce(0) { $0 + $1.0 * $1.1 }
    }
    init?(_ sessions: [Session], _ factors: [Factor]) {
      self.factors = factors
      guard sessions.count >= 10 else { return nil }
      mean = sessions.reduce(0) { $0 + $1.result } / Double(sessions.count)
      for column in factors.map({ factor in sessions.compactMap { $0.values[factor] } })
        + [sessions.compactMap(\.rest)]
      {
        let middle = column.reduce(0, +) / Double(max(1, column.count))
        let spread = column.reduce(0) { $0 + pow($1 - middle, 2) } / Double(max(1, column.count))
        means.append(middle)
        // One that never changes says nothing.
        spreads.append(spread > 1e-9 ? spread.squareRoot() : .infinity)
      }
      let rows = sessions.map(row)
      let results = sessions.map { $0.result - mean }
      let size = means.count
      var squares = [[Double]](repeating: .init(repeating: 0, count: size), count: size)
      var sums = [Double](repeating: 0, count: size)
      for (row, result) in zip(rows, results) {
        for a in 0..<size {
          sums[a] += row[a] * result
          for b in 0..<size { squares[a][b] += row[a] * row[b] }
        }
      }
      // How uneven the sessions are is not known, so it is found together with the weights.
      var noise = max(1e-6, results.reduce(0) { $0 + $1 * $1 } / Double(results.count))
      for _ in 0..<20 {
        var sure = squares
        for a in 0..<size {
          for b in 0..<size { sure[a][b] /= noise }
          sure[a][a] += 1 / (prior * prior)
        }
        guard let inverse = Self.inverse(sure) else { return nil }
        weights = inverse.map { row in zip(row, sums).reduce(0) { $0 + $1.0 * $1.1 } / noise }
        doubt = (0..<size).map { inverse[$0][$0].squareRoot() }
        let learned = (0..<size).reduce(0) { $0 + 1 - inverse[$1][$1] / (prior * prior) }
        let left = zip(rows, results).reduce(0) { sum, one in
          sum + pow(one.1 - zip(one.0, weights).reduce(0) { $0 + $1.0 * $1.1 }, 2)
        }
        noise = max(1e-6, left / max(1, Double(results.count) - 1 - learned))
      }
    }
    private static func inverse(_ matrix: [[Double]]) -> [[Double]]? {
      let size = matrix.count
      var all = matrix.enumerated().map { at, row in row + (0..<size).map { $0 == at ? 1 : 0 } }
      for at in 0..<size {
        let best = (at..<size).max { abs(all[$0][at]) < abs(all[$1][at]) }!
        guard abs(all[best][at]) > 1e-12 else { return nil }
        all.swapAt(at, best)
        let top = all[at][at]
        all[at] = all[at].map { $0 / top }
        for other in 0..<size where other != at {
          let share = all[other][at]
          for column in 0..<(2 * size) { all[other][column] -= share * all[at][column] }
        }
      }
      return all.map { Array($0[size...]) }
    }
  }
}

nonisolated extension Findings {
  /// Four months are enough to see it, and few enough that it is still the same person.
  static let window = 120

  init(
    _ log: Log, _ diary: Diary, sleep: Vital, among factors: [Factor] = Factor.allCases,
    at now: Date
  ) {
    let from = now - Double(Self.window) * 86_400
    var apart: [Date: [Double]] = [:]
    var rests: [Date: [Double]] = [:]
    for id in Set(log.workouts.flatMap { $0.entries.map(\.lift.id) }) {
      let all = log.strong(of: id).filter { !$0.isEasy && $0.date > from && $0.strength > 0 }
      // A set that was quick or slow is another exercise.
      // The first weights are careful. While every set has 4 or more left, the strength is only the
      // least it can be, and the climb from there would hide what sleep and food do.
      let some = Array(
        all.filter { $0.way == all.last?.way }
          .drop { $0.sets.allSatisfy { ($0.left ?? 0) >= 4 } }
      ).comparable
      guard some.count >= 5 else { continue }
      let days = some.map { $0.date.timeIntervalSince(some[0].date) / 86_400 }
      let x = days.reduce(0, +) / Double(days.count)
      let y = some.reduce(0) { $0 + $1.strength } / Double(some.count)
      let down = days.reduce(0) { $0 + pow($1 - x, 2) }
      guard down > 0 else { continue }
      let slope = zip(days, some).reduce(0) { $0 + ($1.0 - x) * ($1.1.strength - y) } / down
      for (at, (day, one)) in zip(days, some).enumerated() {
        let expected = y + slope * (day - x)
        guard expected > 0 else { continue }
        apart[one.date, default: []].append((one.strength / expected - 1) * 100)
        if at > 0 { rests[one.date, default: []].append(min(14, day - days[at - 1])) }
      }
    }
    func mean(_ values: [Double]) -> Double { values.reduce(0, +) / Double(values.count) }

    let calendar = Calendar.current
    let nights = Dictionary(
      sleep.days.map { (calendar.startOfDay(for: $0.date), $0.value) }, uniquingKeysWith: max)
    let whole = diary.wholeDays(Self.window + 7, before: now)
    let eaten = Dictionary(uniqueKeysWithValues: whole.map { ($0.date, $0.eaten) })
    let trend = diary.trend
    let meals = Serving.all(diary.bites.filter { !$0.isGone && $0.at > from })
      .filter { $0.nutrients.kcal >= 150 }
    self.init(
      apart.keys.sorted().map { date in
        let today = calendar.startOfDay(for: date)
        func before(_ days: Int) -> Date {
          // Today begins at one where the clock skips midnight.
          calendar.startOfDay(for: calendar.date(byAdding: .day, value: -days, to: today) ?? today)
        }
        var values: [Factor: Double] = [:]
        values[.sleep] = nights[today]
        if let kg = (trend.last { $0.date <= date } ?? trend.first)?.value {
          values[.carbs] = eaten[before(1)].map { $0.carbs / kg }
          let week = (1...7).compactMap { eaten[before($0)]?.kcal }
          if week.count >= 4 { values[.energy] = mean(week) / kg }
        }
        // Longer than a night means that a meal was not written down.
        values[.gap] = Self.gap(at: date, meals: meals, calendar: calendar)
        return Session(
          date: date, result: mean(apart[date]!),
          values: values.filter { factors.contains($0.key) }, rest: rests[date].map(mean))
      })
  }
  static func gap(at date: Date, meals: [Serving], calendar: Calendar = .current) -> Double? {
    guard let last = meals.last(where: { $0.bites[0].approximate == nil && $0.at < date })?.at
    else { return nil }
    let uncertain = meals.contains { meal in
      guard meal.bites[0].approximate != nil else { return false }
      let start = calendar.startOfDay(for: meal.at)
      guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return true }
      return start < date && end > last
    }
    let hours = date.timeIntervalSince(last) / 3600
    return !uncertain && hours <= 14 ? hours : nil
  }
}
