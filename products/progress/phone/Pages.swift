import Charts
import SwiftUI

extension EnvironmentValues { @Entry var stacked = false }

/// One line that shrinks at default sizes and wraps at accessibility sizes, so no word is cut.
struct OneLine: ViewModifier {
  var scale: CGFloat
  @Environment(\.dynamicTypeSize) private var size
  func body(content: Content) -> some View {
    content.lineLimit(size.isAccessibilitySize ? nil : 1)
      .minimumScaleFactor(size.isAccessibilitySize ? 1 : scale)
      .fixedSize(horizontal: false, vertical: true)
  }
}
extension View {
  func oneLine(_ scale: CGFloat = 1) -> some View { modifier(OneLine(scale: scale)) }
}

/// Facts side by side, or one under the other at accessibility sizes.
struct Facts<Content: View>: View {
  @ViewBuilder var content: Content
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let stacked = size.isAccessibilitySize
    let layout =
      stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout())
    layout { content }.environment(\.stacked, stacked)
  }
}

/// An icon, its value, and one word for what it is.
struct Fact: View {
  var mark: Mark, value: String, name: String
  var status: Status?
  @Environment(\.stacked) private var stacked
  init(_ mark: Mark, _ value: String, _ name: String, _ status: Status? = nil) {
    self.mark = mark
    self.value = value
    self.name = name
    self.status = status
  }
  private var words: String {
    switch status {
    case .good: ", fine"
    case .near: ", near the limit"
    case .less: ", less"
    case .more: ", more"
    case nil: ""
    }
  }
  var body: some View {
    Group {
      if stacked {
        HStack(spacing: 14) {
          Icon(mark, size: 38, status: status)
          Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          Spacer(minLength: 8)
          Text(value).font(.sans(17, .body, bold: true)).monospacedDigit()
            .multilineTextAlignment(.trailing)
        }
      } else {
        VStack(spacing: 6) {
          Icon(mark, size: 38, status: status)
          VStack(spacing: 0) {
            Text(value).font(.sans(17, .body, bold: true)).monospacedDigit().oneLine(0.8)
            Text(name).font(.sans(12, .caption)).foregroundStyle(.secondary).oneLine()
          }
        }
      }
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .ignore).accessibilityLabel("\(name), \(value)\(words)")
  }
}
struct Sign: View {
  var name: String
  @Environment(\.stacked) private var stacked
  init(_ name: String) { self.name = name }
  var body: some View {
    Image(systemName: stacked && name == "arrow.right" ? "arrow.down" : name)
      .font(.footnote.weight(.semibold)).foregroundStyle(.secondary).accessibilityHidden(true)
  }
}
struct Head: View {
  var icon: String, name: String, note: String?
  init(_ icon: String, _ name: String, _ note: String? = nil) {
    self.icon = icon
    self.name = name
    self.note = note
  }
  var body: some View {
    HStack(spacing: 8) {
      Image(systemName: icon).font(.body.weight(.medium)).foregroundStyle(.primary)
      Text(name).font(.sans(20, .title3, bold: true)).foregroundStyle(.primary)
      Spacer()
      if let note { Text(note).font(.sans(15, .subheadline)).foregroundStyle(.secondary) }
    }.textCase(nil)
  }
}
/// One thing in the day, tied to the ones before and after it. The reason is one tap away.
struct Step<Side: View>: View {
  var mark: Mark, time: String?, name: String, why: [(String, String)] = []
  var solid = false, first = false, last = false, status: Status?
  @ViewBuilder var side: Side
  @State private var open = false
  var body: some View {
    HStack(alignment: .top, spacing: 14) {
      Icon(mark, size: 44, solid: solid, status: status)
        .padding(.vertical, 8)
        .background {
          VStack(spacing: 44) {
            Rectangle().fill(first ? .clear : .primary.opacity(0.18)).frame(width: 3)
            Rectangle().fill(last ? .clear : .primary.opacity(0.18)).frame(width: 3)
          }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(alignment: .bottom) {
          if !last && open {
            Rectangle().fill(.primary.opacity(0.18)).frame(width: 3).padding(.top, 60)
          }
        }
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          if why.isEmpty {
            title
          } else {
            Button {
              withAnimation { open.toggle() }
            } label: {
              HStack(spacing: 8) {
                title
                Image(systemName: "chevron.down").font(.footnote.weight(.semibold))
                  .foregroundStyle(.secondary).rotationEffect(.degrees(open ? 180 : 0))
              }.contentShape(.rect)
            }.buttonStyle(.plain).accessibilityValue(open ? "Open" : "Closed")
              .accessibilityHint("Shows why")
          }
          Spacer(minLength: 8)
          side
        }.frame(minHeight: 60)
        if open {
          HStack(spacing: 18) { ForEach(why, id: \.1) { Label($0.1, systemImage: $0.0) } }
            .labelIconToTitleSpacing(6).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            .padding(.bottom, 12)
        }
      }
    }
    .listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16)).listRowSeparator(.hidden)
  }
  private var title: some View {
    VStack(alignment: .leading, spacing: 1) {
      Text(name).fontWeight(.medium).lineLimit(2)
      if let time {
        Text(time).font(.sans(15, .subheadline)).monospacedDigit().foregroundStyle(.secondary)
      }
    }
  }
}
/// Logs a meal. The plus becomes a tick before the row moves.
struct LogButton: View {
  var log: () -> Void
  @State private var done = false
  var body: some View {
    Button {
      withAnimation {
        done = true
      } completion: {
        withAnimation { log() }
      }
    } label: {
      Label("Log", systemImage: done ? "checkmark" : "plus").labelStyle(.iconOnly).fontWeight(
        .semibold
      ).contentTransition(.symbolEffect(.replace)).frame(width: 20, height: 22)
    }
    .buttonStyle(.borderedProminent).buttonBorderShape(.circle).foregroundStyle(Color.onGo)
    .sensoryFeedback(.success, trigger: done)
  }
}

