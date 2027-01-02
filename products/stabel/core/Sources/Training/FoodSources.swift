import Foundation

/// The Norwegian food composition table: Matvaretabellen, Norwegian Food Safety Authority,
/// CC BY 4.0. The names, the energy, the nutrients and the portions are kept, and what kind of
/// food each is.
nonisolated enum FoodTable {
  static let url = URL(string: "https://www.matvaretabellen.no/api/en/foods.json")!
  /// The same foods with their Norwegian names.
  static let norwegian = URL(string: "https://www.matvaretabellen.no/api/nb/foods.json")!

  private struct Answer: Decodable {
    struct Amount: Decodable { var quantity: Double? }
    struct Part: Decodable { var nutrientId: String, quantity: Double? }
    struct Portion: Decodable { var portionName: String, quantity: Double }
    struct Share: Decodable { var percent: Double? }
    struct Food: Decodable {
      var foodId: String, foodName: String, foodGroupId: String, latinName: String?
      var searchKeywords: [String]?, calories: Amount
      var constituents: [Part], portions: [Portion]
      var ediblePart: Share?
    }
    var foods: [Food]
  }
  private struct Names: Decodable {
    struct Food: Decodable { var foodId: String, foodName: String, searchKeywords: [String]? }
    var foods: [Food]
  }
  static func read(_ data: Data, norwegian: Data, _ kinds: FoodKinds) throws -> [Edible] {
    let names = Dictionary(
      try JSONDecoder().decode(Names.self, from: norwegian).foods.map {
        ($0.foodId, [$0.foodName] + ($0.searchKeywords ?? []))
      }
    ) { first, _ in first }
    return try JSONDecoder().decode(Answer.self, from: data).foods.compactMap { food in
      func amount(_ id: String) -> Double? {
        food.constituents.first { $0.nutrientId == id }?.quantity
      }
      // A food without all four cannot be counted. Fibre may be unknown.
      guard let kcal = food.calories.quantity, let protein = amount("Protein"),
        let carbs = amount("Karbo"), let fat = amount("Fett")
      else { return nil }
      let name = food.foodName.trimmingCharacters(in: .whitespacesAndNewlines)
      let words =
        (names[food.foodId] ?? []) + (food.searchKeywords ?? []) + [food.latinName ?? ""]
      return Edible(
        id: food.foodId, name: name,
        words: words.filter { !$0.isEmpty }.joined(separator: ", "),
        per100: Nutrients(
          kcal: kcal, protein: protein, carbs: carbs, fat: fat, fibre: amount("Fiber")),
        more: Dictionary(
          uniqueKeysWithValues: Nutrient.allCases.compactMap { one in
            amount(one.code).map { (one, $0) }
          }),
        portions: food.portions.map { .init(name: $0.portionName, grams: $0.quantity) },
        kind: kinds.kind(named: name) ?? kinds.kind(inGroup: food.foodGroupId),
        outer: outer(food.foodId, group: food.foodGroupId, edible: food.ediblePart?.percent))
    }
  }

  /// Only where much is thrown away and the food is often weighed with it. Not fish and most
  /// vegetables, which are mostly cut before they are weighed.
  private static func outer(_ id: String, group: String, edible: Double?) -> Edible.Outer? {
    guard let edible, edible < 90 else { return nil }
    func isIn(_ groups: String...) -> Bool {
      groups.contains { group == $0 || group.hasPrefix($0 + ".") }
    }
    let part: Edible.Outer.Part? =
      // Coconut is among the fruit, but has a shell.
      if id == "06.769" {
        .shell
      } else if id == "06.772" {
        // Rosehip. Its skin is what is eaten.
        .seeds
      } else if isIn("13.2") || id == "06.524" {
        .peel
      } else if isIn("13.1", "13.3") || ["06.556", "06.611"].contains(id) {
        .stones
      } else if isIn("14.2", "2") || isIn("4.3") && !["04.302", "04.262"].contains(id) {
        .shell
      } else if isIn("3.1", "3.2", "3.3", "3.4", "3.10") {
        .bone
      } else if id == "06.044" {
        .cob
      } else {
        nil
      }
    return part.map { Edible.Outer(part: $0, edible: edible) }
  }
}

