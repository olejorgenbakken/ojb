import SwiftUI

/// How the food of the plan is made. The energy follows the weight, and what is in it can be moved
/// within limits that are safe for most.
struct PlanFood: View {
  @Bindable var draft: PlanDraft
  @FocusState private var isTyping: Bool
  /// What is part of food is chosen when food is first set up.
  @State private var isFirst = Kitchen.shared.diary.plan == nil
  private let kitchen = Kitchen.shared
  init(draft: PlanDraft) { _draft = Bindable(draft) }
  var body: some View {
    let plan = draft.food
    List {
      if kitchen.isUnread {
        Text(kitchen.problem ?? "Food could not be read. Retrying.").foregroundStyle(.secondary)
      } else {
        PersonFacts(person: $draft.person, kg: $draft.kg, isTyping: $isTyping)
        // Asked before there is anything to move, so that nothing goes away under a finger.
        if draft.isAsking || draft.diary.needsCare != false { CareQuestion(draft: draft) }
        if isFirst {
          Section {
            Shown.Switches([.calories, .nutrients])
          } header: {
            Head("eye", "Shown")
          }
        }
        if let plan {
          if Shown.weight.isOn, plan.course != .keep, !draft.needsCare { pace(plan) }
          if Shown.calories.isOn || Shown.nutrients.isOn { day(plan) }
        } else if !draft.isAsking {
          Text(missing).foregroundStyle(.secondary)
        }
      }
    }
    .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle("Food").navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItemGroup(placement: .keyboard) {
        Spacer()
        Button("Done") { isTyping = false }
      }
    }
    .onAppear { draft.hasFood = true }
  }

  private func pace(_ plan: FoodPlan) -> some View {
    // Losing faster is not offered from 65 years.
    let isSlow = plan.course == .lose && draft.person.isOlder(at: .now)
    return Section {
      if draft.diary.needsCare == false {
        Picker(
          "Pace",
          selection: Binding {
            isSlow && draft.wishes.tempo == .faster ? nil : draft.wishes.tempo
          } set: { new in
            withAnimation { draft.wishes.tempo = new }
          }
        ) {
          Text("Slower").tag(FoodPlan.Wishes.Tempo?.some(.slower))
          Text("Suggested").tag(FoodPlan.Wishes.Tempo?.none)
          if !isSlow { Text("Faster").tag(FoodPlan.Wishes.Tempo?.some(.faster)) }
        }.pickerStyle(.segmented).listRowSeparator(.hidden)
      }
      LabeledContent("About", value: "\(abs(plan.pace).weight) kg a week")
        .labeledContentStyle(GreyValue()).monospacedDigit()
    } header: {
      Head("speedometer", "Pace")
    } footer: {
      if plan.course == .lose, draft.wishes.tempo == .faster {
        Text(
          "Never more than 500 kcal under what is burned, so Faster can give the same pace as Suggested."
        )
        .foregroundStyle(.secondary)
      }
    }
  }

  private func day(_ plan: FoodPlan) -> some View {
    Section {
      if Shown.calories.isOn {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
          Text(plan.kcal, format: .number).font(.sans(44, .largeTitle, bold: true))
            .contentTransition(.numericText())
          Text("kcal").foregroundStyle(.secondary)
        }.listRowSeparator(.hidden)
        if Shown.weight.isOn {
          Balance(eaten: plan.kcal, burned: plan.burned, pace: plan.pace)
            .listRowSeparator(.hidden)
        }
      }
      if Shown.nutrients.isOn {
        if draft.diary.needsCare == false, let kg = draft.diary.kg {
          Sliders(draft: draft, plan: plan, counted: FoodPlan.counted(kg, draft.person))
        } else {
          Group {
            LabeledContent("Protein", value: "\(plan.protein) g")
            LabeledContent("Carbohydrate", value: "\(plan.carbs) g")
            LabeledContent("Fat", value: "\(plan.fat) g")
            LabeledContent("Fibre", value: "\(plan.fibre) g")
          }.labeledContentStyle(GreyValue())
        }
      }
    } header: {
      Head("fork.knife", "Each day")
    } footer: {
      VStack(alignment: .leading, spacing: 6) {
        if hasOwn {
          Text(
            "A change here stays until it is changed again. The energy still follows the weight.")
        }
        if Shown.weight.isOn {
          Text(
            plan.isLearned
              ? "Burned is learned from the food and the weight."
              : "Burned is an estimate, and can be several hundred kcal wrong. It is corrected after two to three weeks with food and weight."
          )
        }
      }.foregroundStyle(.secondary)
    }
  }
  private var hasOwn: Bool {
    draft.wishes.protein != nil || draft.wishes.fat != nil || draft.wishes.fibre != nil
  }

  private var missing: String {
    let (person, diary) = (draft.person, draft.diary)
    if draft.kg == nil || person.height == nil || person.birth == nil {
      return draft.kg == nil
        ? "The food plan needs weight, height and date of birth."
        : "The food plan needs height and date of birth."
    }
    if !person.isAdult(at: .now) { return "The food plan is for those who are 18 or older." }
    guard draft.shown == .lose, !diary.canLose(at: .now) else {
      return "The food plan could not be calculated from this."
    }
    if diary.needsCare == true { return "Keep and gain can still be chosen." }
    return person.isOlder(at: .now)
      ? "From 65 years, losing more from this weight can do harm, so there is no plan for it."
      : "This is close to underweight, so there is no plan for losing more."
  }
}

