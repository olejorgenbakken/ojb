import Foundation

/// Values read from one clearly identified column of a nutrition table.
nonisolated struct FoodLabel: Sendable {
  var kcal: Double?
  var fat: Double?
  var saturated: Double?
  var carbs: Double?
  var sugars: Double?
  var fibre: Double?
  var protein: Double?
  var salt: Double?
  var servingGrams: Double?
  /// Whether the column is per 100 ml, where a millilitre is counted as a gram.
  var isVolume = false
  var converted: Bool { servingGrams != nil }
  /// All that a food cannot be saved without.
  var isWhole: Bool { [kcal, fat, carbs, protein].allSatisfy { $0 != nil } }
  var isEmpty: Bool {
    [kcal, fat, saturated, carbs, sugars, fibre, protein, salt].allSatisfy { $0 == nil }
  }

  /// Whether the text in view is a nutrition label. A front can brag of protein and little fat, so
  /// three different rows are needed.
  static func isSeen(in texts: [String]) -> Bool {
    let text = texts.joined(separator: " ").lowercased()
    let words = Set(text.split { !$0.isLetter }.map(String.init))
    let rows: [Set<String>] = [
      ["energi", "energy", "kcal"], ["fett", "fat", "fedt"], ["protein"], ["salt"],
      ["karbohydrat", "karbohydrater", "carbohydrate", "carbohydrates", "kolhydrat", "kulhydrat"],
    ]
    return rows.count(where: { !$0.isDisjoint(with: words) }) >= 3
  }

  private enum Column { case weight, serving, volume }
  static func read(_ rows: [[String]], merged: [String] = [], around: [String] = []) -> Self? {
    func plain(_ text: String) -> String {
      text.lowercased().folding(options: .diacriticInsensitive, locale: nil)
        .replacingOccurrences(of: "æ", with: "ae")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    func number(_ text: String) -> Double? {
      let parts = text.split(whereSeparator: { $0 == "." || $0 == "," })
      if parts.count == 2, parts[1].count == 3, parts[0].contains(where: { $0 != "0" }) {
        return nil
      }
      guard let result = Double(
        text.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ",", with: ".")),
        result.isFinite
      else { return nil }
      return result
    }
    let rows = rows.map { $0.map(plain) }
    let merged = merged.map(plain)
    let context = Array(rows.joined()) + merged + around.map(plain)
    let prepared = (Array(rows.joined()) + merged).contains {
      $0.contains("tilberedt") || $0.contains("prepared")
    }
    guard !prepared else { return nil }
    let headers = rows.enumerated().flatMap { row, cells in
      guard let first = cells.first,
        ["", "nutrition facts", "nutrition information", "nutritional information",
          "naeringsinnhold", "naeringsinformasjon", "naeringsdeklarasjon",
          "naeringsinnhold per 100 g", "naeringsinnhold per 100 ml"].contains(first)
      else { return [(Int, Int, Double, Column)]() }
      if first.hasPrefix("naeringsinnhold per 100 ") {
        guard cells.count == 2, cells[1].isEmpty else { return [] }
        return [(row, 1, 1, first.hasSuffix("ml") ? .volume : .weight)]
      }
      return cells.enumerated().compactMap { column, cell -> (Int, Int, Double, Column)? in
        let text = cell.replacingOccurrences(of: " ", with: "")
        if text.wholeMatch(of: #/(?:per|pr\.?)?100ml/#) != nil {
          return (row, column, 1, .volume)
        }
        guard !text.contains("ml"), !text.contains("%"),
          !text.contains("prepared"), !text.contains("tilberedt")
        else { return nil }
        if text.wholeMatch(of: #/(?:per|pr\.?)?100g/#) != nil {
          return (row, column, 1, .weight)
        }
        guard
          let match = text.wholeMatch(
            of: #/(?:per|pr\.?)?(?:portion|serving|porsjon)\(?([0-9]+(?:[.,][0-9]+)?)g\)?/#),
          let grams = number(String(match.1)),
          grams > 0, grams.isFinite, (100 / grams).isFinite
        else { return nil }
        return (row, column, 100 / grams, .serving)
      }
    }
    // What was weighed is exact, and a volume is not.
    let candidates = [Column.weight, .serving, .volume].lazy
      .map { kind in headers.filter { $0.3 == kind } }.first { !$0.isEmpty }
    guard let candidates, candidates.count == 1, let header = candidates.first else { return nil }
    let (headerRow, column, factor, kind) = header
    let converted = kind == .serving
    guard column > 0 else { return nil }

    func amount(_ text: String, units: Set<String>) -> Double? {
      guard let match = text.wholeMatch(
        of: #/\s*([0-9]{1,3}(?: [0-9]{3})+|[0-9]+(?:[.,][0-9]+)?)\s*([a-z]+)\s*/#)
      else { return nil }
      guard let value = number(String(match.1)), !(converted && value == 0),
        units.contains(String(match.2))
      else { return nil }
      let grams = String(match.2) == "mg" ? value / 1000 : value
      return (grams * factor).isFinite ? grams : nil
    }
    var values: [String: String] = [:]
    var duplicates: Set<String> = []
    let names: [[String]] = [
      ["energy", "energi"],
      ["fat", "fett", "fedt", "rasva", "total fat"],
      ["saturated fat", "of which saturates", "hvorav mettede fettsyrer", "hvorav mettet fett"],
      ["carbohydrate", "carbohydrates", "karbohydrat", "karbohydrater"],
      ["total carbohydrate"],
      ["sugars", "of which sugars", "hvorav sukkerarter", "sukkerarter"],
      ["fiber", "fibre", "dietary fiber", "dietary fibre", "kostfiber"],
      ["protein", "proteiner"],
      ["salt"],
      ["sodium", "natrium"],
    ]
    let aliases = Dictionary(uniqueKeysWithValues: names.flatMap { group in
      group.map { ($0, group[0]) }
    })
    for row in rows.dropFirst(headerRow + 1) where row.count == rows[headerRow].count {
      let parts = row[0].split(separator: "/").map {
        String($0).trimmingCharacters(
          in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "-–")))
      }
      let sublines = ["hvorav", "of which", "trans", "mettet", "mettede", "saturat"]
      guard !parts.contains(where: { part in
        aliases[part] == nil && sublines.contains(where: part.contains)
      }) else { continue }
      let found = Set(parts.compactMap { aliases[$0] })
      guard found.count == 1, let label = found.first else { continue }
      if values[label] != nil { duplicates.insert(label) }
      values[label] = row[column]
    }
    func value(_ names: [String]) -> String? {
      let names = Set(names.compactMap { aliases[$0] }).filter { values[$0] != nil }
      guard names.count == 1, let name = names.first, !duplicates.contains(name) else { return nil }
      return values[name]
    }
    func grams(_ names: [String]) -> Double? {
      guard let amount = value(names).flatMap({ amount($0, units: ["g", "mg"]) }) else {
        return nil
      }
      let result = amount * factor
      return result <= 100 ? result : nil
    }
    var label = Self(servingGrams: converted ? 100 / factor : nil, isVolume: kind == .volume)
    label.fat = grams(["fat", "fett", "total fat"])
    label.saturated = grams([
      "saturated fat", "of which saturates", "hvorav mettede fettsyrer", "hvorav mettet fett",
    ])
    label.fibre = grams(["fiber", "fibre", "dietary fiber", "dietary fibre", "kostfiber"])
    label.protein = grams(["protein", "proteiner"])
    label.sugars = grams(["sugars", "of which sugars", "hvorav sukkerarter", "sukkerarter"])
    let totalCarbs = grams(["total carbohydrate"])
    let isUS = context.contains {
      $0.firstMatch(of: #/\b(?:usa|united states)\b/#) != nil
    }
    if isUS, let totalCarbs, let fibre = label.fibre, fibre <= totalCarbs {
      label.carbs = totalCarbs - fibre
    } else if totalCarbs == nil && !context.contains(where: {
      $0.contains("nutrition facts")
    }) {
      label.carbs = grams(["carbohydrate", "carbohydrates", "karbohydrat", "karbohydrater"])
    }
    label.salt = grams(["salt"])
    if values["salt"] == nil, let sodium = grams(["sodium", "natrium"]) {
      let salt = sodium * 2.5
      if salt <= 100 { label.salt = salt }
    }
    if let energy = value(["energy", "energi"]) {
      let parts = energy.split(separator: "/").map {
        String($0).trimmingCharacters(in: .whitespacesAndNewlines)
      }
      let kcal = parts.compactMap { amount($0, units: ["kcal"]) }
      let kj = parts.compactMap { amount($0, units: ["kj"]) }
      if kcal.count <= 1, kj.count <= 1, kcal.count + kj.count == parts.count {
        if let one = kcal.first, let other = kj.first {
          if (other / 4.25 - 1 ... other / 4 + 1).contains(one) {
            label.kcal = one * factor
          }
        } else if let one = kcal.first {
          label.kcal = one * factor
        } else if let one = kj.first {
          label.kcal = one / 4.184 * factor
        }
      }
    }
    return label
  }
}
