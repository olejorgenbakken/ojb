import SwiftUI

/// What one wishes for, and how many exercises there are that have it.
struct FilterSheet: View {
  @Binding var filter: Filter
  var near: [Exercise]
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    let count = near.count(where: filter.fits)
    NavigationStack {
      Form {
        Section {
          MuscleGrid {
            ForEach(Filter.Purpose.allCases, id: \.self) { one in
              Choice(.symbol(one.symbol, .brand), one.name, isOn: filter.purpose == one) {
                filter.purpose = filter.purpose == one ? nil : one
              }
            }
          }
        } header: {
          Head("target", "Good for")
        }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
        Section {
          MuscleGrid(columns: 3) {
            ForEach(Filter.Spared.allCases, id: \.self) { one in
              Choice(.muscle(one.picture), one.name, isOn: filter.sparing.contains(one)) {
                filter.sparing.formSymmetricDifference([one])
              }
            }
          }
        } header: {
          Head("bandage.fill", "Easy on")
        }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
        Section {
          picker("Movement", \.movement, choices(\.movement) { $0.movement }, Exercise.movement)
          picker("Equipment", \.load, choices(\.load) { $0.load }, Exercise.equipment)
          Picker("Level", selection: $filter.level) {
            Text("Any").tag(Exercise.Level?.none)
            ForEach(Exercise.Level.allCases, id: \.self) {
              Text($0.rawValue.capitalized).tag(Exercise.Level?.some($0))
            }
          }
          Toggle("One side at a time", isOn: $filter.isOneSided).tint(.brandText)
        }
      }
      .navigationTitle("Filter").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Clear") { withAnimation { filter = Filter() } }.disabled(filter.isEmpty)
        }
        ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) { dismiss() } }
      }
      .safeAreaBar(edge: .bottom) {
        Text(count == 1 ? "1 exercise" : "\(count) exercises").font(.sans(17, .body, bold: true))
          .monospacedDigit().contentTransition(.numericText()).padding(.vertical, 12)
      }
    }
  }
  /// Only what the rest of the filter leaves something of, the most first.
  private func choices(
    _ path: WritableKeyPath<Filter, String?>, _ trait: (Exercise) -> String?
  ) -> [String] {
    var open = filter
    open[keyPath: path] = nil
    let all = near.filter(open.fits).compactMap(trait) + [filter[keyPath: path]].compactMap(\.self)
    return Dictionary(grouping: all, by: \.self)
      .sorted { ($1.value.count, $0.key) < ($0.value.count, $1.key) }.map(\.key)
  }
  private func picker(
    _ title: String, _ path: WritableKeyPath<Filter, String?>, _ all: [String],
    _ name: @escaping (String) -> String
  ) -> some View {
    Picker(title, selection: $filter[dynamicMember: path]) {
      Text("Any").tag(String?.none)
      ForEach(all, id: \.self) { Text(name($0)).tag(String?.some($0)) }
    }
  }
}

/// One of several things to choose, with its picture and its name.
/// Things to choose from, five in a row and two at accessibility sizes.
struct MuscleGrid<Content: View>: View {
  var columns = 5
  @ViewBuilder var content: Content
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    LazyVGrid(
      columns: Array(
        repeating: GridItem(spacing: 0, alignment: .top),
        count: size.isAccessibilitySize ? 2 : columns),
      spacing: 12
    ) { content }
  }
}

struct Choice: View {
  var mark: Mark, name: String, isOn: Bool, pick: () -> Void
  init(_ mark: Mark, _ name: String, isOn: Bool, pick: @escaping () -> Void) {
    self.mark = mark
    self.name = name
    self.isOn = isOn
    self.pick = pick
  }
  var body: some View {
    Button {
      withAnimation { pick() }
    } label: {
      VStack(spacing: 5) {
        Icon(mark, size: 46).padding(3).overlay {
          if isOn { Circle().stroke(.primary, lineWidth: 2.5) }
        }
        Text(name).font(.sans(12, .caption)).oneLine(0.7)
          .foregroundStyle(isOn ? .primary : .secondary)
      }.contentShape(.rect)
    }.buttonStyle(.plain).frame(maxWidth: .infinity)
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

extension Filter {
  var words: String {
    let spared = Spared.allCases.filter(sparing.contains).map { "Easy on \($0.rawValue)" }
    let rest = [
      movement.map(Exercise.movement), load.map(Exercise.equipment), level?.rawValue.capitalized,
      isOneSided ? "One side" : nil,
    ]
    return ([purpose?.name] + spared + rest).compactMap(\.self).joined(separator: ", ")
  }
}
extension Filter.Purpose {
  var name: String { rawValue.capitalized }
  var symbol: String {
    switch self {
    case .size: Goal.size.symbol
    case .strength: Goal.strength.symbol
    case .power: Goal.power.symbol
    case .flexibility: "figure.flexibility"
    case .cardio: "figure.run"
    }
  }
}
extension Filter.Spared {
  var name: String { rawValue.capitalized }
  var picture: String {
    switch self {
    case .back: "Lower back"
    case .knees: "Knees"
    case .shoulders: "Shoulders"
    }
  }
}
extension Exercise {
  static func movement(_ name: String) -> String {
    switch name {
    case "hinge": "Hip hinge"
    case "olympic": "Olympic lift"
    case "locomotion": "Moving about"
    case "elbow-flexion": "Curl"
    case "elbow-extension": "Triceps extension"
    case "knee-flexion": "Leg curl"
    case "knee-extension": "Leg extension"
    case "trunk-flexion": "Crunch"
    case "trunk-extension": "Back extension"
    case "trunk-rotation": "Twist"
    case "hip-flexion": "Leg raise"
    default: name.prefix(1).uppercased() + name.dropFirst().replacing("-", with: " ")
    }
  }
}
