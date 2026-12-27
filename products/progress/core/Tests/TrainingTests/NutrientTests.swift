import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let table: [Edible] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/foods.json").standardized
  return try! JSONDecoder().decode([Edible].self, from: Data(contentsOf: file))
}()
private let known = Dictionary(table.map { ($0.id, $0) }) { $1 }
private func person(_ sex: Person.Sex?, _ age: Int) -> Person {
  Person(sex: sex, birth: Calendar.current.date(byAdding: .year, value: -age, to: now), height: 175)
}
private func food(_ id: String, _ iron: Double? = nil, kcal: Double = 100) -> Edible {
  Edible(
    id: id, name: id, per100: Nutrients(kcal: kcal, protein: 10, carbs: 10, fat: 2),
    more: iron.map { [.iron: $0] })
}

@Suite struct TheRestOfFood {
  @Test func theTableSaysMoreThanMacros() throws {
    let salmon = try #require(known["04.342"]?.more)
    #expect(salmon[.d] == 6.1)
    #expect(salmon[.omega3] == 2.23)
    #expect(salmon[.selenium] == 21)
  }
  @Test func howMuchIsEnoughFollowsSexAndAge() {
    func goal(_ one: Nutrient, _ sex: Person.Sex?, _ age: Int, _ kcal: Double? = nil)
      -> Nutrient.Goal?
    { one.goal(for: person(sex, age), kcal: kcal, at: now) }
    #expect(goal(.iron, .female, 30) == .atLeast(15))
    #expect(goal(.iron, .female, 60) == .atLeast(8))
    #expect(goal(.iron, .male, 30) == .atLeast(9))
    #expect(goal(.iron, nil, 30) == .atLeast(15))
    #expect(goal(.d, .male, 80) == .atLeast(20))
    #expect(goal(.salt, .male, 30) == .atMost(5.75))
    #expect(goal(.saturated, .male, 30, 2700) == .atMost(30))
    #expect(goal(.saturated, .male, 30) == nil)
    // Children have other values, which are not here.
    #expect(goal(.iron, .female, 15) == nil)
  }
  @Test func aFoodThatDoesNotSayMakesItAtLeast() {
    let all = Intake.of(
      .iron, in: [Bite(food("a", 2), 200, at: now), Bite(food("b"), 200, at: now)])
    #expect(all.amount == 4)
    #expect(all.known == 0.5 && all.isLeast)
    #expect(Intake.of(.iron, in: [Bite(food("b"), 50, at: now)]).known == 0)
    #expect(!Intake.of(.iron, in: [Bite(food("a", 0), 50, at: now)]).isLeast)
  }
  @Test func whatThereIsLeastOfNeedsWholeDays() {
    var diary = Diary()
    diary.person = person(.female, 30)
    func eat(daysAgo day: Int) {
      let at = Calendar.current.startOfDay(for: now) - Double(day) * Diary.day + 8 * 3600
      diary.log(Bite(food("a", 0.2, kcal: 300), 500, at: at))
      diary.log(Bite(food("a", 0.2, kcal: 300), 300, at: at + 6 * 3600))
    }
    (1...3).forEach(eat)
    #expect(diary.lowest(at: now).isEmpty)
    eat(daysAgo: 4)
    // Nothing is said about the others, as no food tells.
    #expect(diary.lowest(at: now) == [.iron])
  }
  @Test func foodsWithMuchAreOneOfEachKind() {
    let rich = table.rich(in: .iron, before: [])
    #expect(rich.count == 6)
    #expect(!rich.contains { $0.name.contains("raw") && $0.per100.protein > 10 })
    #expect(!table.rich(in: .a, before: []).contains { $0.name.contains("Liver") })
    #expect(Set(rich.map(\.kind)).count == 6)
  }
  @Test func aBiteThatLostTheRestGetsItBack() {
    var diary = Diary()
    var bite = Bite(known["04.342"]!, 100, at: now)
    bite.food.more = nil
    diary.log(bite)
    diary.fill(from: known)
    #expect(diary.bites[0].food.more?[.d] == 6.1)
    // The same version from the other device does not take it away again.
    diary.merge([bite])
    #expect(diary.bites[0].food.more?[.d] == 6.1)
  }
  @Test func aProductIsReadInItsOwnUnits() throws {
    let json = """
      {"product": {"product_name": "Milk", "nutriments": {"energy-kcal_100g": 40, "proteins_100g": 3.5,
      "carbohydrates_100g": 4.5, "fat_100g": 0.7, "saturated-fat_100g": 0.4, "salt_100g": 0.1,
      "calcium_100g": 0.12, "vitamin-d_100g": 0.000001}}, "status": 1}
      """
    let more = try #require(
      try Products.read(Data(json.utf8), code: "7038010000065", FoodKinds())?.food?.more)
    #expect(more == [.saturated: 0.4, .salt: 0.1, .calcium: 120, .d: 1])
  }
}