struct Today: View {
  @Environment(Model.self) private var model
  private let store = Store.shared
  @State private var pain = false
  @State private var log = false
  @State private var choosing = false
  var body: some View {
    NavigationStack {
      List {
        if let problem = store.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        if let workout = store.workout {
          UpNext(workout: workout)
        }
        if let question = store.question {
          Section {
            Question(change: question)
          } header: {
            Head("arrow.left.arrow.right", "Swap?", question.why)
          }
        }
        if let change = store.log.changes.last(where: {
          $0.answer == .yes && $0.date > .now - 3 * 86_400
        }) {
          Section {
            ChangeRow(change: change)
          } header: {
            Head("arrow.triangle.2.circlepath", "Changed", change.why)
          }
        }
        if !store.log.hurting.isEmpty {
          Section {
            ForEach(store.log.hurting, id: \.key) { pain in
              HStack(spacing: 12) {
                Icon(pain.mark, size: 44, status: .near)
                VStack(alignment: .leading, spacing: 1) {
                  Text(pain.name).fontWeight(.medium)
                  Text(pain.level.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Gone") { withAnimation { store.healed(pain) } }
                  .buttonStyle(.bordered).tint(.primary)
              }
            }
          } header: {
            Head("bandage.fill", "Take care")
          }
        }
        if Shown.food.isOn {
          Section {
            ForEach(model.next) { meal in
              Step(
                mark: .meal(meal.food), time: meal.time,
                name: meal.name.components(separatedBy: ",")[0],
                why: (Shown.nutrients.isOn
                  ? [("target", "\(meal.protein) of \(model.proteinLeft) g protein")] : [])
                  + [("repeat", "Mondays")],
                first: meal.id == model.next.first?.id, last: meal.id == model.next.last?.id
              ) { LogButton { model.log(meal) } }
            }
          } header: {
            Head("fork.knife", "Eat next", "Example")
          }
        }
        if Shown.weight.isOn {
          Section {
            NavigationLink {
              BodyPage()
            } label: {
              GoalChart()
            }.listRowSeparator(.hidden)
            if Shown.calories.isOn { Balance() }
          } header: {
            Head("flag.fill", "85 kg", "Example")
          }
        }
      }
      .listSectionSpacing(22)
      .navigationTitle("Today")
      .opensExercises()
      .toolbar {
        Button("Pain", systemImage: "bandage") { pain = true }.tint(.primary)
        Button("Changes", systemImage: "clock.arrow.circlepath") { log = true }.tint(.primary)
        Button("Shown", systemImage: "eye") { choosing = true }.tint(.primary)
      }
      .sheet(isPresented: $choosing) { ShownPage() }
      .sheet(isPresented: $pain) { PainSheet() }
      .sheet(isPresented: $log) { Changes() }
      .task {
        guard ProcessInfo.processInfo.arguments.contains("-pain") else { return }
        try? await Task.sleep(for: .seconds(1.5))
        pain = true
      }
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-changes") { log = true }
        if ProcessInfo.processInfo.arguments.contains("-shown") { choosing = true }
      }
    }
  }
}
/// The session to do now, with everything decided.
struct UpNext: View {
  var workout: Workout
  @Environment(Model.self) private var model
  private let store = Store.shared
  @State private var choosing = false
  @Environment(\.dynamicTypeSize) private var size
  @State private var placing = false
  @State private var missing: [(from: Exercise, to: Exercise)] = []
  private var hasLegs: Bool { workout.groups.first.map(Muscle.legs.contains) ?? false }
  var body: some View {
    Section {
      let hero =
        size.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
        : AnyLayout(HStackLayout(spacing: 0))
      hero {
        VStack(alignment: .leading, spacing: 12) {
          Text(workout.name).font(.sans(30, .title, bold: true)).fixedSize(
            horizontal: false, vertical: true)
          Label("\(workout.minutes) min", systemImage: "timer").labelIconToTitleSpacing(6)
            .foregroundStyle(.secondary)
          Button {
            placing = true
          } label: {
            Label(store.log.spot.name, systemImage: store.log.spot.kind.symbol)
              .labelIconToTitleSpacing(6).foregroundStyle(.secondary).lineLimit(1)
              .contentShape(.rect)
          }.buttonStyle(.plain)
          if workout.isEasy {
            Label("Easy week", systemImage: "leaf.fill").labelIconToTitleSpacing(6)
              .foregroundStyle(.secondary)
          }
        }
        if !size.isAccessibilitySize { Spacer(minLength: 8) }
        if Shown.body.isOn {
          Stage(
            workout.colours, turn: workout.seenFromBehind ? 2.75 : 0.45, above: hasLegs ? nil : 0
          ).frame(width: 190, height: 230)
            .frame(maxWidth: size.isAccessibilitySize ? .infinity : nil)
        }
      }.listRowSeparator(.hidden)
        .listRowInsets(.vertical, size.isAccessibilitySize || !Shown.body.isOn ? 16 : 0)
      ScrollView(.horizontal) {
        HStack(spacing: 8) {
          ForEach(workout.entries, id: \.lift.id) { entry in
            if let exercise = Library.shared.byID[entry.lift.id] {
              NavigationLink(value: Place.exercise(exercise)) { ExercisePicture(entry.lift, 84) }
                .buttonStyle(.plain).accessibilityLabel(entry.lift.name)
            }
          }
        }.padding(.horizontal, 20)
      }.scrollIndicators(.hidden).listRowInsets(.horizontal, 0).listRowSeparator(.hidden)
      if store.log.isNew {
        // Everything is rested the first time, so what the session rests on is said instead.
        GoalRow { choosing = true }.listRowSeparator(.hidden)
          .sheet(isPresented: $choosing) { GoalPage() }
      } else {
        facts.listRowSeparator(.hidden)
      }
      if workout.entries.isEmpty {
        Text("Nothing can be trained without pain now.").foregroundStyle(.secondary)
      } else {
        Button {
          store.start()
          model.training = true
        } label: {
          Label(store.active == nil ? "Start" : "Continue", systemImage: "play.fill")
            .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }.buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
      }
    }
    .onScene().listRowBackground(SceneColour())
    .sheet(isPresented: $placing) { SpotList() }
    .task(id: workout.entries.map(\.lift.id) + store.log.spot.has.sorted()) {
      withAnimation { missing = store.missing }
    }
    if !missing.isEmpty {
      Section {
        ForEach(missing, id: \.from.id) { swap in
          NavigationLink(value: Place.exercise(swap.to)) {
            HStack(spacing: 12) {
              ExercisePicture(Lift(swap.to), 44)
              VStack(alignment: .leading, spacing: 1) {
                Text(swap.to.name).fontWeight(.medium).lineLimit(1)
                Text(swap.from.name).font(.sans(13, .caption)).foregroundStyle(.secondary)
                  .strikethrough().lineLimit(1)
              }
            }
          }
        }
        Button {
          withAnimation { store.agree(to: missing) }
        } label: {
          Label(
            missing.count == 1 ? "Swap" : "Swap \(missing.count)",
            systemImage: "arrow.left.arrow.right"
          ).fontWeight(.medium).frame(maxWidth: .infinity)
        }.buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large).tint(.go)
      } header: {
        Head(store.log.spot.kind.symbol, "Not at \(store.log.spot.name)")
      }
    }
  }
  private var facts: some View {
    let rested = workout.rested(store.log)
    let up = workout.entries.first { $0.start.gain > 0 }
    return Facts {
      Fact(
        .muscle(workout.groups.first ?? "Chest"),
        rested.formatted(.percent.precision(.fractionLength(0))),
        "Rested", rested > 0.8 ? .good : .near)
      Fact(
        .symbol("square.stack.3d.up.fill", .go), "\(workout.entries.reduce(0) { $0 + $1.sets })",
        "Sets")
      if let up {
        Sign("arrow.right")
        Fact(.topic(.training), "+\(up.start.gain.formatted()) kg", up.lift.group)
      } else if workout.entries.contains(where: \.start.isFirst) {
        Fact(.symbol("sparkles", .go), "First", "Finds weights")
      }
    }
  }
}
/// Eaten minus burned is what moves the weight.
struct Balance: View {
  var body: some View {
    HStack {
      Fact(.topic(.food), "2 390", "Eaten")
      Sign("minus")
      Fact(.topic(.burned), "2 850", "Burned")
      Sign("arrow.right")
      Fact(.topic(.weight), "−\(0.45.formatted()) kg", "A week", .less)
    }.padding(.vertical, 4)
  }
}

