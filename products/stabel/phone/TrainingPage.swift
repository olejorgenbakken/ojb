import Charts
import SwiftUI

let sketch = UserDefaults.standard.string(forKey: "sketch") ?? ""

private struct ImportedSession: View {
  @Binding var showing: Bool
  @State private var selected: Set<Area> = sketch.hasPrefix("ask-") ? [] : [.chest, .shoulders, .triceps]
  private var question: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Which muscles were trained?").font(.headline)
      Text("Adds to muscle rest and this week's sets").font(.subheadline).foregroundStyle(.secondary)
    }.fixedSize(horizontal: false, vertical: true)
  }
  private func choose(_ area: Area) {
    if !selected.insert(area).inserted { selected.remove(area) }
  }
  var body: some View {
    if sketch.hasSuffix("-A") {
      Section {
        question
        MuscleGrid {
          ForEach(Area.allCases, id: \.self) { area in
            Choice(.muscle(area.name), area.name, isOn: selected.contains(area)) { choose(area) }
          }
        }
        HStack {
          if selected.isEmpty { Button("Skip") { showing = false } }
          Spacer()
          Button("Done") { showing = false }.disabled(selected.isEmpty)
        }.buttonStyle(.borderless)
      } header: {
        Text("Strength training, today, 60 min")
      }
    } else {
      NavigationStack {
        List {
          Section {
            question
            ForEach(Area.allCases, id: \.self) { area in
              Button { choose(area) } label: {
                HStack {
                  Text(area.name)
                  Spacer()
                  if selected.contains(area) { Image(systemName: "checkmark") }
                }.contentShape(.rect)
              }.buttonStyle(.plain).accessibilityAddTraits(selected.contains(area) ? .isSelected : [])
            }
          } header: {
            Text("Today, 60 min")
          }
        }
        .navigationTitle("Strength training")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          if selected.isEmpty {
            ToolbarItem(placement: .cancellationAction) { Button("Skip") { showing = false } }
          }
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { showing = false }.disabled(selected.isEmpty)
          }
        }
      }
    }
  }
}

