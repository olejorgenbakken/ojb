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
  @Test func labelUsesTheHundredGramColumn() throws {
    let label = try #require(
      FoodLabel.read([
        ["Næringsinnhold", "Per 100 g", "Per porsjon 30 g"],
        ["Energi", "1200 kJ / 287 kcal", "360 kJ / 86 kcal"],
        ["Fett", "12,5 g", "3,8 g"],
        ["hvorav mettede fettsyrer", "2,5 g", "0,8 g"],
        ["Karbohydrater", "30 g", "9 g"],
        ["hvorav sukkerarter", "5 g", "1,5 g"],
        ["Protein", "8 g", "2,4 g"],
        ["Salt", "0 g", "0 g"],
      ]))
    #expect(label.kcal == 287)
    #expect(label.fat == 12.5)
    #expect(label.saturated == 2.5)
    #expect(label.carbs == 30)
    #expect(label.sugars == 5)
    #expect(label.salt == 0)
    #expect(!label.converted)
  }
  @Test func labelConvertsOnlyAWeighedServing() throws {
    let converted = try #require(
      FoodLabel.read([
        ["", "per serving (30 g)"], ["Energy", "418.4 kJ"], ["Protein", "3 g"],
      ]))
    #expect(converted.converted)
    #expect(abs(try #require(converted.kcal) - 1000 / 3) < 0.0001)
    #expect(converted.protein == 10)
    #expect(FoodLabel.read([["", "per serving"], ["Protein", "3 g"]]) == nil)
    #expect(FoodLabel.read([["Protein", "100 g"], ["Fat", "3 g"]]) == nil)
  }
  @Test func aMillilitreIsCountedAsAGram() throws {
    let label = try #require(
      FoodLabel.read([["", "per 100 ml", "per 330 ml"], ["Protein", "3 g", "9.9 g"]]))
    #expect(label.isVolume && label.protein == 3 && !label.isWhole)
    let title = try #require(
      FoodLabel.read([["Næringsinnhold per 100 ml", ""], ["Energi", "42 kcal"]]))
    #expect(title.isVolume && title.kcal == 42)
    // What is per weight goes first.
    let both = try #require(
      FoodLabel.read([["", "per 100 ml", "per 100 g"], ["Protein", "3 g", "2.9 g"]]))
    #expect(!both.isVolume && both.protein == 2.9)
    #expect(FoodLabel.read([["", "per serving (330 ml)"], ["Protein", "3 g"]]) == nil)
  }
  @Test func theTableSaysWhatAKindWeighsAndHowItIsEaten() {
    func food(_ id: Int, _ kind: String, _ portions: [Edible.Portion]) -> Edible {
      Edible(id: "\(id)", name: "", per100: Nutrients(), portions: portions, kind: kind)
    }
    let oil = (0..<4).map {
      food($0, "oil", [.init(name: "decilitre", grams: 90), .init(name: "tablespoon", grams: 10)])
    }
    // They differ too much for one to stand for the others.
    let sauce = [20, 60, 150, 300].map {
      food(Int($0) + 9, "sauce", [.init(name: "portion", grams: $0)])
    }
    let berries = (20..<24).map { food($0, "berry", [.init(name: "decilitre", grams: 55)]) }
    var own = food(8, "honey", [.init(name: "decilitre", grams: 140)])
    own.id = "own:1"
    let all = oil + sauce + berries + [own, own]
    #expect(all.weight(ofVolume: "oil") == 90)
    #expect(all.helpings(of: "oil", kcal: nil) == [.init(name: "tablespoon", grams: 10)])
    // A syrup is not drunk by the glass.
    #expect(all.helpings(of: "oil", kcal: 200).isEmpty)
    #expect(all.helpings(of: "sauce", kcal: nil).isEmpty)
    // A drink with the name of a berry is not berries, and what is typed in is not the table.
    #expect(all.weight(ofVolume: "berry") == nil && all.weight(ofVolume: "honey") == nil)
  }
  @Test func onlySomeFoodsCanBeWeighedWithWhatIsThrownAway() throws {
    let foods: [(id: String, group: String, edible: Int?)] = [
      ("06.520", "13.2", 78), ("06.769", "13.2", 52), ("06.556", "6.6", 80),
      ("04.057", "4.3", 38), ("04.302", "4.3", 60), ("03.331", "3.1", 69),
      ("06.044", "6.2", 56), ("06.525", "13.2", 90), ("04.100", "4.1", 45),
      ("06.001", "13.2", nil), ("06.772", "13.2", 65),
    ]
    let json = foods.map { food in
      """
      {"foodId": "\(food.id)", "foodName": "\(food.id)", "foodGroupId": "\(food.group)",
        "calories": {"quantity": 40}, "portions": [],
        "constituents": [{"nutrientId": "Protein", "quantity": 1},
          {"nutrientId": "Karbo", "quantity": 8}, {"nutrientId": "Fett", "quantity": 0}],
        "ediblePart": {\(food.edible.map { "\"percent\": \($0)" } ?? "")}}
      """
    }
    let data = Data("{\"foods\": [\(json.joined(separator: ","))]}".utf8)
    let read = try FoodTable.read(data, norwegian: data, FoodKinds())
    #expect(
      read.map(\.outer?.part) == [
        .peel, .shell, .stones, .shell, nil, .bone, .cob, nil, nil, nil, .seeds,
      ])
    #expect(read[0].outer?.eaten(of: 250) == 195)
  }
  @Test func aLabelIsKnownByItsRows() {
    #expect(
      FoodLabel.isSeen(in: ["Næringsinnhold per 100 g", "Energi 1046 kJ", "Fett 3 g", "Salt 1 g"]))
    #expect(FoodLabel.isSeen(in: ["per 100 ml", "Energi", "Karbohydrater", "Protein"]))
    #expect(!FoodLabel.isSeen(in: ["High protein", "Low fat", "Yoghurt 100 g"]))
    #expect(!FoodLabel.isSeen(in: []))
  }
  @Test func labelLeavesUncertainValuesEmpty() throws {
    let label = try #require(
      FoodLabel.read([
        ["", "per 100 g"],
        ["Energy", "400 kJ / 200 kcal"],
        ["Fat", "<0,5 g"],
        ["Sodium", "250 mg"],
        ["of which sugars", "5 g"],
        ["Protein"],
      ]))
    #expect(label.kcal == nil)
    #expect(label.fat == nil)
    #expect(label.salt == 0.625)
    #expect(label.carbs == nil)
    #expect(label.sugars == 5)
    #expect(label.protein == nil)
    let duplicate = try #require(
      FoodLabel.read([
        ["", "per 100 g"], ["Salt", "<0.5 g"], ["Salt", "0 g"], ["Sodium", "250 mg"],
      ]))
    #expect(duplicate.salt == nil)
  }
  @Test func labelDoesNotShiftPartialRowsOrTreatTracesAsZero() throws {
    let label = try #require(
      FoodLabel.read([
        ["", "per 100 g", "per portion 50 g"],
        ["Fat", "spor", "1 g"],
        ["Carbohydrate"],
        ["Protein", "0 g", "0 g"],
      ]))
    #expect(label.fat == nil)
    #expect(label.carbs == nil)
    #expect(label.protein == 0)
    #expect(
      FoodLabel.read([["", "per 100 g", "per 100 g"], ["Fat", "1 g", "2 g"]]) == nil)
  }
  @Test func labelDoesNotAssumeWhereTotalCarbohydrateIsFrom() throws {
    let rows = [
      ["Nutrition facts", "per 100 g"], ["Total Carbohydrate", "20 g"],
      ["Dietary Fiber", "3 g"],
    ]
    let label = try #require(FoodLabel.read(rows))
    #expect(label.carbs == nil)
    let american = try #require(FoodLabel.read([["USA", ""]] + rows))
    #expect(american.carbs == 17)
  }
  @Test func labelDoesNotMoveAServingIntoAMissingHundredGramCell() throws {
    let label = try #require(
      FoodLabel.read([
        ["", "per 100 g", "per porsjon 30 g"], ["Fett", "3,8 g"],
      ]))
    #expect(label.fat == nil)
  }
  @Test func labelDoesNotGuessWhetherASeparatorMeansThousands() throws {
    let label = try #require(
      FoodLabel.read([
        ["", "per 100 g"], ["Energy", "1.200 kJ"],
        ["Sodium", "1,200 mg"], ["Fat", "0,125 g"],
      ]))
    #expect(label.kcal == nil)
    #expect(label.salt == nil)
    #expect(label.fat == 0.125)
    let spaced = try #require(
      FoodLabel.read([["", "per 100 g"], ["Energy", "1 200 kJ"]]))
    #expect(abs(try #require(spaced.kcal) - 1200 / 4.184) < 0.0001)
    #expect(FoodLabel.read([["", "per serving 1,200 g"], ["Fat", "1 g"]]) == nil)
  }
  @Test func labelDoesNotUsePreparedValues() {
    #expect(
      FoodLabel.read([
        ["", "Tilberedt"], ["", "per 100 g"], ["Fett", "2 g"],
      ]) == nil)
  }
  @Test func labelAcceptsDifferentEnergyConversionFactors() throws {
    for (kj, kcal) in [(3700, 900), (1540, 366), (1700, 400)] {
      let label = try #require(
        FoodLabel.read([["", "per 100 g"], ["Energy", "\(kj) kJ / \(kcal) kcal"]]))
      #expect(label.kcal == Double(kcal))
    }
    let mismatch = try #require(
      FoodLabel.read([["", "per 100 g"], ["Energy", "400 kJ / 200 kcal"]]))
    #expect(mismatch.kcal == nil)
  }
  @Test func labelDoesNotScaleRoundedServingZeros() throws {
    let label = try #require(
      FoodLabel.read([["", "per serving (5 g)"], ["Fat", "0 g"]]))
    #expect(label.fat == nil)
    #expect(label.servingGrams == 5)
  }
  @Test func labelDoesNotAssumeNutritionFactsCarbohydrateExcludesFibre() throws {
    let label = try #require(
      FoodLabel.read([
        ["Nutrition facts", "per 100 g"], ["Carbohydrate", "20 g"],
        ["Dietary Fiber", "3 g"],
      ]))
    #expect(label.carbs == nil)
  }
  @Test func labelRejectsMoreThanHundredGrams() throws {
    let label = try #require(
      FoodLabel.read([["Næringsdeklarasjon", "per 100 g"], ["Fiber", "125 g"]]))
    #expect(label.fibre == nil)
    let titled = try #require(
      FoodLabel.read([["Næringsinnhold per 100 g", ""], ["Protein", "2 g"]]))
    #expect(titled.protein == 2)
  }
  @Test func labelRecognizesMultilingualNamesWithoutMixingNutrients() throws {
    let label = try #require(
      FoodLabel.read([
        ["", "per 100 g"], ["Fett/Fedt/Rasva", "12 g"],
        ["- hvorav mettet fett", "2 g"], ["Protein/Sugars", "3 g"],
      ]))
    #expect(label.fat == 12)
    #expect(label.saturated == 2)
    #expect(label.protein == nil)
    #expect(label.sugars == nil)
  }
  @Test func labelDoesNotAssumeATitledColumnOverridesAnotherBasis() {
    for basis in ["per porsjon 30 g", "per 100 ml"] {
      #expect(
        FoodLabel.read([
          ["Næringsinnhold per 100 g", basis], ["Fett", "3,8 g"],
        ]) == nil)
    }
  }
  @Test func labelRecognizesBilingualNutritionFacts() throws {
    let label = try #require(
      FoodLabel.read([
        ["Nutrition Facts / Valeur nutritive", ""], ["", "per serving (30 g)"],
        ["Carbohydrate", "20 g"], ["Fibre", "3 g"],
      ]))
    #expect(label.carbs == nil)
  }
  @Test func labelRejectsUnknownSublinesInMultilingualRows() throws {
    for title in ["Fett / trans fat", "Fett / hvorav mettet"] {
      let label = try #require(
        FoodLabel.read([["", "per 100 g"], [title, "2 g"]]))
      #expect(label.fat == nil)
    }
  }
  @Test func labelRejectsPreparedTextInAMergedCellButNotElsewhere() throws {
    let rows = [["", "per 100 g"], ["Fat", "2 g"]]
    #expect(FoodLabel.read(rows, merged: ["Tilberedt"]) == nil)
    let label = try #require(FoodLabel.read(rows, around: ["Tilberedt i ovn"]))
    #expect(label.fat == 2)
  }
  @Test func labelRecognizesNutritionFactsInMergedAndSurroundingText() throws {
    let rows = [["", "per 100 g"], ["Carbohydrate", "20 g"], ["Fibre", "3 g"]]
    let merged = try #require(FoodLabel.read(rows, merged: ["Nutrition Facts"]))
    let around = try #require(FoodLabel.read(rows, around: ["Nutrition Facts / Valeur nutritive"]))
    #expect(merged.carbs == nil)
    #expect(around.carbs == nil)
  }
  @Test func labelRecognizesAmericanOriginInMergedAndSurroundingText() throws {
    let rows = [["", "per 100 g"], ["Total Carbohydrate", "20 g"], ["Dietary Fiber", "3 g"]]
    let merged = try #require(FoodLabel.read(rows, merged: ["USA"]))
    let around = try #require(FoodLabel.read(rows, around: ["Made in the United States"]))
    #expect(merged.carbs == 17)
    #expect(around.carbs == 17)
  }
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
  @Test func aDrinkWithoutEnergyIsNotAMeal() {
    let water = Edible(id: "water", name: "Water", per100: Nutrients())
    let dinner = Edible(id: "dinner", name: "Dinner", per100: Nutrients(kcal: 600))
    var diary = Diary()
    diary.log(Bite(dinner, 200, at: now - day))
    diary.log(Bite(water, 250, at: now - day + 7200))
    #expect(diary.wholeDays(7, before: now).isEmpty)
    diary.log(Bite(dinner, 50, at: now - day - 7200))
    #expect(diary.wholeDays(7, before: now).count == 1)
  }
  /// Chile skips from midnight to one on 6 September 2026.
  @Test func aDayIsWholeAlsoWhenMidnightIsSkippedLater() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "America/Santiago"))
    let noon = try #require(
      calendar.date(from: DateComponents(year: 2026, month: 9, day: 6, hour: 12)))
    let today = calendar.startOfDay(for: noon)
    #expect(calendar.component(.hour, from: today) == 1)
    let first = calendar.startOfDay(for: try #require(calendar.date(byAdding: .day, value: -7, to: noon)))
    let dinner = Edible(id: "dinner", name: "Dinner", per100: Nutrients(kcal: 600))
    var diary = Diary()
    // The first meal is before one at night.
    diary.log(Bite(dinner, 100, at: first + 1800))
    diary.log(Bite(dinner, 100, at: first + 12 * 3600))
    #expect(diary.wholeDays(7, before: noon, calendar).count == 1)
  }
  @Test func anEarlierDayWithLittleFoodIsPartial() {
    let dinner = Edible(id: "dinner", name: "Dinner", per100: Nutrients(kcal: 600))
    var diary = Diary()
    #expect(!diary.isPartial(now - day, before: now))
    diary.log(Bite(dinner, 100, at: now - day))
    // Nobody has said how old they are.
    #expect(!diary.isPartial(now - day, before: now))
    diary.person = person(age: 30)
    #expect(diary.isPartial(now - day, before: now))
    var careful = diary
    careful.needsCare = true
    #expect(!careful.isPartial(now - day, before: now))
    var young = diary
    young.person = person(age: 17)
    #expect(!young.isPartial(now - day, before: now))
    diary.log(Bite(dinner, 100, at: now - day - 7200))
    #expect(!diary.isPartial(now - day, before: now))
    // Today is not over.
    diary.log(Bite(dinner, 100, at: now))
    #expect(!diary.isPartial(now, before: now))
  }
  @Test func noLineGoesThroughWeeksWithoutAWeighing() {
    let trend = [0.0, 1, 15, 30].map { Vital.Day(date: now + $0 * day, value: 80) }
    #expect(Diary.pieces(trend).map(\.count) == [3, 1])
    #expect(Diary.pieces([]).isEmpty)
  }
  @Test func approximateMealsStaySeparateWithoutSplittingKnownMeals() {
    let food = Edible(id: "test", name: "Food", per100: Nutrients(kcal: 600))
    var diary = Diary()
    let yesterday = now - day
    let group = UUID()
    func uncertain(_ id: UUID) -> Bite {
      var bite = Bite(food, 100, at: yesterday)
      bite.approximate = .init(group: id, period: .midday)
      return bite
    }
    let first = uncertain(group)
    let second = uncertain(UUID())
    let before = Bite(food, 100, at: yesterday - 10 * 60)
    let after = Bite(food, 100, at: yesterday + 10 * 60)
    [before, first, second, after].forEach { diary.log($0) }
    let meals = Serving.all(diary.eaten(on: yesterday))
    #expect(meals.count == 3)
    #expect(meals.contains { Set($0.bites.map(\.id)) == Set([before.id, after.id]) })
    #expect(diary.wholeDays(7, before: now).count == 1)
  }
  @Test func approximateTimesAreNotUsedAsUsualMealTimes() {
    var diary = Diary()
    var bite = Bite(table[0], 100, at: now - day)
    bite.approximate = .init(group: UUID(), period: .midday)
    diary.log(bite)
    #expect(diary.usual(at: now).isEmpty)
  }
  @Test func approximateTimeSurvivesCodingRemovalAndRestoration() throws {
    let original = Bite(table[0], 50, at: now - day)
    let old = try JSONDecoder().decode(Bite.self, from: JSONEncoder().encode(original))
    #expect(old.approximate == nil)
    var bite = original
    bite.approximate = .init(group: UUID(), period: .evening)
    bite = try JSONDecoder().decode(Bite.self, from: JSONEncoder().encode(bite))
    var diary = Diary()
    diary.log(bite)
    bite.isGone = true
    diary.log(bite)
    #expect(diary.eaten(on: bite.at).isEmpty)
    bite.isGone = false
    diary.log(bite)
    let restored = try #require(diary.eaten(on: bite.at).first)
    #expect(restored.id == original.id)
    #expect(restored.approximate == bite.approximate)
  }
  @Test func repeatedMealIsIndependentAndChoosesANewTime() throws {
    var original = Bite(table[0], 50, at: now - day)
    original.approximate = .init(group: UUID(), period: .unknown)
    let copy = try #require(Dish(name: "Meal", bites: [original]).served(at: now).first)
    #expect(copy.id != original.id)
    #expect(copy.at == now)
    #expect(copy.approximate == nil)
    #expect(copy.grams == original.grams)
    var diary = Diary()
    diary.log(original)
    diary.log(copy)
    var changed = copy
    changed.grams = 100
    diary.log(changed)
    #expect(diary.bites.first { $0.id == original.id } == original)
  }
  @Test func approximatePeriodsAreValidatedWhenSaved() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Oslo"))
    func date(_ hour: Int, _ minute: Int = 0, day: Int = 12) -> Date {
      calendar.date(
        from: DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute))!
    }
    let Period = Bite.Approximate.Period.self
    #expect(Period.midday.date(on: date(0), now: date(9, 59), calendar: calendar) == nil)
    #expect(Period.midday.date(on: date(0), now: date(10), calendar: calendar) == date(10))
    #expect(Period.evening.date(on: date(0), now: date(15, 59), calendar: calendar) == nil)
    #expect(Period.evening.date(on: date(0), now: date(16, 30), calendar: calendar) == date(16, 30))
    #expect(Period.morning.date(on: date(0), now: date(1), calendar: calendar) == nil)
    #expect(Period.unknown.date(on: date(0), now: date(1), calendar: calendar) == date(1))
    #expect(
      Period.evening.date(on: date(0, day: 11), now: date(1), calendar: calendar)
        == date(18, day: 11))
    #expect(Period.morning.date(on: date(0, day: 13), now: date(1), calendar: calendar) == nil)
  }
  @Test func approximateMealKeepsItsTimeAndGroupWhenEdited() throws {
    let original = Bite.Approximate(group: UUID(), period: .unknown)
    let edited = try #require(
      Bite.Approximate.resolve(
        .unknown, on: now, previous: original, previousDate: now - 3600, now: now))
    #expect(edited.date == now - 3600)
    #expect(edited.approximate == original)
    let changed = try #require(
      Bite.Approximate.resolve(
        .morning, on: now, previous: original, previousDate: now - 3600, now: now))
    #expect(changed.approximate.group != original.group)
    let nextDay = try #require(Calendar.current.date(byAdding: .day, value: 1, to: now))
    let later = try #require(
      Bite.Approximate.resolve(
        .unknown, on: nextDay, previous: original, previousDate: now - 3600, now: nextDay))
    #expect(later.approximate.group != original.group)
  }
  @Test func unknownMealTimeMakesTheGapUnknown() {
    let food = Edible(id: "test", name: "Food", per100: Nutrients(kcal: 600))
    let known = Bite(food, 100, at: now - 2 * 3600)
    var unknown = Bite(food, 100, at: now)
    unknown.approximate = .init(group: UUID(), period: .midday)
    #expect(Findings.gap(at: now, meals: [Serving(bites: [known])]) == 2)
    #expect(Findings.gap(at: now, meals: Serving.all([known, unknown])) == nil)
    let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now)!
    let yesterdayLate = Calendar.current.date(
      bySettingHour: 22, minute: 0, second: 0, of: yesterday)!
    let morning = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: now)!
    var unknownYesterday = Bite(food, 100, at: yesterdayLate)
    unknownYesterday.approximate = .init(group: UUID(), period: .unknown)
    let knownYesterday = Bite(food, 100, at: yesterdayLate - 3600)
    #expect(
      Findings.gap(at: morning, meals: Serving.all([knownYesterday, unknownYesterday])) == nil)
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
    #expect(diary(person(), kg: 62).suggested(for: .strength, at: now) == .gain)
    #expect(diary(person(age: 16), kg: 80).draft(.keep, goal: nil, .low, at: now) == nil)
  }
  @Test func whatCameFromHealthIsToldFromWhatWasLoggedHere() throws {
    var (here, there) = (diary(person(), kg: 90), Diary())
    here.chosen = here.draft(.keep, goal: nil, .low, at: now)
    let (mine, other) = (Bite(table[0], 50, at: now), Bite(table[1], 80, at: now))
    here.put([mine], at: now)
    there.put([other], at: now)
    here.merge(there.bites)
    #expect(here.apart.bites.map(\.id) == [mine.id])
    // Changed here, it still came from Health.
    here.put([other], at: now + 60)
    #expect(here.apart.bites.map(\.id) == [mine.id])
    here = try JSONDecoder().decode(Diary.self, from: JSONEncoder().encode(here.kept))
    #expect(here.apart.bites.map(\.id) == [mine.id])
    #expect(here.apart.plan == nil && here.apart.weighings.isEmpty)
    // The other device changed it, and that came through Health.
    there.merge(here.bites)
    there.put(there.bites.filter { $0.id == mine.id }, at: now + 120)
    here.merge(there.bites)
    #expect(here.apart.bites.isEmpty)
  }
  private func advice(
    _ diary: Diary = Diary(), sleep: Vital = Vital(), bed: Vital = Vital(),
    cardio: Cardio = Cardio(),
    _ log: Log = Log()
  ) -> [Advice] {
    diary.advice(
      sleep: sleep, bed: bed, steps: Vital(), cardio: cardio, log, .low, at: now)
  }
  private func effort(_ daysAgo: Double, _ minutes: Double, _ mets: Double?) -> Effort? {
    Effort(at: now - daysAgo * 86_400, minutes: minutes, mets: mets)
  }
  @Test func hardCardioCountsTwiceAndLightNotAtAll() {
    let cardio = Cardio([effort(1, 40, 4), effort(2, 30, 9), effort(3, 60, 2)].compactMap(\.self))
    #expect(cardio.counted(at: now) == 100)
    #expect(advice(cardio: cardio) == [.cardio(minutes: 100, target: 150)])
    #expect(advice(cardio: Cardio([effort(1, 75, 6)!])).isEmpty)
  }
  @Test func cardioAndStepsGrowFromWhatIsDone() {
    func cardio(_ minutes: Double) -> Int {
      Cardio([8, 15, 22].map { effort($0, minutes, 4)! }).goal(at: now)
    }
    #expect(Cardio().goal(at: now) == 150)
    #expect(cardio(60) == 80)
    #expect(cardio(140) == 150)
    func steps(_ count: Double, days: ClosedRange<Int> = 8...20) -> Int {
      Diary().stepGoal(
        Vital(days: days.map { Vital.Day(date: now - Double($0) * day, value: count) }), at: now)
    }
    #expect(steps(4000) == 4500)
    #expect(steps(12_000) == 7000)
    #expect(steps(4000, days: 8...12) == 7000)
    // This week does not move its own goal.
    #expect(steps(4000, days: 0...6) == 7000)
  }
  @Test func waterFollowsTheBodyAndTheTraining() {
    #expect(person().water(trained: 0, needsCare: false, at: now) == 2000)
    #expect(person(.female).water(trained: 60, needsCare: false, at: now) == 2100)
    #expect(person(nil).water(trained: 600, needsCare: false, at: now) == 2600)
    #expect(person().water(trained: 0, needsCare: true, at: now) == nil)
    #expect(person(age: 17).water(trained: 0, needsCare: false, at: now) == nil)
  }
  @Test func theSameCardioFromTwoAppsCountsOnce() {
    let run = effort(1, 60, 4)!
    var copy = run
    copy.at += 600
    #expect(Cardio([copy, run]).counted(at: now) == 70)
  }
  @Test func nothingFoundIsNotToldAsNothingDone() {
    #expect(advice().isEmpty)
    #expect(advice(cardio: Cardio([effort(40, 60, 4)!])).isEmpty)
    #expect(advice(cardio: Cardio([effort(20, 60, 4)!])) == [.cardio(minutes: 0, target: 30)])
  }
  @Test func moreMovementIsNotAdvisedWhereADoctorShould() {
    let cardio = Cardio([effort(1, 60, 4)!])
    var careful = Diary()
    careful.needsCare = true
    #expect(advice(careful, cardio: cardio).isEmpty)
    #expect(advice(diary(person(age: 17), kg: 70), cardio: cardio).isEmpty)
  }
  @Test func bedtimeIsWhenTheLongestSleepBegan() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let day = calendar.startOfDay(for: now)
    func slept(_ from: Double, _ to: Double, _ zone: Int = 0) -> Slept {
      Slept(
        from: day + from * 3600, to: day + to * 3600, zone: TimeZone(secondsFromGMT: zone * 3600))
    }
    // A nap, a night in three parts that two devices saw, and one two hours further east.
    let nights = Vital.nights(
      [
        slept(-5, -4.5), slept(-1, 2), slept(-0.5, 2), slept(2.2, 4), slept(4.5, 7),
        slept(21, 29, 2),
      ], in: calendar)
    #expect(nights.bed.days.map(\.value) == [5, 5])
    #expect(abs(nights.hours.days[0].value - 7.8) < 0.01)
  }
  @Test func aWeekIsSevenWholeDays() {
    let today = Calendar.current.startOfDay(for: now)
    func days(_ range: ClosedRange<Int>, _ value: (Int) -> Double) -> Vital {
      Vital(
        days: range.reversed().map {
          .init(
            date: Calendar.current.date(byAdding: .day, value: -$0, to: today)!, value: value($0))
        })
    }
    // Only the oldest day had steps, and today is not over.
    #expect(days(0...8) { $0 == 7 ? 70_000 : $0 == 0 ? 7 : 0 }.average(7, at: now) == 10_000)
    #expect(days(0...8) { $0 == 0 ? 14 : 7 }.average(7, at: now, withToday: true) == 8)
    // The day a week ago belongs to this week, and not to what is usual.
    #expect(days(0...35) { $0 < 8 ? 100 : 50 }.usual(at: now) == 50...50)
    // One early night among late ones is an hour or two away, and not a day.
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let start = calendar.startOfDay(for: now)
    let early = Slept(
      from: start + 17.5 * 3600, to: start + 26 * 3600, zone: calendar.timeZone)
    #expect(Vital.nights([early], in: calendar).bed.days.map(\.value) == [-0.5])
    let before = Slept(from: start - 3600, to: start + 7 * 3600, zone: calendar.timeZone)
    let nights = Vital.nights([before, early], in: calendar)
    #expect(nights.hours.days.map(\.value) == [8, 8.5])
    #expect(nights.bed.days.map(\.value) == [5, -0.5])
  }
  @Test func fibreThatIsNotSaidIsNotMissing() {
    var diary = Diary.example(until: now)
    let some = diary.advice(
      sleep: Vital(), bed: Vital(), steps: Vital(), cardio: Cardio(), Log(), .low, at: now)
    for at in diary.bites.indices { diary.bites[at].food.per100.fibre? /= 10 }
    func isAdvised(_ diary: Diary) -> Bool {
      advice(diary).contains { if case .fibre = $0 { true } else { false } }
    }
    #expect(!some.contains { if case .fibre = $0 { true } else { false } })
    #expect(isAdvised(diary))
    for at in diary.bites.indices where at.isMultiple(of: 3) {
      diary.bites[at].food.per100.fibre = nil
    }
    #expect(!isAdvised(diary))
    #expect(Intake.fibre(in: diary.bites).isLeast)
  }
  @Test func onlyABedtimeThatMovesALotIsAdvisedOn() {
    func bed(_ swing: Double, _ count: Int = 14) -> Vital {
      Vital(
        days: (0..<count).map {
          .init(date: now - Double($0) * 86_400, value: 5 + ($0.isMultiple(of: 2) ? swing : -swing))
        })
    }
    #expect(advice(bed: bed(1)).isEmpty)
    #expect(advice(bed: bed(2, 6)).isEmpty)
    #expect(advice(bed: bed(2)) == [.bedtime(minutes: 125)])
  }
  @Test func fewWeighingsMoveThePlanLess() throws {
    let all = Diary.example(until: now, burning: 2700)
    var few = all
    few.weighings = all.weighings.enumerated().filter { $0.offset % 7 == 0 }.map(\.element)
    let (sure, unsure) = (
      try #require(all.burned(.low, at: now)), try #require(few.burned(.low, at: now))
    )
    #expect(sure.isLearned && unsure.isLearned)
    #expect(unsure.spread > sure.spread)
  }
  @Test func foodThatIsNotWrittenDownNeverLowersThePlan() throws {
    var diary = Diary.example(until: now)
    diary.shifts = []
    let before = try #require(diary.plan)
    for index in diary.bites.indices { diary.bites[index].grams *= 0.72 }
    #expect(diary.burned(.low, at: now)?.isShort == true)
    #expect(
      advice(diary).first == .unwritten)
    diary.decide(.low, isWeaker: false, at: now)
    #expect(diary.plan!.kcal >= before.kcal)
  }
  @Test func trainingRaisesTheLeastFood() throws {
    let diary = diary(person(.female, age: 30, height: 160), kg: 75)
    let rests = try #require(diary.person.rests(75, at: now))
    let without = try #require(diary.draft(.lose, goal: 70, .inactive, at: now))
    let with = try #require(diary.draft(.lose, goal: 70, .inactive, training: 400, at: now))
    #expect(with.kcal > without.kcal)
    #expect(with.kcal >= min(Int(rests) + 400, with.burned) - 10)
  }
  @Test func fromSixtyFiveLosingStopsEarlier() {
    // A body mass index of 23 is 77.9 kg here.
    #expect(diary(person(age: 64), kg: 77).draft(.lose, goal: 70, .low, at: now) != nil)
    #expect(diary(person(age: 65), kg: 77).draft(.lose, goal: 70, .low, at: now) == nil)
    #expect(diary(person(age: 65), kg: 90).draft(.lose, goal: 70, .low, at: now)?.goal == 78)
    #expect(diary(person(age: 65), kg: 100).suggested(for: .strength, at: now) == .keep)
  }
  @Test func oneWhoNeedsCareIsNotHelpedToLoseWeight() throws {
    var diary = diary(person(), kg: 100)
    #expect(diary.suggested(for: .strength, at: now) == .lose)
    diary.needsCare = true
    #expect(diary.suggested(for: .strength, at: now) == .keep)
    #expect(diary.draft(.lose, goal: 90, .low, at: now) == nil)
    #expect(diary.draft(.keep, goal: nil, .low, at: now) != nil)
    // The file is backed up, and must not hold it.
    let file = try JSONEncoder().encode(diary.kept)
    #expect(!String(decoding: file, as: UTF8.self).contains("needsCare"))
  }
  @Test func energyThatDoesNotFitTheContentsIsFound() {
    let yoghurt = Nutrients(kcal: 82, protein: 3.8, carbs: 11, fat: 2.4)
    #expect(yoghurt.odd() == nil)
    var wrong = yoghurt
    wrong.kcal = 343
    #expect(wrong.odd()?.isKJ == true)
    wrong.kcal = 160
    #expect(wrong.odd()?.isKJ == false)
    let wine = Nutrients(kcal: 83, protein: 0.1, carbs: 2.6, fat: 0)
    #expect(wine.odd() != nil)
    #expect(wine.odd(alcohol: 10.3) == nil)
    #expect(table.allSatisfy { $0.per100.odd(alcohol: $0.more?[.alcohol] ?? 0) == nil })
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
  @Test func nobodyUnderweightGoesOnLosing() throws {
    var diary = try falling(0, from: 66)
    diary.chosen?.goal = 60
    diary.weighings = diary.weighings.map { Weighing(at: $0.at, kg: 62) }
    diary.decide(.low, isWeaker: false, at: now)
    let shift = try #require(diary.shifts.last)
    #expect(shift.reason == .underweight && diary.plan?.course == .keep)
    #expect(!diary.canUndo(shift))
    #expect(shift.to.kcal >= shift.from.kcal)
    // It was a wrong figure.
    diary.weighings = diary.weighings.map { Weighing(at: $0.at, kg: 70) }
    diary.correct(weighedAt: now, by: 8, .low, isWeaker: false, at: now)
    #expect(diary.plan?.course == .lose)
  }
  @Test func onlyAWrongFigureTakesUpLosingAgain() throws {
    var diary = try falling(0, from: 66)
    diary.chosen?.goal = 60
    diary.weighings = diary.weighings.map { Weighing(at: $0.at, kg: 62) }
    diary.decide(.low, isWeaker: false, at: now)
    #expect(diary.shifts.last?.reason == .underweight)
    // It was right then, and there is more weight ten days later.
    let later = now + 10 * Diary.day
    for day in 1...10 {
      diary.weighings.append(Weighing(at: now + Double(day) * Diary.day, kg: 70))
    }
    diary.correct(weighedAt: later, by: 0.1, .low, isWeaker: false, at: later)
    #expect(diary.plan?.course == .keep)
  }
  @Test func endingToLoseIsNeverLessFood() throws {
    // Less is written down than is eaten, so too little is learned to be burned.
    var diary = Diary.example(until: now)
    for index in diary.bites.indices { diary.bites[index].grams *= 0.7 }
    let low = try #require(diary.person.kg(index: 18.5))
    let kg = try #require(diary.kg)
    for index in diary.weighings.indices { diary.weighings[index].kg *= (low - 1) / kg }
    let plan = try #require(diary.plan)
    #expect(plan.course == .lose)
    diary.decide(.low, isWeaker: false, at: now)
    #expect(diary.shifts.last?.reason == .underweight)
    #expect(diary.plan!.kcal >= plan.kcal)
  }
  @Test func endingToGainTakesOnlyTheExtraFoodAway() throws {
    // A good part of what is eaten is not written down, so too little is learned to be burned.
    var gaining = Diary.example(until: now)
    gaining.shifts = []
    var plan = try #require(gaining.draft(.gain, goal: 200, .low, at: now))
    plan.since = now - 48 * day
    gaining.chosen = plan
    for index in gaining.bites.indices { gaining.bites[index].grams *= 0.76 }
    #expect(gaining.signs(at: now).contains(.little))
    let low = try #require(gaining.draft(.keep, goal: nil, .low, at: now))
    #expect(low.kcal < plan.burned)
    for needsCare in [false, true] {
      var diary = gaining
      diary.needsCare = needsCare
      let kg = try #require(diary.kg)
      diary.chosen?.goal = kg
      diary.decide(.low, isWeaker: false, at: now)
      #expect(diary.shifts.last?.reason == .reached(kg))
      #expect(diary.plan?.course == .keep)
      #expect(diary.plan!.kcal >= plan.burned)
    }
    // Another training goal can end it too.
    var other = gaining
    other.aim = .size
    let strong = try #require(other.refitted(for: .strength, .low, at: now))
    #expect(strong.course == .keep && strong.kcal >= plan.burned)
  }
  @Test func losingSlowsWhenTheTrainingGoesBack() {
    var diary = Diary.example(until: now, burning: 3200)
    diary.shifts = []
    let before = diary.plan!
    diary.decide(.low, isWeaker: true, at: now)
    #expect(diary.shifts.last?.reason == .weaker)
    #expect(diary.plan!.burned - diary.plan!.kcal < before.burned - before.kcal)
  }
  /// A weighing every other day, from `kg` and down by `perWeek`.
  private func falling(
    _ perWeek: Double, from kg: Double = 90, days: Int = 60, _ course: FoodPlan.Course = .lose
  ) throws -> Diary {
    var diary = diary(person(), kg: kg)
    diary.weighings = stride(from: days, through: 0, by: -2).map { ago in
      Weighing(at: now - Double(ago) * day, kg: kg - perWeek * Double(days - ago) / 7)
    }
    var plan = try #require(
      diary.draft(course, goal: course == .lose ? 75 : nil, .low, at: now))
    plan.since = now - Double(days) * day
    diary.chosen = plan
    return diary
  }
  @Test func aWeightThatFallsTooFastGivesMoreFood() throws {
    var diary = try falling(1.4)
    let before = try #require(diary.plan)
    guard case .falling(let pace, true) = diary.signs(at: now).first else {
      Issue.record("\(diary.signs(at: now))")
      return
    }
    #expect(abs(pace - 1.4) < 0.05)
    diary.decide(.low, isWeaker: false, at: now)
    guard case .fast = diary.shifts.last?.reason else {
      Issue.record("no shift")
      return
    }
    #expect((50...250).contains(diary.plan!.kcal - before.kcal))
    #expect(diary.plan!.kcal <= diary.plan!.burned)
    // Half a percent a week is what was planned, and the first weeks are water.
    #expect(try falling(0.45).signs(at: now).isEmpty)
    #expect(try falling(1.4, days: 24).signs(at: now).isEmpty)
    guard case .falling(_, false) = try falling(1.4, days: 34).signs(at: now).first else {
      Issue.record("not seen after five weeks")
      return
    }
  }
  @Test func fallingTooFastGivesMoreFoodAlsoNearTheLowestWeight() throws {
    var diary = try falling(1.2, from: 80)
    // From 65 years no new plan for losing is made under a body mass index of 23.
    diary.person.birth = now - 66 * 365.25 * day
    diary.chosen?.goal = 65
    #expect(!diary.canLose(at: now))
    let before = try #require(diary.plan)
    diary.decide(.low, isWeaker: false, at: now)
    guard case .fast = diary.shifts.last?.reason else {
      Issue.record("no shift")
      return
    }
    #expect(diary.plan!.kcal > before.kcal && diary.plan!.course == .lose)
  }
  @Test func losingAfterThePlanWasReachedIsSaid() throws {
    var diary = try falling(0.6)
    let since = now - 60 * day
    var to = try #require(diary.plan)
    to.course = .keep
    to.goal = nil
    diary.shifts = [
      Shift(date: since, from: diary.plan!, to: to, reason: .reached(90), changed: since)
    ]
    guard case .unplanned = diary.signs(at: now).first else {
      Issue.record("\(diary.signs(at: now))")
      return
    }
  }
  @Test func losingWithoutAPlanForItIsSaid() throws {
    guard case .unplanned(let kg) = try falling(0.6, .keep).signs(at: now).first else {
      Issue.record("not said")
      return
    }
    #expect(kg > 4)
    #expect(try falling(0.3, .keep).signs(at: now).isEmpty)
    #expect(try falling(0.6).signs(at: now).isEmpty)
  }
  @Test func underweightIsSaidFirst() throws {
    // A body mass index of 18.5 is 62.7 kg here.
    #expect(try falling(0, from: 62, .keep).signs(at: now).first == .underweight)
    #expect(try falling(0, from: 64, .keep).signs(at: now).isEmpty)
  }
  @Test func littleFoodIsAskedAboutAndNeverLowersThePlan() throws {
    var diary = Diary.example(until: now)
    #expect(!diary.signs(at: now).contains(.little))
    for index in diary.bites.indices { diary.bites[index].grams *= 0.62 }
    #expect(diary.signs(at: now).contains(.little))
    let before = try #require(diary.plan)
    diary.decide(.low, isWeaker: false, at: now)
    #expect(diary.plan!.kcal >= before.kcal)
    // What was eaten before the plan changed is not held against it.
    var changed = diary
    changed.shifts.append(
      Shift(
        date: now - 5 * day, from: before, to: before, reason: .corrected, changed: now - 5 * day))
    #expect(!changed.signs(at: now).contains(.little))
    // Those who eat the least are asked too.
    var least = diary
    for index in least.bites.indices { least.bites[index].grams *= 0.5 }
    #expect(least.signs(at: now).contains(.little))
    diary.needsCare = true
    #expect(!diary.signs(at: now).contains(.little))
  }
  @Test func stillWeakerAfterFourWeeksKeepsTheWeight() throws {
    var diary = Diary.example(until: now, burning: 3200)
    diary.shifts = []
    diary.decide(.low, isWeaker: true, at: now)
    let first = try #require(diary.shifts.last)
    #expect(first.reason == .weaker && first.to.course == .lose)
    var early = diary
    early.decide(.low, isWeaker: true, at: now + 20 * day)
    #expect(early.plan?.course == .lose)
    diary.decide(.low, isWeaker: true, at: now + 29 * day)
    #expect(diary.shifts.last?.reason == .weaker && diary.plan?.course == .keep)
    // One that was taken back is not made again.
    diary.set(try #require(diary.shifts.last), isOff: true, at: now + 30 * day)
    diary.decide(.low, isWeaker: true, at: now + 50 * day)
    #expect(diary.plan?.course == .lose)
  }
  @Test func aWrongWeighingIsWorkedOutAgainAndCanComeBack() throws {
    var diary = Diary.example(until: now)
    diary.shifts = []
    let last = try #require(diary.weighings.last)
    // As it was with the wrong figure, and the plan made from it.
    var wrong = last
    wrong.kg -= 12
    diary.weigh(wrong)
    diary.correct(weighedAt: wrong.at, .low, isWeaker: false, at: now)
    let after = diary.shifts
    // So little is not worth a change.
    var near = diary
    near.correct(weighedAt: last.at, by: 0.9, .low, isWeaker: false, at: now + day)
    #expect(near.shifts == after)
    // The right figure on the same day gives the plan as it was, or a small change from it.
    diary.weigh(last)
    diary.correct(weighedAt: last.at, .low, isWeaker: false, at: now)
    #expect(diary.shifts.count <= 1 && diary.plan?.course == diary.chosen?.course)
    if let one = after.last { #expect(one.reason == .corrected && one.from == diary.chosen) }
    for shift in after + diary.shifts { #expect(shift.to.kcal >= shift.from.kcal - 250) }
    #expect(diary.plan?.goal == diary.chosen?.goal)
  }
  @Test func aGoalReachedByAWrongWeighingIsNotReached() throws {
    var diary = Diary.example(until: now)
    diary.shifts = []
    let last = try #require(diary.weighings.last)
    let kg = try #require(diary.kg)
    diary.chosen?.goal = (kg - 2).rounded()
    var wrong = last
    wrong.kg = 45
    wrong.at = last.at
    for back in 0..<3 {
      wrong = diary.weighings[diary.weighings.count - 1 - back]
      wrong.kg = 60
      diary.weigh(wrong)
    }
    diary.decide(.low, isWeaker: false, at: now)
    #expect(diary.plan?.course == .keep)
    let right = Diary.example(until: now).weighings
    diary.weighings = right
    diary.correct(weighedAt: last.at, .low, isWeaker: false, at: now)
    #expect(diary.plan?.course == .lose)
    #expect(!diary.shifts.contains { if case .reached = $0.reason { true } else { false } })
  }
  @Test func aWeighingThatIsRemovedIsNotReadAgain() {
    var diary = Diary()
    let one = Weighing(at: now, kg: 80)
    diary.weigh(one)
    diary.unweigh(one)
    var read = one
    (read.isFromHealth, read.isOurs) = (true, true)
    diary.read([read], from: .distantPast)
    #expect(diary.weighings.isEmpty && diary.body.removedWeighings == [one.id])
    diary.weigh(one)
    #expect(diary.weighings == [one] && diary.removedWeighings == [])
    let near = Weighing(at: now + day, kg: 90)
    #expect(diary.farFrom(90, near) == one && diary.farFrom(83, near) == nil)
  }
  @Test func aMealMovesWhole() {
    let food = table[0]
    let meal = Serving(bites: [Bite(food, 50, at: now), Bite(food, 20, at: now + 600)])
    let moved = meal.moved(to: now - 7200, nil, now: now + 900)
    #expect(moved.map(\.at) == [now - 7200, now - 6600])
    #expect(moved.map(\.id) == meal.bites.map(\.id))
    #expect(meal.moved(to: now + 600, nil, now: now + 900).last?.at == now + 900)
    let evening = Bite.Approximate(group: UUID(), period: .evening)
    #expect(Set(meal.moved(to: now, evening, now: now).map(\.at)) == [now])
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
  @Test func aMealThatMakesSixIsLoggedAsOnePortion() throws {
    var diary = Diary()
    let foods = [
      Bite(table[0], 600, at: now), Bite(table[0], 5, at: now), Bite(table[0], 2, at: now),
    ]
    var pot = Dish(name: "Stew", bites: foods)
    diary.save(pot)
    diary.log(foods[0])
    diary.remember([foods[0].id], for: pot.id)
    pot.makes = 6
    diary.save(pot)
    // What was eaten before it was divided is not one portion.
    let row = try #require(diary.again(at: now, favourites: []).first { $0.kind == .saved })
    #expect(!row.isLast)
    #expect(row.bites.map(\.grams) == [100, 0.83, 0.33])
    #expect(row.dish.bites == foods)
    #expect(pot.served(at: now).map(\.grams) == [100, 0.83, 0.33])
    #expect(pot.served(6, at: now).map(\.grams) == [600, 5, 2])
    pot.makes = 0
    #expect(pot.served(at: now).map(\.grams) == [600, 5, 2])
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

@Suite struct FoodForAGoal {
  private func fed(_ kg: Double, _ course: FoodPlan.Course, for goal: Goal) -> Diary {
    var diary = diary(person(), kg: kg)
    diary.chosen = diary.draft(
      course, goal: diary.suggestedGoal(course, at: now), .low, at: now - 3 * day)
    diary.follow(goal, at: now)
    return diary
  }
  private func decide(_ diary: inout Diary, _ goal: Goal, after days: Double = 0) {
    diary.decide(.low, isWeaker: false, for: goal, at: now + days * day)
  }
  @Test func followsTheTrainingGoalAndBack() throws {
    var diary = fed(70, .keep, for: .strength)
    let old = try #require(diary.plan)
    decide(&diary, .strength)
    #expect(diary.shifts.isEmpty)
    decide(&diary, .size)
    #expect(diary.plan?.course == .gain)
    #expect(diary.shifts.map(\.reason) == [.goal(.size)])
    decide(&diary, .strength)
    #expect(diary.plan == old)
    decide(&diary, .size, after: 2)
    decide(&diary, .strength, after: 5)
    #expect(diary.plan?.course == .keep)
  }
  @Test func aChangeTakenBackStaysBack() throws {
    var diary = fed(70, .keep, for: .strength)
    decide(&diary, .size)
    diary.set(try #require(diary.shifts.last), isOff: true, at: now)
    decide(&diary, .size, after: 1)
    #expect(diary.plan?.course == .keep)
    #expect(diary.shifts.count == 1)
  }
  @Test func anotherChoiceIsKept() {
    var diary = fed(70, .gain, for: .strength)
    decide(&diary, .power)
    #expect(diary.shifts.isEmpty)
  }
  @Test func neverBeginsOrEndsLosingWeight() {
    var losing = fed(100, .lose, for: .strength)
    decide(&losing, .size)
    #expect(losing.shifts.isEmpty)
    var keeping = fed(100, .keep, for: .strength)
    keeping.aim = .strength
    decide(&keeping, .size)
    #expect(keeping.shifts.isEmpty)
  }
}

@Suite struct WishesForThePlan {
  private func draft(
    _ diary: Diary, _ course: FoodPlan.Course = .lose, _ wishes: FoodPlan.Wishes? = nil,
    goal: Double? = 85
  ) -> FoodPlan? {
    diary.draft(course, goal: goal, .low, wishes: wishes, at: now)
  }
  @Test func thePaceIsChosenWithinTheLimits() throws {
    let diary = diary(person(), kg: 95)
    let usual = try #require(draft(diary))
    let slower = try #require(draft(diary, .lose, .init(tempo: .slower)))
    let faster = try #require(draft(diary, .lose, .init(tempo: .faster)))
    #expect(faster.kcal <= usual.kcal && usual.kcal < slower.kcal && slower.kcal < slower.burned)
    #expect(faster.burned - faster.kcal <= 510)
    let old = older(kg: 95)
    #expect(draft(old, .lose, .init(tempo: .faster))?.kcal == draft(old)?.kcal)
  }
  private func older(kg: Double) -> Diary { diary(person(age: 70), kg: kg) }
  @Test func ownFiguresStayInsideTheRoomAndTheEnergyStays() throws {
    for kg in stride(from: 60.0, through: 150, by: 10) {
      let diary = diary(person(), kg: kg)
      for course in FoodPlan.Course.allCases {
        guard let usual = draft(diary, course, .init()) else { continue }
        for protein in [0.1, 1, 2, 9] {
          for fat in [0.01, 0.2, 0.4, 0.95] {
            let plan = try #require(draft(diary, course, .init(protein: protein, fat: fat)))
            #expect(plan.kcal == usual.kcal)
            #expect(abs(plan.protein * 4 + plan.carbs * 4 + plan.fat * 9 - plan.kcal) <= 15)
            #expect(plan.carbs >= 49)
            let counted = FoodPlan.counted(kg, diary.person)
            #expect(Double(plan.protein) >= counted * 0.8 - 1)
            #expect(Double(plan.protein) <= counted * 3 + 1)
            #expect(Double(plan.fat) >= counted * 0.6 - 1)
          }
        }
      }
    }
  }
  @Test func ownFiguresStayWhenThePlanFollowsTheWeight() throws {
    var diary = diary(person(), kg: 95)
    diary.chosen = draft(diary, .lose, .init(tempo: .slower, protein: 2.4, by: now + 90 * day))
    let again = try #require(diary.draft(.lose, goal: 85, .low, at: now))
    #expect(again.wishes == diary.chosen?.wishes)
    // The date was for that goal.
    let keep = try #require(diary.draft(.keep, goal: nil, .low, at: now))
    #expect(keep.wishes?.by == nil && keep.wishes?.protein == 2.4)
  }
  @Test func oneWhoCanBeHarmedGetsNoneOfIt() throws {
    var diary = diary(person(), kg: 95)
    diary.needsCare = true
    let plan = try #require(
      draft(diary, .gain, .init(protein: 2.4, by: now + 90 * day), goal: 100))
    #expect(plan.wishes == nil)
    #expect(diary.weeks(plan) == nil && diary.likely(plan, at: now) == nil)
    diary.chosen = plan
    #expect(diary.arrival(at: now) == nil)
  }
  @Test func aDateThatIsTooSoonSaysWhatIsLikelyAndLeavesTheFood() throws {
    let diary = diary(person(), kg: 95)
    let usual = try #require(draft(diary, .lose, .init(by: now + 400 * day)))
    let soon = try #require(draft(diary, .lose, .init(by: now + 30 * day)))
    #expect(soon.kcal == usual.kcal)
    #expect(diary.likely(usual, at: now) == nil)
    let likely = try #require(diary.likely(soon, at: now))
    #expect(likely > 85 && likely < 95)
    #expect(try #require(diary.weeks(soon)) * 7 > 30)
  }
  @Test func theDayIsASpanAndOnlyOnceItIsKnown() throws {
    var diary = diary(person(), kg: 95)
    diary.weighings = []
    for ago in stride(from: 28.0, through: 0, by: -2) {
      diary.weigh(Weighing(at: now - ago * day, kg: 90 + ago * 0.07))
    }
    diary.chosen = diary.draft(.lose, goal: 87, .low, at: now - 10 * day)
    #expect(diary.arrival(at: now) == .early)
    diary.chosen?.since = now - 30 * day
    guard case .between(let soon, let late) = diary.arrival(at: now) else {
      Issue.record("no span")
      return
    }
    #expect(soon < late && soon > now + 14 * day && late < now + 182 * day)
    // The weight goes the other way.
    diary.chosen = diary.draft(.gain, goal: 95, .low, at: now - 30 * day)
    #expect(diary.arrival(at: now) == .early)
  }
  /// The same food twice a day, and a weight that stands still.
  private func balanced(_ days: Int, kcal: Double = 2600, weighed: [Double]) -> Diary {
    var diary = diary(person(), kg: 90)
    let food = Edible(
      id: "food", name: "Food",
      per100: Nutrients(kcal: kcal / 2, protein: 50, carbs: 100, fat: 40, fibre: 10))
    diary.bites = (1...days).flatMap { ago in
      [8.0, 18].map { hour in
        Bite(
          food, 100, at: Calendar.current.startOfDay(for: now - Double(ago) * day) + hour * 3600)
      }
    }
    diary.chosen = draft(diary, .keep, .init())
    diary.chosen?.burned = 2800
    diary.weighings = weighed.map { Weighing(at: now - $0 * day, kg: 90) }.sorted { $0.at < $1.at }
    return diary
  }
  private let often = Array(stride(from: 0.0, through: 27, by: 3))
  @Test func theBalanceIsAnEstimateFromTheStart() throws {
    let known = try #require(balanced(4, weighed: [0]).balance(.low, at: now))
    #expect(known.eaten == 2600 && known.burned == 2800)
    #expect(abs(known.pace - -200 * 7 / FoodPlan.perKg) < 0.001)
    #expect(!known.isEatenKnown && !known.isBurnedKnown && !known.isPaceMeasured)
    #expect(try #require(balanced(5, weighed: [0]).balance(.low, at: now)).isEatenKnown)
    // Four days say little of the four weeks the pace is measured over.
    let few = try #require(balanced(4, weighed: often).balance(.low, at: now))
    #expect(few.isPaceMeasured && !few.isEatenKnown)
    #expect(try #require(balanced(19, weighed: often).balance(.low, at: now)).isEatenKnown)
    #expect(try !#require(balanced(18, weighed: often).balance(.low, at: now)).isEatenKnown)
    #expect(balanced(3, weighed: [0]).balance(.low, at: now) == nil)
  }
  @Test func eachFigureOfTheBalanceChangesWhenItIsKnown() throws {
    var diary = balanced(28, weighed: often)
    var known = try #require(diary.balance(.low, at: now))
    #expect(abs(known.pace) < 0.001 && known.isPaceMeasured && !known.isBurnedKnown)
    diary.chosen?.isLearned = true
    known = try #require(diary.balance(.low, at: now))
    #expect(abs(known.pace) < 0.001 && known.isPaceMeasured && known.isBurnedKnown)
    // The last weighing is too old to say how it goes now.
    diary.weighings.removeAll { $0.at > now - 8 * day }
    #expect(diary.pace(at: now) != nil)
    known = try #require(diary.balance(.low, at: now))
    #expect(known.pace < -0.1 && !known.isPaceMeasured && known.isBurnedKnown)
  }
  @Test func eatenIsFromTheSameTimeAsThePace() throws {
    // More was eaten in the last week than before it.
    var diary = balanced(28, weighed: often)
    let more = Edible(
      id: "more", name: "More",
      per100: Nutrients(kcal: 400, protein: 10, carbs: 50, fat: 10, fibre: 1))
    diary.bites += (1...7).map {
      Bite(more, 100, at: Calendar.current.startOfDay(for: now - Double($0) * day) + 13 * 3600)
    }
    #expect(try #require(diary.balance(.low, at: now)).eaten == 2700)
    diary.weighings = [Weighing(at: now, kg: 90)]
    #expect(try #require(diary.balance(.low, at: now)).eaten == 3000)
  }
  @Test func theBalanceIsLeftOutWhereItCouldDoHarmOrIsWrong() {
    var diary = balanced(28, weighed: often)
    diary.needsCare = true
    #expect(diary.balance(.low, at: now) == nil)
    diary = balanced(28, weighed: often)
    diary.person = person(age: 17)
    #expect(diary.balance(.low, at: now) == nil)
    diary.person = Person(sex: .male, height: 184)
    #expect(diary.balance(.low, at: now) == nil)
    diary = balanced(28, weighed: often)
    diary.chosen = nil
    #expect(diary.balance(.low, at: now) == nil)
    // Food is probably not written down.
    diary = balanced(28, kcal: 1500, weighed: often)
    #expect(diary.burned(.low, at: now)?.isShort == true)
    #expect(diary.balance(.low, at: now) == nil)
  }
  @Test func aYesTakesOwnFiguresAwayAtOnce() throws {
    for course in FoodPlan.Course.allCases {
      var diary = diary(person(), kg: 95)
      let goal = course == .keep ? nil : course == .lose ? 85.0 : 100
      diary.chosen = draft(
        diary, course, .init(tempo: .slower, protein: 2.8, by: now + 90 * day), goal: goal)
      diary.answer(needsCare: true, .low, at: now)
      let plan = try #require(diary.plan)
      #expect(plan.wishes == nil && plan.course == (course == .lose ? .keep : course))
      #expect(plan.protein == draft(diary, plan.course, goal: plan.goal)?.protein)
    }
  }
  @Test func aYesWithoutTheHeightLeavesNoPlan() throws {
    var diary = diary(person(), kg: 95)
    diary.chosen = draft(diary, .gain, .init(protein: 2.8), goal: 100)
    diary.person.height = nil
    diary.answer(needsCare: true, .low, at: now)
    #expect(diary.plan == nil)
  }
  @Test func ownProteinAloneLeavesCarbohydrate() throws {
    for kg in stride(from: 60.0, through: 150, by: 10) {
      var diary = diary(person(), kg: kg)
      for course in FoodPlan.Course.allCases {
        guard let plan = draft(diary, course, .init(protein: 3), goal: course == .gain ? 160 : 58)
        else { continue }
        #expect(plan.carbs >= 49 && plan.kept.carbs >= 49, "\(kg) \(course)")
        diary.chosen = plan
      }
    }
  }
  @Test func aPlanFromBeforeHasNoWishes() throws {
    let plan = try #require(draft(diary(person(), kg: 95)))
    let text = String(decoding: try JSONEncoder().encode(plan), as: UTF8.self)
    #expect(!text.contains("wishes"))
    #expect(try JSONDecoder().decode(FoodPlan.self, from: Data(text.utf8)) == plan)
  }
}
