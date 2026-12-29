import SwiftUI

/// What the food is for, and what it comes to in a day. It has an answer as soon as the facts are
/// there, and Apple Health fills in those it knows.
struct FoodPlanPage: View {
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      FoodPlanForm()
        .navigationTitle("Food plan").navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        }
    }
  }
}
/// The plan itself, for any page. It saves its own answer, and needs a navigation stack around it.
struct FoodPlanForm: View {
  private let kitchen = Kitchen.shared
  @State private var person = Kitchen.shared.diary.person
  @State private var kg = PersonFacts.known
  /// Nothing until it is chosen, and then what the app suggests is used.
  @State private var course: FoodPlan.Course?
  @State private var goal: Double?
  @State private var old: Diary?
  /// What is part of food is chosen when food is first set up.
  @State private var isFirst = Kitchen.shared.diary.plan == nil
  @FocusState private var isTyping: Bool
  private static let courses: [(FoodPlan.Course, name: String, symbol: String)] = [
    (.lose, "Lose weight", "arrow.down"), (.keep, "Keep weight", "equal"),
    (.gain, "Gain weight", "arrow.up"),
  ]

  /// The diary as it would be with what the page says.
  private var diary: Diary {
    var diary = kitchen.diary
    diary.person = person
    if let kg, kg != PersonFacts.known { diary.weigh(Weighing(at: .now, kg: kg)) }
    return diary
  }
  /// A plan for another weight has to be followed on the scale, so without weight it is kept.
  private func shown(_ diary: Diary) -> FoodPlan.Course {
    guard Shown.weight.isOn, !kitchen.careNeedsAnswer else { return .keep }
    return course ?? diary.plan?.course
      ?? diary.suggested(for: Store.shared.log.aim.goal, at: .now)
  }
  private func shownGoal(_ diary: Diary) -> Double? {
    let shown = shown(diary)
    if let goal { return goal }
    return diary.plan?.course == shown
      ? diary.plan?.goal : diary.suggestedGoal(shown, at: .now)
  }
  var body: some View {
    let diary = diary
    let shown = shown(diary)
    let goal = shownGoal(diary)
    let isFollowed =
      kitchen.diary.plan.map { $0.course == shown && $0.goal == goal } == true
      && person == kitchen.diary.person && kg == PersonFacts.known
    // It has to be answered before the first plan to lose weight.
    let isAsking =
      kitchen.careNeedsAnswer || (shown == .lose && diary.needsCare == nil && !isFollowed)
    let plan =
      kitchen.careNeedsAnswer
      ? nil
      : isFollowed
        ? kitchen.diary.plan
        : isAsking
          ? nil
          : diary.draft(
            shown, goal: goal, kitchen.activity(Store.shared.log, for: diary),
            training: kitchen.training(Store.shared.log), at: .now)
    List {
      if kitchen.isUnread {
        Section {
          Text(kitchen.problem ?? "Food could not be read. Retrying.")
            .foregroundStyle(.secondary)
        }
      } else {
        if let problem = kitchen.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        PersonFacts(person: $person, kg: $kg, isTyping: $isTyping)
        if Shown.weight.isOn, !kitchen.careNeedsAnswer {
          Section {
            ForEach(Self.courses, id: \.0) { one, name, symbol in
              Button {
                withAnimation { (course, self.goal) = (one, nil) }
              } label: {
                HStack(spacing: 14) {
                  Icon(.symbol(symbol, .weight), size: 40, solid: one == shown)
                  Text(name).fontWeight(.medium)
                  Spacer()
                  if one == shown {
                    Image(systemName: "checkmark").foregroundStyle(Color.brandText)
                  }
                }
              }.foregroundStyle(.primary)
                .accessibilityAddTraits(one == shown ? .isSelected : [])
            }
            if shown != .keep, let goal, let range = range(shown, diary) {
              Stepper(
                value: Binding {
                  goal
                } set: {
                  self.goal = $0
                }, in: range, step: 0.5
              ) {
                LabeledContent("Goal", value: "\(goal.formatted()) kg").monospacedDigit()
                  .labeledContentStyle(GreyValue())
              }
            }
          } header: {
            Head("flag.fill", "Goal")
          }
        }
        if shown == .lose || diary.needsCare == true || kitchen.careNeedsAnswer { care(diary) }
        if isFirst {
          Section {
            Shown.Switches([.calories, .nutrients])
          } header: {
            Head("eye", "Shown")
          }
        }
        if let plan {
          if Shown.calories.isOn || Shown.nutrients.isOn { day(plan, diary) }
        } else if !isAsking {
          Section { Text(missing(diary, shown)).foregroundStyle(.secondary) }
        }
        Section {
          NavigationLink("Sources") { FoodStudies() }
        } footer: {
          Text(
            "\(Study.basis) For healthy adults, and not in place of a doctor. With illness or medicine, ask one first."
          ).foregroundStyle(.secondary)
        }
      }
    }
    .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
    .scrollDismissesKeyboard(.interactively)
    .toolbar {
      ToolbarItemGroup(placement: .keyboard) {
        Spacer()
        Button("Done") { isTyping = false }
      }
    }
    .safeAreaBar(edge: .bottom) {
      if let plan, !isTyping { button(plan, isFollowed: isFollowed) }
    }
    .sensoryFeedback(.success, trigger: isFollowed) { !$0 && $1 }
    .onChange(of: kitchen.diary.person) { old, new in
      // Health may answer after the page has opened.
      if person == old { person = new }
    }
    .onChange(of: PersonFacts.known) { old, new in
      if kg == old { kg = new }
    }
  }
  /// Asked before losing weight, and it can be changed for as long as it matters.
  private func care(_ diary: Diary) -> some View {
    Section {
      Picker(
        "Pregnant, breastfeeding, or an eating disorder now or before",
        selection: Binding {
          diary.needsCare
        } set: { new in
          guard let new else { return }
          withAnimation { kitchen.answer(needsCare: new, Store.shared.log) }
        }
      ) {
        if diary.needsCare == nil { Text("Choose").tag(Bool?.none) }
        Text("No").tag(Bool?.some(false))
        Text("Yes").tag(Bool?.some(true))
      }.tint(.primary)
    } header: {
      Head("heart.fill", "Before losing weight")
    } footer: {
      Text(
        diary.needsCare == true
          ? "There is no plan for losing weight, and calories are hidden. A doctor or midwife can help with food."
          : "Eating less can do harm with any of these. The answer stays on this phone, out of the backup."
      ).foregroundStyle(.secondary)
    }
  }
  private func range(_ course: FoodPlan.Course, _ diary: Diary) -> ClosedRange<Double>? {
    guard let kg = diary.kg.map({ ($0 * 2).rounded() / 2 }),
      let lowest = diary.lowest(course, at: .now)
    else { return nil }
    return course == .lose
      ? min(lowest, kg - 0.5)...(kg - 0.5) : max(lowest, kg + 0.5)...max(lowest, kg) + 30
  }
  private func missing(_ diary: Diary, _ course: FoodPlan.Course) -> String {
    if kg == nil || person.height == nil || person.birth == nil {
      return kg == nil
        ? "The plan needs weight, height and date of birth."
        : "The plan needs height and date of birth."
    }
    if !person.isAdult(at: .now) { return "The plan is for those who are 18 or older." }
    guard course == .lose, !diary.canLose(at: .now) else {
      return "The plan could not be calculated from this."
    }
    if diary.needsCare == true { return "Keep weight and gain weight can still be chosen." }
    return person.isOlder(at: .now)
      ? "From 65 years, losing more from this weight can do harm, so there is no plan for it."
      : "This is close to underweight, so there is no plan for losing more."
  }
  private func day(_ plan: FoodPlan, _ diary: Diary) -> some View {
    Section {
      if Shown.calories.isOn {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
          Text(plan.kcal, format: .number).font(.sans(44, .largeTitle, bold: true))
            .contentTransition(.numericText())
          Text("kcal").foregroundStyle(.secondary)
        }.listRowSeparator(.hidden)
      }
      if Shown.weight.isOn {
        Balance(eaten: plan.kcal, burned: plan.burned, pace: plan.pace).listRowSeparator(.hidden)
      }
      if Shown.nutrients.isOn {
        Group {
          LabeledContent("Protein", value: "\(plan.protein) g")
          LabeledContent("Carbohydrate", value: "\(plan.carbs) g")
          LabeledContent("Fat", value: "\(plan.fat) g")
          LabeledContent("Fibre", value: "\(plan.fibre) g")
        }.labeledContentStyle(GreyValue())
      }
    } header: {
      Head("fork.knife", "Each day")
    } footer: {
      if Shown.weight.isOn {
        Text(
          plan.isLearned
            ? "Burned is learned from the food and the weight."
            : "Burned is an estimate, and can be some hundred kcal wrong. It is corrected after two to three weeks with food and weight."
        ).foregroundStyle(.secondary)
      }
    }
  }
  private func button(_ plan: FoodPlan, isFollowed: Bool) -> some View {
    HStack(spacing: 12) {
      if isFollowed, let old {
        Button("Undo", systemImage: "arrow.uturn.backward") {
          withAnimation {
            kitchen.restore(old)
            (person, kg, course, goal) = (old.person, PersonFacts.known, nil, nil)
            self.old = nil
          }
        }.labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
          .font(.sans(19, .headline)).controlSize(.large)
      }
      Button {
        withAnimation {
          old = kitchen.diary
          person.settle()
          kitchen.follow(plan, person, kg: kg == PersonFacts.known ? nil : kg)
          kg = PersonFacts.known
        }
      } label: {
        Label(
          isFollowed ? "Following" : "Follow this plan",
          systemImage: isFollowed ? "checkmark" : "target"
        ).font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
      }.buttonStyle(.borderedProminent).tint(.brand).foregroundStyle(
        isFollowed ? Color.secondary : .onBrand
      )
      .disabled(isFollowed)
    }.padding(.horizontal, 20).padding(.bottom, 8)
  }
}

