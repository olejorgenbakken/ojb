import Charts
import SwiftUI

/// Eaten minus burned is what moves the weight.
struct Balance: View {
  var eaten: Int, burned: Int
  /// Kilos a week.
  var pace: Double
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    Facts {
      Fact(.topic(.food), eaten.formatted(), "Eaten")
      if !size.isAccessibilitySize { Sign("minus") }
      Fact(.topic(.burned), burned.formatted(), "Burned")
      if !size.isAccessibilitySize { Sign("arrow.right") }
      Fact(
        .topic(.weight), "\(pace.signed) kg", "A week",
        abs(pace) < 0.05 ? nil : pace < 0 ? .less : .more)
    }.padding(.vertical, 4)
  }
}
/// The balance as it has been. It is not there until enough food is written down to know it.
struct KnownBalance: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    if Shown.calories.isOn, let plan = kitchen.plan,
      let eaten = kitchen.diary.average(at: .now)?.kcal
    {
      Balance(
        eaten: Int(eaten), burned: plan.burned,
        pace: (eaten - Double(plan.burned)) * 7 / FoodPlan.perKg)
    }
  }
}

/// The weight so far, and where it goes.
struct GoalChart: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  var body: some View {
    let diary = kitchen.diary
    let trend = diary.trend.filter { $0.date > .now - 90 * Diary.day }
    let goal = kitchen.plan?.goal
    let arrival = kitchen.arrival(at: .now)
    let end = arrival?.span?.upperBound
    let all = trend.map(\.value) + (end == nil ? [] : [goal].compactMap(\.self))
    let summary: String =
      if let last = trend.last, let goal, end != nil {
        "Weight \(last.value.weight) kg, goal \(goal.weight) kg \(arrival?.text ?? "")"
      } else if let last = trend.last {
        "Weight \(last.value.weight) kg"
      } else { "Weight" }
    if size.isAccessibilitySize, let last = trend.last {
      Text("\(last.value.weight) kg").font(.sans(17, .body, bold: true))
        .accessibilityHidden(true)
    }
    Chart {
      ForEach(trend) {
        LineMark(
          x: .value("Day", $0.date), y: .value("Trend", $0.value), series: .value("", "trend"))
      }
      .foregroundStyle(Color.weight).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
      if let last = trend.last {
        if let goal, let end {
          ForEach([last, .init(date: end, value: goal)]) {
            LineMark(
              x: .value("Day", $0.date), y: .value("Forecast", $0.value),
              series: .value("", "forecast"))
          }
          .foregroundStyle(.secondary).lineStyle(.init(lineWidth: 2, dash: [3, 5]))
          .accessibilityHidden(true)
          PointMark(x: .value("Day", end), y: .value("Goal", goal)).foregroundStyle(.clear)
            .symbolSize(0)
            .accessibilityHidden(true)
            .annotation(
              position: .top, alignment: .leading, spacing: 0,
              overflowResolution: .init(x: .fit, y: .fit)
            ) {
              Image(systemName: "flag.fill").font(.system(size: 15))
            }
        }
        PointMark(x: .value("Day", last.date), y: .value("Now", last.value))
          .foregroundStyle(Color.weight).symbolSize(100)
          .annotation(position: .topTrailing, overflowResolution: .init(x: .fit, y: .fit)) {
            if !size.isAccessibilitySize {
              Text(last.value.weight).font(.sans(17, .body, bold: true))
            }
          }
      }
    }
    .accessibilityLabel(summary)
    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    .chartXScale(range: .plotDimension(startPadding: 2, endPadding: 24))
    .chartYScale(domain: (all.min() ?? 0) - 1...(all.max() ?? 0) + 2).chartYAxis(.hidden)
    .chartXAxis {
      if !size.isAccessibilitySize {
        AxisMarks(values: .automatic(desiredCount: 4)) {
          AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
            .foregroundStyle(Color.grey)
        }
      }
    }
    .frame(height: 130)
  }
}
extension Diary.Arrival {
  var span: ClosedRange<Date>? {
    if case .between(let soon, let late) = self { soon...late } else { nil }
  }
  /// Said as a span, since one day would say more than is known.
  var text: String {
    guard let span else { return "Too early to say when" }
    let days = Date.FormatStyle.dateTime.day().month(.wide)
    return "between \(span.lowerBound.formatted(days)) and \(span.upperBound.formatted(days))"
  }
}
extension Double {
  /// With one decimal, as a scale shows it.
  var weight: String { formatted(.number.precision(.fractionLength(1))) }
}

