import SwiftUI

/// What the body does besides the lifting, in the last seven days: cardio, steps and sleep.
struct MovementSection: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let hasCardio = Health.isThere || kitchen.body.isCardioAsked
    let hasSleep = Shown.recovery.isOn && (Health.isThere || kitchen.body.isRecoveryAsked)
    let steps = kitchen.stepGoal(at: .now)
    let walked = kitchen.body.steps.average(7, at: .now)
    let slept = kitchen.body.sleep.average(7, at: .now, withToday: true)
    let isKnown =
      (hasCardio && kitchen.body.cardio.isKnown(at: .now)) || (steps != nil && walked != nil)
      || (hasSleep && slept != nil)
    if hasCardio || hasSleep || steps != nil {
      Section {
        if hasCardio { NavigationLink(value: Place.cardio) { CardioRow() } }
        if let steps { StepsRow(goal: steps, average: walked) }
        if hasSleep { SleepRow() }
      } header: {
        Head(
          "bolt.heart.fill", hasSleep ? "Movement and sleep" : "Movement", isKnown ? "7 days" : nil)
      } footer: {
        if steps != nil, walked == nil, kitchen.body.isStepsAsked {
          Text(
            "Apple Health gave no steps. What it may share is in iPhone Settings, under Privacy and Security, Health."
          ).foregroundStyle(.secondary)
        }
      }
    }
  }
}

/// How far it is to a goal, under the words that say the same.
private struct Reached<Side: View>: View {
  var mark: Mark, tint: Color, name: String, part: Double?
  @ViewBuilder var side: Side
  var body: some View {
    IconRow {
      Icon(mark, size: 44, status: part.map { $0 >= 1 ? .good : .near })
      VStack(alignment: .leading, spacing: 4) {
        Text(name).fontWeight(.medium).monospacedDigit()
        if let part {
          ProgressView(value: min(1, max(0, part))).tint(tint).accessibilityHidden(true)
        }
      }.frame(maxWidth: .infinity, alignment: .leading)
      side
    }
  }
}
/// Steps a day against the goal for now. Why it is the goal is said in Targets.
private struct StepsRow: View {
  var goal: Int, average: Double?
  private let kitchen = Kitchen.shared
  var body: some View {
    Reached(
      mark: .symbol("figure.walk", .brand), tint: .brandText,
      name: average.map { "\(Int($0).formatted()) of \(goal.formatted()) steps a day" }
        ?? "Steps are not known",
      part: average.map { $0 / Double(max(1, goal)) }
    ) {
      if average == nil, Health.isThere, !kitchen.body.isStepsAsked {
        Button("Read") { Task { await kitchen.connect(.facts) } }.buttonStyle(.bordered)
          .tint(.primary).accessibilityLabel("Read steps from Apple Health")
      }
    }
  }
}
/// The minutes that train heart and lungs, in any app that Health knows of.
private struct CardioRow: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let cardio = kitchen.body.cardio
    let (counted, goal) = (cardio.counted(at: .now), cardio.goal(at: .now))
    let isKnown = cardio.isKnown(at: .now)
    Reached(
      mark: .topic(.heart), tint: .heart,
      name: isKnown ? "\(counted) of \(goal) min cardio" : "Cardio is not known",
      part: isKnown ? Double(counted) / Double(max(1, goal)) : nil
    ) {
      if !kitchen.body.isCardioAsked {
        Button("Read") { Task { await kitchen.connect(.cardio) } }.buttonStyle(.bordered)
          .tint(.primary).accessibilityLabel("Read cardio from Apple Health")
      }
    }
  }
}

/// What the minutes are made of, and what is advised.
struct CardioPage: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let cardio = kitchen.body.cardio
    let week = cardio.week(at: .now)
    List {
      if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      Section {
        if cardio.isKnown(at: .now) {
          CardioRow()
          LabeledContent("Moderate", value: "\(week.easy) min").labeledContentStyle(GreyValue())
          LabeledContent("Hard, counts twice", value: "\(week.hard) min")
            .labeledContentStyle(GreyValue())
        } else if kitchen.body.isCardioAsked {
          Text("Apple Health gave no walks, runs or rides from the last four weeks")
            .foregroundStyle(.secondary)
        } else {
          Text("Walks, runs and rides from any app count").foregroundStyle(.secondary)
          Button("Read from Apple Health", systemImage: "square.and.arrow.down") {
            Task { await kitchen.connect(.cardio) }
          }.tint(.primary)
        }
      } header: {
        Head("heart.fill", "Minutes", cardio.isKnown(at: .now) ? "7 days" : nil)
      } footer: {
        Text(
          "150 minutes a week that make breathing faster, or 75 hard ones, is what the World Health Organization advises. Any amount is better than none. Hard is from six times the energy used at rest."
        ).foregroundStyle(.secondary)
      }
      if let fitness = cardio.fitness {
        Section {
          IconRow {
            Icon(.symbol("lungs.fill", .heart), size: 44)
            VStack(alignment: .leading, spacing: 1) {
              Text(
                "Cardio fitness \(fitness.value.formatted(.number.precision(.fractionLength(0))))"
              ).fontWeight(.medium)
              Text(
                "VO₂ max, estimated by Apple Watch on \(fitness.date.formatted(.dateTime.day().month()))"
              ).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.accessibilityElement(children: .combine)
        }
      }
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle("Cardio").navigationBarTitleDisplayMode(.inline)
  }
}
