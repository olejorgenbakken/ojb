import Charts
import SwiftUI

/// The body with the one answer for each muscle, the plan, and what goes with it.
struct Training: View {
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @Environment(\.dynamicTypeSize) private var size
  @Environment(\.accessibilityReduceMotion) private var calm
  /// The muscle that is looked at, as its place in `Muscle.trained`.
  @State private var focus = UserDefaults.standard.string(forKey: "muscle").flatMap { name in
    Muscle.trained.firstIndex { $0.name == name }
  }
  /// Stays while the sheet goes away.
  @State private var last = 0
  @State private var room = CGSize(width: 390, height: 640)
  @State private var pause = MuscleStage.Pause()
  /// Another sheet than the one for a muscle, which goes away first.
  @State private var other: Open?
  private enum Open: Identifiable {
    case muscle, goal, pain
    var id: Self { self }
  }
  var body: some View {
    measured
      .labelStyle(.row).listSectionSpacing(22)
      .navigationTitle("Training").toolbarTitleDisplayMode(.inlineLarge)
      .toolbar { Button("Pain", systemImage: "bandage") { open(.pain) }.tint(.primary) }
      .onAppear { last = focus ?? last }
      // The page under the sheet can be used, and the sheet does not follow to another one.
      .onChange(of: Model.shared.trainingPath.count) { focus = nil }
      .onDisappear { focus = nil }
      // A session can be opened from outside the app, and covers the screen once the sheet is gone.
      .onChange(of: Model.shared.training) { letGo() }
      .sheet(item: shown, content: page)
  }
  private var measured: some View {
    ScrollViewReader { page in
      list.onChange(of: focus) {
        guard let focus else { return }
        last = focus
        withAnimation(calm ? nil : .default) { page.scrollTo("muscles", anchor: .top) }
      }
    }
    .onGeometryChange(for: CGSize.self) { page in
      let height = page.size.height + page.safeAreaInsets.bottom
      return CGSize(width: page.size.width, height: height)
    } action: {
      // The sheet keeps the height it came with. The bars can move while it comes.
      if focus == nil || $0.width != room.width { room = $0 }
    }
  }
  private var list: some View {
    List {
      Section { top }.listRowBackground(Color.clear)
      PlanSection { open(.goal) }
      if Shown.recovery.isOn, Health.isThere || kitchen.body.isRecoveryAsked {
        Section { SleepRow() }
      }
      if kitchen.isOpen { PatternSection() }
      Walk()
      CardioSection()
    }.contentMargins(.top, 0, for: .scrollContent)
  }
  /// Nothing here moves when a muscle is chosen, so the row is over the body, where the sheet never is.
  private var top: some View {
    VStack(spacing: 0) {
      MusclePicker(focus: $focus, pause: pause)
      if Shown.body.isOn {
        MuscleBody(
          focus: $focus, height: tall, covered: covers ? 0 : max(0, tall - free), pause: pause)
      }
    }.id("muscles").listRowInsets(.init()).listRowSeparator(.hidden)
  }
  @ViewBuilder private func page(_ open: Open) -> some View {
    switch open {
    case .goal: GoalPage()
    case .pain: PainSheet()
    case .muscle:
      let low = PresentationDetent.height(sheet)
      MuscleSheet(muscle: Muscle.trained[focus ?? last]) { focus = nil }
        .presentationDetents(covers ? [.large] : [low, .large])
        .presentationBackgroundInteraction(covers ? .disabled : .enabled(upThrough: low))
        .presentationDragIndicator(.visible)
    }
  }
  private var shown: Binding<Open?> {
    Binding {
      other ?? (focus == nil ? nil : .muscle)
    } set: {
      if $0 == nil { letGo() }
    }
  }
  private func letGo() { (other, focus) = (nil, nil) }
  private func open(_ sheet: Open) { (other, focus) = (sheet, nil) }
  /// With the largest text the sheet needs the whole screen.
  private var covers: Bool { size.isAccessibilitySize }
  /// How high the picker is, with its margin.
  private static let picker = 104.0
  private var tall: Double { min(460, room.width * 1.18) }
  /// From the bottom of the picker to the bottom of the screen.
  private var under: Double { room.height - Self.picker }
  /// How much of the body is over the sheet.
  private var free: Double { under - high }
  /// How high the sheet is, down to the edge of the screen.
  private var high: Double {
    max(240, under - (Shown.body.isOn ? min(230, max(150, under - 300)) : Self.picker))
  }
  /// The system adds the edge at the bottom to the height it is given.
  private var sheet: Double {
    let window = UIApplication.shared.connectedScenes.lazy
      .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
    return high - (window?.safeAreaInsets.bottom ?? 0)
  }
}

