import Foundation
import Testing
@testable import WidgetSnapshot

struct WidgetDataTests {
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

  @Test func snapshotMustNotBeFromTheFutureOrAnotherDay() throws {
    let calendar = try osloCalendar()
    let updated = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 3, day: 29, hour: 23, minute: 59)))
    let nextDay = try #require(calendar.date(byAdding: .minute, value: 1, to: updated))
    let data = snapshot(updated: updated)

    #expect(data.isCurrent(at: updated, calendar: calendar))
    #expect(!data.isCurrent(at: updated.addingTimeInterval(-1), calendar: calendar))
    #expect(!data.isCurrent(at: nextDay, calendar: calendar))
  }

  @Test func snapshotRemainsCurrentAcrossDaylightSavingChange() throws {
    let calendar = try osloCalendar()
    let before = try #require(calendar.date(from: DateComponents(
      year: 2026, month: 3, day: 29, hour: 1, minute: 59)))
    let after = before.addingTimeInterval(120)

    #expect(snapshot(updated: before).isCurrent(at: after, calendar: calendar))
  }

  @Test func snapshotFromAnotherTimeZoneIsNotCurrent() throws {
    let oslo = try osloCalendar()
    let date = try #require(oslo.date(from: DateComponents(
      year: 2026, month: 3, day: 29, hour: 12)))
    var london = oslo
    london.timeZone = try #require(TimeZone(identifier: "Europe/London"))

    #expect(!snapshot(updated: date).isCurrent(at: date, calendar: london))
  }

  @Test func retainedFoodRequiresACurrentVisibleSnapshotAndRespectsHiddenNutrients() throws {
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
    #expect(data.retainingFood(
      at: tomorrow, showCalories: true, showNutrients: true, calendar: calendar) == nil)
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

  @Test func relevanceFollowsTheChosenPriorityAndShownSettings() {
    let now = Date(timeIntervalSinceReferenceDate: 1_000)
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

    #expect(data.relevance(at: now, nearby: true) == .active(training))
    data.active = false
    #expect(data.relevance(at: now, nearby: true) == .nearby(training))
    #expect(data.relevance(at: now, nearby: false) == .food("Lunch"))
    data.foodHidden = true
    #expect(data.relevance(at: now, nearby: false) == .recovery(1))
    data.recoveryHidden = true
    #expect(data.relevance(at: now, nearby: false) == .next(training))
    data.training = nil
    #expect(data.relevance(at: now, nearby: true) == .empty)
  }

  @Test func relevanceChangesWhenTheMealAndRecoveryExpire() {
    let now = Date(timeIntervalSinceReferenceDate: 1_000)
    let rested = now.addingTimeInterval(30)
    let mealEnds = now.addingTimeInterval(60)
    var data = snapshot(updated: now)
    data.foodHidden = false
    data.food = .init(
      loggedToday: false, kcal: nil, protein: nil, carbs: nil, fat: nil,
      suggestions: [.init(date: now, name: "Lunch"), .init(date: mealEnds, name: nil)])
    data.recoveryHidden = false
    data.restedAt = [rested]

    #expect(data.relevance(at: now, nearby: false) == .food("Lunch"))
    #expect(data.changes(after: now, before: mealEnds.addingTimeInterval(1)) == [rested, mealEnds])
    #expect(data.relevance(at: mealEnds, nearby: false) == .recovery(0))
  }
}
