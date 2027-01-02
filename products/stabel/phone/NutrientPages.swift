import SwiftUI

/// All that is known of what is in some food, against what one day should have.
struct NutrientsPage: View {
  var name: String, bites: [Bite]
  /// The figures are the average of this many days.
  var days = 1
  /// Has the way to the targets, which are part of the plan.
  var plans = false
  private let kitchen = Kitchen.shared
  @State private var planning = false
  var body: some View {
    let targets = kitchen.targets
    let all = bites.reduce(Nutrients()) { $0 + $1.nutrients } * (1 / Double(days))
    ScrollViewReader { proxy in
    List {
      Section {
        if Shown.calories.isOn {
          NutrientRow(name: "Energy", unit: "kcal", amount: all.kcal, goal: at(targets?.kcal))
        }
        NutrientRow(name: "Protein", unit: "g", amount: all.protein, goal: at(targets?.protein))
        NutrientRow(name: "Carbohydrate", unit: "g", amount: all.carbs, goal: at(targets?.carbs))
        NutrientRow(name: "Fat", unit: "g", amount: all.fat, goal: at(targets?.fat))
        NutrientRow(
          name: "Fibre", unit: "g", amount: all.fibre, isLeast: Intake.fibre(in: bites).isLeast,
          goal: at(targets?.fibre))
      } header: {
        Head(
          "fork.knife", Shown.calories.isOn ? "Energy" : "Most of it",
          days > 1 ? "A day, from \(days) days" : nil)
      }
      if plans {
        Section {
          Button {
            planning = true
          } label: {
            Ends {
              Label(targets == nil ? "Set up food" : "Change the targets", systemImage: "target")
            } end: {
              Sign("chevron.right")
            }.contentShape(.rect)
          }.buttonStyle(.plain)
        }.sheet(isPresented: $planning) { YourPlan() }
      }
      ForEach(Nutrient.Group.allCases, id: \.self) { group in
        Section {
          ForEach(group.all, id: \.self) { one in
            if one == .omega3 && drawing == "593A" {
              DisclosureGroup(isExpanded:.constant(true)) {
                fish
              } label: { NutrientRow(one, Intake.of(one,in:bites),days:days) }
            } else {
            NavigationLink {
              NutrientPage(nutrient: one, bites: bites, days: days)
            } label: {
              NutrientRow(one, Intake.of(one, in: bites), days: days)
            }
            if one == .omega3 && drawing == "593B" { fish }
            }
          }
        } header: {
          Head(group.icon, group.rawValue).id(group)
        } footer: {
          if group == .other { Reference().foregroundStyle(.secondary) }
        }
        if group == .fat && (drawing == "593A" || drawing == "593B") {
          Section {
            NutrientRow(name:"Water in food",unit:"mL",amount:65,goal:nil)
            if drawing == "593A" {
              LabeledContent("Vitamin K, biotin and choline",value:"Not known")
            } else {
              ForEach(["Vitamin K","Biotin","Choline"],id:\.self) { name in
                LabeledContent(name,value:"Not known")
              }
            }
          } header: { Head("fork.knife","Food composition") }
        }
      }
    }
    .listSectionSpacing(22)
    .navigationTitle(name).navigationBarTitleDisplayMode(.inline)
    .task {
      if drawing.hasPrefix("593") {
        try? await Task.sleep(for:.seconds(2))
        proxy.scrollTo(Nutrient.Group.fat,anchor:.top)
      }
    }
    }
  }
  @ViewBuilder private var fish:some View {
    NutrientRow(name:"EPA",unit:"mg",amount:450,goal:nil)
    NutrientRow(name:"DHA",unit:"mg",amount:700,goal:nil)
  }
  private func at(_ target: Double?) -> Nutrient.Goal? { target.map { .atLeast($0) } }
}

/// How much of one nutrient, and the share of what a day should have.
struct NutrientRow: View {
  var name: String, unit: String
  /// Nothing when no food says.
  var amount: Double?
  var isLeast = false
  var goal: Nutrient.Goal?
  init(
    name: String, unit: String, amount: Double?, isLeast: Bool = false, goal: Nutrient.Goal?
  ) {
    (self.name, self.unit, self.amount, self.goal) = (name, unit, amount, goal)
    self.isLeast = isLeast
  }
  init(_ nutrient: Nutrient, _ content: Intake, days: Int) {
    let kitchen = Kitchen.shared
    (name, unit) = (nutrient.name, nutrient.unit)
    amount = content.known > 0 ? content.amount / Double(days) : nil
    isLeast = content.isLeast
    goal = nutrient.goal(for: kitchen.diary.person, kcal: kitchen.targets?.kcal, at: .now)
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .firstTextBaseline) {
          Text(name)
          Spacer(minLength: 12)
          figure
        }
        VStack(alignment: .leading) {
          Text(name)
          figure
        }
      }
      if let amount, let goal {
        let (whole, isMost) = goal.parts
        ProgressView(value: min(amount, whole), total: max(whole, 0.001)).tint(.food)
          .accessibilityHidden(true)
        HStack(spacing: 4) {
          if isMost, amount > whole { Image(systemName: "exclamationmark.triangle.fill") }
          Text(
            "\((amount / max(whole, 0.001)).formatted(.percent.precision(.fractionLength(0)))) of \(isMost ? "at most " : "")\(whole.amount(unit))"
          )
        }.font(.sans(13, .caption)).foregroundStyle(.secondary)
      }
    }.monospacedDigit().padding(.vertical, 2).accessibilityElement(children: .combine)
  }
  private var figure: some View {
    Group {
      if let amount {
        Text((isLeast ? "At least " : "") + amount.amount(unit)).fontWeight(.medium)
      } else {
        Text("Not known").foregroundStyle(.secondary)
      }
    }
  }
}