/// The body, with the state of each muscle close to it.
private struct MuscleBody: View {
  @Binding var focus: Int?
  /// `covered` is how much of it the sheet hides, from the bottom, while a muscle is chosen.
  var height: Double, covered: Double, pause: MuscleStage.Pause
  private let store = Store.shared
  @Environment(\.dynamicTypeSize) private var size
  @Environment(\.accessibilityReduceMotion) private var calm
  @State private var marks: [MuscleMark] = []
  @State private var isZoomed = false
  var body: some View {
    let log = store.log
    MuscleStage(
      states: log.states, groups: Muscle.trained.map { Array($0.parts) }, focus: $focus,
      marks: $marks, isZoomed: $isZoomed, icon: size.isAccessibilitySize ? 42 : 30,
      apart: size.isAccessibilitySize ? 52 : 44, covered: covered, pause: pause
    )
    .frame(height: height)
    // The whole body keeps inside this. Up close it goes on past the edge, and is not cut by it.
    .overlay {
      let page = Color(.systemGroupedBackground)
      VStack {
        LinearGradient(colors: [page, page.opacity(0)], startPoint: .top, endPoint: .bottom)
          .frame(height: 16)
        Spacer()
        LinearGradient(colors: [page.opacity(0), page], startPoint: .top, endPoint: .bottom)
          .frame(height: 16)
      }.allowsHitTesting(false)
    }
    .overlay {
      if !marks.isEmpty {
        ZStack {
          // Nearness says what belongs together. The line only helps.
          Path { path in
            for mark in marks {
              path.move(to: mark.on)
              path.addLine(to: mark.at)
            }
          }.stroke(.primary.opacity(0.3), lineWidth: 1).allowsHitTesting(false)
          ForEach(marks, id: \.group) { mark in
            let side = size.isAccessibilitySize ? 42.0 : 30
            Button {
              focus = mark.group
            } label: {
              Muscle.trained[mark.group].state(log).badge(side)
                .frame(width: side + 12, height: side + 12).contentShape(.circle)
            }.buttonStyle(.plain).position(mark.at)
          }
        }.transition(.opacity)
      }
    }
    .animation(calm ? nil : .easeOut(duration: 0.15), value: marks.isEmpty)
    .overlay(alignment: .topTrailing) {
      if isZoomed {
        Button("Show whole body", systemImage: "arrow.down.right.and.arrow.up.left") {
          (focus, isZoomed) = (nil, false)
        }.labelStyle(.iconOnly).buttonStyle(.glass).buttonBorderShape(.circle)
          .controlSize(.large).padding(.horizontal, 14)
      }
    }
    // The picker over it has a button for each muscle.
    .accessibilityElement(children: .ignore)
    .accessibilityAddTraits(.isImage)
    .accessibilityLabel("Body. \(log.summary)")
  }
}

extension Log {
  /// What the body shows. A muscle that mostly helps has no sets of its own in the plan, so it is
  /// only shown while it rests or hurts.
  fileprivate var states: [String: MuscleState] {
    var all: [String: MuscleState] = [:]
    for muscle in Muscle.all {
      let state = muscle.state(self)
      let isTrained = Muscle.trained.contains { $0.name == muscle.name }
      guard isTrained || state == .resting || state == .pain else { continue }
      for part in muscle.parts {
        // Only the part and the side that hurt are marked.
        all[part] = state != .pain ? state : resting(part) ? .resting : nil
      }
    }
    for pain in hurting { all[pain.key] = .pain }
    return all
  }
  private func resting(_ part: String) -> Bool {
    rested(at: .now)[part, default: 1] < Self.isRested
  }
  fileprivate var summary: String {
    let states = Dictionary(grouping: Muscle.trained) { $0.state(self) }
    return [
      (MuscleState.pain, "Hurts"), (.resting, "Resting"), (.done, "Done"), (.ready, "Ready"),
    ].compactMap { state, word in
      states[state].map { "\(word): \($0.map(\.name).formatted(.list(type: .and)))" }
    }.joined(separator: ". ")
  }
}
extension MuscleState {
  /// The icon alone, as it stands by the body.
  fileprivate func badge(_ side: Double) -> some View {
    let status = Status.muscle(self)
    return Image(systemName: status.symbol).font(.system(size: side * 0.5, weight: .heavy))
      .foregroundStyle(status.color.ink).frame(width: side, height: side)
      .background(status.color, in: .circle)
  }
}

