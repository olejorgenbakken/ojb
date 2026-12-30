import FoundationModels
import SwiftUI

/// The figures of a food, as its label has them.
struct Draft: Identifiable {
  var id: String, name: String
  var kcal: Double?, protein: Double?, carbs: Double?, fat: Double?, fibre: Double?
  var more: [Nutrient: Double] = [:]
  var portion: Double?
  /// What it was before, with all that is not written here.
  var old: Edible?
  /// Where the figures that were scanned come from.
  private var sources: [String] = []
  var note: String? {
    guard !sources.isEmpty else { return nil }
    let weight = (millilitre * 100).rounded().formatted()
    return
      (sources + (isMixed ? ["100 mL is counted as \(weight) g."] : []) + ["Check each value."])
      .joined(separator: " ")
  }
  /// Whether the figures are in 100 ml, as the label has them. They are kept in 100 g.
  var isVolume = false
  /// What the name was found to be.
  private(set) var kind: FoodKind?
  /// What 100 ml of it weighs.
  private var weight: Double?
  /// What was read in the other unit than the page has, and what it was made into. It is made again
  /// when the weight changes, unless it was changed by hand.
  private var converted: [WritableKeyPath<Draft, Double?>: (read: Double, shown: Double)] = [:]
  /// The least that 100 ml of the label can weigh, as nothing holds more than itself.
  private var least = 0.0
  /// Whether figures in 100 ml were made into 100 g on the page.
  private var isMixed: Bool { !isVolume && !converted.isEmpty }
  /// Whether what is saved depends on what 100 ml of it weighs.
  var isWeighed: Bool { isVolume || isMixed }
  /// The serving was typed or cleared, so nothing else is suggested.
  private var isServingChosen = false
  /// The serving, as it is changed by hand.
  var serving: Double? {
    get { portion }
    set {
      // A field also writes what it has already.
      if newValue != portion { (portion, isServingChosen) = (newValue, true) }
    }
  }
  /// A serving that was not given, but is usual for what it is.
  private(set) var guess: (grams: Double, text: String)?
  init(id: String, name: String) { (self.id, self.name) = (id, name) }
  init(_ food: Edible) {
    let one = food.per100
    (id, name, kcal, protein) = (food.id, food.name, one.kcal, one.protein)
    (carbs, fat, fibre) = (one.carbs, one.fat, one.fibre)
    more = food.more ?? [:]
    portion = food.portions.first { $0.name == "portion" }?.grams
    old = food
  }
  /// Nothing until all that is needed is there and can be true.
  var food: Edible? {
    guard let kcal, let protein, let carbs, let fat, !name.isEmpty, (0...900).contains(kcal),
      ([protein, carbs, fat, fibre ?? 0] + more.values).allSatisfy({ $0 >= 0 }), problem == nil
    else { return nil }
    var food = old ?? Edible(id: id, name: name, per100: Nutrients())
    (food.id, food.name) = (id, name)
    func one(_ amount: Double) -> Double {
      isVolume ? (amount / millilitre * 100).rounded() / 100 : amount
    }
    food.per100 = Nutrients(
      kcal: one(kcal), protein: one(protein), carbs: one(carbs), fat: one(fat),
      fibre: fibre.map(one))
    food.more = more.isEmpty ? nil : more.mapValues(one)
    if portion != old?.portions.first(where: { $0.name == "portion" })?.grams {
      food.portions.removeAll { $0.name == "portion" }
      if let portion, portion > 0 {
        food.portions.insert(.init(name: "portion", grams: portion), at: 0)
      }
    }
    // Only a product's source says what it is. For one's own food the name says it.
    if food.source != .product { food.kind = old?.name == name ? old?.kind : nil }
    if food.kind == nil || old?.name != name { food.kind = kind?.id ?? food.kind }
    return food
  }
  /// What a millilitre is counted as in grams. The table rounds, and nothing holds more than itself.
  var millilitre: Double {
    let known = (weight ?? 100) / 100
    let least = isVolume ? Self.least(kcal, protein, carbs, fat) : least
    return min(max(known, least), known * 1.1)
  }
  private static func least(_ kcal: Double?, _ parts: Double?...) -> Double {
    max((kcal ?? 0) / 900, parts.reduce(0) { $0 + ($1 ?? 0) } / 100)
  }
  private func convert(_ amount: Double) -> Double {
    (amount * (isVolume ? millilitre : 1 / millilitre) * 100).rounded() / 100
  }
  /// Fills in what is empty.
  private mutating func fill(
    _ all: [(WritableKeyPath<Draft, Double?>, Double?)], converting: Bool
  ) {
    let new = all.compactMap { path, amount in
      self[keyPath: path] == nil
        ? amount.map { (path, $0, converting ? convert($0) : $0) } : nil
    }
    for (path, read, shown) in new {
      self[keyPath: path] = shown
      converted[path] = converting ? (read, shown) : nil
    }
  }
  /// Another kind weighs something else and has another serving. One that was typed in stays.
  mutating func become(_ new: FoodKind?, in foods: [Edible]) {
    kind = new
    weight = new.flatMap { foods.weight(ofVolume: $0.id) }
    let again = converted.filter { self[keyPath: $0.key] == $0.value.shown }
      .mapValues { ($0.read, convert($0.read)) }
    for (path, one) in again { self[keyPath: path] = one.1 }
    converted = again
    suggest(in: foods)
  }
  /// The energy tells a syrup from a drink, so this is asked again when it is known.
  mutating func suggest(in foods: [Edible]) {
    // One that was there before, or came with a product, is no guess either.
    guard !isServingChosen, portion == nil || portion == guess?.grams else { return }
    guess = kind.flatMap { kind in
      foods.helping(of: kind.id, kcal: kcal).map { one in
        // A can or a small tub is mostly eaten whole.
        if let pack = old?.portions.first(where: { $0.name == "pack" })?.grams,
          pack <= one.grams * 2
        {
          return (pack, "The whole package.")
        }
        return (
          one.grams, "Usual for one \(one.name) of \(kind.names[0]), from the Norwegian food table."
        )
      }
    }
    portion = guess?.grams
  }
  /// What the label says, where nothing stands yet.
  mutating func fill(_ label: FoodLabel) {
    let before = figures
    if isEmpty { (isVolume, converted) = (label.isVolume, [:]) }
    if label.isVolume { least = Self.least(label.kcal, label.protein, label.carbs, label.fat) }
    fill(
      [
        (\.kcal, label.kcal), (\.protein, label.protein), (\.carbs, label.carbs),
        (\.fat, label.fat),
        (\.fibre, label.fibre), (\.more[.saturated], label.saturated),
        (\.more[.sugars], label.sugars), (\.more[.salt], label.salt),
      ], converting: isVolume != label.isVolume)
    tell(
      label.servingGrams.map {
        "Read from the label, and converted from a \($0.formatted()) g serving."
      } ?? "Read from the label.", before)
  }
  /// What a product says, where nothing stands yet.
  mutating func fill(_ food: Edible) {
    let before = figures
    if name.isEmpty { name = food.name }
    // Its picture and what kind it is come along.
    if old == nil { old = food }
    let per100 = food.per100
    let all: [(WritableKeyPath<Draft, Double?>, Double?)] = [
      (\.kcal, per100.kcal), (\.protein, per100.protein), (\.carbs, per100.carbs),
      (\.fat, per100.fat), (\.fibre, per100.fibre),
    ]
    fill(all + (food.more ?? [:]).map { (\.more[$0], $1) }, converting: isVolume)
    if !isServingChosen, portion == nil || portion == guess?.grams,
      let own = food.portions.first(where: { $0.name == "portion" })
    {
      (portion, guess) = (own.grams, nil)
    }
    tell("Filled in from Open Food Facts.", before)
  }
  /// Where figures came from, when some did.
  private mutating func tell(_ source: String, _ before: [Double?]) {
    if figures != before, !sources.contains(source) { sources.append(source) }
  }
  private var figures: [Double?] {
    [kcal, protein, carbs, fat, fibre] + Nutrient.allCases.map { more[$0] }
  }
  private var isEmpty: Bool { figures.allSatisfy { $0 == nil } }
  /// Why the figures can not be true.
  var problem: String? {
    let weight = isVolume ? millilitre : 1
    if kcal ?? 0 > 900.5 * weight
      || (protein ?? 0) + (carbs ?? 0) + (fat ?? 0) > 105 * weight
    {
      return "This is more than 100 g can hold. Check that the energy is in kcal and not kJ."
    }
    if more[.saturated] ?? 0 > (fat ?? 100) + 0.5 { return "Saturated fat is more than all fat." }
    if more[.sugars] ?? 0 > (carbs ?? 100) + 0.5 { return "Sugar is more than all carbohydrate." }
    return nil
  }
  /// What looks wrong and can still be true, so it is said without stopping anything.
  var doubt: String? {
    guard let kcal, let protein, let carbs, let fat,
      let odd = Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat, fibre: fibre)
        .odd(alcohol: more[.alcohol] ?? 0)
    else { return nil }
    return "Protein, carbs and fat give about \(Int(odd.kcal.rounded())) kcal. "
      + (odd.isKJ ? "The energy looks to be in kJ." : "Compare the figures with the label.")
  }
}

