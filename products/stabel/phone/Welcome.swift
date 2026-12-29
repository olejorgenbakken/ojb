import SwiftUI

/// What the plan is made from, what the app is used for, and the first session it gives. All of it
/// is chosen already, so every page can be passed as it is, and changed later.
struct Welcome: View {
  /// Says whether the first session begins now.
  var close: (Bool) -> Void
  /// The areas are opened from the session, and are not on the way to it.
  private enum Step: Int, CaseIterable { case training, shown, session, areas }
  private let store = Store.shared
  @State private var choice = Store.shared.log.aim
  @State private var kind = Spot.gym.kind
  @State private var result: FirstSession.Result?
  @State private var path: [Step] = []
  @State private var isDeciding = false
  var body: some View {
    NavigationStack(path: $path) {
      Opening(next: { path.append(.training) }, skip: { close(false) })
        .navigationDestination(for: Step.self) { page($0) }
    }
    .sensoryFeedback(.selection, trigger: choice)
    .sensoryFeedback(.selection, trigger: kind)
    // The session on the last page follows what is changed there.
    .task(id: choice) {
      guard result != nil else { return }
      // Several taps in a row are one choice.
      try? await Task.sleep(for: .milliseconds(200))
      if !Task.isCancelled { await decide() }
    }
    .onAppear(perform: pretend)
  }
  @ViewBuilder private func page(_ step: Step) -> some View {
    if step == .areas {
      scroll { areas }.navigationTitle(title(step))
    } else {
      Group {
        switch step {
        case .training: scroll { training }
        case .shown: ShownList(isWelcome: true)
        default: FirstSession(result: $result, choice: $choice) { path.append(.areas) }
        }
      }
      .navigationTitle(title(step))
      .navigationSubtitle("\(step.rawValue + 1) of 3")
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          if step == .session {
            Button("Later") { finish(starts: false) }
          } else {
            Button("Skip") { close(false) }
          }
        }
      }
      .safeAreaBar(edge: .bottom) {
        Button {
          next(after: step)
        } label: {
          Label(
            step == .session ? "Start" : "Continue",
            systemImage: step == .session ? "play.fill" : "arrow.right"
          ).font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
        }.mainButton(.borderedProminent)
          .padding(.horizontal, 20).padding(.bottom, 8)
      }
    }
  }
  private func scroll(@ViewBuilder _ content: () -> some View) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24, content: content)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.vertical, 12)
    }.scrollBounceBehavior(.basedOnSize)
  }
  private func title(_ step: Step) -> String {
    switch step {
    case .training: "Training"
    case .shown: "Shown"
    case .session: "First session"
    case .areas: "Comes first"
    }
  }
  private func next(after step: Step) {
    if step == .session { return finish(starts: true) }
    guard step != .training else { return path.append(.shown) }
    guard !isDeciding else { return }
    isDeciding = true
    Task {
      await decide()
      isDeciding = false
      // Not when Back or something else was chosen meanwhile, since there is no session to show then.
      if path.last == .shown, result != nil { path.append(.session) }
    }
  }
  /// The first session as it would be, before anything is saved.
  private func decide() async {
    let library = Library.shared.byID
    let asked = choice
    let aim = await store.proposal(for: asked).aim
    // Something else was chosen meanwhile, and that is worked out by itself.
    guard choice == asked else { return }
    var log = store.log
    log.follow(aim, at: .now)
    if kind != log.spot.kind {
      let spot = Spot.usual(kind)
      log.save(spot, at: .now)
      log.choose(spot.id)
      let first = log.next(in: library, now: .now)
      log.agree(
        to: log.missing(from: first, in: library, now: .now), in: first.plan, at: .now)
    }
    withAnimation(result == nil ? nil : .default) {
      result = .init(aim: aim, workout: log.next(in: library, now: .now))
    }
  }
  private func finish(starts: Bool) {
    guard !isDeciding else { return }
    isDeciding = true
    Task {
      // What is accepted is the last choice, also when it is pressed at once.
      if let result, !result.aim.asks(choice) { await decide() }
      isDeciding = false
      if let result, !result.aim.asks(choice) { return }
      accept(starts: starts)
    }
  }
  private func accept(starts: Bool) {
    if let result {
      _ = store.optimize(to: result.aim)
      if kind != store.log.spot.kind {
        _ = store.added(.usual(kind))
        // What was shown is what is agreed to.
        store.agree(to: store.missing)
      }
    }
    close(starts)
  }

  @ViewBuilder private var training: some View {
    Head("flag.fill", "Goal")
    MuscleGrid(columns: 3) {
      ForEach(Goal.allCases, id: \.self) { goal in
        BigChoice(goal.symbol, goal.name, goal.promise, isOn: choice.goal == goal) {
          choice.goal = goal
        }
      }
    }
    Head("mappin.and.ellipse", "Place").padding(.top, 8)
    MuscleGrid(columns: 3) {
      ForEach(Spot.Kind.allCases.reversed(), id: \.self) { place in
        BigChoice(place.symbol, place.name, place.has, isOn: kind == place) { kind = place }
      }
    }
  }
  @ViewBuilder private var areas: some View {
    if Shown.body.isOn {
      Stage(Dictionary(uniqueKeysWithValues: choice.areas.map { ($0.rawValue, Color.brand) })) {
        muscle, _ in
        if let area = Area(rawValue: muscle) { toggle(area) }
      }.frame(height: 300)
    }
    MuscleGrid {
      ForEach(Area.allCases, id: \.self) { area in
        AreaChoice(area: area, isOn: choice.areas.contains(area)) { toggle(area) }
      }
    }
  }
  private func toggle(_ area: Area) { choice.focus = choice.areas.symmetricDifference([area]) }
  /// Opens a later page or presses a button on it, from what the app was started with.
  private func pretend() {
    #if DEBUG
      let start = UserDefaults.standard
      guard let step = start.string(forKey: "step").flatMap(Int.init), path.isEmpty else { return }
      if let goal = start.string(forKey: "goal").flatMap(Goal.init) { choice.goal = goal }
      if let place = start.string(forKey: "place").flatMap(Spot.Kind.init) { kind = place }
      Task {
        if step >= Step.session.rawValue { await decide() }
        switch start.string(forKey: "press") {
        case "start": finish(starts: true)
        case "later": finish(starts: false)
        case "skip": close(false)
        default: break
        }
        try? await Task.sleep(for: .seconds(1))
        withAnimation { path = Step.allCases.filter { $0.rawValue <= step } }
      }
    #endif
  }
}

