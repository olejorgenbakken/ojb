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
        if !signs.isEmpty { SignSection(signs: signs) }
        GoalCard()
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

/// What the plan is for and how far it has come. It opens the whole plan.
private struct GoalCard: View {
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @State private var isOpen = false
  var body: some View {
    let plan = Shown.food.isOn && Shown.weight.isOn ? kitchen.plan : nil
    let diary = kitchen.diary
    let goal =
      diary.needsCare != true && diary.person.isAdult(at: .now) ? plan?.goal : nil
    Section {
      Button {
        isOpen = true
      } label: {
        HStack(spacing: 12) {
          IconRow {
            Icon(.symbol("target", .brand), size: 44)
            VStack(alignment: .leading, spacing: 4) {
              Text(name(plan, goal)).fontWeight(.medium)
              Text(about(goal)).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              if let goal, let done = progress(to: goal) {
                ProgressView(value: done).tint(.primary)
                  .accessibilityLabel("Weight, \(Int((done * 100).rounded())) % of the way")
              }
            }.monospacedDigit()
          }
          Spacer(minLength: 0)
          Sign("chevron.right")
        }.contentShape(.rect)
      }.buttonStyle(.plain).accessibilityHint("Opens Your plan")
    }.sheet(isPresented: $isOpen) { YourPlan() }
  }
  private func name(_ plan: FoodPlan?, _ goal: Double?) -> String {
    let aim = store.log.aim
    let name = aim.goal == .size ? "Build \(aim.name.lowercased())" : aim.name
    guard let plan, let goal else { return name }
    let way = plan.course == .lose ? "down" : "up"
    return "\(name), \(way) to \(goal.formatted()) kg"
  }
  private func about(_ goal: Double?) -> String {
    if store.log.isNew { return "Suggested, until a goal is chosen" }
    guard let goal, let kg = kitchen.diary.kg else {
      return "\(store.log.plans.count) sessions a week"
    }
    let now = "\(kg.weight) kg now."
    // A date would praise a pace that is too fast.
    guard !kitchen.signs(at: .now).contains(where: \.isFalling),
      let arrival = kitchen.arrival(at: .now), arrival.span != nil
    else { return now }
    return "\(now) \(goal.formatted()) kg \(arrival.text), if it goes on as now."
  }
  private func progress(to goal: Double) -> Double? {
    let diary = kitchen.diary
    guard let since = diary.chosen?.since, let kg = diary.kg,
      let start = diary.trend.last(where: { $0.date <= since })?.value ?? diary.trend.first?.value,
      abs(start - goal) >= 0.5
    else { return nil }
    return min(1, max(0, (start - kg) / (start - goal)))
  }
}

