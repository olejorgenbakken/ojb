import SwiftUI

/// What was eaten together. Everything in it can be changed afterwards.
struct PlatePage: View {
  var ids: Set<UUID>, at: Date
  private let kitchen = Kitchen.shared
  @State private var opened = Date.now
  @State private var changing: Bite?
  @State private var adding = false
  @State private var naming = false
  @State private var name = ""
  @State private var dish: Dish?
  @State private var repeating: Dish?
  @State private var moving: Serving?
  /// The meal as it was before it was moved.
  @State private var moved: [Bite] = []
  @State private var favouriteChange: (food: Edible, wasFavourite: Bool)?
  init(_ plate: Serving) {
    (ids, at) = (Set(plate.bites.map(\.id)), plate.at)
  }
  var body: some View {
    let bites = kitchen.diary.bites
    // One that is moved to another time takes the page with it.
    let day = bites.first { ids.contains($0.id) && !$0.isGone }?.at ?? at
    let plate = Serving.all(kitchen.diary.eaten(on: day)).first { plate in
      plate.bites.contains { ids.contains($0.id) }
    }
    let gone = bites.filter {
      $0.isGone && $0.changed >= opened && Calendar.current.isDate($0.at, inSameDayAs: at)
    }
    List {
      if let problem = kitchen.problem {
        Label(problem, systemImage: "exclamationmark.triangle.fill")
      }
      if !gone.isEmpty { Undoable(what: "Removed") { kitchen.restore(gone) } }
      if !moved.isEmpty {
        Undoable(what: "Moved") {
          // What was changed or removed since stays so.
          kitchen.put(
            kitchen.diary.bites.compactMap { bite in
              guard let old = moved.first(where: { $0.id == bite.id }), !bite.isGone else {
                return nil
              }
              var bite = bite
              (bite.at, bite.approximate) = (old.at, old.approximate)
              return bite
            })
          moved = []
        }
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
      if let plate {
        Section {
          Button {
            moving = plate
          } label: {
            HStack {
              Label(
                Calendar.current.isDateInToday(plate.at)
                  ? plate.timeLabel
                  : "\(plate.at.formatted(.dateTime.day().month(.wide))), \(plate.timeLabel)",
                systemImage: "clock")
              Spacer()
              Sign("chevron.right")
            }.contentShape(.rect)
          }.buttonStyle(.plain).accessibilityHint("Change")
        }
        Section {
          Balances(nutrients: plate.nutrients)
          AllNutrients(name: kitchen.name(plate), bites: plate.bites)
        }
        Section {
          ForEach(plate.bites) { bite in
            Button {
              changing = bite
            } label: {
              FoodRow(food: bite.food, grams: bite.grams).frame(
                maxWidth: .infinity, alignment: .leading
              )
              .contentShape(.rect)
            }.buttonStyle(.plain).accessibilityHint("Change")
              .swipeActions {
                Button("Remove", systemImage: "trash", role: .destructive) {
                  withAnimation { kitchen.remove([bite]) }
                }
              }
              .swipeActions(edge: .leading) {
                Button(
                  kitchen.diary.favourites.contains(bite.food.id)
                    ? "Remove favourite" : "Favourite",
                  systemImage: kitchen.diary.favourites.contains(bite.food.id)
                    ? "star.slash" : "star"
                ) { toggleFavourite(bite.food) }.tint(.food)
              }
              .accessibilityAction(
                named: Text(
                  kitchen.diary.favourites.contains(bite.food.id) ? "Remove favourite" : "Favourite"
                )
              ) { toggleFavourite(bite.food) }
          }
          Button("Add food", systemImage: "plus") { adding = true }.tint(.primary)
        }
        Section {
          Button("Log again", systemImage: "plus") {
            repeating = Dish(name: kitchen.name(plate), bites: plate.bites)
          }
          if let saved = kitchen.diary.dish(plate) {
            Button("Saved as \(saved.name)", systemImage: "bookmark.fill") { dish = saved }
          } else {
            Button("Save meal", systemImage: "bookmark") {
              name = plate.name
              naming = true
            }
          }
        }.tint(.primary)
      } else {
        Text("Nothing left in this meal").foregroundStyle(.secondary)
      }
    }
    .labelStyle(.row).listSectionSpacing(22)
    .navigationTitle(plate.map(kitchen.name) ?? "Meal")
    .navigationBarTitleDisplayMode(.inline)
    .sheet(item: $changing) { AmountSheet(food: $0.food, bite: $0) }
    .sheet(isPresented: $adding) {
      AddFood(at: plate?.at ?? at, approximate: plate?.bites.first?.approximate)
    }
    .sheet(item: $dish) { DishSheet(dish: $0) { _ in } }
    .sheet(item: $moving) { plate in MoveSheet(plate: plate) { moved = plate.bites } }
    .sheet(item: $repeating) { DishSheet(dish: $0, saveNew: false) { _ in } }
    .alert("Save meal", isPresented: $naming) {
      TextField("Name", text: $name)
      Button("Cancel", role: .cancel) {}
      Button("Save") {
        if let plate {
          kitchen.save(Dish(name: name.isEmpty ? plate.name : name, bites: plate.bites))
        }
      }
    } message: {
      Text("It is under Again on the Food page.")
    }
  }
  private func toggleFavourite(_ food: Edible) {
    let wasFavourite = kitchen.diary.favourites.contains(food.id)
    if wasFavourite { kitchen.unfavourite(food) } else { kitchen.favourite(food) }
    if kitchen.diary.favourites.contains(food.id) != wasFavourite {
      favouriteChange = (food, wasFavourite)
    }
  }
}

/// What a meal or a day gives, in one row.
private struct Balances: View {
  var nutrients: Nutrients
  var body: some View {
    if Shown.calories.isOn || Shown.nutrients.isOn {
      Facts {
        if Shown.calories.isOn {
          Fact(.topic(.food), Int(nutrients.kcal.rounded()).formatted(), "kcal")
        }
        if Shown.nutrients.isOn {
          Fact(.symbol("fish.fill", .food), "\(Int(nutrients.protein.rounded())) g", "Protein")
          Fact(.symbol("bolt.fill", .food), "\(Int(nutrients.carbs.rounded())) g", "Carbs")
          Fact(.symbol("drop.fill", .food), "\(Int(nutrients.fat.rounded())) g", "Fat")
        }
      }.padding(.vertical, 4)
    }
  }
}
struct AllNutrients: View {
  var name: String, bites: [Bite]
  var body: some View {
    if Shown.nutrients.isOn {
      NavigationLink {
        NutrientsPage(name: name, bites: bites)
      } label: {
        Label("All nutrients", systemImage: "list.bullet")
      }
    }
  }
}
/// Another time for all of a meal.
private struct MoveSheet: View {
  @Environment(\.dismiss) private var dismiss
  private let plate: Serving, done: () -> Void
  @State private var time: Date
  @State private var choice: FoodTime.Choice?
  @State private var problem: String?
  init(plate: Serving, done: @escaping () -> Void) {
    (self.plate, self.done) = (plate, done)
    _time = State(initialValue: plate.at)
    _choice = State(
      initialValue: plate.bites[0].approximate.map { .period($0.period) } ?? .exact)
  }
  var body: some View {
    NavigationStack {
      Form { FoodTime(date: $time, choice: $choice, problem: problem) }
        .navigationTitle("Time").navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
          ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
              guard
                let new = FoodTime.resolve(
                  time, choice: choice, previous: plate.bites[0].approximate,
                  previousDate: plate.at, now: .now)
              else {
                problem = "That time is no longer available. Choose a time again."
                return
              }
              if new.date != plate.at || new.approximate != plate.bites[0].approximate {
                withAnimation {
                  Kitchen.shared.put(plate.moved(to: new.date, new.approximate, now: .now))
                  done()
                }
              }
              dismiss()
            }.disabled(choice == nil)
          }
        }
    }.presentationDetents([.medium, .large])
  }
}
/// What was logged just now, and how to take it back.
struct Logged {
  var bites: [Bite]
  /// As it was before, when it was a saved meal.
  var dish: Dish?