/// What the plan needs to know about a person, for any list. Apple Health fills in what it knows.
struct PersonFacts: View {
  @Binding var person: Person
  @Binding var kg: Double?
  var isTyping: FocusState<Bool>.Binding
  private let kitchen = Kitchen.shared
  @State private var isEmpty = false
  @State private var isFilling = false
  static var known: Double? { Kitchen.shared.diary.kg.map { ($0 * 10).rounded() / 10 } }
  @Environment(\.dynamicTypeSize) private var size
  var body: some View {
    Section {
      if Health.isThere {
        Button("Fill from Apple Health", systemImage: "square.and.arrow.down") {
          Task { await fill() }
        }.disabled(isFilling)
      }
      // Without the weight the plan asks for it once, as none can be made from nothing.
      if Shown.weight.isOn || Self.known == nil {
        LabeledContent("Weight") { number("kg", $kg) }.labeledContentStyle(GreyValue())
      }
      LabeledContent("Height") { number("cm", $person.height) }.labeledContentStyle(GreyValue())
      if let birth = person.birth {
        DatePicker(
          "Born",
          selection: Binding {
            birth
          } set: {
            person.birth = $0
          }, in: ...Date.now,
          displayedComponents: .date)
      } else {
        LabeledContent("Born") {
          Button("Choose") {
            person.birth = Calendar.current.date(byAdding: .year, value: -30, to: .now)
          }
        }
      }
      Picker("Sex", selection: $person.sex) {
        Text("Not said").tag(Person.Sex?.none)
        Text("Female").tag(Person.Sex?.some(.female))
        Text("Male").tag(Person.Sex?.some(.male))
      }
      // A menu shows its choice on one line, and this one is long.
      if size.isAccessibilitySize {
        activity.pickerStyle(.navigationLink)
      } else {
        activity
      }
    } header: {
      Head("person.fill", "You")
    } footer: {
      if isEmpty {
        Text(
          "Apple Health gave nothing new. What it may share is in iPhone Settings, under Privacy and Security, Health."
        ).foregroundStyle(.secondary)
      } else if person.sex == nil {
        Text("Energy need is calculated with sex. Without it, the middle of the two is used.")
          .foregroundStyle(.secondary)
      }
    }.tint(.primary)
  }
  private func number(_ unit: String, _ value: Binding<Double?>) -> some View {
    HStack(spacing: 4) {
      TextField(unit, value: value, format: .number.precision(.fractionLength(0...1)))
        .keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused(isTyping)
        .monospacedDigit()
      if value.wrappedValue != nil { Text(unit) }
    }
  }
  private func fill() async {
    isFilling = true
    defer { isFilling = false }
    let (before, was) = (person, kg)
    await kitchen.connect(.facts)
    let found = await kitchen.facts(filling: person)
    withAnimation {
      person = found
      if was == nil { kg = Self.known }
      isEmpty = person == before && kg == was
    }
  }
  private var activity: some View {
    Picker("Activity", selection: $person.activity) {
      Text("From steps and training").tag(Person.Activity?.none)
      Text("Mostly sitting").tag(Person.Activity?.some(.inactive))
      Text("Some walking").tag(Person.Activity?.some(.low))
      Text("Active").tag(Person.Activity?.some(.active))
      Text("Very active").tag(Person.Activity?.some(.very))
    }
  }
}

