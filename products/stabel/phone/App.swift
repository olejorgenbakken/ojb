import AppIntents
import SwiftUI

/// The goal and the week, then the session with the body, and the food of today. Search finds exercises
/// and food.
enum Page: String {
  case plan, training, food, search
  /// The tab a sketch is started at.
  static var first: Page {
    if ProcessInfo.processInfo.arguments.contains("-pain") { return .training }
    let name = UserDefaults.standard.string(forKey: "tab")
    return name == "recovery" ? .training : name.flatMap(Page.init) ?? .plan
  }
}

@main struct StabelApp: App {
  @Environment(\.scenePhase) private var phase
  @Environment(\.timeZone) private var timeZone
  @State private var model = Model.shared
  @State private var tab = Page.first
  /// Counts the taps on Search while it is open, since each of them opens the field.
  @State private var searchTaps = 0
  /// The welcome is shown once, also when it is skipped.
  @AppStorage("welcomed") private var welcomed = false
  @State private var welcoming = false
  @State private var starts = false
  @State private var opensSession = false
  @State private var needsSession = false
  @State private var showsShortcutProblem = false
  @State private var addsFood = false
  @State private var waitsForFood = false
  init() {
    _ = Surfaces.shared
    _ = Store.shared
    Shown.connect()
    Task { await TipPage.finish() }
  }

