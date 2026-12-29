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
    let end = kitchen.arrival(at: .now)
    let all = trend.map(\.value) + (end == nil ? [] : [goal].compactMap(\.self))
    let summary: String =
      if let last = trend.last, let goal, let end {
        "Weight \(last.value.weight) kg, goal \(goal.weight) kg by \(end.formatted(.dateTime.day().month(.wide)))"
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
extension Double {
  /// With one decimal, as a scale shows it.
  var weight: String { formatted(.number.precision(.fractionLength(1))) }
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
            guard !kitchen.isUnread, let kg else { return }
            withAnimation {
              kitchen.weigh(kg)
              kitchen.review(Store.shared.log)
            }
            dismiss()
          }.disabled(!isPossible || kitchen.isUnread)
        }
      }
      .onAppear { isTyping = kg == nil }
    }.presentationDetents([.medium])
  }
}

/// Every weighing, and where the weight is going.
struct WeightPage: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  @State private var days = 30
  @State private var at: Date?
  @State private var weighing = false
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
    }
    .listSectionSpacing(22)
    .navigationTitle("Weight")
    .toolbar {
      Button("Add weight", systemImage: "plus") { weighing = true }
        .tint(.primary).disabled(kitchen.isUnread)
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
