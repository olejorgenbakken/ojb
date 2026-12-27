import SwiftUI
import WatchKit

/// Food on the watch: what is left today, and the usual things one tap away.
@main struct FoodWatch: App {
  @State private var day = Day()
  @State private var path: [Food] =
    UserDefaults.standard.string(forKey: "show") == "amount" ? [Day.usual[0]] : []
  @State private var page = UserDefaults.standard.integer(forKey: "page")
  var body: some Scene {
    WindowGroup {
      NavigationStack(path: $path) {
        TabView(selection: $page) {
          Left(day: day).tag(0)
          if Shown.nutrients.isOn { Nutrients(day: day).tag(1) }
          List { Shown.Switches([.calories, .nutrients]) }.tag(2).navigationTitle("Shown")
            .containerBackground(Color.orange.gradient.opacity(0.35), for: .tabView)
        }
        .tabViewStyle(.verticalPage)
        .navigationDestination(for: Food.self) { food in
          Amount(food: food) { day.log(food, grams: $0) }
        }
      }.tint(.orange)
    }
  }
}
struct Food: Hashable {
  var name: String, symbol: String
  /// What was eaten last time, which is what it starts at.
  var grams: Double
  /// In 100 grams.
  var kcal: Double, protein: Double, carbs: Double, fat: Double
}
@Observable final class Day {
  static let usual = [
    Food(
      name: "Skyr", symbol: "cup.and.saucer.fill", grams: 250, kcal: 64, protein: 11, carbs: 4,
      fat: 0.2),
    Food(
      name: "Banana", symbol: "carrot.fill", grams: 120, kcal: 88, protein: 1.1, carbs: 20,
      fat: 0.3),
    Food(
      name: "Shake", symbol: "waterbottle.fill", grams: 330, kcal: 67, protein: 9, carbs: 5,
      fat: 1.2),
  ]
  static let target = (kcal: 2480.0, protein: 180.0, carbs: 250.0, fat: 75.0)
  private(set) var eaten = (kcal: 1340.0, protein: 112.0, carbs: 128.0, fat: 38.0)
  private(set) var last: (food: Food, grams: Double)?
  var left: Int { Int((Self.target.kcal - eaten.kcal).rounded()) }

  func log(_ food: Food, grams: Double) {
    add(food, grams)
    last = (food, grams)
    WKInterfaceDevice.current().play(.success)
  }
  func undo() {
    guard let last else { return }
    add(last.food, -last.grams)
    self.last = nil
    WKInterfaceDevice.current().play(.click)
  }
  private func add(_ food: Food, _ grams: Double) {
    let share = grams / 100
    eaten.kcal += food.kcal * share
    eaten.protein += food.protein * share
    eaten.carbs += food.carbs * share
    eaten.fat += food.fat * share
  }
}
/// Goes when the figures are the person's own.
struct Example: View {
  var body: some View { Text("Example").font(.caption2).foregroundStyle(.secondary) }
}
struct Left: View {
  var day: Day
  var body: some View {
    VStack(spacing: 6) {
      if Shown.calories.isOn {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
          Text(day.left, format: .number).font(.sans(44, .largeTitle, bold: true))
            .contentTransition(.numericText())
          Text("kcal").foregroundStyle(.secondary)
        }.accessibilityElement(children: .combine).accessibilityLabel("\(day.left) kcal left")
        Example()
        Gauge(value: min(day.eaten.kcal, Day.target.kcal), in: 0...Day.target.kcal) {}
          .gaugeStyle(.accessoryLinearCapacity).tint(.orange).accessibilityHidden(true)
      }
      HStack(spacing: 6) {
        ForEach(Day.usual, id: \.self) { food in
          NavigationLink(value: food) {
            VStack(spacing: 4) {
              Icon(.symbol(food.symbol, .orange), size: 34)
              Text(
                Shown.calories.isOn
                  ? "\(Int(food.kcal * food.grams / 100))" : "\(food.grams.formatted()) g"
              ).font(.sans(14, .caption, bold: true))
            }
            .frame(maxWidth: .infinity, minHeight: 72)
            .background(Color(white: 0.2), in: .rect(cornerRadius: 16))
          }.buttonStyle(.plain).accessibilityLabel(food.name)
        }
      }
    }
    .toolbar {
      if day.last != nil {
        ToolbarItem(placement: .topBarLeading) {
          Button("Undo", systemImage: "arrow.uturn.backward") { withAnimation { day.undo() } }
        }
      }
    }
    .navigationTitle(Shown.calories.isOn ? "Left" : "Food")
    .containerBackground(Color.orange.gradient.opacity(0.35), for: .tabView)
  }
}
/// The crown sets how much. It starts at what was eaten last time, so most often it is only Log.
struct Amount: View {
  var food: Food
  var log: (Double) -> Void
  @State private var grams: Double
  @Environment(\.dismiss) private var dismiss
  init(food: Food, log: @escaping (Double) -> Void) {
    self.food = food
    self.log = log
    _grams = State(initialValue: food.grams)
  }
  var body: some View {
    VStack(spacing: 0) {
      HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text(grams, format: .number).font(.sans(48, .largeTitle, bold: true)).monospacedDigit()
        Text("g").foregroundStyle(.secondary)
      }
      if Shown.calories.isOn {
        Text("\(Int(food.kcal * grams / 100)) kcal").foregroundStyle(.secondary).monospacedDigit()
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .focusable()
    .digitalCrownRotation($grams, from: 10, through: 1000, by: 10, sensitivity: .medium)
    .accessibilityElement(children: .combine)
    .navigationTitle(food.name)
    .containerBackground(Color.orange.gradient.opacity(0.35), for: .navigation)
    .safeAreaInset(edge: .bottom) {
      Button("Log", systemImage: "checkmark") {
        withAnimation { log(grams) }
        dismiss()
      }
      .buttonStyle(.borderedProminent).foregroundStyle(.black)
      .handGestureShortcut(.primaryAction).padding(.horizontal, 8)
    }
  }
}
struct Nutrients: View {
  var day: Day
  var body: some View {
    VStack(spacing: 8) {
      Example()
      row("Protein", day.eaten.protein, Day.target.protein)
      row("Carbs", day.eaten.carbs, Day.target.carbs)
      row("Fat", day.eaten.fat, Day.target.fat)
    }
    .padding(.horizontal, 12)
    .navigationTitle("Eaten")
    .containerBackground(Color.orange.gradient.opacity(0.35), for: .tabView)
  }
  private func row(_ name: String, _ eaten: Double, _ target: Double) -> some View {
    VStack(spacing: 4) {
      HStack(alignment: .firstTextBaseline) {
        Text(name)
        Spacer()
        Text("\(Int(eaten))").font(.title3.weight(.semibold)).monospacedDigit()
        Text("/ \(Int(target)) g").foregroundStyle(.secondary).monospacedDigit()
      }
      Gauge(value: min(eaten, target), in: 0...target) {}
        .gaugeStyle(.accessoryLinearCapacity).tint(.orange).accessibilityHidden(true)
    }.accessibilityElement(children: .combine)
  }
}
