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
    if Shown.calories.isOn, let plan = kitchen.diary.plan,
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
    let goal = diary.plan?.goal
    let end = diary.arrival(at: .now)
    let all = trend.map(\.value) + (end == nil ? [] : [goal].compactMap(\.self))
    Chart {
      ForEach(trend) {
        LineMark(
          x: .value("Day", $0.date), y: .value("Trend", $0.value), series: .value("", "trend"))
      }
      .foregroundStyle(Color.cyan).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
      if let last = trend.last {
        if let goal, let end {
          ForEach([last, .init(date: end, value: goal)]) {
            LineMark(
              x: .value("Day", $0.date), y: .value("Forecast", $0.value),
              series: .value("", "forecast"))
          }
          .foregroundStyle(.secondary).lineStyle(.init(lineWidth: 2, dash: [3, 5]))
          PointMark(x: .value("Day", end), y: .value("Goal", goal)).foregroundStyle(.clear)
            .annotation(position: .overlay) { Image(systemName: "flag.fill").font(.subheadline) }
        }
        PointMark(x: .value("Day", last.date), y: .value("Now", last.value))
          .foregroundStyle(Color.cyan).symbolSize(100)
          .annotation(position: .topTrailing, overflowResolution: .init(x: .fit, y: .fit)) {
            Text(last.value.weight).font(.sans(17, .body, bold: true))
          }
      }
    }
    .chartYScale(domain: (all.min() ?? 0) - 1...(all.max() ?? 0) + 2).chartYAxis(.hidden)
    .chartXAxis {
      AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 2 : 4)) {
        AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
      }
    }
    .frame(height: 130)
  }
}
extension Double {
  /// With one decimal, as a scale shows it.
  var weight: String { formatted(.number.precision(.fractionLength(1))) }
}

/// The one thing that would help most now, with the figure it rests on. What their own sessions
/// show comes before what holds for most people.
struct AdviceSection: View {
  private let kitchen = Kitchen.shared
  @State private var weighing = false
  var body: some View {
    let diary = kitchen.diary
    if let tip = kitchen.patterns.tip(diary.targets, kg: diary.kg, among: Patterns.Factor.shown) {
      Section {
        HStack(spacing: 14) {
          Icon(tip.factor.mark, size: 44)
          VStack(alignment: .leading, spacing: 1) {
            Text(tip.action(diary.targets, kg: diary.kg)).fontWeight(.medium)
            Text("Goes with \(tip.percent) more strength in \(tip.sessions) sessions")
              .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
        }.accessibilityElement(children: .combine)
      } header: {
        Head("lightbulb.fill", "Helps most now")
      }
    } else if let first = kitchen.diary.advice(
      sleep: kitchen.body.sleep, steps: kitchen.body.steps, at: .now
    ).first(where: \.isShown) {
      Section {
        HStack(spacing: 14) {
          Icon(first.mark, size: 44, status: .near)
          VStack(alignment: .leading, spacing: 1) {
            Text(first.name).fontWeight(.medium)
            Text(first.why).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
          Spacer(minLength: 4)
          if case .weigh = first {
            Button("Add") { weighing = true }.buttonStyle(.bordered).tint(.primary)
          }
        }
      } header: {
        Head("lightbulb.fill", "Helps most now")
      }.sheet(isPresented: $weighing) { WeighSheet() }
    }
  }
}
extension Advice {
  fileprivate var isShown: Bool {
    switch self {
    case .weigh: Shown.weight.isOn
    case .protein, .fibre: Shown.nutrients.isOn
    case .sleep: Shown.recovery.isOn
    case .steps: true
    }
  }
  fileprivate var mark: Mark {
    switch self {
    case .weigh: .topic(.weight)
    case .protein, .fibre: .topic(.food)
    case .sleep: .topic(.sleep)
    case .steps: .symbol("figure.walk", .go)
    }
  }
  fileprivate var name: String {
    switch self {
    case .weigh: "Weigh in the morning"
    case .protein: "Eat more protein"
    case .sleep: "Sleep longer"
    case .steps: "Walk more"
    case .fibre: "Eat more fibre"
    }
  }
  fileprivate var why: String {
    switch self {
    case .weigh(let days):
      days.map { "\($0) days since last time" } ?? "The plan follows the weight"
    case .protein(let average, let target), .fibre(let average, let target):
      "\(average) of \(target) g a day this week"
    case .sleep(let hours): "\(hours.hours) a night this week, 7:00 is the least"
    case .steps(let average, let target):
      "\(average.formatted()) of \(target.formatted()) steps a day this week"
    }
  }
}
extension Double {
  /// Hours and minutes.
  var hours: String {
    Duration.seconds(self * 3600).formatted(.time(pattern: .hourMinute))
  }
}

struct WeighSheet: View {
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  @State private var kg = Kitchen.shared.diary.weighings.last?.kg
  @FocusState private var isTyping: Bool
  private var isPossible: Bool { kg.map { (30...300).contains($0) } ?? false }
  var body: some View {
    NavigationStack {
      Form {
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
      .navigationTitle("Weight").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            guard let kg else { return }
            withAnimation {
              kitchen.weigh(kg)
              kitchen.review(Store.shared.log)
            }
            dismiss()
          }.disabled(!isPossible)
        }
      }
      .onAppear { isTyping = kg == nil }
    }.presentationDetents([.medium])
  }
}

