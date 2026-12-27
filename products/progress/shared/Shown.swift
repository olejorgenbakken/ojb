import SwiftUI

/// What a person wants to see. The rest is gone from every page, and nothing mentions it.
/// Each has a name that is also a launch argument, such as `-weight NO`.
enum Shown: String, CaseIterable, Identifiable {
  case food, calories, nutrients, weight, recovery, body
  var id: Self { self }
  private static let all = Choices()

  /// Calories and nutrients are part of food, and go with it.
  var isOn: Bool {
    get { !Self.all.off.contains(self) && (!isInFood || Shown.food.isOn) }
    nonmutating set {
      UserDefaults.standard.set(newValue, forKey: rawValue)
      if newValue { Self.all.off.remove(self) } else { Self.all.off.insert(self) }
    }
  }
  private var isInFood: Bool { [.calories, .nutrients].contains(self) }

  @Observable final class Choices {
    var off = Set(
      Shown.allCases.filter {
        UserDefaults.standard.object(forKey: $0.rawValue) != nil
          && !UserDefaults.standard.bool(forKey: $0.rawValue)
      })
  }

  var name: String {
    switch self {
    case .food: "Food"
    case .calories: "Calories"
    case .nutrients: "Protein, carbs and fat"
    case .weight: "Weight"
    case .recovery: "Sleep and pulse"
    case .body: "Body"
    }
  }
  var mark: Mark {
    switch self {
    case .food: .topic(.food)
    case .calories: .symbol("flame.fill", .orange)
    case .nutrients: .symbol("chart.pie.fill", .orange)
    case .weight: .topic(.weight)
    case .recovery: .topic(.sleep)
    case .body: .symbol("figure.arms.open", .go)
    }
  }

  /// One switch for each.
  struct Switches: View {
    var of: [Shown]
    init(_ of: [Shown] = Shown.allCases) { self.of = of }
    var body: some View {
      ForEach(of.filter { !$0.isInFood || Shown.food.isOn }) { one in
        Toggle(
          isOn: Binding {
            one.isOn
          } set: { on in
            withAnimation { one.isOn = on }
          }
        ) {
          HStack(spacing: 14) {
            Icon(one.mark)
            Text(one.name).fontWeight(.medium)
          }
        }.tint(.go)
      }
    }
  }
}
