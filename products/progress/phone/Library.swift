import SwiftUI

/// One exercise from the library, merged from every source that has it.
nonisolated struct Exercise: Decodable, Identifiable, Hashable, Sendable {
  struct Origin: Decodable, Hashable, Sendable {
    var source: String
    var id: String
    var licence: String?
    var by: String?
  }
  enum Kind: String, Decodable, CaseIterable, Sendable {
    case strength, power, cardio, stretch, mobility
  }
  var id: String, name: String, also: [String], family: String, kind: Kind
  var main: [String], helps: [String], load: String, needs: [String]
  var move: String?
  var how: [String]?
  var howFrom: Origin?
  var sources: [String]

  static func == (a: Self, b: Self) -> Bool { a.id == b.id }
  func hash(into hasher: inout Hasher) { hasher.combine(id) }

  var equipment: String { Self.equipment(load) }
  static func equipment(_ load: String) -> String {
    switch load {
    case "body": "Bodyweight"
    case "ez-bar": "EZ bar"
    case "smith": "Smith machine"
    case "other": "Special"
    default: load.prefix(1).uppercased() + load.dropFirst().replacing("-", with: " ")
    }
  }
}

/// Variants of one exercise, the best known first.
struct Family: Identifiable, Hashable {
  var id: String { name }
  let name: String, all: [Exercise]
  /// More sources have what more people do.
  var known: Int { all.reduce(0) { $0 + $1.sources.count } }
  var title: String { all.count == 1 ? all[0].name : name }
}

@Observable final class Library {
  static let shared = Library()
  private(set) var all: [Exercise] = []
  private var words: [String: String] = [:]

  func load() async {
    guard all.isEmpty, let url = Bundle.main.url(forResource: "exercises", withExtension: "json")
    else { return }
    let read = await Self.read(url)
    words = Dictionary(
      uniqueKeysWithValues: read.map {
        ($0.id, Self.plain(([$0.name] + $0.also).joined(separator: " | ")))
      })
    all = read
  }
  @concurrent private static func read(_ url: URL) async -> [Exercise] {
    do {
      return try JSONDecoder().decode([Exercise].self, from: Data(contentsOf: url))
    } catch {
      fatalError("exercises.json could not be read: \(error)")
    }
  }
  private static func plain(_ text: String) -> String {
    text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
      .replacing("-", with: " ")
  }
  func families(_ list: [Exercise]) -> [Family] {
    Dictionary(grouping: list, by: \.family).map { name, all in
      Family(
        name: name, all: all.sorted { ($1.sources.count, $0.name) < ($0.sources.count, $1.name) })
    }.sorted { ($1.known, $0.name) < ($0.known, $1.name) }
  }
  func family(of exercise: Exercise) -> Family {
    families(all.filter { $0.family == exercise.family })[0]
  }
  /// Every word has to be there. A name that starts with what was written comes first.
  func find(_ text: String, in list: [Exercise]) -> [Exercise] {
    let whole = Self.plain(text).trimmingCharacters(in: .whitespaces)
    let parts = whole.split(separator: " ")
    func place(_ exercise: Exercise) -> Int {
      let name = Self.plain(exercise.name)
      return name == whole ? 0 : name.hasPrefix(whole) ? 1 : 2
    }
    return list.filter { exercise in
      parts.allSatisfy { words[exercise.id, default: ""].contains($0) }
    }
    .map { (place($0), $0) }
    .sorted { ($0.0, $1.1.sources.count, $0.1.name) < ($1.0, $0.1.sources.count, $1.1.name) }
    .map(\.1)
  }
}

extension Muscle {
  /// The group a muscle is shown as.
  static func group(_ part: String) -> String {
    all.first { $0.parts.contains(part) }?.name ?? (part == "neck" ? "Back" : "Core")
  }
  static func title(_ part: String) -> String {
    switch part {
    case "gluteal": "Glutes"
    case "deltoids": "Shoulders"
    case "quadriceps": "Quads"
    case "hamstring": "Hamstrings"
    case "trapezius": "Traps"
    case "tibialis": "Shins"
    case "forearm": "Forearms"
    default: part.prefix(1).uppercased() + part.dropFirst().replacing("-", with: " ")
    }
  }
}

enum Place: Hashable {
  case library(String?)
  case family(Family)
  case exercise(Exercise)
}

extension View {
  func opensExercises() -> some View {
    navigationDestination(for: Place.self) { place in
      switch place {
      case .library(let muscle): LibraryPage(muscle: muscle)
      case .family(let family): FamilyPage(family: family)
      case .exercise(let exercise): ExercisePage(exercise: exercise)
      }
    }
  }
}

