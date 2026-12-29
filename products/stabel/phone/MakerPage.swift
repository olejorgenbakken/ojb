import SwiftUI

/// A new place: what is there, and what the sessions become there, answered at once.
struct SpotMaker: View {
  /// Called when the place is chosen.
  var done: () -> Void
  @Environment(\.dynamicTypeSize) private var size
  @Environment(\.accessibilityReduceMotion) private var isStill
  @State private var spot = Spot.usual(.gym)
  @State private var week: [There] = []
  /// The place the week is for, since it is worked out a moment after a tap.
  @State private var answered: Spot?
  /// What the last tap changed.
  @State private var last: There?
  /// How many exercises would be as planned with one more kind of equipment.
  @State private var gains: [String: Int] = [:]
  private let store = Store.shared
  /// What decides most in the usual weeks. Ours, and counted from the plans.
  private let deciders = [
    "dumbbell", "barbell", "cable", "adjustable-bench", "Leg press", "Leg curl",
  ]
  var body: some View {
    List {
      Section {
        Picker("Kind of place", selection: picked) {
          ForEach(Spot.Kind.allCases, id: \.self) { Text($0.name).tag($0) }
        }.pickerStyle(.segmented).labelsHidden()
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      if !size.isAccessibilitySize { stage }
      equipment
      Section {
        if spot.has.contains("dumbbell") {
          Picker("Heaviest dumbbell", selection: heaviest) {
            Text("Any weight").tag(Double?.none)
            ForEach(Array(stride(from: 10.0, through: 60, by: 2)), id: \.self) {
              Text("\($0.formatted()) kg").tag(Double?.some($0))
            }
          }
        }
        KitLink(spot: $spot)
        if size.isAccessibilitySize, week.contains(where: \.isOther) {
          NavigationLink("See all") { WeekThere(week: week) }
        }
      }
      Section {
        TextField("Name", text: $spot.name).submitLabel(.done)
        NearToggle(spot: $spot)
      }
    }
    .navigationTitle("New place").navigationBarTitleDisplayMode(.inline)
    .safeAreaBar(edge: .bottom) { answer }
    .sensoryFeedback(.selection, trigger: spot.has)
    .task(id: asked) { await follow() }
  }
  /// What the week depends on.
  private var asked: Spot {
    var asked = spot
    (asked.name, asked.point) = ("", nil)
    return asked
  }
  private var changed: [There] { week.changed }

  // MARK: What it comes to

  private var stage: some View {
    Section {
      VStack(spacing: 14) {
        HStack(spacing: 12) {
          if let shown = last ?? changed.first {
            if shown.isOther {
              ExercisePicture(Lift(shown.from), 96, isFilled: false).opacity(0.5)
            }
            if let to = shown.to {
              if shown.isOther {
                Image(systemName: "arrow.right").font(.title3.weight(.semibold))
              }
              ExercisePicture(Lift(to), 132, isFilled: false).id(to.id).transition(.opacity)
            }
          } else {
            Image(systemName: "checkmark").font(.system(size: 44, weight: .semibold))
              .foregroundStyle(Color.brandText)
          }
        }.frame(maxWidth: .infinity, minHeight: 132).accessibilityHidden(true)
        VStack(spacing: 4) {
          Text(headline).font(.sans(22, .title2, bold: true)).contentTransition(.numericText())
          Text(note).foregroundStyle(.secondary)
        }.multilineTextAlignment(.center).accessibilityElement(children: .combine)
        if !changed.isEmpty {
          NavigationLink("See all") { WeekThere(week: week) }
            .buttonStyle(.bordered).tint(.primary)
        }
      }.padding(.vertical, 8)
    }.onScene().listRowBackground(SceneColour())
  }
  private var headline: String {
    if week.isEmpty { return " " }
    return changed.isEmpty
      ? "All \(week.count) exercises fit"
      : "\(changed.count) of \(week.count) exercises \(changed.count == 1 ? "changes" : "change")"
  }
  private var note: String {
    guard !changed.isEmpty, let shown = last ?? changed.first else {
      return "The sessions stay as they are."
    }
    guard shown.isOther else { return "\(shown.from.name) is back, as planned" }
    if shown.to == nil { return "\(shown.from.name) is left out" }
    return "\(shown.name) instead of \(shown.from.name)"
  }
  private func follow() async {
    let (old, asked) = (week, asked)
    let new = await store.week(at: asked)
    guard !Task.isCancelled else { return }
    withAnimation(isStill ? nil : .default) {
      let moved = zip(old, new).first { $0.to != $1.to && $1.to != nil }?.1
      let kept = last.flatMap { new.contains($0) ? $0 : nil }
      last = answered?.kind == asked.kind ? moved ?? kept : nil
      (week, answered) = (new, asked)
      gains = [:]
    }
    let lacking = deciders.filter { !asked.has.contains($0) }
    let found = await store.gains(of: lacking, at: asked, now: new.count(where: \.isOther))
    if !Task.isCancelled { withAnimation(isStill ? nil : .default) { gains = found } }
  }

  // MARK: What is there

  private var equipment: some View {
    Section {
      if size.isAccessibilitySize {
        ForEach(deciders, id: \.self) { KitRow(kit: $0, spot: $spot) }
      } else {
        LazyVGrid(columns: Array(repeating: GridItem(spacing: 10), count: 3), spacing: 10) {
          ForEach(deciders, id: \.self, content: tile)
        }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      }
    } header: {
      Text("What is there").foregroundStyle(.secondary)
    }
  }
  private func tile(_ kit: String) -> some View {
    let isOn = spot.has.contains(kit)
    return Button {
      spot.toggle(kit)
    } label: {
      VStack(spacing: 4) {
        KitPicture(kit: kit).frame(height: 64).opacity(isOn ? 1 : 0.5)
        Text(Exercise.equipment(kit)).font(.sans(13, .caption)).lineLimit(2, reservesSpace: true)
          .multilineTextAlignment(.center)
        Text(isOn ? " " : gain(kit)).font(.sans(12, .caption)).foregroundStyle(.secondary)
          .oneLine(0.8)
      }
      .padding(8).frame(maxWidth: .infinity)
      .background(.primary.opacity(0.07), in: .rect(cornerRadius: 20))
      .overlay(alignment: .topTrailing) {
        Image(systemName: isOn ? "checkmark.circle.fill" : "circle").font(.title3)
          .foregroundStyle(isOn ? AnyShapeStyle(Color.brandText) : AnyShapeStyle(.tertiary))
          .padding(8)
      }.contentShape(.rect)
    }.buttonStyle(.plain).accessibilityLabel(Exercise.equipment(kit))
      .accessibilityValue(isOn || gain(kit) == " " ? "" : "\(gain(kit)) if added")
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
  private func gain(_ kit: String) -> String {
    guard let gain = gains[kit], gain > 0 else { return " " }
    return "\(gain) fewer \(gain == 1 ? "swap" : "swaps")"
  }
  private var picked: Binding<Spot.Kind> {
    Binding {
      spot.kind
    } set: { new in
      var next = Spot.usual(new)
      // What was typed and where it is stay.
      if spot.name != spot.kind.name { next.name = spot.name }
      next.point = spot.point
      spot = next
    }
  }
  private var heaviest: Binding<Double?> {
    Binding {
      spot.weights["dumbbell"]?.to
    } set: { new in
      guard let new else {
        spot.weights["dumbbell"] = nil
        return
      }
      var weights = spot.weights["dumbbell"] ?? Spot.usual("dumbbell")
      weights.to = new
      spot.weights["dumbbell"] = weights
    }
  }

  // MARK: The answer

  private var answer: some View {
    VStack(spacing: 8) {
      // With the largest text the page has no room for the figure, so the answer stands here.
      if size.isAccessibilitySize, !week.isEmpty {
        Text(headline.replacing(" exercises change", with: " change"))
          .fontWeight(.semibold).dynamicTypeSize(...DynamicTypeSize.accessibility2)
          .accessibilityLabel(headline)
      }
      Button {
        store.use(named, week)
        done()
      } label: {
        Text("Use \(named.name)").font(.sans(19, .headline, bold: true))
          .lineLimit(size.isAccessibilitySize ? 2 : 1).frame(maxWidth: .infinity, minHeight: 44)
      }.mainButton(.borderedProminent).disabled(answered != asked)
    }.padding(.horizontal, 20).padding(.bottom, 8)
  }
  private var named: Spot {
    var spot = spot
    spot.name = spot.name.trimmingCharacters(in: .whitespacesAndNewlines)
    if spot.name.isEmpty { spot.name = spot.kind.name }
    return spot
  }
}

/// Every exercise that is another at a place, by session.
struct WeekThere: View {
  var week: [There]
  private let store = Store.shared
  private var count: Int { week.count(where: \.isOther) }
  var body: some View {
    List {
      ForEach(Array(store.log.plans.enumerated()), id: \.offset) { index, plan in
        let all = week.filter { $0.plan == index }
        let changed = all.changed
        Section {
          if changed.isEmpty { Text("As planned").foregroundStyle(.secondary) }
          ForEach(changed, id: \.self) { there in
            HStack(spacing: 12) {
              if let to = there.to, Lift(to).hasStage {
                ExercisePicture(Lift(to), 44).accessibilityHidden(true)
              }
              VStack(alignment: .leading) {
                Text(there.name)
                Text(there.to == nil ? there.from.name : "Instead of \(there.from.name)")
                  .font(.sans(13, .caption)).foregroundStyle(.secondary)
              }
            }.accessibilityElement(children: .combine)
          }
        } header: {
          Ends {
            Text(plan.name)
          } end: {
            Text("\(changed.count) of \(all.count)").monospacedDigit()
          }.foregroundStyle(.secondary)
        }
      }
    }
    .navigationTitle(count == 1 ? "1 exercise changes" : "\(count) exercises change")
    .navigationBarTitleDisplayMode(.inline)
  }
}
extension [There] {
  /// What changes the training the most comes first, and the rest is in the order of the session.
  var changed: [There] {
    let others = filter(\.isOther)
    return others.filter(\.isLess) + others.filter { !$0.isLess }
  }
}
extension There {
  var name: String {
    guard let to else { return "Left out" }
    return isMore ? "More sets of \(to.name)" : to.name
  }
}

/// The equipment alone. In dark mode its edges catch the light.
struct KitPicture: View {
  var kit: String
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    let name =
      "kit-" + kit.lowercased().replacing(" ", with: "-") + (scheme == .dark ? "-dark" : "")
    Image(uiImage: Picture.named(name)).resizable().scaledToFit().accessibilityHidden(true)
  }
}
