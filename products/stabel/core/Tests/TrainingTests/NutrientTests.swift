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
      "calcium_100g": 0.12, "vitamin-d_100g": 0.000001, "alcohol_100g": 5}}, "status": 1}
      """
    let more = try #require(
      try Products.read(Data(json.utf8), code: "7038010000065", FoodKinds())?.food?.more)
    #expect(more == [.saturated: 0.4, .salt: 0.1, .calcium: 120, .d: 1, .alcohol: 3.9])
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
  @Test func whatIsEatenAgainIsOneListWithTheFavouritesFirst() {
    var diary = Diary()
    let (soup, rice) = (food("soup"), food("rice"))
    // A serving that was chosen for a favourite still counts until it is eaten.
    diary.set([.init(name: "portion", grams: 90)], for: bread)
    let toast = Dish(name: "Toast", bites: [Bite(bread, 40, at: now)])
    let dinner = Dish(name: "Dinner", bites: [Bite(soup, 300, at: now), Bite(rice, 80, at: now)])
    for dish in [toast, dinner, Dish(name: "Bowl", bites: [Bite(rice, 60, at: now)])] {
      diary.save(dish)
    }
    var all = diary.again(at: now, favourites: [bread])
    #expect(all.map(\.dish.name) == ["Bread", "Bowl", "Dinner", "Toast"])
    #expect(all.map(\.kind) == [.favourite, .saved, .saved, .saved])
    #expect(all[0].bites.map(\.grams) == [90])
    // What is usual now comes before the other meals, under the name it is saved with.
    diary.log(Bite(soup, 250, at: now - 2 * Diary.day))
    diary.log(Bite(rice, 70, at: now - 2 * Diary.day))
    diary.log(Bite(bread, 35, at: now - Diary.day))
    diary.log(Bite(food("egg"), 60, at: now - 3 * Diary.day))
    all = diary.again(at: now, favourites: [bread])
    #expect(all.count == 5 && all[0].bites.map(\.grams) == [35])
    #expect(Set(all[1...3].map(\.dish.name)) == ["Toast", "Dinner", "egg"])
    #expect(all[4].dish.name == "Bowl")
    #expect(Set(all.map(\.id)).count == 5)
  }
  @Test func waterWithEnergyIsNotPlainWater() {
    var water = Edible(id: "water", name: "Water", per100: Nutrients(), kind: "water")
    #expect(water.isPlainWater)
    water.per100.kcal = 20
    #expect(!water.isPlainWater)
    water.kind = nil
    water.per100.kcal = 0
    #expect(!water.isPlainWater)
  }
  @Test func aCorrectionReachesSavedMealsAndGivesTheOldBites() {
    var diary = Diary()
    diary.log(Bite(bread, 40, at: now))
    diary.log(Bite(food("b"), 40, at: now))
    diary.set([.init(name: "thick slice", grams: 55)], for: bread)
    diary.favourites = [bread.id]
    diary.save(Dish(name: "Toast", bites: [Bite(bread, 40, at: now)]))
    var new = bread
    new.id = "own:1"
    new.per100.kcal = 230
    let changed = diary.correct(bread.id, new)
    #expect(changed.map(\.food.per100.kcal) == [230])
    #expect(diary.bites.allSatisfy { $0.food.per100.kcal != 230 })
    #expect(diary.dishes[0].bites[0].food == new)
    #expect(diary.portions(of: new).map(\.name) == ["thick slice"])
    #expect(diary.favourites == [new.id])
  }
  @Test func waterAndFavouritesSurviveSavingWithoutEnteringMeals() throws {
    var diary = Diary()
    diary.water = [.init(at: now, ml: 250)]
    diary.waterAmount = 250
    diary.favourites = [bread.id]
    let restored = try JSONDecoder().decode(Diary.self, from: JSONEncoder().encode(diary.kept))
    #expect(restored.water == diary.water)
    #expect(restored.waterAmount == 250 && restored.favourites == [bread.id])
    #expect(restored.water(on: now).map(\.ml) == [250])
    #expect(restored.water(on: now - 2 * Diary.day).isEmpty)
    #expect(!restored.isBegun && restored.bites.isEmpty)
    #expect(restored.apart.water.isEmpty && restored.apart.favourites.isEmpty)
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
  @Test func factsFromHealthAreNotKeptAndThoseTypedInAre() throws {
    let birth = now - 38 * 365 * 86_400
    let health = Person(sex: .male, birth: birth, height: 184)
    var diary = Diary()
    diary.person.sex = .male
    diary.person.height = 180
    diary.person.fill(from: health)
    #expect(diary.person == health)

    var read = try JSONDecoder().decode(Diary.self, from: JSONEncoder().encode(diary.kept))
    #expect(read.person == Person(sex: .male))
    #expect(read.person.isWaiting)
    read.person.reread(Person(sex: .female, birth: birth, height: 185))
    #expect(read.person == Person(sex: .male, birth: birth, height: 185))
    #expect(!read.person.isWaiting)

    read.person.height = 183
    read.person.birth = nil
    read.person.reread(health)
    #expect(read.person == Person(sex: .male, height: 183))
    #expect(read.kept.person == read.person)
  }
  @Test func factsOfUnknownOriginAreFromHealthWhenTheyAreTheSameThere() throws {
    let birth = Calendar.current.startOfDay(for: now)
    let time = (birth + 3600).timeIntervalSinceReferenceDate
    let old = #"{"sex":"female","birth":\#(time),"height":170}"#
    var person = try JSONDecoder().decode(Person.self, from: Data(old.utf8))
    #expect(person.kept == person)
    person.reread(Person(birth: birth, height: 171))
    #expect(person.kept == Person(sex: .female, height: 170))
    person.reread(Person(sex: .female))
    #expect(person.kept == Person(height: 170))
  }
  @Test func thePlanIsNotChangedWhileAFactIsMissing() throws {
    let start = now - 49 * Diary.day
    var diary = Diary.example(until: now)
    diary.shifts = []
    diary.chosen = try #require(diary.draft(.lose, goal: 95, .low, at: start))
    var waiting = diary
    waiting.person.sex = nil
    waiting.person.fill(from: Person(sex: .male))
    waiting.person = waiting.person.kept
    diary.decide(.low, isWeaker: false, at: now)
    waiting.decide(.low, isWeaker: false, at: now)
    #expect(diary.shifts.count == 1)
    #expect(waiting.shifts.isEmpty)
    waiting.person.settle()
    waiting.decide(.low, isWeaker: false, at: now)
    #expect(waiting.shifts.count == 1)
  }
  @Test func aDiaryFromAnOlderVersionIsRead() throws {
    let old = #"{"person":{},"bites":[],"weighings":[],"foods":[],"shifts":[]}"#
    let diary = try JSONDecoder().decode(Diary.self, from: Data(old.utf8))
    #expect(diary.dishes.isEmpty && diary.servings.isEmpty)
    #expect(diary.water.isEmpty && diary.waterAmount == nil && diary.favourites.isEmpty)
    #expect(try JSONDecoder().decode(Diary.self, from: JSONEncoder().encode(diary)) == diary)
  }
}

@Suite struct TheDayAndItsEnergy {
  @Test func whereTheEnergyIsFrom() {
    let food = Nutrients(kcal: 1000, protein: 50, carbs: 100, fat: 40).sources
    #expect(food.rest == 0)
    #expect(abs(food.protein + food.carbs + food.fat - 1000) < 0.001)
    #expect(food.carbs == food.protein * 2)
    // Wine has energy that none of the three explain.
    let wine = Nutrients(kcal: 100, protein: 0, carbs: 5, fat: 0).sources
    #expect(wine.carbs == 20 && wine.rest == 80)
    let nothing = Nutrients().sources
    #expect(nothing.protein == 0 && nothing.rest == 0)
  }
  @Test func aDayAsPlannedIsNearTheEnergyWithEnoughProtein() {
    let target = Nutrients(kcal: 2000, protein: 100, carbs: 200, fat: 80)
    func meets(_ kcal: Double, _ protein: Double, energy: Bool = true) -> Bool {
      Nutrients(kcal: kcal, protein: protein, carbs: 0, fat: 0)
        .meets(target, energy: energy, protein: true)
    }
    #expect(meets(1800, 90) && meets(2200, 140))
    #expect(!meets(1790, 90) && !meets(2210, 90) && !meets(2000, 89))
    #expect(meets(1000, 95, energy: false))
    let much = Nutrients(kcal: 3000, protein: 100, carbs: 0, fat: 0)
    #expect(much.meets(target, energy: true, protein: true, mayBeMore: true))
  }
}
