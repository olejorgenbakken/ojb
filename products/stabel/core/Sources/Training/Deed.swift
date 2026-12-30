import Foundation

/// One thing that was done in the app, so that it can be found again and taken back. It is made by
/// comparing what was kept before a save with what is kept after, so nothing has to report itself.
nonisolated struct Deed: Codable, Hashable, Identifiable, Sendable {
  enum How: String, Codable, Sendable { case added, changed, removed }
  /// One part of it, with what is needed to take it back. `was` is nothing for what was new.
  enum Turn: Codable, Hashable, Sendable {
    /// `now` is each set, as `Workout.marks` writes it.
    case session(id: UUID, was: Workout?, now: [String])
    case pain(was: Pain?, now: Pain)
    /// Never with a position, as removing a place is to forget it.
    case place(was: Spot?, now: Spot)
    case options(was: Options, now: Options)
    /// `shift` is the last change the app had made to the plan.
    case plan(was: FoodPlan?, aim: Goal?, now: FoodPlan?, shift: UUID?)
    case weight(id: UUID, was: Weighing?, now: Weighing?)
    /// One from Health was corrected or removed. What it was is not kept, so it does not come back.
    case fromHealth(weight: UUID, isGone: Bool)
    case own(was: Edible?, now: Edible?)
    /// `ids` are all that changed, and `was` those that were there.
    case food(ids: [UUID], was: [Bite], now: [String])
    case dish(was: Dish?, now: Dish?)
    case water(was: Diary.Water?, now: Diary.Water?)
    case favourite(food: String, isOn: Bool)
    case portions(food: String, was: [Edible.Portion]?, now: [Edible.Portion]?)
    case glass(was: Int?, now: Int?)
  }
  var id = UUID()
  var at: Date, how: How, name: String
  /// What it takes to take it back, or to do it again when it was taken back. The first says what
  /// it was.
  var turns: [Turn]
  var isUndone = false

  /// As long as pain is kept, which is the shortest anything in it is.
  static let kept = Pain.kept
}

nonisolated extension Deed.Turn {
  /// What it is about. Two with the same are about the same thing.
  var subject: String {
    switch self {
    case .session(let id, _, _): "session \(id)"
    case .pain(_, let now): "pain \(now.part) \(now.isLeft.map(String.init) ?? "")"
    case .place(_, let now): "place \(now.id)"
    case .options: "options"
    case .plan: "plan"
    case .weight(let id, _, _), .fromHealth(let id, _): "weight \(id)"
    case .own(let was, let now): "own \((now ?? was)?.id ?? "")"
    case .food(let ids, _, _): "food \(ids.map(\.uuidString).sorted().joined())"
    case .dish(let was, let now): "dish \((now ?? was)?.id.uuidString ?? "")"
    case .water(let was, let now): "water \((now ?? was)?.id.uuidString ?? "")"
    case .favourite(let food, _): "favourite \(food)"
    case .portions(let food, _, _): "portions \(food)"
    case .glass: "glass"
    }
  }
  var isFood: Bool {
    switch self {
    case .session, .pain, .place, .options: false
    default: true
    }
  }
  /// Edited a little at a time, so what is done within minutes is one thing.
  fileprivate var isEdited: Bool {
    switch self {
    case .pain, .place, .options, .own, .portions, .glass: true
    default: false
    }
  }
  fileprivate var how: Deed.How {
    switch self {
    case .session(_, let was, let now): was == nil ? .added : now.isEmpty ? .removed : .changed
    case .pain(let was, let now): now.isGone ? .removed : was == nil ? .added : .changed
    case .place(let was, let now): now.isGone ? .removed : was == nil ? .added : .changed
    case .options, .glass, .portions: .changed
    case .plan(let was, _, let now, _): was == nil ? .added : now == nil ? .removed : .changed
    case .weight(_, let was, let now): now == nil ? .removed : was == nil ? .added : .changed
    case .fromHealth(_, let isGone): isGone ? .removed : .changed
    case .own(let was, let now): was == nil ? .added : now == nil ? .removed : .changed
    case .food(_, let was, let now): was.isEmpty ? .added : now.isEmpty ? .removed : .changed
    case .dish(let was, let now): was == nil ? .added : now == nil ? .removed : .changed
    case .water(let was, _): was == nil ? .added : .removed
    case .favourite(_, let isOn): isOn ? .added : .removed
    }
  }
  /// The same end from an earlier beginning.
  fileprivate func since(_ earlier: Self) -> Self {
    switch (earlier, self) {
    case (.pain(let was, _), .pain(_, let now)): .pain(was: was, now: now)
    case (.place(let was, _), .place(_, let now)): .place(was: was, now: now)
    case (.options(let was, _), .options(_, let now)): .options(was: was, now: now)
    case (.own(let was, _), .own(_, let now)): .own(was: was, now: now)
    case (.portions(_, let was, _), .portions(let food, _, let now)):
      .portions(food: food, was: was, now: now)
    case (.glass(let was, _), .glass(_, let now)): .glass(was: was, now: now)
    default: self
    }
  }
}

