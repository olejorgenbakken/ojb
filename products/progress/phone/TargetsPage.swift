import SwiftUI

/// All there is to go for besides the lifting, and why it is what it is. Food follows the goal,
/// and the rest follows the body and what has been done.
struct TargetsPage: View {
  var goal: Goal
  private let kitchen = Kitchen.shared
  private var log: Log { Store.shared.log }
  private var plan: FoodPlan? { Shown.food.isOn ? kitchen.plan : nil }
  private var next: FoodPlan? { Shown.food.isOn ? kitchen.refitted(for: goal, log) : nil }
  /// What the goal does to the food, before anything is changed.
  var summary: String {
    guard let next, let plan else {
      return Shown.food.isOn ? "Food, water, movement and sleep" : "Movement and sleep"
    }
    return Shown.calories.isOn
      ? "\(plan.kcal.formatted()) to \(next.kcal.formatted()) kcal a day"
      : next.kcal > plan.kcal ? "More food" : "Less food"
  }
  var body: some View {
    let diary = kitchen.diary
    List {
      if let shown = next ?? plan { food(shown, isNew: next != nil) }
      Section {
        if Shown.food.isOn, let water = kitchen.water(log) {
          row(
            .symbol("drop.fill", .food),
            "\((Double(water) / 1000).formatted(.number.precision(.fractionLength(0...2)))) L to drink",
            "More on days with training, and with what is done so far today")
        }
        if diary.mayMove(at: .now) {
          let steps = kitchen.stepGoal
          row(
            .symbol("figure.walk", .brand), "\(steps.formatted()) steps",
            steps < diary.mostSteps
              ? "A little more than usual, on the way to \(diary.mostSteps.formatted())"
              : kitchen.plan?.course == .lose
                ? "Helps when losing weight" : "Gives most of the health in walking")
        }
        if Shown.recovery.isOn {
          row(.topic(.sleep), "7 hours of sleep", "The least for most adults")
        }
      } header: {
        Head("sun.max.fill", "Each day")
      }
      if diary.mayMove(at: .now) {
        let cardio = kitchen.body.cardio.goal(at: .now)
        Section {
          row(
            .topic(.heart), "\(cardio) min of cardio",
            cardio < Cardio.most
              ? "A little more than usual, on the way to \(Cardio.most)"
              : "Hard minutes count twice")
        } header: {
          Head("calendar", "Each week")
        } footer: {
          Text(
            "Protein, water, steps, cardio and sleep are the same for every goal, as research does not tie them to one. Steps and cardio follow what was done the last weeks."
          ).foregroundStyle(.secondary)
        }
      }
      NavigationLink("What it rests on") { FoodStudies() }
    }
    .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
    .navigationTitle("Targets").navigationBarTitleDisplayMode(.inline)
  }
  @ViewBuilder private func food(_ plan: FoodPlan, isNew: Bool) -> some View {
    Section {
      row(
        .topic(.food),
        Shown.calories.isOn
          ? "\(plan.kcal.formatted()) kcal"
          : Shown.weight.isOn ? plan.course.name : "Food",
        isNew
          ? "Changes with the goal \(goal.name.lowercased())"
          : plan.isLearned
            ? "Learned from the food and the weight"
            : "An estimate until food and weight are logged")
      if Shown.nutrients.isOn {
        Group {
          LabeledContent("Protein", value: "\(plan.protein) g")
          LabeledContent("Carbohydrate", value: "\(plan.carbs) g")
          LabeledContent("Fat", value: "\(plan.fat) g")
          LabeledContent("Fibre", value: "\(plan.fibre) g")
        }.labeledContentStyle(GreyValue())
      }
    } header: {
      Head("fork.knife", "Food each day")
    }
  }
  private func row(_ mark: Mark, _ name: String, _ why: String) -> some View {
    IconRow {
      Icon(mark, size: 40)
      VStack(alignment: .leading, spacing: 1) {
        Text(name).fontWeight(.medium).monospacedDigit()
        Text(why).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
    }.accessibilityElement(children: .combine)
  }
}
