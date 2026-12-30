import SwiftUI

/// What waits for an answer, and then everything that was done, by the one who uses the app and by
/// the app itself. All of it can be opened or taken back from here, while nothing newer stands on it.
struct Changes: View {
  private enum One: Identifiable {
    case deed(Deed)
    case training(Change)
    case food(Shift)
    var id: UUID {
      switch self {
      case .deed(let deed): deed.id
      case .training(let change): change.id
      case .food(let shift): shift.id
      }
    }
    var date: Date {
      switch self {
      case .deed(let deed): deed.at
      case .training(let change): change.date
      case .food(let shift): shift.date
      }
    }
    var isFood: Bool {
      switch self {
      case .deed(let deed): deed.isFood
      case .training: false
      case .food: true
      }
    }
  }
  private enum Part: String, CaseIterable {
    case all = "All"
    case training = "Training"
    case food = "Food"
  }
  private let missing: [Ask.Missing]
  @Environment(\.dismiss) private var dismiss
  @AppStorage("foodLater") private var isFoodLater = false
  @State private var path = NavigationPath()
  @State private var part = Part.all
  @State private var sheet: DeedRow.Sheet?
  init(missing: [Ask.Missing] = []) { self.missing = missing }

  private var all: [One] {
    let changes = Store.shared.log.changes.filter { $0.answer != .waiting && $0.isGone != true }
    let shifts = Shown.food.isOn ? Kitchen.shared.diary.shifts : []
    let deeds = Journal.shared.deeds.all.filter(\.isShown)
    return (deeds.map(One.deed) + changes.map(One.training) + shifts.map(One.food))
      .filter { part == .all || $0.isFood == (part == .food) }
      .sorted { $0.date > $1.date }
  }
  var body: some View {
    let waiting = Ask.all(missing, isFoodLater: isFoodLater).filter(\.isWaiting)
    let all = all
    let days = Dictionary(grouping: all) { Calendar.current.startOfDay(for: $0.date) }
    NavigationStack(path: $path) {
      List {
        if let problem = Journal.shared.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        ForEach(waiting) { AskSection(ask: $0) }
        if Shown.food.isOn || Shown.weight.isOn {
          Picker("Show", selection: $part) {
            ForEach(Part.allCases, id: \.self) { Text($0.rawValue) }
          }.pickerStyle(.segmented).labelsHidden()
            .listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
        }
        ForEach(days.keys.sorted(by: >), id: \.self) { day in
          Section {
            ForEach(days[day] ?? []) { row($0) }
          } header: {
            Text(day.day).font(.sans(15, .subheadline)).textCase(nil)
          }
        }
        if all.isEmpty {
          Text("Nothing has been logged or changed yet.").foregroundStyle(.secondary)
        } else {
          Section {
            EmptyView()
          } footer: {
            Text(
              "What was logged is here for nine weeks. Undo is gone when something newer changed the same."
            ).foregroundStyle(.secondary)
          }
        }
      }
      .listSectionSpacing(18)
      .opensPlaces()
      .navigationTitle("Changes").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .sheet(item: $sheet) { sheet in
        switch sheet {
        case .pain: PainSheet()
        case .plan: FoodPlanPage()
        case .place(let spot): SpotList(editing: spot)
        }
      }
      .onAppear {
        // Also what was shown without being saved, such as in an example.
        Journal.shared.note(Store.shared.log)
        Journal.shared.note(Kitchen.shared.diary)
      }
    }
  }
  @ViewBuilder private func row(_ one: One) -> some View {
    switch one {
    case .deed(let deed):
      DeedRow(deed: deed) {
        path.append($0)
      } present: {
        sheet = $0
      }
    case .training(let change): because(change.why) { ChangeRow(change: change, isInChanges: true) }
    case .food(let shift): because(shift.reason.name) { ShiftRow(shift: shift, isInChanges: true) }
    }
  }
  /// What the app did by itself says why.
  private func because(_ why: String, @ViewBuilder _ row: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(why).font(.sans(13, .caption)).foregroundStyle(.secondary)
      row()
    }
  }
}