  @MainActor var isThere: Bool {
    Kitchen.shared.diary.bites.contains { $0.id == bites.first?.id && !$0.isGone }
  }
  @MainActor func undo() {
    let kitchen = Kitchen.shared
    kitchen.remove(bites)
    // What was eaten before it is the last time again, unless it was logged once more.
    if let dish,
      kitchen.diary.dishes.first(where: { $0.id == dish.id })?.last == bites.map(\.id)
    {
      kitchen.remember(dish.last, for: dish.id)
    }
  }
}

/// What was just done, with a way back.
struct Undoable: View {
  var what: String, undo: () -> Void
  var body: some View {
    HStack {
      Text(what).foregroundStyle(.secondary)
      Spacer()
      Button("Undo", systemImage: "arrow.uturn.backward") { withAnimation(.default, undo) }
        .buttonStyle(.bordered).tint(.primary)
    }
  }
}

/// The meals of one day in the order they came, and those without a time at the end.
struct Plates: View {
  private let day: Date, title: String, isHiddenEmpty: Bool
  private let kitchen = Kitchen.shared
  @State private var removed: [Bite] = []
  init(day: Date, title: String, isHiddenEmpty: Bool = false) {
    (self.day, self.title, self.isHiddenEmpty) = (day, title, isHiddenEmpty)
  }
  var body: some View {
    let plates = Serving.all(kitchen.diary.eaten(on: day))
    if !plates.isEmpty || !removed.isEmpty || !isHiddenEmpty { section(plates) }
  }
  private func section(_ plates: [Serving]) -> some View {
    Section {
      if !removed.isEmpty {
        Undoable(what: "Removed") {
          kitchen.restore(removed)
          removed = []
        }
      }
      rows(plates.filter(\.hasTime) + plates.filter { !$0.hasTime })
      if plates.isEmpty { Text("Nothing logged").foregroundStyle(.secondary) }
    } header: {
      Head("clock", title)
    }
  }
  private func rows(_ plates: [Serving]) -> some View {
    ForEach(plates) { plate in
      NavigationLink {
        PlatePage(plate)
      } label: {
        Step(
          mark: kitchen.mark(plate),
          time: plate.timeLabel, name: kitchen.name(plate),
          solid: true, first: plate.id == plates.first?.id, last: plate.id == plates.last?.id,
          status: .good
        ) { KcalText(plate.nutrients.kcal) }
      }
      .listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16))
      .listRowSeparator(.hidden)
      .swipeActions {
        Button("Remove", systemImage: "trash", role: .destructive) {
          withAnimation {
            removed = plate.bites
            kitchen.remove(plate.bites)
          }
        }
      }
    }
  }
}

