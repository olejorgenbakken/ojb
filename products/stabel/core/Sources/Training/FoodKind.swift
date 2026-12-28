import Foundation
#if canImport(NaturalLanguage)
  import NaturalLanguage
#endif

/// A kind of food: its icon, what it is called and what it is one of, as salmon is a fatty fish.
nonisolated struct FoodKind: Decodable, Hashable, Identifiable, Sendable {
  var id: String, icon: String
  /// In English and Norwegian.
  var names: [String]
  var `is`: String?
  /// The groups in the food table where a food is this when its name does not say more.
  var groups: [String]?
}

/// Knows what a food is from its name. Only the names in library/kinds.json are certain, so the
/// meaning of a word is used only where they say nothing.
nonisolated struct FoodKinds: Sendable {
  let all: [FoodKind]
  private let byID: [String: FoodKind]
  private let byName: [String: String]
  private let byGroup: [String: String]
  init(_ all: [FoodKind] = []) {
    self.all = all
    byID = Dictionary(all.map { ($0.id, $0) }) { first, _ in first }
    byName = Dictionary(
      all.flatMap { one in one.names.map { (Self.words($0).joined(separator: " "), one.id) } }
    ) {
      first, _ in first
    }
    byGroup = Dictionary(all.flatMap { one in (one.groups ?? []).map { ($0, one.id) } }) {
      first, _ in first
    }
  }
  init(from file: URL) throws {
    self.init(try JSONDecoder().decode([FoodKind].self, from: Data(contentsOf: file)))
  }
  subscript(id: String) -> FoodKind? { byID[id] }

  /// This and what it is one of, the closest first.
  func line(_ id: String) -> [FoodKind] {
    var line: [FoodKind] = []
    var next = byID[id]
    while let one = next, !line.contains(one) {
      line.append(one)
      next = one.is.flatMap { byID[$0] }
    }
    return line
  }

  /// In lower case and one of each, so "Tomatoes" is "tomato".
  private static func words(_ name: String) -> [String] {
    name.lowercased().split { $0 == " " || $0 == "," || $0 == "(" || $0 == ")" || $0 == "/" }
      .map { word in
        if word.count > 4, word.hasSuffix("ies") { return word.dropLast(3) + "y" }
        if word.hasSuffix("oes") { return String(word.dropLast(2)) }
        return String(word.count > 3 && word.hasSuffix("s") ? word.dropLast() : word)
      }
  }
  /// "Pork, bacon" has its own. Then the last words say what it is, as blueberry jam is a jam, and
  /// then the first, as in "Egg white".
  func kind(named name: String) -> String? {
    if name.contains(",") {
      let whole = Self.words(name)
      for count in stride(from: whole.count, to: 1, by: -1) {
        let some = whole.prefix(count).joined(separator: " ")
        if let id = byName[some], byID[id]?.names.contains(where: { $0.contains(",") }) == true {
          return id
        }
      }
    }
    let base = Self.words(String(name.prefix { $0 != "," && $0 != "(" }))
    if let whole = byName[base.joined(separator: " ")] { return whole }
    // What it lies in or comes with is not what it is.
    let head = base.prefix { !["with", "without", "in", "from", "for", "med", "i"].contains($0) }
    for count in stride(from: head.count, to: 0, by: -1) {
      if let id = byName[head.suffix(count).joined(separator: " ")] { return id }
    }
    // Norwegian writes it as one word, and the last part says what it is, as in "kornbrød".
    if let last = head.last {
      for start in last.indices.dropFirst(2) where last[start...].count > 2 {
        if let id = byName[String(last[start...])] { return id }
      }
    }
    for count in stride(from: head.count, to: 0, by: -1) {
      if let id = byName[head.prefix(count).joined(separator: " ")] { return id }
    }
    return nil
  }
  /// "1.4.7" is also in "1.4" and in "1".
  func kind(inGroup group: String) -> String? {
    var parts = group.split(separator: ".")
    while !parts.isEmpty {
      if let id = byGroup[parts.joined(separator: ".")] { return id }
      parts.removeLast()
    }
    return nil
  }
  /// The kind whose name means nearly the same, by the word meanings that come with the system. They
  /// are for English only.
  func kind(meaning text: String) -> String? {
    #if canImport(NaturalLanguage)
      guard let meanings = NLEmbedding.wordEmbedding(for: .english),
        let word = text.lowercased().prefix(while: { $0 != "," }).split(separator: " ").last
          .map(String.init), word.count > 2, meanings.contains(word)
      else { return nil }
      let near = all.flatMap { one in
        one.names.filter { meanings.contains($0) }
          .map { (id: one.id, far: meanings.distance(between: word, and: $0)) }
      }.min { $0.far < $1.far }
      // Food words are within this of each other. "Keyboard" is 1.2 from the nearest food.
      return near.flatMap { $0.far < 0.9 ? $0.id : nil }
    #else
      return nil
    #endif
  }
  /// What a food is that says so itself, or else what its name says.
  func kind(of food: Edible) -> FoodKind? {
    (food.kind ?? kind(named: food.name) ?? kind(meaning: food.name)).flatMap { byID[$0] }
  }
}
