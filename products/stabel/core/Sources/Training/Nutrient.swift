import Foundation

/// What is in food besides energy, protein, carbohydrate, fat and fibre.
nonisolated enum Nutrient: String, Codable, CodingKeyRepresentable, CaseIterable, Sendable {
  case saturated, mono, poly, omega3, trans, cholesterol
  case sugars, freeSugars
  case a, d, e, b1, b2, niacin, b6, folate, b12, c
  case calcium, iron, zinc, copper, phosphorus, potassium, magnesium, iodine, selenium, salt
  case alcohol

  enum Group: String, CaseIterable, Sendable {
    case fat = "Fat"
    case sugar = "Sugar"
    case vitamins = "Vitamins"
    case minerals = "Minerals"
    case other = "Other"
    var all: [Nutrient] { Nutrient.allCases.filter { $0.group == self } }
  }
  var group: Group {
    switch self {
    case .saturated, .mono, .poly, .omega3, .trans, .cholesterol: .fat
    case .sugars, .freeSugars: .sugar
    case .a, .d, .e, .b1, .b2, .niacin, .b6, .folate, .b12, .c: .vitamins
    case .calcium, .iron, .zinc, .copper, .phosphorus, .potassium, .magnesium, .iodine, .selenium,
      .salt:
      .minerals
    case .alcohol: .other
    }
  }
  var name: String { facts.name }
  var unit: String { facts.unit }
  /// Its name in Matvaretabellen.
  var code: String { facts.code }
  /// Its name in Open Food Facts, which gives everything in grams.
  var key: String? { facts.key }
  private var facts: (name: String, unit: String, code: String, key: String?) {
    switch self {
    case .saturated: ("Saturated fat", "g", "Mettet", "saturated-fat")
    case .mono: ("Monounsaturated fat", "g", "Enumet", "monounsaturated-fat")
    case .poly: ("Polyunsaturated fat", "g", "Flerum", "polyunsaturated-fat")
    case .omega3: ("Omega-3", "g", "Omega-3", "omega-3-fat")
    case .trans: ("Trans fat", "g", "Trans", "trans-fat")
    case .cholesterol: ("Cholesterol", "mg", "Kolest", "cholesterol")
    case .sugars: ("All sugar", "g", "Mono+Di", "sugars")
    case .freeSugars: ("Free sugar", "g", "SUGAN", nil)
    case .a: ("Vitamin A", "µg", "Vit A RE", "vitamin-a")
    case .d: ("Vitamin D", "µg", "Vit D", "vitamin-d")
    case .e: ("Vitamin E", "mg", "Vit E", "vitamin-e")
    case .b1: ("Vitamin B1", "mg", "Vit B1", "vitamin-b1")
    case .b2: ("Vitamin B2", "mg", "Vit B2", "vitamin-b2")
    // Protein gives some too, which the figure there leaves out.
    case .niacin: ("Vitamin B3", "mg", "NIAEQ", nil)
    case .b6: ("Vitamin B6", "mg", "Vit B6", "vitamin-b6")
    case .folate: ("Vitamin B9, folate", "µg", "Folat", "vitamin-b9")
    case .b12: ("Vitamin B12", "µg", "Vit B12", "vitamin-b12")
    case .c: ("Vitamin C", "mg", "Vit C", "vitamin-c")
    case .calcium: ("Calcium", "mg", "Ca", "calcium")
    case .iron: ("Iron", "mg", "Fe", "iron")
    case .zinc: ("Zinc", "mg", "Zn", "zinc")
    case .copper: ("Copper", "mg", "Cu", "copper")
    case .phosphorus: ("Phosphorus", "mg", "P", "phosphorus")
    case .potassium: ("Potassium", "mg", "K", "potassium")
    case .magnesium: ("Magnesium", "mg", "Mg", "magnesium")
    case .iodine: ("Iodine", "µg", "I", "iodine")
    case .selenium: ("Selenium", "µg", "Se", "selenium")
    case .salt: ("Salt", "g", "NaCl", "salt")
    // It is given as a share of the volume there.
    case .alcohol: ("Alcohol", "g", "Alko", nil)
    }
  }
  /// From grams to its own unit.
  var perGram: Double { unit == "g" ? 1 : unit == "mg" ? 1000 : 1_000_000 }

  // MARK: How much is enough

  enum Goal: Hashable, Sendable { case atLeast(Double), atMost(Double) }
  /// The Norwegian reference values for adults, which follow the Nordic recommendations of 2023:
  /// Helsedirektoratet, June 2026, tables 6 and 8 to 12. Not for pregnancy or breastfeeding.
  /// When sex is not known it is the higher of the two. Some are a share of the energy, and are
  /// nothing until it is known how much is to be eaten.
  func goal(for person: Person, kcal: Double?, at now: Date) -> Goal? {
    guard let age = person.age(at: now), age >= 18 else { return nil }
    func by(_ female: Double, _ male: Double) -> Goal {
      switch person.sex {
      case .female: .atLeast(female)
      case .male: .atLeast(male)
      case nil: .atLeast(max(female, male))
      }
    }
    let mj = kcal.map { $0 * 4.184 / 1000 }
    switch self {
    case .saturated: return kcal.map { .atMost($0 * 0.1 / 9) }
    case .mono: return kcal.map { .atLeast($0 * 0.1 / 9) }
    case .poly: return kcal.map { .atLeast($0 * 0.05 / 9) }
    case .omega3: return kcal.map { .atLeast($0 * 0.01 / 9) }
    case .freeSugars: return kcal.map { .atMost($0 * 0.1 / 4) }
    case .a: return age > 70 ? by(650, 750) : by(700, 800)
    case .d: return .atLeast(age >= 75 ? 20 : 10)
    case .e: return age > 50 ? by(9, 11) : by(10, 11)
    case .b1: return mj.map { .atLeast($0 * 0.1) }
    case .b2: return .atLeast(1.6)
    case .niacin: return mj.map { .atLeast($0 * 1.6) }
    case .b6: return age > 70 ? by(1.6, 1.7) : by(1.6, 1.8)
    case .folate: return .atLeast(330)
    case .b12: return .atLeast(4)
    case .c: return by(95, 110)
    case .calcium: return .atLeast(age < 25 ? 1000 : 950)
    case .iron: return age > 70 ? by(7, 9) : age > 50 ? by(8, 9) : by(15, 9)
    case .zinc: return age > 70 ? by(9.3, 12.1) : age > 50 ? by(9.5, 12.4) : by(9.7, 12.7)
    case .copper: return .atLeast(0.9)
    case .phosphorus: return .atLeast(age < 25 ? 550 : 520)
    case .potassium: return .atLeast(3500)
    case .magnesium: return by(300, 350)
    case .iodine: return .atLeast(150)
    case .selenium: return age > 70 ? by(75, 85) : by(75, 90)
    case .salt: return .atMost(5.75)
    case .trans, .cholesterol, .sugars, .alcohol: return nil
    }
  }
}