struct GoalChart: View {
  var body: some View {
    Chart {
      ForEach(Model.weight) {
        LineMark(
          x: .value("Day", $0.date), y: .value("Trend", $0.trend), series: .value("", "trend"))
      }
      .foregroundStyle(Color.cyan).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
      ForEach(Model.forecast) {
        LineMark(
          x: .value("Day", $0.date), y: .value("Forecast", $0.value), series: .value("", "forecast")
        )
      }
      .foregroundStyle(.secondary).lineStyle(.init(lineWidth: 2, dash: [3, 5]))
      PointMark(x: .value("Day", Model.forecast[1].date), y: .value("Goal", 85)).foregroundStyle(
        .clear
      )
      .annotation(position: .overlay) { Image(systemName: "flag.fill").font(.subheadline) }
      PointMark(x: .value("Day", Date.now), y: .value("Now", 90.2)).foregroundStyle(Color.cyan)
        .symbolSize(100)
        .annotation(position: .topTrailing) {
          Text(90.2.formatted()).font(.sans(17, .body, bold: true))
        }
    }
    .chartYScale(domain: 84...96).chartYAxis(.hidden)
    .chartXAxis {
      AxisMarks(values: .stride(by: .month)) {
        AxisValueLabel(format: .dateTime.month(.abbreviated)).font(.sans(12, .caption))
      }
    }
    .frame(height: 130)
  }
}

