import Charts
import SwiftUI

struct Food: View {
  private let kitchen = Kitchen.shared
  @State private var adding: AddFood.Start? =
    ProcessInfo.processInfo.arguments.contains("-add") ? .search : nil
  @State private var planning = ProcessInfo.processInfo.arguments.contains("-plan-food")
  @State private var changed: WaterChange?
  var body: some View {
    let diary = kitchen.diary
    List {
      if kitchen.isUnread {
        Label(
          kitchen.problem ?? "Food could not be read. Retrying.",
          systemImage: "lock.fill")
      } else {
        if let problem = kitchen.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        // Nothing is known before the first food, so what there is to do comes first.
        if !diary.isBegun { Section { plan } }
        Section {
          if diary.isBegun, Shown.calories.isOn || Shown.nutrients.isOn {
            today(diary).listRowSeparator(.hidden)
          }
          logging
          water(diary)
          if diary.total(on: .now).kcal > 0 {
            AllNutrients(name: "Today", bites: diary.eaten(on: .now))
          }
        }
        Plates(day: .now, title: "Eaten today", isHiddenEmpty: true)
        AgainSection(limit: 5)
        FoodWeek()
        Section {
          if let shift = kitchen.recentShift { ShiftRow(shift: shift, isAlone: true) }
          if diary.isBegun {
            plan
            fits
          }
          if Shown.weight.isOn {
            if !diary.trend.isEmpty { GoalChart().listRowSeparator(.hidden) }
            NavigationLink(value: Place.weight) { Label("Weight", systemImage: "scalemass") }
          }
        } header: {
          if diary.isBegun || Shown.weight.isOn { Head("flag.fill", "Plan") }
        } footer: {
          Link(
            "Matvaretabellen \(String(kitchen.year)), Norwegian Food Safety Authority, CC BY 4.0. Shortened.",
            destination: URL(string: "https://www.matvaretabellen.no")!
          ).multilineTextAlignment(.leading).foregroundStyle(.secondary)
        }
      }
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle("Food")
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
  /// What is done most often here, so it has the main button of the page.
  private var logging: some View {
    HStack(spacing: 12) {
      Button {
        adding = .search
      } label: {
        Label("Log food", systemImage: "plus").labelStyle(.titleAndIcon)
          .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity).padding(.vertical, 6)
      }.mainButton(.borderedProminent)
      if Scanner.isSupported {
        Button {
          adding = .scan
        } label: {
          Image(systemName: "barcode.viewfinder").font(.sans(19, .headline)).padding(.vertical, 6)
        }.buttonStyle(.bordered).tint(.primary).accessibilityLabel("Scan")
      }
    }.listRowSeparator(.hidden)
  }
  /// The food plan, or the way to the first one.
  private var plan: some View {
    let end = Shown.weight.isOn ? kitchen.arrival(at: .now) : nil
    return Button {
      planning = true
    } label: {
      HStack {
        IconRow {
          Icon(.symbol("target", .food), size: 40)
          VStack(alignment: .leading, spacing: 1) {
            Text(
              [
                kitchen.careNeedsAnswer
                  ? "One answer is missing" : kitchen.plan?.name ?? "Set up food",
                end?.formatted(.dateTime.day().month(.wide)),
              ]
              .compactMap(\.self).joined(separator: " by ")
            ).fontWeight(.medium)
            if !kitchen.careNeedsAnswer,
              let text = kitchen.plan.map(\.targets.figures) ?? "How much to eat, and why"
            {
              Text(text).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }
        }
        Spacer()
        Sign("chevron.right")
      }
    }.foregroundStyle(.primary)
  }
  @ViewBuilder private func water(_ diary: Diary) -> some View {
    let amount = diary.waterAmount ?? 250
    let total = diary.water(on: .now).reduce(0) { $0 + $1.ml }
    let target = kitchen.water(Store.shared.log)
    NavigationLink {
      WaterPage()
    } label: {
      IconRow {
        Icon(.symbol("drop.fill", .food), size: 40)
        VStack(alignment: .leading, spacing: 4) {
          Text(
            target.map { "\(total.formatted()) of \($0.formatted()) mL water" }
              ?? "\(total.formatted()) mL water"
          ).fontWeight(.medium).monospacedDigit().contentTransition(.numericText())
          if let target {
            ProgressView(value: Double(min(total, target)), total: Double(max(1, target)))
              .tint(.food).accessibilityHidden(true)
          }
        }.frame(maxWidth: .infinity, alignment: .leading)
        Button("Log \(amount.formatted()) mL water", systemImage: "plus") {
          withAnimation {
            if let water = kitchen.logWater(amount) {
              changed = WaterChange(water: water, isGone: false)
            }
          }
        }.labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
      }
    }
    if changed != nil { WaterUndo(last: $changed) }
  }
  /// Said only when the food takes the body another way than the training needs.
  private var fits: Label<Text, Image>? {
    guard !kitchen.careNeedsAnswer, Shown.food.isOn, Shown.weight.isOn,
      let plan = kitchen.plan
    else { return nil }
    let better = kitchen.diary.suggested(for: Store.shared.log.aim.goal, at: .now)
    return switch (plan.course, better) {
    case (.lose, .gain):
      Label(
        "The training is for bigger muscles, and the food is for less weight. Muscle grows slower then.",
        systemImage: "exclamationmark.triangle")
    case (.gain, .lose):
      Label(
        "The food is for more weight. At this weight, muscle can grow without it.",
        systemImage: "exclamationmark.triangle")
    default: nil
    }
  }
  @ViewBuilder private func today(_ diary: Diary) -> some View {
    let eaten = diary.total(on: .now)
    if let targets = kitchen.targets, let left = kitchen.remaining(at: .now) {
      VStack(alignment: .leading, spacing: 16) {
        if Shown.calories.isOn {
          amount(left.kcal < 0 ? eaten.kcal : left.kcal, left.kcal < 0 ? "kcal eaten" : "kcal left")
        }
        if Shown.nutrients.isOn {
          IconRow(spacing: 16) {
            macro("Protein", left.protein, targets.protein)
            macro("Carbs", left.carbs, targets.carbs)
            macro("Fat", left.fat, targets.fat)
          }
        }
      }
    } else {
      VStack(alignment: .leading, spacing: 8) {
        if Shown.calories.isOn { amount(eaten.kcal, "kcal eaten") }
        if Shown.nutrients.isOn {
          Text("\(Int(eaten.protein.rounded())) g protein").foregroundStyle(.secondary)
        }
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
    let isAbove = left.rounded() < 0
    let grams = Int((isAbove ? all - left : left).rounded())
    let side = isAbove ? "eaten" : "left"
    return VStack(alignment: .leading, spacing: 2) {
      Text(name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      Text("\(grams) g \(side)".whole).font(.sans(17, .body, bold: true)).monospacedDigit()
        .oneLine(0.8)
      ProgressView(value: min(all, max(0, all - left)), total: max(1, all)).tint(.food)
        .padding(.top, 4)
    }.accessibilityElement(children: .ignore)
      .accessibilityLabel("\(name), \(grams) grams \(side)")
  }
}

extension Kitchen {
  /// What is usual at this hour, or else what gives the protein that is left.
  func next(_ count: Int = 2) -> [Serving] {
    let usual = diary.usual(at: .now, count)
    return usual.isEmpty ? protein.prefix(count).map { Serving(bites: [$0]) } : usual
  }
  /// A change the app made to the food plan. It is told for three days.
  var recentShift: Shift? {
    guard Shown.food.isOn, plan != nil, let shift = diary.shifts.last,
      shift.date > .now - 3 * Diary.day, diary.canUndo(shift)
    else { return nil }
    return shift
  }
}
/// Meals that can be logged as they are, and what was logged from them.
struct NextMeals: View {
  struct Eaten {
    var name: String, bites: [Bite]
  }
  var next: [Serving]
  @Binding var selected: Serving?
  /// The last is taken back first, so a second tap by mistake can be too.
  @Binding var logged: [Eaten]
  private let kitchen = Kitchen.shared
  static func last(_ logged: [Eaten]) -> Eaten? {
    let there = Set(Kitchen.shared.diary.eaten(on: .now).map(\.id))
    return logged.last { $0.bites.contains { there.contains($0.id) } }
  }
  var body: some View {
    if let last = Self.last(logged) {
      Undoable(what: "Logged \(last.name)") {
        kitchen.remove(last.bites)
        logged.removeAll { $0.bites == last.bites }
      }
    }
    ForEach(next, id: \.foods) { plate in
      let name = kitchen.name(plate)
      HStack(spacing: 12) {
        Button {
          selected = plate
        } label: {
          // One or the other, and not one after the other, so no line ties them.
          Step(
            mark: kitchen.mark(plate), time: plate.amounts(under: name), name: name,
            first: true, last: true
          ) {}
          .contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Opens the meal before it is logged")
        LogButton(name: name) {
          logged.append(Eaten(name: name, bites: kitchen.log(Dish(name: name, bites: plate.bites))))
        }
      }
      .listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16))
      .listRowSeparator(.hidden)
    }
  }
}
extension View {
  /// Opens a meal before it is logged.
  func opensMeal(_ selected: Binding<Serving?>) -> some View {
    sheet(item: selected) { plate in
      DishSheet(dish: Dish(name: Kitchen.shared.name(plate), bites: plate.bites), saveNew: false) {
        _ in
        selected.wrappedValue = nil
      }
    }
  }
}
extension Serving {
  /// The foods with their grams, and the energy. A food that has its name above has only the grams.
  func amounts(under name: String) -> String {
    let foods = bites.map { bite in
      let grams = "\(bite.grams.formatted(.number.precision(.fractionLength(0...2)))) g"
      return bite.food.name == name ? grams : "\(bite.food.name) \(grams)"
    }.joined(separator: ", ")
    return Shown.calories.isOn
      ? foods + "\n\(Int(nutrients.kcal.rounded()).formatted()) kcal" : foods
  }
}
/// Logs what the row says.
private struct LogButton: View {
  var name: String, log: () -> Void
  var body: some View {
    Button("Log \(name)", systemImage: "plus") { withAnimation { log() } }
      .labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
  }
}
/// What is usual at this hour, before anything is searched for.
struct EatenNow: View {
  private let kitchen = Kitchen.shared
  @State private var selected: Serving?
  @State private var logged: [NextMeals.Eaten] = []
  var body: some View {
    let next = kitchen.diary.usual(at: .now, 2)
    if !next.isEmpty || NextMeals.last(logged) != nil {
      Section {
        NextMeals(next: next, selected: $selected, logged: $logged)
      } header: {
        Head("fork.knife", "Eaten at this time")
      }.opensMeal($selected)
    }
  }
}

/// Food that is eaten again: the favourites, what is usual at this hour and the saved meals. A tap
/// opens it, and the plus or a swipe logs what the row says.
struct AgainSection: View {
  /// A row, and which one it is from the top.
  private struct Picked: Identifiable {
    var again: Again, index: Int
    var id: String { again.id }
  }
  var at: Date?
  var approximate: Bite.Approximate?
  /// Leaves only the saved meals with these words in their name.
  var search = ""
  /// A swipe opens it too.
  var confirms = false
  var limit: Int?
  /// Shows how to undo it, in place of this list.
  var done: ((Logged) -> Void)?
  private let kitchen = Kitchen.shared
  @State private var opened: Picked?
  @State private var showsAll = false
  @State private var logged: Logged?
  /// The row it was logged from. What is usual is not suggested right after it was eaten, but the
  /// row stays with its Undo, so that another one does not come under the finger.
  @State private var source: Picked?
  @State private var unpinned: Edible?
  var body: some View {
    let canUndo = logged?.isThere == true
    let all = list(with: canUndo ? source : nil)
    let isLong = !showsAll && all.count > limit ?? .max
    let rows = (isLong ? Array(all.prefix(limit ?? 0)) : all).enumerated().map {
      Picked(again: $1, index: $0)
    }
    if !all.isEmpty || canUndo || unpinned != nil {
      Section {
        if canUndo, !rows.contains(where: { $0.id == source?.id }) { taken }
        if let unpinned {
          Undoable(what: "Favourite removed") {
            kitchen.favourite(unpinned)
            if kitchen.diary.favourites.contains(unpinned.id) { self.unpinned = nil }
          }
        }
        ForEach(rows) { one in
          row(one)
          if canUndo, one.id == source?.id { taken }
        }
        if isLong {
          Button("Show all \(all.count)", systemImage: "chevron.down") {
            withAnimation { showsAll = true }
          }.tint(.primary)
        }
      } header: {
        Head("repeat", "Again")
      }
      .sheet(item: $opened) { one in
        let again = one.again
        if again.kind == .favourite {
          AmountSheet(
            food: again.bites[0].food, grams: again.bites[0].grams, at: at,
            approximate: approximate
          ) { tell($0, from: one) }
        } else {
          DishSheet(
            dish: again.dish, at: at, approximate: approximate, saveNew: again.kind == .saved
          ) { tell($0, from: one) }
        }
      }
    }
  }
  private func list(with kept: Picked?) -> [Again] {
    var all = kitchen.again(at: at ?? .now).filter {
      search.isEmpty || $0.kind == .saved && $0.dish.name.localizedStandardContains(search)
    }
    if let kept, kept.again.kind == .usual, !all.contains(where: { $0.id == kept.id }) {
      all.insert(kept.again, at: min(kept.index, all.count))
    }
    return all
  }
  @ViewBuilder private var taken: some View {
    if let logged {
      Undoable(what: "Logged") {
        logged.undo()
        self.logged = nil
      }
    }
  }
  private func tell(_ new: Logged, from one: Picked) {
    if let done { return done(new) }
    withAnimation { (logged, source) = (new, one) }
  }
  /// It is what the row says that is logged.
  private func log(_ one: Picked) {
    let again = one.again
    var dish = again.dish
    (dish.bites, dish.makes) = (again.bites, nil)
    tell(Logged(bites: kitchen.log(dish), dish: again.dish), from: one)
  }
  private func row(_ one: Picked) -> some View {
    let again = one.again
    return HStack(spacing: 12) {
      Button {
        opened = one
      } label: {
        AgainRow(again: again)
      }.buttonStyle(.plain)
      // What is reviewed first, or is for another time, is opened.
      if at == nil, !confirms { LogButton(name: again.dish.name) { log(one) } }
    }
    .swipeActions(edge: .leading) {
      if at == nil {
        Button(confirms ? "Review" : "Log", systemImage: "plus") {
          if !confirms { return log(one) }
          var row = one
          // Saving it must not make one portion of all it makes.
          if again.dish.makes == nil { row.again.dish.bites = again.bites }
          opened = row
        }.tint(.food)
      }
    }
    .swipeActions {
      if again.kind == .favourite {
        Button("Remove favourite", systemImage: "star.slash") {
          let food = again.bites[0].food
          withAnimation { kitchen.unfavourite(food) }
          if !kitchen.diary.favourites.contains(food.id) { unpinned = food }
        }
      }
    }
  }
}
private struct AgainRow: View {
  var again: Again
  private let kitchen = Kitchen.shared
  init(again: Again) { self.again = again }
  var body: some View {
    let plate = Serving(bites: again.bites)
    HStack(alignment: .top, spacing: 12) {
      Icon(kitchen.mark(plate), size: 44)
      VStack(alignment: .leading, spacing: 1) {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
          Text(again.dish.name).fontWeight(.medium)
          if again.kind != .usual {
            Image(systemName: again.kind == .favourite ? "star.fill" : "bookmark.fill")
              .imageScale(.small).foregroundStyle(.secondary)
              .accessibilityLabel(again.kind == .favourite ? "Favourite" : "Saved meal")
          }
        }
        Group {
          // Opening it shows what was saved.
          if again.isLast { Text("Last time") }
          Text(plate.amounts(under: again.dish.name))
        }.font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      }.monospacedDigit()
    }.frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
  }
}

/// The last seven days. A day that is not written down whole has no bar, as it is not known.
private struct FoodWeek: View {
  @Environment(\.dynamicTypeSize) private var size
  private let kitchen = Kitchen.shared
  var body: some View {
    let diary = kitchen.diary
    let days = diary.wholeDays(7, before: .now)
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let first = calendar.date(byAdding: .day, value: -7, to: today)!
    let known = Set(days.map(\.date))
    let missing = (0..<7).map { calendar.date(byAdding: .day, value: $0, to: first)! }
      .filter { !known.contains($0) }
    if !diary.bites.isEmpty {
      Section {
        if Shown.calories.isOn, !days.isEmpty { chart(days, first) }
        if Shown.calories.isOn || Shown.nutrients.isOn, let average = diary.average(at: .now) {
          Facts {
            if Shown.calories.isOn {
              Fact(.topic(.food), Int(average.kcal.rounded()).formatted(), "kcal a day")
            }
            if Shown.nutrients.isOn {
              Fact(.symbol("fish.fill", .food), "\(Int(average.protein.rounded())) g", "Protein")
              if let fibre = average.fibre {
                let isLeast = Intake.fibre(in: diary.week(at: .now).bites).isLeast
                Fact(
                  .symbol("leaf.fill", .food),
                  "\(isLeast ? "At least " : "")\(Int(fibre.rounded())) g", "Fibre")
              }
            }
          }
          if Shown.nutrients.isOn {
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
        }
        NavigationLink {
          DaysPage()
        } label: {
          Label("All days", systemImage: "calendar")
        }
      } header: {
        let note = missing.isEmpty ? nil : "\(known.count) of 7 days known"
        let label =
          if let note, missing.count == 1 {
            "Week, \(note), no complete data for \(missing[0].formatted(.dateTime.weekday(.wide)))"
          } else if let note { "Week, \(note)" } else { "Week" }
        Head("calendar", "Week", note)
          .accessibilityElement(children: .ignore).accessibilityLabel(label)
      }.listRowSeparator(.hidden)
    }
  }
  private func chart(_ days: [(date: Date, eaten: Nutrients)], _ first: Date) -> some View {
    let diary = kitchen.diary
    let calendar = Calendar.current
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now))!
    let hasToday = !diary.eaten(on: .now).isEmpty
    let today = diary.total(on: .now).kcal
    return VStack(alignment: .leading) {
      if let kcal = kitchen.targets?.kcal {
        Text("Target today: \(kcal.formatted()) kcal")
          .font(.sans(13, .caption)).foregroundStyle(.secondary)
      }
      if !hasToday {
        Text("Nothing logged today").font(.sans(13, .caption)).foregroundStyle(.secondary)
      } else if today.rounded() < 1 {
        Text("No calories logged today").font(.sans(13, .caption)).foregroundStyle(.secondary)
      }
      Chart {
        ForEach(days, id: \.date) { day in
          BarMark(
            x: .value("Day", day.date, unit: .day), y: .value("Eaten", day.eaten.kcal), width: 22
          ).foregroundStyle(Color.secondary.opacity(0.6)).cornerRadius(5)
        }
        if hasToday, today.rounded() >= 1 {
          BarMark(
            x: .value("Day", Date.now, unit: .day),
            y: .value("Eaten", today), width: 22
          ).foregroundStyle(Color.food).cornerRadius(5)
            .accessibilityLabel("Today so far")
            .accessibilityValue("\(Int(today.rounded())) kcal")
        }
        if let kcal = kitchen.targets?.kcal {
          RuleMark(y: .value("Target", kcal)).foregroundStyle(.primary)
            .lineStyle(.init(lineWidth: 1.5, dash: [3, 4]))
        }
      }
      .accessibilityLabel("Energy, kcal a day")
      .dynamicTypeSize(...DynamicTypeSize.accessibility2)
      .chartXScale(domain: first...tomorrow)
      .chartYAxis {
        if !size.isAccessibilitySize {
          AxisMarks(values: .automatic(desiredCount: 3)) {
            AxisValueLabel().font(.sans(12, .caption)).foregroundStyle(Color.grey)
          }
        }
      }
      .chartXAxis {
        AxisMarks(values: .stride(by: .day)) { tick in
          if let date = tick.as(Date.self) {
            AxisValueLabel(centered: true) {
              Text(date, format: .dateTime.weekday(.narrow))
                .font(.sans(12, .caption))
                .fontWeight(Calendar.current.isDateInToday(date) ? .semibold : .regular)
                .foregroundStyle(Color.grey)
            }
          }
        }
      }.frame(height: 150)
    }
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
              ?? "") + "\(grams.formatted(.number.precision(.fractionLength(0...2)))) g"
              + (Shown.calories.isOn ? ", \(Int(nutrients.kcal.rounded())) kcal" : "")
          ).font(.sans(15, .subheadline))
          if Shown.nutrients.isOn {
            Text(
              "\(Int(nutrients.protein.rounded())) g protein, \(Int(nutrients.carbs.rounded())) g carbs, \(Int(nutrients.fat.rounded())) g fat"
            ).font(.sans(13, .caption))
          }
          if times > 0 {
            Label("Eaten \(times) \(times == 1 ? "time" : "times")", systemImage: "repeat")
              .labelIconToTitleSpacing(4).font(.sans(13, .caption))
          }
        }.foregroundStyle(.secondary)
      }.monospacedDigit()
    }
  }
}

