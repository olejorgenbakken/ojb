import Foundation

/// Energy in kcal, the rest in grams.
nonisolated struct Nutrients: Codable, Hashable, Sendable {
  var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0
  /// Nothing when the source does not say, which is not the same as none.
  var fibre: Double?

  static func + (a: Self, b: Self) -> Self {
    Self(
      kcal: a.kcal + b.kcal, protein: a.protein + b.protein, carbs: a.carbs + b.carbs,
      fat: a.fat + b.fat,
      fibre: a.fibre == nil && b.fibre == nil ? nil : (a.fibre ?? 0) + (b.fibre ?? 0))
  }
  static func * (a: Self, by: Double) -> Self {
    Self(
      kcal: a.kcal * by, protein: a.protein * by, carbs: a.carbs * by, fat: a.fat * by,
      fibre: a.fibre.map { $0 * by })
  }

  /// Whether a day had what the plan asks for: the energy within a tenth of it, over or under, and
  /// nine tenths of the protein. The limits are ours. More than the target is never too much for
  /// somebody who is underweight.
  func meets(_ target: Nutrients, energy: Bool, protein: Bool, mayBeMore: Bool = false) -> Bool {
    (!energy
      || (kcal >= target.kcal * 0.9 && (mayBeMore || kcal <= target.kcal * 1.1)))
      && (!protein || self.protein >= target.protein * 0.9)
  }
  /// Where the energy is from. What the three do not explain, such as alcohol, is the rest. A little
  /// is only rounding, and is shared between them.
  var sources: (protein: Double, carbs: Double, fat: Double, rest: Double) {
    let sum = protein * 4 + carbs * 4 + fat * 9
    guard kcal > 0, sum > 0 else { return (0, 0, 0, max(0, kcal)) }
    let rest = kcal - sum > kcal * 0.05 ? kcal - sum : 0
    let by = (kcal - rest) / sum
    return (protein * 4 * by, carbs * 4 * by, fat * 9 * by, rest)
  }

  /// The energy that is said, when it is far from what the contents give. It is then mostly in kJ
  /// or a slip. The factors are those of EU 1169/2011. Sweeteners and rounding stay inside the
  /// limit, which is our own judgement.
  func odd(alcohol: Double = 0) -> (kcal: Double, isKJ: Bool)? {
    let sum = protein * 4 + carbs * 4 + fat * 9 + (fibre ?? 0) * 2 + alcohol * 7
    guard abs(kcal - sum) > max(30, sum * 0.25) else { return nil }
    return (sum, sum > 5 && (3.5...4.9).contains(kcal / sum))
  }
}

/// Something that can be eaten, as its source describes it.
nonisolated struct Edible: Codable, Hashable, Identifiable, Sendable {
  struct Portion: Codable, Hashable, Sendable { var name: String, grams: Double }
  enum Source: Sendable { case table, product, own }

  /// The number in the food table, "off:" and the barcode for a product from Open Food Facts, or
  /// "own:" and anything for one that was typed in.
  var id: String
  var name: String
  /// Other words it can be found by, with its Norwegian and Latin names.
  var words: String?
  var per100: Nutrients
  /// The rest of what is in 100 g. One that is missing is not known, which is not the same as none.
  var more: [Nutrient: Double]?
  var portions: [Portion] = []
  /// The front of the pack, for a product from Open Food Facts.
  var picture: URL?
  /// What it is, as in library/kinds.json. Nothing when its name is all there is to go by.
  var kind: String?
  /// What is thrown away of it, when that is enough to matter for a weight of the whole food.
  var outer: Outer?

  struct Outer: Codable, Hashable, Sendable {
    enum Part: String, Codable, Sendable { case peel, seeds, stones, shell, bone, cob }
    var part: Part
    /// How much of the whole is eaten, in per cent.
    var edible: Double
    /// What is eaten of a food that weighs this much with it.
    func eaten(of grams: Double) -> Double { grams * edible / 100 }
  }

  var source: Source {
    id.hasPrefix("off:") ? .product : id.hasPrefix("own:") ? .own : .table
  }
  var isPlainWater: Bool { kind == "water" && per100.kcal == 0 }
  /// What one helping most likely is, before any of it has been eaten.
  var helping: Double {
    (portions.first { $0.name == "portion" } ?? portions.first { $0.grams >= 40 })?.grams ?? 100
  }
}

/// Something that was eaten. It keeps its own copy of the food, so the past never changes.
nonisolated struct Bite: Codable, Hashable, Identifiable, Sendable {
  struct Approximate: Codable, Hashable, Sendable {
    enum Period: String, Codable, CaseIterable, Sendable {
      case morning, midday, evening, unknown

      var begins: Int {
        switch self {
        case .morning: 4
        case .midday: 10
        case .evening: 16
        case .unknown: 0
        }
      }
      var hour: Int {
        switch self {
        case .morning: 8
        case .midday, .unknown: 12
        case .evening: 18
        }
      }
      func date(on day: Date, now: Date, calendar: Calendar = .current) -> Date? {
        let today = calendar.startOfDay(for: now)
        let selected = calendar.startOfDay(for: day)
        guard selected <= today else { return nil }
        if selected == today && calendar.component(.hour, from: now) < begins { return nil }
        guard let time = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) else {
          return nil
        }
        return selected == today ? min(time, now) : time
      }
    }
    var group: UUID
    var period: Period

    static func resolve(
      _ period: Period, on day: Date, previous: Self?, previousDate: Date?, now: Date,
      calendar: Calendar = .current
    ) -> (date: Date, approximate: Self)? {
      guard let time = period.date(on: day, now: now, calendar: calendar) else { return nil }
      if let previous, previous.period == period, let previousDate, previousDate <= now,
        calendar.isDate(previousDate, inSameDayAs: day)
      {
        return (previousDate, previous)
      }
      return (time, .init(group: UUID(), period: period))
    }
  }
  var id = UUID()
  var at: Date, food: Edible, grams: Double
  var changed: Date
  var isGone = false
  var approximate: Approximate?
  init(_ food: Edible, _ grams: Double, at: Date) {
    (self.food, self.grams, self.at, changed) = (food, grams, at, at)
  }
  var nutrients: Nutrients { food.per100 * (grams / 100) }
}

