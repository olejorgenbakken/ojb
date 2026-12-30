import SwiftUI

/// What a person wants to see and feel. The rest is gone from every page, and nothing mentions it.
/// Each has a name that is also a launch argument, such as `-weight NO`. Phone and watch share them.
enum Shown: String, CaseIterable, Identifiable {
  case food, calories, nutrients, weight, recovery, body, repsLeft, counting, haptics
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
    case .counting: "Count reps"
    case .haptics: "Haptics"
    }
  }
  /// What it is, in a few words.
  var about: String {
    switch self {
    case .food: "Log and food plan"
    case .calories, .nutrients: "In food and food plans"
    case .weight: "Weighing and weight goals"
    case .recovery: "Sleep advice and pulse"
    case .body: "Muscles drawn on a body"
    case .repsLeft: "Asked after hard sets"
    case .counting: "With Apple Watch"
    case .haptics: "On iPhone and Apple Watch"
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
    case .counting: .symbol("applewatch.radiowaves.left.and.right", .brand)
    case .haptics: .symbol("hand.tap.fill", .brand)
    }
  }

  #if os(iOS)
    /// One switch for each. They are on the phone only, and count on the watch too.
    struct Switches: View {
      var of: [Shown]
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
            // What is part of the one above stands under its name, without an icon.
            SettingRow(one.mark, one.name, one.about, isPart: one.whole.map(of.contains) == true)
          }.tint(.brandText)
        }
      }
    }
  #endif
}
#if os(iOS)
  /// A row in Settings: an icon, a name and a few words. The largest text gets the room of the icon.
  struct SettingRow: View {
    var mark: Mark, name: String, about: String, isPart: Bool
    @Environment(\.dynamicTypeSize) private var size
    init(_ mark: Mark, _ name: String, _ about: String, isPart: Bool = false) {
      (self.mark, self.name, self.about, self.isPart) = (mark, name, about, isPart)
    }
    var body: some View {
      HStack(spacing: 14) {
        if !size.isAccessibilitySize { Icon(mark, size: 30).opacity(isPart ? 0 : 1) }
        VStack(alignment: .leading, spacing: 1) {
          Text(name).fontWeight(.medium)
          Text(about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      }
    }
  }
#endif
