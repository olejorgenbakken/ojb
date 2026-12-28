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
  var converted: Bool

  static func read(_ rows: [[String]]) -> Self? {
    func plain(_ text: String) -> String {
      text.lowercased().folding(options: .diacriticInsensitive, locale: nil)
        .replacingOccurrences(of: "æ", with: "ae")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    let rows = rows.map { $0.map(plain) }
    let headers = rows.enumerated().flatMap { row, cells in
      guard let first = cells.first,
        ["", "nutrition facts", "nutrition information", "nutritional information",
          "naeringsinnhold", "naeringsinformasjon"].contains(first)
      else { return [(Int, Int, Double, Bool)]() }
      return cells.enumerated().compactMap { column, cell -> (Int, Int, Double, Bool)? in
        let text = cell.replacingOccurrences(of: " ", with: "")
        guard !text.contains("ml"), !text.contains("%"),
          !text.contains("prepared"), !text.contains("tilberedt")
        else { return nil }
        if text.wholeMatch(of: #/(?:per|pr\.?)?100g/#) != nil {
          return (row, column, 1, false)
        }
        guard
          let match = text.wholeMatch(
            of: #/(?:per|pr\.?)?(?:portion|serving|porsjon)\(?([0-9]+(?:[.,][0-9]+)?)g\)?/#),
          let grams = Double(match.1.replacingOccurrences(of: ",", with: ".")),
          grams > 0, grams.isFinite, (100 / grams).isFinite
        else { return nil }
        return (row, column, 100 / grams, true)
      }
    }
    let per100 = headers.filter { !$0.3 }
    let candidates = per100.isEmpty ? headers : per100
    guard candidates.count == 1, let header = candidates.first else { return nil }
    let (headerRow, column, factor, converted) = header
    guard column > 0 else { return nil }

    func amount(_ text: String, units: Set<String>) -> Double? {
      guard let match = text.wholeMatch(of: #/\s*([0-9]+(?:[.,][0-9]+)?)\s*([a-z]+)\s*/#),
        let value = Double(match.1.replacingOccurrences(of: ",", with: ".")), value.isFinite,
        units.contains(String(match.2))
      else { return nil }
      let grams = String(match.2) == "mg" ? value / 1000 : value
      return (grams * factor).isFinite ? grams : nil
    }
    var values: [String: String] = [:]
    var duplicates: Set<String> = []
    for row in rows.dropFirst(headerRow + 1) where row.count > column {
      let label = row[0].trimmingCharacters(in: .whitespacesAndNewlines)
      guard !label.isEmpty else { continue }
      if values[label] != nil { duplicates.insert(label) }
      values[label] = row[column]
    }
    func value(_ names: [String]) -> String? {
      let names = names.filter { values[$0] != nil }
      guard names.count == 1, let name = names.first, !duplicates.contains(name) else { return nil }
      return values[name]
    }
    func grams(_ names: [String]) -> Double? {
      value(names).flatMap { amount($0, units: ["g", "mg"]) }.map { $0 * factor }
    }
    var label = Self(converted: converted)
    label.fat = grams(["fat", "fett", "total fat"])
    label.saturated = grams(["saturated fat", "of which saturates", "hvorav mettede fettsyrer"])
    label.fibre = grams(["fiber", "fibre", "dietary fiber", "dietary fibre", "kostfiber"])
    label.protein = grams(["protein", "proteiner"])
    label.sugars = grams(["sugars", "of which sugars", "hvorav sukkerarter", "sukkerarter"])
    let totalCarbs = grams(["total carbohydrate"])
    let isUS = rows.joined().contains { $0 == "usa" || $0 == "united states" }
    if isUS, let totalCarbs, let fibre = label.fibre, fibre <= totalCarbs {
      label.carbs = totalCarbs - fibre
    } else if totalCarbs == nil {
      label.carbs = grams(["carbohydrate", "carbohydrates", "karbohydrat", "karbohydrater"])
    }
    label.salt = grams(["salt"])
    if values["salt"] == nil, let sodium = grams(["sodium", "natrium"]) {
      label.salt = sodium * 2.5
    }
    if let energy = value(["energy", "energi"]) {
      let parts = energy.split(separator: "/").map {
        String($0).trimmingCharacters(in: .whitespacesAndNewlines)
      }
      let kcal = parts.compactMap { amount($0, units: ["kcal"]) }
      let kj = parts.compactMap { amount($0, units: ["kj"]) }
      if kcal.count <= 1, kj.count <= 1, kcal.count + kj.count == parts.count {
        if let one = kcal.first, let other = kj.first {
          if abs(one - other / 4.184) <= 1 { label.kcal = one * factor }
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
