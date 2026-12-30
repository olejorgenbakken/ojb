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

/// An icon and its words in two columns, or the icon above them at accessibility sizes, where the
/// words need the whole width.
struct IconRow<Content: View>: View {
  var spacing: CGFloat = 14
  @ViewBuilder var content: Content
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(spacing: spacing))
    layout { content }
  }
}
/// A label in a list, with its icon above the words at accessibility sizes.
struct RowLabel: LabelStyle {
  @Environment(\.dynamicTypeSize) private var size
  func makeBody(configuration: Configuration) -> some View {
    if size.isAccessibilitySize {
      IconRow {
        configuration.icon.foregroundStyle(.tint)
        configuration.title
      }
    } else {
      Label(configuration)
    }
  }
}
extension LabelStyle where Self == RowLabel { static var row: RowLabel { .init() } }

extension String {
  /// Kept on one line, so a figure is never parted from its unit.
  var whole: String { replacing(" ", with: "\u{a0}") }
}

/// Facts side by side, or one under the other at accessibility sizes.
struct Facts<Content: View>: View {
  @ViewBuilder var content: Content
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let stacked = size.isAccessibilitySize
    let layout =
      stacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout())
    layout { content }.environment(\.stacked, stacked)
  }
}

/// Two answers side by side, or one under the other at accessibility sizes, where half the width
/// would split their words.
struct Answers<Content: View>: View {
  @ViewBuilder var content: Content
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
    layout { content }.buttonBorderShape(.capsule).controlSize(.large).fontWeight(.medium)
  }
}

/// What a row is about, and its figure at the end, or under it at accessibility sizes.
struct Ends<Start: View, End: View>: View {
  @ViewBuilder var start: Start
  @ViewBuilder var end: End
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    if size.isAccessibilitySize {
      VStack(alignment: .leading, spacing: 2) {
        start
        end
      }.frame(maxWidth: .infinity, alignment: .leading)
    } else {
      HStack {
        start
        Spacer(minLength: 8)
        end
      }
    }
  }
}

/// A name and its value, with the value in the grey of the app. Set on the rows and not for the
/// whole window: a stepper is one of these too, and its buttons would turn grey.
struct GreyValue: LabeledContentStyle {
  func makeBody(configuration: Configuration) -> some View {
    LabeledContent {
      configuration.content.foregroundStyle(.secondary)
    } label: {
      configuration.label
    }
  }
}

