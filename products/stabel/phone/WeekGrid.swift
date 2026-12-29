import SwiftUI

/// Each part of the plan on each of the last seven days, to see what goes together.
struct WeekGrid: View {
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
      + walking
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
    let known = answers.count { $0 != .unknown }
    let counted =
      known == 0
      ? "No known days"
      : "\(answers.count { $0 == .met }) of \(known) known \(known == 1 ? "day" : "days")"
    return Row(mark: mark, name: name, answers: answers, sum: sum ?? counted)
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

/// Steps a day against what most of the health there is in walking takes.
struct Walk: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    if let goal = kitchen.stepGoal(at: .now) {
      let average = kitchen.body.steps.average(7, at: .now)
      Section {
        IconRow {
          Icon(
            .symbol("figure.walk", .brand), size: 44,
            status: average.map { $0 >= Double(goal) ? .good : .near })
          VStack(alignment: .leading, spacing: 1) {
            Text(average.map { "\(Int($0).formatted()) steps a day" } ?? "Steps are not known")
              .fontWeight(.medium)
            Text(
              goal < kitchen.diary.mostSteps
                ? "Next is \(goal.formatted()), on the way to \(kitchen.diary.mostSteps.formatted())"
                : goal > 7000
                  ? "\(goal.formatted()) a day goes with keeping lost weight off"
                  : "\(goal.formatted()) a day goes with a much lower risk of early death"
            )
            .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
          if average == nil, Health.isThere, !kitchen.body.isStepsAsked {
            Spacer(minLength: 4)
            Button("Read") { Task { await kitchen.connect(.facts) } }.buttonStyle(.bordered)
              .tint(.primary).accessibilityLabel("Read steps from Apple Health")
          }
        }
      } header: {
        Head("figure.walk", "Walk", average == nil ? nil : "7 days")
      } footer: {
        if average == nil, kitchen.body.isStepsAsked {
          Text(
            "Apple Health gave no steps. What it may share is in Settings, under Privacy and Security, Health."
          ).foregroundStyle(.secondary)
        }
      }
    }
  }
}

/// The minutes that train heart and lungs, in any app that Health knows of.
struct CardioSection: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let cardio = kitchen.body.cardio
    let week = cardio.week(at: .now)
    let counted = cardio.counted(at: .now)
    let goal = cardio.goal(at: .now)
    if Health.isThere || kitchen.body.isCardioAsked {
      Section {
        IconRow {
          Icon(
            .topic(.heart), size: 44,
            status: !cardio.isKnown(at: .now) ? nil : counted >= goal ? .good : .near)
          VStack(alignment: .leading, spacing: 1) {
            Text(
              cardio.isKnown(at: .now)
                ? "\(counted) of \(goal) min" : "Cardio is not known"
            ).fontWeight(.medium)
            Text(
              cardio.isKnown(at: .now)
                ? "\(week.easy) min moderate, \(week.hard) min hard. Hard counts twice"
                : kitchen.body.isCardioAsked
                  ? "Apple Health gave no walks, runs or rides from the last four weeks"
                  : "Walks, runs and rides from any app count"
            ).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
          if !kitchen.body.isCardioAsked {
            Spacer(minLength: 4)
            Button("Read") { Task { await kitchen.connect(.cardio) } }.buttonStyle(.bordered)
              .tint(.primary).accessibilityLabel("Read cardio from Apple Health")
          }
        }
        if let fitness = cardio.fitness {
          IconRow {
            Icon(.symbol("lungs.fill", .heart), size: 44)
            VStack(alignment: .leading, spacing: 1) {
              Text(
                "Cardio fitness \(fitness.value.formatted(.number.precision(.fractionLength(0))))"
              )
              .fontWeight(.medium)
              Text(
                "VO₂ max, estimated by Apple Watch on \(fitness.date.formatted(.dateTime.day().month()))"
              ).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }
        }
      } header: {
        Head("heart.fill", "Cardio", cardio.isKnown(at: .now) ? "7 days" : nil)
      } footer: {
        Text(
          "150 minutes a week that make breathing faster, or 75 hard ones, is what the World Health Organization advises. Any amount is better than none. Hard is from six times the energy used at rest."
        ).foregroundStyle(.secondary)
      }.listRowSeparator(.hidden)
    }
  }
}