/// The figures on the label, for a product that was scanned or a food that is not in the table.
struct FoodForm: View {
  @State var draft: Draft
  @State private var scanning = false
  @State private var looking = false
  /// What the name is, is still being found.
  @State private var isFinding = false
  @State private var problem: String?
  /// Barcodes that were looked up from here.
  @State private var codes: Set<String> = []
  /// One that could not be looked up, such as without a network.
  @State private var missed: String?
  var save: (Edible) -> Void
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      Form {
        if Scanner.isSupported {
          Section {
            Button("Scan package", systemImage: Scanner.symbol) { scanning = true }
              .disabled(looking)
            if looking { ProgressView("Looking it up").frame(maxWidth: .infinity) }
            if let problem { Label(problem, systemImage: "exclamationmark.triangle.fill") }
            if let missed {
              Button("Look up \(missed) again", systemImage: "arrow.clockwise") {
                Task { await look(up: missed) }
              }.disabled(looking)
            }
          } footer: {
            if let note = draft.note { Text(note).foregroundStyle(.secondary) }
          }
        }
        FoodFields(draft: $draft, hasServing: true)
      }
      .task(id: draft.name) { await findKind() }
      .onChange(of: draft.kcal) { draft.suggest(in: Kitchen.shared.foods) }
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle(draft.id.hasPrefix("off:") ? "Check the label" : "New food")
      .navigationBarTitleDisplayMode(.inline)
      .sheet(isPresented: $scanning) {
        Scanner(
          isFilling: true, isNamed: !draft.name.isEmpty,
          known: codes.union([String(draft.id.trimmingPrefix("off:"))])
        ) {
          scanning = false
          fill($0)
        } type: {
          scanning = false
        }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Use") { if let food = draft.food { save(food) } }.disabled(
            draft.food == nil || draft.isWeighed && isFinding)
        }
      }
    }
  }
  /// The list knows most names, and the word meanings some. The model on the phone takes the rest, and
  /// it only says what a food is, never how much.
  private func findKind() async {
    let kitchen = Kitchen.shared
    let name = draft.name
    let known = (name == draft.old?.name ? draft.old?.kind : nil) ?? kitchen.kinds.kind(named: name)
    draft.become(known.flatMap { kitchen.kinds[$0] }, in: kitchen.foods)
    isFinding = known == nil && name.count > 2
    guard isFinding else { return }
    // It waits for the last letter.
    try? await Task.sleep(for: .milliseconds(600))
    guard !Task.isCancelled else { return }
    var kind = kitchen.kinds.kind(meaning: name).flatMap { kitchen.kinds[$0] }
    if kind == nil { kind = await kitchen.kinds.guess(name) }
    guard !Task.isCancelled else { return }
    if let kind { draft.become(kind, in: kitchen.foods) }
    isFinding = false
  }
  /// Only what is empty is filled in.
  private func fill(_ found: Scanner.Found) {
    problem = nil
    switch found {
    case .code(let code): Task { await look(up: code) }
    case .label(let label): draft.fill(label)
    // The figures of a food that is much like it would stand in the way of its own label.
    case .package(_, let title): if draft.name.isEmpty { draft.name = title }
    case .name(let title): if draft.name.isEmpty { draft.name = title }
    }
  }
  private func look(up code: String) async {
    (problem, missed) = (nil, nil)
    codes.insert(code)
    guard draft.id.hasPrefix("own:") else {
      problem = "This food has another barcode. Close it to scan a new food."
      return
    }
    if let kept = Kitchen.shared.diary.foods.first(where: { $0.id == "off:" + code }) {
      problem = "\(kept.name) is saved with this barcode already."
      return
    }
    looking = true
    defer { looking = false }
    do {
      let found = try await Products.look(up: code)
      // It is found by its barcode the next time.
      draft.id = "off:" + code
      if let food = found?.food {
        Haptic.done.play()
        // What it weighs has to be known before figures are converted.
        if let kind = food.kind.flatMap({ Kitchen.shared.kinds[$0] }) {
          draft.become(kind, in: Kitchen.shared.foods)
        }
        draft.fill(food)
      } else {
        if draft.name.isEmpty { draft.name = found?.name ?? "" }
        problem = "\(code) has no values in Open Food Facts. Scan the nutrition label."
      }
    } catch {
      (problem, missed) = (error.localizedDescription, code)
    }
  }
}

