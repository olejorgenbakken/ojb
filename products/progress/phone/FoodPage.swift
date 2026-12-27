import Charts
import SwiftUI

struct Food: View {
  private let kitchen = Kitchen.shared
  @Environment(\.dynamicTypeSize) private var size
  @State private var adding: AddFood.Start? =
    ProcessInfo.processInfo.arguments.contains("-add") ? .search : nil
  @State private var planning = ProcessInfo.processInfo.arguments.contains("-plan-food")
  var body: some View {
    let diary = kitchen.diary
    List {
      if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      Section { today(diary) }.listRowSeparator(.hidden)
      ShiftSection()
      EatNext()
      Plates(day: .now, title: "Today")
      FoodWeek()
      Section {
        Button {
          planning = true
        } label: {
          HStack(spacing: 14) {
            Icon(.symbol("target", .orange), size: 40)
            VStack(alignment: .leading, spacing: 1) {
              Text(diary.plan?.name ?? "Set up food").fontWeight(.medium)
              Text(
                diary.plan.map { "\($0.kcal.formatted()) kcal, \($0.protein) g protein" }
                  ?? "How much to eat, and why"
              ).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
            Spacer()
            Sign("chevron.right")
          }
        }.foregroundStyle(.primary)
      } header: {
        Head("flag.fill", "Plan")
      } footer: {
        Link(
          "Matvaretabellen \(String(kitchen.year)), Norwegian Food Safety Authority, CC BY 4.0. Shortened.",
          destination: URL(string: "https://www.matvaretabellen.no")!
        ).multilineTextAlignment(.leading).foregroundStyle(.secondary)
      }
    }
    .listSectionSpacing(22)
    .navigationTitle("Food")
    .toolbar {
      if Scanner.isSupported {
        Button("Scan", systemImage: "barcode.viewfinder") { adding = .scan }.tint(.primary)
      }
      Button("Add food", systemImage: "plus") { adding = .search }.tint(.primary)
    }
    .sheet(item: $adding) { AddFood(start: $0) }
    .sheet(isPresented: $planning) { FoodPlanPage() }
    #if DEBUG
      .shows("today") { NutrientsPage(name: "Today", bites: kitchen.diary.eaten(on: .now)) }
      .shows("week") {
        let week = kitchen.diary.week(at: .now)
        NutrientsPage(name: "A day this week", bites: week.bites, days: week.days)
      }
      .shows("iron") {
        let week = kitchen.diary.week(at: .now)
        NutrientPage(nutrient: .iron, bites: week.bites, days: week.days)
      }
      .shows("days") { DaysPage() }
      .shows("day") { DayPage(day: .now - Diary.day) }
      .shows("plate") {
        if let plate = Serving.all(kitchen.diary.eaten(on: .now - Diary.day)).first {
          PlatePage(plate)
        }
      }
    #endif
  }
  @ViewBuilder private func today(_ diary: Diary) -> some View {
    let eaten = diary.total(on: .now)
    if let targets = diary.targets, let left = diary.left(at: .now) {
      let row =
        size.isAccessibilitySize
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
        : AnyLayout(HStackLayout(spacing: 16))
      VStack(alignment: .leading, spacing: 16) {
        amount(abs(left.kcal), left.kcal < 0 ? "kcal over" : "kcal left")
        row {
          macro("Protein", left.protein, targets.protein)
          macro("Carbs", left.carbs, targets.carbs)
          macro("Fat", left.fat, targets.fat)
        }
      }
    } else {
      amount(eaten.kcal, "kcal eaten")
      Text("\(Int(eaten.protein.rounded())) g protein").foregroundStyle(.secondary)
    }
    if eaten.kcal > 0 {
      NavigationLink {
        NutrientsPage(name: "Today", bites: diary.eaten(on: .now))
      } label: {
        Label("All nutrients", systemImage: "list.bullet")
      }
    }
  }
  private func amount(_ kcal: Double, _ what: String) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 6) {
      Text(Int(kcal.rounded()), format: .number).font(.sans(52, .largeTitle, bold: true))
        .contentTransition(.numericText())
      Text(what).foregroundStyle(.secondary)
    }.accessibilityElement(children: .combine)
  }
  private func macro(_ name: String, _ left: Double, _ all: Double) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(alignment: .firstTextBaseline) {
        Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        Spacer(minLength: 0)
        Text("\(Int(abs(left).rounded()))").font(.sans(17, .body, bold: true)).monospacedDigit()
      }
      ProgressView(value: min(all, max(0, all - left)), total: max(1, all)).tint(.orange)
    }.accessibilityElement(children: .ignore)
      .accessibilityLabel(
        "\(name), \(Int(abs(left).rounded())) grams \(left < 0 ? "over" : "left")")
  }
}

