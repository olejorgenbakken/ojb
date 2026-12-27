import SwiftUI

/// Training, food, sleep and walking as one plan: where it goes, what it asks for, and how the
/// last days went.
struct PlanPage: View {
  private enum Sheet: Identifiable {
    case training, food
    var id: Self { self }
  }
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @State private var path = NavigationPath()
  @State private var sheet: Sheet?
  var body: some View {
    NavigationStack(path: $path) {
      List {
        goal
        if let fits { Section { fits } }
        parts
        WeekGrid()
        Section {
          NavigationLink(value: Place.training) { Label("Muscles", systemImage: "figure") }
          NavigationLink(value: Place.library(nil)) {
            Label("Exercises", systemImage: "list.bullet")
          }
          if Shown.food.isOn {
            NavigationLink(value: Place.food) { Label("Food", systemImage: "fork.knife") }
          }
        }
      }
      .labelStyle(.row).listSectionSpacing(22)
      .navigationTitle("Plan")
      .opensPlaces()
      .sheet(item: $sheet) { sheet in
        switch sheet {
        case .training: GoalPage()
        case .food: FoodPlanPage()
        }
      }
      .task { await launch() }
    }
  }
  /// The page a sketch was started at.
  private func launch() async {
    let start = UserDefaults.standard
    if start.string(forKey: "tab") == "training" { path.append(Place.training) }
    if start.string(forKey: "goal") != nil { sheet = .training }
    await Library.shared.load()
    if let id = start.string(forKey: "exercise"), let exercise = Library.shared.byID[id] {
      path.append(Place.exercise(exercise))
    } else if let muscle = start.string(forKey: "library") {
      path.append(Place.library(muscle == "all" ? nil : muscle))
    }
  }

  private var goal: some View {
    let diary = kitchen.diary
    return Section {
      VStack(alignment: .leading, spacing: 4) {
        Text("Train for \(store.log.aim.name.lowercased())")
          .font(.sans(28, .title, bold: true))
        if Shown.food.isOn, Shown.weight.isOn, let plan = diary.plan {
          Text(
            diary.arrival(at: .now).map {
              "\(plan.name) by \($0.formatted(.dateTime.day().month(.wide)))"
            } ?? plan.name
          ).foregroundStyle(.secondary)
        }
      }
      if Shown.weight.isOn, !diary.trend.isEmpty { GoalChart() }
    }.listRowSeparator(.hidden)
  }
  /// Said only when the food takes the body another way than the training needs.
  private var fits: Label<Text, Image>? {
    guard Shown.food.isOn, Shown.weight.isOn, let plan = kitchen.diary.plan else { return nil }
    let better = kitchen.diary.suggested(for: store.log.aim.goal)
    return switch (plan.course, better) {
    case (.lose, .gain):
      Label(
        "The training is for bigger muscles, and the food is for less weight. Muscle grows slower then.",
        systemImage: "exclamationmark.triangle")
    case (.gain, .lose):
      Label(
        "The food is for more weight. At this weight, muscle can grow without it.",
        systemImage: "exclamationmark.triangle")
    default: nil
    }
  }