/// How the plan is made, and the research behind each part.
struct FoodStudies: View {
  var body: some View {
    List {
      Section {
        ForEach(Study.food) { StudyRow(study: $0) }
      } footer: {
        Text(
          "How much protein to eat while losing weight, except for young adults who lift, and the limits for steps, whole days and how much the plan may change at once are the app's own judgement."
        ).foregroundStyle(.secondary)
      }
      Section {
        Link(destination: URL(string: "https://www.matvaretabellen.no")!) {
          source(
            "Matvaretabellen \(String(Kitchen.shared.year))",
            "Norwegian Food Safety Authority. CC BY 4.0, shortened.")
        }
        Link(destination: URL(string: "https://world.openfoodfacts.org")!) {
          source(
            "Open Food Facts",
            "Contains data from Open Food Facts, available under the Open Database License. The pictures are under CC BY-SA 3.0."
          )
        }
        Link(destination: URL(string: "https://opendatacommons.org/licenses/odbl/1-0/")!) {
          source("Open Database License", "For Open Food Facts.")
        }
        Link(destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!) {
          source("CC BY 4.0", "For Matvaretabellen.")
        }
      } header: {
        Text("Food").foregroundStyle(.secondary)
      }
    }
    .navigationTitle("Sources").navigationBarTitleDisplayMode(.inline)
  }
  private func source(_ name: String, _ what: String) -> some View {
    HStack {
      VStack(alignment: .leading, spacing: 2) {
        Text(name)
        Text(what).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }
      Spacer()
      Sign("arrow.up.right")
    }.foregroundStyle(.primary)
  }
}

