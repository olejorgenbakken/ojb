import Charts
import SwiftUI

/// The last seven days with what each came to, and all there is about the one that is chosen, which is
/// today until another is.
struct WeekSection: View {
  var open: (Place) -> Void
  /// Nothing is today, so that it is also right after midnight.
  @State private var chosen: Date?
  var body: some View {
    let today = Calendar.current.startOfDay(for: .now)
    let log = Store.shared.log
    Section {
      WeekDays(chosen: chosen ?? today) { chosen = $0 == today ? nil : $0 }
      Text(chosen?.day ?? "Today").fontWeight(.semibold).accessibilityAddTraits(.isHeader)
        .listRowSeparator(.visible, edges: .top).listRowSeparator(.hidden, edges: .bottom)
      DayRows(day: chosen ?? today, open: open).listRowSeparator(.hidden)
      NavigationLink("The whole week", value: Place.week)
        .listRowSeparator(.visible, edges: .top)
    } header: {
      Head(
        "calendar", "The week", "\(log.sessionsInWeek(to: .now)) of \(log.plans.count) sessions")
    }
  }
}
/// One row for each thing that is known about a day. A tap opens where it is.
private struct DayRows: View {
  var day: Date
  var open: (Place) -> Void
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  var body: some View {
    let calendar = Calendar.current
    let isToday = calendar.isDateInToday(day)
    training(isToday)
    if Shown.food.isOn, kitchen.isOpen, !kitchen.isUnread, kitchen.diary.isBegun {
      row(.topic(.food), food) {
        if isToday { Model.shared.page = .food } else { open(.day(day)) }
      }
    }
    if Shown.recovery.isOn, let slept = kitchen.body.sleep.value(on: day) {
      row(
        .topic(.sleep), "Slept \(slept.hours)", slept < WeekMarks.sleep ? "Goal 7:00" : ""
      ) { open(.sleep) }
    }
    if let steps = kitchen.body.steps.value(on: day) {
      let goal = kitchen.stepGoal(at: .now)
      row(
        .symbol("figure.walk", .brand),
        "\(Int(steps).formatted())\(goal.map { " of \($0.formatted())" } ?? "") steps")
    }
    let cardio = kitchen.body.cardio.efforts.filter { calendar.isDate($0.at, inSameDayAs: day) }
      .reduce(0) { $0 + $1.minutes }
    if cardio >= 1 { row(.topic(.heart), "\(Int(cardio)) min cardio") { open(.cardio) } }
    if Shown.weight.isOn {
      let kg = kitchen.diary.weighings.last { calendar.isDate($0.at, inSameDayAs: day) }?.kg
      // Weight has no tab, so today is always the way to it.
      if kitchen.hidesWeight {
        if isToday { row(.topic(.weight), "Weight") { open(.weight) } }
      } else if let kg {
        row(.topic(.weight), "\(kg.weight) kg") { open(.weight) }
      } else if isToday {
        row(.topic(.weight), "Weight", "None today") { open(.weight) }
      }
    }
  }
  @ViewBuilder private func training(_ isToday: Bool) -> some View {
    let done = store.log.workouts.filter { Calendar.current.isDate($0.began, inSameDayAs: day) }
    ForEach(done, id: \.id) { one in
      row(.topic(.training), one.name, one.sets == 1 ? "1 set" : "\(one.sets) sets") {
        open(.session(one.id))
      }
    }
    if isToday, let active = store.active {
      row(.topic(.training), active.name, "Now") { Model.shared.training = true }
    } else if isToday, WeekMarks.isPlanned, let next = store.workout {
      row(.topic(.training), next.name, "Next") { Model.shared.page = .training }
    } else if done.isEmpty {
      row(.topic(.training), "No session")
    }
  }
  private var food: String {
    let eaten = kitchen.diary.total(on: day)
    guard !kitchen.diary.eaten(on: day).isEmpty else { return "No food written down" }
    // A figure to reach can do harm to somebody with an eating disorder.
    let hasTargets = kitchen.diary.needsCare != true && kitchen.diary.hadTargets(on: day)
    let targets = hasTargets ? kitchen.targets : nil
    func of(_ value: Double, _ all: Double?) -> String {
      Int(value.rounded()).formatted()
        + (all.map { " of \(Int($0.rounded()).formatted())" } ?? "")
    }
    if Shown.calories.isOn { return "\(of(eaten.kcal, targets?.kcal)) kcal" }
    if Shown.nutrients.isOn { return "\(of(eaten.protein, targets?.protein)) g protein" }
    return "Food written down"
  }
  @ViewBuilder private func row(
    _ mark: Mark, _ name: String, _ note: String = "", _ open: (() -> Void)? = nil
  ) -> some View {
    let label = Ends {
      IconRow {
        Icon(mark, size: 36)
        Text(name).fontWeight(.medium)
      }
    } end: {
      HStack(spacing: 8) {
        if !note.isEmpty { Text(note).foregroundStyle(.secondary) }
        if open != nil { Sign("chevron.right") }
      }
    }.monospacedDigit().contentShape(.rect)
    if let open {
      Button(action: open) { label }.buttonStyle(.plain)
    } else {
      label.accessibilityElement(children: .combine)
    }
  }
}

