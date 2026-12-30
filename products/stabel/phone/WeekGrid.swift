import SwiftUI

/// The last seven days, with what would help most now on top.
struct WeekSection: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let advice = AdviceRow()
    if advice != nil || kitchen.isOpen {
      Section {
        advice
        if kitchen.isOpen { WeekGrid() }
      } header: {
        Head("calendar", "7 days")
      }
    }
  }
}
/// Each part of the plan on each of the last seven days, to see what goes together.
private struct WeekGrid: View {
  private enum Answer {
    case met, missed, unknown
  }
  private struct Row {
    var mark: Mark, name: String, answers: [Answer], sum: String
    /// The same sum where there is little room.
    var short: String?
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
    let plan = kitchen.plan
    let eaten = Dictionary(
      uniqueKeysWithValues: kitchen.diary.wholeDays(7, before: .now).map { ($0.date, $0.eaten) })
    let slept = byDay(kitchen.body.sleep)
    let walked = byDay(kitchen.body.steps)
    let stepGoal = kitchen.stepGoal(at: .now)
    let sessions = store.log.workouts.count { $0.began >= days[0] }
    // What nothing is known about yet has no row.
    let isKnown = { (readings: [Date: Double]) in readings.keys.contains { $0 >= days[0] } }
    let walking =
      stepGoal.map { stepGoal in
        isKnown(walked)
          ? [
            row(.symbol("figure.walk", .brand), "Walk", days) { day in
              let isEnough = walked[day].map { $0 >= Double(stepGoal) }
              // Today is not over.
              return isEnough == true ? .met : isEnough == nil || day == today ? .unknown : .missed
            }
          ]
          : []
      } ?? []
    let rows =
      // A day without a session is a day of rest, and not a day that was missed.
      [
        row(
          .topic(.training), "Train", days,
          sum: "\(sessions) of \(store.log.plans.count) sessions",
          short: "\(sessions) of \(store.log.plans.count)"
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
      + walking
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
      // The sums go first when letters are large and the screen is small.
      ViewThatFits(in: .horizontal) {
        grid(rows, days, hasSums: true)
        grid(rows, days, hasSums: false)
      }.dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
  }
  private func grid(_ rows: [Row], _ days: [Date], hasSums: Bool) -> some View {
    Grid(horizontalSpacing: 4, verticalSpacing: 10) {
      GridRow {
        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
        ForEach(days, id: \.self) { day in
          let isToday = day == days.last
          Text(day, format: .dateTime.weekday(.narrow)).font(.sans(13, .caption))
            .fontWeight(isToday ? .semibold : .regular)
            .foregroundStyle(isToday ? .primary : .secondary).frame(maxWidth: .infinity)
        }
      }.accessibilityHidden(true)
      ForEach(rows, id: \.name) { row in
        GridRow {
          Icon(row.mark, size: 32)
          ForEach(days.indices, id: \.self) { sign(row.answers[$0]) }
          if hasSums {
            Text(row.short ?? "").font(.sans(13, .caption)).monospacedDigit()
              .foregroundStyle(.secondary).lineLimit(1).gridColumnAlignment(.trailing)
          }
        }.says(row.name, said(row, days))
      }
    }
  }
  private func byDay(_ vital: Vital) -> [Date: Double] {
    Dictionary(
      vital.days.suffix(10).map { (Calendar.current.startOfDay(for: $0.date), $0.value) },
      uniquingKeysWith: max)
  }
  private func row(
    _ mark: Mark, _ name: String, _ days: [Date], sum: String? = nil, short: String? = nil,
    _ answer: (Date) -> Answer
  ) -> Row {
    let answers = days.map(answer)
    let known = answers.count { $0 != .unknown }
    let met = "\(answers.count { $0 == .met }) of \(known)"
    return Row(
      mark: mark, name: name, answers: answers,
      sum: sum ?? (known == 0 ? "No known days" : "\(met) known \(known == 1 ? "day" : "days")"),
      short: short ?? (known == 0 ? nil : met))
  }
  private func sign(_ answer: Answer) -> some View {
    Group {
      switch answer {
      case .met:
        Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.palette)
          .foregroundStyle(Color.onBrand, Color.brand)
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
    return [row.sum, list(.met, "Done"), list(.missed, "Off target")].compactMap(\.self)
      .joined(separator: ". ")
  }
}
extension View {
  fileprivate func says(_ name: String, _ value: String) -> some View {
    accessibilityElement(children: .ignore).accessibilityLabel(name).accessibilityValue(value)
  }
}
