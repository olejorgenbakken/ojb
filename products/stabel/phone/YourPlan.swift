import SwiftUI

/// The plan as it is being chosen. Nothing is followed until it is said, and training and food are
/// followed together.
@Observable final class PlanDraft {
  var aim = Store.shared.log.aim
  var person = Kitchen.shared.diary.person
  var kg = PersonFacts.known
  /// Nothing until it is chosen, and then what the app suggests is used.
  var course: FoodPlan.Course?
  var goal: Double?
  var wishes = Kitchen.shared.diary.plan?.wishes ?? FoodPlan.Wishes()
  /// What the last choice for the training came to. The one before it stays until the next is ready.
  var made: Proposal?
  /// Food is not set up by itself for somebody who only looked at the training.
  var hasFood = Kitchen.shared.diary.plan != nil

  private var kitchen: Kitchen { .shared }
  private var log: Log { Store.shared.log }
  /// The diary as it would be with what the pages say.
  var diary: Diary {
    var diary = kitchen.diary
    diary.person = person
    if let kg, kg != PersonFacts.known { diary.weigh(Weighing(at: .now, kg: kg)) }
    return diary
  }
  /// What the food would become by itself with this training goal, so that it is seen first.
  private var moved: FoodPlan? { kitchen.refitted(for: aim.goal, log) }
  /// A plan for another weight has to be followed on the scale, so without weight it is kept.
  var shown: FoodPlan.Course {
    guard Shown.weight.isOn, !kitchen.careNeedsAnswer else { return .keep }
    return course ?? moved?.course ?? kitchen.diary.plan?.course
      ?? diary.suggested(for: aim.goal, at: .now)
  }
  var shownGoal: Double? {
    if let goal { return goal }
    return kitchen.diary.plan?.course == shown
      ? kitchen.diary.plan?.goal : diary.suggestedGoal(shown, at: .now)
  }
  var needsCare: Bool { kitchen.careNeedsAnswer || diary.needsCare == true }
  private var isFoodFollowed: Bool {
    guard let plan = kitchen.diary.plan, moved == nil else { return false }
    return plan.course == shown && plan.goal == shownGoal
      && (plan.wishes ?? FoodPlan.Wishes()) == wishes && person == kitchen.diary.person
      && kg == PersonFacts.known
  }
  /// It has to be answered before the first plan to lose weight, a date, or figures of one's own.
  var isAsking: Bool {
    kitchen.careNeedsAnswer
      || (diary.needsCare == nil && !isFoodFollowed && (shown == .lose || !wishes.isEmpty))
  }
  /// The food the plan gives, or nothing when it cannot be made from what is known.
  var food: FoodPlan? {
    guard Shown.food.isOn, !kitchen.isUnread, !kitchen.careNeedsAnswer else { return nil }
    if isFoodFollowed { return kitchen.diary.plan }
    guard !isAsking else { return nil }
    let diary = diary
    return diary.draft(
      shown, goal: shownGoal, kitchen.activity(log, for: diary), training: kitchen.training(log),
      wishes: wishes, at: .now)
  }
  var isTrainingFollowed: Bool {
    made?.choice == aim && made?.isFitted == true && !log.isNew
  }
  private var isFoodDone: Bool { !Shown.food.isOn || !hasFood || isFoodFollowed }
  var isFollowed: Bool { isTrainingFollowed && isFoodDone }
  /// Only the food is left, and something is missing for it. It never holds the training back.
  var isStuck: Bool { isTrainingFollowed && !isFoodDone && food == nil }

  func follow() async {
    let asked = aim
    var plan: Proposal
    if let made, made.choice == asked {
      plan = made
    } else {
      plan = await Store.shared.proposal(for: asked)
    }
    guard asked == aim else { return }
    // Read now, as the food and the answer to the question may have changed while it waited.
    let food = isFoodDone ? nil : food
    let isFoodLeft = !isFoodDone && food == nil
    withAnimation {
      if !isTrainingFollowed { Store.shared.optimize(to: plan.aim) }
      if let food {
        person.settle()
        kitchen.follow(food, person, kg: kg == PersonFacts.known ? nil : kg)
        kg = PersonFacts.known
        (course, goal) = (nil, nil)
      }
      kitchen.review(log)
      // A date that was not for this course is gone from the plan too. What could not be followed
      // stays on the page.
      if !isFoodLeft { wishes = kitchen.diary.plan?.wishes ?? FoodPlan.Wishes() }
      (plan.isFitted, plan.now, plan.changes) = (true, plan.new, [])
      made = plan
    }
  }
}