struct Training: View {
  private let store = Store.shared
  @Environment(\.dynamicTypeSize) private var size
  @State private var picked = UserDefaults.standard.string(forKey: "muscle") ?? "Chest"
  @State private var choosing = false
  @State private var placing = false
  @State private var path = NavigationPath()
  private var muscle: Muscle { Muscle.all.first { $0.name == picked } ?? Muscle.all[0] }
  var body: some View {
    let rested = store.log.rested(at: .now)
    NavigationStack(path: $path) {
      List {
        Section {
          if Shown.body.isOn {
            Stage(
              Dictionary(
                uniqueKeysWithValues: Muscle.all.flatMap(\.parts).map {
                  ($0, Color.gray.mix(with: .go, by: 0.1 + rested[$0, default: 1] * 0.9))
                }), edge: muscle.parts, turn: muscle.isBehind ? 2.75 : 0.35
            ) { name, _ in
              if let hit = Muscle.all.first(where: { $0.parts.contains(name) }) {
                withAnimation { picked = hit.name }
              }
            }.frame(height: 280).padding(.horizontal, 36).padding(.vertical, 24).listRowInsets(
              .horizontal, 0
            ).listRowSeparator(.hidden)
              .listRowInsets(.vertical, 0)
          }
          MuscleGrid {
            ForEach(Muscle.trained) { muscle in
              Choice(.muscle(muscle.name), muscle.name, isOn: picked == muscle.name) {
                picked = muscle.name
              }
            }
          }.listRowSeparator(.hidden)
        }.listRowBackground(Color.clear)
        MuscleFacts(muscle: muscle)
        Section {
          GoalRow { choosing = true }
          Button {
            placing = true
          } label: {
            HStack(spacing: 14) {
              Icon(.symbol(store.log.spot.kind.symbol, .go), size: 40)
              VStack(alignment: .leading, spacing: 1) {
                Text("Place").font(.sans(13, .caption)).foregroundStyle(.secondary)
                Text(store.log.spot.name).fontWeight(.medium)
              }
              Spacer()
              Sign("chevron.right")
            }.contentShape(.rect)
          }.buttonStyle(.plain)
        }
        Week()
      }
      .listSectionSpacing(22)
      .navigationTitle("Training")
      .opensExercises()
      .sheet(isPresented: $choosing) { GoalPage() }
      .sheet(isPresented: $placing) { SpotList() }
      .task {
        await Library.shared.load()
        let start = UserDefaults.standard
        if start.string(forKey: "goal") != nil { choosing = true }
        if start.string(forKey: "place") != nil { placing = true }
        if let id = start.string(forKey: "exercise"), let exercise = Library.shared.byID[id] {
          path.append(Place.exercise(exercise))
        } else if let muscle = start.string(forKey: "library") {
          path.append(Place.library(muscle == "all" ? nil : muscle))
        }
      }
    }
  }
}
/// What the training is for, and the way to change it.
struct GoalRow: View {
  var open: () -> Void
  @Environment(\.dynamicTypeSize) private var size
  private let store = Store.shared
  var body: some View {
    let aim = store.log.aim
    let first = Area.allCases.filter(aim.areas.contains).map(\.name)
    Button(action: open) {
      HStack(spacing: 14) {
        Icon(.symbol(aim.goal.symbol, .go), size: 40)
        VStack(alignment: .leading, spacing: 1) {
          Text("Goal").font(.sans(13, .caption)).foregroundStyle(.secondary)
          Text(aim.name).fontWeight(.medium)
          if store.log.isNew {
            Text("First: \(first.formatted(.list(type: .and)).lowercased())")
              .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
          if size.isAccessibilitySize { optimize.padding(.top, 6) }
        }
        Spacer()
        if !size.isAccessibilitySize { optimize }
        Sign("chevron.right")
      }.contentShape(.rect)
    }.buttonStyle(.plain)
  }
  @ViewBuilder private var optimize: some View {
    if !store.isOptimized(store.log.aim) {
      Label {
        Text("Optimize").fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.5)
      } icon: {
        if !size.isAccessibilitySize {
          Image(systemName: "target").foregroundStyle(Color.go)
        }
      }.labelIconToTitleSpacing(6).padding(.horizontal, 12).padding(.vertical, 6)
        .background(.primary.opacity(0.08), in: .capsule)
    }
  }
}
/// One group of muscles: when it can be trained, how much it has been, and whether it is stronger.
struct MuscleFacts: View {
  var muscle: Muscle
  private let store = Store.shared
  @State private var at: Date?
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let log = store.log
    let ready = muscle.rested(log)
    let sets = Int(muscle.sets(log))
    // The plan gives no number for what mostly helps.
    let goal = Muscle.trained.contains { $0.name == muscle.name } ? muscle.goal(log) : nil
    let lift = log.mainLift(of: muscle.parts)
    let best = lift.map { log.history(of: $0.id).filter { $0.date > .now - 56 * 86_400 } } ?? []
    // Rest comes back at the same pace it is counted with.
    let hours = ready >= 0.8 ? 0 : 36 * log2((1 - ready) / 0.2) * 0.693
    Section {
      Text(muscle.name).font(.sans(28, .title, bold: true)).contentTransition(.opacity)
        .listRowSeparator(.hidden)
      Facts {
        Fact(
          .symbol(
            ready >= 0.8
              ? "battery.100percent" : ready > 0.4 ? "battery.50percent" : "battery.25percent",
            ready >= 0.8 ? .go : .yellow), hours == 0 ? "Now" : "In \(Int(hours.rounded(.up))) h",
          "Rested")
        Fact(
          .symbol("repeat", .go), "\(sets)",
          goal.map { "of \($0.lowerBound)–\($0.upperBound) sets" } ?? "Sets in 7 days",
          goal.map { sets > $0.upperBound ? .more : sets < $0.lowerBound ? .less : .good })
        if best.count > 1 {
          let more = Int((best.last!.strength - best.first!.strength).rounded())
          Fact(
            .symbol("chart.line.uptrend.xyaxis", .go), "\(more > 0 ? "+" : "")\(more) kg",
            "8 weeks")
        }
      }.listRowSeparator(.hidden)
      if let lift, best.count > 1 {
        chart(lift, best)
      } else {
        Text("Strength shows here after two sessions.").foregroundStyle(.secondary)
      }
      NavigationLink(value: Place.library(muscle.name)) {
        Label("Exercises", systemImage: "list.bullet")
      }
    }
    .onChange(of: muscle.name) { at = nil }
  }
  private func chart(_ lift: Lift, _ best: [Exposure]) -> some View {
    let near =
      at.flatMap { at in
        best.min { abs($0.date.distance(to: at)) < abs($1.date.distance(to: at)) }
      } ?? best.last!
    let values = best.map(\.strength)
    return VStack(alignment: .leading, spacing: 10) {
      HStack {
        VStack(alignment: .leading, spacing: 1) {
          Text(lift.name)
          Text("Estimated best, once").font(.sans(13, .caption)).foregroundStyle(.secondary)
        }
        Spacer()
        Text("\(Int(near.strength.rounded())) kg").font(.sans(17, .body, bold: true))
          .contentTransition(.numericText())
      }
      Chart(best, id: \.date) { one in
        LineMark(x: .value("Date", one.date), y: .value("kg", one.strength))
          .foregroundStyle(Color.go).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
        if one.date == near.date {
          PointMark(x: .value("Date", one.date), y: .value("kg", one.strength))
            .foregroundStyle(Color.go).symbolSize(110)
        }
      }
      .chartXSelection(value: $at)
      .chartXAxis {
        AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 1 : 3)) {
          AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
        }
      }
      .chartYScale(domain: (values.min()! * 0.97 - 1)...(values.max()! * 1.03 + 1))
      .chartYAxis {
        AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 2 : 3)) {
          AxisGridLine()
          AxisValueLabel().font(.sans(12, .caption))
        }
      }
      .frame(height: size.isAccessibilitySize ? 220 : 140)
    }
  }
}
/// The last seven days against what the program gives, and the sessions around today.
struct Week: View {
  private let store = Store.shared
  @ScaledMetric(relativeTo: .subheadline) private var line = 22
  var body: some View {
    let log = store.log
    let done = log.workouts.filter { $0.began > .now - 7 * 86_400 }
    let sets = done.reduce(0) { $0 + $1.sets }
    let all = log.plans.flatMap(\.parts).filter { $0.way != .stretch }.reduce(0) { $0 + $1.sets }
    Section {
      HStack(spacing: 10) {
        VStack(alignment: .leading, spacing: 0) {
          ForEach(Muscle.trained) { muscle in
            Text(muscle.name).font(.sans(15, .subheadline)).lineLimit(1)
              .frame(maxHeight: .infinity)
          }
        }.fixedSize(horizontal: true, vertical: false).accessibilityHidden(true)
        Chart(Muscle.trained) { muscle in
          let goal = muscle.goal(log)
          let sets = muscle.sets(log)
          BarMark(
            xStart: .value("From", goal.lowerBound), xEnd: .value("To", goal.upperBound),
            y: .value("Muscle", muscle.name), height: 24
          ).foregroundStyle(.primary.opacity(0.13)).cornerRadius(6)
          BarMark(
            xStart: .value("Zero", 0), xEnd: .value("Sets", sets),
            y: .value("Muscle", muscle.name), height: 10
          ).foregroundStyle(Int(sets) >= goal.lowerBound ? Color.go : Color.secondary)
            .cornerRadius(5)
        }
        .chartYAxis(.hidden).chartXAxis(.hidden)
        .chartYScale(domain: Muscle.trained.map(\.name))
      }.frame(height: max(330, line * Double(Muscle.trained.count))).listRowSeparator(.hidden)
      let days = HStack(alignment: .top) {
        ForEach(done.suffix(3)) { workout in
          session(
            workout.groups.first ?? "Chest",
            workout.began.formatted(.dateTime.weekday(.abbreviated)), isDone: true)
        }
        ForEach(0..<(5 - min(3, done.count)), id: \.self) { step in
          let plan = (log.nextPlan + step) % log.plans.count
          let part = log.parts(of: plan)[0]
          session(
            Library.shared.byID[part.id].map { Lift($0).group } ?? "Chest",
            step == 0 ? "Next" : "", isDone: false)
        }
      }
      ViewThatFits(in: .horizontal) {
        days
        ScrollView(.horizontal) { days }.scrollIndicators(.hidden)
      }
    } header: {
      Head("calendar", "7 days", "\(sets) of \(all) sets")
    }
  }
  private func session(_ group: String, _ day: String, isDone: Bool) -> some View {
    VStack(spacing: 6) {
      Icon(.muscle(group), size: 46, status: isDone ? .good : nil)
        .opacity(isDone || !day.isEmpty ? 1 : 0.55)
      Text(day).font(.sans(13, .caption)).foregroundStyle(.secondary)
    }.frame(maxWidth: .infinity).accessibilityElement(children: .ignore)
      .accessibilityLabel("\(group), \(isDone ? day + ", done" : day.isEmpty ? "later" : "next")")
  }
}

