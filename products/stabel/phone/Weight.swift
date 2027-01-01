import Charts
import SwiftUI

/// Eaten minus burned is what moves the weight.
struct Balance: View {
  var eaten: Int, burned: Int
  /// Kilos a week.
  var pace: Double
  /// Said under each figure that is not known yet.
  var isEatenEstimate = false, isBurnedEstimate = false, isPaceEstimate = false
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    let hasMark = isEatenEstimate || isBurnedEstimate || isPaceEstimate
    func note(_ isEstimate: Bool) -> String? { hasMark ? isEstimate ? "Estimate" : "" : nil }
    return Facts {
      Fact(.topic(.food), eaten.formatted(), "Eaten", note: note(isEatenEstimate))
      if !size.isAccessibilitySize { Sign("minus") }
      Fact(.topic(.burned), burned.formatted(), "Burned", note: note(isBurnedEstimate))
      if !size.isAccessibilitySize { Sign("arrow.right") }
      Fact(
        .topic(.weight), "\(pace.signed) kg", "A week",
        abs(pace) < 0.05 ? nil : pace < 0 ? .less : .more, note: note(isPaceEstimate))
    }.padding(.vertical, 4)
  }
}
/// The balance as it has been. Each figure says that it is an estimate until it is known.
struct KnownBalance: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    if Shown.calories.isOn, kitchen.plan != nil,
      let known = kitchen.diary.balance(kitchen.activity(Store.shared.log), at: .now)
    {
      Balance(
        eaten: known.eaten, burned: known.burned, pace: known.pace,
        isEatenEstimate: !known.isEatenKnown, isBurnedEstimate: !known.isBurnedKnown,
        isPaceEstimate: !known.isPaceMeasured)
    }
  }
}