/// A new weighing, or an earlier one that is corrected.
struct WeighSheet: View {
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  private var old: Weighing?
  private var done: (Kitchen.Reweighed?) -> Void
  @State private var kg: Double?
  init(_ old: Weighing? = nil, done: @escaping (Kitchen.Reweighed?) -> Void = { _ in }) {
    (self.old, self.done) = (old, done)
    _kg = State(initialValue: (old ?? Kitchen.shared.diary.weighings.last)?.kg)
  }
  /// One that is far from its neighbour may be a slip.
  private var far: String? {
    guard let kg, isPossible,
      let near = kitchen.diary.farFrom(kg, old ?? kitchen.weighing(kg))
    else { return nil }
    let date = near.at.formatted(.dateTime.day().month(.wide))
    return "\(abs(kg - near.kg).weight) kg \(kg < near.kg ? "less" : "more") than on \(date)."
  }
  @FocusState private var isTyping: Bool
  private var isPossible: Bool { kg.map { (30...300).contains($0) } ?? false }
  var body: some View {
    NavigationStack {
      Form {
        Section {
          stepper
        } footer: {
          if let far { Text(far) }
        }
      }
      .navigationTitle("Weight").navigationBarTitleDisplayMode(.inline)
      .navigationSubtitle(old?.at.formatted(.dateTime.day().month(.wide)) ?? "")
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            guard !kitchen.isUnread, let kg else { return }
            withAnimation {
              if let old {
                if kg != old.kg { done(kitchen.reweigh(old, kg)) }
              } else {
                kitchen.weigh(kg)
                kitchen.review(Store.shared.log)
              }
            }
            dismiss()
          }.disabled(!isPossible || kitchen.isUnread)
        }
      }
      .onAppear { isTyping = kg == nil }
    }.presentationDetents([.medium])
  }
  private var stepper: some View {
    Stepper {
      HStack(alignment: .firstTextBaseline, spacing: 6) {
        TextField("Weight", value: $kg, format: .number.precision(.fractionLength(0...1)))
          .keyboardType(.decimalPad).focused($isTyping).fixedSize()
          .font(.sans(44, .largeTitle, bold: true)).monospacedDigit()
        Text("kg").foregroundStyle(.secondary)
      }
    } onIncrement: {
      kg = kg.map { (($0 + 0.1) * 10).rounded() / 10 }
    } onDecrement: {
      kg = kg.map { (($0 - 0.1) * 10).rounded() / 10 }
    }
  }
}

