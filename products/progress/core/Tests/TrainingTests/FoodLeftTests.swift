import Foundation
import Testing

@testable import Training

private let now = Calendar.current.date(
  bySettingHour: 20, minute: 0, second: 0, of: Date(timeIntervalSince1970: 1_790_000_000))!

@Suite struct LeftOnTheWatch {
  private let diary = Diary.example(until: now)

  @Test func whatIsNotShownIsNotSent() {
    let protein = FoodLeft(diary, at: now, calories: false, nutrients: true)
    #expect(protein.kcal == nil && protein.protein != nil)
    let energy = FoodLeft(diary, at: now, calories: true, nutrients: false)
    #expect(energy.kcal != nil && energy.protein == nil && energy.carbs == nil && energy.fat == nil)
    #expect(FoodLeft(diary, at: now, calories: false, nutrients: false).seen(at: now) == nil)
  }
  @Test func aNewDayStartsWithNothingEaten() throws {
    let sent = FoodLeft(diary, at: now, calories: true, nutrients: true)
    #expect(try #require(sent.seen(at: now)?.kcal).eaten > 0)
    let next = try #require(sent.seen(at: now + Diary.day))
    #expect(next.kcal?.eaten == 0 && next.fat?.eaten == 0)
    #expect(next.kcal?.target == sent.kcal?.target)
  }
  @Test func targetsCanBeWithheldWithoutLosingFood() throws {
    let sent = FoodLeft(diary, at: now, calories: true, nutrients: true).withoutTargets()
    let seen = try #require(sent.seen(at: now))
    #expect((seen.kcal?.eaten ?? 0) > 0)
    #expect(
      seen.kcal?.target == nil && seen.protein?.target == nil && seen.carbs?.target == nil
        && seen.fat?.target == nil)
  }
  @Test func nothingIsSaidWithoutAPlanOrFood() {
    #expect(FoodLeft(Diary(), at: now, calories: true, nutrients: true).seen(at: now) == nil)
  }
  @Test func itIsTheSameAllDayUntilSomethingIsEaten() {
    #expect(
      FoodLeft(diary, at: now, calories: true, nutrients: true)
        == FoodLeft(diary, at: now + 60, calories: true, nutrients: true))
  }
}