/// Every exercise there is. Variants are one row, and strength is shown until something else is chosen.
struct LibraryPage: View {
  @State var muscle: String?
  @State private var kind = Exercise.Kind.strength
  @State private var load: String?
  @State private var search = UserDefaults.standard.string(forKey: "find") ?? ""
  @State private var sources = UserDefaults.standard.bool(forKey: "sources")
  private var library: Library { .shared }
  private var parts: Set<String>? { Muscle.all.first { $0.name == muscle }?.parts }
  private var shown: [Exercise] {
    library.all.filter { exercise in
      exercise.kind == kind && (load == nil || exercise.load == load)
        && (parts.map { !$0.isDisjoint(with: exercise.main) } ?? true)
    }
  }
  private var loads: [String] {
    Dictionary(grouping: library.all.filter { $0.kind == kind }, by: \.load)
      .sorted { ($1.value.count, $0.key) < ($0.value.count, $1.key) }.map(\.key)
  }
  var body: some View {
    let shown = shown
    List {
      Section {
        HStack(spacing: 0) {
          ForEach(Muscle.all) { one in
            Button {
              withAnimation { muscle = muscle == one.name ? nil : one.name }
            } label: {
              VStack(spacing: 5) {
                Icon(.muscle(one.name), size: 46).padding(3).overlay {
                  if muscle == one.name { Circle().stroke(.primary, lineWidth: 2.5) }
                }
                Text(one.name).font(.sans(12, .caption)).lineLimit(1).minimumScaleFactor(0.7)
                  .foregroundStyle(muscle == one.name ? .primary : .secondary)
              }
            }.buttonStyle(.plain).frame(maxWidth: .infinity)
              .accessibilityAddTraits(muscle == one.name ? .isSelected : [])
          }
        }
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      Section {
        if search.isEmpty {
          ForEach(library.families(shown)) { family in
            NavigationLink(
              value: family.all.count == 1 ? Place.exercise(family.all[0]) : .family(family)
            ) {
              ExerciseRow(
                exercise: family.all.first { $0.move != nil } ?? family.all[0], name: family.title,
                note: family.all.count == 1 ? family.all[0].equipment : nil,
                count: family.all.count == 1 ? nil : family.all.count, muscle: muscle == nil)
            }
          }
        } else {
          ForEach(library.find(search, in: shown)) { exercise in
            NavigationLink(value: Place.exercise(exercise)) {
              ExerciseRow(exercise: exercise, muscle: muscle == nil)
            }
          }
        }
      } header: {
        if load != nil || kind != .strength {
          Text(
            [kind.rawValue.capitalized, load.map(Exercise.equipment)].compactMap(\.self)
              .joined(separator: ", "))
        }
      }
    }
    .overlay {
      if !library.all.isEmpty,
        search.isEmpty ? shown.isEmpty : library.find(search, in: shown).isEmpty
      {
        ContentUnavailableView {
          Label("No exercises", systemImage: "magnifyingglass")
        } actions: {
          Button("Show all") {
            (muscle, load, search) = (nil, nil, "")
          }
        }
      }
    }
    .listSectionSpacing(8)
    .searchable(text: $search, prompt: "Exercises")
    .navigationTitle("Exercises")
    .toolbar {
      Menu("Filter", systemImage: "line.3.horizontal.decrease") {
        Picker("Kind", selection: $kind) {
          ForEach(Exercise.Kind.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
        }
        Picker("Equipment", selection: $load) {
          Text("All equipment").tag(String?.none)
          ForEach(loads, id: \.self) { Text(Exercise.equipment($0)).tag(String?.some($0)) }
        }.pickerStyle(.menu)
        Divider()
        Button("Sources", systemImage: "info.circle") { sources = true }
      }
    }
    .navigationDestination(isPresented: $sources) { Credits() }
    .onChange(of: kind) { load = nil }
    .task { await library.load() }
  }
}

struct ExerciseRow: View {
  var exercise: Exercise
  var name: String?
  var note: String?
  var count: Int?
  /// Off where every row would have the same picture.
  var muscle = true
  var body: some View {
    HStack(spacing: 14) {
      if let move = exercise.move {
        Still(name: move, width: 52)
      } else if muscle {
        Icon(.muscle(Muscle.group(exercise.main[0])), size: 52)
      }
      VStack(alignment: .leading, spacing: 2) {
        Text(name ?? exercise.name).fontWeight(.medium)
        if count == nil {
          Text(note ?? exercise.equipment).font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        }
      }
      Spacer(minLength: 0)
      if let count {
        Text("\(count)").foregroundStyle(.secondary).monospacedDigit()
          .accessibilityLabel("\(count) variants")
      }
    }.accessibilityElement(children: .combine)
  }
}

struct FamilyPage: View {
  var family: Family
  private var loads: [(String, [Exercise])] {
    Dictionary(grouping: family.all, by: \.load)
      .sorted { ($1.value.count, $0.key) < ($0.value.count, $1.key) }.map { ($0.key, $0.value) }
  }
  var body: some View {
    List {
      ForEach(loads, id: \.0) { load, all in
        Section(Exercise.equipment(load)) {
          ForEach(all) { exercise in
            NavigationLink(value: Place.exercise(exercise)) {
              HStack(spacing: 14) {
                if let move = exercise.move {
                  Still(name: move, width: 44)
                } else {
                  Icon(.muscle(Muscle.group(exercise.main[0])), size: 44)
                }
                Text(exercise.name)
              }
            }
          }
        }
      }
    }.navigationTitle(family.name)
  }
}

struct ExercisePage: View {
  var exercise: Exercise
  private static let behind: Set<String> = [
    "upper-back", "trapezius", "lower-back", "gluteal", "hamstring", "calves", "triceps", "neck",
  ]
  var body: some View {
    let family = Library.shared.family(of: exercise)
    List {
      Section {
        stage.frame(height: 330).padding(30).listRowInsets(.horizontal, 0)
          .listRowInsets(.vertical, 0).listRowSeparator(.hidden)
        LazyVGrid(columns: Array(repeating: GridItem(alignment: .top), count: 4), spacing: 16) {
          ForEach(exercise.main, id: \.self) {
            Fact(.muscle(Muscle.group($0)), Muscle.title($0), "Main")
          }
          ForEach(exercise.helps.prefix(3), id: \.self) {
            Fact(.muscle(Muscle.group($0)), Muscle.title($0), "Helps")
          }
        }.listRowSeparator(.hidden)
      }.listRowBackground(Color.clear)
      Section {
        LabeledContent(
          "Equipment",
          value: ([exercise.equipment] + exercise.needs.map(Exercise.equipment)).joined(
            separator: ", "))
        if family.all.count > 1 {
          NavigationLink(value: Place.family(family)) {
            LabeledContent("Variants", value: "\(family.all.count)")
          }
        }
      }
      if let how = exercise.how {
        Section {
          ForEach(Array(how.enumerated()), id: \.offset) { index, step in
            HStack(alignment: .firstTextBaseline, spacing: 14) {
              if how.count > 1 {
                Text("\(index + 1)").font(.sans(17, .body, bold: true)).monospacedDigit()
                  .foregroundStyle(.secondary).frame(minWidth: 18, alignment: .trailing)
              }
              Text(step)
            }
          }
        } header: {
          Head("list.number", "How")
        } footer: {
          if let credit { Text(.init(credit)) }
        }
      }
    }
    .navigationTitle(exercise.name).navigationBarTitleDisplayMode(.inline)
  }
  /// Shoulders are seen from both sides, so what else works decides.
  private var seenFromBehind: Bool {
    let telling = (exercise.main + exercise.helps).first { $0 != "deltoids" }
    return Self.behind.contains(
      exercise.main[0] == "deltoids" ? telling ?? "" : exercise.main[0])
      && !(exercise.main[0] == "deltoids" && telling == "triceps")
  }
  @ViewBuilder private var stage: some View {
    if let name = exercise.move {
      Stage(Move.named(name))
    } else {
      Stage(
        Dictionary(
          exercise.main.map { ($0, Color.go) }
            + exercise.helps.map { ($0, Color.go.mix(with: .gray, by: 0.5)) },
          uniquingKeysWith: { first, _ in first }),
        turn: seenFromBehind ? 2.75 : 0.35)
    }
  }
  private var credit: String? {
    guard let from = exercise.howFrom else { return nil }
    guard from.source == "wger" else {
      return "Shortened from [free-exercise-db](https://github.com/yuhonas/free-exercise-db)."
    }
    return "Shortened from [wger](https://wger.de/en/exercise/\(from.id)/view/)"
      + (from.by.map { " by \($0)" } ?? "") + (from.licence.map { ", \($0)" } ?? "") + "."
  }
}

/// Who made the data. The licences ask for this to be shown.
struct Credits: View {
  var body: some View {
    List {
      Section("Exercises") {
        Link("MoveKit, CC BY 4.0", destination: URL(string: "https://movekit.com")!)
        Link("wger, CC BY-SA", destination: URL(string: "https://wger.de")!)
        Link(
          "free-exercise-db, public domain",
          destination: URL(string: "https://github.com/yuhonas/free-exercise-db")!)
      }
      Section("Body") {
        Link(
          "MakeHuman, CC0",
          destination: URL(string: "https://github.com/makehumancommunity/makehuman")!)
      }
    }.navigationTitle("Sources").navigationBarTitleDisplayMode(.inline)
  }
}