/// The last water that was logged or removed.
struct WaterChange {
  var water: Diary.Water, isGone: Bool
}
struct WaterUndo: View {
  @Binding var last: WaterChange?
  private let kitchen = Kitchen.shared
  var body: some View {
    if let last {
      Undoable(what: "\(last.water.ml.formatted()) mL \(last.isGone ? "removed" : "logged")") {
        if last.isGone {
          kitchen.restoreWater(last.water)
        } else {
          kitchen.removeWater(last.water.id)
        }
        // It stays when the change was not saved.
        let isThere = kitchen.diary.water.contains { $0.id == last.water.id }
        if isThere == last.isGone { self.last = nil }
      }
    }
  }
}
/// The water of today, and how much a tap logs.
struct WaterPage: View {
  private let kitchen = Kitchen.shared
  @State private var last: WaterChange?
  @State private var choosing = false
  @State private var amount = ""
  var body: some View {
    let entries = Array(kitchen.diary.water(on: .now).reversed())
    let ml = kitchen.diary.waterAmount ?? 250
    let hasTarget = kitchen.water(Store.shared.log) != nil
    List {
      if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      Section {
        Button {
          amount = ""
          choosing = true
        } label: {
          LabeledContent("Amount per tap", value: "\(ml.formatted()) mL").contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Change")
      }
      Section {
        if last != nil { WaterUndo(last: $last) }
        if entries.isEmpty { Text("No water logged today").foregroundStyle(.secondary) }
        ForEach(entries) { entry in
          LabeledContent(entry.at.formatted(date: .omitted, time: .shortened)) {
            Text("\(entry.ml.formatted()) mL").monospacedDigit()
          }.swipeActions {
            Button("Remove", systemImage: "trash", role: .destructive) {
              withAnimation {
                kitchen.removeWater(entry.id)
                if !kitchen.diary.water.contains(where: { $0.id == entry.id }) {
                  last = WaterChange(water: entry, isGone: true)
                }
              }
            }
          }
        }
      } header: {
        Text("Today")
      } footer: {
        if hasTarget { Text("Other drinks count towards the target too.") }
      }
    }
    .listSectionSpacing(22)
    .navigationTitle("Water").navigationBarTitleDisplayMode(.inline)
    .alert("Amount per tap (mL)", isPresented: $choosing) {
      TextField("\(ml)", text: $amount).keyboardType(.numberPad)
      Button("Cancel", role: .cancel) {}
      Button("Save") {
        if let ml = Int(amount) { kitchen.chooseWaterAmount(ml) }
      }.disabled((Int(amount) ?? 0) <= 0)
    }
  }
}

/// A change the app made to the food plan.
struct ShiftRow: View {
  var shift: Shift
  /// Nothing around it says that it is a change, and why.
  var isAlone = false
  private let kitchen = Kitchen.shared
  var body: some View {
    HStack(spacing: 12) {
      Group {
        Icon(.topic(.food), size: 38)
        VStack(alignment: .leading, spacing: 1) {
          if isAlone { Text("Changed").font(.sans(13, .caption)).foregroundStyle(.secondary) }
          if Shown.calories.isOn {
            Text(name(shift.from)).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              .strikethrough(!shift.isOff)
          }
          Text(name(shift.to)).fontWeight(.medium).strikethrough(shift.isOff)
          if isAlone {
            Text(shift.reason.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
          }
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
    guard Shown.calories.isOn else {
      return shift.to.kcal < shift.from.kcal ? "Less food" : "More food"
    }
    return shift.from.course == shift.to.course || !Shown.weight.isOn
      ? "\(plan.kcal.formatted()) kcal a day"
      : "\(plan.course.name), \(plan.kcal.formatted()) kcal"
  }
}
extension Shift.Reason {
  var name: String {
    if case .goal(let goal) = self { return "Fits the goal \(goal.name.lowercased())" }
    if !Shown.weight.isOn, self != .weaker { return "Fits what is burned" }
    return switch self {
    case .pace(let was, let wanted):
      "\(was.signed) kg a week, not \(wanted.signed)"
    case .reached(let kg): "Reached \(kg.formatted()) kg"
    case .weaker: "Weaker in most exercises"
    case .corrected: "Weight was corrected"
    case .goal(let goal): "Fits the goal \(goal.name.lowercased())"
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
  var name: String {
    guard Shown.weight.isOn else { return "Food plan" }
    return goal.map { "\(course.name) to \($0.formatted()) kg" } ?? course.name
  }
}
extension Nutrients {
  /// Energy and protein, or the one of them that is shown.
  var figures: String? {
    let all =
      (Shown.calories.isOn ? ["\(Int(kcal.rounded()).formatted()) kcal".whole] : [])
      + (Shown.nutrients.isOn ? ["\(Int(protein.rounded()))\u{a0}g protein"] : [])
    return all.isEmpty ? nil : all.joined(separator: ", ")
  }
}
/// The energy beside a meal.
struct KcalText: View {
  var kcal: Double
  init(_ kcal: Double) { self.kcal = kcal }
  var body: some View {
    if Shown.calories.isOn {
      Text("\(Int(kcal.rounded()).formatted()) kcal".whole).monospacedDigit()
    }
  }
}
extension Double {
  /// With one decimal, and plus or minus in front.
  var signed: String {
    formatted(.number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false)))
      .replacing("-", with: "\u{2212}")
  }
}