/// Products by barcode: Open Food Facts, Open Database License. Anyone can write in it, so what it
/// says is shown before it is logged.
nonisolated enum Products {
  static func url(_ code: String) -> URL? {
    guard (8...14).contains(code.count), code.allSatisfy({ $0.isASCII && $0.isNumber }) else {
      return nil
    }
    let fields =
      "product_name,product_name_en,brands,nutriments,serving_quantity,product_quantity,image_front_small_url,categories_tags"
    return URL(
      string: "https://world.openfoodfacts.org/api/v2/product/\(code).json?fields=\(fields)")
  }

  /// It gives the same field as a number for one product and as text for another.
  private struct Number: Decodable {
    var value: Double?
    init(from decoder: any Decoder) throws {
      let one = try decoder.singleValueContainer()
      value = (try? one.decode(Double.self)) ?? (try? one.decode(String.self)).flatMap(Double.init)
    }
  }
  private struct Answer: Decodable {
    struct Product: Decodable {
      var product_name: String?, product_name_en: String?, brands: String?
      var nutriments: [String: Number]?, serving_quantity: Number?, product_quantity: Number?
      var image_front_small_url: String?, categories_tags: [String]?
    }
    var product: Product?
  }
  /// The product, with nothing for its energy or nutrients when they are not all given.
  static func read(_ data: Data, code: String, _ kinds: FoodKinds) throws -> (
    name: String, food: Edible?
  )? {
    guard let product = try JSONDecoder().decode(Answer.self, from: data).product else {
      return nil
    }
    let names = [product.product_name_en, product.product_name].compactMap(\.self)
    let brand = product.brands?.split(separator: ",").first.map(String.init)
    let name = [names.first { !$0.isEmpty }, brand].compactMap(\.self).joined(separator: ", ")
    func amount(_ key: String) -> Double? { product.nutriments?[key + "_100g"]?.value }
    guard let kcal = amount("energy-kcal"), let protein = amount("proteins"),
      let carbs = amount("carbohydrates"), let fat = amount("fat"), !name.isEmpty,
      // 100 g of pure fat is 900 kcal, so more is a mistake.
      (0...900).contains(kcal), protein + carbs + fat <= 105
    else { return (name, nil) }
    let portions = [("portion", product.serving_quantity), ("pack", product.product_quantity)]
      .compactMap { name, grams in
        grams?.value.flatMap { $0 > 0 ? Edible.Portion(name: name, grams: $0) : nil }
      }
    // The narrowest category is last, as in "en:dairies", "en:yogurts", "en:greek-style-yogurts".
    let categories = (product.categories_tags ?? []).reversed().compactMap { tag in
      tag.hasPrefix("en:") ? tag.dropFirst(3).replacing("-", with: " ") : nil
    }
    var more = Dictionary(
      uniqueKeysWithValues: Nutrient.allCases.compactMap { one in
        one.key.flatMap(amount).map { (one, ($0 * one.perGram * 1000).rounded() / 1000) }
      })
    // It is given in per cent of the volume, and a millilitre is 0.789 g.
    more[.alcohol] = amount("alcohol").map { ($0 * 7.89).rounded() / 10 }
    return (
      name,
      Edible(
        id: "off:" + code, name: name,
        per100: Nutrients(
          kcal: kcal, protein: protein, carbs: carbs, fat: fat, fibre: amount("fiber")),
        more: more, portions: portions,
        picture: product.image_front_small_url.flatMap { URL(string: $0) }
          .flatMap { $0.scheme == "https" ? $0 : nil },
        kind: categories.lazy.compactMap { kinds.kind(named: String($0)) }.first
          ?? kinds.kind(named: name))
    )
  }
}

