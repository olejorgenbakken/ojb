import Foundation

/// A meal that was saved, to log again with one tap. The times of its bites mean nothing.
nonisolated struct Dish: Codable, Hashable, Identifiable, Sendable {
  var id = UUID()
  var name: String
  var bites: [Bite]
  var last: [UUID]?
  /// How many equal portions the foods make. Nothing is one.
  var makes: Int?
  private var portions: Int { makes.flatMap { (2...50).contains($0) ? $0 : nil } ?? 1 }
  var foods: Set<String> { Set(bites.map(\.food.id)) }
  /// One portion of it, or a part of one or several.
  func portion(_ share: Double = 1) -> [Bite] {
    let part = share / Double(portions)
    guard part != 1 else { return bites }
    return bites.map { bite in
      let grams = bite.grams * part
      let fine: Double = grams < 1 ? 100 : grams < 10 ? 10 : 1
      var bite = bite
      bite.grams = (grams * fine).rounded() / fine
      return bite
    }
  }
  /// The same again, as new in the log.
  func served(_ share: Double = 1, at date: Date) -> [Bite] {
    portion(share).map { Bite($0.food, $0.grams, at: date) }
  }
}

/// Food that is eaten again, as it would be logged now.
nonisolated struct Again: Hashable, Identifiable, Sendable {
  enum Kind { case favourite, usual, saved }
  var id: String
  var kind: Kind
  /// A saved meal is as it was saved, also when something else was eaten last.
  var dish: Dish
  /// What is shown, and what is logged without opening it.
  var bites: [Bite]
  /// They are what was eaten last, and not what was saved.
  var isLast = false
}

nonisolated extension Diary {
  /// The favourites first, then what is usual at this hour, and then the other saved meals by name.
  func again(at now: Date, favourites: [Edible]) -> [Again] {
    func row(_ dish: Dish) -> Again {
      let last = lastBites(of: dish)
      return Again(
        id: dish.id.uuidString, kind: .saved, dish: dish,
        bites: last.isEmpty ? dish.portion() : last, isLast: !last.isEmpty)
    }
    let pinned = favourites.map { food in
      let bites = [Bite(food, grams(of: food), at: now)]
      return Again(
        id: food.id, kind: .favourite, dish: Dish(name: food.name, bites: bites), bites: bites)
    }
    let ids = Set(favourites.map(\.id))
    let usual = usual(at: now, 4).compactMap { plate -> Again? in
      if let saved = dish(plate) { return row(saved) }
      if plate.foods.count == 1, plate.foods.isSubset(of: ids) { return nil }
      return Again(
        id: plate.foods.sorted().joined(separator: "+"), kind: .usual,
        dish: Dish(name: plate.name, bites: plate.bites), bites: plate.bites)
    }
    let rest = dishes.map(row).filter { saved in !usual.contains { $0.id == saved.id } }
      .sorted { $0.dish.name.localizedStandardCompare($1.dish.name) == .orderedAscending }
    return pinned + usual + rest
  }
  mutating func save(_ dish: Dish) {
    if let at = dishes.firstIndex(where: { $0.id == dish.id }) {
      var updated = dish
      let isSame = dishes[at].bites == dish.bites && dishes[at].makes == dish.makes
      updated.last = isSame ? dishes[at].last : nil
      dishes[at] = updated
    } else {
      dishes.append(dish)
    }
  }
  func lastBites(of dish: Dish) -> [Bite] {
    guard let ids = dish.last, ids.allSatisfy({ id in bites.contains { $0.id == id } }) else {
      return []
    }
    return ids.compactMap { id in bites.first { $0.id == id && !$0.isGone } }
  }
  mutating func remember(_ ids: [UUID]?, for id: UUID) {
    if let at = dishes.firstIndex(where: { $0.id == id }) {
      dishes[at].last = ids
    }
  }
  /// The saved meal with the same foods.
  func dish(_ plate: Serving) -> Dish? { dishes.first { $0.foods == plate.foods } }

  // MARK: Servings

  /// The sizes one serving can have: one's own when there are any, or else what the source says.
  func portions(of food: Edible) -> [Edible.Portion] { servings[food.id] ?? food.portions }
  mutating func set(_ portions: [Edible.Portion], for food: Edible) {
    let good = portions.filter { !$0.name.isEmpty && $0.grams > 0 }
    servings[food.id] = good == food.portions ? nil : good
  }
  /// The amount as servings, when it is a whole or a half number of them. The fewest come first.
  func count(_ grams: Double, of food: Edible) -> (portion: Edible.Portion, count: Double)? {
    portions(of: food).compactMap { portion in
      let count = grams / portion.grams
      let half = (count * 2).rounded() / 2
      return (0.5...20).contains(half) && abs(count - half) < 0.001 ? (portion, half) : nil
    }
    .min {
      ($0.1.truncatingRemainder(dividingBy: 1), $0.1) < (
        $1.1.truncatingRemainder(dividingBy: 1), $1.1
      )
    }
  }

  // MARK: Corrections

  /// Puts new figures in the place of a food's old ones, in the library and in saved meals. The
  /// bites to change are given back, since they have to be sent on as well.
  mutating func correct(_ old: String, _ new: Edible) -> [Bite] {
    foods.removeAll { $0.id == new.id }
    foods.append(new)
    if new.id != old, let own = servings[old] { servings[new.id] = own }
    if new.id != old, favourites.contains(old) {
      favourites = favourites.map { $0 == old ? new.id : $0 }
      var seen: Set<String> = []
      favourites = favourites.filter { seen.insert($0).inserted }
    }
    for (at, dish) in dishes.enumerated() {
      for (place, bite) in dish.bites.enumerated() where bite.food.id == old {
        dishes[at].bites[place].food = new
        dishes[at].last = nil
      }
    }
    return bites.filter { $0.food.id == old && !$0.isGone }.map {
      var bite = $0
      bite.food = new
      return bite
    }
  }
}
