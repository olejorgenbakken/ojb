import CoreLocation
import SwiftUI

/// Where training is done now. A tap chooses, and what a place has is behind its button.
struct SpotList: View {
  @Environment(\.dismiss) private var dismiss
  @State private var path: [Spot] = []
  @State private var gone: (spot: Spot, isHere: Bool)?
  @State private var isMaking = UserDefaults.standard.string(forKey: "place") == "new"
  /// How many exercises change at each place.
  @State private var changes: [UUID: Int] = [:]
  private let store = Store.shared
  /// With a place, its page is open at once.
  init(editing spot: Spot? = nil) { _path = State(initialValue: spot.map { [$0] } ?? []) }
  var body: some View {
    NavigationStack(path: $path) {
      List {
        if let gone {
          Undoable(what: "Removed \(gone.spot.name)") {
            store.bringBack(gone.spot, isHere: gone.isHere)
            self.gone = nil
          }
        }
        Section {
          ForEach(store.log.choices) { spot in
            HStack(spacing: 14) {
              Button {
                withAnimation { store.choose(spot) }
                dismiss()
              } label: {
                HStack(spacing: 14) {
                  Icon(.symbol(spot.kind.symbol, .brand), solid: spot.id == store.log.spot.id)
                  VStack(alignment: .leading) {
                    Text(spot.name).fontWeight(.medium)
                    if let count = changes[spot.id], count > 0 {
                      Text("\(count) \(count == 1 ? "exercise changes" : "exercises change")")
                        .font(.sans(13, .caption)).foregroundStyle(.secondary)
                    }
                  }
                  Spacer()
                }.contentShape(.rect)
              }.buttonStyle(.plain)
                .accessibilityAddTraits(spot.id == store.log.spot.id ? .isSelected : [])
              Button("Edit \(spot.name)", systemImage: "info.circle") { path = [spot] }
                .labelStyle(.iconOnly).buttonStyle(.borderless).font(.title3)
            }
            // The gym one began with is the way back, and is not saved before it is chosen.
            .deleteDisabled(!store.log.spots.contains { $0.id == spot.id })
          }
          .onDelete { rows in
            guard let spot = rows.first.map({ store.log.choices[$0] }) else { return }
            withAnimation {
              gone = (spot, spot.id == store.log.spot.id)
              store.remove(spot)
            }
          }
        }
        Section {
          Button("New place", systemImage: "plus") { isMaking = true }
        }
      }
      .navigationTitle("Place").navigationBarTitleDisplayMode(.inline)
      .navigationDestination(for: Spot.self) { spot in
        SpotPage(spot: spot) { path = [store.added(spot.copy)] }.id(spot.id)
      }
      .navigationDestination(isPresented: $isMaking) { SpotMaker { dismiss() } }
      .task(id: store.log.choices) {
        for spot in store.log.choices {
          let count = await store.week(at: spot, asIs: true).count(where: \.isOther)
          if Task.isCancelled { return }
          withAnimation { changes[spot.id] = count }
        }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .onAppear {
        if UserDefaults.standard.string(forKey: "place") == "edit", path.isEmpty {
          path = Array(store.log.choices.prefix(1))
        }
      }
    }
  }
}

/// What a place is called, and what is different there. All there is to train with is behind one row.
private struct SpotPage: View {
  @State var spot: Spot
  var copy: () -> Void
  /// The week there when the equipment is used as it is now, and how many exercises that changes.
  @State private var change: (week: [There], count: Int)?
  @State private var removed: (machine: Apparatus, isSelected: Bool)?
  private let store = Store.shared
  var body: some View {
    List {
      Section {
        TextField("Name", text: $spot.name).submitLabel(.done)
        NearToggle(spot: $spot)
      }
      changed
      weights
      Section {
        KitLink(spot: $spot)
      }
      Section {
        Button("Copy to a new place", systemImage: "plus.square.on.square", action: copy)
      }
    }
    .navigationTitle(spot.name).navigationBarTitleDisplayMode(.inline)
    .onChange(of: spot) { store.save(spot) }
    .safeAreaBar(edge: .bottom) {
      if let change {
        Button {
          spot = store.agree(to: change.week, at: spot)
          self.change = nil
        } label: {
          Text("Change \(change.count) \(change.count == 1 ? "exercise" : "exercises")")
            .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
        }.mainButton(.borderedProminent).padding(.horizontal, 20).padding(.bottom, 8)
      }
    }
    .task(id: spot) {
      let asked = spot
      let now = await store.week(at: asked, asIs: true)
      let new = await store.week(at: asked)
      guard !Task.isCancelled else { return }
      let count = zip(now, new).count { $0.to != $1.to }
      withAnimation { change = count == 0 ? nil : (new, count) }
    }
  }

