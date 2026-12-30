import Foundation
import Testing
@testable import WidgetSnapshot

struct WidgetDataTests {
  #if canImport(ActivityKit)
  @Test func activityIsDrawnAgainWhenTheRestIsOver() {
    let now = Date(timeIntervalSinceReferenceDate: 1_000)
    var state = WorkoutActivity.ContentState(
      exercise: "Squat", set: "50 kg", restFrom: now, restUntil: nil)
    #expect(state.staleDate(at: now) == now.addingTimeInterval(900))
    state.restUntil = now.addingTimeInterval(180)
    #expect(state.staleDate(at: now) == now.addingTimeInterval(180))
    state.restUntil = now.addingTimeInterval(300)
    #expect(state.staleDate(at: now) == now.addingTimeInterval(300))
    state.restUntil = now.addingTimeInterval(-30)
    #expect(state.staleDate(at: now) == now.addingTimeInterval(900))
  }
  #endif

  #if canImport(ActivityKit)
  @Test func aSetSaysWhereItIsInTheExercise() {
    var state = WorkoutActivity.ContentState(exercise: "Squat", set: "50 kg")
    #expect(state.place == nil)
    state.number = 2
    #expect(state.place == "Set 2")
    state.sets = 4
    #expect(state.place == "Set 2 of 4")
    state.number = 5
    #expect(state.place == "Set 5")
  }
  #endif

  @Test func watchRecoverySchedulesChangesAndDistinguishesUnavailableFromRested() {
    let now = Date(timeIntervalSinceReferenceDate: 1_000)
    let first = now.addingTimeInterval(60)
    let second = now.addingTimeInterval(120)
    let recovery = WatchRecovery(hidden: false, restedAt: [now, first, first, second])

    #expect(recovery.recovering(at: now) == 3)
    #expect(recovery.recovering(at: first) == 1)
    #expect(recovery.recovering(at: second) == 0)
    #expect(recovery.changes(after: now) == [first, second])
    #expect(WatchRecovery(hidden: false, restedAt: nil).recovering(at: now) == nil)
    #expect(WatchRecovery(hidden: true, restedAt: [first]).recovering(at: now) == nil)
    #expect(WatchRecovery(hidden: true, restedAt: [first]).changes(after: now).isEmpty)
  }