@Suite struct ServingsAndMeals {
  private let bread = Edible(
    id: "05.1", name: "Bread", per100: Nutrients(kcal: 250, protein: 10, carbs: 45, fat: 3),
    portions: [.init(name: "slice", grams: 40), .init(name: "portion", grams: 80)])

  @Test func anAmountIsCountedInServings() {
    let diary = Diary()
    #expect(diary.count(120, of: bread)?.portion.name == "slice")
    #expect(diary.count(120, of: bread)?.count == 3)
    #expect(diary.count(80, of: bread)?.portion.name == "portion")
    #expect(diary.count(60, of: bread)?.count == 1.5)
    #expect(diary.count(47, of: bread) == nil)
  }
  @Test func ownServingsTakeThePlaceOfTheTables() {
    var diary = Diary()
    diary.set([.init(name: "thick slice", grams: 55), .init(name: "", grams: 3)], for: bread)
    #expect(diary.portions(of: bread) == [.init(name: "thick slice", grams: 55)])
    #expect(diary.grams(of: bread) == 55)
    diary.set(bread.portions, for: bread)
    #expect(diary.servings.isEmpty)
  }
  @Test func aCorrectionReachesSavedMealsAndGivesTheOldBites() {
    var diary = Diary()
    diary.log(Bite(bread, 40, at: now))
    diary.log(Bite(food("b"), 40, at: now))
    diary.set([.init(name: "thick slice", grams: 55)], for: bread)
    diary.save(Dish(name: "Toast", bites: [Bite(bread, 40, at: now)]))
    var new = bread
    new.id = "own:1"
    new.per100.kcal = 230
    let changed = diary.correct(bread.id, new)
    #expect(changed.map(\.food.per100.kcal) == [230])
    #expect(diary.bites.allSatisfy { $0.food.per100.kcal != 230 })
    #expect(diary.dishes[0].bites[0].food == new)
    #expect(diary.portions(of: new).map(\.name) == ["thick slice"])
  }
  @Test func aSavedMealIsKnownByItsFoodsAndServedInParts() {
    var diary = Diary()
    var dish = Dish(
      name: "Breakfast", bites: [Bite(bread, 80, at: now), Bite(food("b"), 50, at: now)])
    diary.save(dish)
    dish.name = "Weekend"
    diary.save(dish)
    #expect(diary.dishes.map(\.name) == ["Weekend"])
    let plate = Serving(bites: dish.served(0.5, at: now + 60))
    #expect(plate.bites.map(\.grams) == [40, 25])
    #expect(diary.dish(plate)?.name == "Weekend")
    #expect(Set(plate.bites.map(\.id)).isDisjoint(with: dish.bites.map(\.id)))
  }
  @Test func weighingsFromHealthAreNotKept() {
    var diary = Diary()
    diary.weigh(Weighing(at: .now, kg: 80))
    diary.read([Weighing(at: .now - 60, kg: 81, isFromHealth: true)], from: .distantPast)
    #expect(diary.weighings.map(\.kg) == [81, 80])
    #expect(diary.kept.weighings.map(\.kg) == [80])
  }
  @Test func aDiaryFromAnOlderVersionIsRead() throws {
    let old = #"{"person":{},"bites":[],"weighings":[],"foods":[],"shifts":[]}"#
    let diary = try JSONDecoder().decode(Diary.self, from: Data(old.utf8))
    #expect(diary.dishes.isEmpty && diary.servings.isEmpty)
    #expect(try JSONDecoder().decode(Diary.self, from: JSONEncoder().encode(diary)) == diary)
  }
}
