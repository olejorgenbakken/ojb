import SwiftUI
import UserNotifications

struct Session: View {
  @State private var equipmentExample = false
  @Environment(Model.self) private var model
  private let store = Store.shared
  @State private var swapping = false
  @State private var pain = false
  @State private var ending = false
  @State private var ordering = false
  /// What was left out, and where it was.
  @State private var left: [(entry: Workout.Entry, place: Int)] = []

  var body: some View {
    NavigationStack {
      Group {
        if let workout = store.active {
          if workout.isOver || ending {
            Summary(workout: workout) { model.training = false }
          } else {
            SetPage(workout: workout)
          }
        }
      }
      .safeAreaInset(edge: .top) {
        if let problem = store.storageProblem {
          VStack(alignment: .leading, spacing: 8) {
            Label(problem, systemImage: "exclamationmark.triangle.fill")
              .fixedSize(horizontal: false, vertical: true)
            Button("Retry", systemImage: "arrow.clockwise") { store.retry() }
              .buttonStyle(.bordered).tint(.primary)
          }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
        }
      }
      .safeAreaInset(edge: .top) {
        if store.isLoggedOutside {
          Undoable(what: "Set logged") { store.undo() }.padding(.horizontal, 20)
        }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Hide", systemImage: "chevron.down") { model.training = false }.tint(.primary)
        }
        if let workout = store.active, !workout.isOver, !ending {
          ToolbarItem(placement: .principal) {
            if drawing == "631list" {
              HStack {
                Text("\(workout.at + 1) of \(workout.entries.count)").monospacedDigit()
                Picker("View",selection:.constant(1)) {
                  Image(systemName:"figure.strengthtraining.traditional").tag(0)
                  Image(systemName:"list.bullet").tag(1)
                }.pickerStyle(.segmented).frame(width:110)
              }
            } else {
            Button {
              ordering = true
            } label: {
              Order(workout: workout).frame(minHeight: 44).contentShape(.rect)
            }.buttonStyle(.plain).accessibilityHint("Shows this session")
            }
          }
        }
        ToolbarItem(placement: .primaryAction) {
          if ending, store.active?.isOver == false {
            Button("Keep going", systemImage: "play.fill") { withAnimation { ending = false } }
          } else {
            menu
          }
        }
      }
      .sheet(isPresented: $swapping) { SwapSheet() }
      .sheet(isPresented: $ordering) { OrderSheet(left: $left).tint(.brandText) }
      .sheet(isPresented: $pain, onDismiss: leave) { PainSheet().tint(.brandText) }
      .onChange(of: store.active == nil, leave)
      .onChange(of: store.active?.id) { left = [] }
      .navigationDestination(isPresented:$equipmentExample) {
        if let exercise = Library.shared.byID["cable-pec-fly"] {
          EquipmentPage(lift:store.log.spot.lift(exercise))
        }
      }
      .onAppear {
        if drawing.hasPrefix("648") {
          var spot = store.log.spot
          let one = Apparatus(name:"Cable pec fly", exercise:"cable-pec-fly",unit:.lb,weights:Weights(from:10,to:150,step:10),changed:.now)
          let two = Apparatus(name:"Dual pulley", exercise:"cable-pec-fly",unit:.kg,weights:Weights(from:2.5,to:75,step:2.5),changed:.now)
          spot.machines = [one,two]
          spot.selectedMachines = [one.exercise:one.id]
          store.save(spot)
          equipmentExample = true
        }
        if ProcessInfo.processInfo.arguments.contains("-taken") { swapping = true }
        if ProcessInfo.processInfo.arguments.contains("-ending") { ending = true }
        if let start = UserDefaults.standard.string(forKey: "kg").flatMap(Double.init) {
          store.kg = start
        }
      }
    }
  }
  /// Strong pain or the watch can end the session. What was said about pain can be corrected first.
  private func leave() {
    if store.active == nil, !pain { model.training = false }
  }
  private var menu: some View {
    Menu("More", systemImage: "ellipsis") {
      if let workout = store.active, workout.entries.indices.contains(workout.at) {
        let lift = workout.current.lift
        Section {
          if !workout.isOver {
            if !lift.isPlain {
              NavigationLink {
                EquipmentPage(lift: lift)
              } label: {
                Label("Equipment", systemImage: "dumbbell")
              }
            }
            Button("Swap exercise", systemImage: "arrow.left.arrow.right") { swapping = true }
          }
        }
      }
      Button("Undo last set", systemImage: "arrow.uturn.backward") {
        withAnimation { store.undo() }
      }.disabled(store.active?.entries.allSatisfy(\.done.isEmpty) ?? true)
      if store.active?.isOver == false {
        Button("Pain", systemImage: "bandage") { pain = true }
        Divider()
        Button("End session", systemImage: "stop.fill") {
          if store.active?.entries.allSatisfy(\.done.isEmpty) == true {
            model.training = false
            store.end()
          } else {
            withAnimation { ending = true }
          }
        }
      }
    }.tint(.primary)
  }
}