  @ViewBuilder private var changed: some View {
    if !swaps.isEmpty {
      Section {
        ForEach(swaps, id: \.id) { swap in
          HStack(spacing: 12) {
            if let exercise = Library.shared.byID[swap.to], Lift(exercise).hasStage {
              ExercisePicture(Lift(exercise), 44).accessibilityHidden(true)
            }
            VStack(alignment: .leading) {
              let isOut = swap.to == Spot.leftOut
              Text(isOut ? "Left out" : Library.name(swap.to))
              Text(isOut ? Library.name(swap.from) : "Instead of \(Library.name(swap.from))")
                .font(.sans(13, .caption)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        }
        .onDelete { rows in
          for swap in rows.map({ swaps[$0] }) { spot.swaps[swap.plan]?[swap.from] = nil }
        }
      } header: {
        Text("Changed here").foregroundStyle(.secondary)
      }
    }
    if let lacks = spot.lacks, !lacks.isEmpty {
      Section {
        ForEach(lacks.sorted { Library.name($0) < Library.name($1) }, id: \.self) { id in
          Ends {
            Text(Library.name(id))
          } end: {
            Button("Undo") {
              withAnimation {
                spot.lacks?.remove(id)
                for plan in spot.swaps.keys { spot.swaps[plan]?[id] = nil }
              }
            }.buttonStyle(.bordered).tint(.primary)
              .accessibilityLabel("Undo, \(Library.name(id))")
          }
        }
      } header: {
        Text("Not here").foregroundStyle(.secondary)
      }
    }
  }
  /// The free weights that are here, the heaviest that was said in a session, and the machines.
  @ViewBuilder private var weights: some View {
    let kits = Spot.weighed.filter(spot.has.contains)
    let tops = (spot.tops ?? [:]).compactMap { stock, kg in
      top(stock, kg).map { (stock: stock, name: $0.name, text: $0.text) }
    }.sorted { $0.name < $1.name }
    if !kits.isEmpty || !tops.isEmpty || !spot.machinery.isEmpty || removed != nil {
      Section {
        ForEach(kits, id: \.self) { kit in
          VStack(alignment: .leading, spacing: 0) {
            Text(Exercise.equipment(kit))
            WeightsRow(kit: kit, weights: $spot.weights[kit])
          }
        }
        ForEach(tops, id: \.stock) { top in
          Ends {
            VStack(alignment: .leading) {
              Text(top.name)
              Text("Heaviest here, \(top.text)")
                .font(.sans(13, .caption)).foregroundStyle(.secondary)
            }
          } end: {
            Button("Undo") { withAnimation { spot.tops?[top.stock] = nil } }
              .buttonStyle(.bordered).tint(.primary)
              .accessibilityLabel("Undo, heaviest \(top.name)")
          }
        }
        if let removed {
          Undoable(what: "Removed \(removed.machine.name)") {
            spot.put(removed.machine, at: .now)
            if removed.isSelected {
              spot.selectedMachines = spot.selectedMachines ?? [:]
              spot.selectedMachines?[removed.machine.exercise] = removed.machine.id
            }
            self.removed = nil
          }
        }
        ForEach(spot.machinery) { machine in
          if let exercise = Library.shared.byID[machine.exercise] {
            NavigationLink {
              EquipmentForm(lift: Lift(exercise), machine: machine, button: "Save") {
                spot.put($0, at: .now)
              }
            } label: {
              VStack(alignment: .leading) {
                Text(machine.name)
                Text(machine.range).font(.sans(13, .caption)).foregroundStyle(.secondary)
              }
            }
          }
        }
        .onDelete { rows in
          guard let machine = rows.first.map({ spot.machinery[$0] }) else { return }
          withAnimation {
            removed = (machine, spot.selectedMachines?[machine.exercise] == machine.id)
            spot.remove(machine, at: .now)
          }
        }
      } header: {
        Text("Weights and machines").foregroundStyle(.secondary)
      }
    }
  }
  /// What the heaviest is of: a machine, an exercise on a machine, or free weights.
  private func top(_ stock: String, _ kg: Double) -> (name: String, text: String)? {
    if let machine = spot.machines?.first(where: { $0.id.uuidString == stock }) {
      guard machine.isGone != true else { return nil }
      let value = machine.unit.value(kg).formatted(.number.precision(.fractionLength(0...1)))
      return (machine.name, "\(value) \(machine.unit.rawValue)")
    }
    let name = Library.shared.byID[stock].map(\.name) ?? Exercise.equipment(stock)
    return (name, "\(kg.formatted()) kg")
  }
  private var swaps: [(id: String, plan: Int, from: String, to: String)] {
    spot.swaps.sorted { $0.key < $1.key }.flatMap { plan, all in
      all.sorted { $0.key < $1.key }.map { ("\(plan) \($0.key)", plan, $0.key, $0.value) }
    }
  }
}

/// Whether the place is chosen when near it. Only then is it known where it is.
struct NearToggle: View {
  @Binding var spot: Spot
  @State private var problem: Here.Problem?
  @State private var finding = false
  var body: some View {
    Toggle(isOn: near) {
      HStack {
        Text("Choose when near")
        if finding { Text("Finding").foregroundStyle(.secondary) }
      }
    }.tint(.brandText).disabled(finding)
    if let problem { HereProblem(problem: problem, retry: find) }
  }
  private var near: Binding<Bool> {
    Binding {
      spot.point != nil || finding
    } set: { isOn in
      problem = nil
      if isOn { find() } else { spot.point = nil }
    }
  }
  private func find() {
    (finding, problem) = (true, nil)
    Task {
      do throws(Here.Problem) {
        spot.point = try await Here.find(asks: true)
      } catch {
        problem = error
      }
      finding = false
    }
  }
}

/// How much of all there can be is there, and the way to all of it.
struct KitLink: View {
  @Binding var spot: Spot
  private let all = Set(Spot.kit.flatMap(\.all))
  var body: some View {
    NavigationLink {
      KitPage(spot: $spot)
    } label: {
      LabeledContent {
        Text("\(spot.has.intersection(all).count) of \(all.count)").monospacedDigit()
      } label: {
        Text("All equipment")
      }
    }
  }
}

/// Everything there can be at a place, with a tick for what is there.
private struct KitPage: View {
  @Binding var spot: Spot
  @State private var search = ""
  var body: some View {
    List {
      ForEach(Spot.kit, id: \.name) { group in
        let all = group.all.filter {
          search.isEmpty || Exercise.equipment($0).localizedCaseInsensitiveContains(search)
        }
        if !all.isEmpty {
          Section {
            ForEach(all, id: \.self) { KitRow(kit: $0, spot: $spot) }
          } header: {
            Text(group.name).foregroundStyle(.secondary)
          }
        }
      }
    }
    .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
    .navigationTitle("All equipment").navigationBarTitleDisplayMode(.inline)
  }
}
struct KitRow: View {
  var kit: String
  @Binding var spot: Spot
  var body: some View {
    let isOn = spot.has.contains(kit)
    Button {
      withAnimation { spot.toggle(kit) }
    } label: {
      HStack(spacing: 12) {
        KitPicture(kit: kit).frame(width: 44, height: 44).opacity(isOn ? 1 : 0.5)
        Text(Exercise.equipment(kit)).foregroundStyle(isOn ? .primary : .secondary)
        Spacer()
        Image(systemName: isOn ? "checkmark.circle.fill" : "circle").font(.title3)
          .foregroundStyle(isOn ? AnyShapeStyle(Color.brandText) : AnyShapeStyle(.tertiary))
          .contentTransition(.symbolEffect(.replace))
      }.contentShape(.rect)
    }.buttonStyle(.plain).accessibilityLabel(Exercise.equipment(kit))
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}
extension Apparatus {
  /// The numbers printed on it, such as "10 to 200 lb, step 10".
  fileprivate var range: String {
    "\(weights.from.formatted()) to \(weights.to.formatted()) \(unit.rawValue), step \(weights.step.formatted())"
  }
}

/// The lightest, the heaviest, and what is between two of them.
private struct WeightsRow: View {
  var kit: String
  @Binding var weights: Weights?
  @Environment(\.dynamicTypeSize) private var textSize
  var body: some View {
    let row =
      textSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
      : AnyLayout(HStackLayout(spacing: 6))
    row {
      Picker("Lightest", selection: from) {
        Text("Any weight").tag(Double?.none)
        ForEach(lightest, id: \.self) {
          Text("\($0.formatted()) kg").tag(Double?.some($0))
        }
      }
      if let weights {
        Text("to").foregroundStyle(.secondary)
          .padding(.leading, textSize.isAccessibilitySize ? 12 : 0)
        Picker("Heaviest", selection: part(\.to, weights)) {
          let most = kit == "barbell" ? 300.0 : kit == "dumbbell" ? 80 : 48
          ForEach(Array(stride(from: weights.from, through: most, by: weights.step)), id: \.self) {
            Text("\($0.formatted()) kg").tag($0)
          }
        }
        Spacer(minLength: 0)
        Picker("Between", selection: part(\.step, weights)) {
          ForEach([1, 2, 2.5, 4, 5, 10], id: \.self) { Text("+\($0.formatted()) kg").tag($0) }
        }
      }
    }
    .labelsHidden().tint(.primary).monospacedDigit().padding(.leading, -8)
  }
  private var lightest: [Double] {
    let all = kit == "barbell" ? [5, 10, 15, 20] : (1...20).map(Double.init)
    return Set(all + [weights?.from].compactMap(\.self)).sorted()
  }
  private var from: Binding<Double?> {
    Binding {
      weights?.from
    } set: { new in
      guard let new else {
        weights = nil
        return
      }
      var next = weights ?? Spot.usual(kit)
      next.from = new
      weights = next.fitted
    }
  }
  private func part(_ path: WritableKeyPath<Weights, Double>, _ now: Weights) -> Binding<Double> {
    Binding {
      now[keyPath: path]
    } set: {
      var next = now
      next[keyPath: path] = $0
      weights = next.fitted
    }
  }
}
extension Weights {
  /// The heaviest is one there is: a whole number of steps from the lightest.
  fileprivate var fitted: Weights {
    var weights = self
    weights.to = max(from, from + ((to - from) / step).rounded(.down) * step)
    return weights
  }
}
extension Spot {
  mutating func toggle(_ kit: String) {
    has.formSymmetricDifference([kit])
    // Taken away and put back, the weights are as they were.
    if has.contains(kit), kind != .gym, Self.weighed.contains(kit), weights[kit] == nil {
      weights[kit] = Self.usual(kit)
    }
  }
  fileprivate var copy: Spot {
    var spot = self
    (spot.id, spot.point) = (UUID(), nil)
    return spot
  }
}

/// Whether a place is to be chosen when near it. It is asked once for each place, after a session there,
/// and nothing about where it is is looked up or saved before a yes.
struct NearQuestion: View {
  var spot: Spot
  @Environment(\.openURL) private var open
  @State private var isOpen: Bool
  @State private var finding = false
  @State private var problem: Here.Problem?
  private let store = Store.shared
  init(spot: Spot) {
    self.spot = spot
    _isOpen = State(initialValue: Self.asks(spot))
  }
  var body: some View {
    if isOpen {
      VStack(alignment: .leading, spacing: 10) {
        VStack(alignment: .leading, spacing: 1) {
          Text("Choose \(spot.name) when near it?").fontWeight(.medium)
          Text(problem?.text ?? "Its position is then saved on iPhone and Apple Watch.")
            .font(.sans(15, .subheadline)).foregroundStyle(.primary.opacity(0.8))
        }.accessibilityElement(children: .combine)
        Answers {
          Button {
            withAnimation { isOpen = false }
            Self.close(spot)
          } label: {
            Text("No").frame(maxWidth: .infinity)
          }
          Button {
            if problem == .denied {
              open(URL(string: UIApplication.openSettingsURLString)!)
            } else {
              find()
            }
          } label: {
            Text(
              finding
                ? "Finding"
                : problem == nil ? "Yes" : problem == .denied ? "Open Settings" : "Retry"
            ).frame(maxWidth: .infinity)
          }.disabled(finding)
        }.buttonStyle(.bordered).tint(.primary)
      }
    }
  }
  private func find() {
    (finding, problem) = (true, nil)
    Self.close(spot)
    Task {
      do throws(Here.Problem) {
        let point = try await Here.find(asks: true)
        // The gym that counts until a place is saved becomes one here.
        if var saved = store.log.spots.first(where: { $0.id == spot.id }) {
          saved.point = point
          store.save(saved)
        } else {
          var gym = Spot.usual(spot.kind)
          gym.point = point
          Self.close(store.added(gym))
        }
        withAnimation { isOpen = false }
      } catch {
        problem = error
      }
      finding = false
    }
  }
  static func asks(_ spot: Spot) -> Bool {
    let status = CLLocationManager().authorizationStatus
    return spot.point == nil && status != .denied && status != .restricted
      && !asked.contains(key(spot))
  }
  /// It has been asked, and is not asked again.
  static func close(_ spot: Spot) {
    UserDefaults.standard.set(Array(Set(asked + [key(spot)])), forKey: "askedNear")
  }
  private static var asked: [String] {
    UserDefaults.standard.stringArray(forKey: "askedNear") ?? []
  }
  /// The gym that counts until a place is saved is a new one each time the app opens.
  private static func key(_ spot: Spot) -> String {
    Store.shared.log.spots.contains { $0.id == spot.id } ? spot.id.uuidString : "none"
  }
}

/// Why the location was not found, and what to do about it.
struct HereProblem: View {
  var problem: Here.Problem, retry: () -> Void
  @Environment(\.openURL) private var open
  var body: some View {
    Text(problem.text)
    if problem == .denied {
      Button("Open Settings") { open(URL(string: UIApplication.openSettingsURLString)!) }
    } else {
      Button("Retry", action: retry)
    }
  }
}

/// Where the phone is. It is only asked for when a place is to be chosen by it.
enum Here {
  enum Problem: Error {
    case denied, unknown
    var text: String {
      switch self {
      case .denied: "Location is off. Turn it on in iPhone Settings."
      case .unknown: "The location was not found."
      }
    }
  }
  static func find(asks: Bool = false) async throws(Problem) -> Spot.Point {
    guard asks || CLLocationManager().authorizationStatus == .authorizedWhenInUse else {
      throw .denied
    }
    let session = CLServiceSession(authorization: .whenInUse)
    defer { session.invalidate() }
    do {
      for try await update in CLLocationUpdate.liveUpdates() {
        if update.authorizationDenied || update.authorizationDeniedGlobally { throw Problem.denied }
        if let at = update.location, at.horizontalAccuracy < 150 {
          return .init(latitude: at.coordinate.latitude, longitude: at.coordinate.longitude)
        }
      }
    } catch let problem as Problem {
      throw problem
    } catch {
      throw .unknown
    }
    throw .unknown
  }
}