/// What the app thinks is eaten next: what is usual at this hour, or else what gives the protein
/// that is left.
struct EatNext: View {
  var count = 2
  private let kitchen = Kitchen.shared
  var body: some View {
    let usual = kitchen.diary.usual(at: .now, count)
    let next =
      usual.isEmpty ? kitchen.protein.prefix(count).map { Serving(bites: [$0]) } : usual
    let left = kitchen.diary.left(at: .now)?.protein ?? 0
    if !next.isEmpty {
      Section {
        ForEach(next, id: \.foods) { plate in
          let protein = Int(plate.nutrients.protein.rounded())
          Step(
            mark: kitchen.mark(plate),
            time: "\(Int(plate.nutrients.kcal.rounded()).formatted()) kcal",
            name: kitchen.name(plate),
            why: [
              (
                "target",
                left >= 1
                  ? "\(protein) of \(Int(left.rounded())) g protein" : "\(protein) g protein"
              ),
              usual.isEmpty ? ("leaf", "Much protein") : ("repeat", "Usual now"),
            ], first: plate.foods == next.first?.foods, last: plate.foods == next.last?.foods
          ) { LogButton { kitchen.log(plate) } }
        }
      } header: {
        Head("fork.knife", "Eat next")
      }
    }
  }
}

/// The last seven days. A day that is not written down whole has no bar, as it is not known.
private struct FoodWeek: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let diary = kitchen.diary
    let days = diary.wholeDays(7, before: .now)
    let first = Calendar.current.startOfDay(for: .now - 7 * Diary.day)
    if !diary.bites.isEmpty {
      Section {
        if !days.isEmpty { chart(days, first) }
        if let average = diary.average(at: .now) {
          HStack {
            Fact(.topic(.food), Int(average.kcal.rounded()).formatted(), "kcal a day")
            Fact(.symbol("fish.fill", .orange), "\(Int(average.protein.rounded())) g", "Protein")
            if let fibre = average.fibre {
              Fact(.symbol("leaf.fill", .orange), "\(Int(fibre.rounded())) g", "Fibre")
            }
          }
          let lowest = diary.lowest(at: .now).map {
            $0.name.prefix(1).lowercased() + $0.name.dropFirst()
          }
          let week = diary.week(at: .now)
          NavigationLink {
            NutrientsPage(name: "A day this week", bites: week.bites, days: week.days)
          } label: {
            Label {
              VStack(alignment: .leading, spacing: 1) {
                Text("All nutrients")
                if !lowest.isEmpty {
                  Text("Lowest: \(lowest.formatted(.list(type: .and)))")
                    .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
                }
              }
            } icon: {
              Image(systemName: "list.bullet")
            }
          }
        }
        NavigationLink {
          DaysPage()
        } label: {
          Label("All days", systemImage: "calendar")
        }
      } header: {
        Head(
          "calendar", "Week",
          days.isEmpty || days.count > 6 ? nil : "\(days.count) of 7 days known")
      }.listRowSeparator(.hidden)
    }
  }
  private func chart(_ days: [(date: Date, eaten: Nutrients)], _ first: Date) -> some View {
    let diary = kitchen.diary
    return Chart {
      ForEach(days, id: \.date) { day in
        BarMark(
          x: .value("Day", day.date, unit: .day), y: .value("Eaten", day.eaten.kcal), width: 22
        ).foregroundStyle(Color.secondary.opacity(0.6)).cornerRadius(5)
      }
      BarMark(
        x: .value("Day", Date.now, unit: .day),
        y: .value("Eaten", diary.total(on: .now).kcal), width: 22
      ).foregroundStyle(Color.orange).cornerRadius(5)
      if let kcal = diary.targets?.kcal {
        RuleMark(y: .value("Target", kcal)).foregroundStyle(.primary)
          .lineStyle(.init(lineWidth: 1.5, dash: [3, 4]))
      }
    }
    .chartXScale(domain: first...Calendar.current.startOfDay(for: .now + Diary.day))
    .chartYAxis {
      AxisMarks(values: .automatic(desiredCount: 3)) {
        AxisValueLabel().font(.sans(12, .caption))
      }
    }
    .chartXAxis {
      AxisMarks(values: .stride(by: .day)) {
        AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
          .font(.sans(12, .caption))
      }
    }.frame(height: 150)
  }
}