struct Food: View {
  @Environment(Model.self) private var model
  @State private var adding = ProcessInfo.processInfo.arguments.contains("-add")
  private let week: [(String, Int, Int)] = [
    ("Tue", 2410, 2480), ("Wed", 2260, 2280), ("Thu", 2470, 2480), ("Fri", 2690, 2480),
    ("Sat", 2170, 2175), ("Sun", 2170, 2175),
  ]
  var body: some View {
    NavigationStack {
      List {
        if Shown.calories.isOn || Shown.nutrients.isOn {
          Section {
            VStack(alignment: .leading, spacing: 16) {
              if Shown.calories.isOn {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                  Text(model.kcalLeft, format: .number).font(.sans(52, .largeTitle, bold: true))
                    .contentTransition(.numericText())
                  Text("kcal left").foregroundStyle(.secondary)
                  Spacer()
                  HStack(spacing: 6) {
                    Icon(.topic(.training), size: 28)
                    Text("+200").font(.sans(15, .subheadline, bold: true))
                  }
                  .accessibilityElement(children: .ignore).accessibilityLabel(
                    "200 more, because you train today")
                }
              }
              if Shown.nutrients.isOn {
                HStack(spacing: 16) {
                  macro("Protein", model.proteinLeft, 175)
                  macro("Carbs", 118, 280)
                  macro("Fat", 41, 73)
                }
              }
            }.listRowSeparator(.hidden)
          }
        }
        Section {
          ForEach(meals) { meal in
            let planned = model.next.contains { $0.id == meal.id }
            step(meal, planned)
          }
        } header: {
          Head("clock", "Today")
        }
        if Shown.calories.isOn {
          Section {
            Chart {
              ForEach(week, id: \.0) { day, eaten, target in
                BarMark(x: .value("Day", day), y: .value("Eaten", eaten), width: 22).foregroundStyle(
                  day == "Fri" ? Color.yellow : Color.secondary.opacity(0.6)
                ).cornerRadius(5)
                RectangleMark(
                  x: .value("Day", day), y: .value("Target", target), width: 34, height: 3
                ).foregroundStyle(.primary)
              }
              BarMark(x: .value("Day", "Now"), y: .value("Eaten", 2480 - model.kcalLeft), width: 22)
                .foregroundStyle(Color.orange).cornerRadius(5)
              RectangleMark(x: .value("Day", "Now"), y: .value("Target", 2480), width: 34, height: 3)
                .foregroundStyle(.primary)
            }
            .chartYAxis(.hidden).chartXAxis {
              AxisMarks { AxisValueLabel().font(.sans(12, .caption)) }
            }.frame(height: 150).listRowSeparator(.hidden)
            HStack {
              Fact(.topic(.food), "+210", "Fri", .more)
              Sign("arrow.right")
              Fact(.topic(.food), "−105", "Sat", .less)
              Fact(.topic(.food), "−105", "Sun", .less)
              if Shown.weight.isOn {
                Sign("arrow.right")
                Fact(.topic(.weight), "On pace", "Week", .good)
              }
            }
          } header: {
            Head("calendar", "Week")
          }
        }
      }
      .listSectionSpacing(22)
      .navigationTitle("Food").navigationSubtitle("Example")
      .toolbar {
        Button("Scan", systemImage: "barcode.viewfinder") {}.tint(.primary)
        Button("Add food", systemImage: "plus") { adding = true }.tint(.primary)
      }
      .sheet(isPresented: $adding) { AddFood().environment(model) }
    }
  }
  private var meals: [Meal] { model.next.reversed() + model.eaten }
  private func step(_ meal: Meal, _ planned: Bool) -> some View {
    Step(
      mark: .meal(meal.food), time: meal.time, name: meal.name, solid: !planned,
      first: meal.id == meals.first?.id, last: meal.id == meals.last?.id,
      status: planned ? nil : .good
    ) {
      if Shown.calories.isOn {
        Text("\(meal.kcal)").monospacedDigit().foregroundStyle(planned ? .secondary : .primary)
      }
      if planned { LogButton { model.log(meal) } }
    }
    .swipeActions { Button("Swap", systemImage: "arrow.left.arrow.right") {} }
  }
  private func macro(_ name: String, _ left: Int, _ all: Int) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(alignment: .firstTextBaseline) {
        Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        Spacer(minLength: 0)
        Text("\(left)").font(.sans(17, .body, bold: true))
      }
      ProgressView(value: Double(all - left), total: Double(all)).tint(.orange)
    }.accessibilityElement(children: .ignore).accessibilityLabel("\(name), \(left) grams left")
  }
}

