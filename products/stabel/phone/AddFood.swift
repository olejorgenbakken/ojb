import AVFoundation
import SwiftUI
import Vision
import VisionKit

/// What is usually eaten at this hour comes first. Searching and scanning are for the rest.
struct AddFood: View {
  enum Start: Identifiable {
    case search, scan
    var id: Self { self }
  }
  private enum Page: Identifiable {
    case scan
    case package
    case amount(Edible, grams: Double? = nil)
    case form(Draft)
    case dish(Dish)
    case plate(Serving)
    var id: String {
      switch self {
      case .scan: "scan"
      case .package: "package"
      case .amount(let food, _): food.id
      case .form(let draft): "form" + draft.id
      case .dish(let dish): dish.id.uuidString
      case .plate(let plate): plate.id.uuidString
      }
    }
  }
  var start = Start.search
  var confirmBeforeLogging = false
  /// For a meal or a day that has been.
  var at: Date?
  var approximate: Bite.Approximate?
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  private let kitchen = Kitchen.shared
  @State private var search = UserDefaults.standard.string(forKey: "search") ?? ""
  @State private var page: Page?
  @State private var looking = false
  @State private var problem: String?
  /// What was found from a package. It counts until the search is changed.
  @State private var package: Package.Match?
  @FocusState private var isTyping: Bool
  @AccessibilityFocusState private var focus: String?
  @State private var added: [Bite] = []
  @State private var previousDish: (id: UUID, last: [UUID]?)?
  @State private var favouriteFood: Edible?
  @State private var favouriteGrams = ""
  @State private var favouriteChange: (food: Edible, wasFavourite: Bool)?
  var body: some View {
    let found = isFromPackage ? package?.foods ?? [] : kitchen.find(search)
    let code = search.filter { !$0.isWhitespace }
    NavigationStack {
      List {
        if kitchen.isUnread {
          Label(
            kitchen.problem ?? "Food data is unavailable until the stored files can be read.",
            systemImage: "lock.fill")
        } else {
          if looking { ProgressView("Looking it up").frame(maxWidth: .infinity) }
          if let problem { Label(problem, systemImage: "exclamationmark.triangle.fill") }
          if let problem = kitchen.problem {
            Label(problem, systemImage: "exclamationmark.triangle.fill")
          }
          if let change = favouriteChange {
            Section {
              LabeledContent(change.wasFavourite ? "Favourite removed" : "Favourite added") {
                Button("Undo") {
                  if change.wasFavourite {
                    kitchen.favourite(change.food)
                  } else {
                    kitchen.unfavourite(change.food)
                  }
                  if kitchen.diary.favourites.contains(change.food.id) == change.wasFavourite {
                    favouriteChange = nil
                  }
                }
              }
            }
          }
          if !added.isEmpty {
            Section {
              Undoable(what: "Logged") {
                kitchen.remove(added)
                if let previousDish,
                  kitchen.diary.dishes.first(where: { $0.id == previousDish.id })?.last
                    == added.map(\.id)
                {
                  kitchen.remember(previousDish.last, for: previousDish.id)
                }
                added = []
                previousDish = nil
              }
            }
          }
          if !isFromPackage, Products.url(code) != nil {
            Button("Look up \(code)", systemImage: "barcode") { Task { await look(up: code) } }
              .disabled(looking)
          } else if search.isEmpty {
            usual
          } else {
            Section {
              if isFromPackage {
                Text("Compare the name and nutrition label with the package.")
                  .foregroundStyle(.secondary)
                Button("Search all foods") { package = nil }
              } else {
                ForEach(dishes, content: row)
              }
              if found.isEmpty, dishes.isEmpty {
                Text("No food found on this phone. Change the search or add a new food.")
                  .foregroundStyle(.secondary)
              }
              ForEach(found) { food in
                row(food, kitchen.diary.grams(of: food)).accessibilityFocused(
                  $focus, equals: food.id)
              }
            }
          }
          Section {
            if Scanner.isSupported {
              Button("Find from package", systemImage: "text.viewfinder") {
                page = .package
              }
            }
            Button("New food", systemImage: "square.and.pencil") {
              page = .form(.init(id: "own:" + UUID().uuidString, name: code.isNumber ? "" : search))
            }
            Button("New meal", systemImage: "bookmark") { page = .dish(Dish(name: "", bites: [])) }
          }.tint(.primary)
        }
      }
      .listSectionSpacing(22)
      .searchable(
        text: $search, placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Food or barcode"
      )
      .searchFocused($isTyping)
      .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        if Scanner.isSupported, !kitchen.isUnread {
          ToolbarItem(placement: .primaryAction) {
            Button("Scan", systemImage: "barcode.viewfinder") { page = .scan }.tint(.primary)
          }
        }
      }
      .sheet(
        item: Binding(
          get: { kitchen.isUnread ? nil : page },
          set: { page = $0 }
        )
      ) { page in
        switch page {
        case .scan:
          Scanner { code in
            self.page = nil
            Task { await look(up: code) }
          }
        case .package:
          PackageScanner { match in
            (package, search) = (match, match.words)
            self.page = nil
            focus = match.foods.first?.id
          } type: {
            self.page = nil
            isTyping = true
          } new: { name in
            self.page = .form(.init(id: "own:" + UUID().uuidString, name: name))
          }
        case .amount(let food, let grams):
          AmountSheet(food: food, grams: grams, at: at, approximate: approximate) { dismiss() }
        case .dish(let dish):
          DishSheet(dish: dish, at: at, approximate: approximate) { dismiss() }
        case .plate(let plate):
          DishSheet(
            dish: Dish(name: kitchen.name(plate), bites: plate.bites), at: at,
            approximate: approximate, saveNew: false
          ) {
            dismiss()
          }
        case .form(let draft):
          FoodForm(draft: draft) { food in
            kitchen.keep(food)
            self.page = .amount(food)
          }
        }
      }
      .alert(
        "Serving for favourite",
        isPresented: Binding(
          get: { favouriteFood != nil },
          set: { if !$0 { favouriteFood = nil } }
        ),
        presenting: favouriteFood
      ) { food in
        TextField("Grams", text: $favouriteGrams).keyboardType(.decimalPad)
        Button("Cancel", role: .cancel) {}
        Button("Save") {
          if let grams = Double(favouriteGrams.replacingOccurrences(of: ",", with: ".")),
            grams.isFinite, grams > 0
          {
            kitchen.favourite(food, portion: .init(name: "portion", grams: grams))
            if kitchen.diary.favourites.contains(food.id) {
              favouriteChange = (food, false)
            }
          } else {
            problem = "Serving was not saved. Enter a weight greater than zero."
          }
        }
      } message: { food in
        Text("Enter the weight of one serving of \(food.name) in grams.")
      }
      .onAppear {
        if start == .scan { page = .scan }
      }
      #if DEBUG
        .task {
          while !kitchen.isOpen { try? await Task.sleep(for: .milliseconds(100)) }
          switch UserDefaults.standard.string(forKey: "show") {
          case "amount", "servings", "nutrients", "nutrient", "correct", "picker":
            page = kitchen.find(search).first.map { .amount($0) }
          case "dish": page = kitchen.diary.dishes.first.map { .dish($0) }
          case "form": page = .form(.init(id: "own:1", name: "Bread"))
          default: break
          }
        }
      #endif
    }
  }
  private var isFromPackage: Bool { package?.words == search }
  private var title: String {
    guard let at else { return "Add food" }
    if approximate != nil { return "Add to meal" }
    return Calendar.current.isDateInToday(at)
      ? "Add at \(at.formatted(date: .omitted, time: .shortened))" : "Add to \(at.day)"
  }
  private var dishes: [Dish] {
    kitchen.diary.dishes.filter { search.isEmpty || $0.name.localizedStandardContains(search) }
      .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }
  @ViewBuilder private var usual: some View {
    let saved = Set(kitchen.diary.dishes.map(\.foods))
    let plates = kitchen.diary.usual(at: at ?? .now, 4).filter { !saved.contains($0.foods) }
    let protein = Shown.nutrients.isOn ? kitchen.protein : []
    if !dishes.isEmpty {
      Section {
        ForEach(dishes, content: row)
      } header: {
        Head("bookmark.fill", "Saved meals")
      }
    }
    if !plates.isEmpty {
      Section {
        ForEach(plates, id: \.foods) { plate in
          Button {
            page = .plate(plate)
          } label: {
            meal(plate, name: kitchen.name(plate))
          }
          .buttonStyle(.plain)
          .swipeActions(edge: .leading) {
            if at == nil {
              Button(confirmBeforeLogging ? "Review" : "Log", systemImage: "plus") {
                if confirmBeforeLogging {
                  page = .plate(plate)
                } else {
                  added = kitchen.log(Dish(name: kitchen.name(plate), bites: plate.bites))
                  previousDish = nil
                }
              }.tint(.food)
            }
          }
        }
      } header: {
        Head("repeat", at == nil ? "Usual now" : "Usual then")
      }
    }
    if !protein.isEmpty {
      Section {
        ForEach(protein, id: \.food.id) { row($0.food, $0.grams) }
      } header: {
        Head("fish.fill", "Much protein")
      }
    }
    if plates.isEmpty, protein.isEmpty {
      Section {
        ForEach(kitchen.likely(6)) { food in row(food, kitchen.diary.grams(of: food)) }
      } header: {
        Head("fork.knife", "Foods")
      }
    }
  }
  private func row(_ dish: Dish) -> some View {
    let previous = kitchen.diary.lastBites(of: dish)
    let shown = previous.isEmpty ? dish.bites : previous
    return Button {
      page = .dish(dish)
    } label: {
      meal(Serving(bites: shown), name: dish.name, lastTime: !previous.isEmpty)
    }
    .buttonStyle(.plain)
    .swipeActions(edge: .leading) {
      if at == nil, !previous.isEmpty {
        Button(confirmBeforeLogging ? "Review" : "Log", systemImage: "plus") {
          var selected = dish
          selected.bites = previous
          if confirmBeforeLogging {
            page = .dish(selected)
          } else {
            previousDish = (dish.id, dish.last)
            added = kitchen.log(selected)
          }
        }.tint(.food)
      }
    }
  }
  private func toggleFavourite(_ food: Edible) {
    if kitchen.diary.favourites.contains(food.id) {
      kitchen.unfavourite(food)
      if !kitchen.diary.favourites.contains(food.id) { favouriteChange = (food, true) }
    } else if food.isPlainWater {
      kitchen.favourite(food)
    } else if kitchen.diary.favouritePortion(of: food) != nil {
      kitchen.favourite(food)
      if kitchen.diary.favourites.contains(food.id) { favouriteChange = (food, false) }
    } else {
      favouriteGrams = ""
      favouriteFood = food
    }
  }
  private func row(_ food: Edible, _ grams: Double) -> some View {
    let previous = kitchen.diary.bites.last {
      $0.food.id == food.id && !$0.isGone && $0.at <= .now
    }
    return Button {
      page = .amount(food)
    } label: {
      if isFromPackage {
        let layout =
          dynamicTypeSize.isAccessibilitySize
          ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
          : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout {
          Icon(kitchen.mark(food), size: 52)
          VStack(alignment: .leading, spacing: 2) {
            Text(food.name).fontWeight(.medium)
            Text(food.source == .table ? "Norwegian food table" : food.source.name)
              .foregroundStyle(.secondary)
            if Shown.calories.isOn {
              Text("\(Int(food.per100.kcal.rounded()).formatted()) kcal per 100 g")
                .foregroundStyle(.secondary)
            }
          }
        }.frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
      } else {
        FoodRow(food: food, grams: previous?.grams ?? grams).frame(
          maxWidth: .infinity, alignment: .leading
        ).contentShape(.rect)
      }
    }
    .buttonStyle(.plain)
    .swipeActions(edge: .leading) {
      if at == nil, let previous {
        Button(confirmBeforeLogging || isFromPackage ? "Review" : "Log", systemImage: "plus") {
          if confirmBeforeLogging || isFromPackage {
            page = .amount(food, grams: previous.grams)
          } else {
            log(food, previous.grams)
          }
        }.tint(.food)
      }
    }
    .swipeActions {
      Button(
        kitchen.diary.favourites.contains(food.id) ? "Remove favourite" : "Favourite",
        systemImage: kitchen.diary.favourites.contains(food.id) ? "star.slash" : "star"
      ) {
        toggleFavourite(food)
      }.tint(.food)
      if food.source != .table, kitchen.diary.foods.contains(where: { $0.id == food.id }) {
        Button("Remove", systemImage: "trash", role: .destructive) {
          withAnimation { kitchen.forget(food) }
        }
      }
    }
    .accessibilityAction(
      named: Text(kitchen.diary.favourites.contains(food.id) ? "Remove favourite" : "Favourite")
    ) {
      toggleFavourite(food)
    }
  }
  private func meal(_ plate: Serving, name: String, lastTime: Bool = false) -> some View {
    HStack(alignment: .top, spacing: 12) {
      Icon(kitchen.mark(plate), size: 52)
      VStack(alignment: .leading, spacing: 2) {
        Text(name).fontWeight(.medium)
        if lastTime {
          Text("Last time").font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
        ForEach(plate.bites) { bite in
          Text(
            "\(bite.food.name), \(bite.grams.formatted(.number.precision(.fractionLength(0...2)))) g"
          )
          .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
        if Shown.calories.isOn {
          Text("\(Int(plate.nutrients.kcal.rounded())) kcal")
            .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      }
    }.frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
  }
  private func log(_ food: Edible, _ grams: Double) {
    added = [kitchen.log(food, grams)]
    previousDish = nil
  }
  /// What is known here already is not looked up again.
  private func look(up code: String) async {
    if let known = kitchen.diary.foods.first(where: { $0.id == "off:" + code }) {
      page = .amount(known)
      return
    }
    guard let url = Products.url(code) else {
      problem = "\(code) is not the barcode of a food."
      return
    }
    (looking, problem) = (true, nil)
    defer { looking = false }
    do {
      var request = URLRequest(url: url)
      // They ask every app to say what it is.
      request.setValue("Stabel/1 (help@stabel.app)", forHTTPHeaderField: "User-Agent")
      let (data, answer) = try await URLSession.shared.data(for: request)
      let status = (answer as? HTTPURLResponse)?.statusCode ?? 0
      guard status == 200 || status == 404 else {
        problem = "Open Food Facts answered \(status). Try again, or make a new food."
        search = code
        return
      }
      let found = status == 200 ? try Products.read(data, code: code, kitchen.kinds) : nil
      // Anyone can write there, so the figures are shown before anything is logged.
      page = .form(
        found?.food.map { .init($0) } ?? .init(id: "off:" + code, name: found?.name ?? ""))
      if found == nil { problem = "\(code) is not in Open Food Facts." }
    } catch {
      problem = "Open Food Facts could not be reached. \(error.localizedDescription)"
      // The code stays, with Look up beside it, so it is not scanned again.
      search = code
    }
  }
}
extension String {
  fileprivate var isNumber: Bool { !isEmpty && allSatisfy(\.isNumber) }
}

struct FoodTime: View {
  enum Choice: Hashable {
    case exact
    case period(Bite.Approximate.Period)
  }
  @Binding var date: Date
  @Binding var choice: Choice?
  var problem: String?

  var body: some View {
    Section {
      DatePicker("Day", selection: $date, in: ...Date.now, displayedComponents: .date)
      Picker("Time", selection: $choice) {
        Text("Choose a time").tag(Choice?.none)
        Text("Exact time").tag(Choice?.some(.exact))
        ForEach(Bite.Approximate.Period.allCases, id: \.self) { period in
          Text(period.label).tag(Choice?.some(.period(period)))
            .disabled(period.date(on: date, now: .now) == nil)
        }
      }
      if choice == .exact {
        DatePicker("Eaten", selection: $date, in: ...Date.now, displayedComponents: .hourAndMinute)
      }
      if let problem { Label(problem, systemImage: "exclamationmark.triangle") }
    } footer: {
      if case .some(.period) = choice {
        Text("Health and other apps show an exact time, even when the time is unknown.")
      }
    }
  }
  static func initial(
    date: Date, previous: Bite.Approximate?, at: Date?, bite: Bite?
  ) -> Choice? {
    if let previous { return .period(previous.period) }
    if bite == nil, at != nil, !Calendar.current.isDateInToday(date) { return nil }
    return .exact
  }
  static func resolve(
    _ date: Date, choice: Choice?, previous: Bite.Approximate?, previousDate: Date?, now: Date
  ) -> (date: Date, approximate: Bite.Approximate?)? {
    switch choice {
    case .exact:
      guard date <= now else { return nil }
      return (date, nil)
    case .period(let period):
      return Bite.Approximate.resolve(
        period, on: date, previous: previous, previousDate: previousDate, now: now)
    case nil:
      return nil
    }
  }
}
extension Bite.Approximate.Period {
  var label: String {
    switch self {
    case .morning: "Morning"
    case .midday: "Midday"
    case .evening: "Evening"
    case .unknown: "Time unknown"
    }
  }
}
extension Serving {
  /// Where it stands in a day. "Morning" is among the others, and one without a time is last.
  var hasTime: Bool { bites[0].approximate?.period != .unknown }
  var timeLabel: String {
    bites[0].approximate.map { $0.period.label }
      ?? at.formatted(date: .omitted, time: .shortened)
  }
}

/// How much, and when. It starts at what was eaten last time.
struct AmountSheet: View {
  var food: Edible
  var grams: Double?
  var bite: Bite?
  var at: Date?
  var approximate: Bite.Approximate?
  var done: () -> Void
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      AmountPage(food: food, grams: grams, bite: bite, at: at, approximate: approximate, done: done)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        }
    }
  }
}