/// A food as it looks, how much of it, and what that gives.
struct FoodRow: View {
  var food: Edible, grams: Double
  private let kitchen = Kitchen.shared
  init(food: Edible, grams: Double) { (self.food, self.grams) = (food, grams) }
  var body: some View {
    let nutrients = food.per100 * (grams / 100)
    let size = kitchen.diary.count(grams, of: food)
    let times = kitchen.diary.bites.count { $0.food.id == food.id && !$0.isGone }
    HStack(spacing: 12) {
      Icon(kitchen.mark(food), size: 52)
      VStack(alignment: .leading, spacing: 2) {
        Text(food.name).fontWeight(.medium)
        Group {
          Text(
            (size.map {
              ($0.count == 1 ? "1 " : "\($0.count.formatted()) × ") + "\($0.portion.name), "
            }
              ?? "") + "\(Int(grams.rounded())) g, \(Int(nutrients.kcal.rounded())) kcal"
          ).font(.sans(15, .subheadline))
          Text(
            "\(Int(nutrients.protein.rounded())) g protein, \(Int(nutrients.carbs.rounded())) g carbs, \(Int(nutrients.fat.rounded())) g fat"
          ).font(.sans(13, .caption))
          if times > 0 {
            Label("Eaten \(times) \(times == 1 ? "time" : "times")", systemImage: "repeat")
              .labelIconToTitleSpacing(4).font(.sans(13, .caption))
          }
        }.foregroundStyle(.secondary)
      }.monospacedDigit()
    }
  }
}

/// A change the app made to the food plan, with the reason. It stays for three days.
struct ShiftSection: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    if let shift = kitchen.diary.shifts.last, shift.date > .now - 3 * Diary.day,
      kitchen.diary.canUndo(shift)
    {
      Section {
        ShiftRow(shift: shift)
      } header: {
        Head("arrow.triangle.2.circlepath", "Changed", shift.reason.name)
      }
    }
  }
}
struct ShiftRow: View {
  var shift: Shift
  private let kitchen = Kitchen.shared
  var body: some View {
    HStack(spacing: 12) {
      Group {
        Icon(.topic(.food), size: 38)
        VStack(alignment: .leading, spacing: 1) {
          Text(name(shift.from)).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            .strikethrough(!shift.isOff)
          Text(name(shift.to)).fontWeight(.medium).strikethrough(shift.isOff)
        }
      }.opacity(shift.isOff ? 0.6 : 1)
      Spacer(minLength: 4)
      if kitchen.diary.canUndo(shift) {
        Button(
          shift.isOff ? "Redo" : "Undo",
          systemImage: shift.isOff ? "arrow.uturn.forward" : "arrow.uturn.backward"
        ) {
          withAnimation { kitchen.set(shift, isOff: !shift.isOff) }
        }.labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
      }
    }
  }
  private func name(_ plan: FoodPlan) -> String {
    shift.from.course == shift.to.course
      ? "\(plan.kcal.formatted()) kcal a day"
      : "\(plan.course.name), \(plan.kcal.formatted()) kcal"
  }
}
extension Shift.Reason {
  var name: String {
    switch self {
    case .pace(let was, let wanted):
      "\(was.signed) kg a week, not \(wanted.signed)"
    case .reached(let kg): "Reached \(kg.formatted()) kg"
    case .weaker: "Weaker in most exercises"
    }
  }
}
extension FoodPlan.Course {
  var name: String {
    switch self {
    case .lose: "Lose weight"
    case .keep: "Keep weight"
    case .gain: "Gain weight"
    }
  }
}
extension FoodPlan {
  var name: String { goal.map { "\(course.name) to \($0.formatted()) kg" } ?? course.name }
}
extension Double {
  /// With one decimal, and plus or minus in front.
  var signed: String {
    formatted(.number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false)))
      .replacing("-", with: "\u{2212}")
  }
}