/// What the app is for, in its own colour. It asks for nothing, so it is not counted with the rest.
private struct Opening: View {
  var next: () -> Void, skip: () -> Void
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 28) {
        Logo().aspectRatio(1, contentMode: .fit)
          .frame(maxWidth: size.isAccessibilitySize ? 96 : 220).accessibilityHidden(true)
        Text("Muscle is built between sessions, too")
          .font(.sans(34, .largeTitle, bold: true)).fixedSize(horizontal: false, vertical: true)
          .accessibilityAddTraits(.isHeader)
        VStack(alignment: .leading, spacing: 14) {
          line("Training", "gives the signal.")
          line("Food", "gives the energy and the building blocks.")
          line("Recovery", "makes room for adaptation.")
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 24).padding(.top, 8)
      .padding(.bottom, 24)
    }
    .scrollBounceBehavior(.basedOnSize)
    .foregroundStyle(Color.onBrand)
    .background { Color.brand.ignoresSafeArea() }
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) { Button("Skip", action: skip).tint(.onBrand) }
        .sharedBackgroundVisibility(.hidden)
    }
    .safeAreaBar(edge: .bottom) {
      Button(action: next) {
        Label("Continue", systemImage: "arrow.right")
          .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
      }.buttonStyle(.borderedProminent).tint(.onBrand).foregroundStyle(Color.brand)
        .padding(.horizontal, 20).padding(.bottom, 8)
    }
    // The colours of the icon, also when the rest is dark.
    .toolbarColorScheme(.light, for: .navigationBar).environment(\.colorScheme, .light)
  }
  private func line(_ name: String, _ does: String) -> some View {
    Text("\(Text(name).fontWeight(.semibold)) \(does)").font(.sans(20, .title3))
      .fixedSize(horizontal: false, vertical: true)
  }
}

/// The session, and what can be changed about it. It follows the result by itself, since a page in
/// the stack is not redrawn for what only it reads.
private struct FirstSession: View {
  struct Result {
    var aim: Aim
    var workout: Workout?
  }
  @Binding var result: Result?
  @Binding var choice: Aim
  var openAreas: () -> Void
  var body: some View {
    let minutes = choice.minutes ?? Fit.usual
    let days = choice.days ?? Program.usual
    let first = Area.allCases.filter(choice.areas.contains).map(\.name)
    List {
      Section {
        if let workout = result?.workout {
          VStack(alignment: .leading, spacing: 6) {
            Text(workout.name).font(.sans(28, .title, bold: true))
            Label("\(workout.minutes) min", systemImage: "timer").labelIconToTitleSpacing(6)
              .foregroundStyle(.secondary).contentTransition(.numericText())
          }
        }
        Stepper(
          value: Binding {
            days
          } set: {
            choice.days = $0
          }, in: Program.counts
        ) {
          row("Sessions a week", "\(days)").monospacedDigit()
        }
        Stepper(
          value: Binding {
            minutes
          } set: {
            choice.minutes = $0
          }, in: Fit.lengths, step: 5
        ) {
          row("Longest session", "\(minutes) min").monospacedDigit()
        }
        Button(action: openAreas) {
          HStack {
            row(
              "Comes first",
              first.isEmpty || first.count == Area.allCases.count
                ? "All the same" : first.formatted(.list(type: .and)))
            Spacer()
            Sign("chevron.right")
          }.contentShape(.rect)
        }.foregroundStyle(.primary)
      }
      if let workout = result?.workout {
        Section {
          ForEach(workout.entries, id: \.lift.id) { entry in
            HStack(spacing: 14) {
              ExercisePicture(entry.lift, 64)
              VStack(alignment: .leading, spacing: 2) {
                Text(entry.lift.name).fontWeight(.medium)
                Text("\(entry.sets) sets").foregroundStyle(.secondary)
              }
            }.accessibilityElement(children: .combine)
          }
        } footer: {
          Text(Study.basis).foregroundStyle(.secondary)
        }.listRowSeparator(.hidden)
      }
    }.listSectionSpacing(22)
  }
  private func row(_ name: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 1) {
      Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      Text(value).fontWeight(.medium)
    }
  }
}
extension Spot.Kind {
  /// The most of what a usual one has.
  fileprivate var has: String {
    switch self {
    case .home: "Dumbbells and bands"
    case .hotel: "Dumbbells and a bench"
    case .gym: "Everything"
    }
  }
}
