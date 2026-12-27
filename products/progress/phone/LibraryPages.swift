import SwiftUI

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
  var body: some View {
    let family = Library.shared.family(of: exercise)
    List {
      Section {
        Lift(exercise).stage().frame(height: 330).padding(30).listRowInsets(.horizontal, 0)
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
      if let last = Store.shared.log.history(of: exercise.id).last {
        Section {
          ForEach(Array(last.sets.enumerated()), id: \.offset) { _, set in
            LabeledContent("\(set.kg.formatted()) kg × \(set.reps)", value: "\(set.left) left")
              .monospacedDigit()
          }
        } header: {
          Head(
            "clock.arrow.circlepath", "Last time",
            last.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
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