/// New figures for a food that is known. One from the table becomes one's own, as the table is
/// made anew each year.
struct CorrectPage: View {
  @State private var draft: Draft
  @State private var earlier = true
  private var old: Edible, times: Int
  private var save: (Edible) -> Void
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  /// `bite` is changed whatever is chosen for the others.
  init(food: Edible, bite: Bite?, save: @escaping (Edible) -> Void) {
    var draft = Draft(food)
    if food.source == .table { draft.id = "own:" + UUID().uuidString }
    _draft = State(initialValue: draft)
    old = food
    times = Kitchen.shared.diary.bites.count {
      $0.food.id == food.id && !$0.isGone && $0.id != bite?.id
    }
    self.save = save
  }
  var body: some View {
    Form {
      FoodFields(draft: $draft)
      if times > 0 {
        Section {
          Toggle("Change earlier meals too", isOn: $earlier)
        } footer: {
          Text("Eaten \(times) \(times == 1 ? "other time" : "other times").").foregroundStyle(
            .secondary)
        }
      }
    }
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle("Correct the figures").navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .confirmationAction) {
        Button("Save") {
          guard let food = draft.food else { return }
          kitchen.correct(old, food, earlier: earlier)
          save(food)
          dismiss()
        }.disabled(draft.food == nil)
      }
    }
  }
}