/// What is usually eaten at this hour comes first. Searching is for the rest.
struct AddFood: View {
  @Environment(Model.self) private var model
  @Environment(\.dismiss) private var dismiss
  @State private var search = ""
  private static let usual = [
    Meal(time: "Now", food: .snack, name: "Skyr and banana", kcal: 260, protein: 24),
    Meal(time: "Now", food: .evening, name: "Cottage cheese and berries", kcal: 230, protein: 26),
    Meal(time: "Now", food: .lunch, name: "Chicken wrap", kcal: 620, protein: 44),
  ]
  private static let rest = [
    Meal(time: "Now", food: .breakfast, name: "Oatmeal with milk", kcal: 340, protein: 16),
    Meal(time: "Now", food: .dinner, name: "Salmon, potatoes, broccoli", kcal: 690, protein: 46),
    Meal(time: "Now", food: .snack, name: "Protein bar", kcal: 205, protein: 20),
    Meal(time: "Now", food: .snack, name: "Apple", kcal: 80, protein: 0),
  ]
  private var found: [Meal] {
    search.isEmpty
      ? Self.usual : (Self.usual + Self.rest).filter { $0.name.localizedStandardContains(search) }
  }
  var body: some View {
    NavigationStack {
      List {
        Section {
          ForEach(found) { meal in
            HStack(spacing: 12) {
              Icon(.meal(meal.food), size: 44)
              VStack(alignment: .leading, spacing: 2) {
                Text(meal.name).fontWeight(.medium)
                let facts = [
                  Shown.calories.isOn ? "\(meal.kcal) kcal" : nil,
                  Shown.nutrients.isOn ? "\(meal.protein) g protein" : nil,
                ].compactMap(\.self)
                if !facts.isEmpty {
                  Text(facts.joined(separator: ", ")).font(.sans(15, .subheadline))
                    .foregroundStyle(.secondary)
                }
              }
              Spacer()
              LogButton {
                var eaten = meal
                eaten.time = Date.now.formatted(date: .omitted, time: .shortened)
                model.log(eaten)
                dismiss()
              }
            }
          }
        } header: {
          if search.isEmpty { Head("clock.arrow.circlepath", "Usual now") }
        }
      }
      .overlay { if found.isEmpty { ContentUnavailableView.search(text: search) } }
      .searchable(text: $search, prompt: "Food")
      .navigationTitle("Add food").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        ToolbarItem(placement: .primaryAction) {
          Button("Scan", systemImage: "barcode.viewfinder") {}.tint(.primary)
        }
      }
    }
  }
}