  /// The place that is near is chosen, when there is one that wants to be.
  private func arrive() async {
    guard Store.shared.log.spots.contains(where: { $0.point != nil }),
      let point = try? await Here.find()
    else { return }
    withAnimation { Store.shared.arrive(at: point) }
  }
  private func openFood() {
    guard Shown.food.isOn else {
      waitsForFood = false
      return
    }
    guard !welcoming, !needsSession, !showsShortcutProblem else {
      waitsForFood = true
      return
    }
    if model.training {
      waitsForFood = true
      model.training = false
      return
    }
    waitsForFood = false
    tab = .food
    addsFood = true
  }
  /// What a widget shows. A session that is going on is put away for food or recovery, and goes on.
  private func open(_ link: WidgetLink) {
    guard !welcoming, !needsSession, !showsShortcutProblem else { return }
    if link == .session, Store.shared.active != nil {
      model.training = true
      return
    }
    model.training = false
    switch link {
    // The session is on top of Training, and the body under it says what is rested.
    case .session, .training, .recovery:
      model.trainingPath = NavigationPath()
      tab = .training
    case .food: tab = Shown.food.isOn ? .food : .plan
    }
  }
  @ViewBuilder private var tabs: some View {
    // A tap on the tab that is open sets it once more.
    let choice = Binding {
      tab
    } set: { new in
      if new == .search, tab == .search { searchTaps += 1 }
      tab = new
    }
    TabView(selection: choice) {
      Tab("Plan", systemImage: "target", value: .plan) { PlanPage() }
      Tab("Training", systemImage: "dumbbell", value: .training) { TrainingTab() }
      if Shown.food.isOn {
        Tab("Food", systemImage: "fork.knife", value: .food) {
          NavigationStack { Food().opensPlaces() }
        }
      }
      Tab(value: .search, role: .search) { SearchPage(taps: searchTaps) }
    }
  }
  var body: some Scene {
    WindowGroup {
      @Bindable var model = model
      Group {
        if drawing.hasPrefix("671") { WideSketch() } else { tabs }
      }
        // What is turned off, here or on the watch, takes its page with it.
        .onChange(of: Shown.off, initial: true) {
          if tab == .food, !Shown.food.isOn { tab = .plan }
          if !Shown.food.isOn {
            addsFood = false
            waitsForFood = false
          }
        }
        .onChange(of: model.welcomes) {
          guard model.welcomes else { return }
          model.welcomes = false
          model.trainingPath = NavigationPath()
          welcoming = true
        }
        .onChange(of: model.page) {
          guard let page = model.page else { return }
          tab = page
          model.page = nil
        }
        .onOpenURL { url in
          guard let link = WidgetLink(url) else { return }
          Task {
            await Store.shared.whenRead()
            open(link)
          }
        }
        .onChange(of: model.foodShortcut, initial: true) {
          guard model.foodShortcut else { return }
          model.foodShortcut = false
          openFood()
        }
        .onChange(of: model.shortcut, initial: true) {
          guard model.shortcut > 0 else { return }
          tab = .training
          if model.shortcutNeedsWelcome {
            welcoming = true
          } else if welcoming && model.training {
            model.training = false
            starts = false
            opensSession = true
            welcoming = false
          }
          needsSession = model.shortcutNeedsSession
          if model.shortcutProblem != nil {
            opensSession = false
            if welcoming {
              starts = false
              welcoming = false
            } else {
              showsShortcutProblem = true
            }
          } else {
            showsShortcutProblem = false
          }
        }
        .onChange(of: showsShortcutProblem) {
          if !showsShortcutProblem {
            model.shortcutProblem = nil
            if waitsForFood { openFood() }
          }
        }
        .onChange(of: needsSession) {
          if !needsSession, waitsForFood { openFood() }
        }
        .alert("No session available", isPresented: $needsSession) {
          Button("Open Training") { tab = .training }
          Button("Cancel", role: .cancel) {}
        } message: {
          Text("Open Training to set up a session.")
        }
        .alert(
          "Training unavailable", isPresented: $showsShortcutProblem,
          presenting: model.shortcutProblem
        ) { _ in
          Button("Open Training") { tab = .training }
        } message: { problem in
          Text(problem)
        }
        .sheet(isPresented: $addsFood) { AddFood(confirmBeforeLogging: true) }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: Store.shared.active != nil) {
          Running().environment(model)
        }
        .fullScreenCover(
          isPresented: $model.training,
          onDismiss: {
            if waitsForFood { openFood() }
          }
        ) {
          Session().environment(model).font(.sans(17)).tint(.brandText)
        }
        .fullScreenCover(isPresented: $welcoming) {
          // One cover has to be gone before the next can open.
          if model.shortcutProblem != nil {
            showsShortcutProblem = true
            return
          }
          if opensSession {
            opensSession = false
            if Store.shared.active != nil {
              model.training = true
            } else {
              needsSession = true
            }
            return
          }
          guard starts else {
            if waitsForFood { openFood() }
            return
          }
          starts = false
          Store.shared.start()
          if Store.shared.active != nil { model.training = true }
        } content: {
          Welcome {
            starts = $0
            welcomed = true
            welcoming = false
          }.font(.sans(17)).tint(.brandText)
        }
        .environment(model).font(.sans(17)).tint(.brandText)
        .task(id: Surfaces.Input.current) {
          Surfaces.shared.update(.current)
        }
        .task {
          await Store.shared.whenRead()
          await Store.shared.open()
          // What the next session starts with is known when the library is read.
          Surfaces.shared.update(.current)
          // The body no longer knows where the office is, so neither does the phone.
          for old in ["office", "dressesForWeather"] {
            UserDefaults.standard.removeObject(forKey: old)
          }
          Task { await arrive() }
          if ProcessInfo.processInfo.arguments.contains("-session") {
            Store.shared.start()
            if Store.shared.active != nil { model.training = true }
          } else if Store.shared.log.isNew, !welcomed, Store.shared.active == nil, !addsFood,
            UserDefaults.standard.string(forKey: "tab") == nil
          {
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) { welcoming = true }
          }
          await Kitchen.shared.open()
          Kitchen.shared.review(Store.shared.log)
        }
        .onChange(of: Kitchen.shared.left) { _, left in
          if let left { Pair.shared.send(left, as: "food") }
        }
        .onChange(of: Store.shared.log.workouts.count) {
          if Kitchen.shared.isOpen { Kitchen.shared.review(Store.shared.log) }
        }
        .onChange(of: Shown.off.subtracting([.repsLeft, .counting, .haptics])) {
          guard Kitchen.shared.isOpen else { return }
          Task {
            await Kitchen.shared.refresh()
            Kitchen.shared.review(Store.shared.log)
          }
        }
        .onChange(of: phase) {
          guard phase == .active else { return }
          Store.shared.read()
          Pair.shared.retryTraining()
          Surfaces.shared.update(.current)
          Task { await arrive() }
          guard Kitchen.shared.isOpen else { return }
          Task {
            await Kitchen.shared.refresh()
            Kitchen.shared.review(Store.shared.log)
          }
        }
        .onChange(of: timeZone) { Surfaces.shared.update(.current) }
        .onReceive(
          NotificationCenter.default.publisher(
            for: UIApplication.significantTimeChangeNotification)
        ) { _ in
          Surfaces.shared.update(.current)
        }
        .task {
          guard let end = UserDefaults.standard.string(forKey: "end"), end != "NO" else { return }
          let part = Double(end) ?? 1
          try? await Task.sleep(for: .seconds(2))
          @MainActor func lists(_ view: UIView) -> [UICollectionView] {
            ((view as? UICollectionView).map { [$0] } ?? []) + view.subviews.flatMap(lists)
          }
          for _ in 0..<8 {
            for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
              for list in scene.windows.flatMap(lists)
              where list.contentSize.height > list.bounds.height {
                let top = -list.adjustedContentInset.top
                let bottom =
                  list.contentSize.height - list.bounds.height + list.adjustedContentInset.bottom
                list.setContentOffset(
                  .init(x: 0, y: top + (bottom - top) * part), animated: false)
              }
            }
            try? await Task.sleep(for: .seconds(0.4))
          }
        }
    }
  }
}

