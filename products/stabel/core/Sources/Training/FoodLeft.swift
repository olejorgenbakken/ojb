import Foundation

/// What is left to eat today, as the phone sends it to the watch. What is not shown is not in it.
nonisolated struct FoodLeft: Codable, Hashable, Sendable {
  struct Part: Codable, Hashable, Sendable {
    var eaten: Double
    /// Nothing without a plan.
    var target: Double?
  }
  /// The day it was where the phone is, since the start of a day moves between time zones.
  private var day: DateComponents
  private(set) var kcal: Part?, protein: Part?, carbs: Part?, fat: Part?

  init(_ diary: Diary, at now: Date, calories: Bool, nutrients: Bool) {
    let (eaten, targets) = (diary.total(on: now), diary.targets)
    func part(_ of: KeyPath<Nutrients, Double>) -> Part {
      Part(eaten: eaten[keyPath: of], target: targets?[keyPath: of])
    }
    day = Self.day(now)
    if calories { kcal = part(\.kcal) }
    if nutrients { (protein, carbs, fat) = (part(\.protein), part(\.carbs), part(\.fat)) }
  }

  func withoutTargets() -> Self {
    var left = self
    for part in [\Self.kcal, \.protein, \.carbs, \.fat] {
      left[keyPath: part]?.target = nil
    }
    return left
  }

  /// Food is only logged on the phone, so nothing has been eaten on a day it has not sent.
  /// Nothing when there is nothing to say.
  func seen(at now: Date) -> Self? {
    var seen = self
    if day != Self.day(now) {
      seen.day = Self.day(now)
      for part in [\Self.kcal, \.protein, \.carbs, \.fat] { seen[keyPath: part]?.eaten = 0 }
    }
    return [seen.kcal, seen.protein, seen.carbs, seen.fat].contains {
      $0.map { $0.eaten > 0 || $0.target != nil } ?? false
    } ? seen : nil
  }
  private static func day(_ date: Date) -> DateComponents {
    Calendar.current.dateComponents([.year, .month, .day], from: date)
  }
}
