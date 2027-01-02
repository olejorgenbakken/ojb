import SwiftUI

let drawing = UserDefaults.standard.bool(forKey: "example") ? (UserDefaults.standard.string(forKey: "drawing") ?? "").components(separatedBy: "-")[0].replacingOccurrences(of: "654today", with: "") : ""

/// The goal and how it goes, one suggestion, and the week. The session is on Training, and what is
/// left to eat is on Food.
struct PlanPage: View {
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  @AppStorage("foodLater") private var isFoodLater = false
  /// When Log was last open, so that what the app changed since is seen from here.
  @AppStorage("logSeen") private var seen = 0.0
  @State private var log = false
  @State private var choosing = false
  @State private var editingPlan = false
  @State private var gym = false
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
        GoalCard(signs: kitchen.signs(at: .now), merged: drawing.hasPrefix("654"))
        if drawing.hasPrefix("654") {
          Section {
            if let next = store.workout {
              LabeledContent("Next session", value: next.name)
            }
          }
        }
        suggested
        if drawing.hasPrefix("654") {
          Section {
            if drawing == "654B" {
              Menu("Change plan and log") {
                Button("Change plan") { editingPlan = true }
                Button("Log") { log = true }
              }.frame(maxWidth: .infinity)
            } else {
              HStack {
                Button { log = true } label: {
                  Label("Log", systemImage: "clock.arrow.circlepath").frame(maxWidth: .infinity)
                }
                Button { editingPlan = true } label: {
                  Text("Change plan").frame(maxWidth: .infinity)
                }
              }.buttonStyle(.bordered).controlSize(.large)
            }
          }.listRowBackground(Color.clear).listRowInsets(.horizontal,0)
        } else {
        WeekSection { path.append($0) }
        Section {
          Button {
            log = true
          } label: {
            Ends {
              Label("Log", systemImage: "clock.arrow.circlepath")
            } end: {
              HStack(spacing: 8) {
                if news > 0 { Text("\(news) changed").foregroundStyle(.secondary) }
                Sign("chevron.right")
              }
            }.contentShape(.rect)
          }.buttonStyle(.plain).accessibilityHint("Opens what was done and changed")
        }
        }
      }
      .labelStyle(.row).listSectionSpacing(22)
      .navigationTitle("Plan")
      .sheet(isPresented: $editingPlan) { YourPlan() }
      .sheet(isPresented: $gym) { SpotList(editing: store.log.spot) }
      .task {
        await store.whenRead()
        if drawing.hasPrefix("152") || drawing == "508B" || drawing == "508settings" { choosing = true }
        if drawing.hasPrefix("653") { editingPlan = true }
        if drawing.hasPrefix("524") { path.append(Place.week) }
        if drawing.hasPrefix("500") { gym = true }
        if drawing.hasPrefix("312") {
          try? await Task.sleep(for: .seconds(2))
          if let meal = Serving.all(kitchen.diary.eaten(on: .now)).first {
            path.append(Place.plate(meal))
          } else if let meal = Serving.all(kitchen.diary.bites).last {
            path.append(Place.plate(meal))
          }
        }
      }
      .opensPlaces()
      .toolbar {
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
      .sheet(isPresented: $log) {
        seen = Date.now.timeIntervalSinceReferenceDate
      } content: {
        Changes()
      }
      .onAppear {
        if ProcessInfo.processInfo.arguments.contains("-changes") { log = true }
        if ProcessInfo.processInfo.arguments.contains("-shown") { choosing = true }
      }
    }
  }
  /// One at a time: what waits for an answer, then a plan that can be kept, then a tip.
  @ViewBuilder private var suggested: some View {
    let asks = Ask.all(isFoodLater: isFoodLater)
    if let first = asks.first {
      AskSection(ask: first, more: asks.count - 1) { log = true }.id(first.id)
    } else if store.active == nil, store.log.hurting.isEmpty, let fewer = store.log.fewer(at: .now)
    {
      FewerSessions(count: fewer)
    } else if let tip = AdviceRow() {
      Section {
        tip
      } header: {
        Head("lightbulb", "Suggested")
      }
    }
  }
  /// What the app changed by itself in the last three days, and has not been looked at.
  private var news: Int {
    let since = max(Date.now - 3 * 86_400, Date(timeIntervalSinceReferenceDate: seen))
    let shifts = Shown.food.isOn ? kitchen.diary.shifts.count { $0.date > since && !$0.isOff } : 0
    let easier = store.log.changes.count {
      guard case .easyWeek = $0.kind else { return false }
      return $0.answer == .yes && $0.date > since
    }
    return shifts + easier
  }
}
extension Diary.Sign {
  fileprivate var isFalling: Bool { if case .falling = self { true } else { false } }
}

