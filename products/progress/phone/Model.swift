import SwiftUI

struct Meal: Identifiable {
  let id = UUID()
  var time: String, food: Meals, name: String, kcal: Int, protein: Int
}
/// One thing that happened, and everything the app changed because of it.
struct Cause: Identifiable {
  let id = UUID()
  var mark: Mark, name: String, value: String, effects: [Effect]
}
struct Effect: Identifiable {
  let id = UUID()
  var mark: Mark, from: String?, to: String
}
struct Day: Identifiable {
  let id: Int
  var value: Double
  var trend: Double
  var date: Date { Calendar.current.date(byAdding: .day, value: id, to: .now)! }
}
struct Muscle: Identifiable {
  var id: String { name }
  let name: String, parts: Set<String>, ready: Double, sets: Int, range: ClosedRange<Int>,
    lift: String, best: [Double]
  static let all = [
    Muscle(
      name: "Chest", parts: ["chest"], ready: 1, sets: 13, range: 12...18, lift: "Bench press",
      best: [96, 97, 97, 99, 100, 102, 103, 105]),
    Muscle(
      name: "Arms", parts: ["biceps", "triceps", "forearm"], ready: 0.95, sets: 12, range: 12...18,
      lift: "Curl", best: [38, 38, 39, 40, 40, 41, 41, 42]),
    Muscle(
      name: "Back", parts: ["upper-back", "trapezius", "lower-back"], ready: 0.5, sets: 12,
      range: 10...14, lift: "Row", best: [84, 84, 86, 87, 87, 88, 90, 91]),
    Muscle(
      name: "Legs",
      parts: ["quadriceps", "hamstring", "gluteal", "calves", "adductors", "tibialis"], ready: 0.15,
      sets: 9, range: 10...16, lift: "Squat", best: [128, 130, 129, 132, 133, 133, 136, 137]),
    Muscle(
      name: "Shoulders", parts: ["deltoids"], ready: 0.6, sets: 7, range: 8...12,
      lift: "Overhead press", best: [58, 58, 59, 60, 60, 60, 61, 62]),
    Muscle(
      name: "Core", parts: ["abs", "obliques"], ready: 0.85, sets: 4, range: 4...8,
      lift: "Cable crunch", best: [50, 52, 52, 55, 55, 57, 57, 60]),
  ]
  static var ready: [String: Double] {
    Dictionary(
      uniqueKeysWithValues: all.flatMap { muscle in muscle.parts.map { ($0, muscle.ready) } })
  }
}

@Observable final class Model {
  var next = [
    Meal(time: "18:30", food: .dinner, name: "Salmon, potatoes, broccoli", kcal: 690, protein: 46),
    Meal(time: "21:00", food: .evening, name: "Cottage cheese and berries", kcal: 230, protein: 26),
  ]
  var eaten = [
    Meal(time: "15:20", food: .snack, name: "Skyr and banana", kcal: 260, protein: 24),
    Meal(time: "12:10", food: .lunch, name: "Chicken wrap", kcal: 620, protein: 44),
    Meal(time: "07:40", food: .breakfast, name: "Oats and blueberries", kcal: 460, protein: 32),
  ]
  var causes = [
    Cause(
      mark: .topic(.burned), name: "You burn less", value: "2 850",
      effects: [Effect(mark: .topic(.food), from: "2 540", to: "2 480 kcal")]),
    Cause(
      mark: .symbol("chart.line.uptrend.xyaxis", .go), name: "Bench is up", value: "5 kg",
      effects: [
        Effect(mark: .topic(.training), from: "80", to: "\(82.5.formatted()) kg"),
        Effect(mark: .muscle("Chest"), from: "12", to: "13 chest sets"),
      ]),
    Cause(
      mark: .symbol("calendar", .secondary), name: "Wednesday is full", value: "15:00",
      effects: [Effect(mark: .muscle("Legs"), from: "Wed", to: "Legs on Thursday")]),
    Cause(
      mark: .symbol("chart.line.flattrend.xyaxis", .yellow), name: "Leg press stands still",
      value: "3 weeks",
      effects: [Effect(mark: .muscle("Legs"), from: "Leg press", to: "Hack squat")]),
  ]
  var sore: Set<String> = []
  var training = false
  var running = false
  var restUntil: Date?
  var kcalLeft: Int { 2480 - eaten.reduce(0) { $0 + $1.kcal } }
  var proteinLeft: Int { max(0, 175 - eaten.reduce(0) { $0 + $1.protein }) }

  func log(_ meal: Meal) {
    next.removeAll { $0.id == meal.id }
    eaten.insert(meal, at: 0)
  }

  static let weight: [Day] = (-90...0).map { day in
    let trend = 90.2 - Double(day) * 0.052 + sin(Double(day) / 11) * 0.25
    return Day(id: day, value: trend + sin(Double(day * day)) * 0.55, trend: trend)
  }
  static let forecast = [Day(id: 0, value: 90.2, trend: 0), Day(id: 81, value: 85, trend: 0)]
}