// MARK: What was done

nonisolated extension Workout {
  /// The sets as they are read, whatever happened to them on the way.
  var marks: [String] {
    entries.flatMap(\.done).map {
      "\($0.key) \($0.kg) \($0.reps) \($0.left.map(String.init) ?? "")"
    }
  }
}
nonisolated extension Bite {
  fileprivate var mark: String {
    "\(id) \(food.id) \(grams) \(at.timeIntervalSince1970) \(approximate?.group.uuidString ?? "")"
  }
}
nonisolated extension Spot {
  /// What a person has decided about it. The machine used last is not a decision about the place.
  fileprivate var plain: Spot {
    var plain = self
    (plain.point, plain.selectedMachines, plain.changed) = (nil, nil, .distantPast)
    return plain
  }
  fileprivate func isLike(_ other: Spot) -> Bool {
    (name, kind, has, isGone) == (other.name, other.kind, other.has, other.isGone)
      && (weights, swaps) == (other.weights, other.swaps)
      && (lacks ?? []) == (other.lacks ?? []) && (tops ?? [:]) == (other.tops ?? [:])
      && machinery == other.machinery
  }
}
nonisolated extension Dish {
  fileprivate func isLike(_ other: Dish) -> Bool {
    (name, makes) == (other.name, other.makes) && bites == other.bites
  }
}
nonisolated extension Edible {
  fileprivate func isLike(_ other: Edible) -> Bool {
    (name, per100, more) == (other.name, other.per100, other.more)
  }
}