/// How much of a food, in grams or in servings, with all that can be changed about it.
struct AmountPage: View {
  private var bite: Bite?
  private var done: () -> Void
  /// Takes the amount instead of the log, for a food in a saved meal.
  private var commit: ((Edible, Double) -> Void)?
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  @State private var food: Edible
  @State private var grams: Double
  /// Nothing is grams.
  @State private var unit: Edible.Portion?
  @State private var at: Date
  @State private var timeChoice: FoodTime.Choice?
  @State private var timeProblem: String?
  private var previousTime: Bite.Approximate?
  private var previousDate: Date?
  @FocusState private var isTyping: Bool
  init(
    food: Edible, grams: Double? = nil, bite: Bite? = nil, at: Date? = nil,
    approximate: Bite.Approximate? = nil,
    done: @escaping () -> Void = {}, commit: ((Edible, Double) -> Void)? = nil
  ) {
    let diary = Kitchen.shared.diary
    let grams = grams ?? bite?.grams ?? diary.grams(of: food)
    (self.bite, self.done, self.commit) = (bite, done, commit)
    _food = State(initialValue: food)
    _grams = State(initialValue: grams)
    _unit = State(initialValue: diary.count(grams, of: food)?.portion)
    let date = bite?.at ?? at ?? .now
    let previous = bite?.approximate ?? approximate
    _at = State(initialValue: date)
    _timeChoice = State(
      initialValue: FoodTime.initial(date: date, previous: previous, at: at, bite: bite))
    previousTime = previous
    previousDate = bite?.at ?? at
  }
  var body: some View {
    let nutrients = food.per100 * (grams / 100)
    let portions = kitchen.diary.portions(of: food)
    List {
      Section {
        VStack(spacing: 10) {
          Icon(kitchen.mark(food), size: 96)
          Text(food.name).font(.sans(20, .title3, bold: true)).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).listRowBackground(Color.clear)
      }
      Section {
        Stepper {
          VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
              TextField("0", value: count, format: .number.precision(.fractionLength(0...2)))
                .keyboardType(.decimalPad).focused($isTyping).fixedSize().accessibilityLabel(
                  "Amount"
                )
                .font(.sans(44, .largeTitle, bold: true))
              Text(unit?.name ?? "g").foregroundStyle(.secondary)
            }
            if unit != nil {
              Text(grams.amount("g")).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            }
          }.monospacedDigit().alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        } onIncrement: {
          count.wrappedValue += step
        } onDecrement: {
          count.wrappedValue = max(0, count.wrappedValue - step)
        }
        choice("Gram", nil)
        ForEach(portions, id: \.self) { choice($0.name.capital, $0) }
        NavigationLink {
          ServingsPage(food: food)
        } label: {
          Label("Edit servings", systemImage: "slider.horizontal.3")
        }
      }
      Section {
        if Shown.calories.isOn || Shown.nutrients.isOn {
          Grid(alignment: .trailing, horizontalSpacing: 16, verticalSpacing: 12) {
            GridRow {
              Text("")
              Text(grams.amount("g")).fontWeight(.medium)
              Text("100 g")
            }.font(.sans(15, .subheadline)).foregroundStyle(.secondary)
            if Shown.calories.isOn {
              figure("Energy", nutrients.kcal, food.per100.kcal, "kcal")
            }
            if Shown.nutrients.isOn {
              figure("Protein", nutrients.protein, food.per100.protein)
              figure("Carbohydrate", nutrients.carbs, food.per100.carbs)
              figure(.sugars)
              figure("Fat", nutrients.fat, food.per100.fat)
              figure(.saturated)
              figure("Fibre", nutrients.fibre, food.per100.fibre)
              figure(.salt)
            }
          }
        }
        AllNutrients(name: food.short, bites: [Bite(food, grams, at: at)])
        NavigationLink {
          CorrectPage(food: food, bite: bite) { new in
            food = new
            guard var bite = current else { return }
            bite.food = new
            kitchen.put([bite])
          }
        } label: {
          Label("Correct the figures", systemImage: "square.and.pencil")
        }
      } footer: {
        Text(food.source.name).foregroundStyle(.secondary)
      }.monospacedDigit()
      if commit == nil {
        FoodTime(date: $at, choice: $timeChoice, problem: timeProblem)
      }
      if bite != nil || commit != nil {
        Section {
          NavigationLink {
            FoodPicker { change(to: $0) }
          } label: {
            Label("Change to another food", systemImage: "arrow.left.arrow.right")
          }
          if let bite = current {
            Button("Remove", systemImage: "trash", role: .destructive) {
              kitchen.remove([bite])
              dismiss()
              done()
            }
          }
        }
      }
    }
    .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
    .scrollDismissesKeyboard(.interactively)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItemGroup(placement: .keyboard) {
        Spacer()
        Button("Done") { isTyping = false }
      }
    }
    // The size of a serving can change on its own page.
    .onChange(of: portions) {
      guard let old = unit, !portions.contains(old) else { return }
      let times = grams / old.grams
      unit = portions.first { $0.name == old.name }
      if let unit { grams = times * unit.grams }
    }
    .safeAreaBar(edge: .bottom) {
      if !isTyping {
        Button {
          guard save() else { return }
          dismiss()
          done()
        } label: {
          Label(bite == nil && commit == nil ? "Log" : "Save", systemImage: "checkmark")
            .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
        }.mainButton(.borderedProminent).disabled(
          grams <= 0 || (commit == nil && timeChoice == nil)
        )
        .padding(.horizontal, 20).padding(.bottom, 8)
      }
    }
    #if DEBUG
      .shows("servings") { ServingsPage(food: food) }
      .shows("nutrients") {
        NutrientsPage(name: food.short, bites: [Bite(food, grams, at: at)])
      }
      .shows("nutrient") { NutrientPage(nutrient: .iron, bites: [Bite(food, grams, at: at)]) }
      .shows("correct") { CorrectPage(food: food, bite: bite) { _ in } }
      .shows("picker") { FoodPicker { _ in } }
    #endif
  }
  /// The bite as it is now, since a correction can have changed it.
  private var current: Bite? {
    bite.flatMap { bite in kitchen.diary.bites.first { $0.id == bite.id } }
  }
  private var step: Double { unit == nil ? 10 : 0.5 }
  private var count: Binding<Double> {
    Binding {
      grams / (unit?.grams ?? 1)
    } set: {
      grams = min(5000, max(0, $0 * (unit?.grams ?? 1)))
    }
  }
  private func save() -> Bool {
    if let commit {
      commit(food, grams)
    } else {
      guard
        let time = FoodTime.resolve(
          at, choice: timeChoice, previous: previousTime, previousDate: previousDate, now: .now
        )
      else {
        timeProblem = "That time is no longer available. Choose a time again."
        return false
      }
      if var bite = current {
        (bite.food, bite.grams, bite.at, bite.approximate) = (
          food, grams, time.date, time.approximate
        )
        kitchen.put([bite])
      } else {
        kitchen.log(food, grams, at: time.date, approximate: time.approximate)
      }
    }
    return true
  }
  /// As many servings as before when the new food has the same one, or else what is usual of it.
  private func change(to new: Edible) {
    let same = unit.flatMap { old in
      kitchen.diary.portions(of: new).first { $0.name == old.name }
    }
    if let same, let old = unit {
      grams = grams / old.grams * same.grams
      unit = same
    } else {
      grams = kitchen.diary.grams(of: new)
      unit = kitchen.diary.count(grams, of: new)?.portion
    }
    food = new
  }
  private func choice(_ name: String, _ portion: Edible.Portion?) -> some View {
    Button {
      if let portion { grams = grams / (unit?.grams ?? grams) * portion.grams }
      unit = portion
    } label: {
      HStack {
        Ends {
          Text(name)
        } end: {
          if let portion {
            Text(portion.grams.amount("g")).foregroundStyle(.secondary).monospacedDigit()
          }
        }
        Image(systemName: "checkmark").fontWeight(.semibold).opacity(unit == portion ? 1 : 0)
          .accessibilityHidden(true)
      }
    }.foregroundStyle(.primary).accessibilityAddTraits(unit == portion ? .isSelected : [])
  }
  /// Left out when it is not known, as many labels say nothing about it.
  @ViewBuilder private func figure(_ one: Nutrient) -> some View {
    if let whole = food.more?[one] {
      figure(one.name, whole * grams / 100, whole)
    }
  }
  private func figure(_ name: String, _ now: Double?, _ whole: Double?, _ unit: String = "g")
    -> some View
  {
    GridRow {
      Text(name).frame(maxWidth: .infinity, alignment: .leading)
      Text(now?.amount(unit) ?? "Not known").fontWeight(.medium)
      Text(whole?.amount(unit) ?? "").foregroundStyle(.secondary)
    }.accessibilityElement(children: .combine)
  }
}
extension String {
  fileprivate var capital: String { prefix(1).uppercased() + dropFirst() }
}
#if DEBUG
  extension View {
    /// Opens a page at once, to look at it: `-show servings`.
    func shows(_ name: String, @ViewBuilder _ page: @escaping () -> some View) -> some View {
      modifier(Opened(name: name, page: page))
    }
  }
  private struct Opened<Page: View>: ViewModifier {
    var name: String
    @ViewBuilder var page: () -> Page
    @State private var isOpen = false
    func body(content: Content) -> some View {
      content.navigationDestination(isPresented: $isOpen, destination: page)
        .task {
          try? await Task.sleep(for: .seconds(1))
          isOpen = UserDefaults.standard.string(forKey: "show") == name
        }
    }
  }