/// An icon, its value, and one word for what it is.
struct Fact: View {
  var mark: Mark, value: String, name: String
  var status: Status?
  @Environment(\.stacked) private var stacked
  init(_ mark: Mark, _ value: String, _ name: String, _ status: Status? = nil) {
    self.mark = mark
    self.value = value.whole
    self.name = name
    self.status = status
  }
  private var words: String {
    switch status {
    case .good: ", fine"
    case .near: ", near the limit"
    case .less: ", less"
    case .more: ", more"
    case .muscle, nil: ""
    }
  }
  var body: some View {
    Group {
      if stacked {
        HStack(spacing: 14) {
          Icon(mark, size: 38, status: status)
          VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            Text(value).font(.sans(17, .body, bold: true)).monospacedDigit()
          }
          Spacer(minLength: 0)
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
    // A header is dimmed already, so the colours are the whole ones and not a step below it.
    Ends {
      HStack(spacing: 8) {
        Image(systemName: icon).font(.body.weight(.medium))
        Text(name).font(.sans(20, .title3, bold: true))
      }.foregroundStyle(Color.primary)
    } end: {
      if let note { Text(note).font(.sans(15, .subheadline)).foregroundStyle(Color.grey) }
    }.textCase(nil)
  }
}
/// One thing in the day, tied to the ones before and after it.
struct Step<Side: View>: View {
  var mark: Mark, time: String?, name: String
  var solid = false, first = false, last = false, status: Status?
  @ViewBuilder var side: Side
  @Environment(\.dynamicTypeSize) private var size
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
          if !last {
            Rectangle().fill(.primary.opacity(0.18)).frame(width: 3).padding(.top, 60)
          }
        }
      Ends {
        title
      } end: {
        side
      }.padding(.vertical, 6).frame(minHeight: 60)
    }
    .listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16)).listRowSeparator(.hidden)
  }
  private var title: some View {
    VStack(alignment: .leading, spacing: 1) {
      Text(name).fontWeight(.medium).lineLimit(size.isAccessibilitySize ? nil : 2)
      if let time {
        Text(time).font(.sans(15, .subheadline)).monospacedDigit().foregroundStyle(.secondary)
      }
    }
  }
}
struct Today: View {
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @AppStorage("foodLater") private var isFoodLater = false
  @State private var pain = false
  @State private var log = false
  @State private var missing: [Ask.Missing] = []
  @State private var choosing = false
  @State private var picking = false
  @State private var path = NavigationPath()
  var body: some View {
    NavigationStack(path: $path) {
      List {
        if let problem = store.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        if let problem = kitchen.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        if let workout = store.workout {
          UpNext(workout: workout, isPicking: $picking, missing: missing) {
            path.append(Place.exercise($0))
          }
        }
        Hurting()
        if kitchen.isOpen {
          DaySoFar { path.append(Place.weight) }
        }
        let asks = Ask.all(missing, isFoodLater: isFoodLater)
        if let first = asks.first {
          AskSection(ask: first, more: asks.count - 1) { log = true }.id(first.id)
        }
        WeekSection { path.append(Place.day($0)) }
      }
      .task(
        id: (store.workout?.entries.map(\.lift.id) ?? []) + store.log.spot.has.sorted()
          + [store.active == nil ? "" : "on"]
      ) {
        withAnimation { missing = store.missing }
      }
      .listSectionSpacing(22)
      .navigationTitle("Today")
      .opensPlaces()
      .toolbar {
        Button("Pain", systemImage: "bandage") { pain = true }.tint(.primary)
        Button("Changes", systemImage: "clock.arrow.circlepath") { log = true }.tint(.primary)
        Button("Settings", systemImage: "gearshape") { choosing = true }.tint(.primary)
      }
      .sheet(isPresented: $choosing) {
        // What was turned on is read from Health, and what was turned off is let go of.
        Task {
          await kitchen.refresh()
          kitchen.review(store.log)
        }
      } content: {
        SettingsPage()
      }
      .sheet(isPresented: $pain) { PainSheet() }
      .sheet(isPresented: $picking) { SessionPicker() }
      .sheet(isPresented: $log) { Changes(missing: missing) }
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
/// The night, the food and the training of this day together, in the order they came, and then what
/// to eat next.
struct DaySoFar: View {
  private enum Event: Identifiable {
    case ate(Serving)
    case trained(Workout)
    var date: Date {
      switch self {
      case .ate(let plate): plate.at
      case .trained(let workout): workout.began
      }
    }
    var id: UUID {
      switch self {
      case .ate(let plate): plate.id
      case .trained(let workout): workout.id
      }
    }
  }
  private let openWeight: () -> Void
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @State private var selected: Serving?
  @State private var logged: [NextMeals.Eaten] = []
  init(openWeight: @escaping () -> Void) { self.openWeight = openWeight }
  var body: some View {
    let diary = kitchen.diary
    let calendar = Calendar.current
    // Food has the weight in its plan.
    let weighs = Shown.weight.isOn && !Shown.food.isOn
    let left =
      Shown.calories.isOn || Shown.nutrients.isOn ? kitchen.remaining(at: .now) : nil
    let night =
      Shown.recovery.isOn
      ? kitchen.body.sleep.days.last { calendar.isDateInToday($0.date) }?.value : nil
    let plates = Shown.food.isOn ? Serving.all(diary.eaten(on: .now)) : []
    let events =
      (plates.filter(\.hasTime).map(Event.ate)
      + store.log.workouts.filter { calendar.isDateInToday($0.began) }.map(Event.trained))
      .sorted { $0.date < $1.date } + plates.filter { !$0.hasTime }.map(Event.ate)
    let next = Shown.food.isOn && diary.isBegun ? kitchen.next() : []
    if left != nil || night != nil || weighs || !events.isEmpty || !next.isEmpty {
      Section {
        if left != nil || night != nil || weighs {
          Facts {
            if let night {
              opens("Sleep", Model.shared.openSleep) {
                Fact(.topic(.sleep), night.hours, "Slept")
              }
            }
            if weighs {
              opens("Weight", openWeight) {
                Fact(.topic(.weight), diary.kg.map { "\($0.weight) kg" } ?? "None", "Weight")
              }
            }
            if let left, Shown.calories.isOn {
              let kcal = left.kcal < 0 ? diary.total(on: .now).kcal : left.kcal
              opens("Food", openFood) {
                Fact(
                  .topic(.food), Int(kcal.rounded()).formatted(),
                  left.kcal < 0 ? "kcal eaten" : "kcal left")
              }
            }
            if let left, Shown.nutrients.isOn {
              opens("Food", openFood) {
                Fact(
                  .symbol("fish.fill", .food), "\(Int(max(0, left.protein).rounded())) g",
                  "Protein left", left.protein < 1 ? .good : nil)
              }
            }
          }.padding(.vertical, 4).listRowSeparator(.hidden)
        }
        ForEach(events) { event in
          let isFirst = event.id == events.first?.id
          let isLast = event.id == events.last?.id
          switch event {
          case .ate(let plate):
            NavigationLink {
              PlatePage(plate)
            } label: {
              Step(
                mark: kitchen.mark(plate), time: plate.timeLabel, name: kitchen.name(plate),
                solid: true, first: isFirst, last: isLast, status: .good
              ) { KcalText(plate.nutrients.kcal) }
            }
          case .trained(let workout):
            NavigationLink {
              SessionPage(id: workout.id)
            } label: {
              Step(
                mark: .topic(.training), time: time(workout.began), name: workout.name, solid: true,
                first: isFirst, last: isLast, status: .good
              ) { Text("\(workout.sets) sets").monospacedDigit() }
            }
          }
        }
        if !next.isEmpty || NextMeals.last(logged) != nil {
          Text("Eat next").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
            .listRowSeparator(.visible, edges: .top).listRowSeparator(.hidden, edges: .bottom)
          NextMeals(next: next, selected: $selected, logged: $logged)
        }
      } header: {
        Head("clock", "The day")
      }.opensMeal($selected)
    }
  }
  private func openFood() { Model.shared.page = .food }
  private func opens(
    _ page: String, _ open: @escaping () -> Void, @ViewBuilder _ fact: () -> some View
  ) -> some View {
    Button(action: open) { fact().contentShape(.rect) }
      .buttonStyle(.plain).accessibilityHint("Opens \(page)")
  }
  private func time(_ date: Date) -> String { date.formatted(date: .omitted, time: .shortened) }
}
/// The sessions in the round, and when what they train is rested. The choice is for this time only.
private struct SessionPicker: View {
  @Environment(\.dismiss) private var dismiss
  private let store = Store.shared
  var body: some View {
    let now = store.next?.plan
    NavigationStack {
      List(store.sessions, id: \.plan) { workout in
        let hours = workout.hours(store.log)
        Button {
          withAnimation { store.pick(workout.plan) }
          dismiss()
        } label: {
          HStack {
            VStack(alignment: .leading, spacing: 2) {
              Text(workout.name).fontWeight(.medium)
              Text("\(workout.minutes) min").foregroundStyle(.secondary)
              Text(hours == 0 ? "Rested" : "Rested in about \(hours) h").foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            if workout.plan == now {
              Image(systemName: "checkmark").foregroundStyle(Color.brandText)
                .accessibilityHidden(true)
            }
          }.contentShape(.rect)
        }.foregroundStyle(.primary)
          .accessibilityAddTraits(workout.plan == now ? .isSelected : [])
      }
      .navigationTitle("Another session").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }.presentationDetents([.medium, .large])
  }
}

/// The session to do now, with everything decided.
struct UpNext: View {
  var workout: Workout
  @Binding var isPicking: Bool
  var missing: [Ask.Missing]
  var open: (Exercise) -> Void
  @Environment(Model.self) private var model
  private let store = Store.shared
  @State private var choosing = false
  @Environment(\.dynamicTypeSize) private var size
  /// The welcome has the same argument, with the kind of place.
  @State private var placing = ["YES", "edit", "new"].contains(
    UserDefaults.standard.string(forKey: "place"))
  @State private var asking = false
  @State private var isWhole = false
  @ScaledMetric(relativeTo: .caption) private var picture: CGFloat = 60
  private func start() {
    store.start()
    model.training = true
  }
  /// Asks first when something has no equipment here.
  private func startButton(_ name: String, _ label: () -> some View) -> some View {
    Button {
      if store.active == nil, !missing.isEmpty { asking = true } else { start() }
    } label: {
      label()
    }.accessibilityLabel(name)
      .confirmationDialog(
        store.question(about: missing.count), isPresented: $asking, titleVisibility: .visible
      ) {
        Button("Swap and start") {
          store.agree(to: missing)
          start()
        }
        Button("Start without swapping", action: start)
      }
  }
  /// Enough is done, so the next session takes little room. A tap on it shows all of it.
  @ViewBuilder private var small: some View {
    Section {
      let today = store.log.workouts.filter { Calendar.current.isDateInToday($0.began) }
      ForEach(today, id: \.id) { done in
        NavigationLink {
          SessionPage(id: done.id)
        } label: {
          IconRow {
            Icon(.topic(.training), size: 44, solid: true, status: .good)
            VStack(alignment: .leading, spacing: 1) {
              Text(done.name).fontWeight(.medium)
              Text("Done today").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }
        }
      }
      // Otherwise it would look like a fault that the card is small.
      if today.isEmpty {
        let count = store.log.sessionsInWeek(to: .now)
        Text(count == 1 ? "1 session in 7 days" : "\(count) sessions in 7 days")
          .foregroundStyle(.secondary)
      }
      IconRow {
        Button {
          withAnimation { isWhole = true }
        } label: {
          VStack(alignment: .leading, spacing: 1) {
            Text("Next: \(workout.name)").fontWeight(.medium)
            reasons.font(.sans(15, .subheadline))
          }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Shows the session")
        startButton("Start") { Text("Start") }.buttonStyle(.bordered).tint(.primary)
      }
    }
  }
  /// Less time is chosen by a tap on it, for this session only.
  @ViewBuilder private func minutes(_ time: Store.Time?) -> some View {
    if let time, !time.less.isEmpty {
      let shown = time.chosen ?? time.whole.minutes
      let chosen = Binding(
        get: { time.chosen },
        set: { minutes in withAnimation { store.shorten(time.whole, to: minutes) } })
      Menu {
        Picker("Time today", selection: chosen) {
          Text("\(time.whole.minutes) min").tag(Int?.none)
          ForEach(time.less.reversed(), id: \.self) { Text("\($0) min").tag(Int?.some($0)) }
        }
      } label: {
        HStack(spacing: 4) {
          Text("\(shown) min".whole)
          Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
        }.padding(.vertical, 4)
      }.buttonStyle(.bordered).buttonBorderShape(.capsule).tint(.primary)
        .accessibilityLabel("\(shown) min")
        .accessibilityHint("Chooses less time today")
    } else {
      Text("\(workout.minutes) min".whole).foregroundStyle(.secondary)
    }
  }
  private static func text(_ time: Store.Time) -> String {
    let out = time.out.isEmpty ? nil : "without \(time.out.formatted(.list(type: .and)))"
    let sets = time.sets == 0 ? nil : "\(time.sets) \(time.sets == 1 ? "set" : "sets") fewer"
    return "Today " + [out, sets].compactMap(\.self).joined(separator: ", and ")
  }
  var body: some View {
    let isEnough = store.log.hasTrainedEnough(at: .now)
    let isSmall = isEnough && store.active == nil && !isWhole && !workout.entries.isEmpty
    Group { if isSmall { small } else { large } }
      // The next day it is as it was.
      .onChange(of: isEnough) { isWhole = false }
  }
  /// What makes this session another than usual, in one line each.
  @ViewBuilder private var reasons: some View {
    if workout.isEasy { Text("Easy week").foregroundStyle(.secondary) }
    if store.active == nil, store.log.isAfterPain(workout, at: .now) {
      Text("Lighter after pain").foregroundStyle(.secondary)
    }
    if store.active == nil, let weeks = store.log.weeksAway(before: workout, at: .now) {
      Text("Lighter after \(weeks) weeks away").foregroundStyle(.secondary)
    }
  }
  @ViewBuilder private var warning: some View {
    let rested = workout.rested(store.log)
    // The sets of the session itself count as tired, so it is not said while it is on.
    if store.active == nil, rested <= 0.8, !store.log.isNew {
      let percent = "\(Int((rested * 100).rounded())) %".whole
      Button {
        isPicking = true
      } label: {
        Label {
          Text("\(workout.leastRested(store.log) ?? "Chest") \(percent) rested")
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
          Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.black, Color.near)
        }.labelIconToTitleSpacing(6).frame(minHeight: 44).contentShape(.rect)
      }.buttonStyle(.plain).accessibilityHint("Shows the other sessions")
    }
  }
  /// The name takes the width it needs, and the minutes stand beside it.
  private var title: some View {
    let isLarge = size.isAccessibilitySize
    let layout =
      isLarge
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    return VStack(alignment: .leading, spacing: 8) {
      layout {
        Text(workout.name).font(.sans(30, .title, bold: true))
          .fixedSize(horizontal: false, vertical: true)
          .frame(maxWidth: .infinity, alignment: .leading)
        if store.active == nil {
          minutes(store.time).fixedSize(horizontal: !isLarge, vertical: true)
        }
      }
      if store.active != nil {
        Text("About \(workout.minutesLeft) min left").foregroundStyle(.secondary)
      }
      reasons
      if store.active == nil {
        let changed = store.log.changedHere(in: workout, Library.shared.byID)
        if changed > 0 {
          Text("\(changed) of \(workout.entries.count) changed for \(store.log.spot.name)")
            .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
      }
      warning
      if store.log.isNew {
        // Everything is rested the first time, so what the session rests on is said instead.
        Button(store.log.aim.name, systemImage: store.log.aim.goal.symbol) { choosing = true }
          .buttonStyle(.bordered).buttonBorderShape(.capsule).tint(.primary)
          .accessibilityLabel("Goal, \(store.log.aim.name)")
          .sheet(isPresented: $choosing) { GoalPage() }
      }
    }
  }
  /// The first exercise with its name, and the rest as pictures to swipe through.
  @ViewBuilder private var exercises: some View {
    if let first = workout.entries.first {
      // Links in the same row share a tap, so buttons open the pages.
      Button {
        show(first)
      } label: {
        FirstExercise(entry: first)
      }.buttonStyle(.plain).listRowSeparator(.hidden)
    }
    if workout.entries.count > 1 {
      ScrollView(.horizontal) {
        HStack(spacing: 4) {
          ForEach(workout.entries.dropFirst(), id: \.lift.id) { entry in
            Button {
              show(entry)
            } label: {
              ExercisePicture(entry.lift, min(picture, 112), isFilled: false).contentShape(.rect)
            }.buttonStyle(.plain).accessibilityLabel(entry.lift.name)
              .accessibilityShowsLargeContentViewer { Text(entry.lift.name) }
          }
        }.scrollTargetLayout()
      }.scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, 20, for: .scrollContent)
        .listRowInsets(.horizontal, 0).listRowSeparator(.hidden)
    }
  }
  private func show(_ entry: Workout.Entry) {
    if let exercise = Library.shared.byID[entry.lift.id] { open(exercise) }
  }
  private var actions: some View {
    let isLarge = size.isAccessibilitySize
    let layout =
      isLarge ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
    let name = store.active == nil ? "Start" : "Continue"
    let spot = store.log.spot
    return layout {
      if !workout.entries.isEmpty {
        startButton(name) {
          Label(name, systemImage: "play.fill")
            .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }.mainButton(.borderedProminent)
      }
      Button {
        placing = true
      } label: {
        // A long name takes half the width at most, and the rest of it is cut.
        Label(spot.name, systemImage: spot.kind.symbol).lineLimit(isLarge ? nil : 1)
          .frame(maxWidth: isLarge ? .infinity : nil).padding(.vertical, 6)
      }.buttonStyle(.bordered).tint(.primary)
        .accessibilityLabel("Place, \(spot.name)").accessibilityHint("Changes the place")
    }.listRowSeparator(.hidden)
  }
  @ViewBuilder private var large: some View {
    Section {
      title.listRowSeparator(.hidden)
      if store.active == nil, let time = store.time, time.chosen != nil {
        Undoable(what: Self.text(time)) { store.shorten(time.whole, to: nil) }
          .listRowSeparator(.hidden)
      }
      if store.active == nil, let made = store.made {
        let changed = "\(made.count) \(made.count == 1 ? "exercise" : "exercises") changed"
        Undoable(what: "\(made.spot.name) added\(made.count == 0 ? "" : ", " + changed)") {
          store.undoMade()
        }.listRowSeparator(.hidden)
      }
      // With large text the exercises would push Start below the edge.
      if size.isAccessibilitySize { actions }
      if workout.entries.isEmpty {
        Text(
          store.log.hurting.isEmpty
            ? "Nothing in this session can be done at \(store.log.spot.name)."
            : "Nothing can be trained without pain now."
        ).foregroundStyle(.secondary)
      } else if store.active == nil {
        exercises
      }
      if !size.isAccessibilitySize { actions }
      if store.active == nil, !store.sessions.isEmpty {
        Button {
          isPicking = true
        } label: {
          Label("Another session", systemImage: "arrow.left.arrow.right")
            .frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
        }.buttonStyle(.plain).listRowSeparator(.hidden)
      }
    }
    .onScene().listRowBackground(SceneColour())
    .sheet(isPresented: $placing) { SpotList() }
  }
}

/// The first exercise of a session, and what the first set of it is.
private struct FirstExercise: View {
  var entry: Workout.Entry
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let lift = entry.lift
    let layout =
      size.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(spacing: 8))
    layout {
      VStack(alignment: .leading, spacing: 4) {
        Text("Starts with").foregroundStyle(.secondary)
        Text(lift.name).font(.sans(20, .title3, bold: true))
          .fixedSize(horizontal: false, vertical: true)
        Group {
          Text(lift.asked(kg: entry.start.kg, reps: entry.start.reps).whole)
          Text(entry.sets == 1 ? "1 set" : "\(entry.sets) sets")
          // The weight is then a guess, and the session says so too.
          if entry.start.isFirst, lift.way != .stretch { Text("First time") }
        }.monospacedDigit().foregroundStyle(.secondary)
      }.frame(maxWidth: .infinity, alignment: .leading)
      ExercisePicture(lift, 160, isFilled: false)
    }.contentShape(.rect).accessibilityElement(children: .combine)
  }
}

/// A swap the app thinks will help. Nothing happens until it is answered.
struct Question: View {
  var change: Change
  private let store = Store.shared
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    if case .swap(_, let from, let to) = change.kind {
      Facts {
        side(from).foregroundStyle(.secondary)
        Sign("arrow.right")
        side(to)
      }.listRowSeparator(.hidden)
      Answers {
        Button {
          withAnimation { store.answer(change, .no) }
        } label: {
          Text("Keep").frame(maxWidth: .infinity)
        }.buttonStyle(.bordered).tint(.primary)
        Button {
          withAnimation { store.answer(change, .yes) }
        } label: {
          Label("Swap", systemImage: "arrow.left.arrow.right").frame(maxWidth: .infinity)
        }.mainButton(.borderedProminent)
      }
    }
  }
  private func side(_ id: String) -> some View {
    let stacked = size.isAccessibilitySize
    return VStack(alignment: stacked ? .leading : .center, spacing: 8) {
      if let exercise = Library.shared.byID[id] { ExercisePicture(Lift(exercise), 64) }
      let name = Text(Library.name(id)).font(.sans(15, .subheadline)).fontWeight(.medium)
      if stacked {
        name.fixedSize(horizontal: false, vertical: true)
      } else {
        name.multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
      }
    }.frame(maxWidth: .infinity, alignment: stacked ? .leading : .center)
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
            if let place = store.log.choices.first(where: { $0.id == change.place }) {
              Text("At \(place.name)").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }
        case .easyWeek(let until):
          Icon(.symbol("leaf.fill", .brand), size: 38)
          VStack(alignment: .leading, spacing: 1) {
            Text("Easy week").fontWeight(.medium).strikethrough(isOff)
            Text("Until \(until.formatted(.dateTime.day().month(.wide)))")
              .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
        case .plan(_, let aim, _):
          Icon(.symbol(aim.goal.symbol, .brand), size: 38)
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
  var missing: [Ask.Missing] = []
  @Environment(\.dismiss) private var dismiss
  @AppStorage("foodLater") private var isFoodLater = false
  private enum One: Identifiable {
    case training(Change)
    case food(Shift)
    var id: UUID {
      switch self {
      case .training(let change): change.id
      case .food(let shift): shift.id
      }
    }
    var date: Date {
      switch self {
      case .training(let change): change.date
      case .food(let shift): shift.date
      }
    }
    var why: String {
      switch self {
      case .training(let change): change.why
      case .food(let shift): shift.reason.name
      }
    }
  }
  private var all: [One] {
    (Store.shared.log.changes.filter { $0.answer != .waiting && $0.isGone != true }.map(
      One.training)
      + (Shown.food.isOn ? Kitchen.shared.diary.shifts : []).map(One.food)).sorted {
        $0.date > $1.date
      }
  }
  var body: some View {
    let waiting = Ask.all(missing, isFoodLater: isFoodLater).filter(\.isWaiting)
    NavigationStack {
      List {
        ForEach(waiting) { AskSection(ask: $0) }
        ForEach(all) { one in
          Section {
            switch one {
            case .training(let change): ChangeRow(change: change)
            case .food(let shift): ShiftRow(shift: shift)
            }
          } header: {
            HStack {
              Text(one.why)
              Spacer()
              Text(one.date, format: .dateTime.day().month(.abbreviated))
            }.font(.sans(15, .subheadline)).textCase(nil)
          }
        }
        if all.isEmpty, waiting.isEmpty {
          Text("The app has not changed anything yet.").foregroundStyle(.secondary)
        }
      }
      .listSectionSpacing(18)
      .opensPlaces()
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
  /// What can hurt: each side first, since a tap on the body means a side, and then all of the part.
  private static let parts = Muscle.all.flatMap(\.parts) + ["knees", "neck"]
  private static let places: [(part: String, isLeft: Bool?)] =
    parts.filter { Pain.hasSides($0) }.flatMap { [($0, true), ($0, false)] } + parts.map { ($0, nil) }
  private static let keys = places.map {
    [Pain(part: $0.part, isLeft: $0.isLeft, level: .mild, at: .now).key]
  }
  private var states: [String: MuscleState] {
    let all = store.log.hurting + [picked].compactMap(\.self)
    return Dictionary(all.map { ($0.key, .pain) }, uniquingKeysWith: { first, _ in first })
  }
  /// The place that is chosen, as its number in `places`.
  private var place: Binding<Int?> {
    Binding {
      Self.places.firstIndex { $0.part == part && $0.isLeft == isLeft }
    } set: { new in
      let new = new.map { Self.places[$0] }
      withAnimation(calm ? nil : .default) { (part, isLeft) = (new?.part, new?.isLeft) }
    }
  }
  @Environment(\.dynamicTypeSize) private var size
  @Environment(\.accessibilityReduceMotion) private var calm
  @State private var pause = MuscleStage.Pause()
  @State private var isZoomed = false
  @State private var room = 640.0
  /// How high the body is while nothing is chosen.
  @State private var tall: Double?
  #if OWN
    @State private var warning: Pain?
    @State private var which: Pain?
    @ViewBuilder private func questions(_ pain: Pain) -> some View {
      Button("Is any of this true?") { warning = pain }
      if pain.answers?.warning?.isTrue == false, pain.level != .strong, !store.lifts(using: pain).isEmpty {
        Button("Which of these hurt?") { which = pain }
      }
      if let advice = pain.advice(at: .now) { Text(PainWords.text(advice)) }
    }
  #endif
  private var picked: Pain? {
    part.map { known ?? Pain(part: $0, isLeft: isLeft, level: .mild, at: .now) }
  }
  var body: some View {
    NavigationStack {
      Group {
        if Shown.body.isOn { onBody } else { inList }
      }
      #if OWN
        .navigationDestination(item: $warning) { PainWarning(pain: $0) { dismiss() } }
        .navigationDestination(item: $which) { PainWhich(pain: $0) { dismiss() } }
      #endif
      .navigationTitle(part == nil ? "Where does it hurt?" : "Pain")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) { dismiss() } }
      }
      .onAppear {
        // Not when it comes back from a question about another one.
        if part == nil, let first = store.log.hurting.first { (part, isLeft) = (first.part, first.isLeft) }
      }
    }
  }
  /// The body has the page to itself. When a part is chosen, what is under it comes up over the body,
  /// which goes in on the part in what is left.
  private var onBody: some View {
    let isSmall = part != nil
    let small = room * (size.isAccessibilitySize ? 0.28 : 0.36)
    let tall = max(small, tall ?? room - 140)
    return VStack(spacing: 0) {
      Color.clear.frame(maxHeight: isSmall ? small : .infinity).allowsHitTesting(false)
        .onGeometryChange(for: Double.self) {
          $0.size.height
        } action: {
          if !isSmall { self.tall = $0 }
        }
      VStack(spacing: 0) {
        #if OWN
          if !isSmall {
            Text(PainWords.chestFirst).frame(maxWidth: .infinity, alignment: .leading)
              .padding(.horizontal, 20).padding(.top, 8)
          }
        #endif
        MuscleRow(focus: Self.parts.firstIndex { $0 == part }, pause: pause) {
          ForEach(Self.parts.indices, id: \.self) { index in
            choice(Self.parts[index]).frame(width: size.isAccessibilitySize ? 172 : 68).id(index)
          }
        }.padding(.vertical, 8)
        if isSmall {
          List {
            chest
            questions
          }.contentMargins(.top, 8, for: .scrollContent)
        }
      }
      .background(Self.page)
      .overlay(alignment: .top) {
        // Up close the body goes on past the edge, and is not cut by it.
        LinearGradient(
          colors: [Self.page.opacity(0), Self.page], startPoint: .top, endPoint: .bottom
        ).frame(height: 16).offset(y: -16).allowsHitTesting(false)
      }
    }
    .background(alignment: .top) {
      MuscleStage(
        states: states, groups: Self.keys, focus: place, isZoomed: $isZoomed, icon: 0,
        covered: tall - small, pause: pause
      ).frame(height: tall)
    }
    .background(Self.page)
    .onGeometryChange(for: Double.self) {
      $0.size.height
    } action: {
      room = $0
    }
  }
  private static let page = Color(.systemGroupedBackground)
  private var inList: some View {
    List {
      chest
      MuscleGrid {
        ForEach(Self.parts, id: \.self) { choice($0) }
      }.padding(.vertical, 12).listRowBackground(Color.clear).listRowInsets(.vertical, 0)
      questions
    }
  }
  private func choice(_ muscle: String) -> some View {
    let pain = Pain(part: muscle, level: .mild, at: .now)
    return Choice(pain.mark, pain.name, isOn: part == muscle) {
      let isOn = part == muscle
      part = isOn ? nil : muscle
      isLeft = isOn ? nil : store.log.hurting.first { $0.part == muscle }?.isLeft
    }
  }
  /// Pain there is no question, so what to do comes before how strong it is.
  @ViewBuilder private var chest: some View {
    #if OWN
      Section {
        Text(PainWords.chest)
        // Before the buttons, or it can be under the edge when the page is opened again.
        if known?.answers?.isWarned == true { Text("Stop training. \(PainWords.stop)") }
      }
    #endif
  }
  @ViewBuilder private var questions: some View {
    if let picked {
      Section {
        if Pain.hasSides(picked.part) {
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
              #if OWN
                if let known, known.answers?.warning?.isTrue == nil { warning = known }
              #endif
            } label: {
              Text(level.name).fontWeight(.medium).frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.bordered).tint(isOn ? .danger : .primary)
            .accessibilityAddTraits(isOn ? .isSelected : [])
          }
        }.listRowSeparator(.hidden)
        #if OWN
          if let known { questions(known) }
        #else
          if known?.level == .strong {
            Label("Have it examined.", systemImage: "stethoscope")
          } else {
            Text(
              "Have it examined if it is strong, came from a fall, or is still there after a few weeks."
            ).foregroundStyle(.secondary)
          }
        #endif
        if let pained = store.pained, known != nil {
          Undoable(what: pained.what) { store.undoPain() }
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
          Button("Pain is gone", systemImage: "checkmark") {
            withAnimation {
              #if OWN
                store.gone(known)
              #else
                store.healed(known)
              #endif
              part = nil
            }
          }
        }
      } header: {
        #if OWN
          Head("bandage.fill", picked.name)
        #else
          Head("bandage.fill", picked.name, known == nil ? nil : "7 days")
        #endif
      } footer: {
        #if OWN
          PainNote()
        #else
          if !changed.isEmpty {
            Text(
              "Pain lowers the weight or leaves the exercise out for up to seven days. The first time after can be lighter."
            ).foregroundStyle(.secondary)
          }
        #endif
      }
    }
  }
}