/// The exercises around the one that is on, in the order they come.
private struct Order: View {
  var workout: Workout
  var body: some View {
    let from = max(0, min(workout.at - 2, workout.entries.count - 5))
    HStack(spacing: 6) {
      ForEach(Array(workout.entries.enumerated().dropFirst(from).prefix(5)), id: \.offset) {
        index, entry in
        Icon(
          .muscle(entry.lift.group), size: index == workout.at ? 36 : 26,
          status: entry.isDone ? .good : nil
        ).opacity(index == workout.at ? 1 : 0.6)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Exercise \(workout.at + 1) of \(workout.entries.count)")
  }
}

/// Every exercise in the session, with last time and the sets that are done. A tap on one does it
/// now, and a swipe leaves it out. A tap on a set corrects it, and a swipe removes it.
private struct OrderSheet: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var size
  private let store = Store.shared
  @Binding var left: [(entry: Workout.Entry, place: Int)]
  var body: some View {
    NavigationStack {
      List {
        if let workout = store.active, !workout.isOver {
          RemovedSets(workout: workout)
          if let pained = store.pained { Undoable(what: pained.what) { store.undoPain() } }
          Section {
            let entries = Array(workout.entries.enumerated()).filter { $0.element.sets > 0 }
            ForEach(entries, id: \.offset) { index, entry in
              row(entry, isNow: index == workout.at)
                .swipeActions {
                  if !entry.isDone, workout.undoneCount > 1 {
                    Button("Leave out", systemImage: "minus.circle") {
                      withAnimation {
                        left.append((entry, index))
                        store.leaveOut(entry)
                      }
                    }.tint(.gray)
                  }
                }
              ForEach(entry.done, id: \.key) { set in
                NavigationLink {
                  SetEditor(workout: workout.id, entry: index, set: set)
                } label: {
                  Text(set.isWarmup ? "\(set.text), warm-up" : set.text).monospacedDigit()
                    .padding(.leading, size.isAccessibilitySize ? 0 : 66)
                }
                .accessibilityLabel("\(entry.lift.name), \(set.text)")
                .swipeActions {
                  RemoveButton { store.remove([set.key], from: workout) }
                }
              }
            }
          } header: {
            Text("About \(workout.minutesLeft) min left").foregroundStyle(.secondary)
          }
          if !left.isEmpty {
            Section {
              ForEach(Array(left.enumerated()), id: \.offset) { index, one in
                Ends {
                  Text(one.entry.lift.name)
                } end: {
                  Button("Undo") {
                    withAnimation {
                      store.bringBack(one.entry, to: one.place)
                      left.remove(at: index)
                    }
                  }.buttonStyle(.bordered).tint(.primary)
                    .accessibilityLabel("Undo, \(one.entry.lift.name)")
                }
              }
            } header: {
              Text("Left out").foregroundStyle(.secondary)
            }
          }
        }
      }
      .navigationTitle("This session").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }.presentationDetents([.medium, .large])
      .onChange(of: store.active?.isOver ?? true) { _, isOver in
        if isOver { dismiss() }
      }
  }
  private func row(_ entry: Workout.Entry, isNow: Bool) -> some View {
    Button {
      withAnimation { store.go(to: entry) }
      dismiss()
    } label: {
      IconRow(spacing: 14) {
        ExercisePicture(entry.lift, 52)
        VStack(alignment: .leading, spacing: 2) {
          Text(entry.lift.name).fontWeight(.medium)
          Group {
            Text("\(entry.working.count) of \(entry.sets) sets")
            if let last = entry.lift.last(store.log) { Text("Last time \(last)") }
          }.font(.sans(15, .subheadline)).foregroundStyle(.secondary).monospacedDigit()
        }.frame(maxWidth: .infinity, alignment: .leading)
        if entry.isDone {
          Image(systemName: "checkmark").foregroundStyle(.secondary).accessibilityLabel("Done")
        } else if isNow {
          Text("Now").foregroundStyle(.secondary)
        }
      }.contentShape(.rect)
    }.foregroundStyle(.primary).disabled(entry.isDone)
  }
}

/// One set: what to lift, and how many repetitions were left.
private struct SetPage: View {
  @State private var explains = false
  var workout: Workout
  private let store = Store.shared
  @Environment(\.dynamicTypeSize) private var size
  @State private var free = CGRect.zero
  @State private var typing = false
  @State private var typed = ""
  /// Nothing when it is not a weight.
  private var weight: Double? {
    (try? Double(typed, format: .number)).flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
  }
  var body: some View {
    Group {
      if size.isAccessibilitySize {
        ScrollView { content }
      } else {
        content
      }
    }
    .task {
      if drawing == "644A" || drawing == "644B" {
        try? await Task.sleep(for:.seconds(2))
        explains = true
      }
    }
    .sheet(isPresented:$explains) {
      let change = UserDefaults.standard.string(forKey:"reason") ?? "Warm-up"
      let explanation = change == "Warm-up" ? "A lighter set prepares you for the working sets. It doesn’t count towards them." : change == "First time" ? "There are no earlier sets for this exercise. Stabel starts with an estimate." : "The last set was easier than planned. Stabel suggests the next weight available."
      let calculation = change == "Warm-up" ? "The working weight stays the same. Only working sets guide the next session." : change == "First time" ? "The weight, reps and reps left in the first working set guide the next set." : "Last time: 40 kg × 10, 3 left. One step adds 2.5 kg, bringing the weight to 42.5 kg."
      NavigationStack {
        List {
          Section { Text(explanation) }
          if drawing == "644A" {
            Section("How it affects the plan") { Text(calculation) }
          } else {
            NavigationLink("How it works") { List { Text(calculation) }.navigationTitle(change) }
          }
        }.navigationTitle(change).navigationBarTitleDisplayMode(.inline)
          .toolbar { ToolbarItem(placement:.cancellationAction) { Button(role:.close) { explains = false } } }
      }.presentationDetents([.medium])
    }
    .alert("Weight (\(workout.current.lift.unit.rawValue))", isPresented: $typing) {
      TextField("Weight", text: $typed).keyboardType(.decimalPad)
      Button("Cancel", role: .cancel) {}
      if workout.current.lift.top != nil {
        Button("Not the heaviest here") { store.cap(at: nil) }
      } else {
        Button("Heaviest here") {
          if let weight { store.cap(at: workout.current.lift.unit.kilograms(weight)) }
        }.disabled(weight.map { $0 <= 0 } ?? true)
      }
      Button("Save") {
        if let weight { store.kg = workout.current.lift.unit.kilograms(weight) }
      }.disabled(weight == nil)
    }
  }
  @ViewBuilder private var content: some View {
    let entry = workout.current
    let lift = entry.lift
    let target = workout.target
    VStack(spacing: 0) {
      if drawing == "631list" {
        let previous = store.log.history(for:lift).last(where: { $0.way == lift.way })?.sets ?? []
        VStack(alignment:.leading,spacing:14) {
          Grid(horizontalSpacing:14,verticalSpacing:14) {
            GridRow {
              Text("Set")
              if !previous.isEmpty { Text("Last time").frame(maxWidth:.infinity) }
              Text("Today").frame(maxWidth:.infinity)
            }.font(.subheadline).foregroundStyle(.secondary)
            ForEach(0..<entry.sets,id:\.self) { index in
              let current = index == entry.working.count
              if current, let rest = store.rest {
                ProgressView(timerInterval:rest.from...rest.until,countsDown:true) { EmptyView() } currentValueLabel: { EmptyView() }.tint(.recovery).gridCellColumns(3)
              }
              GridRow {
                if index < entry.working.count {
                  Image(systemName:"checkmark").frame(width:36,height:36)
                } else {
                  Text("\(index+1)").frame(width:36,height:36)
                    .foregroundStyle(current && store.rest == nil ? Color.brand.ink : Color.primary)
                    .background(current && store.rest == nil ? Color.brand : Color.clear,in:.circle)
                    .overlay { if current && store.rest != nil { Circle().stroke(.primary,lineWidth:2) } }
                }
                if !previous.isEmpty {
                  Text(index < previous.count ? lift.text(kg:previous[index].kg,reps:previous[index].reps) : "–").foregroundStyle(.secondary)
                }
                Text(current ? lift.text(kg:store.kg,reps:store.reps) : index < entry.working.count ? lift.text(kg:entry.working[index].kg,reps:entry.working[index].reps) : "–")
                  .font(current ? .title3.weight(.semibold) : .body)
              }.opacity(index < entry.working.count ? 0.62 : 1)
            }
          }.monospacedDigit()
          if workout.at+1 < workout.entries.count {
            Text("Next: \(workout.entries[workout.at+1].lift.name)").foregroundStyle(.secondary)
          }
        }.frame(maxHeight:.infinity)
      } else {
      Color.clear.frame(minHeight: size.isAccessibilitySize ? 0 : 120, maxHeight: .infinity)
        .allowsHitTesting(false)
        .onGeometryChange(for: CGRect.self) {
          $0.frame(in: .global)
        } action: {
          free = $0
        }
      }
      VStack(alignment: .leading, spacing: 4) {
        Text(lift.name).font(.sans(28, .title, bold: true)).lineLimit(2)
          .minimumScaleFactor(0.5)
          .fixedSize(horizontal: false, vertical: true)
        let row =
          size.isAccessibilitySize
          ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
          : AnyLayout(HStackLayout(spacing: 14))
        row {
          HStack(spacing: 5) {
            ForEach(0..<entry.sets, id: \.self) { set in
              Capsule().fill(set < entry.working.count ? Color.brandText : .primary.opacity(0.22))
                .frame(width: 20, height: 7)
            }
          }
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("\(entry.working.count) of \(entry.sets) sets done")
          if drawing == "644A" || drawing == "644B" {
            let name = UserDefaults.standard.string(forKey:"reason") ?? "Warm-up"
            Button(name,systemImage:name == "Warm-up" ? "flame" : name == "First time" ? "1.circle" : "arrow.up.right") { explains = true }.tint(.primary)
          } else if let why = target.why(for: lift) {
            Label {
              Text(why.text).foregroundStyle(why.isUp ? .primary : .secondary)
            } icon: {
              Image(systemName: why.symbol)
                .foregroundStyle(
                  why.isUp ? AnyShapeStyle(Color.brandText) : AnyShapeStyle(.secondary))
            }
            .fixedSize(horizontal: false, vertical: true)
          }
        }.labelIconToTitleSpacing(6)
      }.frame(maxWidth: .infinity, alignment: .leading)
      if entry.start.tooHeavy == true {
        Text("The lightest weight exceeds the estimate. Choose different equipment.")
          .foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
      }
      if entry.start.isNewCable == true, entry.currentWorking.isEmpty {
        Text(
          "No weight from this cable yet. The same number can be twice as heavy, so start light and add weight if it is easy."
        )
        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      if workout.isUnwarmed {
        Text("A few lighter reps first are advised.")
          .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      Spacer().frame(height: 12)
      #if OWN
        PainInSet()
      #endif
      if let rest = store.rest {
        Rest(
          from: rest.from, until: rest.until, next: workout.text(kg: store.kg, reps: store.reps),
          symbol: lift.way == .stretch ? "figure.flexibility" : "dumbbell.fill",
          plates: lift.plates(store.kg),
          type: lift.isPlain || lift.way == .stretch ? nil : { typeWeight() })
      } else if lift.way == .stretch {
        Hold(side: workout.side)
      } else {
        numbers(lift, isWarmup: target.reason == .warmup)
      }
    }
    .padding(.horizontal, 20).padding(.bottom, 12)
    .background {
      if lift.hasStage, free.height > 28 {
        lift.stage(kg: store.kg).fills(free.insetBy(dx: 0, dy: 14), row: workout.at)
      }
    }
    .onScene()
    .haptic(.success, trigger: workout.entries.reduce(0) { $0 + $1.done.count })
  }
  private func typeWeight() {
    typed = ""
    typing = true
  }
  @ViewBuilder private func numbers(_ lift: Lift, isWarmup: Bool) -> some View {
    @Bindable var store = store
    if !lift.isPlain {
      number(
        lift.unit.value(store.kg).formatted(.number.precision(.fractionLength(0...2))),
        lift.load == "body" ? "\(lift.unit.rawValue) added" : lift.unit.rawValue,
        less: "Less weight", more: "More weight",
        down: { store.kg = lift.next(store.kg, -1) }, up: { store.kg = lift.next(store.kg, 1) },
        type: typeWeight)
      if let plates = lift.plates(store.kg) {
        Text(plates).font(.sans(15, .subheadline)).foregroundStyle(.secondary).monospacedDigit()
      }
    }
    number(
      "\(store.reps)", ["reps", lift.each].compactMap(\.self).joined(separator: " "),
      less: "Fewer reps", more: "More reps",
      down: { store.reps = max(1, store.reps - 1) },
      up: { store.reps += 1 })
    Spacer().frame(height: 12)
    if isWarmup || lift.way == .fast {
      Button {
        withAnimation { store.done(left: 4) }
      } label: {
        Label(isWarmup ? "Warm-up done" : "Done", systemImage: "checkmark").font(
          .sans(19, .headline, bold: true)
        )
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, minHeight: 44)
      }.mainButton(.glassProminent)
    } else {
      if Shown.repsLeft.isOn {
        let value = store.left.map { $0 == 4 ? "4+" : "\($0)" } ?? "Not recorded"
        Group {
          if size.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
              Text("Reps left")
              Text(value).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading)
          } else {
            LabeledContent("Reps left", value: value)
          }
        }
        .font(.sans(20, .title3, bold: true)).monospacedDigit()
        if store.log.hasNeverAnswered {
          Text("How many more were possible").foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 6)
        }
        Slider(
          value: Binding(get: { Double(store.left ?? 0) }, set: { store.left = Int($0) }),
          in: 0...4, step: 1
        ) {
          Text("Reps left")
        } minimumValueLabel: {
          Text("0")
        } maximumValueLabel: {
          Text("4+")
        } onEditingChanged: { editing in
          if !editing, store.left == nil { store.left = 0 }
        }
        .tint(.brand)
        .accessibilityValue(
          store.left.map { $0 == 4 ? "4 or more reps left" : "\($0) reps left" } ?? "Not recorded")
      }
      Button {
        withAnimation {
          store.done(left: Shown.repsLeft.isOn ? store.left : nil)
        }
      } label: {
        Label("Next", systemImage: "checkmark").font(.sans(19, .headline, bold: true))
          .frame(maxWidth: .infinity, minHeight: 44)
      }.mainButton(.glassProminent)
    }
  }
  private func number(
    _ value: String, _ unit: String, less: String, more: String,
    down: @escaping () -> Void, up: @escaping () -> Void, type: (() -> Void)? = nil
  ) -> some View {
    let figure = HStack(alignment: .firstTextBaseline, spacing: 6) {
      Text(value).font(.sans(60, .largeTitle, bold: true)).monospacedDigit().contentTransition(
        .numericText())
      Text(unit).foregroundStyle(.primary.opacity(0.8))
    }.frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    return HStack {
      Button(less, systemImage: "minus", action: down).buttonStyle(Round())
        .accessibilityValue("\(value) \(unit)")
      if let type {
        Button(action: type) { figure.contentShape(.rect) }.buttonStyle(.plain)
          .accessibilityHint("Types the weight")
      } else {
        figure
      }
      Button(more, systemImage: "plus", action: up).buttonStyle(Round())
        .accessibilityValue("\(value) \(unit)")
    }.buttonRepeatBehavior(.enabled)
  }
}

