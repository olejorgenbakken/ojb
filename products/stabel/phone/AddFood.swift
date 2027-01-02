import SwiftUI

/// What is usually eaten at this hour comes first. Searching and scanning are for the rest.
struct AddFood: View {
  enum Start: Hashable, Identifiable {
    case search, scan
    /// A barcode that was typed in.
    case code(String)
    /// A food with this name that nobody has.
    case new(String)
    var id: Self { self }
  }
  private enum Page: Identifiable {
    case scan
    case amount(Edible, grams: Double? = nil)
    case form(Draft)
    case dish(Dish)
    var id: String {
      switch self {
      case .scan: "scan"
      case .amount(let food, _): food.id
      case .form(let draft): "form" + draft.id
      case .dish(let dish): dish.id.uuidString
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
  @State private var added: Logged?
  /// Barcodes that gave nothing, so that the camera goes on past them.
  @State private var tried: Set<String> = []
  var body: some View {
    ScrollViewReader { content($0) }
  }
  @ViewBuilder private func content(_ list: ScrollViewProxy) -> some View {
    let found = isFromPackage ? package?.foods ?? [] : kitchen.find(search)
    let code = search.filter { !$0.isWhitespace }
    NavigationStack {
      List {
        if drawing == "499A" || drawing == "499B" {
          Section {
            ForEach(Array(kitchen.diary.bites.prefix(3).enumerated()),id:\.offset) { index,bite in
              HStack(spacing:12) {
                Icon(kitchen.mark(bite.food),size:52)
                Text(bite.food.name)
                Spacer()
                if drawing == "499A" {
                  Image(systemName:index < 2 ? "checkmark.circle.fill":"circle").font(.title2)
                } else { Sign("chevron.right") }
              }
            }
          } header: { Head("camera","From the photo") }
          footer: { Text(drawing == "499A" ? "Choose the foods, then enter the amounts." : "Choose a food to enter its amount.") }
          if drawing == "499A" {
            Button {} label: { Text("Enter amounts").frame(maxWidth:.infinity,minHeight:44) }.mainButton(.borderedProminent)
          }
        } else {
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
          if let added, added.isThere {
            Section {
              Told("Logged").id("logged")
            }
          }
          if !isFromPackage, Products.url(code) != nil {
            Button("Look up \(code)", systemImage: "barcode") { Task { await look(up: code) } }
              .disabled(looking)
          } else {
            if !isFromPackage {
              AgainSection(
                at: at, approximate: approximate, search: search, confirms: confirmBeforeLogging,
                done: next)
            }
            if search.isEmpty {
              suggested
            } else {
              Section {
                if isFromPackage {
                  Text("Compare the name and nutrition label with the package.")
                    .foregroundStyle(.secondary)
                  Button("Search all foods") { package = nil }
                }
                if found.isEmpty,
                  !kitchen.diary.dishes.contains(where: {
                    $0.name.localizedStandardContains(search)
                  })
                {
                  Text("No food found on this phone. Change the search or add a new food.")
                    .foregroundStyle(.secondary)
                }
                ForEach(found) { food in
                  row(food, kitchen.diary.grams(of: food)).accessibilityFocused(
                    $focus, equals: food.id)
                }
              }
            }
          }
          Section {
            Button("New food", systemImage: "square.and.pencil") {
              page = .form(.init(id: "own:" + UUID().uuidString, name: code.isNumber ? "" : search))
            }
            Button("New meal", systemImage: "bookmark") { page = .dish(Dish(name: "", bites: [])) }
          }.tint(.primary)
        }
        }
      }
      .task {
        if drawing.hasPrefix("592") {
          await kitchen.whenRead()
          if let orange = kitchen.table.first(where: { $0.id == "06.520" }) { page = .amount(orange,grams:250) }
        }
      }
      .listSectionSpacing(22)
      .searchable(
        text: $search, placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Food or barcode"
      )
      .searchFocused($isTyping)
      .onChange(of: search) { if search.isEmpty { tried = [] } }
      .onChange(of: added?.bites.first?.id) {
        withAnimation { list.scrollTo("logged", anchor: .top) }
      }
      .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        if Scanner.isSupported, !kitchen.isUnread {
          ToolbarItem(placement: .primaryAction) {
            Button("Scan", systemImage: Scanner.symbol) { page = .scan }.tint(.primary)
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
          Scanner(known: tried) {
            scanned($0)
          } type: {
            self.page = nil
            isTyping = true
          }
        case .amount(let food, let grams):
          AmountSheet(food: food, grams: grams, at: at, approximate: approximate, done: next)
        case .dish(let dish):
          DishSheet(dish: dish, at: at, approximate: approximate, done: next)
        case .form(let draft):
          FoodForm(draft: draft) { food in
            kitchen.keep(food)
            self.page = .amount(food)
          }
        }
      }
      .onAppear {
        switch start {
        case .search: break
        case .scan: page = .scan
        case .code(let code): Task { await look(up: code) }
        case .new(let name): page = .form(.init(id: "own:" + UUID().uuidString, name: name))
        }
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
  /// What gives protein now, or any food before something is eaten again.
  @ViewBuilder private var suggested: some View {
    let protein = Shown.nutrients.isOn ? kitchen.protein : []
    if !protein.isEmpty {
      Section {
        ForEach(protein, id: \.food.id) { row($0.food, $0.grams) }
      } header: {
        Head("fish.fill", "Much protein")
      }
    }
    if protein.isEmpty, kitchen.diary.usual(at: at ?? .now).isEmpty {
      Section {
        ForEach(kitchen.likely(6)) { food in row(food, kitchen.diary.grams(of: food)) }
      } header: {
        Head("fork.knife", "Foods")
      }
    }
  }
  private func toggleFavourite(_ food: Edible) {
    if kitchen.diary.favourites.contains(food.id) {
      kitchen.unfavourite(food)
    } else {
      kitchen.favourite(food)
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
      }.tint(kitchen.diary.favourites.contains(food.id) ? .red : .food)
      if food.source != .table, kitchen.diary.foods.contains(where: { $0.id == food.id }) {
        RemoveButton { kitchen.forget(food) }
      }
    }
    .accessibilityAction(
      named: Text(kitchen.diary.favourites.contains(food.id) ? "Remove favourite" : "Favourite")
    ) {
      toggleFavourite(food)
    }
  }
  private func log(_ food: Edible, _ grams: Double) {
    next(Logged(bites: [kitchen.log(food, grams)]))
  }
  /// Back to an empty search, since a meal is often more than one food.
  private func next(_ logged: Logged) {
    (search, package, problem) = ("", nil, nil)
    withAnimation { added = logged }
  }
  /// What is known here already is not looked up again.
  private func look(up code: String) async {
    if let known = kitchen.diary.foods.first(where: { $0.id == "off:" + code }) {
      Haptic.done.play()
      page = .amount(known)
      return
    }
    guard Products.url(code) != nil else {
      problem = "\(code) is not the barcode of a food."
      tried.insert(code)
      return
    }
    (looking, problem) = (true, nil)
    defer { looking = false }
    do {
      let found = try await Products.look(up: code)
      tried.remove(code)
      if found?.food != nil { Haptic.done.play() }
      // Anyone can write there, so the figures are shown before anything is logged.
      page = .form(
        found?.food.map { .init($0) } ?? .init(id: "off:" + code, name: found?.name ?? ""))
      if found == nil { problem = "\(code) is not in Open Food Facts." }
    } catch {
      problem = error.localizedDescription
      // The code stays, with Look up beside it, so it is not scanned again.
      search = code
      tried.insert(code)
    }
  }
  private func scanned(_ found: Scanner.Found) {
    let id = "own:" + UUID().uuidString
    switch found {
    case .code(let code):
      page = nil
      Task { await look(up: code) }
    case .package(let match, _):
      (package, search) = (match, match.words)
      page = nil
      focus = match.foods.first?.id
    case .label(let label):
      var draft = Draft(id: id, name: "")
      draft.fill(label)
      page = .form(draft)
    case .name(let name): page = .form(.init(id: id, name: name))
    }
  }
}
extension Products {
  nonisolated struct Problem: LocalizedError { var errorDescription: String? }
  /// Asks Open Food Facts, and gives nothing when it does not have the barcode.
  @MainActor static func look(up code: String) async throws(Problem) -> (
    name: String, food: Edible?
  )? {
    guard let url = Self.url(code) else { return nil }
    let status: Int
    do {
      var request = URLRequest(url: url)
      // They ask every app to say what it is.
      request.setValue("Stabel/1 (help@stabel.app)", forHTTPHeaderField: "User-Agent")
      let (data, answer) = try await URLSession.shared.data(for: request)
      status = (answer as? HTTPURLResponse)?.statusCode ?? 0
      if status == 200 { return try read(data, code: code, Kitchen.shared.kinds) }
    } catch {
      throw Problem(
        errorDescription: "Open Food Facts could not be reached. \(error.localizedDescription)")
    }
    guard status == 404 else {
      throw Problem(
        errorDescription: "Open Food Facts answered \(status). Try again, or make a new food.")
    }
    return nil
  }
}
extension String {
  var isNumber: Bool { !isEmpty && allSatisfy(\.isNumber) }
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
  var done: (Logged) -> Void = { _ in }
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
  @State private var peel = drawing == "592A" || drawing == "592B"
  private var edible: Double { peel ? grams * 0.78 : grams }
  private var bite: Bite?
  private var done: (Logged) -> Void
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
    done: @escaping (Logged) -> Void = { _ in }, commit: ((Edible, Double) -> Void)? = nil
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
    let nutrients = food.per100 * (edible / 100)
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
        if peel {
          Toggle(isOn:$peel) {
            VStack(alignment:.leading) {
              Text("Weighed with peel")
              if drawing == "592A" { Text("\(edible.amount("g")) without peel").font(.subheadline).foregroundStyle(.secondary) }
            }
          }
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
              Text(edible.amount("g")).fontWeight(.medium)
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
        AllNutrients(name: food.short, bites: [Bite(food, edible, at: at)])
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
        } label: {
          Label(drawing == "592B" ? "Log \(edible.amount("g")) without peel" : (bite == nil && commit == nil ? "Log" : "Save"), systemImage: "checkmark")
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
        let new = kitchen.log(food, grams, at: time.date, approximate: time.approximate)
        done(Logged(bites: [new]))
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
      figure(one.name, whole * edible / 100, whole)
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
  var capital: String { prefix(1).uppercased() + dropFirst() }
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
    case .own: "Added by you"
    }
  }
}