nonisolated extension Deed {
  init?(_ turns: [Turn], _ name: String?, at now: Date) {
    guard let first = turns.first else { return nil }
    self.init(at: now, how: first.how, name: name ?? "", turns: turns)
  }

  /// `isTurned` is when something was taken back, and sets that came are then a change too.
  static func turns(from old: Log, to new: Log, isTurned: Bool = false) -> [Turn] {
    var turns: [Turn] = []
    let (before, after) = (old.workouts.byID, new.workouts.byID)
    for workout in new.workouts where before[workout.id] == nil {
      turns.append(.session(id: workout.id, was: nil, now: workout.marks))
    }
    for workout in old.workouts {
      guard after[workout.id] != workout else { continue }
      let now = after[workout.id]?.marks ?? []
      // A set that came late from the other device takes nothing away.
      guard isTurned ? workout.marks != now : !Set(workout.marks).isSubset(of: now) else {
        continue
      }
      turns.append(.session(id: workout.id, was: workout, now: now))
    }
    for pain in new.pains {
      let was = old.pains.first { $0.part == pain.part && $0.isLeft == pain.isLeft }
      if let was, was.isLike(pain) { continue }
      if was == nil, pain.isGone { continue }
      // One that was over is no beginning to go back to.
      turns.append(.pain(was: was?.isGone == true ? nil : was, now: pain))
    }
    for spot in new.places ?? [] {
      let was = old.places?.first { $0.id == spot.id }
      if was.map({ $0.isLike(spot) }) ?? spot.isGone { continue }
      turns.append(.place(was: was?.isGone == true ? nil : was?.plain, now: spot.plain))
    }
    let (was, now) = (old.options ?? Options(), new.options ?? Options())
    if (was.rest, was.warmsUp) != (now.rest, now.warmsUp) {
      turns.append(.options(was: was, now: now))
    }
    return turns
  }
  /// The figures from Health are left out, so they are in no file.
  static func turns(from old: Diary, to new: Diary) -> [Turn] {
    var turns: [Turn] = []
    if old.chosen != new.chosen {
      turns.append(
        .plan(was: old.chosen, aim: old.aim, now: new.chosen, shift: new.shifts.last?.id))
    }
    let (before, after) = (old.weighings.byID, new.weighings.byID)
    for one in new.weighings where !one.isFromHealth {
      let was = before[one.id]
      if let was, (was.kg, was.at) == (one.kg, one.at) { continue }
      turns.append(
        was?.isFromHealth == true
          ? .fromHealth(weight: one.id, isGone: false) : .weight(id: one.id, was: was, now: one))
    }
    for one in old.weighings where after[one.id] == nil {
      if !one.isFromHealth {
        turns.append(.weight(id: one.id, was: one, now: nil))
      } else if new.removedWeighings?.contains(one.id) == true {
        turns.append(.fromHealth(weight: one.id, isGone: true))
      }
    }
    turns += pairs(old.foods, new.foods) { $0.isLike($1) }.map { .own(was: $0, now: $1) }
    let bites = old.bites.byID
    let changed = new.bites.filter { bite in
      guard bites[bite.id] != bite else { return false }
      let was = bites[bite.id].flatMap { $0.isGone ? nil : $0 }
      return was?.mark != (bite.isGone ? nil : bite.mark)
    }
    if !changed.isEmpty {
      turns.append(
        .food(
          ids: changed.map(\.id),
          was: changed.compactMap { bites[$0.id] }.filter { !$0.isGone },
          now: changed.filter { !$0.isGone }.map(\.mark)))
    }
    turns += pairs(old.dishes, new.dishes) { $0.isLike($1) }.map { .dish(was: $0, now: $1) }
    turns += pairs(old.water, new.water, ==).map { .water(was: $0, now: $1) }
    for food in new.favourites where !old.favourites.contains(food) {
      turns.append(.favourite(food: food, isOn: true))
    }
    for food in old.favourites where !new.favourites.contains(food) {
      turns.append(.favourite(food: food, isOn: false))
    }
    for food in Set(old.servings.keys).union(new.servings.keys).sorted()
    where old.servings[food] != new.servings[food] {
      turns.append(.portions(food: food, was: old.servings[food], now: new.servings[food]))
    }
    if old.waterAmount != new.waterAmount {
      turns.append(.glass(was: old.waterAmount, now: new.waterAmount))
    }
    return turns
  }
  private static func pairs<One: Identifiable>(
    _ old: [One], _ new: [One], _ isLike: (One, One) -> Bool
  ) -> [(One?, One?)] {
    let (before, after) = (old.byID, new.byID)
    return new.compactMap { one in
      before[one.id].map { isLike($0, one) ? nil : ($0, one) } ?? (nil, one)
    } + old.filter { after[$0.id] == nil }.map { ($0, nil) }
  }
}
nonisolated extension Collection where Element: Identifiable {
  fileprivate var byID: [Element.ID: Element] {
    Dictionary(map { ($0.id, $0) }) { first, _ in first }
  }
}

// MARK: Taking it back