/// A line with a gap where nothing is known. A day alone is no line.
struct PiecesMark: ChartContent {
  var pieces: [[Vital.Day]]
  var body: some ChartContent {
    ForEach(pieces, id: \.first?.date) { piece in
      ForEach(piece) {
        LineMark(
          x: .value("Day", $0.date), y: .value("Value", $0.value),
          series: .value("", "way \(piece[0].date)"))
      }
    }
    ForEach(pieces.filter { $0.count == 1 }.flatMap(\.self)) {
      PointMark(x: .value("Day", $0.date), y: .value("Value", $0.value)).symbolSize(40)
    }
  }
}
/// How something went over eight weeks, and where it goes from here.
struct WayChart: View {
  var points: [Vital.Day]
  /// The line, and what is under it.
  var color: Color, fill: Color
  /// What the last point says.
  var now: String
  /// What the figures are, when the last one does not say it.
  var name: String?
  var goal: (value: Double, name: String)?
  /// When the goal is reached, as a span. Without it the goal is a line and has no date.
  var span: ClosedRange<Date>?, when: String?
  /// Whether the line has a gap where there was no weighing for long.
  var isWeight = false
  private var pieces: [[Vital.Day]] { isWeight ? Diary.pieces(points) : [points] }
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    if let first = points.first, let last = points.last {
      if let name { Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary) }
      let values = points.map(\.value) + [goal?.value].compactMap(\.self)
      let low = values.min() ?? 0
      let high = values.max() ?? 0
      let room = max(1, high - low)
      let bottom = low - room * 0.2
      let end = span?.upperBound ?? last.date
      let part = last.date.timeIntervalSince(first.date) / max(1, end.timeIntervalSince(first.date))
      Chart {
        ForEach(pieces, id: \.first?.date) { piece in
          ForEach(piece) {
            AreaMark(
              x: .value("Day", $0.date), yStart: .value("From", bottom),
              yEnd: .value("Value", $0.value), series: .value("", "under \(piece[0].date)"))
          }
        }.foregroundStyle(fill)
        if let goal {
          if let span {
            way(last, to: goal.value, span)
          } else {
            RuleMark(y: .value("Goal", goal.value)).foregroundStyle(.secondary)
              .lineStyle(.init(lineWidth: 2, dash: [3, 5]))
              .annotation(position: .top, alignment: .trailing, spacing: 2) { word(goal.name) }
          }
        }
        PiecesMark(pieces: pieces)
          .foregroundStyle(color)
          .lineStyle(.init(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
        PointMark(x: .value("Day", last.date), y: .value("Now", last.value))
          .foregroundStyle(color).symbolSize(110)
          .annotation(
            position: .top, alignment: part > 0.3 ? .trailing : .leading, spacing: 4,
            overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))
          ) { word(now) }
        if let goal, let span {
          PointMark(x: .value("Day", span.upperBound), y: .value("Goal", goal.value))
            .foregroundStyle(.clear).symbolSize(0)
            .annotation(
              position: .top, alignment: .trailing, spacing: 4,
              overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))
            ) { word(goal.name) }
        }
      }
      .chartXScale(domain: first.date...max(end, first.date + 86_400))
      .chartYScale(domain: bottom...(high + room * 0.45))
      .chartXAxis(.hidden).chartYAxis(.hidden).chartLegend(.hidden)
      .dynamicTypeSize(...DynamicTypeSize.accessibility2)
      .frame(height: size.isAccessibilitySize ? 180 : 116)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(
        [now, goal.map { "goal \($0.name)" }, when].compactMap(\.self).joined(separator: ", "))
      if size.isAccessibilitySize {
        if let when { Text(when).foregroundStyle(.secondary).accessibilityHidden(true) }
      } else {
        days(first.date, last.date, part)
      }
    }
  }
  /// Between the soonest and the latest it is reached, since one line would say more than is known.
  @ChartContentBuilder private func way(
    _ last: Vital.Day, to goal: Double, _ span: ClosedRange<Date>
  )
    -> some ChartContent
  {
    let whole = max(1, span.upperBound.timeIntervalSince(last.date))
    let slow =
      last.value + (goal - last.value) * span.lowerBound.timeIntervalSince(last.date) / whole
    let edges = [
      (day: last.date, from: last.value, to: last.value),
      (day: span.lowerBound, from: slow, to: goal), (day: span.upperBound, from: goal, to: goal),
    ]
    ForEach(edges.indices, id: \.self) {
      AreaMark(
        x: .value("Day", edges[$0].day), yStart: .value("Latest", edges[$0].from),
        yEnd: .value("Soonest", edges[$0].to), series: .value("", "span"))
    }.foregroundStyle(fill)
    ForEach([last, .init(date: span.upperBound, value: goal)]) {
      LineMark(
        x: .value("Day", $0.date), y: .value("Forecast", $0.value),
        series: .value("", "forecast"))
    }.foregroundStyle(.secondary).lineStyle(.init(lineWidth: 2, dash: [3, 5]))
  }
  private func word(_ text: String) -> some View {
    Text(text.whole).font(.sans(17, .body, bold: true)).monospacedDigit().fixedSize()
  }
  /// The first day, now, and when the goal is reached, each where it is in the chart and with room. A
  /// last point that is more than a week old is not now.
  private func days(_ first: Date, _ last: Date, _ part: Double) -> some View {
    let isLast = span == nil
    let isNow = last > .now - 7 * Diary.day
    return ZStack {
      if part > 0.25 {
        Text(first, format: .dateTime.day().month(.abbreviated))
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      if isLast || part < 0.55 {
        Text(isNow ? "Now" : last.formatted(.dateTime.day().month(.abbreviated)))
          .frame(maxWidth: .infinity, alignment: isLast ? .trailing : .leading)
          .visualEffect { text, place in
            text.offset(x: isLast || part < 0.1 ? 0 : place.size.width * part - 14)
          }
      }
      if let when { Text(when).frame(maxWidth: .infinity, alignment: .trailing) }
    }.font(.sans(13, .caption)).foregroundStyle(.secondary).accessibilityHidden(true)
  }
}
extension Diary.Arrival {
  var span: ClosedRange<Date>? {
    if case .between(let soon, let late) = self { soon...late } else { nil }
  }
  /// Said as a span, since one day would say more than is known.
  var text: String {
    guard let span else { return "Hard to say when" }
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
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  /// The answer that was lost may have been yes. It stands while the page closes after a yes, so that
  /// no weight is seen by somebody who did not open the page for it.
  @State private var isAsking = Kitchen.shared.careNeedsAnswer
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
      if kitchen.careNeedsAnswer || isAsking {
        CareQuestion()
      } else {
        weight.listRowSeparator(.hidden)
        if let reweighed { told(reweighed) }
        if kitchen.isWeightRead { weighings }
      }
    }
    .onChange(of: kitchen.careNeedsAnswer) { _, isMissing in
      if isMissing {
        (isAsking, weighing, correcting) = (true, false, nil)
      } else if kitchen.diary.needsCare == true {
        dismiss()
      } else {
        isAsking = false
      }
    }
    .listSectionSpacing(22)
    .navigationTitle("Weight")
    .toolbar {
      Button("Add weight", systemImage: "plus") { weighing = true }
        .tint(.primary).disabled(kitchen.isUnread || kitchen.careNeedsAnswer || isAsking)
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
                  // The figure is in no file here, so Log cannot bring it back.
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
  /// With the year when it is not this one.
  private func date(_ date: Date) -> String {
    let isNow = Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
    return date.formatted(
      isNow ? .dateTime.day().month(.wide) : .dateTime.day().month(.wide).year())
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
          VStack(alignment: .leading, spacing: 2) {
            Text("\((near ?? last).value.weight) kg")
              .font(.sans(40, .largeTitle, bold: true)).contentTransition(.numericText())
            Text("Trend").foregroundStyle(.secondary)
          }.accessibilityElement(children: .combine)
        } end: {
          if let near {
            Text(near.date, format: .dateTime.day().month(.wide)).foregroundStyle(.secondary)
          } else if let goal = kitchen.plan?.goal {
            Label("\(goal.formatted()) kg", systemImage: "flag.fill").labelIconToTitleSpacing(6)
              .foregroundStyle(.secondary)
          }
        }
        if let one = kitchen.diary.weighings.last {
          Text("Last weighed \(one.kg.weight) kg, \(date(one.at))")
            .foregroundStyle(.secondary).monospacedDigit()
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
            PiecesMark(pieces: Diary.pieces(trend)).foregroundStyle(Color.weight)
              .lineStyle(.init(lineWidth: 3.5, lineCap: .round))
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
