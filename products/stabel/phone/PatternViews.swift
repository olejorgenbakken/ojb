import SwiftUI

/// What the app has learned about strength, sleep and food from the sessions so far. There is nothing here until
/// there is a pattern.
struct PatternSection: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let findings = kitchen.patterns.findings.filter { Findings.Factor.shown.contains($0.factor) }
    if let most = findings.map(\.sessions).max() {
      Section {
        ForEach(findings) { one in
          HStack(spacing: 14) {
            Icon(one.factor.mark, size: 44)
            VStack(alignment: .leading, spacing: 1) {
              Text("Lifted about \(one.percent) more").fontWeight(.medium)
              Text(one.compared).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        }
      } header: {
        Head("sparkle.magnifyingglass", "What goes with strength")
      } footer: {
        Text(
          "Learned on this iPhone from \(most) sessions. It shows what goes together, not what causes it."
        ).foregroundStyle(.secondary)
      }.listRowSeparator(.hidden)
    }
  }
}

extension Findings.Factor {
  var mark: Mark {
    switch self {
    case .sleep: .topic(.sleep)
    case .carbs, .energy: .topic(.food)
    case .gap: .symbol("clock.fill", .food)
    }
  }
}
extension Findings.Finding {
  var percent: String { (effect / 100).formatted(.percent.precision(.fractionLength(0))) }
  fileprivate var compared: String {
    let worse = factor.sign > 0 ? usual.lowerBound : usual.upperBound
    func grams(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(1))) }
    return switch factor {
    case .sleep: "After \(good.hours) of sleep than after \(worse.hours)"
    case .carbs:
      "After \(grams(good)) g carbs for each kg the day before than after \(grams(worse)) g"
    case .energy: "After weeks with \(Int(good)) kcal for each kg a day than with \(Int(worse))"
    case .gap: "\(good.hours) after a meal than \(worse.hours) after"
    }
  }
  /// What to do about it, in amounts for the one it is for. The plan is the most it asks for.
  func action(_ targets: Nutrients?, kg: Double?) -> String {
    switch factor {
    case .sleep: "Sleep \(good.hours) before a session"
    case .carbs:
      "Try \(Int(min(good * (kg ?? 0), targets?.carbs ?? 0) / 10) * 10) g carbs the day before a session"
    case .energy: "Eat all of the plan"
    case .gap: "Try eating within \(good.hours) before a session"
    }
  }
}