  @Test func watchRecoveryKeepsChangesAfterMidnight() throws {
    let calendar = try osloCalendar()
    let beforeMidnight = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 12, day: 28, hour: 23, minute: 55)))
    let afterMidnight = beforeMidnight.addingTimeInterval(10 * 60)
    let recovery = WatchRecovery(hidden: false, restedAt: [afterMidnight])

    #expect(recovery.changes(after: beforeMidnight) == [afterMidnight])
    #expect(recovery.recovering(at: beforeMidnight) == 1)
    #expect(recovery.recovering(at: afterMidnight) == 0)
  }

  @Test func watchTrainingKeepsSessionButNotYesterdaySetAfterMidnight() throws {
    let calendar = try osloCalendar()
    let beforeMidnight = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 12, day: 28, hour: 23, minute: 55)))
    let training = WidgetData.Training(name: "Push", exercise: "Bench press", set: "60 kg × 8")
    let snapshot = WidgetData(
      updated: beforeMidnight, timeZone: calendar.timeZone.identifier, training: training,
      active: true, days: [], foodHidden: true, food: nil,
      recoveryHidden: true, restedAt: nil, places: [])

    #expect(snapshot.carried(to: beforeMidnight, calendar: calendar)?.training == training)
    let midnight = beforeMidnight.addingTimeInterval(5 * 60)
    let later = try #require(snapshot.carried(to: midnight, calendar: calendar))
    #expect(later.training == .init(name: "Push", exercise: nil, set: nil))
    #expect(!later.active)
  }

  private func osloCalendar() throws -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Oslo"))
    return calendar
  }

  private func snapshot(updated: Date) -> WidgetData {
    WidgetData(
      updated: updated, timeZone: "Europe/Oslo", training: nil, active: false, days: [],
      foodHidden: true, food: nil, recoveryHidden: true, restedAt: nil, places: [])
  }

  @Test func retainedFoodRequiresAVisibleSnapshotAndRespectsHiddenNutrients() throws {
    let calendar = try osloCalendar()
    let now = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 3, day: 29, hour: 12)))
    var data = snapshot(updated: now)
    data.foodHidden = false
    data.food = .init(
      loggedToday: true, kcal: 400, protein: 30, carbs: 40, fat: 10,
      suggestions: [.init(date: now, name: "Lunch")])
    let retained = try #require(data.retainingFood(
      at: now, showCalories: false, showNutrients: false, calendar: calendar))

    #expect(retained.food?.loggedToday == true)
    #expect(retained.food?.suggestion(at: now) == "Lunch")
    #expect(retained.food?.kcal == nil)
    #expect(retained.food?.protein == nil)
    #expect(retained.food?.carbs == nil)
    #expect(retained.food?.fat == nil)
    data.foodHidden = true
    #expect(data.retainingFood(
      at: now, showCalories: true, showNutrients: true, calendar: calendar) == nil)
    data.foodHidden = false
    let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: now))
    let nextDay = try #require(data.retainingFood(
      at: tomorrow, showCalories: true, showNutrients: true, calendar: calendar))
    #expect(nextDay.food?.loggedToday == false)
    #expect(nextDay.food?.kcal == nil)
    #expect(nextDay.food?.suggestion(at: tomorrow) == "Lunch")
  }

  @Test func theMuscleThatIsReadyFirstIsNamedWithWhen() throws {
    let calendar = try osloCalendar()
    let locale = Locale(identifier: "nb_NO")
    let now = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 12, day: 30, hour: 14, minute: 10)))
    var data = snapshot(updated: now)
    data.muscles = ["Chest", "Back", "Shoulders", "Quads"]
    data.restedAt = [47, 0, 4, 20].map { now.addingTimeInterval($0 * 3600) }
    let resting = data.resting(at: now)

    #expect(resting.map(\.muscle) == ["Shoulders", "Quads", "Chest"])
    #expect(resting.map(\.line).last == "Chest is resting")
    #expect(resting.first?.line == "Shoulders are resting")
    #expect(resting.map { $0.ready(at: now, calendar: calendar, locale: locale) }
      == ["Ready about 19:00", "Ready tomorrow", "Ready fredag"])
    #expect(data.resting(at: now.addingTimeInterval(20 * 3600)).map(\.muscle) == ["Chest"])
    data.muscles = nil
    #expect(data.resting(at: now).isEmpty)
  }

  @Test func theNextSessionKeepsItsFirstExerciseOverNight() throws {
    let calendar = try osloCalendar()
    let evening = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 5, day: 4, hour: 22)))
    var data = snapshot(updated: evening)
    data.training = .init(name: "Legs", exercise: "Squat", set: "80 kg", picture: "move-squat")
    let morning = evening.addingTimeInterval(9 * 3600)

    #expect(data.carried(to: morning, calendar: calendar)?.training
      == .init(name: "Legs", exercise: "Squat", set: nil, picture: "move-squat"))
    data.active = true
    #expect(data.carried(to: morning, calendar: calendar)?.training
      == .init(name: "Legs", exercise: nil, set: nil))
  }

  @Test func timelineChangesAreOrderedAndExcludePastAndNextDay() {
    let now = Date(timeIntervalSinceReferenceDate: 1_000)
    let end = now.addingTimeInterval(100)
    let first = now.addingTimeInterval(30)
    let second = now.addingTimeInterval(60)
    let meal = now.addingTimeInterval(80)
    var data = snapshot(updated: now)
    data.restedAt = [second, now, first, first, end, now.addingTimeInterval(-1)]
    data.food = WidgetData.Food(
      loggedToday: false, kcal: nil, protein: nil, carbs: nil, fat: nil,
      suggestions: [.init(date: meal, name: "Lunch")])

    #expect(data.changes(after: now, before: end, including: [second]) == [first, second, meal])
  }

  @Test func suggestionUsesTheScheduledTimeAndCanExpire() {
    let now = Date(timeIntervalSinceReferenceDate: 1_000)
    let later = now.addingTimeInterval(30 * 60)
    let food = WidgetData.Food(
      loggedToday: false, kcal: nil, protein: nil, carbs: nil, fat: nil,
      suggestions: [.init(date: now, name: "Lunch"), .init(date: later, name: nil)])

    #expect(food.suggestion(at: now.addingTimeInterval(-1)) == nil)
    #expect(food.suggestion(at: now) == "Lunch")
    #expect(food.suggestion(at: later) == nil)
  }

  @Test func relevanceFollowsTheChosenPriorityAndShownSettings() throws {
    let calendar = try osloCalendar()
    let now = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 3, day: 29, hour: 12)))
    let training = WidgetData.Training(name: "Today", exercise: nil, set: nil)
    var data = snapshot(updated: now)
    data.training = training
    data.active = true
    data.foodHidden = false
    data.food = .init(
      loggedToday: true, kcal: nil, protein: nil, carbs: nil, fat: nil,
      suggestions: [.init(date: now, name: "Lunch")])
    data.recoveryHidden = false
    data.restedAt = [now.addingTimeInterval(60), now]

    #expect(data.relevance(at: now, nearby: true, calendar: calendar) == .active(training))
    data.active = false
    #expect(data.relevance(at: now, nearby: true, calendar: calendar) == .nearby(training))
    #expect(data.relevance(at: now, nearby: false, calendar: calendar) == .food("Lunch"))
    data.foodHidden = true
    #expect(data.relevance(at: now, nearby: false, calendar: calendar) == .recovery(1))
    data.recoveryHidden = true
    #expect(data.relevance(at: now, nearby: false, calendar: calendar) == .next(training))
    data.training = nil
    #expect(data.relevance(at: now, nearby: true, calendar: calendar) == .empty)
  }

  @Test func relevanceChangesWhenTheMealAndRecoveryExpire() throws {
    let calendar = try osloCalendar()
    let now = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 3, day: 29, hour: 12)))
    let rested = now.addingTimeInterval(30)
    let mealEnds = now.addingTimeInterval(60)
    var data = snapshot(updated: now)
    data.foodHidden = false
    data.food = .init(
      loggedToday: false, kcal: nil, protein: nil, carbs: nil, fat: nil,
      suggestions: [.init(date: now, name: "Lunch"), .init(date: mealEnds, name: nil)])
    data.recoveryHidden = false
    data.restedAt = [rested]

    #expect(data.relevance(at: now, nearby: false, calendar: calendar) == .food("Lunch"))
    #expect(data.changes(after: now, before: mealEnds.addingTimeInterval(1)) == [rested, mealEnds])
    #expect(data.relevance(at: mealEnds, nearby: false, calendar: calendar) == .recovery(0))
  }

  private func fullSnapshot(updated: Date, calendar: Calendar) -> WidgetData {
    var data = snapshot(updated: updated)
    data.training = .init(name: "Push", exercise: "Bench press", set: "60 kg × 8")
    data.active = true
    data.days = (0..<7).reversed().compactMap { offset in
      calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: updated)).map {
        .init(date: $0, trained: offset == 0, foodLogged: offset == 1 ? true : nil)
      }
    }
    data.foodHidden = false
    data.food = .init(
      loggedToday: true, kcal: 2_000, protein: 100, carbs: 200, fat: 70,
      suggestions: [
        .init(date: updated, name: nil),
        .init(date: updated.addingTimeInterval(9 * 3600), name: "Oatmeal"),
      ])
    return data
  }

  @Test func theNextDayKeepsWhatStillHoldsAndDropsTheDayBefore() throws {
    let calendar = try osloCalendar()
    let evening = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 5, day: 4, hour: 22)))
    let midnight = evening.addingTimeInterval(2 * 3600)
    let data = fullSnapshot(updated: evening, calendar: calendar)
    let carried = try #require(data.carried(to: midnight, calendar: calendar))

    #expect(carried.training == .init(name: "Push", exercise: nil, set: nil))
    #expect(!carried.active)
    #expect(carried.food?.loggedToday == false)
    #expect(carried.food?.kcal == nil)
    #expect(carried.days.map(\.trained) == [false, false, false, false, false, true, false])
    #expect(carried.days.map(\.foodLogged) == [nil, nil, nil, nil, true, nil, nil])
    #expect(carried.days.last?.date == midnight)
    #expect(carried.mealInTheMorning(after: midnight, calendar: calendar) == "Oatmeal")
    #expect(data.carried(to: evening.addingTimeInterval(-1), calendar: calendar) == nil)
  }

  @Test func anotherTimeZoneKeepsTheDaysAndDropsMealTimes() throws {
    let oslo = try osloCalendar()
    let noon = try #require(oslo.date(from: DateComponents(
      year: 2026, month: 5, day: 4, hour: 12)))
    var newYork = oslo
    newYork.timeZone = try #require(TimeZone(identifier: "America/New_York"))
    let carried = try #require(
      fullSnapshot(updated: noon, calendar: oslo).carried(to: noon, calendar: newYork))

    #expect(carried.active)
    #expect(carried.days.last?.trained == true)
    #expect(carried.days.last?.date == newYork.startOfDay(for: noon))
    #expect(carried.food?.suggestions.isEmpty == true)
  }

  @Test func nightGivesWayToASessionAndAMeal() throws {
    let calendar = try osloCalendar()
    let night = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 5, day: 4, hour: 5, minute: 59)))
    let training = WidgetData.Training(name: "Push", exercise: nil, set: nil)
    var data = snapshot(updated: night)
    data.training = training

    #expect(data.relevance(at: night, nearby: false, calendar: calendar) == .night)
    #expect(data.relevance(
      at: night.addingTimeInterval(60), nearby: false, calendar: calendar) == .next(training))
    data.foodHidden = false
    data.food = .init(
      loggedToday: false, kcal: nil, protein: nil, carbs: nil, fat: nil,
      suggestions: [.init(date: night, name: "Toast")])
    #expect(data.relevance(at: night, nearby: false, calendar: calendar) == .food("Toast"))
    data.active = true
    #expect(data.relevance(at: night, nearby: false, calendar: calendar) == .active(training))
  }

  @Test(arguments: [
    ([-1.0], "All muscles are rested."),
    ([2, 20], "1 more muscle rested by morning."),
    ([2, 3], "All muscles will be rested by morning."),
    ([20], "1 muscle is recovering."),
  ])
  func nightTellsHowTheMusclesWillBeInTheMorning(hours: [Double], text: String) throws {
    let calendar = try osloCalendar()
    let night = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 5, day: 4, hour: 1)))
    var data = snapshot(updated: night)
    data.restedAt = hours.map { night.addingTimeInterval($0 * 3600) }

    #expect(data.recoveryTonight(at: night, calendar: calendar) == nil)
    data.recoveryHidden = false
    #expect(data.recoveryTonight(at: night, calendar: calendar) == text)
  }

  @Test func nightsAreFoundAlsoWhenTheClockChanges() throws {
    let calendar = try osloCalendar()
    let evening = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 3, day: 28, hour: 22)))
    let nights = WidgetData.nights(
      after: evening, before: WidgetData.timeline(from: evening, calendar: calendar),
      calendar: calendar)

    #expect(nights.map { calendar.component(.hour, from: $0) }
      == [0, 6, 0, 6, 0, 6, 0, 6, 0, 6, 0, 6, 0, 6])
  }

  @Test func aLockedPhoneIsReadAgainSoonByDayAndInTheMorningByNight() throws {
    let calendar = try osloCalendar()
    let noon = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 5, day: 4, hour: 12)))
    let night = noon.addingTimeInterval(-9 * 3600)
    let locked = WidgetCopy(isLocked: true)

    #expect(locked.nextRead(after: noon, calendar: calendar) == noon.addingTimeInterval(1800))
    #expect(locked.nextRead(after: night, calendar: calendar) == night.addingTimeInterval(3 * 3600))
  }
}
