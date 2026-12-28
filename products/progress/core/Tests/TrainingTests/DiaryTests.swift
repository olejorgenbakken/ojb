import Foundation
import Testing

@testable import Training

private let now = Calendar.current.date(
  bySettingHour: 12, minute: 0, second: 0, of: Date(timeIntervalSince1970: 1_790_000_000))!
private let day = 86_400.0
private let table: [Edible] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/foods.json").standardized
  return try! JSONDecoder().decode([Edible].self, from: Data(contentsOf: file))
}()
private func person(_ sex: Person.Sex? = .male, age: Int = 38, height: Double = 184) -> Person {
  Person(
    sex: sex, birth: Calendar.current.date(byAdding: .year, value: -age, to: now), height: height)
}
private func diary(_ person: Person, kg: Double) -> Diary {
  var diary = Diary()
  diary.person = person
  diary.weigh(Weighing(at: now, kg: kg))
  return diary
}

@Suite struct Eating {
  @Test func aDayThatIsNotWrittenDownIsUnknown() throws {
    var diary = Diary.example(until: now)
    let before = diary.average(at: now)
    let empty = try #require(
      (1...7).map { now - Double($0) * day }.first { diary.eaten(on: $0).isEmpty })
    // One small meal is not a whole day either.
    diary.log(Bite(table[0], 50, at: empty))
    #expect(before != nil)
    #expect(diary.average(at: now) == before)
  }
  @Test func whatIsUsedIsLearnedFromTheWeight() throws {
    let diary = Diary.example(until: now, burning: 2700)
    let guess = try #require(diary.person.burns(diary.kg!, .low, at: now))
    let seen = try #require(diary.burned(.low, at: now))
    #expect(seen.isLearned)
    #expect(guess > 2900)
    #expect(abs(seen.kcal - 2700) < (guess - 2700) * 0.6)
  }
  @Test func nothingIsLearnedFromTooFewDays() {
    var diary = Diary.example(until: now)
    diary.bites.removeAll { Calendar.current.component(.day, from: $0.at) % 2 == 0 }
    diary.shifts = []
    #expect(diary.burned(.low, at: now)?.isLearned == false)
  }
  @Test(arguments: [Person.Sex.female, .male, nil])
  func theFoodIsNeverUnderTheLimits(_ sex: Person.Sex?) throws {
    for height in stride(from: 150.0, through: 200, by: 10) {
      for kg in stride(from: 45.0, through: 160, by: 5) {
        let diary = diary(person(sex, height: height), kg: kg)
        for activity in Person.Activity.allCases {
          guard let plan = diary.draft(.lose, goal: 30, activity, at: now) else { continue }
          let rests = try #require(diary.person.rests(kg, at: now))
          #expect(plan.kcal >= min(Int(rests), plan.burned) - 10)
          #expect(plan.burned - plan.kcal <= 510)
          #expect(plan.goal! >= diary.person.kg(index: 18.5)!)
          #expect(plan.carbs > 0)
        }
      }
    }
  }
  @Test func someAreNotHelpedToLoseWeight() {
    #expect(diary(person(), kg: 62).draft(.lose, goal: 60, .low, at: now) == nil)
    #expect(diary(person(), kg: 62).suggested(for: .strength) == .gain)
    #expect(diary(person(age: 16), kg: 80).draft(.keep, goal: nil, .low, at: now) == nil)
  }
  @Test func theEnergyChangesAtMostEveryTwoWeeks() {
    let diary = Diary.example(until: now)
    let dates = [diary.chosen!.since] + diary.shifts.map(\.date)
    #expect(dates.count > 1)
    #expect(zip(dates, dates.dropFirst()).allSatisfy { $1.timeIntervalSince($0) >= 14 * day })
    #expect(diary.shifts.allSatisfy { abs($0.to.kcal - $0.from.kcal) <= 250 })
  }
  @Test func aChangeCanBeTakenBack() throws {
    var diary = Diary.example(until: now)
    let last = try #require(diary.shifts.last)
    let count = diary.shifts.count
    diary.set(last, isOff: true, at: now)
    #expect(diary.plan == last.from)
    diary.decide(.low, isWeaker: false, at: last.date + 13 * day)
    #expect(diary.shifts.count == count)
  }
  @Test func reachingTheGoalKeepsTheWeightUntilItIsTakenBack() {
    var diary = Diary.example(until: now)
    diary.shifts = []
    diary.chosen?.goal = 91
    diary.decide(.low, isWeaker: false, at: now)
    #expect(diary.plan?.course == .keep)
    diary.set(diary.shifts[0], isOff: true, at: now)
    diary.decide(.low, isWeaker: false, at: now + day)
    #expect(diary.plan?.course == .lose)
  }
  @Test func losingSlowsWhenTheTrainingGoesBack() {
    var diary = Diary.example(until: now, burning: 3200)
    diary.shifts = []
    let before = diary.plan!
    diary.decide(.low, isWeaker: true, at: now)
    #expect(diary.shifts.last?.reason == .weaker)
    #expect(diary.plan!.burned - diary.plan!.kcal < before.burned - before.kcal)
  }
  @Test func aPlanForLosingWaitsWhileTheWeightIsNotFollowed() throws {
    var diary = Diary.example(until: now)
    let (before, shifts) = (try #require(diary.plan), diary.shifts)
    #expect(before.course == .lose)
    diary.isKept = true
    let plan = try #require(diary.plan)
    #expect(plan.course == .keep && plan.goal == nil && plan.kcal == before.burned)
    #expect(plan.protein < before.protein)
    #expect(abs(plan.protein * 4 + plan.carbs * 4 + plan.fat * 9 - plan.kcal) < 10)
    #expect(!diary.canUndo(try #require(shifts.last)))
    diary.decide(.low, isWeaker: true, at: now + 60 * day)
    #expect(diary.shifts == shifts)
    diary.isKept = false
    #expect(diary.plan == before)
  }
  @Test func whatIsEatenAtThisHourComesFirst() {
    let lunch = Diary.example(until: now).usual(at: now + 1800)
    #expect(lunch.first?.foods.contains("03.481") == true)
    #expect(lunch.allSatisfy { !$0.foods.contains("05.004") })
  }
  @Test func proteinFitsWhatIsLeft() {
    let diary = Diary.example(until: now)
    let bites = diary.protein(from: table, at: now)
    #expect(bites.count == 3)
    #expect(bites.allSatisfy { $0.nutrients.kcal <= diary.left(at: now)!.kcal + 50 })
  }
  @Test func theLastChangeToABiteWins() {
    var (phone, watch) = (Diary(), Diary())
    let old = Bite(table[0], 50, at: now)
    var new = old
    (new.isGone, new.changed) = (true, now + 60)
    phone.log(new)
    watch.log(old)
    watch.merge(phone.bites)
    phone.merge([old])
    #expect(watch.bites == [new])
    #expect(phone.bites == [new])
  }
  @Test func savedMealAmountsStaySeparateFromNearbyFood() throws {
    var diary = Diary()
    let first = Bite(table[0], 7.5, at: now)
    let second = Bite(table[1], 0.4, at: now)
    let meal = Dish(name: "Breakfast", bites: [first, second])
    let other = Dish(name: "Larger breakfast", bites: [first, second])
    diary.save(meal)
    diary.save(other)
    let logged = meal.served(at: now)
    logged.forEach { diary.log($0) }
    diary.remember(logged.map(\.id), for: meal.id)
    diary.log(Bite(table[0], 200, at: now + 60))
    var saved = try #require(diary.dishes.first { $0.id == meal.id })
    #expect(diary.lastBites(of: saved).map(\.grams) == [7.5, 0.4])
    #expect(diary.lastBites(of: other).isEmpty)

    for offset in 1...3 {
      let copy = Dish(name: saved.name, bites: diary.lastBites(of: saved))
        .served(at: now + Double(offset) * 60)
      copy.forEach { diary.log($0) }
      diary.remember(copy.map(\.id), for: meal.id)
      saved = try #require(diary.dishes.first { $0.id == meal.id })
      #expect(diary.lastBites(of: saved).map(\.grams) == [7.5, 0.4])
    }

    var corrected = try #require(diary.lastBites(of: saved).first)
    corrected.grams = 75
    corrected.changed = now + 1000
    diary.log(corrected)
    #expect(diary.lastBites(of: saved).map(\.grams) == [75, 0.4])
    corrected.isGone = true
    corrected.changed = now + 1001
    diary.log(corrected)
    #expect(diary.lastBites(of: saved).map(\.grams) == [0.4])
    diary.bites.removeAll { $0.id == corrected.id }
    #expect(diary.lastBites(of: saved).isEmpty)
  }
  @Test func changingASavedMealForgetsItsPreviousAmounts() throws {
    var diary = Diary()
    let bite = Bite(table[0], 50, at: now)
    var meal = Dish(name: "Breakfast", bites: [bite])
    diary.save(meal)
    diary.log(bite)
    diary.remember([bite.id], for: meal.id)
    meal = try #require(diary.dishes.first)
    meal.name = "Morning"
    diary.save(meal)
    #expect(diary.lastBites(of: try #require(diary.dishes.first)).count == 1)
    meal.bites[0].grams = 100
    diary.save(meal)
    #expect(diary.lastBites(of: try #require(diary.dishes.first)).isEmpty)
  }
  @Test func oldSavedMealsHaveNoPreviousAmounts() throws {
    let meal = Dish(name: "Breakfast", bites: [Bite(table[0], 50, at: now)])
    let data = try JSONEncoder().encode(meal)
    let decoded = try JSONDecoder().decode(Dish.self, from: data)
    #expect(decoded.last == nil)
    #expect(decoded.bites == meal.bites)
  }
  @Test func aSmallPartOfAMealKeepsItsAmount() {
    let meal = Dish(name: "Seasoning", bites: [Bite(table[0], 0.4, at: now)])
    #expect(meal.served(0.5, at: now)[0].grams == 0.2)
  }
  @Test func undoingAMealRestoresItsPreviousAmounts() throws {
    var diary = Diary()
    let meal = Dish(name: "Breakfast", bites: [Bite(table[0], 50, at: now)])
    diary.save(meal)
    let first = meal.served(at: now)
    first.forEach { diary.log($0) }
    diary.remember(first.map(\.id), for: meal.id)
    let previous = try #require(diary.dishes.first).last
    let second = meal.served(at: now + 60)
    second.forEach { diary.log($0) }
    diary.remember(second.map(\.id), for: meal.id)
    for var bite in second {
      bite.isGone = true
      bite.changed = now + 120
      diary.log(bite)
    }
    diary.remember(previous, for: meal.id)
    #expect(diary.lastBites(of: try #require(diary.dishes.first)) == first)
  }
  @Test func searchFindsThePlainestFirst() {
    #expect(table.search("banana", before: [], FoodKinds())[0].id == "06.525")
    #expect(table.search("RAW banan", before: [], FoodKinds())[0].id == "06.525")
    #expect(table.search("chicken", before: ["03.481"], FoodKinds())[0].id == "03.481")
    #expect(table.search(" ", before: [], FoodKinds()).isEmpty)
  }
  @Test func productsWithoutTheirNutrientsAreNotCounted() throws {
    func read(_ text: String) throws -> (name: String, food: Edible?)? {
      try Products.read(Data(text.utf8), code: "7038010009457", FoodKinds())
    }
    let whole = try read(
      """
      {"product":{"product_name":"Yoghurt","brands":"Tine,Tine AS","serving_quantity":"150",
      "image_front_small_url":"https://images.openfoodfacts.org/front.200.jpg",
      "nutriments":{"energy-kcal_100g":82,"proteins_100g":"3.8","carbohydrates_100g":11,
      "fat_100g":2.4,"energy_unit":"kcal"}},"status":1}
      """)
    #expect(whole?.food?.name == "Yoghurt, Tine")
    #expect(whole?.food?.per100.protein == 3.8)
    #expect(whole?.food?.per100.fibre == nil)
    #expect(whole?.food?.helping == 150)
    #expect(whole?.food?.picture?.lastPathComponent == "front.200.jpg")
    #expect(try read(#"{"product":{"product_name":"Yoghurt"},"status":1}"#)?.food == nil)
    #expect(try read(#"{"status":0}"#) == nil)
  }
}