/// Where one nutrient came from, and what else has much of it.
struct NutrientPage: View {
  var nutrient: Nutrient, bites: [Bite]
  var days = 1
  private let kitchen = Kitchen.shared
  var body: some View {
    let from = sources
    let content = Intake.of(nutrient, in: bites)
    List {
      Section {
        NutrientRow(nutrient, content, days: days)
      } footer: {
        if content.known > 0, content.isLeast {
          Text("Some of the foods do not say how much they have, so there can be more.")
            .foregroundStyle(.secondary)
        }
      }
      if !from.isEmpty {
        Section {
          ForEach(from, id: \.food.id) { one in
            HStack(spacing: 12) {
              Icon(kitchen.mark(one.food), size: 40)
              Ends {
                Text(one.food.name)
              } end: {
                Text((one.amount / Double(days)).amount(nutrient.unit)).fontWeight(.medium)
                  .monospacedDigit()
              }
            }.accessibilityElement(children: .combine)
          }
        } header: {
          Head("fork.knife", "From", days > 1 ? "A day" : nil)
        }
      }
      if isWanted {
        let rich = kitchen.rich(in: nutrient)
        Section {
          ForEach(rich) { food in
            NavigationLink {
              AmountPage(food: food, grams: food.helping)
            } label: {
              HStack(spacing: 12) {
                Icon(kitchen.mark(food), size: 40)
                Ends {
                  VStack(alignment: .leading, spacing: 1) {
                    Text(food.name)
                    Text("\(Int(food.helping)) g").font(.sans(15, .subheadline))
                      .foregroundStyle(.secondary)
                  }
                } end: {
                  Text(((food.more?[nutrient] ?? 0) * food.helping / 100).amount(nutrient.unit))
                    .fontWeight(.medium)
                }
              }.monospacedDigit().accessibilityElement(children: .combine)
            }
          }
        } header: {
          Head("arrow.up", "Much of it")
        } footer: {
          Reference().foregroundStyle(.secondary)
        }
      }
    }
    .listSectionSpacing(22)
    .navigationTitle(nutrient.name).navigationBarTitleDisplayMode(.inline)
  }
  /// It is not a thing to eat less of.
  private var isWanted: Bool {
    guard
      let goal = nutrient.goal(
        for: kitchen.diary.person, kcal: kitchen.targets?.kcal, at: .now)
    else { return [.vitamins, .minerals].contains(nutrient.group) && nutrient != .salt }
    return !goal.parts.isMost
  }
  private var sources: [(food: Edible, amount: Double)] {
    Dictionary(grouping: bites, by: \.food.id).values.compactMap { same in
      let amount = same.reduce(0) { $0 + ($1.food.more?[nutrient] ?? 0) * $1.grams / 100 }
      return amount > 0 ? (same[0].food, amount) : nil
    }.sorted { $0.amount > $1.amount }.prefix(12).map { $0 }
  }
}

/// What the shares are measured against.
private struct Reference: View {
  private let person = Kitchen.shared.diary.person
  var body: some View {
    let age = person.age(at: .now)
    VStack(alignment: .leading, spacing: 8) {
      if let age, age >= 18 {
        Text(
          "Recommended for \(person.sex == .female ? "women" : person.sex == .male ? "men" : "adults") of \(age). It is meant as an average over time, so one day under it is not a lack. Pregnancy and breastfeeding have other values."
        )
      } else {
        Text(
          age == nil
            ? "Fill in the date of birth in the food plan to see what is recommended."
            : "What is recommended here is for adults.")
      }
      Link(
        "Reference values 2026, Norwegian Directorate of Health",
        destination: URL(
          string:
            "https://www.helsedirektoratet.no/rapporter/referanseverdier-for-energi-og-naeringsstoffer"
        )!)
    }.multilineTextAlignment(.leading).foregroundStyle(.secondary)
  }
}

extension Nutrient.Goal {
  fileprivate var parts: (whole: Double, isMost: Bool) {
    switch self {
    case .atLeast(let whole): (whole, false)
    case .atMost(let whole): (whole, true)
    }
  }
}
extension Nutrient.Group {
  fileprivate var icon: String {
    switch self {
    case .fat: "drop.fill"
    case .sugar: "cube.fill"
    case .vitamins: "leaf.fill"
    case .minerals: "circle.hexagongrid.fill"
    case .other: "ellipsis"
    }
  }
}
extension Double {
  /// With no more decimals than its size can use.
  func amount(_ unit: String) -> String {
    let digits = abs(self) >= 20 || unit == "kcal" ? 0 : abs(self) >= 2 ? 1 : 2
    return "\(formatted(.number.precision(.fractionLength(0...digits)))) \(unit)"
  }
}
