import SwiftUI

enum Place: Hashable {
  case library(String?)
  case family(Family)
  case exercise(Exercise)
  case weight, sessions, sleep, cardio, week
  case day(Date)
  case session(UUID)
  case plate(Serving)
}

extension View {
  func opensPlaces() -> some View {
    navigationDestination(for: Place.self) { place in
      switch place {
      case .weight: WeightPage()
      case .sessions: SessionsPage()
      case .sleep: SleepPage()
      case .cardio: CardioPage()
      case .week: WeekPage()
      case .day(let day): DayPage(day: day)
      case .session(let id): SessionPage(id: id)
      case .plate(let plate): PlatePage(plate)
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
  @State private var filter:Filter = {
    var filter = Filter()
    if drawing.hasPrefix("162") { filter.load = "barbell" }
    return filter
  }()
  @State private var filtering = UserDefaults.standard.bool(forKey: "filter")
  @State private var search = UserDefaults.standard.string(forKey: "find") ?? ""
  @State private var sources = UserDefaults.standard.bool(forKey: "sources")
  private var library: Library { .shared }
  private var near: [Exercise] {
    guard let parts = Muscle.all.first(where: { $0.name == muscle })?.parts else {
      return library.all
    }
    return library.all.filter { !parts.isDisjoint(with: $0.main) }
  }
  var body: some View {
    let shown = near.filter(filter.fits)
    List {
      Section {
        MuscleGrid {
          ForEach(Muscle.all) { one in
            Choice(.muscle(one.name), one.name, isOn: muscle == one.name) {
              muscle = muscle == one.name ? nil : one.name
            }
          }
        }
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
      if !filter.isEmpty {
        Section {
          HStack {
            Text(filter.words)
            Spacer()
            Button("Clear filter", systemImage: "xmark") { withAnimation { filter = Filter() } }
              .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
              .frame(minWidth: 44, minHeight: 32)
          }
        }
      }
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
      }
    }
    .overlay {
      if !library.all.isEmpty,
        search.isEmpty ? shown.isEmpty : library.find(search, in: shown).isEmpty
      {
        ContentUnavailableView {
          Label("No exercises", systemImage: "magnifyingglass")
        } actions: {
          if drawing == "162A" { Button("Clear search") { search = "" }.buttonStyle(.borderedProminent).tint(.brand).foregroundStyle(.black) }
          Button("Show all") {
            (muscle, filter, search) = (nil, Filter(), "")
          }
          if drawing == "162B" { Button("Clear search") { search = "" }.tint(.secondary) }
        }
      }
    }
    .listSectionSpacing(8)
    .searchable(text: $search, prompt: "Exercises")
    .navigationTitle("Exercises")
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button("Filter", systemImage: "line.3.horizontal.decrease") { filtering = true }
          .tint(filter.isEmpty ? .primary : .brandText)
      }
      ToolbarItem(placement: .primaryAction) {
        Button("Sources", systemImage: "info.circle") { sources = true }.tint(.primary)
      }
    }
    .sheet(isPresented: $filtering) { FilterSheet(filter: $filter, near: near) }
    .navigationDestination(isPresented: $sources) { Credits() }
    .task { await library.load() }
  }
}

struct ExerciseRow: View {
  var exercise: Exercise
  var name: String?
  var note: String?
  var count: Int?
  /// Why it is suggested, in place of what it is done with.
  var why: Match.Why?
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
        if let why {
          Label(why.text, systemImage: why.symbol).labelIconToTitleSpacing(5)
            .font(.sans(15, .subheadline)).foregroundStyle(.secondary)
        } else if count == nil {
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
        Section {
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
        } header: {
          Text(Exercise.equipment(load)).foregroundStyle(.secondary)
        }
      }
    }.navigationTitle(family.name)
  }
}