/// The session to do now, the body with the one answer for each muscle, and what goes with it.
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
  /// What cannot be done where the session is.
  @State private var missing: [Ask.Missing] = []
  @State private var picking = false
  @State private var inline = ["ask-A", "chosen-A"].contains(sketch)
  @State private var asking = ["ask-B", "chosen-B"].contains(sketch)
  @State private var isWhole = false
  private enum Open: Identifiable {
    case muscle, pain
    var id: Self { self }
  }
  var body: some View {
    measured
      .labelStyle(.row).listSectionSpacing(22)
      .navigationTitle("Training").toolbarTitleDisplayMode(.inlineLarge)
      .onAppear { last = focus ?? last }
      // The next day it is as it was.
      .onChange(of: isEnough) { isWhole = false }
      .task(
        id: (store.workout?.entries.map(\.lift.id) ?? []) + store.log.spot.has.sorted()
          + [store.active == nil ? "" : "on"]
      ) {
        withAnimation { missing = store.missing }
      }
      .task {
        guard ProcessInfo.processInfo.arguments.contains("-pain") else { return }
        try? await Task.sleep(for: .seconds(1.5))
        open(.pain)
      }
      .onChange(of: picking) { if picking { focus = nil } }
      .sheet(isPresented: $picking) { SessionPicker() }
      .sheet(isPresented: $asking) { ImportedSession(showing: $asking) }
      // The page under the sheet can be used, and the sheet does not follow to another one.
      .onChange(of: Model.shared.trainingPath.count) { focus = nil }
      .onDisappear { focus = nil }
      // A session can be opened from outside the app, and covers the screen once the sheet is gone.
      .onChange(of: Model.shared.training) { letGo() }
      .sheet(item: shown, content: page)
  }
  private var isEnough: Bool {
    store.active == nil && store.log.daysAway(at: .now) == nil
      && store.log.hasTrainedEnough(at: .now)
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
      if inline { ImportedSession(showing: $inline) }
      if let problem = store.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      if let workout = store.workout {
        UpNext(workout: workout, isPicking: $picking, isWhole: $isWhole, missing: missing) {
          focus = nil
        }
      }
      if !missing.isEmpty { AskSection(ask: .place(missing)) }
      Hurting()
      Section {
        top
      } header: {
        Head("figure.stand", "Ready to train")
      }.listRowBackground(Color.clear)
      SessionsSection { focus = nil }
      MovementSection()
      if kitchen.isOpen { PatternSection() }
      // It is needed seldom, so it is quiet and last. What hurts is on top, under the session.
      Section {
        Button {
          open(.pain)
        } label: {
          Label("Something hurts", systemImage: "bandage").labelStyle(.titleAndIcon)
            .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
        }.buttonStyle(.plain)
      }.listRowBackground(Color.clear)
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
    case .pain: PainSheet()
    case .muscle:
      let low = PresentationDetent.height(sheet)
      MuscleSheet(muscle: Muscle.trained[focus ?? last]) { focus = nil }
        .presentationDetents(covers || sketch.hasPrefix("week-") ? [.large] : [low, .large])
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

/// How a muscle is, its sets and its rest, then its strength, then its exercises.
private struct MuscleSheet: View {
  var muscle: Muscle, close: () -> Void
  private let store = Store.shared
  @State private var at: Date?
  @Environment(\.dynamicTypeSize) private var size
  /// As wide as the pictures above, so that all the words start on one line.
  @ScaledMetric(relativeTo: .body) private var side = 44.0
  var body: some View {
    let log = store.log
    let lift = log.mainLift(of: muscle.parts)
    let best = lift.map { log.progress(of: $0, until: .now) } ?? []
    // With no session there is nothing to count or draw yet.
    let isEmpty = log.workouts.isEmpty && log.active == nil
    NavigationStack {
      ScrollViewReader { page in
      List {
        Section {
          if ["week-A", "week-B"].contains(sketch) {
            MuscleLine("Resting", "About 33 h left", spoken: "About 33 hours left", isStrong: true) {
              Ring(part: 0.625, symbol: "bed.double.fill", color: .recovery)
            }
          } else {
            state(log)
          }
          if ["week-A", "week-B"].contains(sketch) {
            VStack(alignment: .leading, spacing: 6) {
              MuscleLine("Sets in 7 days", "About 9 of 10", spoken: "About 9 of 10") {
                Ring(part: 0.9, symbol: "repeat", color: .brandText)
              }
              if sketch == "week-B" {
                Text("About 5 sets from other apps").font(.subheadline).foregroundStyle(.secondary)
                  .padding(.leading, size.isAccessibilitySize ? 0 : 56)
              }
            }
            .id("estimate")
          } else if sketch == "week-today" {
            MuscleLine("Sets in 7 days", "4 of 10", spoken: "4 of 10") {
              Ring(part: 0.4, symbol: "repeat", color: .brandText)
            }
          } else {
            sets(log, isEmpty: isEmpty)
          }
        } footer: {
          if sketch == "week-A" { Text("About 5 sets from other apps") }
        }.listRowSeparator(.hidden)
        if !isEmpty {
          Section {
            if let lift, best.count > 1 {
              strength(lift, best)
            } else {
              Text("Strength shows here after two sessions.").foregroundStyle(.secondary)
            }
          }
        }
        Section {
          Button {
            close()
            Model.shared.trainingPath.append(Place.library(muscle.name))
          } label: {
            HStack {
              IconRow(spacing: 12) {
                Image(systemName: "list.bullet").foregroundStyle(.tint)
                  .frame(width: size.isAccessibilitySize ? nil : side).accessibilityHidden(true)
                Text("Exercises")
              }
              Spacer()
              Sign("chevron.right")
            }.contentShape(.rect)
          }.buttonStyle(.plain).accessibilityLabel("\(muscle.name) exercises")
        }
      }
      .contentMargins(.top, 0, for: .scrollContent)
      .task {
        guard size.isAccessibilitySize && ["week-A", "week-B"].contains(sketch) else { return }
        try? await Task.sleep(for: .seconds(2))
        page.scrollTo("estimate", anchor: .top)
      }
      }
      .labelStyle(.row)
      .navigationTitle(muscle.name).toolbarTitleDisplayMode(.inlineLarge)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close, action: close) }
      }
    }
    .onChange(of: muscle.name) { at = nil }
  }
  @ViewBuilder private func state(_ log: Log) -> some View {
    let hours = muscle.hours(log)
    switch muscle.state(log) {
    case .ready: MuscleLine("Ready", isStrong: true) { StateDisc(state: .ready) }
    case .done: MuscleLine("Done", isStrong: true) { StateDisc(state: .done) }
    case .resting: rest(log, hours, isStrong: true)
    case .pain:
      ForEach(log.hurting.filter { muscle.parts.contains($0.part) }, id: \.key) {
        PainRow(pain: $0)
      }
      if hours > 0 { rest(log, hours, isStrong: false) }
    }
  }
  private func rest(_ log: Log, _ hours: Int, isStrong: Bool) -> some View {
    MuscleLine(
      "Resting", "About \(hours) h left",
      spoken: "about \(hours) \(hours == 1 ? "hour" : "hours") left",
      isStrong: isStrong
    ) {
      Ring(
        part: min(1, muscle.rested(log) / Log.isRested), symbol: "bed.double.fill",
        color: .recovery)
    }
  }
  private func sets(_ log: Log, isEmpty: Bool) -> some View {
    let goal = muscle.goal(log)
    let (least, most) = (max(1, goal.lowerBound), goal.upperBound)
    func value(_ dash: String) -> String {
      let range = most > least ? "\(least)\(dash)\(most)" : "\(least)"
      return isEmpty
        ? "\(range) \(most == 1 ? "set" : "sets")" : "\(Int(muscle.sets(log))) of \(range)"
    }
    return MuscleLine(
      isEmpty ? "Weekly goal" : "Sets in 7 days", value("–"), spoken: value(" to ")
    ) {
      Ring(part: muscle.filled(log), symbol: "repeat", color: .brandText)
    }
  }
  private func unit(_ best: [Exposure]) -> String { best.contains { $0.body > 0 } ? "reps" : "kg" }
  private func strength(_ lift: Lift, _ best: [Exposure]) -> some View {
    let near =
      at.flatMap { at in
        best.min { abs($0.date.distance(to: at)) < abs($1.date.distance(to: at)) }
      } ?? best.last!
    let site = store.log.site(of: lift.id, until: .now).map { ", at \($0)" } ?? ""
    return VStack(alignment: .leading, spacing: 12) {
      VStack(alignment: .leading, spacing: 2) {
        Text(lift.name).fontWeight(.medium)
        let line =
          size.isAccessibilitySize
          ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
          : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        line {
          Text("\(Int(near.best.rounded())) \(unit(best))".whole)
            .font(.sans(28, .title, bold: true)).monospacedDigit()
            .contentTransition(.numericText())
          if !size.isAccessibilitySize { Spacer(minLength: 8) }
          if let more = best.gain, let span = best.span {
            // The day stands where the progress was while a finger is on the line. The progress keeps
            // its room, so that the line does not move under the finger.
            Text("\(more > 0 ? "+" : "")\(more) \(unit(best)) in \(span)")
              .fixedSize(horizontal: false, vertical: true)
              .opacity(at == nil ? 1 : 0).accessibilityHidden(at != nil)
              .overlay(alignment: size.isAccessibilitySize ? .topLeading : .topTrailing) {
                if at != nil {
                  Text(near.date, format: .dateTime.day().month(.abbreviated)).fixedSize()
                }
              }.font(.sans(15, .subheadline))
          }
        }
        Text(
          (near.isFromRepsDone
            ? "At least, from reps done"
            : near.body > 0 ? "Estimated repetitions, without a weight" : "Estimated best, once")
            + site
        )
        .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }.accessibilityElement(children: .combine)
      Chart(best, id: \.date) { one in
        LineMark(x: .value("Date", one.date), y: .value(unit(best), one.best))
          .foregroundStyle(Color.brandText).lineStyle(.init(lineWidth: 2.5, lineCap: .round))
          .accessibilityLabel(one.date.formatted(.dateTime.day().month(.wide).year()))
          .accessibilityValue(
            "\(one.isFromRepsDone ? "At least " : "")\(Int(one.best.rounded())) \(unit(best))")
        if one.date == near.date {
          PointMark(x: .value("Date", one.date), y: .value(unit(best), one.best))
            .foregroundStyle(Color.brandText).symbolSize(80)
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
      .chartYScale(domain: best.room)
      .chartYAxis {
        AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 2 : 3)) {
          AxisGridLine()
          AxisValueLabel().font(.sans(12, .caption)).foregroundStyle(Color.grey)
        }
      }
      .frame(height: size.isAccessibilitySize ? 220 : 140)
    }.padding(.vertical, 4)
  }
}