/// Every day that something is known about, the newest first.
struct DaysPage: View {
  private let kitchen = Kitchen.shared
  var body: some View {
    let calendar = Calendar.current
    let hasFood = Shown.food.isOn && !kitchen.isUnread
    let eaten = Dictionary(grouping: hasFood ? kitchen.diary.bites.filter { !$0.isGone } : []) {
      calendar.startOfDay(for: $0.at)
    }
    let trained = Dictionary(grouping: Store.shared.log.workouts) {
      calendar.startOfDay(for: $0.began)
    }
    // Yesterday can be filled in even if nothing was logged.
    let some = Set(eaten.keys).union(trained.keys).union(
      (0..<7).map { calendar.startOfDay(for: .now - Double($0) * Diary.day) })
    List(some.sorted(by: >), id: \.self) { day in
      let all = (eaten[day] ?? []).reduce(Nutrients()) { $0 + $1.nutrients }
      let facts = (trained[day] ?? []).map(\.name) + (all.kcal > 0 ? [all.figures ?? "Food"] : [])
      NavigationLink {
        DayPage(day: day)
      } label: {
        VStack(alignment: .leading, spacing: 1) {
          Text(day.day)
          Text(facts.isEmpty ? "Nothing logged" : facts.joined(separator: ", "))
            .font(.sans(15, .subheadline)).foregroundStyle(.secondary).monospacedDigit()
        }
      }
    }
    .navigationTitle("Earlier days").navigationBarTitleDisplayMode(.inline)
  }
}
/// What was eaten and drunk on one day, and a way to fill in more.
struct DayFood: View {
  var day: Date
  private let kitchen = Kitchen.shared
  @State private var adding = false
  var body: some View {
    let bites = kitchen.diary.eaten(on: day)
    let water = kitchen.diary.water(on: day).reduce(0) { $0 + $1.ml }
    Section {
      if !bites.isEmpty {
        Balances(nutrients: bites.reduce(Nutrients()) { $0 + $1.nutrients })
        AllNutrients(name: day.day, bites: bites)
      }
      if water > 0 { Label("\(water.formatted()) mL water", systemImage: "drop") }
      Button("Log food", systemImage: "plus") { adding = true }.tint(.primary)
        .sheet(isPresented: $adding) { AddFood(at: time) }
    } header: {
      Head("fork.knife", "Food")
    }
    Plates(day: day, title: "Meals")
  }
  /// The same time of day as now, or the time itself today.
  private var time: Date {
    let calendar = Calendar.current
    let now = calendar.dateComponents([.hour, .minute], from: .now)
    return calendar.date(
      bySettingHour: now.hour ?? 12, minute: now.minute ?? 0, second: 0, of: day) ?? day
  }
}
extension Date {
  var day: String { formatted(.dateTime.weekday(.wide).day().month(.wide)) }
}

