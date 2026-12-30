import Foundation
import Testing

@testable import Training

private let library = URL(filePath: #filePath).appending(path: "../../../../library").standardized
private let kinds = try! FoodKinds(from: library.appending(path: "kinds.json"))
private let table = try! JSONDecoder().decode(
  [Edible].self, from: Data(contentsOf: library.appending(path: "foods.json")))
private func names(_ text: String, _ count: Int = 40) -> [String] {
  table.search(text, before: [], kinds, count).map(\.name)
}

@Suite struct Kinds {
  @Test func everyKindAndFoodPointsAtOneThatIsThere() {
    #expect(Set(kinds.all.map(\.id)).count == kinds.all.count)
    #expect(kinds.all.allSatisfy { $0.is.map { kinds[$0] != nil } ?? true })
    #expect(table.allSatisfy { $0.kind.map { kinds[$0] != nil } ?? false })
  }
  @Test(arguments: [
    // The last word says what it is, and what it comes with does not.
    ("Blueberry jam", "jam"), ("Salmon, smoked", "salmon"), ("Tuna in water", "tuna"),
    ("Sweet potato soup", "soup"), ("Water chestnuts", "water-chestnut"), ("Egg white", "egg"),
    ("Lemon sole, raw", "lean-fish"), ("Rice cake", "rice-cake"), ("Tomatoes", "tomato"),
    ("cocoa and hazelnuts spreads", "chocolate-spread"),
    // In Norwegian, also in one word.
    ("Laks", "salmon"), ("Kornbrød", "bread"), ("Jordbærsyltetøy", "jam"), ("Soyasaus", "sauce"),
  ]) func theNameSaysWhatItIs(_ name: String, _ kind: String) {
    #expect(kinds.kind(named: name) == kind)
  }
  @Test func theSymbolIsEasyToSeeOnTheColourOfEveryFood() {
    func light(_ color: SIMD3<Double>) -> Double {
      let shown = color.clamped(lowerBound: .zero, upperBound: .one)
      return (shown * [0.2126, 0.7152, 0.0722]).sum() + 0.05
    }
    for kind in kinds.all {
      #expect(kind.icon.allSatisfy { $0.isASCII }, "\(kind.id)")
      #expect((0..<360).contains(kind.hue) && (0...1).contains(kind.tint), "\(kind.id)")
      let (day, night) = (kind.colors(isDark: false), kind.colors(isDark: true))
      #expect(light(day.disc) / light(day.symbol) > 4.5, "\(kind.id)")
      #expect(light(night.symbol) / light(night.disc) > 4.5, "\(kind.id)")
    }
  }
  @Test func aGroupIsUsedWhenTheNameSaysNothing() {
    #expect(kinds.kind(named: "Zzz") == nil)
    #expect(kinds.kind(inGroup: "4.1.2.9") == "lean-fish")
  }
  @Test func searchKnowsNorwegianAndWhatAFoodIs() {
    #expect(names("laks", 3).allSatisfy { $0.contains("Salmon") || $0.contains("salmon") })
    #expect(names("kylling").contains { $0.hasPrefix("Chicken") })
    #expect(names("fatty fish", 300).contains { $0.hasPrefix("Mackerel") })
  }
  @Test func searchFindsWhatMeansNearlyTheSame() {
    #expect(names("spud").first?.hasPrefix("Potato") == true)
    #expect(names("keyboard").isEmpty)
  }
  @Test func aProductIsWhatItsNarrowestCategorySays() throws {
    let text = """
      {"product":{"product_name":"Skyr Naturell","categories_tags":
      ["en:dairies","en:yogurts","no:skyr","en:unknown-things"],"nutriments":
      {"energy-kcal_100g":63,"proteins_100g":11,"carbohydrates_100g":4,"fat_100g":0.2}}}
      """
    let found = try Products.read(Data(text.utf8), code: "7038010009457", kinds)
    #expect(found?.food?.kind == "yoghurt")
  }
}