private struct FoodFields: View {
  @Binding var draft: Draft
  var hasServing = false
  private static let label: [Nutrient] = [.saturated, .sugars, .salt]
  var body: some View {
    let isProduct = draft.old?.source == .product
    Section {
      if let picture = draft.old?.picture {
        Icon(.pack(picture), size: 96).frame(maxWidth: .infinity)
          .listRowBackground(Color.clear).listRowSeparator(.hidden)
      }
      TextField("Name", text: $draft.name)
    }
    // It may be a guess, so it is seen before "Use" is pressed.
    if hasServing {
      Section {
        Figure("One serving", "g", $draft.serving)
      } footer: {
        if let guess = draft.guess, guess.grams == draft.portion {
          Text(guess.text).foregroundStyle(.secondary)
        }
      }
    }
    Section {
      Figure("Energy", "kcal", $draft.kcal)
      Figure("Fat", "g", $draft.fat)
      figure(.saturated)
      Figure("Carbohydrate", "g", $draft.carbs)
      figure(.sugars)
      Figure("Fibre, if it says", "g", $draft.fibre)
      Figure("Protein", "g", $draft.protein)
      figure(.salt)
      DisclosureGroup("Vitamins, minerals and more") {
        ForEach(Nutrient.allCases.filter { !Self.label.contains($0) }, id: \.self) { figure($0) }
      }
    } header: {
      Text(draft.isVolume ? "In 100 mL" : "In 100 g").foregroundStyle(.secondary)
    } footer: {
      VStack(alignment: .leading, spacing: 8) {
        if draft.isVolume {
          let food = draft.kind.map { " of " + $0.names[0] } ?? ""
          let grams = (draft.millilitre * 100).rounded().formatted()
          Text("100 mL\(food) is counted as \(grams) g.").foregroundStyle(.secondary)
        }
        if let problem = draft.problem {
          Text(problem).foregroundStyle(.secondary)
        } else if let doubt = draft.doubt {
          Label(doubt, systemImage: "exclamationmark.triangle").foregroundStyle(.secondary)
        } else if isProduct {
          let product = "https://world.openfoodfacts.org/product/\(draft.id.dropFirst(4))"
          Text(
            .init(
              "From [Open Food Facts](\(product)), where anyone can write, under the [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/). The picture is under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). Compare it with the label."
            )
          ).foregroundStyle(.secondary)
        }
      }
    }
  }
  private func figure(_ one: Nutrient) -> some View {
    Figure(one.name, one.unit, $draft.more[one])
  }
}