/// Every weighing, and where the weight is going.
struct WeightPage: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  @State private var days = 30
  @State private var at: Date?
  @State private var weighing = false
  @State private var correcting: Weighing?
  @State private var removing: Weighing?
  @State private var reweighed: Kitchen.Reweighed?
  var body: some View {
    List {
      if kitchen.isUnread {
        Label(
          kitchen.problem ?? "Food data is unavailable until the stored files can be read.",
          systemImage: "lock.fill")
      } else if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      weight.listRowSeparator(.hidden)
      if let reweighed { told(reweighed) }
      if kitchen.isWeightRead { weighings }
    }
    .listSectionSpacing(22)
    .navigationTitle("Weight")
    .toolbar {
      Button("Add weight", systemImage: "plus") { weighing = true }
        .tint(.primary).disabled(kitchen.isUnread)
    }
    .sheet(isPresented: $weighing) { WeighSheet() }
    .sheet(item: $correcting) { WeighSheet($0) { reweighed = $0 ?? reweighed } }
    .alert(
      "Remove this weight?",
      isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
      presenting: removing
    ) { one in
      Button("Remove", role: .destructive) { withAnimation { remove(one) } }
      Button("Cancel", role: .cancel) {}
    } message: { _ in
      Text("It is removed in Apple Health too. This cannot be undone.")
    }
  }
  private func remove(_ one: Weighing) {
    reweighed = kitchen.reweigh(one, nil) ?? reweighed
  }
  private func told(_ was: Kitchen.Reweighed) -> some View {
    Section {
      Told(was.isGone ? "Removed" : "Changed")
    } footer: {
      if Shown.food.isOn, let old = was.plan, let plan = kitchen.plan {
        if kitchen.diary.weighings.isEmpty {
          Text("No weight is left. The food plan keeps the weight until the next one.")
        } else if plan.targets == old.targets, plan.course == old.course {
          Text("The food plan stays the same.")
        } else if Shown.calories.isOn {
          Text("The food plan is now \(plan.kcal.formatted()) kcal a day.")
        } else {
          Text("The food plan is changed.")
        }
      }
    }
  }
  /// The ones in the chosen days, the last first.
  @ViewBuilder private var weighings: some View {
    let from = Date.now - Double(days) * Diary.day
    let all = Array(kitchen.diary.weighings.filter { $0.at > from }.reversed())
    if !all.isEmpty {
      Section {
        ForEach(all) { one in
          if one.canChange {
            Button {
              correcting = one
            } label: {
              row(one).contentShape(.rect)
            }.buttonStyle(.plain).accessibilityHint("Change")
              .swipeActions {
                RemoveButton {
                  // The figure is in no file here, so Changes cannot bring it back.
                  if one.isFromHealth { removing = one } else { remove(one) }
                }
              }
          } else {
            row(one)
          }
        }
      } footer: {
        if all.contains(where: { !$0.canChange }) {
          Text("Weight from another app is changed there. It can also be removed in Apple Health.")
        }
      }
    }
  }
  private func row(_ one: Weighing) -> some View {
    LabeledContent {
      Text("\(one.kg.weight) kg").monospacedDigit().foregroundStyle(.primary)
    } label: {
      Text(one.at, format: .dateTime.day().month(.wide).hour().minute())
      if !one.canChange { Text("From another app") }
    }
  }
  @ViewBuilder private var weight: some View {
    let from = Date.now - Double(days) * Diary.day
    let trend = kitchen.diary.trend.filter { $0.date > from }
    let points = kitchen.diary.weighings.filter { $0.at > from }
    let near = at.flatMap { at in
      trend.min { abs($0.date.distance(to: at)) < abs($1.date.distance(to: at)) }
    }
    Section {
      if let last = kitchen.diary.trend.last {
        Ends {
          Text("\((near ?? last).value.weight) kg")
            .font(.sans(40, .largeTitle, bold: true)).contentTransition(.numericText())
        } end: {
          if let near {
            Text(near.date, format: .dateTime.day().month(.wide)).foregroundStyle(.secondary)
          } else if let goal = kitchen.plan?.goal {
            Label("\(goal.formatted()) kg", systemImage: "flag.fill").labelIconToTitleSpacing(6)
              .foregroundStyle(.secondary)
          }
        }
        if points.isEmpty {
          Text("No weight in these days").foregroundStyle(.secondary)
        } else {
          Chart {
            ForEach(points) {
              PointMark(x: .value("Day", $0.at), y: .value("Weight", $0.kg)).foregroundStyle(
                Color.secondary.opacity(0.5)
              ).symbolSize(18).accessibilityHidden(true)
            }
            ForEach(trend) {
              LineMark(x: .value("Day", $0.date), y: .value("Trend", $0.value)).foregroundStyle(
                Color.weight
              ).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
            }
            if let near { RuleMark(x: .value("Day", near.date)).foregroundStyle(.secondary) }
          }
          .accessibilityLabel("Weight trend")
          .chartXSelection(value: $at).chartYScale(domain: .automatic(includesZero: false))
          .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
              AxisGridLine()
              AxisValueLabel().font(.sans(12, .caption)).foregroundStyle(Color.grey)
            }
          }
          .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 2 : 4)) {
              AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
                .foregroundStyle(Color.grey)
            }
          }
          .frame(height: 190)
        }
        Picker("Period", selection: $days) {
          Text("7 d").tag(7)
          Text("30 d").tag(30)
          Text("90 d").tag(90)
        }.pickerStyle(.segmented)
        KnownBalance()
      } else {
        Button("Add weight", systemImage: "scalemass") { weighing = true }.tint(.primary)
        if Health.isThere {
          // iOS asks once, so after that the button would do nothing.
          if kitchen.body.isWeightAsked {
            Text(
              "Apple Health gave no weight. What it may share is in iPhone Settings, under Privacy and Security, Health."
            ).foregroundStyle(.secondary)
          } else {
            Button("Read from Apple Health", systemImage: "square.and.arrow.down") {
              Task { await kitchen.connect(.facts) }
            }.tint(.primary)
          }
        }
      }
    }
  }
}