/// What is shown under each of the seven days.
private struct WeekMarks {
  enum Mark { case met, less, planned, noted }
  struct Line: Identifiable {
    var symbol: String, color: Color
    /// What is said of a day: when it was reached, and when it was not.
    var met: String, less: String
    var days: [Date: Mark]
    var id: String { symbol }
  }
  /// Hours. The least for most adults.
  static let sleep = 7.0
  /// A session is still to be done today.
  static var isPlanned: Bool {
    let store = Store.shared
    return store.active == nil && store.workout?.entries.isEmpty == false
      && (store.log.daysAway(at: .now) != nil || !store.log.hasTrainedEnough(at: .now))
  }
  var lines: [Line] = []
  init(_ days: [Date]) {
    let store = Store.shared
    let kitchen = Kitchen.shared
    let calendar = Calendar.current
    func each(_ mark: (Date) -> Mark?) -> [Date: Mark] {
      Dictionary(uniqueKeysWithValues: days.compactMap { day in mark(day).map { (day, $0) } })
    }
    let trained = Set(store.log.workouts.map { calendar.startOfDay(for: $0.began) })
    lines = [
      Line(
        symbol: "dumbbell.fill", color: .brand, met: "trained", less: "",
        days: each {
          trained.contains($0)
            ? .met : calendar.isDateInToday($0) && Self.isPlanned ? .planned : nil
        })
    ]
    if Shown.food.isOn, kitchen.isOpen, !kitchen.isUnread, kitchen.diary.isBegun {
      // Without a target, or for somebody it could do harm, writing it down is all that is asked.
      let targets = kitchen.diary.needsCare == true ? nil : kitchen.targets
      lines.append(
        Line(
          symbol: "fork.knife", color: .food,
          met: "food as planned", less: "food written down",
          days: each { day in
            guard !kitchen.diary.eaten(on: day).isEmpty else { return nil }
            guard let targets, kitchen.diary.hadTargets(on: day) else { return .noted }
            return kitchen.diary.total(on: day).meets(
              targets, energy: Shown.calories.isOn, protein: Shown.nutrients.isOn,
              mayBeMore: kitchen.diary.isUnderweight) ? .met : .less
          }))
    }
    if Shown.recovery.isOn, !kitchen.body.sleep.days.isEmpty {
      lines.append(
        Line(
          symbol: "bed.double.fill", color: .recovery, met: "slept enough", less: "slept less",
          days: each { kitchen.body.sleep.value(on: $0).map { $0 >= Self.sleep ? .met : .less } }))
    }
    if let goal = kitchen.stepGoal(at: .now), !kitchen.body.steps.days.isEmpty {
      lines.append(
        Line(
          symbol: "figure.walk", color: .brand, met: "steps reached", less: "fewer steps",
          days: each { kitchen.body.steps.value(on: $0).map { $0 >= Double(goal) ? .met : .less } })
      )
    }
  }
}
extension Vital {
  fileprivate func value(on day: Date) -> Double? {
    days.last { Calendar.current.isDate($0.date, inSameDayAs: day) }?.value
  }
}
/// Seven days, to choose one of, with an icon for each thing that was done. It is filled when the goal
/// for the day was reached, pale when it was not, and a dot when nothing is known.
struct WeekDays: View {
  /// The last of them.
  var end = Calendar.current.startOfDay(for: .now)
  var chosen: Date?
  var choose: (Date) -> Void
  @Environment(\.dynamicTypeSize) private var size
  @ScaledMetric(relativeTo: .caption) private var side = 28.0
  var body: some View {
    let calendar = Calendar.current
    let days = (0..<7).reversed().compactMap {
      calendar.date(byAdding: .day, value: -$0, to: end)
    }
    let lines = WeekMarks(days).lines
    let row = HStack(spacing: 2) { ForEach(days, id: \.self) { cell($0, lines) } }
    Group {
      if size.isAccessibilitySize {
        // Seven columns have no room for letters this large.
        ScrollView(.horizontal) { row }.scrollIndicators(.hidden).defaultScrollAnchor(.trailing)
      } else {
        row
      }
    }.listRowInsets(.horizontal, 8)
  }
  private func cell(_ day: Date, _ lines: [WeekMarks.Line]) -> some View {
    let isChosen = day == chosen
    let said = lines.compactMap { line -> String? in
      switch line.days[day] {
      case .met: line.met
      case .less: line.less
      case .planned: "session next"
      case .noted: "food written down"
      case nil: nil
      }
    }
    return Button {
      choose(day)
    } label: {
      VStack(spacing: 6) {
        VStack(spacing: 1) {
          Text(day, format: .dateTime.weekday(.narrow)).font(.sans(13, .caption))
          Text(day, format: .dateTime.day()).font(.sans(17, .body, bold: true)).monospacedDigit()
        }
        ForEach(lines) { mark($0.days[day], $0) }
      }
      .frame(maxWidth: .infinity, minHeight: 44)
      .padding(.vertical, 8).padding(.horizontal, size.isAccessibilitySize ? 12 : 0)
      .background(.primary.opacity(isChosen ? 0.08 : 0), in: .rect(cornerRadius: 16))
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(([day.day] + said).joined(separator: ", "))
    .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
  }
  @ViewBuilder private func mark(_ mark: WeekMarks.Mark?, _ line: WeekMarks.Line) -> some View {
    let side = min(side, 40)
    let image = Image(systemName: line.symbol).font(.system(size: side * 0.46, weight: .semibold))
      .frame(width: side, height: side)
    if drawing.hasPrefix("654") || drawing == "524A" || drawing == "524B" {
      if let mark {
        image.overlay {
          if mark != .noted {
            Circle().strokeBorder(.primary.opacity(0.12), lineWidth: 3)
            Circle().trim(from: 0, to: mark == .met ? 1 : mark == .planned ? 0 : 0.65)
              .stroke(line.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
              .rotationEffect(.degrees(-90)).padding(1.5)
          }
        }
      } else {
        Text("–").foregroundStyle(.secondary).frame(width:side,height:side)
      }
    } else {
    switch mark {
    case .met, .noted: image.foregroundStyle(line.color.ink).background(line.color, in: .circle)
    case .less:
      // Yellow is too bright to be read on white.
      let ink = line.color.isFill ? Color.primary : line.color
      image.foregroundStyle(ink).background(ink.opacity(0.14), in: .circle)
    case .planned: image.overlay { Circle().strokeBorder(.primary, lineWidth: 2) }
    case nil:
      Circle().fill(.primary.opacity(0.4)).frame(width: 5, height: 5)
        .frame(width: side, height: side)
    }
    }
  }
}

/// What the last seven days came to, and the way to each of them and to those before.
struct WeekPage: View {
  @State private var day: Date?
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  var body: some View {
    let calendar = Calendar.current
    // The same seven days as the row on top.
    let first = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: .now))!
    let sessions = store.log.workouts.count { $0.began >= first }
    List {
      if drawing == "524A" || drawing == "524B" {
        let selected = ProcessInfo.processInfo.arguments.contains("-chosen")
        let friday = calendar.date(byAdding:.day,value:-1,to:.now)!
        Section {
          if drawing == "524A" {
            Button("Whole week") {}.frame(maxWidth:.infinity).buttonStyle(.bordered)
            WeekDays(chosen:selected ? friday:nil) { _ in }
          } else {
            Picker("Show",selection:.constant(selected ? 1:0)) {
              Text("Whole week").tag(0)
              Text(friday.day).tag(1)
            }
          }
        }
        Section {
          NavigationLink(value:Place.sessions) { LabeledContent("Training",value:selected ? "14 sets":"6 sets") }
          NavigationLink(value:Place.day(friday)) { LabeledContent("Food",value:selected ? "2,300 kcal":"2,150 kcal") }
          NavigationLink(value:Place.sleep) { LabeledContent("Sleep",value:selected ? "8 h 10 min":"7 h 20 min") }
          LabeledContent("Steps",value:selected ? "10,400":"7,800")
          NavigationLink(value:Place.weight) { LabeledContent("Weight",value:selected ? "71.8 kg":"72 kg") }
        } header: { Head("calendar",selected ? friday.day : "Daily average") }
        footer: { if !selected { Text("Training: 7 days. Food: 5 days. Sleep and steps: 6 days. Weight: 3 days.") } }
      } else {
      Section {
        WeekDays { day = $0 }
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      Section {
        NavigationLink(value: Place.sessions) {
          LabeledContent {
            Text(sessions == 1 ? "1 session" : "\(sessions) sessions")
          } label: {
            Label("Training", systemImage: "dumbbell")
          }.monospacedDigit().labeledContentStyle(GreyValue())
        }
      }
      if Shown.food.isOn, kitchen.isOpen, !kitchen.isUnread { FoodWeek() }
      }
      Section {
        NavigationLink {
          DaysPage()
        } label: {
          Label("Earlier days", systemImage: "calendar")
        }
      }
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle("The week").navigationBarTitleDisplayMode(.inline)
    .navigationDestination(item: $day) { DayPage(day: $0) }
  }
}
/// The food of the last seven days. A day that is not written down whole has no bar, as it is not known.
private struct FoodWeek: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  var body: some View {
    let diary = kitchen.diary
    let days = diary.wholeDays(7, before: .now)
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let first = calendar.date(byAdding: .day, value: -7, to: today)!
    let known = Set(days.map(\.date))
    let missing = (0..<7).map { calendar.date(byAdding: .day, value: $0, to: first)! }
      .filter { !known.contains($0) }
    if !diary.bites.isEmpty {
      Section {
        if Shown.calories.isOn, !days.isEmpty { chart(days, first) }
        if Shown.calories.isOn || Shown.nutrients.isOn, let average = diary.average(at: .now) {
          Facts {
            if Shown.calories.isOn {
              Fact(.topic(.food), Int(average.kcal.rounded()).formatted(), "kcal a day")
            }
            if Shown.nutrients.isOn {
              Fact(.symbol("fish.fill", .food), "\(Int(average.protein.rounded())) g", "Protein")
              if let fibre = average.fibre {
                let isLeast = Intake.fibre(in: diary.week(at: .now).bites).isLeast
                Fact(
                  .symbol("leaf.fill", .food),
                  "\(isLeast ? "At least " : "")\(Int(fibre.rounded())) g", "Fibre")
              }
            }
          }
          if Shown.nutrients.isOn {
            let lowest = diary.lowest(at: .now).map {
              $0.name.prefix(1).lowercased() + $0.name.dropFirst()
            }
            let week = diary.week(at: .now)
            NavigationLink {
              NutrientsPage(name: "A day this week", bites: week.bites, days: week.days)
            } label: {
              Label {
                VStack(alignment: .leading, spacing: 1) {
                  Text("All nutrients")
                  if !lowest.isEmpty {
                    Text("Lowest: \(lowest.formatted(.list(type: .and)))")
                      .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
                  }
                }
              } icon: {
                Image(systemName: "list.bullet")
              }
            }
          }
        }
      } header: {
        let note = missing.isEmpty ? nil : "\(known.count) of 7 days known"
        let label =
          if let note, missing.count == 1 {
            "Food, \(note), no complete data for \(missing[0].formatted(.dateTime.weekday(.wide)))"
          } else if let note { "Food, \(note)" } else { "Food" }
        Head("fork.knife", "Food", note)
          .accessibilityElement(children: .ignore).accessibilityLabel(label)
      }.listRowSeparator(.hidden)
    }
  }
  private func chart(_ days: [(date: Date, eaten: Nutrients)], _ first: Date) -> some View {
    let diary = kitchen.diary
    let calendar = Calendar.current
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now))!
    let hasToday = !diary.eaten(on: .now).isEmpty
    let today = diary.total(on: .now).kcal
    return VStack(alignment: .leading) {
      if let kcal = kitchen.targets?.kcal {
        Text("Target today: \(kcal.formatted()) kcal")
          .font(.sans(13, .caption)).foregroundStyle(.secondary)
      }
      if !hasToday {
        Text("Nothing logged today").font(.sans(13, .caption)).foregroundStyle(.secondary)
      } else if today.rounded() < 1 {
        Text("No calories logged today").font(.sans(13, .caption)).foregroundStyle(.secondary)
      }
      Chart {
        ForEach(days, id: \.date) { day in
          BarMark(
            x: .value("Day", day.date, unit: .day), y: .value("Eaten", day.eaten.kcal), width: 22
          ).foregroundStyle(Color.secondary.opacity(0.6)).cornerRadius(5)
        }
        if hasToday, today.rounded() >= 1 {
          BarMark(
            x: .value("Day", Date.now, unit: .day),
            y: .value("Eaten", today), width: 22
          ).foregroundStyle(Color.food).cornerRadius(5)
            .accessibilityLabel("Today so far")
            .accessibilityValue("\(Int(today.rounded())) kcal")
        }
        if let kcal = kitchen.targets?.kcal {
          RuleMark(y: .value("Target", kcal)).foregroundStyle(.primary)
            .lineStyle(.init(lineWidth: 1.5, dash: [3, 4]))
        }
      }
      .accessibilityLabel("Energy, kcal a day")
      .dynamicTypeSize(...DynamicTypeSize.accessibility2)
      .chartXScale(domain: first...tomorrow)
      .chartYAxis {
        if !size.isAccessibilitySize {
          AxisMarks(values: .automatic(desiredCount: 3)) {
            AxisValueLabel().font(.sans(12, .caption)).foregroundStyle(Color.grey)
          }
        }
      }
      .chartXAxis {
        AxisMarks(values: .stride(by: .day)) { tick in
          if let date = tick.as(Date.self) {
            AxisValueLabel(centered: true) {
              Text(date, format: .dateTime.weekday(.narrow))
                .font(.sans(12, .caption))
                .fontWeight(Calendar.current.isDateInToday(date) ? .semibold : .regular)
                .foregroundStyle(Color.grey)
            }
          }
        }
      }.frame(height: 150)
    }
  }
}

