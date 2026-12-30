import SwiftUI

/// The one thing that would help most now, with the figure it rests on. What their own sessions
/// show comes before what holds for most people.
struct AdviceRow: View {
  private let mark: Mark, name: String, why: String, status: Status?
  private var isWeighing = false
  @State private var weighing = false
  /// Nothing when there is nothing to say.
  init?() {
    let kitchen = Kitchen.shared
    let diary = kitchen.diary
    let hour = Calendar.current.component(.hour, from: .now)
    let factors = Findings.Factor.shown.filter { $0 != .sleep || Advice.isEvening(hour) }
    if !kitchen.isUnread, !kitchen.careNeedsAnswer,
      let tip = kitchen.patterns.tip(kitchen.targets, kg: diary.kg, among: factors)
    {
      mark = tip.factor.mark
      name = tip.action(kitchen.targets, kg: diary.kg)
      why = "Goes with lifting about \(tip.percent) more, in \(tip.sessions) sessions"
      status = nil
    } else if let first = diary.advice(
      sleep: kitchen.body.sleep, bed: kitchen.body.bed, steps: kitchen.body.steps,
      cardio: kitchen.body.cardio, Store.shared.log, kitchen.activity(Store.shared.log), at: .now
    ).first(where: {
      $0.isShown && $0.fits(hour)
        && (!(kitchen.isUnread || kitchen.careNeedsAnswer) || !$0.isFood)
        && (kitchen.mayMove(at: .now) || !$0.isMovement)
    }) {
      (mark, name, why, status) = (first.mark, first.name, first.why, Status.near)
      if case .weigh = first { isWeighing = true }
    } else {
      return nil
    }
  }
  var body: some View {
    IconRow {
      IconRow {
        Icon(mark, size: 44, status: status)
        VStack(alignment: .leading, spacing: 1) {
          Text("Helps most now").font(.sans(13, .caption)).foregroundStyle(.secondary)
          Text(name).fontWeight(.medium)
          Text(why).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      }.accessibilityElement(children: .combine)
      if isWeighing {
        Spacer(minLength: 4)
        Button("Add") { weighing = true }.buttonStyle(.bordered).tint(.primary)
      }
    }.sheet(isPresented: $weighing) { WeighSheet() }
  }
}
extension Advice {
  fileprivate var isFood: Bool {
    switch self {
    case .weigh, .protein, .fibre, .unwritten: true
    default: false
    }
  }
  fileprivate var isMovement: Bool {
    switch self {
    case .steps, .cardio, .train: true
    default: false
    }
  }
  fileprivate var isShown: Bool {
    switch self {
    case .weigh, .unwritten: Shown.weight.isOn
    case .protein, .fibre: Shown.nutrients.isOn
    case .sleep, .bedtime: Shown.recovery.isOn
    case .train, .cardio, .steps: true
    }
  }
  fileprivate var mark: Mark {
    switch self {
    case .weigh: .topic(.weight)
    case .protein, .fibre, .unwritten: .topic(.food)
    case .sleep, .bedtime: .topic(.sleep)
    case .train: .topic(.training)
    case .cardio: .topic(.heart)
    case .steps: .symbol("figure.walk", .brand)
    }
  }
  fileprivate var name: String {
    switch self {
    case .weigh: "Weigh in the morning"
    case .unwritten: "Write down all food and drink"
    case .protein: "Eat more protein"
    case .sleep: "Sleep longer"
    case .bedtime: "Go to bed at the same time"
    case .train: "Train twice a week"
    case .cardio: "Do more cardio"
    case .steps: "Walk more"
    case .fibre: "Eat more fibre"
    }
  }
  fileprivate var why: String {
    switch self {
    case .weigh(let days):
      days.map { "\($0) days since last time" } ?? "The plan follows the weight"
    case .unwritten: "It is less than the weight says, so the plan is not changed by it"
    case .protein(let average, let target), .fibre(let average, let target):
      "\(average) of \(target) g a day this week"
    case .sleep(let hours): "\(hours.hours) a night this week, 7:00 is the least for most adults"
    case .bedtime(let minutes):
      "Most nights begin within \(minutes) min of the usual time. Up to 30 goes with a healthier heart"
    case .train(let sessions):
      "\(sessions == 0 ? "None" : "\(sessions)") in 7 days. Two keep building strength"
    case .cardio(let minutes, let target):
      "\(minutes) of \(target) min in 7 days. Hard minutes count twice"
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