/// A saved meal: what is in it, and how much of it to log.
struct DishSheet: View {
  @State var dish: Dish
  var at: Date?
  var done: (Logged) -> Void
  private let isNew: Bool
  private let saveNew: Bool
  @Environment(\.dismiss) private var dismiss
  private let kitchen = Kitchen.shared
  @State private var share = 1.0
  @State private var time = Date.now
  @State private var timeChoice: FoodTime.Choice?
  @State private var timeProblem: String?
  @State private var asking = false
  @State private var isGone = false
  @State private var lastSaved: Dish?
  private var previousTime: Bite.Approximate?
  private var previousDate: Date?
  init(
    dish: Dish, at: Date? = nil, approximate: Bite.Approximate? = nil, saveNew: Bool = true,
    done: @escaping (Logged) -> Void
  ) {
    _dish = State(initialValue: dish)
    _time = State(initialValue: at ?? .now)
    _timeChoice = State(
      initialValue: FoodTime.initial(date: at ?? .now, previous: approximate, at: at, bite: nil))
    previousTime = approximate
    previousDate = at
    let saved = Kitchen.shared.diary.dishes.first { $0.id == dish.id }
    _lastSaved = State(initialValue: saved)
    isNew = saved == nil
    self.saveNew = saveNew
    self.done = done
  }
  var body: some View {
    NavigationStack {
      List {
        if saveNew {
          Section {
            TextField(
              dish.bites.isEmpty ? "Name" : Serving(bites: dish.bites).name, text: $dish.name
            )
            .accessibilityLabel("Name")
          }
        }
        foods
        if !dish.bites.isEmpty {
          if saveNew { makes }
          amount
        }
        FoodTime(date: $time, choice: $timeChoice, problem: timeProblem)
        if !isNew {
          Button("Update saved meal", systemImage: "bookmark") {
            keep()
          }.disabled(
            dish.bites.isEmpty
              || kitchen.diary.dishes.contains {
                $0.id == dish.id && $0.name == dish.name && $0.bites == dish.bites
                  && $0.makes == dish.makes
              })
          Button("Delete saved meal", systemImage: "trash", role: .destructive) { asking = true }
            .confirmationDialog(
              "Delete \(dish.name)?", isPresented: $asking, titleVisibility: .visible
            ) {
              Button("Delete", role: .destructive) {
                isGone = true
                kitchen.remove(dish)
                dismiss()
              }
            } message: {
              Text("What was eaten stays in the log.")
            }
        }
      }
      .listSectionSpacing(22).contentMargins(.top, 8, for: .scrollContent)
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle(!saveNew ? "Log meal" : isNew ? "New meal" : "Saved meal")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
      }
      .safeAreaBar(edge: .bottom) {
        Button {
          guard
            let chosen = FoodTime.resolve(
              time, choice: timeChoice, previous: previousTime, previousDate: previousDate,
              now: .now
            )
          else {
            timeProblem = "That time is no longer available. Choose a time again."
            return
          }
          let before = kitchen.diary.dishes.first { $0.id == dish.id } ?? dish
          let bites = kitchen.log(
            dish, share: share, at: chosen.date, approximate: chosen.approximate)
          dismiss()
          done(Logged(bites: bites, dish: before))
        } label: {
          Label("Log", systemImage: "checkmark")
            .font(.sans(19, .headline, bold: true)).frame(maxWidth: .infinity, minHeight: 44)
        }.mainButton(.borderedProminent).disabled(dish.bites.isEmpty || timeChoice == nil)
          .padding(.horizontal, 20).padding(.bottom, 8)
      }
      .onChange(of: dish.bites) { if isNew && saveNew { keep() } }
      .onChange(of: dish.makes) { if isNew && saveNew { keep() } }
      .onChange(of: kitchen.diary.dishes) {
        guard let saved = kitchen.diary.dishes.first(where: { $0.id == dish.id }) else { return }
        if let old = lastSaved {
          for index in dish.bites.indices {
            guard let before = old.bites.first(where: { $0.id == dish.bites[index].id }),
              let after = saved.bites.first(where: { $0.id == dish.bites[index].id }),
              dish.bites[index].food == before.food, before.food != after.food
            else { continue }
            dish.bites[index].food = after.food
          }
        }
        lastSaved = saved
      }
    }.onDisappear { if isNew && saveNew { keep() } }
  }
  private var foods: some View {
    Section {
      ForEach(dish.bites) { bite in
        NavigationLink {
          AmountPage(
            food: bite.food, grams: bite.grams,
            commit: { food, grams in
              guard let at = dish.bites.firstIndex(where: { $0.id == bite.id }) else { return }
              (dish.bites[at].food, dish.bites[at].grams) = (food, grams)
            })
        } label: {
          FoodRow(food: bite.food, grams: bite.grams)
        }
      }.onDelete { dish.bites.remove(atOffsets: $0) }
      NavigationLink {
        FoodPicker { food in
          dish.bites.append(Bite(food, kitchen.diary.grams(of: food), at: .now))
        }
      } label: {
        Label("Add food", systemImage: "plus")
      }
    }
  }
  private var makes: some View {
    Section {
      let count = Binding {
        dish.makes ?? 1
      } set: {
        dish.makes = $0 == 1 ? nil : $0
      }
      Stepper(value: count, in: 1...50) {
        Text(dish.makes.map { "Makes \($0) portions" } ?? "Makes 1 portion").monospacedDigit()
      }
    } footer: {
      if dish.makes != nil {
        Text("Equal portions. Choose raw food for raw weight, and cooked for cooked.")
          .foregroundStyle(.secondary)
      }
    }
  }
  private var amount: some View {
    let bites = dish.served(share, at: .now)
    return Section {
      Balances(nutrients: Serving(bites: bites).nutrients)
      AllNutrients(name: dish.name.isEmpty ? "Meal" : dish.name, bites: bites)
      Stepper(value: $share, in: 0.25...10, step: 0.25) {
        Text(
          dish.makes == nil
            ? "\(share.formatted()) × the meal"
            : share == 1 ? "1 portion" : "\(share.formatted()) portions"
        ).monospacedDigit()
      }
    }
  }
  private func keep() {
    guard !isGone, !dish.bites.isEmpty else { return }
    var dish = dish
    if dish.name.isEmpty { dish.name = Serving(bites: dish.bites).name }
    if kitchen.diary.dishes.first(where: { $0.id == dish.id }) != dish { kitchen.save(dish) }
  }
}