struct BodyPage: View {
  @State private var days = 30
  @State private var at: Date?
  private var shown: [Day] { Model.weight.filter { $0.id >= -days } }
  var body: some View {
    let near = at.flatMap { at in
      shown.min { abs($0.date.distance(to: at)) < abs($1.date.distance(to: at)) }
    }
    List {
      if Shown.weight.isOn {
        Section {
          HStack(alignment: .firstTextBaseline) {
            Text("\((near ?? shown.last!).trend, format: .number.precision(.fractionLength(1))) kg")
              .font(.sans(40, .largeTitle, bold: true)).contentTransition(.numericText())
            Spacer()
            if let near {
              Text(near.date, format: .dateTime.day().month(.wide)).foregroundStyle(.secondary)
            } else {
              Label("85 kg", systemImage: "flag.fill").labelIconToTitleSpacing(6).foregroundStyle(
                .secondary)
            }
          }
          Chart {
            ForEach(shown) {
              PointMark(x: .value("Day", $0.date), y: .value("Weight", $0.value)).foregroundStyle(
                .secondary.opacity(0.5)
              ).symbolSize(18)
            }
            ForEach(shown) {
              LineMark(x: .value("Day", $0.date), y: .value("Trend", $0.trend)).foregroundStyle(
                Color.cyan
              ).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
            }
            if let near { RuleMark(x: .value("Day", near.date)).foregroundStyle(.secondary) }
          }
          .chartXSelection(value: $at).chartYScale(domain: .automatic(includesZero: false))
          .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
              AxisGridLine()
              AxisValueLabel().font(.sans(12, .caption))
            }
          }
          .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
              AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
            }
          }
          .frame(height: 190)
          Picker("Period", selection: $days) {
            Text("7 d").tag(7)
            Text("30 d").tag(30)
            Text("90 d").tag(90)
          }.pickerStyle(.segmented)
          if Shown.calories.isOn { Balance() }
        }.listRowSeparator(.hidden)
      }
      if Shown.recovery.isOn {
        Section {
          Chart(Array([7.2, 6.1, 6.8, 5.9, 7.4, 8.1, 7.7].enumerated()), id: \.offset) {
            night, hours in
            BarMark(x: .value("Night", night), y: .value("Hours", hours), width: 22).foregroundStyle(
              night == 6 ? Color.indigo : Color.secondary.opacity(0.6)
            ).cornerRadius(5)
            RuleMark(y: .value("Need", 7.5)).foregroundStyle(.primary).lineStyle(
              .init(lineWidth: 1.5, dash: [3, 4]))
          }.chartXAxis(.hidden).chartXScale(domain: -0.5...6.5).chartYScale(domain: 0...9).chartYAxis
          { AxisMarks(values: [0, 4, 8]) { AxisValueLabel().font(.sans(12, .caption)) } }.frame(
            height: 110)
          HStack {
            Fact(.topic(.sleep), "7:40", "Sleep", .good)
            Fact(.topic(.heart), "54", "Pulse", .good)
            Fact(.symbol("waveform.path.ecg", .pink), "62 ms", "Variation", .good)
            Sign("arrow.right")
            Fact(.topic(.training), "100%", "Weights")
          }
        } header: {
          Head("bed.double.fill", "Recovery", "7 nights")
        }.listRowSeparator(.hidden)
      }
    }
    .listSectionSpacing(22)
    .navigationTitle("Body").navigationSubtitle("Example")
  }
}

