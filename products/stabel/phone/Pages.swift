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
    case nil: ""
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
  @State private var planning = false
  @State private var pain = false
  @State private var log = false
  @State private var adding: AddFood.Start?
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
          UpNext(workout: workout, isPicking: $picking) { path.append(Place.exercise($0)) }
        }
        if Shown.food.isOn, kitchen.isOpen, kitchen.plan == nil, !isFoodLater {
          Section {
            IconRow {
              Icon(.topic(.food), size: 44)
              VStack(alignment: .leading, spacing: 1) {
                Text(kitchen.careNeedsAnswer ? "One answer is missing" : "Set up food")
                  .fontWeight(.medium)
                Text(
                  kitchen.careNeedsAnswer
                    ? "The food plan waits for it"
                    : "How much to eat for what you train for"
                )
                .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              }
            }.listRowSeparator(.hidden)
            Answers {
              Button {
                withAnimation { isFoodLater = true }
              } label: {
                Text("Not now").frame(maxWidth: .infinity)
              }.buttonStyle(.bordered).tint(.primary)
              Button {
                planning = true
              } label: {
                Text(kitchen.careNeedsAnswer ? "Answer" : "Set up").frame(maxWidth: .infinity)
              }.mainButton(.borderedProminent)
            }
          }
        }
        if let question = store.question {
          Section {
            Question(change: question)
          } header: {
            Head(
              "arrow.left.arrow.right", "Swap?",
              question.isRepeated == true ? "\(question.why). Change the plan?" : question.why)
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
        Hurting()
        ShiftSection()
        AdviceSection()
        if kitchen.isOpen {
          DaySoFar()
          if Shown.food.isOn, kitchen.diary.isBegun { EatNext() }
          WeekGrid()
        }
      }
      .listSectionSpacing(22)
      .navigationTitle("Today")
      .opensPlaces()
      .toolbar {
        Button("Pain", systemImage: "bandage") { pain = true }.tint(.primary)
        if Shown.food.isOn {
          Button("Add food", systemImage: "plus") { adding = .search }.tint(.primary)
        }
        Menu("More", systemImage: "ellipsis") {
          if store.active == nil, !store.sessions.isEmpty {
            Button("Another session", systemImage: "arrow.left.arrow.right") { picking = true }
          }
          Button("Changes", systemImage: "clock.arrow.circlepath") { log = true }
          Button("Settings", systemImage: "gearshape") { choosing = true }
        }.tint(.primary)
      }
      .sheet(item: $adding) { AddFood(start: $0) }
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
      .sheet(isPresented: $log) { Changes() }
      .sheet(isPresented: $planning) { FoodPlanPage() }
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
/// The night, the food and the training of this day together, in the order they came.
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
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  var body: some View {
    let diary = kitchen.diary
    let calendar = Calendar.current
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
    if left != nil || night != nil || !events.isEmpty {
      Section {
        if left != nil || night != nil {
          Facts {
            if let night {
              Fact(.topic(.sleep), night.hours, "Slept")
            }
            if let left, Shown.calories.isOn {
              Fact(
                .topic(.food),
                Int((left.kcal < 0 ? diary.total(on: .now).kcal : left.kcal).rounded())
                  .formatted(), left.kcal < 0 ? "kcal eaten" : "kcal left")
            }
            if let left, Shown.nutrients.isOn {
              Fact(
                .symbol("fish.fill", .food), "\(Int(max(0, left.protein).rounded())) g",
                "Protein left", left.protein < 1 ? .good : nil)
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
      } header: {
        Head("clock", "So far")
      }
    }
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
  var open: (Exercise) -> Void
  @Environment(Model.self) private var model
  private let store = Store.shared
  @State private var choosing = false
  @Environment(\.dynamicTypeSize) private var size
  @State private var placing = false
  @State private var asking = false
  @State private var missing: [(from: Exercise, to: Exercise)] = []
  private func start() {
    store.start()
    model.training = true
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
        }.foregroundStyle(.secondary).frame(minHeight: 44).contentShape(.rect)
      }.buttonStyle(.plain).accessibilityLabel("\(shown) min")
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
  private var hasLegs: Bool { workout.groups.first.map(Muscle.legs.contains) ?? false }
  var body: some View {
    let time = store.time
    Section {
      let hero =
        size.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
        : AnyLayout(HStackLayout(spacing: 8))
      hero {
        VStack(alignment: .leading, spacing: 8) {
          Text(workout.name).font(.sans(30, .title, bold: true)).fixedSize(
            horizontal: false, vertical: true)
          if store.active == nil {
            minutes(time)
          } else {
            Text("About \(workout.minutesLeft) min left").foregroundStyle(.secondary)
          }
          if workout.isEasy { Text("Easy week").foregroundStyle(.secondary) }
          if store.active == nil, store.log.isAfterPain(workout, at: .now) {
            Text("Lighter after pain").foregroundStyle(.secondary)
          }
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
          if store.log.isNew {
            // Everything is rested the first time, so what the session rests on is said instead.
            Button(store.log.aim.name, systemImage: store.log.aim.goal.symbol) { choosing = true }
              .buttonStyle(.bordered).buttonBorderShape(.capsule).tint(.primary)
              .accessibilityLabel("Goal, \(store.log.aim.name)")
              .sheet(isPresented: $choosing) { GoalPage() }
          }
        }.frame(maxWidth: .infinity, alignment: .leading)
        if Shown.body.isOn {
          Stage(
            workout.colours, turn: workout.seenFromBehind ? 2.75 : 0.45, above: hasLegs ? nil : 0
          ).frame(width: 170, height: 200)
            .frame(maxWidth: size.isAccessibilitySize ? .infinity : nil)
        }
      }.listRowSeparator(.hidden)
        .listRowInsets(.vertical, size.isAccessibilitySize || !Shown.body.isOn ? 16 : 0)
      if let time, time.chosen != nil {
        Undoable(what: Self.text(time)) { store.shorten(time.whole, to: nil) }
          .listRowSeparator(.hidden)
      }
      if workout.entries.isEmpty {
        Text("Nothing can be trained without pain now.").foregroundStyle(.secondary)
      } else {
        ScrollView(.horizontal) {
          HStack(spacing: 8) {
            ForEach(workout.entries, id: \.lift.id) { entry in
              if let exercise = Library.shared.byID[entry.lift.id] {
                // Links in the same row share a tap, so a button opens the page.
                Button {
                  open(exercise)
                } label: {
                  Planned(lift: entry.lift)
                }.buttonStyle(.plain)
              }
            }
          }.fixedSize(horizontal: false, vertical: true).scrollTargetLayout()
        }.scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
          .contentMargins(.horizontal, 20, for: .scrollContent)
          .listRowInsets(.horizontal, 0).listRowSeparator(.hidden)
      }
      let actions =
        size.isAccessibilitySize
        ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
      actions {
        if !workout.entries.isEmpty {
          Button {
            if store.active == nil, !missing.isEmpty { asking = true } else { start() }
          } label: {
            Label(store.active == nil ? "Start" : "Continue", systemImage: "play.fill")
              .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity)
              .padding(.vertical, 6)
          }.mainButton(.borderedProminent)
            .confirmationDialog(
              (missing.count == 1 ? "1 exercise has" : "\(missing.count) exercises have")
                + " no equipment at \(store.log.spot.name)",
              isPresented: $asking, titleVisibility: .visible
            ) {
              Button("Swap and start") {
                store.agree(to: missing)
                start()
              }
              Button("Start without swapping", action: start)
            }
        }
        Button {
          placing = true
        } label: {
          if size.isAccessibilitySize {
            Label(store.log.spot.name, systemImage: "mappin.and.ellipse")
              .frame(maxWidth: .infinity).padding(.vertical, 6)
          } else {
            Image(systemName: "mappin.and.ellipse").frame(width: 32, height: 32)
          }
        }.buttonStyle(.bordered).tint(.primary)
          .accessibilityLabel("Place, \(store.log.spot.name)")
          .accessibilityHint("Changes the place")
      }.listRowSeparator(.hidden)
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
        }.buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large).tint(.brandText)
      } header: {
        Head(store.log.spot.kind.symbol, "Not at \(store.log.spot.name)")
      }
    }
  }
}

