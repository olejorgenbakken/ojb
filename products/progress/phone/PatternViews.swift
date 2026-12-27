import SwiftUI

/// What the app has learned about strength, sleep and food from the sessions so far.
struct PatternSection: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let patterns = kitchen.patterns
    let findings = patterns.findings.filter { Findings.Factor.shown.contains($0.factor) }
    let known = Findings.Factor.shown.map(patterns.known).max() ?? 0
    Section {
      if !findings.isEmpty {
        ForEach(findings) { one in
          HStack(spacing: 14) {
            Icon(one.factor.mark, size: 44)
            VStack(alignment: .leading, spacing: 1) {
              Text("About \(one.percent) stronger").fontWeight(.medium)
              Text(one.compared).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        }
      } else if known < Findings.least {
        VStack(alignment: .leading, spacing: 8) {
          Text(
            "\(Shown.food.isOn ? "Log food" : "Sleep with the watch")\(Shown.food.isOn && Shown.recovery.isOn ? " and sleep with the watch" : "") on training days to see what goes with strength."
          )
          ProgressView(value: Double(known), total: Double(Findings.least))
          Text("\(known) of \(Findings.least) sessions").font(.sans(15, .subheadline))
            .foregroundStyle(.secondary)
        }
      } else {
        Text("No clear pattern yet in \(known) sessions.").foregroundStyle(.secondary)
      }
    } header: {
      Head("sparkle.magnifyingglass", "What goes with strength")
    } footer: {
      if let most = findings.map(\.sessions).max() {
        Text(
          "Learned on this iPhone from \(most) sessions. It shows what goes together, not what causes it."
        )
      }
    }
  }
}

extension Findings.Factor {
  static var shown: [Self] {
    allCases.filter {
      switch $0 {
      case .sleep: Shown.recovery.isOn
      case .carbs: Shown.nutrients.isOn
      case .energy: Shown.calories.isOn
      case .gap: Shown.food.isOn
      }
    }
  }
  var mark: Mark {
    switch self {
    case .sleep: .topic(.sleep)
    case .carbs, .energy: .topic(.food)
    case .gap: .symbol("clock.fill", .orange)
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
      "Eat \(Int(min(good * (kg ?? 0), targets?.carbs ?? 0) / 10) * 10) g carbs the day before a session"
    case .energy: "Eat all of the plan"
    case .gap: "Eat within \(good.hours) before a session"
    }
  }
}

/// The lift that says most about each muscle, and how much stronger it is.
struct StrengthSection: View {
  private let store = Store.shared
  var body: some View {
    let rows = lifts
    Section {
      if rows.isEmpty {
        Text("Strength shows here after two sessions.").foregroundStyle(.secondary)
      }
      ForEach(rows, id: \.lift.id) { row in
        let label = HStack(spacing: 14) {
          ExercisePicture(row.lift, 52)
          Ends {
            Text(row.lift.name)
          } end: {
            Text("\(row.kg > 0 ? "+" : row.kg < 0 ? "\u{2212}" : "")\(abs(row.kg)) kg")
              .font(.sans(17, .body, bold: true)).monospacedDigit().fixedSize()
          }
        }
        if let exercise = Library.shared.byID[row.lift.id] {
          NavigationLink(value: Place.exercise(exercise)) { label }
        } else {
          label
        }
      }
    } header: {
      Head("chart.line.uptrend.xyaxis", "Strength", "8 weeks")
    }
  }
  private var lifts: [(lift: Lift, kg: Int)] {
    let log = store.log
    var seen: Set<String> = []
    return Muscle.trained.compactMap { log.mainLift(of: $0.parts) }
      .filter { seen.insert($0.id).inserted }
      .compactMap { lift in
        let all = log.history(of: lift.id).filter {
          !$0.isEasy && $0.date > .now - 56 * Diary.day && $0.way == lift.way
        }
        guard all.count > 1, let first = all.first, let last = all.last else { return nil }
        return (lift, Int((last.strength - first.strength).rounded()))
      }
  }
}
