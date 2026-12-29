import SwiftUI

/// What a person wants to see. The rest is gone from every page, and nothing mentions it.
/// Each has a name that is also a launch argument, such as `-weight NO`. Phone and watch share them.
enum Shown: String, CaseIterable, Identifiable {
  case food, calories, nutrients, weight, recovery, body, repsLeft, poses
  var id: Self { self }
  private static let all = Choices()
  static var off: Set<Self> { all.off }

  var isOn: Bool {
    get { !Self.all.off.contains(self) && whole?.isOn != false }
    nonmutating set {
      set(newValue)
      // The other device's clock may be ahead, and this choice is still the newest.
      changed = max(.now, (changed ?? .distantPast).addingTimeInterval(0.001))
      Self.onChoice()
    }
  }
  func set(_ on: Bool) {
    UserDefaults.standard.set(on, forKey: rawValue)
    if on { Self.all.off.remove(self) } else { Self.all.off.insert(self) }
  }
  /// What it is part of, and goes with.
  private var whole: Shown? {
    switch self {
    case .calories, .nutrients: .food
    case .poses: .body
    default: nil
    }
  }

  /// When this was last turned on or off, on either device. The newest wins. Before each had its own
  /// date there was one for all.
  private(set) var changed: Date? {
    get {
      let all = UserDefaults.standard.dictionary(forKey: "shownDates")
      return all?[rawValue] as? Date
        ?? UserDefaults.standard.object(forKey: "shownChosen") as? Date
    }
    nonmutating set {
      var all = UserDefaults.standard.dictionary(forKey: "shownDates") ?? [:]
      all[rawValue] = newValue
      UserDefaults.standard.set(all, forKey: "shownDates")
    }
  }
  /// The choice from the other device, when it is the newest.
  func hear(_ on: Bool, at date: Date) {
    guard date > changed ?? .distantPast else { return }
    set(on)
    changed = date
  }
  /// Tells the other device, once `connect` is called.
  static var onChoice: () -> Void = {}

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
    case .repsLeft: "Reps left"
    case .poses: "Poses and clothes"
    }
  }
  /// What a person goes without when it is off.
  var without: String {
    switch self {
    case .food: "Off: no food log, no food plan and no calories"
    case .calories: "Off: the food plan is still made, without showing calories"
    case .nutrients: "Off: the food plan is still made, without showing grams"
    case .weight: "Off: no weighing, and food can only aim to keep the weight"
    case .recovery: "Off: no advice on sleep, no link to strength, no pulse in workouts, and no muscle rest in widgets"
    case .body: "Off: muscles are named, not drawn. Exercises still show how they are done"
    case .repsLeft:
      "Off: no reps-left question. Sets without an answer use completed reps for weight suggestions"
    case .poses: "Off: the body under Recovery stands still, without clothes, anywhere and any time"
    }
  }
  var mark: Mark {
    switch self {
    case .food: .topic(.food)
    case .calories: .symbol("flame.fill", .food)
    case .nutrients: .symbol("chart.pie.fill", .food)
    case .weight: .topic(.weight)
    case .recovery: .topic(.sleep)
    case .body: .symbol("figure.arms.open", .brand)
    case .repsLeft: .symbol("gauge.with.dots.needle.50percent", .brand)
    case .poses: .symbol("tshirt.fill", .brand)
    }
  }

  /// One switch for each.
  struct Switches: View {
    var of: [Shown]
    @Environment(\.dynamicTypeSize) private var textSize
    init(_ of: [Shown] = Shown.allCases) { self.of = of }
    var body: some View {
      ForEach(of.filter { $0.whole?.isOn != false }) { one in
        Toggle(
          isOn: Binding {
            one.isOn
          } set: { on in
            withAnimation { one.isOn = on }
          }
        ) {
          HStack(spacing: 14) {
            #if os(iOS)
              Icon(one.mark)
              VStack(alignment: .leading, spacing: 1) {
                Text(one.name).fontWeight(.medium)
                Text(one.without).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              }
            #else
              // It grows with the text, and would leave too little width for the name.
              Icon(one.mark, size: textSize.isAccessibilitySize ? 22 : 40)
              Text(one.name).fontWeight(.medium)
            #endif
          }
        }.tint(.brandText)
      }
    }
  }
}
