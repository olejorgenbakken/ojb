import SwiftUI
import WatchKit

/// Food on the watch: what is left today, and the usual things one tap away.
@main struct FoodWatch: App {
  @Environment(\.scenePhase) private var phase
  @State private var path: [Edible] = []
  @State private var page = UserDefaults.standard.integer(forKey: "page")
  /// What was logged last here, for undoing it.
  @State private var last: Bite?
  /// Set again each time the app is looked at, so yesterday is never shown as today.
  @State private var now = Date.now
  private let kitchen = Kitchen.shared
  var body: some Scene {
    WindowGroup {
      NavigationStack(path: $path) {
        TabView(selection: $page) {
          Left(now: now, last: $last).tag(0)
          if Shown.nutrients.isOn { Eaten(now: now).tag(1) }
          List { Shown.Switches([.calories, .nutrients]) }.tag(2).navigationTitle("Shown")
            .containerBackground(Color.orange.gradient.opacity(0.35), for: .tabView)
        }
        .tabViewStyle(.verticalPage)
        .navigationDestination(for: Edible.self) { food in
          Amount(food: food, grams: kitchen.diary.grams(of: food)) {
            last = kitchen.log(food, $0)
            now = .now
            WKInterfaceDevice.current().play(.success)
          }
        }
      }
      .tint(.orange)
      .problem()
      .task {
        await kitchen.open()
        #if DEBUG
          if UserDefaults.standard.string(forKey: "show") == "amount" {
            path = kitchen.likely(1)
          }
        #endif
      }
      .onChange(of: phase) {
        guard phase == .active else { return }
        now = .now
        if kitchen.isOpen { Task { await kitchen.refresh() } }
      }
    }
  }
}
extension View {
  /// Says why something was not saved or read.
  fileprivate func problem() -> some View {
    let kitchen = Kitchen.shared
    return alert(
      "Not saved",
      isPresented: Binding {
        kitchen.problem != nil
      } set: {
        if !$0 { kitchen.problem = nil }
      }
    ) {
      Button("OK") {}
    } message: {
      Text(kitchen.problem ?? "")
    }
  }
}

struct Left: View {
  var now: Date
  @Binding var last: Bite?
  private let kitchen = Kitchen.shared
  var body: some View {
    let eaten = kitchen.diary.total(on: now)
    let targets = kitchen.diary.targets
    let left = targets.map { Int(($0.kcal - eaten.kcal).rounded()) }
    ScrollView {
      VStack(spacing: 8) {
        if Shown.calories.isOn {
          HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(abs(left ?? Int(eaten.kcal.rounded())), format: .number)
              .font(.sans(40, .largeTitle, bold: true))
              .contentTransition(.numericText())
            Text(left.map { $0 < 0 ? "kcal over" : "kcal left" } ?? "kcal eaten")
              .foregroundStyle(.secondary)
          }.accessibilityElement(children: .combine)
          if let targets {
            Gauge(value: min(eaten.kcal, targets.kcal), in: 0...max(1, targets.kcal)) {}
              .gaugeStyle(.accessoryLinearCapacity).tint(.orange).accessibilityHidden(true)
          }
        }
        ForEach(kitchen.likely(3)) { food in
          let grams = kitchen.diary.grams(of: food)
          let amount =
            Shown.calories.isOn
            ? (Int((food.per100.kcal * grams / 100).rounded()), "kcal") : (Int(grams), "g")
          NavigationLink(value: food) {
            HStack {
              Icon(kitchen.mark(food), size: 30)
              Text(food.short).foregroundStyle(.white).lineLimit(2)
              Spacer(minLength: 6)
              Text("\(amount.0)\(Shown.calories.isOn ? "" : " g")")
                .foregroundStyle(.white.opacity(0.75)).monospacedDigit()
            }
          }
          .buttonBorderShape(.roundedRectangle(radius: 14)).controlSize(.small)
          .accessibilityLabel("\(food.short), \(amount.0) \(amount.1)")
        }
        if kitchen.isOpen, targets == nil {
          VStack(spacing: 6) {
            Text("No plan yet").fontWeight(.medium)
            if Health.isThere {
              Text(
                "Set up food and log a meal in Progress on iPhone. It arrives through Apple Health."
              ).font(.footnote).foregroundStyle(.secondary)
              Button("Get plan") { Task { await kitchen.connect(.food) } }
            }
          }.multilineTextAlignment(.center).padding(.top, 8)
        }
      }.padding(.horizontal, 4)
    }
    .toolbar {
      if let bite = last {
        ToolbarItem(placement: .topBarLeading) {
          Button("Undo", systemImage: "arrow.uturn.backward") {
            withAnimation {
              kitchen.remove([bite])
              last = nil
            }
            WKInterfaceDevice.current().play(.click)
          }
        }
      }
    }
    .navigationTitle("Food")
    .containerBackground(Color.orange.gradient.opacity(0.35), for: .tabView)
  }
}
/// The crown sets how much. It starts at what was eaten last time, so most often it is only Log.
struct Amount: View {
  var food: Edible
  var log: (Double) -> Void
  @State private var grams: Double
  @Environment(\.dismiss) private var dismiss
  init(food: Edible, grams: Double, log: @escaping (Double) -> Void) {
    self.food = food
    self.log = log
    _grams = State(initialValue: grams)
  }
  var body: some View {
    VStack(spacing: 0) {
      HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text(grams, format: .number.precision(.fractionLength(0)))
          .font(.sans(48, .largeTitle, bold: true)).monospacedDigit()
        Text("g").foregroundStyle(.secondary)
      }
      if Shown.calories.isOn {
        Text("\(Int((food.per100.kcal * grams / 100).rounded())) kcal").foregroundStyle(.secondary)
          .monospacedDigit()
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .focusable()
    .digitalCrownRotation($grams, from: 5, through: 1000, by: 5, sensitivity: .medium)
    .accessibilityElement(children: .combine)
    .accessibilityAdjustableAction { way in
      grams = min(1000, max(5, grams + (way == .increment ? 5 : -5)))
    }
    .navigationTitle(food.short)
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
struct Eaten: View {
  var now: Date
  private let kitchen = Kitchen.shared
  var body: some View {
    let eaten = kitchen.diary.total(on: now)
    let targets = kitchen.diary.targets
    ScrollView {
      VStack(spacing: 12) {
        row("Protein", eaten.protein, targets?.protein)
        row("Carbs", eaten.carbs, targets?.carbs)
        row("Fat", eaten.fat, targets?.fat)
        row("Fibre", eaten.fibre ?? 0, targets?.fibre)
      }.padding(.horizontal, 12)
    }
    .navigationTitle("Eaten")
    .containerBackground(Color.orange.gradient.opacity(0.35), for: .tabView)
  }
  private func row(_ name: String, _ eaten: Double, _ target: Double?) -> some View {
    VStack(spacing: 4) {
      HStack(alignment: .firstTextBaseline) {
        Text(name)
        Spacer()
        Text("\(Int(eaten.rounded()))").font(.title3.weight(.semibold)).monospacedDigit()
        Text(target.map { "/ \(Int($0.rounded())) g" } ?? "g").foregroundStyle(.secondary)
          .monospacedDigit()
      }
      if let target, target > 0 {
        Gauge(value: min(eaten, target), in: 0...target) {}
          .gaugeStyle(.accessoryLinearCapacity).tint(.orange).accessibilityHidden(true)
      }
    }.accessibilityElement(children: .combine)
  }
}
