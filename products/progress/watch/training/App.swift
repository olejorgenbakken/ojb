import SwiftUI
import WatchKit

/// Training on the watch. Food is an app of its own, so each opens where it is used.
@main struct TrainingWatch: App {
  @State private var training = false
  @State private var page = UserDefaults.standard.integer(forKey: "top")
  var body: some Scene {
    WindowGroup {
      NavigationStack {
        TabView(selection: $page) {
          Ready { training = true }.tag(0)
          if let question = Store.shared.question { Question(change: question).tag(2) }
          Rested().tag(1)
          Places().tag(3)
        }.tabViewStyle(.verticalPage)
          .defaultScrollAnchor(.top)
          .navigationDestination(isPresented: $training) { SessionPage { training = false } }
      }.tint(.go)
        .task {
          await Store.shared.open()
          // A session that is going on is what the app is opened for.
          training =
            Store.shared.active != nil || UserDefaults.standard.string(forKey: "show") == "session"
          if training { Store.shared.start() }
        }
    }
  }
}
struct Ready: View {
  var start: () -> Void
  private let store = Store.shared
  var body: some View {
    let workout = store.workout
    let rested = workout?.rested(store.log) ?? 1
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
        }
        Spacer(minLength: 0)
        if workout.plan == 0 {
          Image(uiImage: Picture.named("ready")).resizable().scaledToFit().frame(width: 100)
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
    .padding(.horizontal, 8).frame(maxHeight: .infinity, alignment: .top)
    .containerBackground(Color.go.gradient.opacity(0.35), for: .tabView)
    .toolbar {
      ToolbarItemGroup(placement: .bottomBar) {
        // Everything is rested before the first session, so the goal it was made for is shown.
        if store.log.isNew {
          Label(store.log.aim.goal.name, systemImage: "target").labelIconToTitleSpacing(5)
            .font(.body.weight(.semibold)).fixedSize()
            .accessibilityLabel("Goal, \(store.log.aim.goal.name)")
        } else {
          HStack(spacing: 5) {
            Icon(
              .muscle(workout?.leastRested(store.log) ?? "Chest"), size: 34,
              status: rested > 0.8 ? .good : .near)
            Text(rested, format: .percent.precision(.fractionLength(0)))
              .font(.body.weight(.semibold)).fixedSize()
          }.accessibilityElement(children: .ignore)
            .accessibilityLabel("Muscles \(Int(rested * 100))% rested")
        }
        Spacer()
        Button("Start", systemImage: "play.fill") {
          store.start()
          start()
        }.labelStyle(.iconOnly)
          .controlSize(.large).buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
          .handGestureShortcut(.primaryAction)
          .disabled(workout?.entries.isEmpty ?? true)
      }
    }
    .navigationTitle("Today")
  }
}
/// Where it is done. What a place has is chosen on the phone, and here it is what most have.
struct Places: View {
  private let store = Store.shared
  var body: some View {
    let missing = store.missing
    ScrollView {
      VStack(spacing: 8) {
        HStack(spacing: 4) {
          ForEach(Spot.Kind.allCases, id: \.self) { kind in
            let isOn = store.log.spot.kind == kind
            Button {
              withAnimation {
                if let old = store.log.spots.first(where: { $0.kind == kind }) {
                  store.choose(old)
                } else {
                  _ = store.added(.usual(kind))
                }
              }
            } label: {
              VStack(spacing: 2) {
                Icon(.symbol(kind.symbol, .go), size: 46, solid: isOn)
                Text(kind.name).font(.caption2)
                  .foregroundStyle(isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
              }.frame(maxWidth: .infinity)
            }.buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
          }
        }
        ForEach(missing, id: \.from.id) { swap in
          Label(swap.to.name, systemImage: "arrow.turn.down.right").font(.footnote)
            .labelIconToTitleSpacing(6).lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        if !missing.isEmpty {
          Button("Swap \(missing.count)") { withAnimation { store.agree(to: missing) } }
            .buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
        }
      }
    }
    .containerBackground(Color.go.gradient.opacity(0.35), for: .tabView)
    .navigationTitle("Place")
  }
}
/// A swap the app thinks will help. Nothing happens until it is answered.
struct Question: View {
  var change: Change
  private let store = Store.shared
  var body: some View {
    if case .swap(_, let from, let to) = change.kind {
      VStack(alignment: .leading, spacing: 4) {
        Text(Library.name(from)).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
        Label(Library.name(to), systemImage: "arrow.turn.down.right").font(.headline)
          .labelIconToTitleSpacing(6).lineLimit(2)
        Label("3 weeks", systemImage: "equal").labelIconToTitleSpacing(6).font(.footnote)
          .foregroundStyle(.secondary).accessibilityLabel(change.why)
        Spacer(minLength: 0)
        HStack {
          Button("Keep") { withAnimation { store.answer(change, .no) } }.tint(.gray)
          Button("Swap") { withAnimation { store.answer(change, .yes) } }
            .buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6)
      .containerBackground(Color.go.gradient.opacity(0.35), for: .tabView)
      .navigationTitle("Swap?")
    }
  }
}
/// Which muscles can be trained now, and which have to wait.
struct Rested: View {
  private let store = Store.shared
  var body: some View {
    let muscles = Muscle.trained.map { ($0.name, Int($0.rested(store.log) * 100)) }
      .sorted { $0.1 > $1.1 }
    ScrollView {
      LazyVGrid(columns: Array(repeating: GridItem(spacing: 4), count: 3), spacing: 10) {
        ForEach(muscles, id: \.0) { name, rested in
          VStack(spacing: 2) {
            Icon(.muscle(name), size: 46, status: rested >= 80 ? .good : .near)
            Text(name).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
              .foregroundStyle(.secondary)
            Text(Double(rested) / 100, format: .percent).font(.body.weight(.semibold))
              .monospacedDigit()
          }.accessibilityElement(children: .ignore).accessibilityLabel("\(name) \(rested)% rested")
        }
      }
    }
    .containerBackground(Color.go.gradient.opacity(0.35), for: .tabView)
    .navigationTitle("Rested")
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
  var body: some View {
    TabView(selection: $page) {
      Grid(horizontalSpacing: 12, verticalSpacing: 10) {
        GridRow {
          control("End", "xmark", .primary) {
            store.end()
            end()
          }
          control("Undo", "arrow.uturn.backward", .yellow) {
            store.undo()
            page = 0
          }.disabled(store.active?.entries.allSatisfy(\.done.isEmpty) ?? true)
        }
        GridRow {
          control("Swap", "arrow.left.arrow.right", .primary) { swapping = true }
            .disabled(store.active?.isOver ?? true)
          control("Pain", "bandage.fill", .red) { pain = true }
        }
      }.tag(-1)
      Group {
        if let workout = store.active {
          if workout.isOver {
            Finished(workout: workout) {
              store.end()
              end()
            }
          } else {
            SetPage(workout: workout)
          }
        }
      }.tag(0)
      if let workout = store.active, !workout.isOver {
        FullStage(stage: workout.current.lift.stage(kg: store.kg))
          .id(workout.current.lift.id).tag(1)
          .navigationTitle { Text(workout.current.lift.name).foregroundStyle(.white) }
      }
    }
    .tabViewStyle(.page).navigationBarBackButtonHidden()
    .sheet(isPresented: $swapping) {
      SwapList { page = 0 }
    }
    .sheet(isPresented: $pain) { PainList { page = 0 } }
  }
  private func control(
    _ name: String, _ icon: String, _ tint: Color, _ action: @escaping () -> Void
  ) -> some View {
    VStack(spacing: 2) {
      Button(name, systemImage: icon, action: action).labelStyle(.iconOnly).tint(tint).font(.title3)
      Text(name).font(.caption)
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
                  if kg > 0 { Text("\(kg.formatted()) kg").foregroundStyle(.secondary) }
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
/// Where, and then how much. The side is told on the phone.
struct PainList: View {
  var done: () -> Void
  @Environment(\.dismiss) private var dismiss
  private let parts = [
    "deltoids", "lower-back", "knees", "biceps", "triceps", "forearm", "chest", "upper-back",
    "neck", "quadriceps", "hamstring", "calves",
  ]
  var body: some View {
    NavigationStack {
      List(parts, id: \.self) { part in
        let pain = Pain(part: part, level: .mild, at: .now)
        NavigationLink {
          List(Pain.Level.allCases, id: \.self) { level in
            Button(level.name) {
              Store.shared.hurts(part, isLeft: nil, level)
              dismiss()
              done()
            }
          }.navigationTitle(pain.name)
        } label: {
          HStack {
            Icon(pain.mark, size: 30)
            Text(pain.name)
          }
        }
      }.navigationTitle("Pain")
    }
  }
}
struct Finished: View {
  var workout: Workout, end: () -> Void
  var body: some View {
    let records = workout.records(before: Store.shared.log).count
    let trained = workout.trained
    VStack(spacing: 10) {
      HStack {
        Stage(trained.colours, turn: trained.seenFromBehind ? 2.75 : 0.35)
        VStack(alignment: .leading, spacing: 6) {
          fact("square.stack.3d.up.fill", .go, workout.sets, "Sets")
          fact("trophy.fill", .yellow, records, "Records")
        }.fixedSize()
      }.padding(.top, 8)
      Button("Done", systemImage: "checkmark", action: end).buttonStyle(.borderedProminent)
        .foregroundStyle(Color.onGo).handGestureShortcut(.primaryAction)
    }.navigationTitle(workout.name)
  }
  private func fact(_ symbol: String, _ tint: Color, _ value: Int, _ name: String) -> some View {
    HStack(spacing: 6) {
      Icon(.symbol(symbol, tint), size: 28)
      VStack(alignment: .leading, spacing: 0) {
        Text("\(value)").font(.title3.weight(.semibold)).monospacedDigit()
        Text(name).font(.caption2).foregroundStyle(.secondary)
      }
    }.accessibilityElement(children: .combine)
  }
}
struct SetPage: View {
  var workout: Workout
  private let store = Store.shared
  @FocusState private var field: String?
  @Environment(\.isLuminanceReduced) private var asleep
  var body: some View {
    let entry = workout.current
    let isWarmup = workout.target.reason == .warmup
    Group {
      if let rest = store.rest {
        VStack(spacing: 6) {
          Text(timerInterval: rest.from...rest.until, countsDown: true)
            .font(.sans(60, .largeTitle, bold: true))
            .monospacedDigit().multilineTextAlignment(.center)
            .lineLimit(1).minimumScaleFactor(0.5)
          ProgressView(timerInterval: rest.from...rest.until, countsDown: true) {
            EmptyView()
          } currentValueLabel: {
            EmptyView()
          }
          HStack(spacing: 8) {
            ExercisePicture(entry.lift, 40)
            Text(workout.text(kg: store.kg, reps: store.reps)).fontWeight(.medium)
          }
          .accessibilityElement(children: .combine).accessibilityLabel(entry.lift.name)
          .accessibilityValue(workout.text(kg: store.kg, reps: store.reps))
          // With the wrist down only the time matters.
          HStack {
            Button {
              store.restMore()
            } label: {
              Label("30", systemImage: "plus")
            }
            Button("Skip", systemImage: "forward.fill") { store.skipRest() }
              .labelStyle(.iconOnly)
              .buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
              .handGestureShortcut(.primaryAction)
          }.opacity(asleep ? 0 : 1)
        }
        .restEnds(rest.until)
      } else if entry.lift.way == .stretch {
        stretch
      } else {
        VStack(spacing: 8) {
          HStack(spacing: 6) {
            if !entry.lift.isPlain { number(store.kg.formatted(), "kg") }
            number("\(store.reps)", "reps")
          }
          if isWarmup || entry.lift.way == .fast {
            Button(isWarmup ? "Warm-up done" : "Done", systemImage: "checkmark") { log(4) }
              .buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
              .handGestureShortcut(.primaryAction)
          } else {
            answers
          }
        }
      }
    }
    .navigationTitle(
      isWarmup
        ? "Warm-up"
        : "\(entry.lift.way == .fast ? "Fast" : entry.lift.group) \(entry.working.count + 1)/\(entry.sets)"
    )
    .onAppear { field = entry.lift.isPlain ? "reps" : "kg" }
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
      }.buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
        .handGestureShortcut(.primaryAction).opacity(asleep ? 0 : 1)
    }
  }
  private func log(_ left: Int) {
    WKInterfaceDevice.current().play(.success)
    store.done(left: left)
  }
  private var answers: some View {
    VStack(spacing: 8) {
      HStack(spacing: 4) {
        ForEach(0..<5) { left in
          Button {
            log(left)
          } label: {
            Text(left == 4 ? "4+" : "\(left)").font(.sans(19, .title3, bold: true)).frame(
              maxWidth: .infinity, minHeight: 46
            ).background(
              left == Coach.aim ? Color.go : Color(white: 0.2), in: .rect(cornerRadius: 14)
            ).foregroundStyle(left == Coach.aim ? Color.onGo : .white)
          }
          .buttonStyle(.plain).accessibilityLabel("\(left) reps left").modifier(
            DoubleTap(on: left == Coach.aim))
        }
      }
      Text(store.log.hasNeverAnswered ? "Reps left, still possible" : "Reps left")
        .font(.sans(13, .caption)).foregroundStyle(.secondary)
    }
  }
  private func number(_ value: String, _ unit: String) -> some View {
    let isKg = unit == "kg"
    let lift = workout.current.lift
    let turned = Binding<Double> {
      isKg ? store.kg : Double(store.reps)
    } set: {
      if isKg { store.kg = $0 } else { store.reps = max(1, Int($0.rounded())) }
    }
    return VStack(spacing: 0) {
      Text(value).font(.sans(38, .title, bold: true)).monospacedDigit().minimumScaleFactor(0.7)
        .lineLimit(1)
      HStack(spacing: 3) {
        Text(unit)
        // What the crown changes.
        if field == unit { Image(systemName: "digitalcrown.arrow.clockwise.fill") }
      }.font(.sans(13, .caption)).foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity).padding(.vertical, 8).background(
      Color(white: field == unit ? 0.22 : 0.1), in: .rect(cornerRadius: 18)
    )
    .overlay {
      if field == unit { RoundedRectangle(cornerRadius: 18).strokeBorder(Color.go, lineWidth: 2) }
    }
    .focusable().focused($field, equals: unit)
    .digitalCrownRotation(
      turned, from: isKg ? lift.weights?.from ?? 0 : 0,
      through: isKg ? min(lift.heaviest, 500) : 50, by: isKg ? lift.step : 1, sensitivity: .low
    )
    .onTapGesture { field = unit }
  }
}
struct DoubleTap: ViewModifier {
  var on: Bool
  func body(content: Content) -> some View {
    if on { content.handGestureShortcut(.primaryAction) } else { content }
  }
}