/// Whether the plan works: strength, weight and rest, and what goes together.
struct BodyPage: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  @State private var days = 30
  @State private var at: Date?
  @State private var weighing = false
  var body: some View {
    List {
      if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      if !Patterns.Factor.shown.isEmpty { PatternSection().listRowSeparator(.hidden) }
      if Shown.weight.isOn { weight.listRowSeparator(.hidden) }
      StrengthSection()
      if Shown.recovery.isOn, Health.isThere || kitchen.body.isRecoveryAsked {
        recovery.listRowSeparator(.hidden)
      }
    }
    .listSectionSpacing(22)
    .navigationTitle("Progress")
    .toolbar {
      if Shown.weight.isOn {
        Button("Add weight", systemImage: "plus") { weighing = true }.tint(.primary)
      }
    }
    .sheet(isPresented: $weighing) { WeighSheet() }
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
        HStack(alignment: .firstTextBaseline) {
          Text("\((near ?? last).value.weight) kg")
            .font(.sans(40, .largeTitle, bold: true)).contentTransition(.numericText())
          Spacer()
          if let near {
            Text(near.date, format: .dateTime.day().month(.wide)).foregroundStyle(.secondary)
          } else if let goal = kitchen.diary.plan?.goal {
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
              ).symbolSize(18)
            }
            ForEach(trend) {
              LineMark(x: .value("Day", $0.date), y: .value("Trend", $0.value)).foregroundStyle(
                Color.cyan
              ).lineStyle(.init(lineWidth: 3.5, lineCap: .round))
            }
            if let near { RuleMark(x: .value("Day", near.date)).foregroundStyle(.secondary) }
          }
          .chartXSelection(value: $at).chartYScale(domain: .automatic(includesZero: false))
          .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
              AxisGridLine()
              AxisValueLabel().font(.sans(12, .caption))
            }
          }
          .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: size.isAccessibilitySize ? 2 : 4)) {
              AxisValueLabel(format: .dateTime.day().month(.abbreviated)).font(.sans(12, .caption))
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
          Button("Read from Apple Health", systemImage: "square.and.arrow.down") {
            Task { await kitchen.connect(.facts) }
          }.tint(.primary)
        }
      }
    }
  }
  private var recovery: some View {
    let body = kitchen.body
    let sleep = body.sleep.days.filter { $0.date > .now - 7 * Diary.day }
    let slept = body.sleep.average(7, at: .now)
    let pulse = body.pulse.average(7, at: .now)
    let variation = body.variation.average(7, at: .now)
    return Section {
      if !body.isRecoveryAsked {
        Button("Read from Apple Health", systemImage: "square.and.arrow.down") {
          Task { await kitchen.connect(.recovery) }
        }.tint(.primary)
      } else if slept == nil && pulse == nil && variation == nil && sleep.isEmpty {
        Text(
          "Apple Health gave nothing. Wear the watch at night, or see what is shared in Settings, under Privacy and Security, Health."
        ).foregroundStyle(.secondary)
      } else {
        if !sleep.isEmpty {
          Chart {
            ForEach(sleep) { night in
              BarMark(
                x: .value("Night", night.date, unit: .day), y: .value("Hours", night.value),
                width: 22
              ).foregroundStyle(
                night.id == sleep.last?.id ? Color.indigo : Color.secondary.opacity(0.6)
              ).cornerRadius(5)
            }
            RuleMark(y: .value("Least", 7)).foregroundStyle(.primary)
              .lineStyle(.init(lineWidth: 1.5, dash: [3, 4]))
          }
          .chartXAxis(.hidden)
          .chartXScale(
            domain: Calendar.current.startOfDay(
              for: .now - 6 * Diary.day)...Calendar.current
              .startOfDay(for: .now + Diary.day)
          )
          .chartYScale(domain: 0...max(9, sleep.map(\.value).max() ?? 9))
          .chartYAxis {
            AxisMarks(values: [0, 4, 8]) { AxisValueLabel().font(.sans(12, .caption)) }
          }.frame(height: 110)
        }
        Facts {
          if let slept {
            Fact(.topic(.sleep), slept.hours, "Sleep", slept < 7 ? .near : .good)
          }
          if let pulse {
            Fact(
              .topic(.heart), pulse.formatted(.number.precision(.fractionLength(0))), "Pulse",
              body.pulse.usual(at: .now).map { pulse > $0.upperBound ? .near : .good })
          }
          if let variation {
            Fact(
              .symbol("waveform.path.ecg", .pink),
              variation.formatted(.number.precision(.fractionLength(0))) + " ms", "Variation",
              body.variation.usual(at: .now).map { variation < $0.lowerBound ? .near : .good })
          }
        }
      }
    } header: {
      Head("bed.double.fill", "Recovery", body.isRecoveryAsked ? "7 nights" : nil)
    }
  }
}