private struct Rest: View {
  var from: Date, until: Date, next: String, symbol: String
  var plates: String?, type: (() -> Void)?
  private let store = Store.shared
  @Environment(\.openURL) private var openURL
  @Environment(\.scenePhase) private var phase
  @State private var permission: UNAuthorizationStatus?
  var body: some View {
    VStack(spacing: 0) {
      Text(timerInterval: from...until, countsDown: true).font(.sans(88, .largeTitle, bold: true))
        .monospacedDigit().multilineTextAlignment(.center)
      if drawing != "631list" {
      let label = Label(next, systemImage: symbol).labelIconToTitleSpacing(8)
        .font(.sans(24, .title2, bold: true))
      if let type {
        Button(action: type) { label.frame(minHeight: 44).contentShape(.rect) }.buttonStyle(.plain)
          .accessibilityHint("Types the weight")
      } else {
        label
      }
      if let plates { Text(plates).foregroundStyle(.secondary).monospacedDigit() }
      }
      Spacer().frame(height: 14)
      HStack {
        Button {
          store.restMore()
        } label: {
          Label("30 s", systemImage: "plus").frame(maxWidth: .infinity).padding(.vertical, 8)
        }.buttonStyle(.glass).tint(.primary)
        Button {
          withAnimation { store.skipRest() }
        } label: {
          Label("Skip", systemImage: "forward.fill").fontWeight(.medium)
            .frame(maxWidth: .infinity).padding(.vertical, 8)
        }.mainButton(.glassProminent)
      }
      if permission == .notDetermined {
        Text("A notification says when the rest is over").font(.sans(15, .subheadline))
          .foregroundStyle(.secondary).multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true).padding(.top, 12)
      } else if permission == .denied {
        Button("Notifications are off", systemImage: "bell.slash") {
          if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
        }.font(.sans(15, .subheadline)).tint(.secondary).frame(minHeight: 44)
      }
    }
    .restEnds(until)
    // The answer is given in an alert or in Settings, and both make the app active again.
    .task(id: phase) {
      permission = await UNUserNotificationCenter.current().notificationSettings()
        .authorizationStatus
    }
  }
}

