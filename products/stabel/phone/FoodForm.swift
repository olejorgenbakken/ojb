import AVFoundation
import SwiftUI
import Vision
import VisionKit

/// The figures of a food, as its label has them.
struct Draft: Identifiable {
  var id: String, name: String
  var kcal: Double?, protein: Double?, carbs: Double?, fat: Double?, fibre: Double?
  var more: [Nutrient: Double] = [:]
  var portion: Double?
  /// What it was before, with all that is not written here.
  var old: Edible?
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
  var save: (Edible) -> Void
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      Form {
        if Scanner.isSupported {
          Section {
            Button("Read nutrition label", systemImage: "viewfinder") { scanning = true }
          }
        }
        FoodFields(draft: $draft)
        Section { Figure("One serving", "g", $draft.portion) }
      }
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle(draft.id.hasPrefix("off:") ? "Check the label" : "New food")
      .navigationBarTitleDisplayMode(.inline)
      .sheet(isPresented: $scanning) {
        FoodLabelCamera { label in
          if draft.kcal == nil { draft.kcal = label.kcal }
          if draft.fat == nil { draft.fat = label.fat }
          if draft.carbs == nil { draft.carbs = label.carbs }
          if draft.fibre == nil { draft.fibre = label.fibre }
          if draft.protein == nil { draft.protein = label.protein }
          if draft.more[.saturated] == nil { draft.more[.saturated] = label.saturated }
          if draft.more[.sugars] == nil { draft.more[.sugars] = label.sugars }
          if draft.more[.salt] == nil { draft.more[.salt] = label.salt }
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
}

private struct FoodLabelCamera: View {
  var use: (FoodLabel) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var scanner = DataScannerViewController(recognizedDataTypes: [.text()])
  @State private var label: FoodLabel?
  @State private var failure: String?
  @State private var reading = false
  @State private var access = CameraAccess.checking

  var body: some View {
    NavigationStack {
      Group {
        if let label {
          List {
            Section {
              figure("Energy", label.kcal, "kcal")
              figure("Fat", label.fat, "g")
              figure("Saturated fat", label.saturated, "g")
              figure("Carbohydrate", label.carbs, "g")
              figure("Sugars", label.sugars, "g")
              figure("Fibre", label.fibre, "g")
              figure("Protein", label.protein, "g")
              figure("Salt", label.salt, "g")
            } header: {
              if let grams = label.servingGrams {
                Text("Per 100 g, converted from a \(grams.formatted()) g serving")
                  .foregroundStyle(.secondary)
              } else {
                Text("Per 100 g").foregroundStyle(.secondary)
              }
            } footer: {
              Text("Compare each value with the label. Existing values will not be replaced.")
                .foregroundStyle(.secondary)
            }
            Button("Add to empty fields") {
              use(label)
              dismiss()
            }
          }
        } else if access == .available {
          ZStack(alignment: .bottom) {
            LabelCameraView(scanner: scanner) { failure = $0 }
              .ignoresSafeArea(edges: .bottom)
            Button("Read label") {
              reading = true
              Task { await read() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(reading)
            .padding()
          }
        } else {
          NoCamera(access: access, instead: "Enter the values") { dismiss() }
        }
      }
      .navigationTitle("Nutrition label").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
        if label != nil {
          ToolbarItem(placement: .primaryAction) { Button("Scan again") { label = nil } }
        }
      }
      .alert("Could not read the label", isPresented: Binding(
        get: { failure != nil }, set: { if !$0 { failure = nil } }
      )) {
        Button("OK") { failure = nil }
      } message: { Text(failure ?? "") }
      .task {
        access = await .asked()
      }
      .onDisappear { scanner.stopScanning() }
    }
  }
  @ViewBuilder private func figure(_ name: String, _ amount: Double?, _ unit: String) -> some View {
    LabeledContent(name) {
      if let amount {
        Text("\(amount.formatted()) \(unit)")
      } else {
        Text("Not read").foregroundStyle(.secondary)
      }
    }.labeledContentStyle(GreyValue())
  }
  private func read() async {
    defer { reading = false }
    do {
      let photo = try await scanner.capturePhoto()
      guard let image = photo.cgImage else {
        failure = "The camera did not return an image. Try again."
        return
      }
      let orientation: CGImagePropertyOrientation
      switch photo.imageOrientation {
      case .up: orientation = .up
      case .down: orientation = .down
      case .left: orientation = .left
      case .right: orientation = .right
      case .upMirrored: orientation = .upMirrored
      case .downMirrored: orientation = .downMirrored
      case .leftMirrored: orientation = .leftMirrored
      case .rightMirrored: orientation = .rightMirrored
      @unknown default:
        failure = "The camera returned an unknown image orientation. Try again."
        return
      }
      let observations = try await RecognizeDocumentsRequest().perform(
        on: image, orientation: orientation)
      let labels = observations.flatMap { observation in
        observation.document.tables.compactMap { table -> FoodLabel? in
          let rows = (0..<table.rows.count).map { row in
            (0..<table.columns.count).map { column in
              guard let cell = table.cell(row: row, col: column),
                cell.rowRange.count == 1, cell.columnRange.count == 1
              else { return "" }
              return cell.content.text.transcript
            }
          }
          let merged = table.rows.flatMap { row in
            row.filter { $0.rowRange.count > 1 || $0.columnRange.count > 1 }
              .map(\.content.text.transcript)
          }
          return FoodLabel.read(rows, merged: merged, around: [observation.document.text.transcript])
        }
      }
      guard labels.count == 1, let found = labels.first else {
        failure = "No single table with a clear 100 g or weighed serving column was found. Values per 100 ml need density before they can be entered per 100 g. Try again or enter the values."
        return
      }
      guard [found.kcal, found.fat, found.saturated, found.carbs, found.sugars, found.fibre,
        found.protein, found.salt].contains(where: { $0 != nil })
      else {
        failure = "No values could be read from the table. Try again or enter the values."
        return
      }
      scanner.stopScanning()
      label = found
    } catch {
      failure = "\(error.localizedDescription) Try again or enter the values."
    }
  }
}

private struct LabelCameraView: UIViewControllerRepresentable {
  var scanner: DataScannerViewController
  var failed: (String) -> Void
  func makeUIViewController(context: Context) -> DataScannerViewController {
    do {
      try scanner.startScanning()
    } catch {
      DispatchQueue.main.async { failed("\(error.localizedDescription) Try again or enter the values.") }
    }
    return scanner
  }
  func updateUIViewController(_ controller: DataScannerViewController, context: Context) {}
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