nonisolated extension Log {
  /// Whether everything is still as it was left, so that taking it back undoes nothing else.
  func canUndo(_ deed: Deed, at now: Date) -> Bool {
    deed.turns.allSatisfy { turn in
      switch turn {
      case .session(let id, _, let marks):
        workouts.first { $0.id == id }?.marks ?? [] == marks
      case .pain(let was, let told):
        pains.contains {
          $0.part == told.part && $0.isLeft == told.isLeft && $0.isLike(told)
        } && (told.isGone ? was?.counts(at: now) == true : told.counts(at: now))
      case .place(_, let spot):
        places?.contains { $0.id == spot.id && $0.isLike(spot) } == true
      case .options(_, let chosen):
        (options?.rest ?? .planned, options?.warmsUp ?? true) == (chosen.rest, chosen.warmsUp)
      default: false
      }
    }
  }
  /// `session` is the one that is on, as it was before the pain that is taken back.
  mutating func undo(_ deed: Deed, _ session: Workout? = nil, at now: Date) {
    guard canUndo(deed, at: now) else { return }
    for turn in deed.turns {
      switch turn {
      case .session(let id, let was, _):
        if let was { putBack(sets: was, at: now) } else { remove(from: id, at: now) }
      case .pain(let was, let told):
        undo(
          pains.first { $0.part == told.part && $0.isLeft == told.isLeft } ?? told, to: was,
          session,
          at: now)
      case .place(let was, let spot):
        guard let mine = places?.first(where: { $0.id == spot.id }) else { continue }
        if let was { save(mine.back(to: was, at: now), at: now) } else { remove(mine, at: now) }
      case .options(let was, _): choose(was, at: now)
      default: continue
      }
    }
  }
  /// The sets as they were.
  private mutating func putBack(sets old: Workout, at now: Date) {
    let known = Dictionary(old.entries.flatMap(\.done).map { ($0.key, $0) }) { first, _ in first }
    // Sets that were not there go again, when their removal is done once more.
    let mine = workouts.first { $0.id == old.id }?.entries.flatMap(\.done).map(\.key) ?? []
    let more = Set(mine).subtracting(known.keys)
    if !more.isEmpty { remove(more, from: old.id, at: now) }
    if let index = workouts.firstIndex(where: { $0.id == old.id }) {
      for entry in workouts[index].entries.indices {
        for set in workouts[index].entries[entry].done.indices {
          let mine = workouts[index].entries[entry].done[set]
          guard let was = known[mine.key],
            (was.kg, was.reps, was.left) != (mine.kg, mine.reps, mine.left)
          else { continue }
          let unit = was.unit ?? .kg
          workouts[index].entries[entry].done[set].revise(
            kg: was.kg, reps: was.reps, left: was.left,
            value: was.enteredWeight ?? unit.value(was.kg), unit: unit)
        }
      }
    }
    bringBack(old, at: now)
  }
}
nonisolated extension Spot {
  /// As it was, where it is now. A machine that has come since is taken away as the other device
  /// needs to be told, and not only forgotten.
  fileprivate func back(to old: Spot, at now: Date) -> Spot {
    var back = old
    (back.point, back.selectedMachines, back.machines) = (point, selectedMachines, machines)
    let known = Dictionary(old.machinery.map { ($0.id, $0) }) { first, _ in first }
    for machine in machinery where known[machine.id] == nil { back.remove(machine, at: now) }
    for machine in old.machinery where !machinery.contains(machine) { back.put(machine, at: now) }
    return back
  }
}
nonisolated extension Diary {
  func canUndo(_ deed: Deed) -> Bool {
    deed.turns.allSatisfy { turn in
      switch turn {
      case .plan(let was, _, let now, let shift):
        // A plan to lose weight does not come back after an answer that ended it.
        chosen == now && shifts.last?.id == shift && !(needsCare == true && was?.course == .lose)
      case .weight(let id, let was, let now):
        (was != nil || now != nil)
          && Self.isSame(weighings.first { $0.id == id }, now) { ($0.kg, $0.at) == ($1.kg, $1.at) }
      case .own(let was, let now):
        Self.isSame(foods.first { $0.id == (now ?? was)?.id }, now) { $0.isLike($1) }
      case .food(let ids, _, let now):
        Set(bites.filter { ids.contains($0.id) && !$0.isGone }.map(\.mark)) == Set(now)
      case .dish(let was, let now):
        Self.isSame(dishes.first { $0.id == (now ?? was)?.id }, now) { $0.isLike($1) }
      case .water(let was, let now): water.first { $0.id == (now ?? was)?.id } == now
      case .favourite(let food, let isOn): favourites.contains(food) == isOn
      case .portions(let food, _, let now): servings[food] == now
      case .glass(_, let now): waterAmount == now
      default: false
      }
    }
  }
  private static func isSame<One>(_ a: One?, _ b: One?, _ isLike: (One, One) -> Bool) -> Bool {
    switch (a, b) {
    case (nil, nil): true
    case (let a?, let b?): isLike(a, b)
    default: false
    }
  }
  mutating func undo(_ deed: Deed, at now: Date) {
    guard canUndo(deed) else { return }
    for turn in deed.turns {
      switch turn {
      case .plan(let was, let goal, _, _): (chosen, aim) = (was, goal)
      case .weight(let id, let was, _):
        if var was {
          was.changed = now
          weigh(was)
        } else if let one = weighings.first(where: { $0.id == id }) {
          unweigh(one)
        }
      case .own(let was, let now):
        foods.removeAll { $0.id == (now ?? was)?.id }
        if let was { foods.append(was) }
      case .food(let ids, let was, _):
        let known = Dictionary(was.map { ($0.id, $0) }) { first, _ in first }
        put(
          bites.filter { ids.contains($0.id) }.map { bite in
            var back = known[bite.id] ?? bite
            back.isGone = known[bite.id] == nil
            return back
          }, at: now)
      case .dish(let was, let now):
        if var was {
          was.last = nil
          save(was)
        } else {
          dishes.removeAll { $0.id == now?.id }
        }
      case .water(let was, let now):
        water.removeAll { $0.id == now?.id }
        if let was { water.append(was) }
      case .favourite(let food, let isOn):
        if isOn { favourites.removeAll { $0 == food } } else { favourites.append(food) }
      case .portions(let food, let was, _): servings[food] = was
      case .glass(let was, _): waterAmount = was
      default: continue
      }
    }
  }
}