/// Every muscle the plans train, always in the same place.
private struct MusclePicker: View {
  @Binding var focus: Int?
  var pause: MuscleStage.Pause
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    if Shown.body.isOn {
      MuscleRow(focus: focus, pause: pause) { all(width: size.isAccessibilitySize ? 172 : 68) }
    } else {
      MuscleGrid { all(width: nil) }.padding(.horizontal, 14)
    }
  }
  private func all(width: CGFloat?) -> some View {
    ForEach(Muscle.trained.indices, id: \.self) { index in
      let isOn = focus == index
      MuscleButton(muscle: Muscle.trained[index], isOn: isOn) { focus = isOn ? nil : index }
        .frame(width: width).id(index)
    }
  }
}
/// One button for each muscle, beside the body. The one that is chosen is brought to the middle.
struct MuscleRow<Buttons: View>: View {
  var focus: Int?, pause: MuscleStage.Pause
  @ViewBuilder var buttons: Buttons
  var body: some View {
    ScrollViewReader { row in
      ScrollView(.horizontal) {
        HStack(alignment: .top, spacing: 2) { buttons }.padding(.horizontal, 14)
      }
      .scrollIndicators(.hidden)
      // Not while it goes to the middle by itself, since the body moves then too.
      .onScrollPhaseChange { _, phase in
        pause.isOn = [.tracking, .interacting, .decelerating].contains(phase)
      }
      .onDisappear { pause.isOn = false }
      .onChange(of: focus) {
        guard let focus else { return }
        withAnimation { row.scrollTo(focus, anchor: .center) }
      }
    }
  }
}
private struct MuscleButton: View {
  var muscle: Muscle, isOn: Bool, pick: () -> Void
  private let store = Store.shared
  var body: some View {
    let log = store.log
    let state = muscle.state(log)
    Button(action: pick) {
      VStack(spacing: 3) {
        Icon(.muscle(muscle.name), size: 46, status: .muscle(state)).padding(3)
          .overlay { if isOn { Circle().stroke(.primary, lineWidth: 2.5) } }
        Text(muscle.name).font(.sans(12, .caption)).oneLine(0.7)
        Text(muscle.short(log)).font(.sans(12, .caption)).monospacedDigit().oneLine(0.7)
          .foregroundStyle(.secondary)
      }.contentShape(.rect)
    }.buttonStyle(.plain)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(muscle.name)
      .accessibilityValue(muscle.long(log))
      .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
      .accessibilityAction(.default, pick)
  }
}