#endif
extension Edible.Source {
  fileprivate var name: String {
    switch self {
    case .table: "Matvaretabellen, Norwegian Food Safety Authority"
    case .product: "Open Food Facts, checked by you"
    case .own: "Typed in by you"
    }
  }
}

/// Reads a barcode.
struct Scanner: View {
  /// A build that does not say why it needs the camera may not open it.
  static let isSupported =
    DataScannerViewController.isSupported
    && Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil
  var found: (String) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var isFound = false
  var body: some View {
    ScannerPage(title: "Scan", types: [.barcode(symbologies: Self.codes)], isMarked: true) {
      guard !isFound, let code = $0.lazy.compactMap(\.code).first else { return }
      isFound = true
      UINotificationFeedbackGenerator().notificationOccurred(.success)
      found(code)
    } type: {
      dismiss()
    } bar: {
    }
  }
  static let codes: [VNBarcodeSymbology] = [.ean13, .ean8, .upce]
}
/// Finds a food from what is on the front of a package. Nothing is chosen by hand, and nothing that
/// was read is shown before there is an answer.
struct PackageScanner: View {
  var found: (Package.Match) -> Void
  var type: () -> Void
  var new: (String) -> Void
  /// What the camera sees now. It is not state, since the page does not show it.
  private final class Sight { var items: [RecognizedItem] = [] }
  private enum Phase {
    case empty, looking
    case nothing(String)
  }
  @State private var sight = Sight()
  @State private var phase = Phase.empty
  private let kitchen = Kitchen.shared
  var body: some View {
    ScannerPage(
      title: "Find from package", types: [.text(), .barcode(symbologies: Scanner.codes)],
      isMarked: false
    ) {
      sight.items = $0
    } type: {
      type()
    } bar: {
      VStack(spacing: 12) {
        Text(line).multilineTextAlignment(.center)
        ViewThatFits(in: .horizontal) {
          HStack(spacing: 12) { buttons }
          VStack(spacing: 12) { buttons }
        }.buttonStyle(.bordered).tint(.primary)
      }.padding().frame(maxWidth: .infinity).background(.bar)
    }
    .onChange(of: line) { AccessibilityNotification.Announcement(line).post() }
    .task { await look() }
  }
  private var line: String {
    switch phase {
    case .empty: "Point the camera at the front of the package."
    case .looking: "Searching the foods on this phone."
    case .nothing: "No match yet. Try another side of the package, or add a new food."
    }
  }
  @ViewBuilder private var buttons: some View {
    if case .nothing(let title) = phase { Button("New food") { new(title) } }
    Button("Search by typing", action: type)
  }
  private func look() async {
    let foods = kitchen.foods
    // Both are too slow for the page, which shows the camera meanwhile.
    var package = await Task.detached { Package(foods) }.value
    var seconds = 0.0
    while !Task.isCancelled {
      let items = sight.items
      // One that was looked up before is known without asking anyone.
      if let code = items.lazy.compactMap(\.code).first,
        let food = foods.first(where: { $0.id == "off:" + code })
      {
        return finish(.init(foods: [food], words: food.name))
      }
      let lines = items.compactMap(\.lines).sorted { $0.top < $1.top }.flatMap(\.lines)
      let (next, match) = await Task.detached { [package] in
        var package = package
        let match = package.read(lines)
        return (package, match)
      }.value
      guard !Task.isCancelled else { return }
      package = next
      if let match { return finish(match) }
      if Package.hasText(lines) {
        seconds += 0.25
        if case .empty = phase { phase = .looking }
        if seconds >= 8, case .looking = phase { phase = .nothing(Package.title(lines)) }
      }
      try? await Task.sleep(for: .milliseconds(250))
    }
  }
  private func finish(_ match: Package.Match) {
    UINotificationFeedbackGenerator().notificationOccurred(.success)
    found(match)
  }
}
extension RecognizedItem {
  fileprivate var code: String? {
    if case .barcode(let code) = self { code.payloadStringValue } else { nil }
  }
  /// A block of text can be several lines, which are taken as equally high.
  fileprivate var lines: (top: Double, lines: [Package.Line])? {
    guard case .text(let text) = self else { return nil }
    let all = text.transcript.split(whereSeparator: \.isNewline).map(String.init)
    let (top, bottom) = (text.bounds.topLeft, text.bounds.bottomLeft)
    let height = hypot(bottom.x - top.x, bottom.y - top.y) / Double(max(all.count, 1))
    return (top.y, all.map { Package.Line(text: $0, height: height) })
  }
}
/// The camera with a way out, and what stands in for it when it cannot be used.
private struct ScannerPage<Bar: View>: View {
  var title: String
  var types: Set<DataScannerViewController.RecognizedDataType>
  var isMarked: Bool
  var seen: ([RecognizedItem]) -> Void
  var type: () -> Void
  @ViewBuilder var bar: Bar
  @Environment(\.dismiss) private var dismiss
  @State private var access = CameraAccess.checking
  @State private var failure: String?
  var body: some View {
    NavigationStack {
      Group {
        if access == .available {
          Camera(types: types, isMarked: isMarked, seen: seen) { failure = $0 }
            .accessibilityHidden(true)
            .ignoresSafeArea()
            .safeAreaInset(edge: .bottom) { bar }
        } else {
          NoCamera(access: access, instead: "Search by typing", close: type)
        }
      }
      .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .task { access = await .asked() }
      .alert(
        "Could not scan",
        isPresented: Binding(
          get: { failure != nil }, set: { if !$0 { failure = nil } }
        )
      ) {
        Button("OK") { failure = nil }
      } message: {
        Text(failure ?? "")
      }
    }
  }
}
enum CameraAccess {
  case checking, available, refused, unavailable
  static func asked() async -> Self {
    guard await AVCaptureDevice.requestAccess(for: .video) else { return .refused }
    return DataScannerViewController.isAvailable ? .available : .unavailable
  }
}
/// In place of the camera, with the way on.
struct NoCamera: View {
  var access: CameraAccess, instead: String
  var close: () -> Void
  @Environment(\.openURL) private var open
  var body: some View {
    if access == .checking {
      Text("Checking camera access").foregroundStyle(.secondary)
    } else {
      ContentUnavailableView {
        Label(
          access == .refused ? "The camera is off" : "The camera cannot be used now",
          systemImage: "viewfinder")
      } description: {
        if access == .refused { Text("Turn it on for Stabel in Settings.") }
      } actions: {
        if access == .refused {
          Button("Open Settings") { open(URL(string: UIApplication.openSettingsURLString)!) }
            .mainButton(.borderedProminent)
        }
        Button(instead, action: close).buttonStyle(.bordered).tint(.primary)
      }
    }
  }
}
private struct Camera: UIViewControllerRepresentable {
  var types: Set<DataScannerViewController.RecognizedDataType>
  var isMarked: Bool
  var seen: ([RecognizedItem]) -> Void
  var failed: (String) -> Void
  func makeCoordinator() -> Finder { Finder(seen: seen) }
  func makeUIViewController(context: Context) -> DataScannerViewController {
    let scanner = DataScannerViewController(
      recognizedDataTypes: types, recognizesMultipleItems: !isMarked,
      isHighlightingEnabled: isMarked)
    scanner.delegate = context.coordinator
    do {
      try scanner.startScanning()
    } catch {
      DispatchQueue.main.async {
        failed("\(error.localizedDescription) Try again or search by typing.")
      }
    }
    return scanner
  }
  func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
    context.coordinator.seen = seen
  }
  static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Finder) {
    scanner.stopScanning()
  }
  final class Finder: DataScannerViewControllerDelegate {
    var seen: ([RecognizedItem]) -> Void
    init(seen: @escaping ([RecognizedItem]) -> Void) { self.seen = seen }
    func dataScanner(
      _ scanner: DataScannerViewController, didAdd items: [RecognizedItem],
      allItems: [RecognizedItem]
    ) { seen(allItems) }
    func dataScanner(
      _ scanner: DataScannerViewController, didUpdate items: [RecognizedItem],
      allItems: [RecognizedItem]
    ) { seen(allItems) }
    func dataScanner(
      _ scanner: DataScannerViewController, didRemove items: [RecognizedItem],
      allItems: [RecognizedItem]
    ) { seen(allItems) }
  }
}