// MARK: The journal

/// What was done in the last nine weeks, the newest last.
nonisolated struct Deeds: Codable, Hashable, Sendable {
  private(set) var all: [Deed] = []
  /// What was there before there was a journal has been put in it.
  private(set) var hasTraining = false, hasFood = false

  /// What was done between two saves.
  mutating func note(from old: Log, to new: Log, at now: Date) {
    let turns = Deed.turns(from: old, to: new)
    // More than one can come at once from the other device, and each is its own.
    for turn in turns {
      var at = now
      // One from the other device can be from long ago.
      if case .session(let id, nil, _) = turn,
        let ended = new.workouts.first(where: { $0.id == id }).map({ $0.ended ?? $0.began })
      {
        at = min(ended, now)
      }
      add([turn], Self.name(turn, new, old), at: at)
    }
    tidy(at: now)
  }
  mutating func note(from old: Diary, to new: Diary, at now: Date) {
    let turns = Deed.turns(from: old, to: new)
    guard let first = turns.first else { return }
    add(turns, Self.name(first, new, old), at: now)
    tidy(at: now)
  }
  /// Puts in what was there before the journal, so that it does not begin empty.
  mutating func begin(with log: Log, at now: Date) {
    guard !hasTraining else { return }
    hasTraining = true
    let from = now - Deed.kept
    for workout in log.workouts where workout.ended ?? workout.began > from {
      add(
        [.session(id: workout.id, was: nil, now: workout.marks)], workout.name,
        at: workout.ended ?? workout.began)
    }
    for pain in log.pains where !pain.isGone {
      add([.pain(was: nil, now: pain)], pain.part, at: pain.at)
    }
    tidy(at: now)
  }
  mutating func begin(with diary: Diary, at now: Date) {
    guard !hasFood else { return }
    hasFood = true
    let from = now - Deed.kept
    let eaten = Dictionary(grouping: diary.bites.filter { !$0.isGone && $0.at > from }) {
      Calendar.current.startOfDay(for: $0.at)
    }
    for plate in eaten.values.flatMap(Serving.all) {
      let turn = Deed.Turn.food(
        ids: plate.bites.map(\.id), was: [], now: plate.bites.map(\.mark))
      add([turn], diary.dish(plate)?.name ?? plate.name, at: plate.at)
    }
    for water in diary.water where water.at > from {
      add([.water(was: nil, now: water)], nil, at: water.at)
    }
    for one in diary.weighings where !one.isFromHealth && one.at > from {
      add([.weight(id: one.id, was: nil, now: one)], nil, at: one.at)
    }
    tidy(at: now)
  }
  private mutating func add(_ turns: [Deed.Turn], _ name: String?, at now: Date) {
    guard let deed = Deed(turns, name, at: now), let first = turns.first else { return }
    if first.isEdited, turns.count == 1, let last = all.last, !last.isUndone,
      last.turns.count == 1, last.turns[0].subject == first.subject,
      now.timeIntervalSince(last.at) < 600, deed.how == .changed, last.how != .removed
    {
      let whole = first.since(last.turns[0])
      if case .options(let was, let now) = whole, (was.rest, was.warmsUp) == (now.rest, now.warmsUp)
      {
        // Changed back, so nothing was done.
        all.removeLast()
        return
      }
      (all[all.count - 1].turns, all[all.count - 1].name) = ([whole], deed.name)
      return
    }
    all.append(deed)
  }
  /// It was taken back, or done again. `turns` is how to do the opposite.
  mutating func turn(_ id: UUID, _ turns: [Deed.Turn]) {
    guard let at = all.firstIndex(where: { $0.id == id }), !turns.isEmpty else { return }
    all[at].turns = turns
    all[at].isUndone.toggle()
  }
  /// Nothing is known longer here than where it was logged.
  mutating func tidy(at now: Date) {
    all.removeAll { now >= $0.at + Deed.kept }
    all.sort { $0.at < $1.at }
    for index in all.indices {
      all[index].turns = all[index].turns.map { turn in
        guard case .pain(let was, let told) = turn else { return turn }
        let old = was.flatMap { now < $0.ended + Pain.kept ? $0.known(at: now) : nil }
        return .pain(was: old, now: told.known(at: now))
      }
    }
  }
  mutating func forget(food: Bool) {
    all.removeAll { $0.turns.first?.isFood == food }
  }

  private static func name(_ turn: Deed.Turn, _ new: Log, _ old: Log) -> String? {
    switch turn {
    case .session(let id, _, _): (new.workouts + old.workouts).first { $0.id == id }?.name
    case .place(_, let now): now.name
    case .pain(_, let now): now.part
    default: nil
    }
  }
  private static func name(_ turn: Deed.Turn, _ new: Diary, _ old: Diary) -> String? {
    switch turn {
    case .own(let was, let now): (now ?? was)?.short
    case .dish(let was, let now): (now ?? was)?.name
    case .food(let ids, _, _):
      // The names from before are there for what is gone now.
      Self.name(of: new.bites.filter { ids.contains($0.id) }, new)
    case .favourite(let food, _), .portions(let food, _, _):
      (new.foods + old.foods + new.bites.reversed().map(\.food)).first { $0.id == food }?.short
    default: nil
    }
  }
  private static func name(of bites: [Bite], _ diary: Diary) -> String? {
    guard !bites.isEmpty else { return nil }
    let plate = Serving(bites: bites)
    return diary.dish(plate)?.name ?? plate.name
  }
}
nonisolated extension Pain {
  /// Whether the same was told, whenever it was.
  fileprivate func isLike(_ other: Pain) -> Bool {
    #if OWN
      guard answers == other.answers else { return false }
    #endif
    return (level, isGone) == (other.level, other.isGone)
  }
  fileprivate func known(at now: Date) -> Pain {
    var pain = self
    let left = earlier?.filter { now < $0.ended + Self.kept } ?? []
    pain.earlier = left.isEmpty ? nil : left
    return pain
  }
}