extension Study {
  static let food = [
    Study(
      "Morton and others, 2018", "10.1136/bjsports-2017-097608",
      "About 1.6 g of protein for each kg gives most of what it can for muscle."),
    Study(
      "Belfield and others, 2026", "10.1016/j.ajcnut.2026.101542",
      "With overweight, more protein keeps a little more fat-free mass while losing weight."),
    Study(
      "Refalo and others, 2026", "10.1519/SSC.0000000000000888",
      "Young adults who lift kept their fat-free mass at about 1.9 g of protein for each kg while losing weight. It is an early finding."
    ),
    Study(
      "Murphy and Koehler, 2022", "10.1111/sms.14075",
      "At about 500 kcal too little a day, training no longer added lean mass. The advice is not to go over."
    ),
    Study(
      "Helms and others, 2023", "10.1186/s40798-023-00651-y",
      "Gaining faster gives more fat and little more muscle."),
    Study(
      "Mountjoy and others, IOC, 2023", "10.1136/bjsports-2023-106994",
      "Too little energy over time harms health and training."),
    Study(
      "Henselmans and others, 2026", "10.1007/s40279-025-02341-z",
      "Carbohydrate has no clear effect on how muscle grows."),
    Study(
      "Nordic Nutrition Recommendations, 2023", "10.6027/nord2023-003",
      "25 to 40 % of the energy from fat, and 25 to 35 g of fibre."),
    Study(
      "Thelle and Grønbæk, 2024", "10.29219/fnr.v68.10540",
      "For several cancers, no amount of alcohol is known to be safe."),
    Study(
      "Wang and others, 2024", "10.3390/nu16213665",
      "Creatine with lifting gives men under 50 more strength. Few women have been studied."),
    Study(
      "Ding and others, 2025", "10.1016/s2468-2667(25)00164-1",
      "For early death and several illnesses, most of the gain comes by 7 000 steps a day."),
    Study(
      "Saadeddine and others, 2026", "10.3390/ijerph23040522",
      "In weight loss programmes, about 8 500 steps a day went with keeping the weight off."),
    Study(
      "Adams and others, 2013", "10.1371/journal.pone.0082901",
      "A goal that follows what is done gave more steps than a fixed one."),
    Study(
      "EFSA, 2010", "10.2903/j.efsa.2010.1459",
      "2 litres of water a day for women and 2.5 for men, about a fifth of it from food."),
    Study(
      "ACSM, 2007", "10.1249/mss.0b013e31802ca597",
      "How much is sweated differs much from one to another."),
    Study(
      "Craven and others, 2022", "10.1007/s40279-022-01706-y",
      "Too little sleep makes the next session worse."),
    Study(
      "AASM and SRS, 2015", "10.5665/sleep.4716",
      "Adults should sleep 7 hours or more a night for their health."),
    Study(
      "Huang and others, 2020", "10.1016/j.jacc.2019.12.054",
      "A bedtime that moves a lot goes with more heart disease. It may not be the cause."),
    Study(
      "WHO, 2020", "10.1136/bjsports-2020-102955",
      "150 to 300 moderate minutes of cardio a week, or half of that hard."),
    Study(
      "ACSM, 2026", "10.1249/mss.0000000000003897",
      "Two sessions a week or more build the most strength."),
    Study(
      "Mifflin and others, 1990", "10.1093/ajcn/51.2.241",
      "How much energy the body uses at rest. No plan goes under it and what training takes."),
    Study(
      "Prado-Nóvoa and others, 2024", "10.1038/s41598-024-66767-7",
      "Formulas for energy need can miss by several hundred kcal."),
    Study(
      "National Academies, 2023", "10.17226/26818",
      "How much energy the body uses in a day, by how active one is."),
    Study(
      "Herrmann and others, 2024", "10.1016/j.jshs.2023.10.010",
      "Lifting takes about 3.5 times the energy of rest."),
    Study(
      "Turicchi and others, 2020", "10.1371/journal.pone.0232152",
      "Weight goes up and down through the week, so a few weighings say little."),
    Study(
      "Burrows and others, 2019", "10.3389/fendo.2019.00850",
      "In most studies, people wrote down less food than they ate."),
    Study(
      "Winter and others, 2014", "10.3945/ajcn.113.068122",
      "From 65 years, the risk is higher with a body mass index under 23."),
  ]
}