struct ExercisePage: View {
  var exercise: Exercise
  @State private var others: [Match] = []
  @State private var page = CGSize(width: 400, height: 800)
  @Environment(\.dynamicTypeSize) private var textSize
  var body: some View {
    let family = Library.shared.family(of: exercise)
    List {
      if drawing == "631B" {
        Section { Button("Show figure",systemImage:"figure.strengthtraining.traditional") {}.tint(.primary) }
      } else if Lift(exercise).hasStage {
        Section {
          Lift(exercise).stage()
            .fills(CGRect(x: 24, y: 120, width: page.width - 48, height: page.height * 0.8 - 200))
            .frame(width: page.width, height: page.height * 0.8)
            .mask {
              LinearGradient(
                stops: [.init(color: .black, location: 0.85), .init(color: .clear, location: 1)],
                startPoint: .top, endPoint: .bottom)
            }
            .frame(maxWidth: .infinity).listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear).listRowSeparator(.hidden)
        }.listSectionMargins(.all, 0)
      }
      Section {
        let columns = textSize.isAccessibilitySize ? 2 : 4
        LazyVGrid(
          columns: Array(repeating: GridItem(alignment: .top), count: columns), spacing: 16
        ) {
          ForEach(exercise.main, id: \.self) {
            Fact(.muscle(Muscle.group($0)), Muscle.title($0), "Main")
          }
          ForEach(exercise.helps.prefix(3), id: \.self) {
            Fact(.muscle(Muscle.group($0)), Muscle.title($0), "Helps")
          }
        }.listRowSeparator(.hidden)
      }.listRowBackground(Color.clear)
      Group {
        Section {
          LabeledContent(
            "Equipment",
            // A machine is among what it needs, by its own name.
            value: ((exercise.load == "machine" ? [] : [exercise.equipment])
              + exercise.needs.map(Exercise.equipment)).joined(separator: ", "))
          if let movement = exercise.movement {
            LabeledContent("Movement", value: Exercise.movement(movement))
          }
          if let level = exercise.level {
            LabeledContent("Level", value: level.rawValue.capitalized)
          }
          if let back = exercise.back {
            LabeledContent("Load on the back", value: ["Low", "Some", "High"][back])
          }
          if family.all.count > 1 {
            NavigationLink(value: Place.family(family)) {
              LabeledContent("Variants", value: "\(family.all.count)")
            }
          }
        }
        if let last = Store.shared.log.history(of: exercise.id).last {
          Section {
            ForEach(Array(last.sets.enumerated()), id: \.offset) { _, set in
              LabeledContent(
                Lift(exercise, last.way).text(kg: set.kg, reps: set.reps),
                value: Lift(exercise, last.way).isHard ? set.leftText : ""
              )
              .monospacedDigit()
            }
          } header: {
            Head(
              "clock.arrow.circlepath", "Last time",
              last.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
          }
        }
        if !others.isEmpty {
          Section {
            ForEach(others, id: \.exercise.id) { match in
              NavigationLink(value: Place.exercise(match.exercise)) {
                ExerciseRow(exercise: match.exercise, why: match.why.first)
              }
            }
          } header: {
            Head("arrow.left.arrow.right", "Instead")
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
            if let credit { Text(.init(credit)).foregroundStyle(.secondary) }
          }
        }
      }.listRowBackground(Color.lit).labeledContentStyle(GreyValue())
    }
    .onScene().scrollContentBackground(.hidden).background { SceneColour().ignoresSafeArea() }
    .contentMargins(.top, 0).ignoresSafeArea(edges: Lift(exercise).hasStage ? .top : [])
    .scrollEdgeEffectStyle(.soft, for: .top)
    .onGeometryChange(for: CGSize.self) {
      $0.size
    } action: {
      page = $0
    }
    .navigationTitle(exercise.name).navigationBarTitleDisplayMode(.inline)
    .toolbar {
      if let story = Story(strength: exercise, in: Store.shared.log) {
        ToolbarItem(placement: .primaryAction) {
          ShareButton(title: "Share progress", stories: [story])
        }
      }
    }
    .task {
      let found = Swap.others(for: exercise, in: Library.shared.all, at: Store.shared.log.spot)
      others = Array(found.prefix(3))
    }
  }
  private var credit: String? {
    guard let from = exercise.howFrom else { return nil }
    if from.own == true {
      switch from.source {
      case "wger":
        return "Exercise: [wger](https://wger.de/en/exercise/\(from.id)/view/)."
      case "movekit":
        return "Exercise: [MoveKit](https://movekit.com/exercises/\(from.id))."
      default:
        return
          "Exercise: [free-exercise-db](https://github.com/yuhonas/free-exercise-db/tree/main/exercises/\(from.id))."
      }
    }
    return "Shortened from [wger](https://wger.de/en/exercise/\(from.id)/view/)"
      + (from.by.map { " by \($0)" } ?? "") + (from.licence.map { ", \($0)" } ?? "") + "."
  }
}

/// Who made the data. The licences ask for this to be shown.
struct Credits: View {
  var body: some View {
    List {
      if drawing == "651A" || drawing == "651B" {
        let log = Store.shared.log
        Section {
          LabeledContent("Goal", value:log.aim.name)
          LabeledContent("Sessions a week",value:"\(log.plans.count)")
          if drawing == "651A" {
            ForEach(log.aim.studies) { study in
              NavigationLink { List { StudyRow(study:study) } } label: { Text(study.what) }
            }
          } else {
            ForEach(log.aim.studies) { StudyRow(study:$0) }
          }
        } header: { Head("dumbbell","Your training") }
        Section {
          if let plan = Kitchen.shared.targets {
            LabeledContent("Protein",value:"\(Int(plan.protein)) g a day")
          }
          if drawing == "651A" {
            NavigationLink("Food and health") { FoodStudies() }
          } else {
            ForEach(Study.food) { StudyRow(study:$0) }
          }
        } header: { Head("fork.knife","Food") }
        Section { NavigationLink("All studies and credits") { List { credits }.navigationTitle("Sources") } }
      } else { credits }
    }.navigationTitle("Sources").navigationBarTitleDisplayMode(.inline)
  }
  @ViewBuilder private var credits: some View {
      Section {
        Text(
          "[Exercise library](https://stabel.app/library), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Merged from the sources below and changed."
        )
        Text(
          "Exercise data by [MoveKit](https://movekit.com), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Changed."
        )
        Text(
          "Exercises from [wger](https://wger.de) by its contributors, licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), and some under [3.0](https://creativecommons.org/licenses/by-sa/3.0/). Changed. The author and licence of each are in the library."
        )
        Text("[free-exercise-db](https://github.com/yuhonas/free-exercise-db), public domain.")
      } header: {
        Text("Exercises").foregroundStyle(.secondary)
      }
      Section {
        ForEach(Study.all) { StudyRow(study: $0) }
      } header: {
        Text("Goals, sets and swaps").foregroundStyle(.secondary)
      }
      Section {
        ForEach(Study.food) { StudyRow(study: $0) }
      } header: {
        Text("Food and health").foregroundStyle(.secondary)
      }
      Section {
        Link(
          "MakeHuman, CC0",
          destination: URL(string: "https://github.com/makehumancommunity/makehuman")!)
      } header: {
        Text("Body").foregroundStyle(.secondary)
      }
  }
}