private struct WideSketch: View {
  private let store = Store.shared
  var body: some View {
    NavigationSplitView(columnVisibility:.constant(.all)) {
      List {
        Label("Plan",systemImage:"target")
        Label("Training",systemImage:"dumbbell")
        Label("Food",systemImage:"fork.knife")
        Section("Sessions") {
          ForEach(store.sessions) { session in
            LabeledContent(session.name,value:"\(session.minutes) min")
          }
        }
      }.navigationTitle("Stabel")
    } detail: {
      if drawing == "671A" {
        ScrollView {
          VStack(alignment:.leading,spacing:24) {
            WeekDays { _ in }
            HStack(alignment:.top,spacing:16) {
              ForEach(Array(store.sessions.prefix(3))) { session in
                VStack(alignment:.leading,spacing:16) {
                  Text(session.name).font(.title2.weight(.semibold))
                  ForEach(session.entries.indices,id:\.self) { i in
                    let entry = session.entries[i]
                    HStack {
                      ExercisePicture(entry.lift,46)
                      VStack(alignment:.leading) {
                        Text(entry.lift.name).fontWeight(.medium)
                        Text("\(entry.sets) sets").foregroundStyle(.secondary)
                      }
                    }
                  }
                  Button("Move a set",systemImage:"arrow.left.arrow.right") {}
                }.padding().frame(maxWidth:.infinity,alignment:.leading)
                  .background(Color(.secondarySystemGroupedBackground),in:.rect(cornerRadius:24))
              }
            }
          }.padding(24)
        }.background(Color(.systemGroupedBackground)).navigationTitle("The week")
      } else if let workout = store.workout, let first = workout.entries.first {
        HStack(spacing:0) {
          first.lift.stage(kg:first.start.kg)
          List {
            Section {
              ForEach(0..<first.sets,id:\.self) { index in
                LabeledContent("Set \(index+1)",value:first.lift.text(kg:first.start.kg,reps:first.start.reps))
              }
              Button { } label: { Text("Log set").frame(maxWidth:.infinity,minHeight:44) }.mainButton(.borderedProminent)
            } header: { Head("dumbbell",first.lift.name) }
            Section("Next") {
              ForEach(Array(workout.entries.dropFirst()),id:\.lift.id) { entry in
                HStack { ExercisePicture(entry.lift,52); Text(entry.lift.name) }
              }
            }
          }.frame(width:350)
        }.navigationTitle(workout.name)
      }
    }.navigationSplitViewStyle(.balanced)
    .task {
      try? await Task.sleep(for:.seconds(2))
      let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
      scene?.requestGeometryUpdate(.iOS(interfaceOrientations:.landscape))
    }
  }
}

struct SearchFood: AppIntent {
  static let title: LocalizedStringResource = "Add Food"
  static let supportedModes: IntentModes = .foreground(.immediate)

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    guard Shown.food.isOn else { return .result(dialog: "Food is turned off in Stabel.") }
    Model.shared.foodShortcut = true
    return .result(dialog: "Opening food search.")
  }
}

struct StartToday: AppIntent {
  static let title: LocalizedStringResource = "Start Session"
  static let supportedModes: IntentModes = .foreground(.immediate)