/// One plan for the training and the food: what they are for, what they come to, and whether there
/// is time enough. The parts can be changed on their own pages.
struct YourPlan: View {
  private enum Page: Hashable { case training, food, week, targets }
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var size
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @State private var draft = PlanDraft()
  @State private var path: [Page] = []
  @State private var isWorking = false
  private var imported:some View {
    Section {
      Label("Barbell squat",systemImage:"checkmark")
      Label("Bench press",systemImage:"checkmark")
      NavigationLink("Choose a row variation") { LibraryPage() }
    } header: { Head("dumbbell","Exercises") }
    footer: { Text("No goal found. Choose a training goal in the plan.") }
  }
  var body: some View {
    NavigationStack(path: $path) {
      List {
        if let problem = store.problem ?? kitchen.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        if drawing == "653B" || drawing == "653start" {
          Section { Button("Import photo or text",systemImage:"square.and.arrow.down") {}.tint(.primary) }
          if drawing == "653B" { imported }
        }
        goal
        if hasWeight, let plan = draft.food { PlanVerdict(draft: draft, plan: plan) }
        if Shown.food.isOn, draft.hasFood,
          draft.isAsking || draft.diary.needsCare != nil || draft.shown == .lose
        {
          CareQuestion(draft: draft)
        }
        parts
        together
        Section {
          NavigationLink("Sources") { FoodStudies() }
        } footer: {
          Text(
            "\(Study.basis) For healthy adults, and not in place of a doctor. With illness or medicine, ask one first."
          ).foregroundStyle(.secondary)
        }
      }
      .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
      .navigationTitle("Your plan").navigationBarTitleDisplayMode(.inline)
      .navigationDestination(isPresented:.constant(drawing == "653A")) {
        List { imported }.navigationTitle("Check exercises").navigationBarTitleDisplayMode(.inline)
          .safeAreaBar(edge:.bottom) {
            Button {} label: { Text("Use in plan").frame(maxWidth:.infinity,minHeight:44) }
              .mainButton(.borderedProminent).padding(.horizontal,20)
          }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .navigationDestination(for: Page.self) { page in
        switch page {
        case .training: PlanTraining(draft: draft)
        case .food: PlanFood(draft: draft)
        case .week: if let made = draft.made { GoalPlan(made: made) }
        case .targets: TargetsPage(food: draft.hasFood ? draft.food : nil)
        }
      }
      .safeAreaBar(edge: .bottom) { button }
    }
    .haptic(.selection, trigger: draft.aim)
    .haptic(.success, trigger: draft.isFollowed) { !$0 && $1 }
    .onAppear(perform: pretend)
    .task(id: [draft.aim, store.log.aim]) {
      // Several taps in a row are one choice.
      if draft.made != nil { try? await Task.sleep(for: .milliseconds(200)) }
      guard !Task.isCancelled else { return }
      let new = await store.proposal(for: draft.aim)
      guard !Task.isCancelled else { return }
      withAnimation(draft.made == nil ? nil : .default) { draft.made = new }
    }
    .onChange(of: kitchen.diary.person) { old, new in
      // Health may answer after the page has opened.
      if draft.person == old { draft.person = new }
    }
    .onChange(of: PersonFacts.known) { old, new in
      if draft.kg == old { draft.kg = new }
    }
  }
  private var hasWeight: Bool {
    Shown.food.isOn && Shown.weight.isOn && draft.hasFood && !kitchen.careNeedsAnswer
  }

  @ViewBuilder private var goal: some View {
    // A heading each, so that "Muscle" and "Lose" are not read as one goal.
    Section {
      picker(
        "Training goal",
        Binding {
          draft.aim.goal
        } set: {
          draft.aim.goal = $0
        }
      ) { ForEach(Goal.allCases, id: \.self) { Text($0.name).tag($0) } }
    } header: {
      Head("dumbbell.fill", "Training goal")
    }
    if hasWeight {
      Section {
        picker(
          "Body weight",
          Binding {
            draft.shown
          } set: { new in
            withAnimation {
              (draft.course, draft.goal, draft.wishes.by) = (new, nil, nil)
            }
          }
        ) {
          Text("Lose").tag(FoodPlan.Course.lose)
          Text("Keep").tag(FoodPlan.Course.keep)
          Text("Gain").tag(FoodPlan.Course.gain)
        }
        if draft.shown != .keep, let goal = draft.shownGoal, let range {
          Stepper(
            value: Binding {
              goal
            } set: {
              draft.goal = $0
            }, in: range, step: 0.5
          ) {
            LabeledContent("Goal weight", value: "\(goal.formatted()) kg").monospacedDigit()
              .labeledContentStyle(GreyValue())
          }
          if draft.diary.needsCare != true { date }
        }
      } header: {
        Head("scalemass.fill", "Body weight")
      }
    }
  }
  /// The heading above it has the name. The segments have no room for the largest text.
  @ViewBuilder private func picker<Value: Hashable>(
    _ name: String, _ value: Binding<Value>, @ViewBuilder _ choices: () -> some View
  ) -> some View {
    let picker = Picker(name, selection: value, content: choices).labelsHidden()
    if size.isAccessibilitySize {
      picker.pickerStyle(.menu).tint(.primary).frame(maxWidth: .infinity, alignment: .leading)
    } else {
      picker.pickerStyle(.segmented).listRowSeparator(.hidden)
    }
  }
  /// A date is something to compare with, and it never changes the food.
  @ViewBuilder private var date: some View {
    let soonest = Date.now + 7 * Diary.day
    if let by = draft.wishes.by {
      HStack {
        DatePicker(
          "By",
          selection: Binding {
            by
          } set: {
            draft.wishes.by = $0
          }, in: min(by, soonest)..., displayedComponents: .date)
        Button("Remove the date", systemImage: "xmark") {
          withAnimation { draft.wishes.by = nil }
        }.labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
          .frame(minWidth: 44, minHeight: 44)
      }
    } else {
      LabeledContent("By") {
        Button("No date") {
          withAnimation { draft.wishes.by = soonest + 83 * Diary.day }
        }.accessibilityHint("Chooses a date")
      }
    }
  }
  private var range: ClosedRange<Double>? {
    let diary = draft.diary
    guard let kg = diary.kg.map({ ($0 * 2).rounded() / 2 }),
      let lowest = diary.lowest(draft.shown, at: .now)
    else { return nil }
    return draft.shown == .lose
      ? min(lowest, kg - 0.5)...(kg - 0.5) : max(lowest, kg + 0.5)...max(lowest, kg) + 30
  }

  private var parts: some View {
    Section {
      NavigationLink(value: Page.training) {
        row(.topic(.training), "Training", training, areas)
      }
      if Shown.food.isOn {
        NavigationLink(value: Page.food) {
          row(.topic(.food), "Food", food, nutrients)
        }
      }
      if let made = draft.made {
        NavigationLink(value: Page.week) {
          let count = made.changes.reduce(0) { $0 + $1.parts.count }
          row(
            .symbol("calendar", .brand), nil, "The training week",
            count == 0 ? "" : count == 1 ? "1 change" : "\(count) changes")
        }
      }
      NavigationLink(value: Page.targets) {
        row(.symbol("figure.walk", .brand), nil, "Steps, cardio, water and sleep", "")
      }
    } header: {
      Head("list.bullet", "What it is made of")
    }
  }
  private var training: String {
    // Some plans cannot be as short as what was chosen.
    let minutes = max(draft.aim.minutes ?? Fit.usual, draft.made?.new.minutes ?? 0)
    return "\(draft.aim.days ?? Program.usual) sessions a week, up to \(minutes) min"
  }
  private var areas: String {
    let first = Area.allCases.filter(draft.aim.areas.contains).map(\.name)
    let isEven = first.isEmpty || first.count == Area.allCases.count
    var words =
      isEven ? "All the same" : "\(first.formatted(.list(type: .and)).capitalizedOnce) first"
    let without = Without.allCases.filter { draft.aim.without?.contains($0) == true }
    if !without.isEmpty {
      words += ". Without \(without.map(\.name.localizedLowercase).formatted(.list(type: .and)))"
    }
    return words
  }
  private var food: String {
    guard draft.hasFood else { return "Set up food" }
    guard let plan = draft.food else { return "No food plan" }
    return Shown.calories.isOn ? "\(plan.kcal.formatted()) kcal a day" : plan.course.name
  }
  private var nutrients: String {
    guard draft.hasFood else { return "How much to eat, and why" }
    guard let plan = draft.food else { return "Open to see why" }
    return Shown.nutrients.isOn
      ? "\(plan.protein) g protein, \(plan.carbs) g carbs, \(plan.fat) g fat" : ""
  }
  private func row(_ mark: Mark, _ kind: String?, _ name: String, _ about: String) -> some View {
    IconRow {
      Icon(mark, size: 40)
      VStack(alignment: .leading, spacing: 1) {
        if let kind { Text(kind).font(.sans(13, .caption)).foregroundStyle(.secondary) }
        Text(name).fontWeight(.medium).monospacedDigit().contentTransition(.numericText())
        if !about.isEmpty {
          Text(about).font(.sans(15, .subheadline)).foregroundStyle(.secondary).monospacedDigit()
        }
      }
    }.accessibilityElement(children: .combine)
  }

  /// What one part does for the other. It is said only when both are there.
  @ViewBuilder private var together: some View {
    if hasWeight, let plan = draft.food {
      Section {
        switch plan.course {
        case .lose:
          if plan.wishes?.protein == nil {
            row(
              .symbol("fish.fill", .food), nil, "More protein while losing weight",
              "It helps keep the muscle the training builds.")
          }
          row(
            .topic(.training), nil, "The sets stay",
            "Muscle grows less while losing weight. The sets are there to keep it.")
        case .keep:
          row(
            .topic(.training), nil, "Strength and muscle can grow at the same weight", "")
        case .gain:
          row(
            .topic(.food), nil, "A little more food",
            "It is there for the muscle. A lot more gives mostly fat.")
        }
      } header: {
        Head("link", "Together")
      }
    }
  }

  private var button: some View {
    let isDone = draft.isFollowed
    return Button {
      guard !isWorking else { return }
      isWorking = true
      Task {
        defer { isWorking = false }
        await draft.follow()
      }
    } label: {
      Label(
        isDone ? "Following" : "Follow this plan", systemImage: isDone ? "checkmark" : "target"
      ).font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
    }.buttonStyle(.borderedProminent).tint(.brand)
      .foregroundStyle(isDone || draft.isStuck ? Color.secondary : .onBrand)
      .disabled(isDone || draft.isStuck)
      .padding(.horizontal, 20).padding(.bottom, 8)
  }

  /// Opens the page as if something had been chosen, from what the app was started with.
  private func pretend() {
    #if DEBUG
      let start = UserDefaults.standard
      if let goal = start.string(forKey: "goal").flatMap(Goal.init) { draft.aim.goal = goal }
      if start.bool(forKey: "stretches") { draft.aim.stretches = true }
      if let first = start.string(forKey: "first") {
        draft.aim.focus = Set(first.split(separator: ",").compactMap { Area(rawValue: String($0)) })
      }
      let length = start.integer(forKey: "minutes")
      if length > 0 { draft.aim.minutes = length }
      let days = start.integer(forKey: "days")
      if Program.counts.contains(days) { draft.aim.days = days }
      if start.bool(forKey: "balance") { draft.aim.balance = true }
      if start.bool(forKey: "optimize") {
        store.optimize(to: store.fitted(draft.aim))
        kitchen.review(store.log)
      }
      if start.bool(forKey: "plan") { path = [.training] }
      if start.bool(forKey: "targets") { path = [.targets] }
    #endif
  }
}
extension String {
  /// With a capital first, and the rest in small letters.
  fileprivate var capitalizedOnce: String { prefix(1).uppercased() + dropFirst().lowercased() }
}

/// When the goal is likely, and what can be done when the date is too soon. It never says that
/// something is impossible, and never offers less food.
private struct PlanVerdict: View {
  var draft: PlanDraft, plan: FoodPlan
  var body: some View {
    let diary = draft.diary
    let weeks = diary.weeks(plan)
    if diary.needsCare != true, let goal = plan.goal, let kg = diary.kg {
      if let by = plan.wishes?.by, let likely = diary.likely(plan, at: .now) {
        let pace = abs(goal - kg) / (by.timeIntervalSinceNow / Diary.day / 7)
        Section {
          words(
            "exclamationmark.triangle", "A faster pace than Stabel plans",
            "\(goal.formatted()) kg by \(day(by)) takes \(pace.weight) kg a week.\(plan.course == .lose && pace > kg * 0.007 ? " Losing that fast can cost muscle." : "") The food stays as it is."
          )
          if let weeks {
            // A week more, since the plan is only an estimate.
            let later = Date.now + (weeks + 1) * 7 * Diary.day
            choice("calendar", "Move the date", "To \(day(later))") { draft.wishes.by = later }
          }
          if abs(likely - kg) >= 0.5 {
            choice(
              "scalemass", "Aim for \(likely.formatted()) kg",
              "At the pace of the plan, by \(day(by))"
            ) {
              draft.goal = likely
            }
          }
        }
      } else if plan == Kitchen.shared.plan, let known = Kitchen.shared.arrival(at: .now),
        let text = known.span.map(between)
      {
        Section { words("flag", text, "If it goes on as now.") }
      } else {
        Section {
          words(
            "flag",
            weeks.map { weeks in
              let count = max(1, Int(weeks.rounded()))
              return "About \(count) \(count == 1 ? "week" : "weeks") at the pace of the plan"
            }
              ?? "Hard to say when",
            weeks == nil
              ? "The goal is far away, or the pace is slow."
              : "About \(abs(plan.pace).weight) kg a week. It is an estimate until the plan has been followed for at least three weeks, with weighings."
          )
        }
      }
    }
  }
  private func words(_ symbol: String, _ name: String, _ about: String) -> some View {
    IconRow {
      Icon(.symbol(symbol, .weight), size: 40)
      VStack(alignment: .leading, spacing: 1) {
        Text(name).fontWeight(.medium)
        Text(about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
    }.accessibilityElement(children: .combine)
  }
  private func choice(
    _ symbol: String, _ name: String, _ about: String, _ act: @escaping () -> Void
  ) -> some View {
    Button {
      withAnimation { act() }
    } label: {
      Label {
        VStack(alignment: .leading, spacing: 1) {
          Text(name)
          Text(about).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      } icon: {
        Image(systemName: symbol)
      }.labelStyle(.row)
    }.tint(.primary)
  }
  private func between(_ span: ClosedRange<Date>) -> String {
    "Between \(day(span.lowerBound)) and \(day(span.upperBound))"
  }
  private func day(_ date: Date) -> String {
    let isNear = Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
    return date.formatted(
      isNear ? .dateTime.day().month(.wide) : .dateTime.day().month(.wide).year())
  }
}

/// Asked before losing weight, a date, or figures of one's own. It can be changed for as long as it
/// matters.
struct CareQuestion: View {
  /// The plan that is being made, when it is asked for one.
  var draft: PlanDraft?
  private let kitchen = Kitchen.shared
  var body: some View {
    let answer = kitchen.careNeedsAnswer ? nil : kitchen.diary.needsCare
    Section {
      Picker(
        "Pregnant, breastfeeding, or an eating disorder now or before",
        selection: Binding {
          answer
        } set: { new in
          guard let new else { return }
          withAnimation {
            kitchen.answer(needsCare: new, Store.shared.log)
            guard new, let draft else { return }
            draft.wishes = .init()
            if draft.shown == .lose { (draft.course, draft.goal) = (.keep, nil) }
          }
        }
      ) {
        if answer == nil { Text("Choose").tag(Bool?.none) }
        Text("No").tag(Bool?.some(false))
        Text("Yes").tag(Bool?.some(true))
      }.tint(.primary)
    } header: {
      Head("heart.fill", "One question first")
    } footer: {
      Text(
        answer == true
          ? "There is no plan for losing weight, no date, and calories are hidden. A doctor or midwife can help with food."
          : "Eating less can do harm with any of these. The answer stays on this phone, out of the backup."
      ).foregroundStyle(.secondary)
    }
  }
}
extension Without {
  var name: String {
    switch self {
    case .overhead: "Pressing overhead"
    case .squats: "Squats, lunges and leg press"
    case .back: "Heavy load on the back"
    case .hanging: "Hanging from a bar"
    case .oneLeg: "Standing on one leg"
    case .jumping: "Jumping"
    }
  }
}