/// One answer about a muscle: a picture, its name and its figure at the end.
private struct MuscleLine<Picture: View>: View {
  /// `spoken` is the figure as VoiceOver says it, without short forms and dashes.
  var name: String, value: String?, spoken: String?, isStrong: Bool
  @ViewBuilder var picture: Picture
  init(
    _ name: String, _ value: String? = nil, spoken: String? = nil, isStrong: Bool = false,
    @ViewBuilder picture: () -> Picture
  ) {
    self.name = name
    self.value = value
    self.spoken = spoken
    self.isStrong = isStrong
    self.picture = picture()
  }
  var body: some View {
    IconRow(spacing: 12) {
      picture
      Ends {
        Text(name).fontWeight(isStrong ? .semibold : .regular)
      } end: {
        if let value { Text(value.whole).foregroundStyle(.secondary).monospacedDigit() }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel([name, spoken].compactMap(\.self).joined(separator: ", "))
  }
}
/// The state, as by the body, in the size of the rings.
private struct StateDisc: View {
  var state: MuscleState
  @ScaledMetric(relativeTo: .body) private var scale = 1.0
  var body: some View { state.badge(44 * min(scale, 1.6)) }
}
/// The system's ring, in the size of the other icons in the list.
private struct Ring: View {
  var part: Double, symbol: String, color: Color
  @State private var natural = 58.0
  @ScaledMetric(relativeTo: .body) private var scale = 1.0
  var body: some View {
    let side = 44 * min(scale, 1.6)
    // The round ends would close a ring that is almost full, and it would look done.
    Gauge(value: part < 1 ? min(part, 0.92) : 1) {
      EmptyView()
    } currentValueLabel: {
      Image(systemName: symbol).foregroundStyle(color)
    }
    .gaugeStyle(.accessoryCircularCapacity).tint(color).fixedSize()
    .onGeometryChange(for: Double.self) {
      $0.size.width
    } action: {
      natural = $0
    }
    .scaleEffect(side / max(1, natural)).frame(width: side, height: side)
  }
}

/// The sessions of the plan, the next one first, and those that were done.
private struct SessionsSection: View {
  /// Closes the sheet for a muscle first.
  var letGo: () -> Void
  private let store = Store.shared
  @State private var shown: Workout?
  var body: some View {
    let log = store.log
    let next = store.next?.plan
    Section {
      ForEach(store.sessions, id: \.plan) { one in
        let hours = one.hours(log)
        Button {
          letGo()
          shown = one
        } label: {
          Ends {
            Text(one.name)
          } end: {
            HStack(spacing: 8) {
              Text(
                one.plan == next ? "Next" : hours == 0 ? "Rested" : "Rested in about \(hours) h"
              ).foregroundStyle(.secondary).monospacedDigit()
              Sign("chevron.right")
            }
          }.contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Opens the exercises")
      }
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
      Head("repeat", "Your sessions")
    }.sheet(item: $shown) { SessionExercises(workout: $0) }
  }
}
/// Training, and the page in it a sketch was started at.
struct TrainingTab: View {
  @Bindable private var model = Model.shared
  @State private var choosing = false
  var body: some View {
    NavigationStack(path: $model.trainingPath) {
      Training().opensPlaces().sheet(isPresented: $choosing) { YourPlan() }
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