/// What the weight or the food says that has to be looked at before anything else. It says what was
/// seen and what was done, and names no illness.
private struct SignSection: View {
  var signs: [Diary.Sign]
  private let kitchen = Kitchen.shared
  var body: some View {
    Section {
      ForEach(signs, id: \.self) { sign in
        let (name, about) = words(sign)
        VStack(alignment: .leading, spacing: 12) {
          IconRow {
            Icon(.topic(sign == .little ? .food : .weight), size: 44, status: .near)
            VStack(alignment: .leading, spacing: 1) {
              Text(name).fontWeight(.medium)
              Text(about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
          if sign == .underweight, isEnded {
            Label("The plan now keeps the weight.", systemImage: "checkmark")
          }
          if sign.isFalling, let more {
            Label("\(more). Undo is in Changes.", systemImage: "checkmark")
          }
          Text(doctor(sign))
        }.monospacedDigit()
      }
    } header: {
      Head("exclamationmark.triangle", "Look at this first")
    }
  }
  /// The app ended a plan for losing weight.
  private var isEnded: Bool {
    guard Shown.food.isOn, kitchen.plan?.course == .keep,
      let last = kitchen.diary.shifts.last
    else { return false }
    return last.reason == .underweight && last.date > .now - 14 * Diary.day
  }
  /// What the app did about it, while that still counts.
  private var more: String? {
    guard Shown.food.isOn, kitchen.plan != nil, let last = kitchen.diary.shifts.last, !last.isOff,
      kitchen.diary.canUndo(last), case .fast = last.reason,
      last.date > .now - 14 * Diary.day, last.to.kcal > last.from.kcal
    else { return nil }
    return Shown.calories.isOn
      ? "\(last.to.kcal - last.from.kcal) kcal more a day" : "The plan has more food"
  }
  private var isPlanned: Bool { Shown.food.isOn && kitchen.plan?.course == .lose }
  private func words(_ sign: Diary.Sign) -> (String, String) {
    // Figures can do harm to somebody with an eating disorder.
    let hidesFigures = kitchen.diary.needsCare == true
    switch sign {
    case .underweight:
      return ("This is underweight", "Stabel makes no new plan for losing weight from here.")
    case .falling(let pace, _):
      return (
        isPlanned ? "Weight goes down faster than planned" : "Weight goes down fast",
        (hidesFigures ? "For three weeks." : "\(pace.weight) kg a week for three weeks.")
          + (Store.shared.log.isEasy(at: .now) ? " Most exercises were weaker too." : "")
      )
    case .unplanned(let kg):
      return (
        "Weight has gone down without a plan for it",
        hidesFigures ? "In the last half year." : "\(kg.weight) kg in the last half year."
      )
    case .little:
      return (
        "Less food than planned is written down",
        "On at least 10 of the last 14 days. Is all of it there? The plan is not lowered because of it."
      )
    }
  }
  private func doctor(_ sign: Diary.Sign) -> String {
    switch sign {
    case .underweight: "Talk to a doctor about it."
    case .falling(_, isLong: true): "It has gone on for seven weeks. Talk to a doctor."
    case .falling where kitchen.diary.needsCare == true || signs.contains(.underweight):
      "Talk to a doctor about it."
    case .falling where !isPlanned: "Talk to a doctor if the reason is not known."
    case .falling:
      "If it goes on for four more weeks, or with dizziness or fainting, talk to a doctor."
    case .unplanned: "Talk to a doctor if the reason is not known."
    case .little: "If eating enough is hard, talk to a doctor."
    }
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

/// A week that can be kept is worth more than one that is planned. Nothing changes before a yes.
private struct FewerSessions: View {
  var count: Int
  private let store = Store.shared
  /// When the plan was last kept as it is, so that it is not asked again for four weeks.
  @AppStorage("keepsSessions") private var kept = 0.0
  @State private var isWorking = false
  var body: some View {
    let planned = store.log.plans.count
    if Date.now.timeIntervalSinceReferenceDate - kept > 28 * Diary.day {
      Section {
        IconRow {
          Icon(.symbol("repeat", .brand), size: 44)
          VStack(alignment: .leading, spacing: 1) {
            Text("\(count) sessions a week instead of \(planned)").fontWeight(.medium)
            Text(
              "Each of the last four weeks had fewer than \(planned). The goal stays, and the week is made again for \(count)."
            ).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
        }.listRowSeparator(.hidden).accessibilityElement(children: .combine)
        Answers {
          Button {
            use()
          } label: {
            Text("Use \(count)").frame(maxWidth: .infinity)
          }.disabled(isWorking).accessibilityLabel("Use \(count) sessions a week")
          Button {
            withAnimation { kept = Date.now.timeIntervalSinceReferenceDate }
          } label: {
            Text("Keep \(planned)").frame(maxWidth: .infinity)
          }.accessibilityLabel("Keep \(planned) sessions a week")
        }.buttonStyle(.bordered).tint(.primary)
      } header: {
        Head("lightbulb", "Suggested")
      }
    }
  }
  private func use() {
    isWorking = true
    Task {
      defer { isWorking = false }
      let old = store.log.aim
      var aim = old
      aim.days = count
      let made = await store.proposal(for: aim)
      // Something else was chosen, or a session began, while it was worked out.
      guard store.log.aim == old, store.active == nil else { return }
      withAnimation { store.optimize(to: made.aim) }
      Kitchen.shared.review(store.log)
    }
  }
}
