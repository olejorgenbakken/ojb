import SwiftUI

/// One field for every exercise, and for food while it is on. What is likely now is there before
/// anything is typed.
struct SearchPage: View {
  let again: Int
  @FocusState private var isTyping: Bool
  @State private var told = ""
  private let mode = UserDefaults.standard.string(forKey: "mode") ?? "principal"
  private let store = Store.shared
  private let kitchen = Kitchen.shared
  private let library = Library.shared
  @State private var path = NavigationPath()
  @State private var text = UserDefaults.standard.string(forKey: "look") ?? ""
  @State private var showsAll = false
  @State private var adding: AddFood.Start?
  @State private var eating: Edible?
  @State private var logged: Logged?
  private var hasFood: Bool { Shown.food.isOn && kitchen.isOpen && !kitchen.isUnread }
  var body: some View {
    let words = text.trimmingCharacters(in: .whitespaces)
    let prompt = Shown.food.isOn ? "Exercise or food" : "Exercise"
    NavigationStack(path: $path) {
      let list = List {
        Text("told \(told)")
        if Shown.food.isOn, let problem = kitchen.problem {
          Label(problem, systemImage: "exclamationmark.triangle.fill")
        }
        if hasFood, let logged, logged.isThere {
          Section {
            Told("Logged")
          }
        }
        if words.isEmpty { suggestions } else { results(words) }
      }
      .listSectionSpacing(22)
      .onChange(of: text) { showsAll = false }
      .onChange(of: again) {
        told += "again\(again) path\(path.count) "
        if path.isEmpty { isTyping = true }
      }
      .onChange(of: path.count) { told += "path\(path.count) " }
      .navigationTitle("Search")
      .opensPlaces()
      .toolbar {
        if mode != "own", hasFood, Scanner.isSupported {
          ToolbarItem(placement: .topBarTrailing) {
            Button("Scan", systemImage: Scanner.symbol) { adding = .scan }.tint(.primary)
          }
        }
        if mode == "item" { DefaultToolbarItem(kind: .search, placement: .principal) }
      }
      Group {
        switch mode {
        case "principal":
          list.searchable(text: $text, placement: .toolbarPrincipal, prompt: prompt)
            .searchFocused($isTyping).navigationBarTitleDisplayMode(.inline)
        case "item":
          list.searchable(text: $text, placement: .toolbar, prompt: prompt)
            .searchFocused($isTyping).navigationBarTitleDisplayMode(.inline)
        case "drawer":
          list.searchable(
            text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: prompt
          ).searchFocused($isTyping)
        default: list.safeAreaBar(edge: .top) { bar(prompt) }
        }
      }
      .sheet(item: $adding) { AddFood(start: $0) }
      .sheet(item: $eating) { AmountSheet(food: $0, done: tell) }
    }
    .task { await library.load() }
    // The next visit is about something else.
    .onDisappear { logged = nil }
  }
  private func bar(_ prompt: String) -> some View {
    HStack(spacing: 12) {
      HStack(spacing: 8) {
        Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
        TextField(prompt, text: $text).focused($isTyping).submitLabel(.search)
          .accessibilityAddTraits(.isSearchField)
      }
      .font(.sans(19, .headline)).padding(.horizontal, 16).padding(.vertical, 13)
      .background(.fill.tertiary, in: .capsule)
      if isTyping || !text.isEmpty {
        Button("Close", systemImage: "xmark") {
          text = ""
          isTyping = false
        }.labelStyle(.iconOnly).buttonStyle(.bordered).buttonBorderShape(.circle).tint(.primary)
      } else if hasFood, Scanner.isSupported {
        Button("Scan", systemImage: Scanner.symbol) { adding = .scan }
          .labelStyle(.iconOnly).font(.sans(19, .headline)).buttonStyle(.bordered).tint(.primary)
      }
    }.padding(.horizontal, 16).padding(.bottom, 8)
  }
  @ViewBuilder private var suggestions: some View {
    if hasFood { EatenNow() }
    if let workout = store.workout, !workout.entries.isEmpty {
      Section {
        ForEach(workout.entries.prefix(3), id: \.lift.id) { entry in
          if let exercise = library.byID[entry.lift.id] { row(exercise) }
        }
      } header: {
        Head("dumbbell.fill", store.active == nil ? "Next session" : "This session", workout.name)
      }
    }
    Section {
      MuscleGrid {
        ForEach(Muscle.all) { muscle in
          Choice(.muscle(muscle.name), muscle.name, isOn: false) {
            path.append(Place.library(muscle.name))
          }
        }
      }.listRowBackground(Color.clear).listRowInsets(.horizontal, 0)
    } header: {
      Head("list.bullet", "Exercises by muscle")
    }
  }
  @ViewBuilder private func results(_ words: String) -> some View {
    let exercises = library.find(words, in: library.all)
    let foods = hasFood ? kitchen.find(words) : []
    let hasMeal =
      hasFood && kitchen.diary.dishes.contains { $0.name.localizedStandardContains(words) }
    let code = words.filter { !$0.isWhitespace }
    if hasFood, Products.url(code) != nil {
      Section {
        Button("Look up \(code)", systemImage: "barcode") { adding = .code(code) }.tint(.primary)
      } footer: {
        Text("Asks Open Food Facts").foregroundStyle(.secondary)
      }
    } else {
      if !exercises.isEmpty {
        Section {
          ForEach(showsAll ? exercises : Array(exercises.prefix(4))) { row($0) }
          if !showsAll, exercises.count > 4 {
            Button("All \(exercises.count) exercises", systemImage: "chevron.down") {
              withAnimation { showsAll = true }
            }.tint(.primary)
          }
        } header: {
          Head("dumbbell.fill", "Exercises")
        }
      }
      if hasFood { AgainSection(search: words, done: tell) }
      if !foods.isEmpty {
        Section {
          ForEach(foods) { food in
            Button {
              eating = food
            } label: {
              FoodRow(food: food, grams: kitchen.diary.grams(of: food))
                .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
            }.buttonStyle(.plain)
          }
        } header: {
          Head("fork.knife", "Food")
        }
      }
      if exercises.isEmpty, foods.isEmpty, !hasMeal {
        Text("Nothing found for “\(words)”").foregroundStyle(.secondary)
      }
      if hasFood, foods.isEmpty {
        Button("New food", systemImage: "square.and.pencil") {
          adding = .new(code.isNumber ? "" : words)
        }
        .tint(.primary)
      }
    }
  }
  private func row(_ exercise: Exercise) -> some View {
    NavigationLink(value: Place.exercise(exercise)) { ExerciseRow(exercise: exercise) }
  }
  /// Back to an empty search, since a meal is often more than one food.
  private func tell(_ new: Logged) {
    text = ""
    withAnimation { logged = new }
  }
}