/// A stretch counts down by itself, and the other side begins when it is over.
private struct Hold: View {
  var side: String
  private let store = Store.shared
  var body: some View {
    VStack(spacing: 0) {
      HoldTime().font(.sans(88, .largeTitle, bold: true))
      Label(side, systemImage: "figure.flexibility").labelIconToTitleSpacing(8)
        .font(.sans(24, .title2, bold: true))
      Spacer().frame(height: 14)
      Button {
        withAnimation {
          if store.hold == nil { store.startHold() } else { store.done(left: 4) }
        }
      } label: {
        Label(
          store.hold == nil ? "Start" : "Done",
          systemImage: store.hold == nil ? "play.fill" : "checkmark"
        ).font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
      }.mainButton(.glassProminent)
    }
    // Nobody touches the phone in a stretch, so it would go dark in the middle of it.
    .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
    .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
  }
}

/// What could be done in place of the exercise, the best first.
private struct SwapSheet: View {
  @Environment(\.dismiss) private var dismiss
  private let store = Store.shared
  @State private var search = UserDefaults.standard.string(forKey:"swapQuery") ?? ""
  /// The old one cannot be done at this place, and not only this time.
  @State private var isMissing = false
  private var found: [Match] {
    guard !search.isEmpty else { return store.swaps(3) }
    let now = store.active.flatMap { Library.shared.byID[$0.current.lift.id] }
    let same = Library.shared.all.filter { $0.kind == now?.kind ?? .strength }
    return Library.shared.find(search, in: same).prefix(40).map {
      Match(exercise: $0, score: 0, why: [])
    }
  }
  var body: some View {
    NavigationStack {
      List {
        if search.isEmpty, let old = store.swappedOut {
          Button("Back to \(old.name)", systemImage: "arrow.uturn.backward") {
            withAnimation { store.swap(to: old) }
            dismiss()
          }
        }
        if search.isEmpty, let lift = store.active?.current.lift {
          Picker(lift.name, selection: $isMissing) {
            Text("This time").tag(false)
            Text("Not at \(store.log.spot.name)").tag(true)
          }.pickerStyle(.inline).tint(.brandText)
        }
        ForEach(found, id: \.exercise.id) { match in
          Button {
            withAnimation { store.swap(to: match.exercise, isMissing: isMissing) }
            dismiss()
          } label: {
            HStack {
              ExerciseRow(exercise: match.exercise, why: match.why.first)
              let kg = store.opening(match.exercise)
              if kg > 0 {
                Text(store.log.spot.lift(match.exercise).weight(kg)).foregroundStyle(.secondary)
                  .monospacedDigit()
              }
            }
          }.foregroundStyle(.primary)
        }
        if search.isEmpty {
          Button("Do it later", systemImage: "arrow.uturn.down") {
            withAnimation { store.later() }
            dismiss()
          }
        } else if found.isEmpty {
          Text("No exercise is called that.").foregroundStyle(.secondary)
          if drawing == "305A" || drawing == "305B" {
            if drawing == "305A" { Button("Clear search") { search = "" } }
            Button("Do it later", systemImage:"arrow.uturn.down") {}.tint(drawing == "305B" ? .primary : .secondary)
            if drawing == "305B" { Button("Clear search") { search = "" }.tint(.secondary) }
          }
        }
      }
      .searchable(text: $search, prompt: "Exercises")
      .navigationTitle("Swap").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }.presentationDetents([.medium, .large])
  }
}