nonisolated extension Edible {
  /// The food without how it was made.
  var short: String { String(name.prefix { $0 != "," }) }
}
/// What was eaten together. It always holds something.
nonisolated struct Serving: Hashable, Identifiable, Sendable {
  var bites: [Bite]
  var id: UUID { bites[0].id }
  var at: Date { bites[0].at }
  var nutrients: Nutrients { bites.reduce(Nutrients()) { $0 + $1.nutrients } }
  var foods: Set<String> { Set(bites.map(\.food.id)) }
  /// What is in it.
  var name: String {
    bites.enumerated().map { at, bite in
      let name = bite.food.short
      // "BBQ sauce" keeps its capitals.
      guard at > 0, name.dropFirst().first?.isUppercase == false else { return name }
      return name.prefix(1).lowercased() + name.dropFirst()
    }.formatted(.list(type: .and))
  }

  /// All of it at another time. What was eaten a little after the rest still is, when it is known.
  func moved(to date: Date, _ approximate: Bite.Approximate?, now: Date) -> [Bite] {
    bites.map { bite in
      var bite = bite
      let isApart = approximate == nil && bite.approximate == nil
      let after = isApart ? bite.at.timeIntervalSince(at) : 0
      (bite.at, bite.approximate) = (min(now, date + after), approximate)
      return bite
    }
  }
  /// What was eaten within half an hour of each other is one meal.
  static func all(_ bites: [Bite]) -> [Serving] {
    let known = bites.filter { $0.approximate == nil }.reduce(into: [Serving]()) { plates, bite in
      if let last = plates.last?.bites.last, bite.at.timeIntervalSince(last.at) <= 1800 {
        plates[plates.count - 1].bites.append(bite)
      } else {
        plates.append(Serving(bites: [bite]))
      }
    }
    let uncertain = Dictionary(grouping: bites.filter { $0.approximate != nil }) {
      $0.approximate!.group
    }.values.map { Serving(bites: $0) }
    return (known + uncertain).sorted {
      ($0.at, $0.id.uuidString) < ($1.at, $1.id.uuidString)
    }
  }
}

nonisolated struct Weighing: Codable, Hashable, Identifiable, Sendable {
  var id = UUID()
  var at: Date, kg: Double
  /// It is read again from Health each time, so one that is removed there is removed here.
  var isFromHealth = false
  /// It came from Health, and this app had put it there, as after the app was installed again.
  var isOurs: Bool?
  /// When it was corrected. Health keeps the old figure without a newer date.
  var changed: Date?
  /// One from another app is corrected there.
  var canChange: Bool { !isFromHealth || isOurs == true }
}

/// Something the body does every day or night: sleep, steps, pulse, heart rate variability.
nonisolated struct Vital: Hashable, Sendable {
  struct Day: Hashable, Identifiable, Sendable {
    var date: Date, value: Double
    var id: Date { date }
  }
  /// The oldest first, and none for a day without a figure.
  var days: [Day] = []

  /// The figures of whole calendar days, up to yesterday. Sleep is there for today too, as the night
  /// is over. `skipping` leaves out the newest.
  func values(_ count: Int, at now: Date, withToday: Bool = false, skipping: Int = 0) -> [Double] {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: now)
    let end = (withToday ? 1 : 0) - skipping
    guard let from = calendar.date(byAdding: .day, value: end - count, to: today),
      let to = calendar.date(byAdding: .day, value: end, to: today)
    else { return [] }
    // Today begins at one where the clock skips midnight.
    let (first, last) = (calendar.startOfDay(for: from), calendar.startOfDay(for: to))
    return days.filter { $0.date >= first && $0.date < last }.map(\.value)
  }
  /// The average of the last days. Three days are the least that say it.
  func average(_ count: Int, at now: Date, withToday: Bool = false) -> Double? {
    let some = values(count, at: now, withToday: withToday)
    return some.count < 3 ? nil : some.reduce(0, +) / Double(some.count)
  }
  /// What it mostly is, from the four weeks before this one. Two weeks are the least that say it.
  func usual(at now: Date) -> ClosedRange<Double>? {
    let old = values(28, at: now, skipping: 7)
    guard old.count >= 14 else { return nil }
    let mean = old.reduce(0, +) / Double(old.count)
    let spread = (old.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(old.count)).squareRoot()
    return mean - spread...mean + spread
  }
}

/// Something that would help now, with figures.
nonisolated enum Advice: Hashable, Sendable {
  case weigh(days: Int?)
  /// Some of the food is not written down.
  case unwritten
  case protein(average: Int, target: Int)
  case fibre(average: Int, target: Int)
  case sleep(hours: Double)
  /// Most nights begin within this many minutes of the usual time.
  case bedtime(minutes: Int)
  /// Sessions with strength in the last week.
  case train(sessions: Int)
  case cardio(minutes: Int, target: Int)
  case steps(average: Int, target: Int)

  /// The hours are our own judgement. Most of the advice is on a week, and fits any hour.
  func fits(_ hour: Int) -> Bool {
    switch self {
    case .weigh: (4..<11).contains(hour)
    case .sleep, .bedtime: Self.isEvening(hour)
    default: true
    }
  }
  /// Until the night is over.
  static func isEvening(_ hour: Int) -> Bool { hour >= 17 || hour < 4 }
}