nonisolated extension [Edible] {
  /// The foods with every word in their names or in what they are, so "fish" finds salmon. What was
  /// eaten before comes first, then what begins with it, then the shortest name, which is mostly the
  /// plainest. When few are found, those that mean nearly the same come last.
  func search(
    _ text: String, before: Set<String>, _ kinds: FoodKinds, _ count: Int = 40
  ) -> [Edible] {
    func plain(_ text: String) -> String {
      text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
    func begins(_ word: String, in text: String) -> Bool {
      text.split { !$0.isLetter && !$0.isNumber }.contains { $0.hasPrefix(word) }
    }
    let words = plain(text).split(separator: " ").map(String.init)
    guard let first = words.first else { return [] }
    // The kinds that say each word, themselves or by what they are one of.
    let about = words.map { word in
      Set(
        kinds.all.filter { kind in
          word.count > 2
            && kinds.line(kind.id).contains { $0.names.contains { begins(word, in: plain($0)) } }
        }.map(\.id))
    }
    func rank(_ food: Edible, _ place: Int) -> (Int, Int, Int, String) {
      (before.contains(food.id) ? 0 : 1, place, food.name.count, food.name)
    }
    let found = compactMap { food -> (food: Edible, rank: (Int, Int, Int, String))? in
      let name = plain(food.name)
      // The first of the other words is its Norwegian name.
      let other = plain(food.words ?? "")
      let all = name + ", " + other
      if words.allSatisfy(all.contains) {
        let starts = words.allSatisfy { begins($0, in: all) }
        return (
          food, rank(food, name.hasPrefix(first) || other.hasPrefix(first) ? 0 : starts ? 1 : 2)
        )
      }
      guard let kind = food.kind,
        zip(words, about).allSatisfy({ all.contains($0) || $1.contains(kind) })
      else { return nil }
      return (food, rank(food, 3))
    }
    .sorted { $0.rank < $1.rank }.map(\.food)
    guard found.count < 5, let near = kinds.kind(meaning: text) else {
      return Array(found.prefix(count))
    }
    let known = Set(found.map(\.id))
    let close = filter { food in
      !known.contains(food.id)
        && food.kind.map { kinds.line($0).contains { $0.id == near } } == true
    }
    .sorted { rank($0, 4) < rank($1, 4) }
    return Array((found + close).prefix(count))
  }
}

nonisolated extension [Edible] {
  /// What 100 ml of a kind weighs in grams, as the food table has it. It has 90 g for oil. A decilitre
  /// of berries or oats is half air, and what is sold by volume with such a name is a drink of it.
  func weight(ofVolume kind: String) -> Double? {
    guard ["oil", "ice-cream", "honey", "ketchup"].contains(kind) else { return nil }
    let all = grams(of: kind, in: ["decilitre"])["decilitre"] ?? []
    return all.count < 2 ? nil : all[(all.count - 1) / 2]
  }
  /// The sizes a kind of food is mostly eaten in, such as a glass or a piece, to choose between. The
  /// smallest comes first. One that differs much between foods of the kind is left out. There are none
  /// when `kcal` in 100 g says that it is a syrup or a powder, which is mixed before it is eaten.
  func helpings(of kind: String, kcal: Double?) -> [Edible.Portion] {
    let usual = filter { $0.isTable(kind) }.map(\.per100.kcal).sorted()
    guard !usual.isEmpty else { return [] }
    let middle = usual[usual.count / 2]
    if let kcal, kcal > Swift.max(middle * 2, middle + 50) { return [] }
    // A cup is a small pack of butter here and a whole tub of cream, and a glass of sauce is the jar.
    let names = [
      "portion", "glass (small)", "glass", "glass (large)", "slice", "pcs", "tablespoon", "box",
      "box (small)",
    ].filter { kind != "sauce" || $0 != "glass" }
    let all = grams(of: kind, in: Set(names)).filter {
      $0.value.count >= 2 && $0.value[$0.value.count * 3 / 4] <= $0.value[$0.value.count / 4] * 1.6
    }
    // Those that most of the foods have, and the most common name when two weigh the same.
    var seen: Set<Double> = []
    return all.sorted { ($0.value.count, $1.key) > ($1.value.count, $0.key) }
      .map { Edible.Portion(name: $0.key, grams: $0.value[($0.value.count - 1) / 2]) }
      .filter { seen.insert($0.grams).inserted }.prefix(4).sorted { $0.grams < $1.grams }
  }
  private func grams(of kind: String, in names: Set<String>) -> [String: [Double]] {
    let all = lazy.filter { $0.isTable(kind) }.flatMap(\.portions).filter {
      names.contains($0.name)
    }
    return Dictionary(grouping: all, by: \.name).mapValues { $0.map(\.grams).sorted() }
  }
}
nonisolated extension Edible {
  fileprivate func isTable(_ kind: String) -> Bool { source == .table && self.kind == kind }
}