/// What the state of a muscle means, its sets, strength and rest. Pulled up it shows the strength over time.
private struct MuscleSheet: View {
  var muscle: Muscle, close: () -> Void
  private let store = Store.shared
  @State private var at: Date?
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let log = store.log
    let state = muscle.state(log)
    let left = muscle.setsLeft(log)
    let lift = log.mainLift(of: muscle.parts)
    let best = lift.map { log.progress(of: $0, until: .now) } ?? []
    let hours = muscle.hours(log)
    // With no session there is nothing to count or draw yet.
    let isEmpty = log.workouts.isEmpty && log.active == nil
    let isFirst = isEmpty && state == .ready
    NavigationStack {
      List {
        Section {
          VStack(alignment: .leading, spacing: 4) {
            Label {
              Text(isFirst ? "Ready" : words(state, left: left, hours: hours)).fontWeight(.semibold)
            } icon: {
              state.badge(24)
            }
            Text(isFirst ? "The goal is \(count(left)) a week." : meaning(state, left: left))
              .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }.accessibilityElement(children: .combine)
          ForEach(log.hurting.filter { muscle.parts.contains($0.part) }, id: \.key) {
            PainRow(pain: $0)
          }
          if !isEmpty { facts(log, best, hours: hours) }
          Button {
            close()
            Model.shared.trainingPath.append(Place.library(muscle.name))
          } label: {
            HStack {
              Label("\(muscle.name) exercises", systemImage: "list.bullet")
              Spacer()
              Sign("chevron.right")
            }.contentShape(.rect)
          }.buttonStyle(.plain)
        }.listRowSeparator(.hidden)
        if !isEmpty {
          Section {
            if let lift, best.count > 1 {
              chart(lift, best)
            } else {
              Text("Strength shows here after two sessions.").foregroundStyle(.secondary)
            }
          }
        }
      }
      .contentMargins(.top, 0, for: .scrollContent)
      .labelStyle(.row)
      .navigationTitle(muscle.name).toolbarTitleDisplayMode(.inlineLarge)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close, action: close) }
      }
    }
    .onChange(of: muscle.name) { at = nil }
  }
  private func facts(_ log: Log, _ best: [Exposure], hours: Int) -> some View {
    let goal = muscle.goal(log)
    let (least, most) = (max(1, goal.lowerBound), goal.upperBound)
    let sets = most > least ? "\(least)–\(most) sets" : count(least)
    return Facts {
      Fact(.symbol("repeat", .brand), "\(Int(muscle.sets(log)))", "of \(sets)")
      if let more = best.gain {
        Fact(
          .symbol("chart.line.uptrend.xyaxis", .brand),
          "\(more > 0 ? "+" : "")\(more) \(unit(best))", "8 weeks")
      }
      Fact(
        .symbol("bed.double.fill", .recovery), hours == 0 ? "Rested" : "\(hours) h",
        hours == 0 ? "Estimate" : "Until rested")
    }
  }
  private func words(_ state: MuscleState, left: Int, hours: Int) -> String {
    switch state {
    case .ready: "Ready, \(count(left)) left"
    case .done: "Done"
    case .resting: "Resting, \(hours) h left"
    case .pain: "Hurts"
    }
  }
  private func meaning(_ state: MuscleState, left: Int) -> String {
    switch state {
    case .ready: "Rested, and short of the sets in the goal."
    case .done: "Enough sets for the goal in the last 7 days."
    case .resting:
      "Not rested from the last sets yet. This is an estimate."
        + (left > 0 ? " \(count(left)) left once rested." : "")
    case .pain: "Pain is logged here."
    }
  }
  private func count(_ sets: Int) -> String { sets == 1 ? "1 set" : "\(sets) sets" }
  private func unit(_ best: [Exposure]) -> String { best.contains { $0.body > 0 } ? "reps" : "kg" }
  private func chart(_ lift: Lift, _ best: [Exposure]) -> some View {
    let near =
      at.flatMap { at in
        best.min { abs($0.date.distance(to: at)) < abs($1.date.distance(to: at)) }
      } ?? best.last!
    let values = best.map(\.best)
    return VStack(alignment: .leading, spacing: 10) {
      Ends {
        VStack(alignment: .leading, spacing: 1) {
          Text(lift.name)
          Text(
            (near.isFromRepsDone
              ? "At least, from reps done"
              : near.body > 0 ? "Estimated repetitions, without a weight" : "Estimated best, once")
              + (store.log.site(of: lift.id, until: .now).map { ", at \($0)" } ?? "")
          )
          .font(.sans(13, .caption)).foregroundStyle(.secondary)
        }
      } end: {
        VStack(alignment: size.isAccessibilitySize ? .leading : .trailing, spacing: 1) {
          Text("\(Int(near.best.rounded())) \(unit(best))").font(.sans(17, .body, bold: true))
            .contentTransition(.numericText())
          Text(near.date, format: .dateTime.day().month(.abbreviated))
            .font(.sans(13, .caption)).foregroundStyle(.secondary)
        }
      }
      Chart(best, id: \.date) { one in
        LineMark(x: .value("Date", one.date), y: .value(unit(best), one.best))
          .foregroundStyle(Color.brandText).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
          .accessibilityLabel(one.date.formatted(.dateTime.day().month(.wide).year()))
          .accessibilityValue(
            "\(one.isFromRepsDone ? "At least " : "")\(Int(one.best.rounded())) \(unit(best))")
        if one.date == near.date {
          PointMark(x: .value("Date", one.date), y: .value(unit(best), one.best))
            .foregroundStyle(Color.brandText).symbolSize(110)
            .accessibilityHidden(true)
        }
      }
      .accessibilityLabel(
        "\(near.isFromRepsDone ? "Strength from reps done" : "Estimated best") for \(lift.name)"
      )
      .chartXSelection(value: $at)
      .chartXScale(range: .plotDimension(startPadding: 8, endPadding: 8))
      .chartXAxis {
        AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 1 : 3)) {
          AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
            .foregroundStyle(Color.grey)
        }
      }
      .chartYScale(domain: (values.min()! * 0.97 - 1)...(values.max()! * 1.03 + 1))
      .chartYAxis {
        AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 2 : 3)) {
          AxisGridLine()
          AxisValueLabel().font(.sans(12, .caption)).foregroundStyle(Color.grey)
        }
      }
      .frame(height: size.isAccessibilitySize ? 220 : 140)
    }
  }
}

