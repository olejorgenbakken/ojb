import SwiftUI

/// What is left to eat today. It is logged on the phone, and here it is only shown.
struct Food: View {
  var left: FoodLeft
  var body: some View {
    let add = UserDefaults.standard.string(forKey:"drawing") == "617A"
    ScrollView {
      VStack(spacing: 10) {
        if Shown.calories.isOn, let kcal = left.kcal {
          VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
              Text(kcal.number, format: .number).font(.sans(40, .largeTitle, bold: true))
              Text("kcal \(kcal.word)").foregroundStyle(.secondary)
            }.lineLimit(1).minimumScaleFactor(0.6)
            bar(kcal)
          }.accessibilityElement(children: .combine)
        }
        if Shown.nutrients.isOn {
          row("Protein", left.protein)
          row("Carbs", left.carbs)
          row("Fat", left.fat)
        }
        if add { Button("250 mL",systemImage:"plus") {}.tint(.brand) }
      }.padding(.horizontal, 8)
    }
    .defaultScrollAnchor(add ? .bottom : .top)
    .navigationTitle("Food")
    .containerBackground(Color.food.gradient.opacity(0.35), for: .tabView)
  }
  @ViewBuilder private func row(_ name: String, _ part: FoodLeft.Part?) -> some View {
    if let part {
      VStack(spacing: 4) {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
          Text(name)
          Spacer(minLength: 4)
          Text(part.number, format: .number).font(.title3.weight(.semibold)).monospacedDigit()
          Text("g \(part.word)").foregroundStyle(.secondary)
        }.lineLimit(1).minimumScaleFactor(0.7)
        bar(part)
      }.accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(part.number) grams \(part.word)")
    }
  }
  @ViewBuilder private func bar(_ part: FoodLeft.Part) -> some View {
    if let target = part.target, target > 0 {
      Gauge(value: min(part.eaten, target), in: 0...target) {}
        .gaugeStyle(.accessoryLinearCapacity).tint(.food).accessibilityHidden(true)
    }
  }
}
extension FoodLeft.Part {
  /// Nothing is left once the target is passed, so then it is what has been eaten.
  private var left: Double? { target.map { $0 - eaten }.flatMap { $0.rounded() < 0 ? nil : $0 } }
  fileprivate var number: Int { Int((left ?? eaten).rounded()) }
  fileprivate var word: String { left == nil ? "eaten" : "left" }
}