  @ViewBuilder private var parts: some View {
    let log = store.log
    let diary = kitchen.diary
    let week = Date.now - 7 * Diary.day
    let done = log.workouts.count { $0.began > week }
    let steps = diary.stepGoal
    Section {
      Button {
        sheet = .training
      } label: {
        part(
          .topic(.training), "Train", "\(log.plans.count) sessions a week",
          "\(done) in the last 7 days", isMet: done >= log.plans.count, opens: true)
      }.foregroundStyle(.primary)
      if Shown.food.isOn {
        Button {
          sheet = .food
        } label: {
          if let plan = diary.plan {
            let average = diary.average(at: .now)
            part(
              .topic(.food), "Eat", plan.targets.figures ?? "Enough food and protein",
              average.map { eaten in
                eaten.figures.map { "\($0) eaten a day" }
                  ?? (plan.isMet(by: eaten) ? "On target" : "Under target")
              } ?? "Known after 3 whole days",
              isMet: average.map { plan.isMet(by: $0) }, opens: true)
          } else {
            part(
              .topic(.food), "Eat", "Set up food", "How much to eat for what you train for",
              isMet: nil, opens: true)
          }
        }.foregroundStyle(.primary)
      }
      if Shown.recovery.isOn {
        measured(
          .topic(.sleep), "Sleep", "7 hours or more", kitchen.body.sleep.average(7, at: .now),
          least: 7, .recovery
        ) { "\($0.hours) a night" }
      }
      measured(
        .symbol("figure.walk", .brand), "Walk", "\(steps.formatted()) steps a day",
        kitchen.body.steps.average(7, at: .now), least: Double(steps), .facts
      ) { "\(Int($0).formatted()) a day" }
    }
  }
  /// A part that Apple Health knows.
  private func measured(
    _ mark: Mark, _ name: String, _ target: String, _ average: Double?, least: Double,
    _ kind: Health.Part, _ say: (Double) -> String
  ) -> some View {
    IconRow {
      part(mark, name, target, average.map(say) ?? "Not known", isMet: average.map { $0 >= least })
      if average == nil, Health.isThere {
        Button("Read") { Task { await kitchen.connect(kind) } }.buttonStyle(.bordered)
          .tint(.primary).accessibilityLabel("Read \(name.lowercased()) from Apple Health")
      }
    }
  }
  private func part(
    _ mark: Mark, _ name: String, _ target: String, _ now: String, isMet: Bool?, opens: Bool = false
  ) -> some View {
    HStack {
      IconRow {
        Icon(mark, size: 44, status: isMet.map { $0 ? .good : .near })
        VStack(alignment: .leading, spacing: 1) {
          Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          Text(target).fontWeight(.medium)
          Text(now).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      }
      Spacer(minLength: 4)
      if opens { Sign("chevron.right") }
    }.contentShape(.rect).accessibilityElement(children: .combine)
      .accessibilityValue(isMet.map { $0 ? "On target" : "Under target" } ?? "")
  }
}

/// Each part of the plan on each of the last seven days, to see what goes together.
private struct WeekGrid: View {
  private enum Answer {
    case met, missed, unknown
  }
  private struct Row {
    var mark: Mark, name: String, answers: [Answer], sum: String
  }
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let days = (0..<7).reversed().compactMap {
      calendar.date(byAdding: .day, value: -$0, to: today)
    }
    let trained = Set(store.log.workouts.map { calendar.startOfDay(for: $0.began) })
    let plan = kitchen.diary.plan
    let eaten = Dictionary(
      uniqueKeysWithValues: kitchen.diary.wholeDays(7, before: .now).map { ($0.date, $0.eaten) })
    let slept = byDay(kitchen.body.sleep)
    let walked = byDay(kitchen.body.steps)
    let sessions = store.log.workouts.count { $0.began >= days[0] }
    // What nothing is known about yet has no row.
    let isKnown = { (readings: [Date: Double]) in readings.keys.contains { $0 >= days[0] } }
    let rows =
      // A day without a session is a day of rest, and not a day that was missed.
      [
        row(
          .topic(.training), "Train", days,
          sum: "\(sessions) of \(store.log.plans.count) sessions"
        ) { trained.contains($0) ? .met : .unknown }
      ]
      + (Shown.food.isOn && kitchen.diary.isBegun
        ? [
          row(.topic(.food), "Eat", days) { day in
            guard let plan, let one = eaten[day] else { return .unknown }
            return plan.isMet(by: one) ? .met : .missed
          }
        ] : [])
      + (Shown.recovery.isOn && isKnown(slept)
        ? [
          row(.topic(.sleep), "Sleep", days) {
            slept[$0].map { $0 >= 7 ? .met : .missed } ?? .unknown
          }
        ] : [])
      + (!isKnown(walked)
        ? []
        : [
          row(.symbol("figure.walk", .brand), "Walk", days) { day in
            let isEnough = walked[day].map { $0 >= Double(kitchen.diary.stepGoal) }
            // Today is not over.
            return isEnough == true ? .met : isEnough == nil || day == today ? .unknown : .missed
          }
        ])
    Section {
      if size.isAccessibilitySize {
        // Eight columns have no room for letters this large.
        ForEach(rows, id: \.name) { row in
          IconRow {
            Icon(row.mark, size: 32)
            Text(row.name).fontWeight(.medium)
            Text(row.sum).foregroundStyle(.secondary)
          }.says(row.name, said(row, days))
        }
      } else {
        Grid(horizontalSpacing: 4, verticalSpacing: 10) {
          GridRow {
            Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
            ForEach(days, id: \.self) { day in
              Text(day, format: .dateTime.weekday(.narrow)).font(.sans(13, .caption))
                .fontWeight(day == today ? .semibold : .regular)
                .foregroundStyle(day == today ? .primary : .secondary).frame(maxWidth: .infinity)
            }
          }.accessibilityHidden(true)
          ForEach(rows, id: \.name) { row in
            GridRow {
              Icon(row.mark, size: 32)
              ForEach(days.indices, id: \.self) { sign(row.answers[$0]) }
            }.says(row.name, said(row, days))
          }
        }.dynamicTypeSize(...DynamicTypeSize.xxLarge)
      }
    } header: {
      Head("calendar", "7 days")
    }
  }
  private func byDay(_ vital: Vital) -> [Date: Double] {
    Dictionary(
      vital.days.suffix(10).map { (Calendar.current.startOfDay(for: $0.date), $0.value) },
      uniquingKeysWith: max)
  }
  private func row(
    _ mark: Mark, _ name: String, _ days: [Date], sum: String? = nil, _ answer: (Date) -> Answer
  ) -> Row {
    let answers = days.map(answer)
    return Row(
      mark: mark, name: name, answers: answers,
      sum: sum ?? "\(answers.count { $0 == .met }) of 7 days")
  }
  private func sign(_ answer: Answer) -> some View {
    Group {
      switch answer {
      case .met: Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.brand)
      case .missed: Image(systemName: "circle").foregroundStyle(.secondary)
      case .unknown:
        Image(systemName: "circle.fill").imageScale(.small).scaleEffect(0.4)
          .foregroundStyle(.tertiary)
      }
    }.font(.title2).frame(maxWidth: .infinity)
  }
  /// The sum, and then the days that were met and missed. The rest are not known.
  private func said(_ row: Row, _ days: [Date]) -> String {
    func list(_ answer: Answer, _ word: String) -> String? {
      let all = zip(days, row.answers).filter { $1 == answer }
        .map { $0.0.formatted(.dateTime.weekday(.wide)) }
      return all.isEmpty ? nil : "\(word) \(all.formatted())"
    }
    return [row.sum, list(.met, "Done"), list(.missed, "Missed")].compactMap(\.self)
      .joined(separator: ". ")
  }
}
extension View {
  fileprivate func says(_ name: String, _ value: String) -> some View {
    accessibilityElement(children: .ignore).accessibilityLabel(name).accessibilityValue(value)
  }
}