/// Everything that is known about one day: the training, the night, the steps and the food.
struct DayPage: View {
  @State private var day: Date
  /// The days on top stay where they are while one of them is chosen.
  private let end: Date
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  init(day: Date) {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let isRecent = calendar.dateComponents([.day], from: day, to: today).day.map { $0 < 7 } ?? true
    end = isRecent ? today : calendar.date(byAdding: .day, value: 3, to: day) ?? day
    _day = State(initialValue: day)
  }
  var body: some View {
    let calendar = Calendar.current
    let sessions = store.log.workouts.filter { calendar.isDate($0.began, inSameDayAs: day) }
    List {
      Section {
        WeekDays(end: end, chosen: day) { day = $0 }
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      facts
      Section {
        ForEach(sessions, id: \.id) { workout in
          NavigationLink {
            SessionPage(id: workout.id)
          } label: {
            LabeledContent {
              Text(workout.sets == 1 ? "1 set" : "\(workout.sets) sets")
            } label: {
              Text(workout.name)
            }.monospacedDigit().labeledContentStyle(GreyValue())
          }
        }
        if sessions.isEmpty { Text("No session").foregroundStyle(.secondary) }
      } header: {
        Head("dumbbell.fill", "Training")
      }
      if Shown.food.isOn, kitchen.isOpen, !kitchen.isUnread {
        // What was removed on one day is not offered back on another.
        DayFood(day: day).id(day)
      }
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle(day.day).navigationBarTitleDisplayMode(.inline)
  }
  @ViewBuilder private var facts: some View {
    let calendar = Calendar.current
    let body = kitchen.body
    let slept = Shown.recovery.isOn ? body.sleep.value(on: day) : nil
    let steps = body.steps.value(on: day)
    let cardio = body.cardio.efforts.filter { calendar.isDate($0.at, inSameDayAs: day) }
      .reduce(0) { $0 + $1.minutes }
    // Figures can do harm to somebody with an eating disorder.
    let weighing =
      Shown.weight.isOn && !kitchen.hidesWeight
      ? kitchen.diary.weighings.last { calendar.isDate($0.at, inSameDayAs: day) } : nil
    if slept != nil || steps != nil || cardio >= 1 || weighing != nil {
      Section {
        Facts {
          if let slept { Fact(.topic(.sleep), slept.hours, "Slept") }
          if let steps {
            Fact(.symbol("figure.walk", .brand), Int(steps).formatted(), "Steps")
          }
          if cardio >= 1 { Fact(.topic(.heart), "\(Int(cardio)) min", "Cardio") }
          if let weighing { Fact(.topic(.weight), "\(weighing.kg.weight) kg", "Weight") }
        }.padding(.vertical, 4)
      }
    }
  }
}
