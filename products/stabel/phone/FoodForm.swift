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
  var note: String?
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
    food.per100 = Nutrients(kcal: kcal, protein: protein, carbs: carbs, fat: fat, fibre: fibre)
    food.more = more.isEmpty ? nil : more
    if portion != old?.portions.first(where: { $0.name == "portion" })?.grams {
      food.portions.removeAll { $0.name == "portion" }
      if let portion, portion > 0 {
        food.portions.insert(.init(name: "portion", grams: portion), at: 0)
      }
    }
    // Only a product's source says what it is. For one's own food the name says it.
    if food.source != .product { food.kind = nil }
    return food
  }
  /// What the label says, where nothing stands yet.
  mutating func fill(_ label: FoodLabel) {
    (kcal, protein) = (kcal ?? label.kcal, protein ?? label.protein)
    (carbs, fat, fibre) = (carbs ?? label.carbs, fat ?? label.fat, fibre ?? label.fibre)
    let read: [(Nutrient, Double?)] = [
      (.saturated, label.saturated), (.sugars, label.sugars), (.salt, label.salt),
    ]
    for (one, amount) in read where more[one] == nil { more[one] = amount }
    note =
      label.servingGrams.map {
        "Read from the label, and converted from a \($0.formatted()) g serving. Compare each value with it."
      }
      ?? (label.isVolume
        ? "Read per 100 mL, and 1 mL is counted as 1 g. Compare each value with the label."
        : "Read from the label. Compare each value with it.")
  }
  /// What a known food says, where nothing stands yet.
  mutating func fill(_ food: Edible) {
    let one = food.per100
    if name.isEmpty { name = food.name }
    // Its picture and what kind it is come along.
    if old == nil, food.source == .product { old = food }
    (kcal, protein) = (kcal ?? one.kcal, protein ?? one.protein)
    (carbs, fat, fibre) = (carbs ?? one.carbs, fat ?? one.fat, fibre ?? one.fibre)
    more.merge(food.more ?? [:]) { mine, _ in mine }
    portion = portion ?? food.portions.first { $0.name == "portion" }?.grams
    let source =
      switch food.source {
      case .table: "the Norwegian food table"
      case .product: "Open Food Facts"
      case .own: "\(food.name) on this phone"
      }
    note = "Filled in from \(source). Compare each value with the label."
  }
  /// Why the figures can not be true.
  var problem: String? {
    if kcal ?? 0 > 900 || (protein ?? 0) + (carbs ?? 0) + (fat ?? 0) > 105 {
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
  @State private var problem: String?
  /// Barcodes that were looked up from here.
  @State private var codes: Set<String> = []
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
          } footer: {
            if let note = draft.note { Text(note).foregroundStyle(.secondary) }
          }
        }
        FoodFields(draft: $draft)
        Section { Figure("One serving", "g", $draft.portion) }
      }
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle(draft.id.hasPrefix("off:") ? "Check the label" : "New food")
      .navigationBarTitleDisplayMode(.inline)
      .sheet(isPresented: $scanning) {
        Scanner(isFilling: true, known: codes.union([String(draft.id.trimmingPrefix("off:"))])) {
          scanning = false
          fill($0)
        } type: {
          scanning = false
        }
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Use") { if let food = draft.food { save(food) } }.disabled(draft.food == nil)
        }
      }
    }
  }
  /// Only what is empty is filled in.
  private func fill(_ found: Scanner.Found) {
    problem = nil
    switch found {
    case .code(let code): Task { await look(up: code) }
    case .label(let label): draft.fill(label)
    case .package(let match, let title):
      // One of several is not a certain answer, so only the name is used.
      if match.foods.count == 1 {
        draft.fill(match.foods[0])
      } else if draft.name.isEmpty {
        draft.name = title
      }
    case .name(let title): if draft.name.isEmpty { draft.name = title }
    }
  }
  private func look(up code: String) async {
    codes.insert(code)
    looking = true
    defer { looking = false }
    do {
      let kept = Kitchen.shared.diary.foods.first { $0.id == "off:" + code }
      var (name, food) = (kept?.name ?? "", kept)
      if kept == nil, let found = try await Products.look(up: code) {
        (name, food) = (found.name, found.food)
      }
      // It is found by its barcode the next time.
      if draft.id.hasPrefix("own:") { draft.id = "off:" + code }
      if let food {
        Haptic.done.play()
        draft.fill(food)
      } else {
        if draft.name.isEmpty { draft.name = name }
        problem = "\(code) has no values in Open Food Facts. Scan the nutrition label."
      }
    } catch {
      codes.remove(code)
      problem = error.localizedDescription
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
  private static let label: [Nutrient] = [.saturated, .sugars, .salt]
  var body: some View {
    let isProduct = draft.id.hasPrefix("off:")
    Section {
      if let picture = draft.old?.picture {
        Icon(.pack(picture), size: 96).frame(maxWidth: .infinity)
          .listRowBackground(Color.clear).listRowSeparator(.hidden)
      }
      TextField("Name", text: $draft.name)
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
      Text("In 100 g").foregroundStyle(.secondary)
    } footer: {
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
  private func figure(_ one: Nutrient) -> some View {
    Figure(one.name, one.unit, $draft.more[one])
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