/// One thing that was done. A tap opens where it is changed.
private struct DeedRow: View {
  enum Sheet: Identifiable {
    case pain, plan
    case place(Spot)
    var id: String {
      switch self {
      case .pain: "pain"
      case .plan: "plan"
      case .place(let spot): spot.id.uuidString
      }
    }
  }
  private enum Way {
    case page(Place)
    case sheet(Sheet)
  }
  var deed: Deed
  var push: (Place) -> Void
  var present: (Sheet) -> Void
  private let kitchen = Kitchen.shared
  var body: some View {
    let way = way
    HStack(spacing: 12) {
      Button {
        switch way {
        case .page(let place): push(place)
        case .sheet(let sheet): present(sheet)
        case nil: break
        }
      } label: {
        HStack(spacing: 12) {
          Icon(mark, size: 38)
          VStack(alignment: .leading, spacing: 1) {
            Text(deed.title).fontWeight(.medium).strikethrough(deed.isUndone)
            Text("\(deed.verb), \(deed.at.formatted(date: .omitted, time: .shortened))")
              .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            if let stays = deed.stays {
              Text(stays).font(.sans(13, .caption)).foregroundStyle(.secondary)
            }
          }
          Spacer(minLength: 4)
        }.opacity(deed.isUndone ? 0.6 : 1).contentShape(.rect)
      }.buttonStyle(.plain).disabled(way == nil)
        .accessibilityHint(way == nil ? "" : "Opens it")
      if Journal.shared.canUndo(deed) {
        Button(
          deed.isUndone ? "Redo" : "Undo",
          systemImage: deed.isUndone ? "arrow.uturn.forward" : "arrow.uturn.backward"
        ) {
          withAnimation { Journal.shared.undo(deed) }
        }.labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
      }
    }
  }
  /// Where it is changed, while it is still there.
  private var way: Way? {
    switch deed.turns.first {
    case .session(let id, _, _):
      return Store.shared.log.workouts.contains { $0.id == id } ? .page(.session(id)) : nil
    case .food(let ids, _, _):
      guard let bite = kitchen.diary.bites.first(where: { ids.contains($0.id) && !$0.isGone }),
        let plate = Serving.all(kitchen.diary.eaten(on: bite.at)).first(where: {
          $0.bites.contains { $0.id == bite.id }
        })
      else { return nil }
      return .page(.plate(plate))
    case .water(let was, let now): return (now ?? was).map { .page(.day($0.at)) }
    case .weight, .fromHealth: return .page(.weight)
    case .pain: return .sheet(.pain)
    case .plan: return .sheet(.plan)
    case .place(_, let now):
      return Store.shared.log.spots.first { $0.id == now.id }.map { .sheet(.place($0)) }
    default: return nil
    }
  }
  private var mark: Mark {
    switch deed.turns.first {
    case .session: .symbol("dumbbell.fill", .brand)
    case .pain: .symbol("bandage.fill", .brand)
    case .place(_, let now): .symbol(now.kind.symbol, .brand)
    case .options: .symbol("timer", .brand)
    case .weight, .fromHealth: .topic(.weight)
    case .water, .glass: .symbol("drop.fill", .food)
    case .favourite: .symbol("star.fill", .food)
    case .own(let was, let now): (now ?? was).map { kitchen.mark($0) } ?? .topic(.food)
    case .food(let ids, _, _):
      kitchen.diary.bites.first { ids.contains($0.id) }.map { kitchen.mark($0.food) }
        ?? .topic(.food)
    default: .topic(.food)
    }
  }
}

extension Deed {
  /// What is off is not here either.
  fileprivate var isShown: Bool {
    switch turns.first {
    case .weight, .fromHealth: Shown.weight.isOn
    case nil: false
    default: !isFood || Shown.food.isOn
    }
  }
  fileprivate var title: String {
    switch turns.first {
    case .pain(_, let now): "\(now.name), \(now.level.name.lowercased())"
    case .options: "Rest and warm-up sets"
    case .plan: "Food plan"
    case .weight(_, let was, let now):
      (now ?? was).map { "\($0.kg.formatted(.number.precision(.fractionLength(0...1)))) kg" }
        ?? "Weight"
    case .fromHealth: "Weight from Apple Health"
    case .water(let was, let now): "\(((now ?? was)?.ml ?? 0).formatted()) mL"
    case .glass(_, let now): "\((now ?? 250).formatted()) mL per tap"
    default: name.isEmpty ? "Food" : name
    }
  }
  /// What Undo does not bring back.
  fileprivate var stays: String? {
    switch turns.first {
    case .plan where !isUndone: "Height, age and activity stay as they are"
    case .place(_, let now) where now.isGone: "Comes back without its position"
    case .fromHealth: "Cannot be undone, as the weight is not kept"
    default: nil
    }
  }
  fileprivate var verb: String {
    func verb(_ added: String, _ changed: String, _ removed: String) -> String {
      switch how {
      case .added: added
      case .changed: changed
      case .removed: removed
      }
    }
    return switch turns.first {
    case .session: verb("Trained", "Session changed", "Session removed")
    case .pain: verb("Pain", "Pain changed", "Pain gone")
    case .place: verb("Place added", "Place changed", "Place removed")
    case .plan: verb("Chosen", "Changed", "Removed")
    case .weight, .fromHealth: verb("Weighed", "Weight changed", "Weight removed")
    case .own: verb("Food added", "Food changed", "Food removed")
    case .food: verb("Logged", "Changed", "Removed")
    case .dish: verb("Meal saved", "Saved meal changed", "Saved meal removed")
    case .water: verb("Water", "Water changed", "Water removed")
    case .favourite: verb("Favourite added", "Favourite changed", "Favourite removed")
    case .portions: "Servings changed"
    default: "Changed"
    }
  }
}
