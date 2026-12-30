import SwiftUI

/// The goal, and what to do next to get there. What comes first follows what is known about the day.
struct PlanPage: View {
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @AppStorage("foodLater") private var isFoodLater = false
  @State private var pain = false
  @State private var log = false
  @State private var missing: [Ask.Missing] = []
  @State private var choosing = false
  @State private var picking = false
  @State private var isWhole = false
  @State private var path = NavigationPath()
  var body: some View {
    let isEnough =
      store.active == nil && store.log.daysAway(at: .now) == nil
      && store.log.hasTrainedEnough(at: .now)
    let signs = kitchen.signs(at: .now)
    NavigationStack(path: $path) {
      List {
        if let problem = store.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        if let problem = kitchen.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        GoalCard(signs: signs)
        // Food comes first when the training is done.
        if isEnough { food }
        if let workout = store.workout {
          UpNext(workout: workout, isPicking: $picking, isWhole: $isWhole, missing: missing) {
            path.append(Place.exercise($0))
          }
        }
        Hurting()
        if !isEnough { food }
        let asks = Ask.all(missing, isFoodLater: isFoodLater).filter { !$0.isSaid(by: signs) }
        if let first = asks.first {
          AskSection(ask: first, more: asks.count - 1) { log = true }.id(first.id)
        }
        if store.active == nil, store.log.hurting.isEmpty, let fewer = store.log.fewer(at: .now) {
          FewerSessions(count: fewer)
        }
        WeekSection { path.append(Place.day($0)) }
      }
      // The next day it is as it was.
      .onChange(of: isEnough) { isWhole = false }
      .task(
        id: (store.workout?.entries.map(\.lift.id) ?? []) + store.log.spot.has.sorted()
          + [store.active == nil ? "" : "on"]
      ) {
        withAnimation { missing = store.missing }
      }
      .listSectionSpacing(22)
      .navigationTitle("Plan")
      .opensPlaces()
      .toolbar {
        Button("Pain", systemImage: "bandage") { pain = true }.tint(.primary)
        Button("Changes", systemImage: "clock.arrow.circlepath") { log = true }.tint(.primary)
        Button("Settings", systemImage: "gearshape") { choosing = true }.tint(.primary)
      }
      .sheet(isPresented: $choosing) {
        // One sheet has to be gone before the welcome can open.
        if Model.shared.beginsAgain {
          Model.shared.beginsAgain = false
          Model.shared.welcomes = true
        }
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
  @ViewBuilder private var food: some View {
    if kitchen.isOpen { FoodToday { path.append(Place.weight) } }
  }
}
extension Ask {
  /// The change is told together with why it was made.
  fileprivate func isSaid(by signs: [Diary.Sign]) -> Bool {
    if case .ate(let shift) = self, case .fast = shift.reason, !shift.isOff {
      signs.contains(where: \.isFalling)
    } else {
      false
    }
  }
}
extension Diary.Sign {
  fileprivate var isFalling: Bool { if case .falling = self { true } else { false } }
}

/// What the plan is for, where it stands, and what has to be looked at. It opens the whole plan.
private struct GoalCard: View {
  var signs: [Diary.Sign]
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @State private var isOpen = false
  @State private var sign: Diary.Sign?
  /// Some plans cannot be as short as what was chosen.
  @State private var longest = 0
  var body: some View {
    let aim = store.log.aim
    Section {
      Button {
        isOpen = true
      } label: {
        VStack(alignment: .leading, spacing: 12) {
          HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
              Text(aim.goal == .size ? "Build \(aim.name.lowercased())" : aim.name)
                .font(.sans(28, .title, bold: true))
              if store.log.isNew {
                Text("Suggested, until a goal is chosen")
                  .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              }
            }
            Spacer(minLength: 8)
            Sign("chevron.right")
          }
          Facts { figures(aim) }
        }.padding(.vertical, 4).contentShape(.rect)
      }.buttonStyle(.plain).accessibilityHint("Opens Your plan")
        .sheet(isPresented: $isOpen) { YourPlan() }
      ForEach(signs) { one in
        Button {
          sign = one
        } label: {
          HStack {
            row(
              .symbol(one.symbol, one == .little ? .food : .weight), one.name, one.about,
              status: hasWeight && one != .little ? nil : .near)
            Spacer(minLength: 0)
            Sign("chevron.right")
          }.contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Opens what was seen")
          .listRowSeparator(.hidden, edges: .bottom)
      }
      // It is never only in the sheet. The first sign is the most serious.
      if let first = signs.first {
        IconRow {
          Icon(.symbol("stethoscope", .weight), size: 44)
          Text(first.doctor).font(.sans(15, .subheadline))
        }.accessibilityElement(children: .combine).listRowSeparator(.hidden, edges: .top)
          .sheet(item: $sign) { SignPage(sign: $0) }
      }
    }
    .task(id: aim) { longest = await store.proposal(for: aim).now.minutes }
  }
  /// The weight that is the goal, when it may be shown.
  private var goal: Double? {
    let diary = kitchen.diary
    guard Shown.food.isOn, Shown.weight.isOn, diary.needsCare != true,
      diary.person.isAdult(at: .now), !signs.contains(.underweight)
    else { return nil }
    return kitchen.plan?.goal
  }
  private var hasWeight: Bool { goal != nil && kitchen.diary.kg != nil }
  @ViewBuilder private func figures(_ aim: Aim) -> some View {
    if let goal, let kg = kitchen.diary.kg {
      // Something about the weight has to be looked at, and not about the food.
      Figure(
        .topic(.weight), "\(kg.weight) kg", "Now",
        signs.contains { $0 != .little } ? .near : nil)
      Figure(.symbol("flag.fill", .brand), "\(goal.formatted()) kg", arrival ?? "Goal")
    } else {
      Figure(.symbol("calendar", .brand), "\(store.log.plans.count) a week", "Sessions")
      Figure(
        .symbol("timer", .brand), "\(max(aim.minutes ?? Fit.usual, longest)) min", "Longest")
    }
  }
  /// A date would praise a pace that is too fast.
  private var arrival: String? {
    guard !signs.contains(where: \.isFalling), let span = kitchen.arrival(at: .now)?.span
    else { return nil }
    let (soon, late) = (span.lowerBound, span.upperBound)
    let end = late.formatted(.dateTime.day().month(.wide))
    if Calendar.current.isDate(soon, inSameDayAs: late) { return end }
    let isOneMonth = Calendar.current.isDate(soon, equalTo: late, toGranularity: .month)
    let start = soon.formatted(isOneMonth ? .dateTime.day() : .dateTime.day().month())
    return "\(start) to \(end)"
  }
}

/// A figure that says where the plan stands, with its icon beside it.
private struct Figure: View {
  var mark: Mark, value: String, name: String, status: Status?
  init(_ mark: Mark, _ value: String, _ name: String, _ status: Status? = nil) {
    (self.mark, self.value, self.name, self.status) = (mark, value.whole, name, status)
  }
  var body: some View {
    IconRow(spacing: 12) {
      Icon(mark, size: 44, status: status)
      VStack(alignment: .leading, spacing: 0) {
        Text(value).font(.sans(22, .title2, bold: true)).monospacedDigit()
        Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
}

private func row(_ mark: Mark, _ name: String, _ about: String = "", status: Status? = nil)
  -> some View
{
  IconRow {
    Icon(mark, size: 44, status: status)
    VStack(alignment: .leading, spacing: 1) {
      Text(name).fontWeight(.medium)
      if !about.isEmpty {
        Text(about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
    }
  }.monospacedDigit().accessibilityElement(children: .combine)
}

/// What the weight or the food says that has to be looked at. It says what was seen and what was
/// done, and names no illness. The words are as short as `adviser-nutrition` accepts.
extension Diary.Sign {
  private var kitchen: Kitchen { .shared }
  /// Figures can do harm to somebody with an eating disorder.
  fileprivate var hidesFigures: Bool { kitchen.diary.needsCare == true }
  fileprivate var isPlanned: Bool {
    Shown.food.isOn && kitchen.plan?.course == .lose && !hidesFigures
  }
  fileprivate var symbol: String {
    switch self {
    case .underweight: "scalemass.fill"
    case .falling, .unplanned: "chart.line.downtrend.xyaxis"
    case .little: "fork.knife"
    }
  }
  fileprivate var name: String {
    switch self {
    case .underweight: hidesFigures ? "Low weight" : "Underweight"
    case .falling: isPlanned ? "Losing too fast" : "Losing weight fast"
    case .unplanned: "Weight lost without a plan"
    case .little: "Little food written down"
    }
  }
  fileprivate var about: String {
    switch self {
    case .underweight:
      isEnded ? "The plan now keeps the weight" : "No new plan for losing weight"
    case .falling(_, isLong: true): "For seven weeks"
    case .falling: more ?? "For three weeks"
    case .unplanned(let kg):
      hidesFigures ? "In the last half year" : "\(kg.weight) kg in half a year"
    case .little: "Is all of it there?"
    }
  }
  /// Nothing that would be known without a doctor makes it less serious.
  private var isSerious: Bool {
    switch self {
    case .underweight, .falling(_, isLong: true): true
    case .falling: hidesFigures || kitchen.signs(at: .now).contains(.underweight)
    case .unplanned, .little: false
    }
  }
  fileprivate var doctor: String {
    if isSerious { return "Talk to a doctor" }
    return switch self {
    case .falling where isPlanned:
      "Talk to a doctor if dizzy or fainting, or if it lasts four more weeks"
    case .little: "Talk to a doctor if eating enough is hard"
    default: "Talk to a doctor if the reason is not known"
    }
  }
  /// The same, one by one.
  fileprivate var reasons: [String] {
    let first =
      switch self {
      case .falling(_, isLong: true): "It has gone on for seven weeks"
      case _ where isSerious: "About the weight"
      case .falling where isPlanned: "If it lasts four more weeks"
      case .little: "If eating enough is hard"
      default: "If the reason is not known"
      }
    return isFalling ? ["With dizziness or fainting", first] : [first]
  }
  /// The app ended a plan for losing weight.
  fileprivate var isEnded: Bool {
    guard Shown.food.isOn, kitchen.plan?.course == .keep,
      let last = kitchen.diary.shifts.last
    else { return false }
    return last.reason == .underweight && last.date > .now - 14 * Diary.day
  }
  /// What the app did about losing too fast, while that still counts.
  fileprivate var eased: Shift? {
    guard Shown.food.isOn, kitchen.plan != nil, let last = kitchen.diary.shifts.last, !last.isOff,
      kitchen.diary.canUndo(last), case .fast = last.reason,
      last.date > .now - 14 * Diary.day, last.to.kcal > last.from.kcal
    else { return nil }
    return last
  }
  fileprivate var more: String? {
    eased.map { shift in
      Shown.calories.isOn && !hidesFigures
        ? "\(shift.to.kcal - shift.from.kcal) kcal more a day" : "The plan has more food"
    }
  }
}

/// All there is to say about one sign.
private struct SignPage: View {
  var sign: Diary.Sign
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  var body: some View {
    NavigationStack {
      List {
        Section { seen }.monospacedDigit().labeledContentStyle(GreyValue())
        if sign.isFalling, let more = sign.more {
          did(row(.topic(.food), more, "It can be undone under Changes"))
        } else if sign == .underweight, sign.isEnded {
          did(row(.topic(.weight), "The plan now keeps the weight"))
        }
        Section {
          ForEach(sign.reasons, id: \.self) { row(.symbol("stethoscope", .heart), $0) }
        } header: {
          Head("stethoscope", "Talk to a doctor")
        }
      }
      .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
      .navigationTitle(sign.name).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
    }
  }
  private func did(_ row: some View) -> some View {
    Section {
      row
    } header: {
      Head("checkmark", "What Stabel did")
    }
  }
  @ViewBuilder private var seen: some View {
    switch sign {
    case .underweight:
      Text("Stabel makes no new plan for losing weight from here.")
    case .falling(let pace, let isLong):
      if !sign.hidesFigures { figure("\(pace.weight) kg", "a week") }
      LabeledContent("For", value: isLong ? "Seven weeks" : "Three weeks")
      // The plan there is now is slower already, when something was done about it.
      if sign.isPlanned, let plan = sign.eased?.from ?? kitchen.plan {
        LabeledContent("Planned", value: "\(abs(plan.pace).weight) kg a week")
      }
      if Store.shared.log.isEasy(at: .now) {
        LabeledContent("Exercises", value: "Most were weaker")
      }
    case .unplanned(let kg):
      if sign.hidesFigures {
        Text("In the last half year.")
      } else {
        figure("\(kg.weight) kg", "in half a year")
      }
    case .little:
      Text("On at least 10 of the last 14 days. Is all of it there?")
      Text("The plan is not lowered because of it.")
    }
  }
  private func figure(_ value: String, _ about: String) -> some View {
    ViewThatFits(in: .horizontal) {
      HStack(alignment: .firstTextBaseline, spacing: 8) { words(value, about) }
      VStack(alignment: .leading) { words(value, about) }
    }.accessibilityElement(children: .combine)
  }
  @ViewBuilder private func words(_ value: String, _ about: String) -> some View {
    Text(value.whole).font(.sans(48, .largeTitle, bold: true))
    Text(about).foregroundStyle(.secondary)
  }
}

/// What there is left to eat, and a meal that fits. After a session it is the protein that is left.
private struct FoodToday: View {
  var openWeight: () -> Void
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @State private var selected: Serving?
  @State private var logged: [NextMeals.Eaten] = []
  var body: some View {
    let diary = kitchen.diary
    // Food has the weight in its plan.
    let weighs = Shown.weight.isOn && !Shown.food.isOn
    let left =
      Shown.calories.isOn || Shown.nutrients.isOn ? kitchen.remaining(at: .now) : nil
    let night =
      Shown.recovery.isOn
      ? kitchen.body.sleep.days.last { Calendar.current.isDateInToday($0.date) }?.value : nil
    let hasTrained =
      store.active == nil
      && store.log.workouts.contains { Calendar.current.isDateInToday($0.began) }
    let protein =
      hasTrained && Shown.nutrients.isOn
      // It has to fit in the energy that is left.
      ? left.flatMap { $0.protein >= 15 && $0.kcal >= $0.protein * 4 ? $0 : nil }
        .map { Int($0.protein.rounded()) } : nil
    let next =
      Shown.food.isOn && diary.isBegun ? Array(kitchen.next().prefix(hasTrained ? 2 : 1)) : []
    let hasFacts = left != nil || night != nil || weighs
    if hasFacts || !next.isEmpty {
      Section {
        if let protein {
          IconRow {
            Icon(.symbol("fish.fill", .food), size: 44)
            VStack(alignment: .leading, spacing: 1) {
              Text("\(protein) g protein left today").fontWeight(.medium).monospacedDigit()
              Text(
                kitchen.plan?.course == .lose
                  ? "It helps keep muscle while the weight goes down."
                  : "It helps the muscle the training builds."
              ).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        } else if hasFacts {
          facts(left, night, weighs).padding(.vertical, 4).listRowSeparator(.hidden)
        }
        if !next.isEmpty || NextMeals.last(logged) != nil {
          if protein == nil {
            Text("Eat next").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              .accessibilityAddTraits(.isHeader)
              .listRowSeparator(.visible, edges: .top).listRowSeparator(.hidden, edges: .bottom)
          }
          NextMeals(next: next, selected: $selected, logged: $logged)
        }
      } header: {
        if protein != nil {
          Head("arrow.right", "Next")
        } else if Shown.food.isOn {
          Head("fork.knife", "Food today")
        } else {
          Head("clock", "The day")
        }
      }.opensMeal($selected)
    }
  }
  private func facts(_ left: Nutrients?, _ night: Double?, _ weighs: Bool) -> some View {
    Facts {
      if let left, Shown.calories.isOn {
        let kcal = left.kcal < 0 ? kitchen.diary.total(on: .now).kcal : left.kcal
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
      if let night {
        opens("Sleep", Model.shared.openSleep) { Fact(.topic(.sleep), night.hours, "Slept") }
      }
      if weighs {
        opens("Weight", openWeight) {
          Fact(.topic(.weight), kitchen.diary.kg.map { "\($0.weight) kg" } ?? "None", "Weight")
        }
      }
    }
  }
  private func openFood() { Model.shared.page = .food }
  private func opens(
    _ page: String, _ open: @escaping () -> Void, @ViewBuilder _ fact: () -> some View
  ) -> some View {
    Button(action: open) { fact().contentShape(.rect) }
      .buttonStyle(.plain).accessibilityHint("Opens \(page)")
  }
}

/// A week that can be kept is worth more than one that is planned. The row opens why, and nothing
/// changes before a yes there.
private struct FewerSessions: View {
  var count: Int
  /// When the plan was last kept as it is, so that it is not asked again for four weeks.
  @AppStorage("keepsSessions") private var kept = 0.0
  @State private var isOpen = false
  var body: some View {
    if Date.now.timeIntervalSinceReferenceDate - kept > 28 * Diary.day {
      Section {
        Button {
          isOpen = true
        } label: {
          HStack {
            row(
              .symbol("repeat", .brand), "\(count) sessions a week",
              "Four weeks in a row under \(Store.shared.log.plans.count)")
            Spacer(minLength: 0)
            Sign("chevron.right")
          }.contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Opens why, and the answers")
          .sheet(isPresented: $isOpen) { FewerPage(count: count, kept: $kept) }
      } header: {
        Head("lightbulb", "Suggested")
      }
    }
  }
}
/// Why fewer sessions are suggested, what would change, and the answers.
private struct FewerPage: View {
  var count: Int
  @Binding var kept: Double
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var size
  private let store = Store.shared
  @State private var weeks = Store.shared.log.lastWeeks(at: .now)
  @State private var made: Proposal?
  var body: some View {
    let planned = store.log.plans.count
    NavigationStack {
      List {
        Section {
          ForEach(weeks, id: \.from) { week($0.from, $0.count, planned) }
        } header: {
          Head("calendar", "The last four weeks", "\(planned) planned")
        }
        Section {
          row(.symbol("calendar", .brand), "\(count) sessions, not \(planned)", sets)
          if let made {
            NavigationLink {
              GoalPlan(made: made)
            } label: {
              row(.topic(.training), "The new week", GoalPlan(made: made).summary)
            }
          }
        } header: {
          Head("repeat", "What changes")
        }
        Section {
          row(.symbol("target", .brand), "The goal")
        } header: {
          Head("checkmark", "What stays")
        } footer: {
          Text("It can be undone under Changes.").foregroundStyle(.secondary)
        }
      }
      .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
      .navigationTitle("\(count) sessions a week").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .safeAreaBar(edge: .bottom) { answers(planned) }
    }
    .task(id: store.log.aim) {
      made = nil
      var aim = store.log.aim
      aim.days = count
      let new = await store.proposal(for: aim)
      guard !Task.isCancelled else { return }
      withAnimation { made = new }
    }
  }
  private var sets: String {
    guard let made else { return "" }
    return made.new.sets == made.now.sets
      ? "As many sets, over fewer days"
      : "\(made.new.sets) sets a week, and \(made.now.sets) in the plan now"
  }
  private func week(_ from: Date, _ done: Int, _ planned: Int) -> some View {
    Ends {
      HStack(spacing: 16) {
        Text(from.formatted(.dateTime.day().month())).font(.sans(15, .subheadline))
          .foregroundStyle(.secondary).frame(minWidth: 52, alignment: .leading)
        if !size.isAccessibilitySize {
          HStack(spacing: 6) {
            ForEach(0..<planned, id: \.self) { place in
              Circle().fill(.primary.opacity(place < done ? 1 : 0.08)).frame(width: 28, height: 28)
                .overlay {
                  if place < done {
                    Image(systemName: "dumbbell.fill").font(.system(size: 12))
                      .foregroundStyle(Color(.secondarySystemGroupedBackground))
                  }
                }
            }
          }
        }
      }
    } end: {
      Text("\(done)").fontWeight(.medium)
    }
    .monospacedDigit().accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "The week from \(from.formatted(.dateTime.day().month(.wide))), \(done) of \(planned) sessions"
    )
  }
  private func answers(_ planned: Int) -> some View {
    Answers {
      Button {
        guard let made else { return }
        dismiss()
        withAnimation { store.optimize(to: made.aim) }
        Kitchen.shared.review(store.log)
      } label: {
        Text("Use \(count)").frame(maxWidth: .infinity)
      }.buttonStyle(.borderedProminent).tint(.brand).foregroundStyle(Color.onBrand)
        // A session that began meanwhile is finished as it is.
        .disabled(made == nil || store.active != nil)
        .accessibilityLabel("Use \(count) sessions a week")
      Button {
        dismiss()
        withAnimation { kept = Date.now.timeIntervalSinceReferenceDate }
      } label: {
        Text("Keep \(planned)").frame(maxWidth: .infinity)
      }.buttonStyle(.bordered).tint(.primary)
        .accessibilityLabel("Keep \(planned) sessions a week")
    }.padding(.horizontal, 20).padding(.bottom, 8)
  }
}