/// What was trained, when it is over.
private struct Summary: View {
  var workout: Workout, close: () -> Void
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let trained = workout.trained
    let facts = facts(trained)
    VStack(spacing: 20) {
      if size.isAccessibilitySize {
        ScrollView { facts }.scrollBounceBehavior(.basedOnSize)
      } else if Shown.body.isOn {
        Stage(trained.colours, turn: trained.seenFromBehind ? 2.75 : 0.35).frame(
          maxHeight: .infinity)
      } else {
        ScrollView {
          VStack(alignment: .leading, spacing: 16) {
            ForEach(workout.entries.filter { !$0.done.isEmpty }, id: \.lift.id) { entry in
              HStack(spacing: 14) {
                ExercisePicture(entry.lift, 60)
                Text(entry.lift.name).fontWeight(.medium)
              }
            }
          }.frame(maxWidth: .infinity, alignment: .leading)
        }.scrollBounceBehavior(.basedOnSize)
      }
      if !size.isAccessibilitySize { facts }
      Button {
        // A second tap on the last set lands here.
        guard !store.isJustTraded else { return }
        // It is not asked again, also when the page is left without an answer.
        if workout.sets > 0, NearQuestion.asks(store.log.spot) {
          NearQuestion.close(store.log.spot)
        }
        close()
        store.end()
      } label: {
        Label("Done", systemImage: "checkmark").font(.sans(19, .headline, bold: true))
          .frame(maxWidth: .infinity).padding(.vertical, 6)
      }.mainButton(.glassProminent)
    }
    .padding(.horizontal, 20).padding(.bottom, 20)
    .onScene().background { SceneColour().ignoresSafeArea() }
    .navigationTitle(workout.name).navigationBarTitleDisplayMode(.inline)
    .toolbar {
      if workout.sets > 0 {
        ToolbarItem(placement: .primaryAction) { ShareButton(workout: workout) }
      }
    }
    .haptic(.success, trigger: workout.isOver, when: { $1 })
  }
  private func facts(_ trained: Workout) -> some View {
    let gains = workout.gains(after: store.log)
    return VStack(alignment: .leading, spacing: 20) {
      HStack(spacing: 20) {
        if !size.isAccessibilitySize { Stacked().frame(width: 104) }
        VStack(alignment: .leading, spacing: 10) {
          pillar("Training", trained.length)
          if let food { pillar("Food", food) }
          pillar("Recovery", rest(trained))
        }.frame(maxWidth: .infinity, alignment: .leading)
      }
      if !gains.isEmpty {
        VStack(alignment: .leading, spacing: 10) {
          Text("More than last time").font(.sans(15, .subheadline)).foregroundStyle(
            .primary.opacity(0.8))
          ForEach(gains.prefix(3), id: \.lift.id) { one in
            let row =
              size.isAccessibilitySize
              ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 12))
            row {
              if !size.isAccessibilitySize { ExercisePicture(one.lift, 36) }
              Text(one.lift.name).fontWeight(.medium).lineLimit(size.isAccessibilitySize ? nil : 1)
                .frame(maxWidth: .infinity, alignment: .leading)
              Text(one.gain.text(for: one.lift).whole).fontWeight(.medium).monospacedDigit()
                .fixedSize()
            }.accessibilityElement(children: .combine)
          }
          if gains.count > 3 {
            Text("And \(gains.count - 3) more").foregroundStyle(.primary.opacity(0.8))
          }
        }
      }
      if workout.sets > 0 { NearQuestion(spot: store.log.spot) }
    }
  }
  private func pillar(_ name: String, _ text: String) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(name).font(.sans(15, .subheadline)).foregroundStyle(.primary.opacity(0.8))
      Text(text).fontWeight(.medium).fixedSize(horizontal: false, vertical: true)
    }.accessibilityElement(children: .combine)
  }
  private var food: String? {
    guard Shown.nutrients.isOn, let left = kitchen.remaining(at: .now)?.protein else { return nil }
    let grams = Int(left.rounded())
    return grams > 0 ? "\(grams) g protein left today" : "Protein for today is eaten"
  }
  private func rest(_ trained: Workout) -> String {
    let hours = trained.hours(store.log)
    return hours == 0 ? "Muscles are rested" : "Muscles rested in about \(hours) h"
  }
}