/// What the training is for, the sessions around today, and all of them.
private struct PlanSection: View {
  var choose: () -> Void
  private let store = Store.shared
  var body: some View {
    let log = store.log
    let week = log.workouts.count { $0.began > .now - 7 * 86_400 }
    Section {
      GoalRow(open: choose)
      Days()
      if log.isEasy(at: .now),
        let easy = log.changes.last(where: {
          if case .easyWeek = $0.kind { $0.answer == .yes } else { false }
        })
      {
        ChangeRow(change: easy)
      }
      if !log.workouts.isEmpty {
        NavigationLink(value: Place.sessions) { Label("All sessions", systemImage: "calendar") }
      }
    } header: {
      Head("calendar", "Plan", "\(week == 1 ? "1 session" : "\(week) sessions"), last 7 days")
    }
  }
}
/// The last sessions, and the next ones.
private struct Days: View {
  private let store = Store.shared
  var body: some View {
    let log = store.log
    let done = log.workouts.filter { $0.began > .now - 7 * 86_400 }.suffix(3)
    let days = HStack(alignment: .top) {
      ForEach(done) { workout in
        session(
          workout.groups.first ?? "Chest",
          workout.began.formatted(.dateTime.weekday(.abbreviated)), isDone: true)
      }
      ForEach(0..<(5 - done.count), id: \.self) { step in
        let part = log.parts(of: (log.nextPlan + step) % log.plans.count)[0]
        session(
          Library.shared.byID[part.id].map { Lift($0).group } ?? "Chest",
          step == 0 ? "Next" : "", isDone: false)
      }
    }
    ViewThatFits(in: .horizontal) {
      days
      ScrollView(.horizontal) { days }.scrollIndicators(.hidden)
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
/// What the training is for, and the way to change it.
struct GoalRow: View {
  var open: () -> Void
  @Environment(\.dynamicTypeSize) private var size
  private let store = Store.shared
  @State private var isFitted = true
  /// What the length of a session depends on.
  private struct Key: Hashable {
    var aim: Aim, spot: Spot, sessions: Int, waiting: Int, options: Options?
  }
  var body: some View {
    let aim = store.log.aim
    let first = Area.allCases.filter(aim.areas.contains).map(\.name)
    Button(action: open) {
      HStack(spacing: 14) {
        Icon(.symbol(aim.goal.symbol, .brand), size: 40)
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
      .task(
        id: Key(
          aim: aim, spot: store.log.spot, sessions: store.log.workouts.count,
          waiting: store.log.pending.count, options: store.log.options)
      ) {
        let new = await store.proposal(for: aim).isFitted
        if !Task.isCancelled { isFitted = new }
      }
  }
  @ViewBuilder private var optimize: some View {
    if !isFitted {
      Label {
        Text("Optimize").fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.5)
      } icon: {
        if !size.isAccessibilitySize {
          Image(systemName: "target").foregroundStyle(Color.brandText)
        }
      }.labelIconToTitleSpacing(6).padding(.horizontal, 12).padding(.vertical, 6)
        .background(.primary.opacity(0.08), in: .capsule)
    }
  }
}
/// Training, and the page in it a sketch was started at.
struct TrainingTab: View {
  @Bindable private var model = Model.shared
  @State private var choosing = false
  var body: some View {
    NavigationStack(path: $model.trainingPath) {
      Training().opensPlaces().sheet(isPresented: $choosing) { GoalPage() }
    }
    .task {
      let start = UserDefaults.standard
      if start.string(forKey: "goal") != nil { choosing = true }
      if start.string(forKey: "show") == "sessions" { model.trainingPath.append(Place.sessions) }
      await Library.shared.load()
      if let id = start.string(forKey: "exercise"), let exercise = Library.shared.byID[id] {
        model.trainingPath.append(Place.exercise(exercise))
      } else if let muscle = start.string(forKey: "library") {
        model.trainingPath.append(Place.library(muscle == "all" ? nil : muscle))
      }
    }
  }
}