/// What the energy is made of. One figure moves the others, and the energy stays.
private struct Sliders: View {
  var draft: PlanDraft, plan: FoodPlan, counted: Double
  var body: some View {
    let kcal = Double(plan.kcal)
    let room = FoodPlan.Room(kcal: kcal, counted: counted, protein: plan.protein)
    slider(
      "Protein", plan.protein, room.protein, step: 5, isOwn: draft.wishes.protein != nil, protein
    ) { draft.wishes.protein = Double($0) / counted }
    slider(
      "Fat", plan.fat, room.fat, step: 1, isOwn: draft.wishes.fat != nil, fat(kcal)
    ) { draft.wishes.fat = Double($0) * 9 / kcal }
    VStack(alignment: .leading, spacing: 1) {
      LabeledContent("Carbohydrate", value: "\(plan.carbs) g").labeledContentStyle(GreyValue())
      if plan.carbs < 130 {
        note("Few carbohydrates. With diabetes medicine or kidney disease, ask a doctor first.")
      }
    }
    Stepper(
      value: Binding {
        plan.fibre
      } set: {
        draft.wishes.fibre = $0
      }, in: FoodPlan.Room.fibre, step: 5
    ) {
      VStack(alignment: .leading, spacing: 1) {
        LabeledContent("Fibre", value: "\(plan.fibre) g").labeledContentStyle(GreyValue())
        if plan.fibre < (draft.person.sex == .male ? 35 : 25) {
          note("Less than what is advised for health.")
        }
      }
    }
    if draft.wishes.protein != nil || draft.wishes.fat != nil || draft.wishes.fibre != nil {
      Button("Use what is suggested") {
        withAnimation {
          (draft.wishes.protein, draft.wishes.fat, draft.wishes.fibre) = (nil, nil, nil)
        }
      }.tint(.primary)
    }
  }
  private var protein: String? {
    let each = Double(plan.protein) / counted
    return each < 1.2
      ? "Less than what gives most for muscle."
      : each > 2.2
        ? "So much gives little extra for most. With kidney disease, ask a doctor first." : nil
  }
  private func fat(_ kcal: Double) -> String? {
    let share = Double(plan.fat) * 9 / kcal
    return share < 0.25
      ? "Less than what is advised for health."
      : share > 0.4 ? "More than what is advised for health." : nil
  }
  private func slider(
    _ name: String, _ grams: Int, _ range: ClosedRange<Int>, step: Int, isOwn: Bool,
    _ remark: String?, _ set: @escaping (Int) -> Void
  ) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      LabeledContent(name, value: "\(grams) g").labeledContentStyle(GreyValue()).monospacedDigit()
      if range.lowerBound < range.upperBound {
        Slider(
          value: Binding {
            Double(min(max(grams, range.lowerBound), range.upperBound))
          } set: { new in
            set(
              min(
                max(Int((new / Double(step)).rounded()) * step, range.lowerBound), range.upperBound)
            )
          }, in: Double(range.lowerBound)...Double(range.upperBound)
        ).tint(.food).accessibilityLabel(name).accessibilityValue("\(grams) grams")
      }
      if isOwn, let remark { note(remark) }
    }
  }
  private func note(_ text: String) -> some View {
    Text(text).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
  }
}
