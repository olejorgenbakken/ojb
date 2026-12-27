import SwiftUI

struct Meal: Identifiable {
  let id = UUID()
  var time: String, food: Meals, name: String, kcal: Int, protein: Int
}
struct Day: Identifiable {
  let id: Int
  var value: Double
  var trend: Double
  var date: Date { Calendar.current.date(byAdding: .day, value: id, to: .now)! }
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
  var training = false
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