/// An exercise in the row of the next session.
private struct Planned: View {
  var lift: Lift
  @ScaledMetric(relativeTo: .caption) private var scaled: CGFloat = 124
  @Environment(\.displayScale) private var scale
  var body: some View {
    let width = min(scaled, 290)
    VStack(spacing: 0) {
      ExercisePicture(lift, min(width, 160), isFilled: false)
      // Every card is as tall as the one with the longest name.
      Text(lift.name).fontWeight(.medium).fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 10).padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }.frame(width: width).font(.sans(13, .caption))
      .overlay {
        RoundedRectangle(cornerRadius: 20).strokeBorder(.primary.opacity(0.2), lineWidth: 1 / scale)
      }
      .contentShape(.rect).accessibilityElement(children: .ignore)
      .accessibilityLabel(lift.name)
  }
}

struct Training: View {
  private let store = Store.shared
  @Environment(\.dynamicTypeSize) private var size
  @State private var picked = UserDefaults.standard.string(forKey: "muscle") ?? "Chest"
  @State private var choosing = false
  @State private var placing = UserDefaults.standard.string(forKey: "place") != nil
  private var muscle: Muscle { Muscle.all.first { $0.name == picked } ?? Muscle.all[0] }
  var body: some View {
    let log = store.log
    let done = Muscle.trained.count { $0.filled(log) >= 1 }
    List {
      Section {
        if Shown.body.isOn {
          Stage(
            Dictionary(
              uniqueKeysWithValues: Muscle.all.flatMap { muscle in
                let colour = Color.gray.mix(with: .brand, by: 0.1 + muscle.filled(log) * 0.9)
                return muscle.parts.map { ($0, colour) }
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
      } footer: {
        if Shown.body.isOn {
          Text(
            log.isEasy(at: .now)
              ? "The more sets in the last 7 days, the brighter. This is an easy week, with fewer sets."
              : "The more sets in the last 7 days, the brighter. Most of the planned sets are done for \(done) of \(Muscle.trained.count) muscles."
          ).foregroundStyle(.secondary)
        }
      }.listRowBackground(Color.clear)
      MuscleFacts(muscle: muscle)
      Section {
        GoalRow { choosing = true }
        Button {
          placing = true
        } label: {
          HStack(spacing: 14) {
            Icon(.symbol(store.log.spot.kind.symbol, .brand), size: 40)
            VStack(alignment: .leading, spacing: 1) {
              Text("Place").font(.sans(13, .caption)).foregroundStyle(.secondary)
              Text(store.log.spot.name).fontWeight(.medium)
            }
            Spacer()
            Sign("chevron.right")
          }.contentShape(.rect)
        }.buttonStyle(.plain)
      }
      Section {
        NavigationLink(value: Place.library(nil)) {
          Label("All exercises", systemImage: "list.bullet")
        }
      }
      Week()
      StrengthSection()
      if Kitchen.shared.isOpen { PatternSection() }
      Walk()
      CardioSection()
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle("Training")
    .sheet(isPresented: $choosing) { GoalPage() }
    .sheet(isPresented: $placing) { SpotList() }
  }
}
/// Training, and the page in it a sketch was started at.
struct TrainingTab: View {
  @State private var path = NavigationPath()
  @State private var choosing = false
  var body: some View {
    NavigationStack(path: $path) {
      Training().opensPlaces().sheet(isPresented: $choosing) { GoalPage() }
    }
    .task {
      let start = UserDefaults.standard
      if start.string(forKey: "goal") != nil { choosing = true }
      if start.string(forKey: "show") == "sessions" { path.append(Place.sessions) }
      await Library.shared.load()
      if let id = start.string(forKey: "exercise"), let exercise = Library.shared.byID[id] {
        path.append(Place.exercise(exercise))
      } else if let muscle = start.string(forKey: "library") {
        path.append(Place.library(muscle == "all" ? nil : muscle))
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
  }
  @ViewBuilder private var optimize: some View {
    if !store.isOptimized(store.log.aim) {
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
/// One group of muscles: when it can be trained, how much it has been, and whether it is stronger.
struct MuscleFacts: View {
  var muscle: Muscle
  private let store = Store.shared
  @State private var at: Date?
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let log = store.log
    let sets = Int(muscle.sets(log))
    // The plan gives no number for what mostly helps.
    let goal = Muscle.trained.contains { $0.name == muscle.name } ? muscle.goal(log) : nil
    let lift = log.mainLift(of: muscle.parts)
    let best = lift.map { log.progress(of: $0, until: .now) } ?? []
    Section {
      Text(muscle.name).font(.sans(28, .title, bold: true)).contentTransition(.opacity)
        .listRowSeparator(.hidden)
      Facts {
        Fact(
          .symbol("repeat", .brand), "\(sets)",
          goal.map { "of \($0.lowerBound)–\($0.upperBound) sets" } ?? "Sets in 7 days",
          goal.map { sets > $0.upperBound ? .more : sets < $0.lowerBound ? .less : .good })
        if let more = best.gain {
          Fact(
            .symbol("chart.line.uptrend.xyaxis", .brand),
            "\(more > 0 ? "+" : "")\(more) \(unit(best))",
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
            near.isFromRepsDone
              ? "At least, from reps done"
              : near.body > 0 ? "Estimated repetitions, without a weight" : "Estimated best, once"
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
/// The last seven days against what the program gives, and the sessions around today.
struct Week: View {
  private let store = Store.shared
  @ScaledMetric(relativeTo: .subheadline) private var line = 22
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let log = store.log
    let done = log.workouts.filter { $0.began > .now - 7 * 86_400 }
    let sets = done.reduce(0) { $0 + $1.sets }
    let all = log.plans.flatMap(\.parts).filter { $0.way != .stretch }.reduce(0) { $0 + $1.sets }
    Section {
      if size.isAccessibilitySize {
        let upper = max(
          1, Muscle.trained.map { max($0.sets(log), Double($0.goal(log).upperBound)) }.max() ?? 1)
        VStack(alignment: .leading, spacing: 12) {
          ForEach(Muscle.trained) { muscle in
            VStack(alignment: .leading, spacing: 4) {
              Text(muscle.name).font(.sans(15, .subheadline)).accessibilityHidden(true)
              chart([muscle], log).chartXScale(domain: 0...upper).frame(height: 32)
            }
          }
        }.listRowSeparator(.hidden)
      } else {
        HStack(spacing: 10) {
          VStack(alignment: .leading, spacing: 0) {
            ForEach(Muscle.trained) { muscle in
              Text(muscle.name).font(.sans(15, .subheadline)).lineLimit(1)
                .frame(maxHeight: .infinity)
            }
          }.fixedSize(horizontal: true, vertical: false).accessibilityHidden(true)
          chart(Muscle.trained, log)
        }.frame(height: max(330, line * Double(Muscle.trained.count))).listRowSeparator(.hidden)
      }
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
      if !log.workouts.isEmpty {
        NavigationLink(value: Place.sessions) {
          Label("All sessions", systemImage: "calendar")
        }
      }
    } header: {
      Head("calendar", "7 days", "\(sets) of \(all) sets")
    }
  }
  private func chart(_ muscles: [Muscle], _ log: Log) -> some View {
    Chart(muscles) { muscle in
      let goal = muscle.goal(log)
      let sets = muscle.sets(log)
      BarMark(
        xStart: .value("From", goal.lowerBound), xEnd: .value("To", goal.upperBound),
        y: .value("Muscle", muscle.name), height: 24
      ).foregroundStyle(.primary.opacity(0.13)).cornerRadius(6)
        .accessibilityHidden(true)
      BarMark(
        xStart: .value("Zero", 0), xEnd: .value("Sets", sets),
        y: .value("Muscle", muscle.name), height: 10
      ).foregroundStyle(Int(sets) >= goal.lowerBound ? Color.brandText : Color.secondary)
        .cornerRadius(5)
        .accessibilityLabel(muscle.name)
        .accessibilityValue("\(Int(sets)) sets, goal \(goal.lowerBound) to \(goal.upperBound)")
    }
    .chartYAxis(.hidden).chartXAxis(.hidden)
    .chartYScale(domain: muscles.map(\.name))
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
  @Environment(\.dismiss) private var dismiss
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
    NavigationStack {
      List {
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
        if all.isEmpty {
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
      store.log.hurting.map { ($0.key, Color.danger) }, uniquingKeysWith: { first, _ in first })
    if let picked { colours[picked.key] = .danger }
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
                .buttonStyle(.bordered).tint(isOn ? .danger : .primary)
                .accessibilityAddTraits(isOn ? .isSelected : [])
              }
            }.listRowSeparator(.hidden)
            if known?.level == .strong {
              Label("Have it examined.", systemImage: "stethoscope")
            } else {
              Text(
                "Have it examined if it is strong, came from a fall, or is still there after a few weeks."
              ).foregroundStyle(.secondary)
            }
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
