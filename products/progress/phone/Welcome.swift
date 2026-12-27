import SwiftUI

/// What the plan is made from, one choice on each page, and the first session it gives. All of it
/// is chosen already, so every page can be passed as it is, and changed later on the goal page.
struct Welcome: View {
  /// Says whether the first session begins now.
  var close: (Bool) -> Void
  private enum Step: Int, CaseIterable { case goal, first, length, session }
  private let store = Store.shared
  @State private var choice = Store.shared.log.aim
  @State private var result: FirstSession.Result?
  @State private var path: [Step] = []
  var body: some View {
    NavigationStack(path: $path) {
      page(.goal).navigationDestination(for: Step.self) { page($0) }
    }
    .sensoryFeedback(.selection, trigger: choice)
    .onAppear(perform: pretend)
  }
  private func page(_ step: Step) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        switch step {
        case .goal: goals
        case .first: areas
        case .length: length
        case .session: FirstSession(result: $result)
        }
      }.frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.vertical, 12)
    }
    .scrollBounceBehavior(.basedOnSize)
    .navigationTitle(title(step))
    .navigationSubtitle("\(step.rawValue + 1) of \(Step.allCases.count)")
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
      }.buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
        .padding(.horizontal, 20).padding(.bottom, 8)
    }
  }
  private func title(_ step: Step) -> String {
    switch step {
    case .goal: "Goal"
    case .first: "Comes first"
    case .length: "Session time"
    case .session: "First session"
    }
  }
  private func next(after step: Step) {
    guard let next = Step(rawValue: step.rawValue + 1) else { return finish(starts: true) }
    if next == .session { decide() }
    path.append(next)
  }
  /// The first session as it would be, before anything is saved.
  private func decide() {
    let aim = store.fitted(choice)
    var log = store.log
    log.follow(aim, at: .now)
    result = .init(aim: aim, workout: log.next(in: Library.shared.byID, now: .now))
  }
  private func finish(starts: Bool) {
    if let result { _ = store.optimize(to: result.aim) }
    close(starts)
  }

  private var goals: some View {
    ForEach(Goal.allCases, id: \.self) { goal in
      let isOn = choice.goal == goal
      Button {
        withAnimation { choice.goal = goal }
      } label: {
        HStack(spacing: 16) {
          Icon(.symbol(goal.symbol, .go), size: 72).padding(4).overlay {
            if isOn { Circle().stroke(.primary, lineWidth: 3) }
          }
          VStack(alignment: .leading, spacing: 2) {
            Text(goal.name).font(.sans(22, .title2, bold: true))
            Text(goal.promise).foregroundStyle(.secondary)
          }
          Spacer(minLength: 0)
          if isOn { Image(systemName: "checkmark").fontWeight(.semibold) }
        }.contentShape(.rect)
      }.buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
    }
  }
  @ViewBuilder private var areas: some View {
    Stage(Dictionary(uniqueKeysWithValues: choice.areas.map { ($0.rawValue, Color.go) })) {
      muscle, _ in
      if let area = Area(rawValue: muscle) { toggle(area) }
    }.frame(height: 300)
    MuscleGrid {
      ForEach(Area.allCases, id: \.self) { area in
        AreaChoice(area: area, isOn: choice.areas.contains(area)) { toggle(area) }
      }
    }
  }
  private func toggle(_ area: Area) { choice.focus = choice.areas.symmetricDifference([area]) }
  private var length: some View {
    let minutes = choice.minutes ?? Fit.usual
    let binding = Binding {
      minutes
    } set: {
      choice.minutes = $0
    }
    return VStack(spacing: 24) {
      Text("At most").foregroundStyle(.secondary).accessibilityHidden(true)
      HStack(alignment: .firstTextBaseline, spacing: 6) {
        Text("\(minutes)").font(.sans(88, .largeTitle, bold: true)).monospacedDigit()
          .contentTransition(.numericText())
        Text("min").foregroundStyle(.secondary)
      }.accessibilityHidden(true)
      Stepper("Longest session", value: binding.animation(), in: Fit.lengths, step: 5)
        .labelsHidden().controlSize(.large).accessibilityValue("\(minutes) minutes")
    }.frame(maxWidth: .infinity).padding(.top, 60)
  }
  /// Opens a later page or presses a button on it, from what the app was started with.
  private func pretend() {
    #if DEBUG
      let start = UserDefaults.standard
      let step = start.integer(forKey: "step")
      guard step > 0, path.isEmpty else { return }
      if let goal = start.string(forKey: "goal").flatMap(Goal.init) { choice.goal = goal }
      if step == Step.session.rawValue { decide() }
      path = Step.allCases.filter { $0 != .goal && $0.rawValue <= step }
      switch start.string(forKey: "press") {
      case "start": finish(starts: true)
      case "later": finish(starts: false)
      case "skip": close(false)
      default: break
      }
    #endif
  }
}

/// Follows the result by itself, since a page in the stack is not redrawn for what only it reads.
private struct FirstSession: View {
  struct Result {
    var aim: Aim
    var workout: Workout?
  }
  @Binding var result: Result?
  var body: some View {
    if let workout = result?.workout {
      VStack(alignment: .leading, spacing: 6) {
        Text(workout.name).font(.sans(28, .title, bold: true))
        Label("\(workout.minutes) min", systemImage: "timer").labelIconToTitleSpacing(6)
          .foregroundStyle(.secondary)
      }
      VStack(alignment: .leading, spacing: 14) {
        ForEach(workout.entries, id: \.lift.id) { entry in
          HStack(spacing: 14) {
            ExercisePicture(entry.lift, 64)
            VStack(alignment: .leading, spacing: 2) {
              Text(entry.lift.name).fontWeight(.medium)
              Text("\(entry.sets) sets").foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        }
      }
    }
  }
}
