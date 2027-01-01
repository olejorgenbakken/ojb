import SwiftUI

struct Food: View {
  private let kitchen = Kitchen.shared
  @State private var adding: AddFood.Start? =
    ProcessInfo.processInfo.arguments.contains("-add") ? .search : nil
  @State private var planning = ProcessInfo.processInfo.arguments.contains("-plan-food")
  var body: some View {
    if sketch.hasPrefix("food-") || sketch.hasPrefix("off-") {
      if let orange = kitchen.table.first(where: { $0.id == "06.520" }) {
        ScrollViewReader { page in
          AmountPage(food: orange, grams: 250)
            .task {
              guard UserDefaults.standard.bool(forKey: "zoom") else { return }
              try? await Task.sleep(for: .seconds(2))
              page.scrollTo("weight", anchor: .top)
            }
        }
      }
    } else {
      diaryPage
    }
  }
  @ViewBuilder private var diaryPage: some View {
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
        if kitchen.plan == nil || kitchen.careNeedsAnswer { Section { plan } }
        if diary.isBegun, Shown.calories.isOn || Shown.nutrients.isOn {
          Section {
            NavigationLink {
              NutrientsPage(name: "Today", bites: diary.eaten(on: .now), plans: true)
            } label: {
              Overview(eaten: diary.total(on: .now))
            }.accessibilityHint("Opens all nutrients, and the plan")
          }
        }
        Section { logging }.listRowBackground(Color.clear).listRowInsets(.init())
        Section { water(diary) }
        Plates(day: .now, title: "Eaten today", isHiddenEmpty: true)
        AgainSection(limit: 5)
        Section {
          EmptyView()
        } footer: {
          Link(
            "Matvaretabellen \(String(kitchen.year)), Norwegian Food Safety Authority, CC BY 4.0. Shortened.",
            destination: URL(string: "https://www.matvaretabellen.no")!
          ).multilineTextAlignment(.leading).foregroundStyle(.secondary)
        }
      }
    }
    .labelStyle(.row).listSectionSpacing(14)
    .navigationTitle("Food")
    .sheet(item: $adding) { AddFood(start: $0) }
    .sheet(isPresented: $planning) { YourPlan() }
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
      .shows("day") { DayPage(day: Calendar.current.startOfDay(for: .now - Diary.day)) }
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
        SideButton("Scan", Scanner.symbol) { adding = .scan }
      }
    }.listRowSeparator(.hidden)
  }
  /// The way to the first food plan.
  private var plan: some View {
    Button {
      planning = true
    } label: {
      HStack {
        IconRow {
          Icon(.symbol("target", .food), size: 40)
          VStack(alignment: .leading, spacing: 1) {
            Text(kitchen.careNeedsAnswer ? "One answer is missing" : "Set up food")
              .fontWeight(.medium)
            if !kitchen.careNeedsAnswer {
              Text("How much to eat, and why").font(.sans(15, .subheadline))
                .foregroundStyle(.secondary)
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
          withAnimation { _ = kitchen.logWater(amount) }
        }.labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
      }
    }
  }
}
/// Beside the main button or the field at the top of a page, and as high as it.
struct SideButton: View {
  let name: String
  let symbol: String
  let action: () -> Void
  init(_ name: String, _ symbol: String, action: @escaping () -> Void) {
    self.name = name
    self.symbol = symbol
    self.action = action
  }
  var body: some View {
    Button(action: action) {
      Image(systemName: symbol).font(.sans(19, .headline)).padding(.vertical, 6)
    }.buttonStyle(.bordered).tint(.primary).accessibilityLabel(name)
  }
}

/// What is left to eat today. Each macro has its colour, and the ring says which of them the energy
/// came from.
private struct Overview: View {
  private struct Macro: Identifiable {
    var name: String, color: Color, kcal: Double, eaten: Double, target: Double?
    var id: String { name }
  }
  var eaten: Nutrients
  private let kitchen = Kitchen.shared
  @Environment(\.dynamicTypeSize) private var size
  @ScaledMetric(relativeTo: .title) private var scaled = 128.0
  var body: some View {
    let targets = kitchen.targets
    let from = eaten.sources
    let macros = [
      Macro(
        name: "Protein", color: .macroProtein, kcal: from.protein, eaten: eaten.protein,
        target: targets?.protein),
      Macro(
        name: "Carbs", color: .macroCarbs, kcal: from.carbs, eaten: eaten.carbs,
        target: targets?.carbs),
      Macro(name: "Fat", color: .macroFat, kcal: from.fat, eaten: eaten.fat, target: targets?.fat),
    ]
    IconRow(spacing: 18) {
      if Shown.calories.isOn { ring(macros, from.rest, targets?.kcal) }
      if Shown.nutrients.isOn {
        VStack(spacing: 12) { ForEach(macros) { row($0) } }
      }
    }.padding(.vertical, 6)
  }
  private func ring(_ macros: [Macro], _ rest: Double, _ target: Double?) -> some View {
    let side = min(scaled, 200)
    let width = side * 0.09
    // Over the target the ring is full, and is only what was eaten.
    let whole = max(target ?? eaten.kcal, eaten.kcal, 1)
    let parts =
      Shown.nutrients.isOn
      ? macros.map { ($0.color, $0.kcal) } + [(Color.primary.opacity(0.45), rest)]
      : [(Color.food, eaten.kcal)]
    let isOver = target.map { eaten.kcal.rounded() > $0.rounded() } ?? true
    let kcal = Int((isOver ? eaten.kcal : (target ?? 0) - eaten.kcal).rounded())
    return ZStack {
      Circle().stroke(.primary.opacity(0.08), lineWidth: width)
      ForEach(parts.indices, id: \.self) { index in
        let before = parts[..<index].reduce(0) { $0 + $1.1 } / whole
        let part = parts[index].1 / whole
        // The gap keeps two colours apart also for somebody who does not see the difference.
        if part > 0.012 {
          Circle().trim(from: before, to: before + part - 0.008)
            .stroke(parts[index].0, lineWidth: width).rotationEffect(.degrees(-90))
        }
      }
      VStack(spacing: 0) {
        Text(kcal, format: .number).font(.sans(28, .title, bold: true)).monospacedDigit()
          .contentTransition(.numericText())
        Text(isOver ? "kcal eaten" : "kcal left").font(.sans(12, .caption))
      }.lineLimit(1).minimumScaleFactor(0.5).padding(width * 1.6)
    }
    .padding(width / 2).frame(width: side, height: side)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(kcal.formatted()) kcal \(isOver ? "eaten" : "left")")
    .accessibilityValue(
      Shown.nutrients.isOn && eaten.kcal >= 1
        ? "From "
          + macros.map { "\($0.name.lowercased()) \(Int($0.kcal.rounded())) kcal" }
          .formatted(.list(type: .and)) : "")
  }
  private func row(_ macro: Macro) -> some View {
    let left = macro.target.map { $0 - macro.eaten }
    let isLeft = left.map { $0.rounded() >= 0 } ?? false
    let grams = Int((isLeft ? left ?? 0 : macro.eaten).rounded())
    let side = isLeft ? "left" : "eaten"
    return VStack(spacing: 5) {
      Ends {
        Text(macro.name).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
      } end: {
        Text("\(grams) g \(side)".whole).font(.sans(15, .subheadline, bold: true))
          .monospacedDigit()
      }.lineLimit(size.isAccessibilitySize ? nil : 1)
      if let target = macro.target {
        ProgressView(value: min(target, max(0, macro.eaten)), total: max(1, target))
          .tint(macro.color)
      }
    }.accessibilityElement(children: .ignore)
      .accessibilityLabel("\(macro.name), \(grams) grams \(side)")
  }
}

/// Meals that can be logged as they are, and what was logged from them.
struct NextMeals: View {
  struct Eaten {
    var name: String, bites: [Bite]
  }
  var next: [Serving]
  @Binding var selected: Serving?
  /// The last is told on top, and moves the next one from under the finger.
  @Binding var logged: [Eaten]
  private let kitchen = Kitchen.shared
  static func last(_ logged: [Eaten]) -> Eaten? {
    let there = Set(Kitchen.shared.diary.eaten(on: .now).map(\.id))
    return logged.last { $0.bites.contains { there.contains($0.id) } }
  }
  var body: some View {
    if let last = Self.last(logged) {
      Told("Logged \(last.name)")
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
  /// Tells it, in place of this list.
  var done: ((Logged) -> Void)?
  private let kitchen = Kitchen.shared
  @State private var opened: Picked?
  @State private var showsAll = false
  @State private var logged: Logged?
  /// The row it was logged from. What is usual is not suggested right after it was eaten, but the
  /// row stays, so that another one does not come under the finger.
  @State private var source: Picked?
  var body: some View {
    let isLogged = logged?.isThere == true
    let all = list(with: isLogged ? source : nil)
    let isLong = !showsAll && all.count > limit ?? .max
    let rows = (isLong ? Array(all.prefix(limit ?? 0)) : all).enumerated().map {
      Picked(again: $1, index: $0)
    }
    if !all.isEmpty || isLogged {
      Section {
        if isLogged, !rows.contains(where: { $0.id == source?.id }) { Told("Logged") }
        ForEach(rows) { one in
          row(one)
          if isLogged, one.id == source?.id { Told("Logged") }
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
  private func tell(_ new: Logged, from one: Picked) {
    if let done { return done(new) }
    withAnimation { (logged, source) = (new, one) }
  }
  /// It is what the row says that is logged.
  private func log(_ one: Picked) {
    let again = one.again
    var dish = again.dish
    (dish.bites, dish.makes) = (again.bites, nil)
    tell(Logged(bites: kitchen.log(dish)), from: one)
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
          withAnimation { kitchen.unfavourite(again.bites[0].food) }
        }.tint(.red)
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

/// The water of today, and how much a tap logs.
struct WaterPage: View {
  private let kitchen = Kitchen.shared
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
        if entries.isEmpty { Text("No water logged today").foregroundStyle(.secondary) }
        ForEach(entries) { entry in
          LabeledContent(entry.at.formatted(date: .omitted, time: .shortened)) {
            Text("\(entry.ml.formatted()) mL").monospacedDigit()
          }.swipeActions {
            RemoveButton { kitchen.removeWater(entry.id) }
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
  var isInChanges = false
  private let kitchen = Kitchen.shared
  var body: some View {
    HStack(spacing: 12) {
      Group {
        Icon(.topic(.food), size: 38)
        VStack(alignment: .leading, spacing: 1) {
          if Shown.calories.isOn {
            Text(name(shift.from)).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
              .strikethrough(!shift.isOff)
          }
          Text(name(shift.to)).fontWeight(.medium).strikethrough(shift.isOff)
        }
      }.opacity(shift.isOff ? 0.6 : 1)
      Spacer(minLength: 4)
      if isInChanges, kitchen.diary.canUndo(shift) {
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
    if Kitchen.shared.hidesWeight {
      switch self {
      case .pace, .reached, .fast: return "Fits what is burned"
      default: break
      }
    }
    return switch self {
    case .pace(let was, let wanted):
      "\(was.signed) kg a week, not \(wanted.signed)"
    case .reached(let kg): "Reached \(kg.formatted()) kg"
    case .weaker: "Weaker in most exercises"
    case .fast(let fall): "Lost \(fall.weight) kg a week, faster than planned"
    case .underweight: "Losing weight ends at underweight"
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