nonisolated extension Diary {
  /// What was eaten on the whole days of the last week, and how many they are.
  func week(at now: Date) -> (bites: [Bite], days: Int) {
    let days = wholeDays(7, before: now)
    return (days.flatMap { eaten(on: $0.date) }, days.count)
  }
  /// What there was least of in the last week, against what is recommended. Four whole days are
  /// the least that say it, and what many foods say nothing about is left out. So is the split of
  /// fat, as nobody lacks it.
  func lowest(_ count: Int = 3, at now: Date) -> [Nutrient] {
    let (bites, days) = week(at: now)
    guard days >= 4 else { return [] }
    let shares: [(nutrient: Nutrient, share: Double)] = Nutrient.allCases.compactMap { one in
      guard one != .mono, one != .poly,
        case .atLeast(let goal) = one.goal(for: person, kcal: targets?.kcal, at: now),
        goal > 0
      else { return nil }
      let content = Intake.of(one, in: bites)
      let share = content.amount / Double(days) / goal
      return content.known >= 0.9 && share < 0.9 ? (one, share) : nil
    }
    return shares.sorted { $0.share < $1.share }.prefix(count).map(\.nutrient)
  }
  /// Gives the foods that lack it the rest of what is in them, by their id. The figures that are
  /// there stay as they are.
  mutating func fill(from known: [String: Edible]) {
    let mine = Dictionary(foods.map { ($0.id, $0) }) { $1 }
    for at in bites.indices where bites[at].food.more == nil {
      let id = bites[at].food.id
      bites[at].food.more = mine[id]?.more ?? known[id]?.more
    }
  }
}

/// How much of a nutrient there is, and how much of the food says so.
nonisolated struct Intake: Hashable, Sendable {
  var amount = 0.0
  /// The share of the energy that comes from foods where it is known.
  var known = 0.0
  /// Some foods do not say, so there may be more.
  var isLeast: Bool { known < 0.98 }

  static func of(_ nutrient: Nutrient, in bites: [Bite]) -> Self {
    of(bites) { $0.more?[nutrient] }
  }
  static func fibre(in bites: [Bite]) -> Self { of(bites, \.per100.fibre) }
  /// `per100` is nothing for a food that does not say.
  private static func of(_ bites: [Bite], _ per100: (Edible) -> Double?) -> Self {
    let kcal = bites.reduce(0) { $0 + max(1, $1.nutrients.kcal) }
    return bites.reduce(into: Self()) { sum, bite in
      guard let one = per100(bite.food) else { return }
      sum.amount += one * bite.grams / 100
      sum.known += max(1, bite.nutrients.kcal) / kcal
    }
  }
}

nonisolated extension Edible {
  /// Worth suggesting to someone who has not eaten it. Not meat, fish or beans that must be cooked,
  /// and not liver: one helping has more vitamin A than the most that is safe in a day, 3000 µg.
  fileprivate var isAdvisable: Bool {
    let isUncooked = name.contains(", raw") || name.contains("uncooked")
    return !(isUncooked && per100.protein > 10) && (more?[.a] ?? 0) * helping / 100 <= 3000
      && !Self.wrong.contains(id)
  }
  /// Roasted goose has nine times the minerals of raw goose in the table, which can not be right.
  private static let wrong: Set = ["03.245"]
}
nonisolated extension [Edible] {
  /// The foods with most of it in one helping, one of each kind. Those eaten before come first.
  func rich(in nutrient: Nutrient, before: Set<String>, _ count: Int = 6) -> [Edible] {
    var kinds: Set<String> = []
    func much(_ food: Edible) -> Double { (food.more?[nutrient] ?? 0) * food.helping / 100 }
    let all = filter {
      $0.kind != nil && much($0) > 0 && $0.per100.kcal * $0.helping / 100 <= 500
        // A helping that is only a guess says nothing about what is dry or raw.
        && (before.contains($0.id)
          || $0.isAdvisable && $0.portions.contains { $0.name == "portion" })
    }.sorted { much($0) > much($1) }
    let most = all.first.map(much) ?? 0
    let mine = all.filter { before.contains($0.id) && much($0) >= most * 0.1 }.prefix(count / 2)
    return Array(
      (mine + all).filter { kinds.insert($0.kind!).inserted }.prefix(count)
    ).sorted { much($0) > much($1) }
  }
}