/// What the plan is for, where it stands, and what has to be looked at. It opens the whole plan.
private struct GoalCard: View {
  var signs: [Diary.Sign]
  var merged = false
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
          if !merged || (drawing == "654B" && signs.isEmpty) { progress(aim) }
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
      if merged {
        if drawing == "654B" && signs.isEmpty {
          NavigationLink(value: Place.weight) { Label("Weight", systemImage:"scalemass") }
        }
        WeekDays(chosen: Calendar.current.startOfDay(for: .now)) { _ in }
        NavigationLink("The whole week", value: Place.week)
      }
    }
    .task(id: aim) { longest = await store.proposal(for: aim).now.minutes }
  }
  /// The weight that is the goal, when it may be shown.
  private var goal: Double? {
    let diary = kitchen.diary
    guard Shown.food.isOn, Shown.weight.isOn, diary.needsCare != true,
      diary.person.isAdult(at: .now), !diary.isUnderweight
    else { return nil }
    return kitchen.plan?.goal
  }
  private var hasWeight: Bool { goal != nil && kitchen.diary.kg != nil }
  @ViewBuilder private func progress(_ aim: Aim) -> some View {
    let trend = kitchen.diary.trend.filter { $0.date > .now - 56 * Diary.day }
    let climbs = store.log.climbs(of: Muscle.trained.map(\.parts), until: .now)
    if let goal, let kg = kitchen.diary.kg, trend.count > 1 {
      let isFalling = signs.contains(where: \.isFalling)
      let span = isFalling ? nil : kitchen.arrival(at: .now)?.span
      WayChart(
        points: trend, color: .weight, fill: .weight.opacity(0.13), now: "\(kg.weight) kg",
        goal: (goal, "\(goal.formatted()) kg"), span: span, when: arrival, isWeight: true)
      if !signs.contains(where: { $0 != .little }) {
        Facts {
          Moved("\((kg - trend[0].value).signed) kg", "Weight")
          if let strength = strength(climbs) { Moved(strength, "Strength") }
          sessions
        }.accessibilityElement(children: .combine)
      }
    } else if let first = climbs.first, let best = first.times.last {
      let unit = best.body > 0 ? "reps" : "kg"
      WayChart(
        points: first.times.map { .init(date: $0.date, value: $0.best) }, color: .brandText,
        fill: .brand.opacity(0.35),
        now: "\(Int(best.best.rounded())) \(unit)", name: "\(first.lift.name), estimated best")
      Facts {
        ForEach(climbs.filter { $0.times.climb != nil }.prefix(2), id: \.lift.id) { one in
          if let climb = one.times.climb { Moved(climb.text, one.lift.name) }
        }
        sessions
      }.accessibilityElement(children: .combine)
    } else {
      Facts { figures(aim) }
    }
  }
  /// The middle one, so that a single exercise does not decide it. One without a clear change is none.
  private func strength(_ climbs: [(lift: Lift, times: [Exposure])]) -> String? {
    let parts = climbs.compactMap(\.times.climb).map { $0.gain != 0 ? $0.share : 0 }.sorted()
    guard parts.count > 1 else { return nil }
    let middle = (parts[(parts.count - 1) / 2] + parts[parts.count / 2]) / 2
    guard abs(middle) >= 0.005 else { return "About the same" }
    return middle.formatted(
      .percent.precision(.fractionLength(0)).sign(strategy: .always(includingZero: false)))
  }
  @ViewBuilder private var sessions: some View {
    if let kept = store.log.kept(until: .now) {
      Moved("\(kept.done) of \(kept.planned)", "Sessions")
    }
  }
  /// Until there is something to draw.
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

/// How much something changed over the time the chart shows.
private struct Moved: View {
  var value: String, name: String
  init(_ value: String, _ name: String) { (self.value, self.name) = (value.whole, name) }
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(value).font(.sans(20, .title3, bold: true)).monospacedDigit().oneLine(0.7)
      Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary).oneLine(0.7)
    }.frame(maxWidth: .infinity, alignment: .leading)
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
          did(row(.topic(.food), more, "It can be undone in Log"))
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
          Text("It can be undone in Log.").foregroundStyle(.secondary)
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
