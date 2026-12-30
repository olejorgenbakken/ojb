import SwiftUI

/// All there is to go for besides the lifting, and why it is what it is. Food follows the goal,
/// and the rest follows the body and what has been done.
struct TargetsPage: View {
  /// The food on the plan that is being chosen, also before it is followed.
  var food: FoodPlan?
  private let kitchen = Kitchen.shared
  private var log: Log { Store.shared.log }
  var body: some View {
    let diary = kitchen.diary
    List {
      if let food { row(for: food, isNew: food != kitchen.diary.plan) }
      Section {
        if Shown.food.isOn, let water = kitchen.water(log) {
          row(
            .symbol("drop.fill", .food),
            "\((Double(water) / 1000).formatted(.number.precision(.fractionLength(0...2)))) L to drink",
            "More on days with training, and with what is done so far today")
        }
        if let steps = kitchen.stepGoal(at: .now) {
          row(
            .symbol("figure.walk", .brand), "\(steps.formatted()) steps",
            steps < diary.mostSteps
              ? "A little more than usual, on the way to \(diary.mostSteps.formatted())"
              : kitchen.plan?.course == .lose
                ? "Goes with keeping lost weight off" : "Goes with a much lower risk of early death"
          )
        }
        if Shown.recovery.isOn {
          row(.topic(.sleep), "7 hours of sleep", "The least for most adults")
        }
      } header: {
        Head("sun.max.fill", "Each day")
      }
      if kitchen.mayMove(at: .now) {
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
      NavigationLink("Sources") { FoodStudies() }
    }
    .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
    .navigationTitle("Targets").navigationBarTitleDisplayMode(.inline)
  }
  @ViewBuilder private func row(for plan: FoodPlan, isNew: Bool) -> some View {
    Section {
      row(
        .topic(.food),
        Shown.calories.isOn
          ? "\(plan.kcal.formatted()) kcal"
          : Shown.weight.isOn ? plan.course.name : "Food",
        isNew
          ? "When this plan is followed"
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