/// A swap the app thinks will help. Nothing happens until it is answered.
struct Question: View {
  var change: Change
  private let store = Store.shared
  var body: some View {
    if case .swap(_, let from, let to) = change.kind {
      HStack(spacing: 12) {
        side(from).foregroundStyle(.secondary)
        Sign("arrow.right")
        side(to)
      }.listRowSeparator(.hidden)
      HStack(spacing: 12) {
        Button {
          withAnimation { store.answer(change, .no) }
        } label: {
          Text("Keep").frame(maxWidth: .infinity)
        }.buttonStyle(.bordered).tint(.primary)
        Button {
          withAnimation { store.answer(change, .yes) }
        } label: {
          Label("Swap", systemImage: "arrow.left.arrow.right").frame(maxWidth: .infinity)
        }.buttonStyle(.borderedProminent).foregroundStyle(Color.onGo)
      }.buttonBorderShape(.capsule).controlSize(.large).fontWeight(.medium)
    }
  }
  private func side(_ id: String) -> some View {
    VStack(spacing: 8) {
      if let exercise = Library.shared.byID[id] { ExercisePicture(Lift(exercise), 64) }
      Text(Library.name(id)).font(.sans(15, .subheadline)).fontWeight(.medium)
        .multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
    }.frame(maxWidth: .infinity)
  }
}
/// Something the app changed. It can be undone, and done again.
struct ChangeRow: View {
  var change: Change
  private let store = Store.shared
  private var isOff: Bool { change.answer == .no }
  var body: some View {
    HStack(spacing: 12) {
      Group {
        switch change.kind {
        case .swap(_, let from, let to):
          if let exercise = Library.shared.byID[to] { ExercisePicture(Lift(exercise), 44) }
          VStack(alignment: .leading, spacing: 1) {
            Text(Library.name(from)).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              .strikethrough(change.answer == .yes)
            Text(Library.name(to)).fontWeight(.medium).strikethrough(isOff)
          }
        case .easyWeek(let until):
          Icon(.symbol("leaf.fill", .go), size: 38)
          VStack(alignment: .leading, spacing: 1) {
            Text("Easy week").fontWeight(.medium).strikethrough(isOff)
            Text("Until \(until.formatted(.dateTime.day().month(.wide)))")
              .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
        case .plan(_, let aim, _):
          Icon(.symbol(aim.goal.symbol, .go), size: 38)
          VStack(alignment: .leading, spacing: 1) {
            Text("Optimized to goal").fontWeight(.medium).strikethrough(isOff)
            Text(aim.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
        }
      }.opacity(isOff ? 0.6 : 1)
      Spacer(minLength: 4)
      if canUndo {
        Button(
          isOff ? "Redo" : "Undo",
          systemImage: isOff ? "arrow.uturn.forward" : "arrow.uturn.backward"
        ) {
          withAnimation { store.answer(change, isOff ? .yes : .no) }
        }.labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
      }
    }
  }
  /// A plan stands on the one before it, so only the last can be taken back.
  private var canUndo: Bool {
    guard case .plan = change.kind else { return true }
    return change.id
      == store.log.changes.last {
        if case .plan = $0.kind { true } else { false }
      }?.id
  }
}

struct Changes: View {
  @Environment(\.dismiss) private var dismiss
  private let store = Store.shared
  var body: some View {
    NavigationStack {
      List {
        ForEach(store.log.changes.filter { $0.answer != .waiting }.reversed()) { change in
          Section {
            ChangeRow(change: change)
          } header: {
            HStack {
              Text(change.why)
              Spacer()
              Text(change.date, format: .dateTime.day().month(.abbreviated))
            }.font(.sans(15, .subheadline)).textCase(nil)
          }
        }
        if store.log.changes.allSatisfy({ $0.answer == .waiting }) {
          Text("The app has not changed anything yet.").foregroundStyle(.secondary)
        }
      }
      .listSectionSpacing(18)
      .navigationTitle("Changes").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }
  }
}

/// Where it hurts, and what the app does about it at once.
struct PainSheet: View {
  @Environment(\.dismiss) private var dismiss
  private let store = Store.shared
  @State private var part: String?
  @State private var isLeft: Bool?
  private var known: Pain? { store.log.hurting.first { $0.part == part && $0.isLeft == isLeft } }
  /// Everything in the program that the pain changes.
  private var changed: [(Lift, Pain.Effect)] {
    var seen: Set<String> = []
    return store.log.plans.indices.flatMap(store.log.parts).compactMap { part in
      guard seen.insert(part.id).inserted, let known,
        let lift = Library.shared.byID[part.id].map({ Lift($0, part.way) })
      else { return nil }
      let effect = known.effect(on: lift)
      return effect == .none ? nil : (lift, effect)
    }.sorted { $0.1 > $1.1 }
  }
  private var colours: [String: Color] {
    var colours = Dictionary(
      store.log.hurting.map { ($0.key, Color.red) }, uniquingKeysWith: { first, _ in first })
    if let picked { colours[picked.key] = .red }
    return colours
  }
  private var picked: Pain? {
    part.map { known ?? Pain(part: $0, isLeft: isLeft, level: .mild, at: .now) }
  }
  var body: some View {
    NavigationStack {
      List {
        Section {
          if Shown.body.isOn {
            Stage(colours, turn: 0.4) { muscle, left in
              withAnimation {
                part = muscle
                isLeft = Pain.hasSides(muscle) ? left : nil
              }
            }.frame(height: 280).padding(.horizontal, 36).padding(.vertical, 24).listRowInsets(
              .horizontal, 0)
          } else {
            MuscleGrid {
              ForEach(Muscle.all.flatMap(\.parts) + ["knees", "neck"], id: \.self) { muscle in
                let pain = Pain(part: muscle, level: .mild, at: .now)
                Choice(pain.mark, pain.name, isOn: part == muscle) {
                  part = muscle
                  isLeft = store.log.hurting.first { $0.part == muscle }?.isLeft
                }
              }
            }.padding(.vertical, 12)
          }
        }.listRowBackground(Color.clear).listRowInsets(.vertical, 0)
        if let picked {
          Section {
            if !Shown.body.isOn, Pain.hasSides(picked.part) {
              Picker("Side", selection: $isLeft) {
                Text("Left").tag(true as Bool?)
                Text("Both").tag(nil as Bool?)
                Text("Right").tag(false as Bool?)
              }.pickerStyle(.segmented).listRowSeparator(.hidden)
            }
            HStack(spacing: 8) {
              ForEach(Pain.Level.allCases, id: \.self) { level in
                let isOn = known?.level == level
                Button {
                  withAnimation { store.hurts(picked.part, isLeft: picked.isLeft, level) }
                } label: {
                  Text(level.name).fontWeight(.medium).frame(maxWidth: .infinity, minHeight: 36)
                }
                .buttonStyle(.bordered).tint(isOn ? .red : .primary)
                .accessibilityAddTraits(isOn ? .isSelected : [])
              }
            }.listRowSeparator(.hidden)
            if known?.level == .strong {
              Label("Have it examined.", systemImage: "stethoscope")
            }
            ForEach(changed, id: \.0.id) { lift, effect in
              HStack(spacing: 14) {
                ExercisePicture(lift, 44)
                Text(lift.name)
                Spacer()
                Label(
                  effect == .out ? "Left out" : "Lighter",
                  systemImage: effect == .out ? "minus.circle" : "arrow.down.right"
                ).labelIconToTitleSpacing(6).font(.sans(15, .subheadline))
                  .foregroundStyle(.secondary)
              }
            }
            if let known {
              Button("It is gone", systemImage: "checkmark") {
                withAnimation {
                  store.healed(known)
                  part = nil
                }
              }
            }
          } header: {
            Head("bandage.fill", picked.name, known == nil ? nil : "7 days")
          }
        }
      }
      .navigationTitle(part == nil ? "Where does it hurt?" : "Pain")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) { dismiss() } }
      }
      .onAppear {
        if let first = store.log.hurting.first { (part, isLeft) = (first.part, first.isLeft) }
      }
    }
  }
}

/// Every icon there is, for looking at them together.
struct IconSheet: View {
  var body: some View {
    NavigationStack {
      List {
        Section("One symbol, one colour") {
          grid(Topic.allCases.map { (.topic($0), $0.rawValue.capitalized, nil) })
        }
        Section("Exercises show the muscle") {
          grid(
            (Muscle.all.map(\.name) + ["Knees"]).map {
              (.muscle($0), $0, nil)
            })
        }
        Section("Food shows the meal") {
          grid(
            [Meals.breakfast, .lunch, .snack, .dinner, .evening].map {
              (.meal($0), $0.rawValue.capitalized, nil)
            })
        }
        Section("State has its own shape") {
          grid([
            (.topic(.sleep), "Good", .good), (.muscle("Lower back"), "Near limit", .near),
            (.topic(.food), "Less", .less), (.topic(.food), "More", .more),
          ])
        }
      }.navigationTitle("Icons").navigationBarTitleDisplayMode(.inline)
    }
  }
  private func grid(_ all: [(Mark, String, Status?)]) -> some View {
    LazyVGrid(columns: Array(repeating: GridItem(), count: 4), spacing: 14) {
      ForEach(all, id: \.1) { mark, name, status in
        VStack(spacing: 6) {
          Icon(mark, size: 52, status: status)
          Text(name).font(.caption).foregroundStyle(.secondary)
        }
      }
    }.padding(.vertical, 6)
  }
}