nonisolated extension FoodKinds {
  /// What Apple's model on the phone takes a name for, when no list knows it, as with a brand. It can
  /// only choose from the kinds here. Nothing leaves the phone.
  func guess(_ name: String) async -> FoodKind? {
    let choices = all.map(\.id) + ["unknown"]
    guard SystemLanguageModel.default.isAvailable,
      let schema = try? GenerationSchema(
        root: DynamicGenerationSchema(name: "Kind", description: nil, anyOf: choices),
        dependencies: [])
    else { return nil }
    let session = LanguageModelSession(
      instructions:
        "Say what kind of food or drink a product is, from its name. The name is often Norwegian. Say unknown when it is not clear."
    )
    guard
      let answer = try? await session.respond(
        to: name, schema: schema, options: GenerationOptions(temperature: 0)),
      let id = try? answer.content.value(String.self)
    else { return nil }
    return self[id]
  }
}

/// One figure and its unit. An empty one is not known.
private struct Figure: View {
  var name: String, unit: String
  @Binding var value: Double?
  init(_ name: String, _ unit: String, _ value: Binding<Double?>) {
    (self.name, self.unit, _value) = (name, unit, value)
  }
  var body: some View {
    LabeledContent(name) {
      HStack(spacing: 4) {
        TextField(unit, value: $value, format: .number).keyboardType(.decimalPad)
          .multilineTextAlignment(.trailing).monospacedDigit().accessibilityLabel(name)
        if value != nil { Text(unit) }
      }
    }.labeledContentStyle(GreyValue())
  }
}

/// The sizes one serving of a food can have. They are used the next time too.
struct ServingsPage: View {
  private struct Row: Identifiable {
    var id = UUID(), name = "", grams: Double?
  }
  var food: Edible
  @State private var rows: [Row]
  @FocusState private var focus: UUID?
  private let kitchen = Kitchen.shared
  init(food: Edible) {
    self.food = food
    _rows = State(
      initialValue: Kitchen.shared.diary.portions(of: food).map {
        Row(name: $0.name, grams: $0.grams)
      })
  }
  var body: some View {
    List {
      Section {
        ForEach($rows) { $row in
          HStack {
            TextField("Name", text: $row.name).focused($focus, equals: row.id)
            TextField("Weight", value: $row.grams, format: .number).keyboardType(.decimalPad)
              .multilineTextAlignment(.trailing).monospacedDigit().frame(maxWidth: 100)
            Text("g").foregroundStyle(.secondary)
          }.alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
            .swipeActions { [id = row.id] in RemoveButton { rows.removeAll { $0.id == id } } }
        }
        Button("Add serving", systemImage: "plus") {
          let row = Row()
          rows.append(row)
          focus = row.id
        }.tint(.primary)
      } footer: {
        Text("The weight of one, such as a slice, a glass or your own bowl.").foregroundStyle(
          .secondary)
      }
      if portions != food.portions, !food.portions.isEmpty {
        Button("Use the ones it came with", systemImage: "arrow.uturn.backward") {
          rows = food.portions.map { Row(name: $0.name, grams: $0.grams) }
        }.tint(.primary)
      }
    }
    .navigationTitle("Servings").navigationBarTitleDisplayMode(.inline)
    .toolbar { EditButton().tint(.primary) }
    .onDisappear { kitchen.set(portions, for: food) }
  }
  private var portions: [Edible.Portion] {
    rows.compactMap { row in
      let name = row.name.trimmingCharacters(in: .whitespaces)
      guard !name.isEmpty, let grams = row.grams, grams > 0 else { return nil }
      return .init(name: name, grams: grams)
    }
  }
}

/// Finds one food, for a meal or in the place of another.
struct FoodPicker: View {
  var pick: (Edible) -> Void
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  @State private var search = ""
  @State private var draft: Draft?
  var body: some View {
    let found = search.isEmpty ? kitchen.likely(12) : kitchen.find(search)
    List {
      if found.isEmpty {
        if !search.isEmpty { Text("No food called \(search).").foregroundStyle(.secondary) }
        Button("New food", systemImage: "square.and.pencil") {
          draft = Draft(id: "own:" + UUID().uuidString, name: search)
        }.tint(.primary)
      }
      ForEach(found) { food in
        Button {
          pick(food)
          dismiss()
        } label: {
          FoodRow(food: food, grams: kitchen.diary.grams(of: food))
        }.foregroundStyle(.primary)
      }
    }
    .searchable(
      text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Food"
    )
    .navigationTitle("Choose food").navigationBarTitleDisplayMode(.inline)
    .sheet(item: $draft) { new in
      FoodForm(draft: new) { food in
        kitchen.keep(food)
        draft = nil
        pick(food)
        dismiss()
      }
    }
  }
}
