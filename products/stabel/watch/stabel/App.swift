import SwiftUI
import WatchKit

/// Training on the watch, and what is left to eat today.
@main struct TrainingWatch: App {
  init() {
    let store = Store.shared
    store.answerPresses {
      let result = store.step()
      if result == .started || result == .finished {
        Task { await Awake.shared.follow() }
      }
      return result
    }
    Pair.shared.open()
  }

  @WKApplicationDelegateAdaptor private var recovery: Recovery
  @State private var training = false
  @State private var placing = false
  @State private var wantsRecovery = false
  @State private var page = UserDefaults.standard.integer(forKey: "top")
  /// What the phone sent last.
  @State private var food: FoodLeft?
  /// Set again each time the app is looked at, so yesterday is never shown as today.
  @State private var now = Date.now
  @Environment(\.scenePhase) private var phase
  var body: some Scene {
    WindowGroup {
      NavigationStack {
        TabView(selection: $page) {
          Ready {
            training = true
          } place: {
            placing = true
          }.tag(0)
          if let question = Store.shared.question { Question(change: question).tag(2) }
          Muscles().tag(1)
          if Shown.food.isOn, let left = food?.seen(at: now) { Food(left: left).tag(5) }
        }.tabViewStyle(.verticalPage)
          .defaultScrollAnchor(.top)
          .navigationDestination(isPresented: $training) { SessionPage { training = false } }
          .navigationDestination(isPresented: $placing) { Places() }
      }.tint(.brandText)
        .task {
          Pair.shared.hear("food") { (left: FoodLeft) in food = left }
          Shown.connect()
          #if DEBUG
            if UserDefaults.standard.bool(forKey: "example") {
              food = FoodLeft(.example(until: .now), at: .now, calories: true, nutrients: true)
            }
          #endif
          await Store.shared.whenRead()
          await Store.shared.open()
          Store.shared.publishRecovery()
          // A session that is going on is what the app is opened for.
          if !wantsRecovery {
            training =
              Store.shared.active != nil || UserDefaults.standard.string(forKey: "show") == "session"
            if training {
              Store.shared.start()
              training = Store.shared.active != nil
            }
          }
          await Awake.shared.follow()
        }
        // From the watch face. A tap there may be a mistake, so it does not start anything.
        .onOpenURL { url in
          placing = false
          if url.host == "recovery" {
            wantsRecovery = true
            training = false
            page = 1
          } else {
            wantsRecovery = false
            page = 0
          }
        }
        .onChange(of: phase) {
          guard phase == .active else { return }
          now = .now
          Store.shared.read()
          Pair.shared.retryTraining()
          Task { await Awake.shared.follow() }
        }
        .onChange(of: Store.shared.nextSet, initial: true) { previous, next in
          if let next { Pair.shared.send(next, as: "set") }
          if previous?.set != next?.set || previous?.kg != next?.kg || previous?.reps != next?.reps {
            Store.shared.publishTraining()
          }
        }
        .onChange(of: Store.shared.active?.id) {
          placing = false
          training = !wantsRecovery && Store.shared.active != nil
          Task { await Awake.shared.follow() }
        }
    }
    .backgroundTask(.watchConnectivity) {
      await Pair.shared.settleTraining()
    }
  }
}
struct Ready: View {
  var start: () -> Void, place: () -> Void
  @Environment(\.dynamicTypeSize) private var textSize
  @State private var missing: [(from: Exercise, to: Exercise?)] = []
  private let store = Store.shared
  var body: some View {
    let workout = store.workout
    ScrollView {
      if let problem = store.storageProblem {
        Text(problem).font(.footnote).frame(maxWidth: .infinity, alignment: .leading)
          .padding(.horizontal, 8)
      }
      HStack(spacing: 4) {
        if let workout {
          VStack(alignment: .leading, spacing: 6) {
            Text(workout.name).font(.title3.weight(.semibold)).fixedSize(
              horizontal: false, vertical: true)
            Label("\(workout.minutes) min", systemImage: "timer").labelIconToTitleSpacing(4)
              .foregroundStyle(.secondary).fixedSize()
            if workout.isEasy {
              Label("Easy", systemImage: "leaf.fill").labelIconToTitleSpacing(4)
                .foregroundStyle(.secondary)
            }
            if store.log.isAfterPain(workout, at: .now) {
              Text("Lighter after pain").font(.footnote).foregroundStyle(.secondary)
            }
          }.layoutPriority(1)
          Spacer(minLength: 0)
          // Large text needs the whole width.
          if textSize.isAccessibilitySize {
            EmptyView()
          } else if workout.plan == 0, Shown.body.isOn {
            Image(uiImage: Picture.named("ready")).resizable().scaledToFit()
              .frame(minWidth: 84, maxWidth: 100)
              .mask {
                LinearGradient(
                  stops: [.init(color: .black, location: 0.65), .init(color: .clear, location: 1)],
                  startPoint: .top, endPoint: .bottom)
              }
              .accessibilityHidden(true)
          } else {
            VStack(spacing: 4) {
              ForEach(workout.groups.prefix(2), id: \.self) { Icon(.muscle($0), size: 54) }
            }.accessibilityHidden(true)
          }
        }
      }
      .padding(.horizontal, 8)
      #if OWN
        PainFollowUp()
      #endif
      // Pain can end the session, and what was told is then taken back here.
      PainUndo {}
    }.scrollBounceBehavior(.basedOnSize)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("Place, \(store.log.spot.kind.name)", systemImage: store.log.spot.kind.symbol) {
            place()
          }.labelStyle(.iconOnly)
            // Without its own tint the symbol and what is behind it are the same yellow.
            .tint(.gray).foregroundStyle(.white)
        }
        ToolbarItemGroup(placement: .bottomBar) {
          // Everything is rested before the first session, so the goal it was made for is shown.
          if store.log.isNew {
            Label(store.log.aim.goal.name, systemImage: "target").labelIconToTitleSpacing(5)
              .font(.body.weight(.semibold)).fixedSize()
              .accessibilityLabel("Goal, \(store.log.aim.goal.name)")
          } else {
            let hours = workout?.hours(store.log) ?? 0
            HStack(spacing: 5) {
              Icon(
                .muscle(workout?.leastRested(store.log)?.name ?? "Chest"),
                // It grows with the text, and would squeeze the button.
                size: textSize.isAccessibilitySize ? 22 : 34,
                status: .muscle(hours == 0 ? .ready : .resting))
              Text(hours == 0 ? "Ready" : "\(hours) h")
                .font(.body.weight(.semibold)).fixedSize()
            }.accessibilityElement(children: .ignore)
              .accessibilityLabel(
                hours == 0
                  ? "The muscles are rested"
                  : "The muscles are rested in \(hours) \(hours == 1 ? "hour" : "hours")")
          }
          Spacer()
          Button("Start", systemImage: "play.fill") {
            missing = store.missing
            if missing.isEmpty {
              begin()
            }
          }.labelStyle(.iconOnly)
            .controlSize(.large).mainButton(.borderedProminent)
            .handGestureShortcut(.primaryAction)
            .disabled(workout?.entries.isEmpty ?? true)
        }
      }
      .navigationTitle("Today")
      .confirmationDialog(
        store.question(about: missing.count),
        isPresented: Binding {
          !missing.isEmpty
        } set: {
          if !$0 { missing = [] }
        },
        titleVisibility: .visible
      ) {
        let swaps = missing
        Button("Swap and start") {
          store.agree(to: swaps)
          begin()
        }
        Button("Start without swapping") {
          begin()
        }
      }
  }
  /// A tap right after the other device ended a session starts nothing, and opens nothing.
  private func begin() {
    store.start()
    if store.active != nil { start() }
  }
}
/// Where it is done. The places are the same as on the phone, and what each has is chosen there.
struct Places: View {
  @Environment(\.dynamicTypeSize) private var textSize
  private let store = Store.shared
  var body: some View {
    let missing = store.missing
    // The places there are, by name, and then the kinds there is no place of.
    let choices = store.log.choices
    let new = Spot.Kind.allCases.filter { kind in !choices.contains { $0.kind == kind } }
    ScrollView {
      VStack(spacing: 8) {
        LazyVGrid(
          columns: Array(
            repeating: GridItem(spacing: 4), count: textSize.isAccessibilitySize ? 1 : 3),
          alignment: .leading, spacing: 4
        ) {
          ForEach(choices) { spot in
            button(spot.kind, spot.name, isOn: spot.id == store.log.spot.id) { store.choose(spot) }
          }
          ForEach(new, id: \.self) { kind in
            button(kind, kind.name, isOn: false) { _ = store.added(.usual(kind)) }
          }
        }
        ForEach(missing, id: \.from.id) { swap in
          let name =
            swap.to == nil
            ? "\(swap.from.name), left out" : store.name(of: swap, among: missing)
          HStack(spacing: 6) {
            if let to = swap.to, Lift(to).hasStage {
              ExercisePicture(Lift(to), 40).accessibilityHidden(true)
            }
            Label(name, systemImage: "arrow.turn.down.right").font(.footnote)
              .labelIconToTitleSpacing(6)
          }.frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(swap.to == nil ? name : "\(name) instead of \(swap.from.name)")
        }
        if !missing.isEmpty {
          Button("Swap \(missing.count)") { withAnimation { store.agree(to: missing) } }
            .mainButton(.borderedProminent)
            .accessibilityLabel(
              "Swap \(missing.count) \(missing.count == 1 ? "exercise" : "exercises")")
        }
      }
    }
    .navigationTitle("Place")
  }
  private func button(
    _ kind: Spot.Kind, _ name: String, isOn: Bool, choose: @escaping () -> Void
  ) -> some View {
    let place =
      textSize.isAccessibilitySize
      ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 2))
    return Button {
      withAnimation { choose() }
    } label: {
      place {
        Icon(.symbol(kind.symbol, .brand), size: 46, solid: isOn)
        Text(name).font(.caption2).lineLimit(2).multilineTextAlignment(.center)
          .foregroundStyle(isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
      }.frame(maxWidth: .infinity, alignment: textSize.isAccessibilitySize ? .leading : .center)
        .contentShape(.rect)
    }.buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
  }
}
/// A swap the app thinks will help. Nothing happens until it is answered.
struct Question: View {
  var change: Change
  private let store = Store.shared
  var body: some View {
    if case .swap(_, let from, let to) = change.kind {
      ScrollView {
        VStack(alignment: .leading, spacing: 4) {
          VStack(alignment: .leading, spacing: 4) {
            Text(Library.name(from)).font(.footnote).foregroundStyle(.secondary)
            HStack(spacing: 6) {
              if let exercise = Library.shared.byID[to], Lift(exercise).hasStage {
                ExercisePicture(Lift(exercise), 32).accessibilityHidden(true)
              }
              Label {
                Text(Library.name(to)).font(.headline)
              } icon: {
                Image(systemName: "arrow.turn.down.right").font(.caption2)
              }.labelIconToTitleSpacing(4)
            }
          }.accessibilityElement(children: .ignore)
            .accessibilityLabel("Swap \(Library.name(from)) for \(Library.name(to))")
          Text(change.asks(in: store.log)).font(.footnote)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(.secondary)
          HStack {
            Button("Keep") { withAnimation { store.answer(change, .no) } }.tint(.gray)
              .foregroundStyle(.white)
            Button("Swap") { withAnimation { store.answer(change, .yes) } }
              .mainButton(.borderedProminent)
          }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6)
      }.scrollBounceBehavior(.basedOnSize)
        .navigationTitle("Swap?")
    }
  }
}
/// What can be trained now, what has had its sets, and what has to wait.
struct Muscles: View {
  @Environment(\.dynamicTypeSize) private var textSize
  private let store = Store.shared
  var body: some View {
    let log = store.log
    let states = Dictionary(grouping: Muscle.trained) { $0.state(log) }
    ScrollView {
      LazyVGrid(
        columns: Array(
          repeating: GridItem(spacing: 4), count: textSize.isAccessibilitySize ? 2 : 3),
        spacing: 10
      ) {
        ForEach(MuscleState.allCases, id: \.self) { state in
          ForEach(states[state] ?? []) { muscle in
            VStack(spacing: 2) {
              Icon(.muscle(muscle.name), size: 46, status: .muscle(state))
              Text(muscle.name).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(.secondary)
              Text(muscle.short(log)).font(.body.weight(.semibold)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.7)
            }.accessibilityElement(children: .ignore)
              .accessibilityLabel("\(muscle.name), \(muscle.long(log))")
          }
        }
      }
    }
    .navigationTitle("Muscles")
  }
}
/// Controls to the left and the set in the middle, as in Workout.
struct SessionPage: View {
  var end: () -> Void
  private let store = Store.shared
  @State private var page =
    UserDefaults.standard.integer(forKey: "page") == 9
    ? -1 : UserDefaults.standard.integer(forKey: "page")
  @State private var swapping = UserDefaults.standard.bool(forKey: "taken")
  @State private var pain = false
  @State private var ending = false
  @State private var count = Count.planned
  /// What was counted far below the plan, while the planned number stands.
  @State private var aside: Int?
  @Environment(\.isLuminanceReduced) private var asleep
  /// The set to count, and nothing while there is a rest or when the wrist is still.
  private var counting: String? {
    guard Shown.counting.isOn, let workout = store.active, !workout.isOver, store.rest == nil
    else { return nil }
    let lift = workout.current.lift
    guard lift.way != .stretch, Library.shared.byID[lift.id]?.movesWrist == true else { return nil }
    return "\(lift.id) \(workout.entries.reduce(0) { $0 + $1.done.count })"
  }
  var body: some View {
    TabView(selection: $page) {
      Grid(horizontalSpacing: 12, verticalSpacing: 10) {
        GridRow {
          Control("End", "xmark", .primary) {
            if store.active?.entries.allSatisfy(\.done.isEmpty) ?? true {
              store.end()
              end()
            } else {
              ending = true
            }
          }
          Control("Undo", "arrow.uturn.backward", .primary) {
            store.undo()
            page = 0
          }.disabled(store.active?.entries.allSatisfy(\.done.isEmpty) ?? true)
        }
        GridRow {
          Control("Swap", "arrow.left.arrow.right", .primary) { swapping = true }
            .disabled(store.active?.isOver ?? true)
          Control("Pain", "bandage.fill", .danger) { pain = true }
        }
        if let workout = store.active, !workout.isOver, !workout.current.lift.isPlain {
          GridRow {
            NavigationLink {
              EquipmentPage(lift: workout.current.lift)
            } label: {
              Label("Equipment", systemImage: "dumbbell.fill")
            }.gridCellColumns(2)
          }
        }
      }.tag(-1)
      Group {
        if let workout = store.active {
          if workout.isOver {
            Finished(workout: workout, isBehindMusic: page == 3) {
              // A second tap on the last set lands here.
              guard !store.isJustTraded else { return }
              store.end()
              end()
            }
          } else {
            SetPage(workout: workout, isBehindMusic: page == 3, count: $count, aside: aside)
          }
        }
      }.tag(0)
      NowPlayingView().tag(3)
      if let workout = store.active, !workout.isOver, workout.current.lift.hasStage {
        FullStage(stage: workout.current.lift.stage(kg: store.kg))
          .id(workout.current.lift.id).tag(1)
          .navigationTitle { Text(workout.current.lift.name).foregroundStyle(.white) }
      }
      if let problem = store.storageProblem {
        ScrollView {
          VStack(alignment: .leading, spacing: 8) {
            Text(problem).font(.footnote).fixedSize(horizontal: false, vertical: true)
            Button("Retry", systemImage: "arrow.clockwise") { store.retry() }
          }.frame(maxWidth: .infinity, alignment: .leading)
        }.navigationTitle("Not saved").tag(2)
      }
    }
    .tabViewStyle(.page).navigationBarBackButtonHidden()
    // Here and not on the exercise, so they are felt whichever page is open.
    .background {
      if let rest = store.rest { Color.clear.restEnds(rest.until) }
      if let hold = store.hold { Color.clear.holdEnds(hold.until) }
    }
    // Nothing moves while the music is looked at. The next look is at the exercise.
    .onChange(of: asleep) { if asleep, page == 3 { page = 0 } }
    .onChange(of: store.storageProblem, initial: true) { _, problem in
      if problem != nil { page = 2 } else if page == 2 { page = 0 }
    }
    .onChange(of: store.active?.id) { old, new in
      if old != nil, new == nil { end() }
    }
    .sheet(isPresented: $swapping) {
      SwapList { page = 0 }
    }
    .sheet(isPresented: $pain) { PainList { page = 0 } }
    .sheet(isPresented: $ending) {
      if let workout = store.active {
        NavigationStack {
          Finished(workout: workout) {
            ending = false
            store.end()
            end()
          }
        }
      }
    }
    .alert("Counting needs the screen on", isPresented: Bindable(Awake.shared).isLost) {
    } message: {
      Text(
        (Awake.shared.cause.map { "\($0.localizedDescription)\n" } ?? "")
          + "All sets are kept. Repetitions are counted only while the screen is on.")
    }
    .task(id: counting) {
      (count, aside, store.felt) = (.planned, nil, nil)
      guard let set = counting, let lift = store.active?.current.lift else { return }
      let learned = store.log.learned(lift.id)
      await Wrist.count { felt in
        guard set == counting else { return }
        // It is still felt after the crown was turned, since the difference is what is learned from.
        store.felt = felt
        let counted = felt.map { max(1, $0.reps + learned) }
        let result = count.hearing(counted, reps: store.reps, target: store.active?.target.reps)
        (count, store.reps) = (result.count, result.reps)
        aside = count == .planned ? counted : nil
      }
    }
  }
}
private struct Control: View {
  var name: String, icon: String, tint: Color, action: () -> Void
  @Environment(\.isEnabled) private var isEnabled
  init(_ name: String, _ icon: String, _ tint: Color, _ action: @escaping () -> Void) {
    (self.name, self.icon, self.tint, self.action) = (name, icon, tint, action)
  }
  var body: some View {
    VStack(spacing: 2) {
      Button(name, systemImage: icon, action: action).labelStyle(.iconOnly).tint(tint).font(.title3)
      Text(name).font(.caption).foregroundStyle(isEnabled ? .primary : .tertiary)
        .accessibilityHidden(true)
    }
  }
}
/// The exercise on the whole screen, with the body below the time.
private struct FullStage: View {
  var stage: Stage
  var body: some View {
    GeometryReader { page in
      let (edge, size) = (page.safeAreaInsets, page.size)
      stage.fills(
        CGRect(x: edge.leading + 6, y: edge.top, width: size.width - 12, height: size.height))
    }
  }
}
struct SwapList: View {
  var done: () -> Void
  @Environment(\.dismiss) private var dismiss
  private let store = Store.shared
  var body: some View {
    NavigationStack {
      List {
        if let old = store.swappedOut {
          Button("Back to \(old.name)", systemImage: "arrow.uturn.backward") {
            store.swap(to: old)
            dismiss()
            done()
          }
        }
        ForEach(store.swaps(3), id: \.exercise.id) { match in
          Button {
            store.swap(to: match.exercise)
            dismiss()
            done()
          } label: {
            VStack(alignment: .leading) {
              HStack(spacing: 8) {
                ExercisePicture(Lift(match.exercise), 48)
                VStack(alignment: .leading) {
                  let kg = store.opening(match.exercise)
                  Text(match.exercise.name)
                  if kg > 0 {
                    Text(store.log.spot.lift(match.exercise).weight(kg)).foregroundStyle(.secondary)
                  }
                }
              }
              if let why = match.why.first {
                Label(why.text, systemImage: why.symbol).labelIconToTitleSpacing(4)
                  .font(.sans(13, .caption)).foregroundStyle(.secondary)
              }
            }
          }
        }
        Button("Do it later", systemImage: "arrow.uturn.down") {
          store.later()
          dismiss()
          done()
        }
      }.navigationTitle("Swap")
    }
  }
}
/// What the last word about pain did, and the way back.
struct PainUndo: View {
  var done: () -> Void
  private let store = Store.shared
  var body: some View {
    if let pained = store.pained {
      VStack(alignment: .leading, spacing: 6) {
        Text(pained.what).fixedSize(horizontal: false, vertical: true)
        Button("Undo", systemImage: "arrow.uturn.backward") {
          withAnimation { store.undoPain() }
          done()
        }
      }.frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}
#if OWN
  /// The same questions as on the phone, but for which exercises hurt, which needs the larger screen.
  struct PainFollowUp: View {
    private let store = Store.shared
    var body: some View {
      if let pain = store.painToAsk {
        VStack(alignment: .leading, spacing: 6) {
          Text("\(pain.name) since last time?").font(.headline)
          Button("Gone") { withAnimation { store.gone(pain) } }
          ForEach(PainAnswers.Since.How.allCases, id: \.self) { how in
            Button(how.name) { withAnimation { store.answer(pain, how) } }
          }
          PainNote()
        }.fixedSize(horizontal: false, vertical: true)
      }
      ForEach(store.log.hurting, id: \.key) { pain in
        if pain.answers?.isWorse == true, pain.answers?.warning?.isTrue == nil {
          PainWarning(part: pain.part, isLeft: pain.isLeft)
        }
        if let advice = pain.advice(at: .now) {
          Text("\(pain.name): \(PainWords.text(advice))")
            .fixedSize(horizontal: false, vertical: true)
        }
      }
    }
  }
  struct PainWarning: View {
    var part: String, isLeft: Bool?
    private let store = Store.shared
    var body: some View {
      if let pain = store.log.hurting.first(where: { $0.part == part && $0.isLeft == isLeft }) {
        VStack(alignment: .leading, spacing: 8) {
          if pain.answers?.isWarned == true {
            Text("Stop training.").font(.headline)
            Text(PainWords.stop)
          } else if pain.answers?.warning?.isTrue == nil {
            Text("Is any of this true?").font(.headline)
            PainSigns(part: part)
            Button("Yes") { withAnimation { store.answer(pain, isWarned: true) } }
            Button("None of these") { withAnimation { store.answer(pain, isWarned: false) } }
          }
          PainNote()
        }.fixedSize(horizontal: false, vertical: true)
      }
    }
  }
  struct PainInSet: View {
    private let store = Store.shared
    var body: some View {
      if let lift = store.liftToAsk {
        HStack(spacing: 6) {
          Text("Did it hurt?").font(.footnote).minimumScaleFactor(0.7)
          Button("No") { withAnimation { store.answer(lift, didHurt: false) } }
          Button("Yes") { withAnimation { store.answer(lift, didHurt: true) } }
        }.buttonStyle(.bordered).controlSize(.small)
      }
    }
  }
#endif
/// Where, and then how much. The side is told on the phone.
struct PainList: View {
  var done: () -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var told = false
  #if OWN
    @State private var part = ""
  #endif
  private let parts = [
    "deltoids", "lower-back", "knees", "biceps", "triceps", "forearm", "chest", "upper-back",
    "neck", "quadriceps", "hamstring", "calves",
  ]
  var body: some View {
    NavigationStack {
      List {
        #if OWN
          // Pain there is no question, so what to do comes before how strong it is.
          Text(PainWords.chest).font(.footnote)
        #endif
        // Told, and still in the session: the way back is the first thing here.
        PainUndo {
          dismiss()
          done()
        }
        ForEach(parts, id: \.self) { part in
          let pain = Pain(part: part, level: .mild, at: .now)
          NavigationLink {
            List(Pain.Level.allCases, id: \.self) { level in
              Button(level.name) {
                Store.shared.hurts(part, isLeft: nil, level)
                told = true
                #if OWN
                  self.part = part
                #endif
              }
            }.navigationTitle(pain.name)
          } label: {
            HStack {
              Icon(pain.mark, size: 30)
              Text(pain.name)
            }
          }
        }
      }.navigationTitle("Pain")
        .navigationDestination(isPresented: $told) {
          ScrollView {
            #if OWN
              PainWarning(part: part, isLeft: nil)
            #endif
            PainUndo {
              dismiss()
              done()
            }
            Button("Done") {
              dismiss()
              done()
            }
          }.navigationBarBackButtonHidden()
        }
    }
  }
}
struct Finished: View {
  var workout: Workout
  /// A double tap also presses a button on a page that is not shown.
  var isBehindMusic = false
  var end: () -> Void
  var body: some View {
    let gains = workout.gains(after: Store.shared.log).count
    let trained = workout.trained
    VStack(spacing: 10) {
      HStack {
        if Shown.body.isOn {
          Stage(trained.colours, turn: trained.seenFromBehind ? 2.75 : 0.35)
        }
        VStack(alignment: .leading, spacing: 6) {
          Stacked().frame(width: 34)
          fact(workout.sets, "Sets")
          if gains > 0 { fact(gains, "Up from last") }
        }.fixedSize()
      }.padding(.top, 8).scenePadding(.horizontal)
      Button("Done", systemImage: "checkmark", action: end).mainButton(.borderedProminent)
        .handGestureShortcut(.primaryAction, isEnabled: !isBehindMusic)
    }.navigationTitle(workout.name)
  }
  private func fact(_ value: Int, _ name: String) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text("\(value)").font(.title3.weight(.semibold)).monospacedDigit()
      Text(name).font(.caption2).foregroundStyle(.secondary)
    }.accessibilityElement(children: .combine)
  }
}
struct SetPage: View {
  var workout: Workout
  /// A double tap would log a set nobody sees, and the crown is for the volume.
  var isBehindMusic: Bool
  @Binding var count: Count
  var aside: Int?
  private let store = Store.shared
  @FocusState private var field: String?
  @State private var changing = false
  @Environment(\.isLuminanceReduced) private var asleep
  var body: some View {
    let entry = workout.current
    let isWarmup = workout.target.reason == .warmup
    let isNew = entry.done.isEmpty
    let canChange = !entry.lift.isPlain && entry.lift.way != .stretch
    Group {
      if let rest = store.rest {
        VStack(spacing: 6) {
          Text(timerInterval: rest.from...rest.until, countsDown: true)
            .font(.sans(50, .largeTitle, bold: true))
            .monospacedDigit().multilineTextAlignment(.center)
            .lineLimit(1).minimumScaleFactor(0.5)
          ProgressView(timerInterval: rest.from...rest.until, countsDown: true) {
            EmptyView()
          } currentValueLabel: {
            EmptyView()
          }
          #if OWN
            PainInSet()
          #endif
          HStack(spacing: 8) {
            ExercisePicture(entry.lift, 40)
            VStack(alignment: .leading, spacing: 0) {
              Text(workout.text(kg: store.kg, reps: store.reps)).fontWeight(.medium)
              if let plates = entry.lift.plates(store.kg) { small(plates) }
            }
          }
          .contentShape(.rect)
          .onTapGesture { if canChange { changing = true } }
          .accessibilityElement(children: .ignore).accessibilityLabel(entry.lift.name)
          .accessibilityValue(
            [workout.text(kg: store.kg, reps: store.reps), entry.lift.plates(store.kg)]
              .compactMap(\.self).joined(separator: ", ")
          )
          .accessibilityAddTraits(canChange ? .isButton : [])
          .accessibilityHint(canChange ? "Changes the weight" : "")
          .accessibilityAction { if canChange { changing = true } }
          .sheet(isPresented: $changing) { change(entry.lift) }
          // With the wrist down only the time matters.
          HStack {
            Button {
              store.restMore()
            } label: {
              Label("30 s", systemImage: "plus")
            }
            Button("Skip", systemImage: "forward.fill") { store.skipRest() }
              .labelStyle(.iconOnly)
              .mainButton(.borderedProminent)
              .handGestureShortcut(.primaryAction, isEnabled: !isBehindMusic)
          }.opacity(asleep ? 0 : 1)
        }
      } else if entry.lift.way == .stretch {
        stretch
      } else {
        let isAsked = !isWarmup && entry.lift.way != .fast && Shown.repsLeft.isOn
        // One line more than else, so Done needs the room on the smallest watch.
        VStack(spacing: workout.isUnwarmed ? 2 : 6) {
          // The title has the name, so the kind of set is said here.
          if isWarmup { small("Warm-up") } else if entry.lift.way == .fast { small("Fast") }
          if entry.start.tooHeavy == true {
            Text("Lightest exceeds estimate. Choose other equipment.")
              .font(.footnote).foregroundStyle(.red)
          }
          if entry.start.isNewCable == true, entry.currentWorking.isEmpty {
            small("New cable. Add weight if it is easy.")
          }
          if workout.isUnwarmed { small("Lighter reps first") }
          HStack(spacing: 6) {
            if !entry.lift.isPlain { kg(entry.lift) }
            reps
          }
          if let plates = entry.lift.plates(store.kg) { small(plates) }
          HStack(spacing: 6) {
            if isAsked { leftOver }
            Button(isWarmup ? "Warm-up done" : "Done", systemImage: "checkmark") {
              log(isWarmup || entry.lift.way == .fast ? 4 : isAsked ? store.left : nil)
            }
            .labelStyle(.iconOnly).font(.title3.weight(.semibold))
            .mainButton(.borderedProminent)
            .handGestureShortcut(.primaryAction, isEnabled: !isBehindMusic)
          }
          if isAsked, store.log.hasNeverAnswered {
            Text("Reps left: how many more were possible").font(.sans(13, .caption)).foregroundStyle(.secondary)
          }
        }
        // What does not fit goes below, never up under the title. Without `minHeight` the frame
        // grows with the content and is centred.
        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
        // What is left to say is how hard it was.
        .onChange(of: count) {
          if count == .counted || count == .taken, isAsked, !isBehindMusic { field = "left" }
        }
      }
    }
    .navigationTitle {
      // The name is cut before the number of the set is.
      HStack(spacing: 4) {
        Text(entry.lift.name).minimumScaleFactor(0.8)
        if !isWarmup { Text("\(entry.working.count + 1)/\(entry.sets)").fixedSize() }
      }.lineLimit(1).accessibilityElement(children: .combine)
    }
    .onAppear(perform: focus)
    .onChange(of: isBehindMusic, focus)
  }
  private func focus() {
    let lift = workout.current.lift
    field = isBehindMusic ? nil : lift.isPlain ? "reps" : lift.unit.rawValue
  }
  private func small(_ text: String) -> some View {
    Text(text).font(.sans(13, .caption)).foregroundStyle(.secondary).monospacedDigit()
      .lineLimit(1).minimumScaleFactor(0.7)
  }
  /// The weight of the next set, changed while there is a rest.
  private func change(_ lift: Lift) -> some View {
    VStack(spacing: 8) {
      kg(lift)
      Button("Done", systemImage: "checkmark") { changing = false }.labelStyle(.iconOnly)
        .mainButton(.borderedProminent)
    }.onAppear { field = lift.unit.rawValue }
  }
  private var stretch: some View {
    VStack(spacing: 6) {
      HoldTime().font(.sans(60, .largeTitle, bold: true))
      Label(workout.side, systemImage: "figure.flexibility").labelIconToTitleSpacing(6)
      Button(
        store.hold == nil ? "Start" : "Done",
        systemImage: store.hold == nil ? "play.fill" : "checkmark"
      ) {
        if store.hold == nil { store.startHold() } else { log(4) }
      }.mainButton(.borderedProminent)
        .handGestureShortcut(.primaryAction, isEnabled: !isBehindMusic).opacity(asleep ? 0 : 1)
    }
  }
  private func log(_ left: Int?) {
    guard !store.isJustTraded else { return }
    Haptic.done.play()
    store.done(left: left)
  }
  private func kg(_ lift: Lift) -> some View {
    Dial(
      unit: lift.unit.rawValue,
      text: lift.unit.value(store.kg).formatted(.number.precision(.fractionLength(0...2))),
      value: Binding {
        Double(lift.position(of: store.kg))
      } set: {
        // The crown also answers when the number changes by itself, and a typed one stays.
        let steps = Int($0.rounded()) - lift.position(of: store.kg)
        if steps != 0 { store.kg = lift.turned(store.kg, by: steps) }
      },
      range: lift.crownRange(for: store.kg), step: 1, field: $field)
  }
  private var reps: some View {
    Dial(
      unit: "reps", text: "\(store.reps)", isCounted: count == .counted || count == .taken,
      aside: count == .planned ? aside : nil,
      takeAside: { if let aside { (store.reps, count) = (aside, .taken) } },
      value: Binding {
        Double(store.reps)
      } set: {
        let turned = max(1, Int($0.rounded()))
        // The crown also answers when the number changes by itself.
        if turned != store.reps { (store.reps, count) = (turned, .turned) }
      },
      range: 0...50, step: 1, field: $field)
  }
  /// How many more there was strength for.
  private var leftOver: some View {
    Dial(
      unit: "left", text: store.left.map { $0 == 4 ? "4+" : "\($0)" } ?? "?",
      value: Binding {
        Double(store.left ?? 0)
      } set: {
        store.left = Int($0.rounded())
      },
      range: 0...4, step: 1, field: $field)
  }
}
/// A number the crown changes, once it has been tapped.
private struct Dial: View {
  var unit: String, text: String, isCounted = false
  /// A count that was set aside. A tap uses it.
  var aside: Int?
  var takeAside: () -> Void = {}
  @Binding var value: Double
  var range: ClosedRange<Double>, step: Double
  @FocusState.Binding var field: String?
  var body: some View {
    VStack(spacing: 0) {
      Text(text).font(.sans(36, .title, bold: true)).monospacedDigit().minimumScaleFactor(0.7)
        .lineLimit(1)
      HStack(spacing: 3) {
        if let aside {
          // The word gives way where both do not fit.
          ViewThatFits(in: .horizontal) {
            HStack(spacing: 3) {
              Text(unit)
              counted(aside)
            }.padding(.horizontal, 4)
            counted(aside)
          }
        } else {
          if isCounted { Image(systemName: "applewatch.radiowaves.left.and.right") }
          Text(unit)
          // What the crown changes. Two symbols do not fit.
          if field == unit, !isCounted { Image(systemName: "digitalcrown.arrow.clockwise.fill") }
        }
      }.font(.sans(13, .caption)).foregroundStyle(.secondary)
    }
    .padding(.vertical, 4).frame(maxWidth: .infinity, maxHeight: 76).background(
      Color(white: field == unit ? 0.22 : 0.1), in: .rect(cornerRadius: 18)
    )
    .overlay {
      if field == unit {
        RoundedRectangle(cornerRadius: 18).strokeBorder(Color.brand, lineWidth: 2)
      }
    }
    .focusable().focused($field, equals: unit)
    .digitalCrownRotation(
      $value, from: range.lowerBound, through: range.upperBound, by: step, sensitivity: .low
    )
    .onTapGesture(perform: tap)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(unit == "left" ? "Reps left" : unit)
    .accessibilityValue(
      unit == "left" && text == "?"
        ? "Not recorded"
        : aside.map { "\(text) planned, \($0) counted by the watch" }
          ?? (isCounted ? "\(text), counted by the watch" : text)
    )
    .accessibilityHint(aside == nil ? "" : "Uses the counted number")
    .accessibilityAction { tap() }
    .accessibilityAdjustableAction { way in
      let next = way == .increment ? value + step : value - step
      value = min(max(next, range.lowerBound), range.upperBound)
    }
  }
  private func tap() {
    field = unit
    takeAside()
  }
  private func counted(_ number: Int) -> some View {
    HStack(spacing: 3) {
      Image(systemName: "applewatch.radiowaves.left.and.right")
      Text("\(number)").monospacedDigit()
    }
  }
}