  @MainActor
  func perform() async throws -> IntentResultContainer<Never, Never, Never, IntentDialog> {
    let store = Store.shared
    // A forgotten session is ended when it is read with the library, so a new one can start.
    await Library.shared.load()
    store.read()
    let model = Model.shared
    model.shortcutProblem = store.storageProblem
    guard model.shortcutProblem == nil else {
      model.shortcutNeedsWelcome = false
      model.shortcutNeedsSession = false
      model.shortcut += 1
      return .result(dialog: "Open Stabel to review the training error.")
    }
    model.shortcutNeedsWelcome =
      store.active == nil && store.log.isNew
      && !UserDefaults.standard.bool(forKey: "welcomed")
      && UserDefaults.standard.string(forKey: "tab") == nil
    model.shortcutNeedsSession = false

    if model.shortcutNeedsWelcome {
      model.shortcut += 1
      return .result(dialog: "Set up your first session in Stabel.")
    }
    if store.active == nil {
      switch store.step() {
      case .failed(let reason):
        model.shortcutProblem = reason
        model.shortcut += 1
        return .result(dialog: "The session could not be saved. Open Stabel to review the error.")
      case .ignored:
        model.shortcutProblem = Store.Step.ignored.spoken
        model.shortcut += 1
        return .result(dialog: "Action ignored. Wait before trying again.")
      default:
        break
      }
    }
    guard store.active != nil else {
      model.shortcutNeedsSession = true
      model.shortcut += 1
      return .result(dialog: "No session is available. Open Training to set one up.")
    }
    model.training = true
    model.shortcut += 1
    return .result(dialog: "Opening your session.")
  }
}

struct NextWorkoutAction: LiveActivityIntent {
  static let title: LocalizedStringResource = "Next Set or Skip Rest"
  static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let did = try await press()
    return .result(dialog: IntentDialog(stringLiteral: did.spoken))
  }
}

extension LiveActivityIntent {
  /// Does what comes next in the session, or only what the button said. That is not done when the set
  /// was logged or the rest ended in the meantime, and the button is then drawn again.
  @MainActor
  func press(_ wish: Wish? = nil) async throws -> Store.Step {
    let store = Store.shared
    store.read()
    if let problem = store.storageProblem { try await openApp(problem) }
    await store.open()
    try Task.checkCancellation()
    if let problem = store.storageProblem { try await openApp(problem) }

    func isAllowed() -> Bool { wish.map { store.active?.allows($0, at: .now) == true } ?? true }
    guard isAllowed() else {
      await Surfaces.shared.updateAndWait(.forLog(store.log))
      return .ignored
    }
    let pressed: Pressed<Store.Step> = await store.press(wish)
    let result: Store.Step
    switch pressed {
    case .there(let did):
      result = did
      if did.wasSaved, let problem = store.storageProblem {
        try await openApp(
          "The watch completed the action, but the phone could not save it. \(problem)")
      }
    case .here:
      if let problem = store.storageProblem { try await openApp(problem) }
      try Task.checkCancellation()
      result = isAllowed() ? store.step() : .ignored
    case .silent:
      try await openApp("The watch cannot be confirmed. Open Stabel before logging a set.")
    case .away:
      try await openApp("The watch is training but cannot be reached. Open Stabel to continue.")
    case .unsure:
      try await openApp("The watch may have completed the action. Open Stabel before trying again.")
    }

    switch result {
    case .nothingToStart:
      try await openApp(result.spoken, setup: true)
    case .failed:
      try await openApp(result.spoken)
    default:
      if wish != nil, result == .logged { store.noteLoggedOutside() }
      if result.wasSaved || wish != nil {
        await Surfaces.shared.updateAndWait(.forLog(store.log))
      }
      return result
    }
  }

  @MainActor
  private func openApp(_ message: String, setup: Bool = false) async throws -> Never {
    let model = Model.shared
    let welcome =
      setup && Store.shared.log.isNew && !UserDefaults.standard.bool(forKey: "welcomed")
      && UserDefaults.standard.string(forKey: "tab") == nil
    model.shortcutNeedsWelcome = welcome
    model.shortcutNeedsSession = setup && !welcome
    model.shortcutProblem = setup ? nil : message
    model.shortcut += 1
    if systemContext.currentMode == .background && systemContext.currentMode.canContinueInForeground
    {
      try await continueInForeground(IntentDialog(stringLiteral: message), alwaysConfirm: false)
    }
    throw WorkoutActionError(message: message)
  }
}

private struct WorkoutActionError: LocalizedError {
  var message: String
  var errorDescription: String? { message }
}

struct StabelShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: StartToday(),
      phrases: [
        "Start my workout with \(.applicationName)", "Start my session with \(.applicationName)",
      ],
      shortTitle: "Start Session",
      systemImageName: "figure.strengthtraining.traditional"
    )
    AppShortcut(
      intent: NextWorkoutAction(),
      phrases: ["Next workout action with \(.applicationName)"],
      shortTitle: "Next Set or Skip Rest",
      systemImageName: "figure.strengthtraining.traditional"
    )
    AppShortcut(
      intent: SearchFood(),
      phrases: ["Add food with \(.applicationName)"],
      shortTitle: "Add Food",
      systemImageName: "fork.knife"
    )
  }
}