struct Round: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.labelStyle(.iconOnly).font(.title2.weight(.medium)).frame(
      width: 60, height: 60
    )
    .contentShape(.circle).glassEffect(.regular.interactive(), in: .circle)
  }
}
/// The session while it is out of the way, where Music keeps its player.
struct Running: View {
  @Environment(Model.self) private var model
  private let store = Store.shared
  var body: some View {
    if let workout = store.active {
      Button {
        model.training = true
      } label: {
        HStack(spacing: 12) {
          Icon(.muscle(workout.isOver ? workout.groups[0] : workout.current.lift.group), size: 32)
          Text(workout.isOver ? workout.name : workout.current.lift.name).fontWeight(.medium)
            .lineLimit(1)
          Spacer()
          if let rest = store.rest {
            Text(timerInterval: rest.from...rest.until, countsDown: true).monospacedDigit()
              .multilineTextAlignment(.trailing).frame(width: 60).restEnds(rest.until)
          } else if workout.isOver {
            Text("Finished").foregroundStyle(.secondary)
          } else {
            Text("\(workout.current.working.count + 1) of \(workout.current.sets)")
              .foregroundStyle(.secondary)
          }
        }.padding(.horizontal, 18).contentShape(.rect)
      }.buttonStyle(.plain)
        // The bar does not grow, so what is in it is shown large when it is held.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge).accessibilityShowsLargeContentViewer()
    }
  }
}
