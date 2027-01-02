import Foundation

nonisolated enum WeightUnit: String, Codable, CaseIterable, Sendable {
  case kg, lb

  func kilograms(_ value: Double) -> Double { self == .kg ? value : value * 0.45359237 }
  func value(_ kilograms: Double) -> Double { self == .kg ? kilograms : kilograms / 0.45359237 }
}

/// A physical piece of equipment, with the numbers printed on its weights.
nonisolated struct Apparatus: Codable, Identifiable, Hashable, Sendable {
  var id = UUID()
  var name: String
  var exercise: String
  var unit: WeightUnit
  var weights: Weights
  var changed: Date
  var linksOldSets = false
  /// Taken away from its place. It is kept so that the other device does not bring it back.
  var isGone: Bool?
}

/// The weights there are of one kind, such as dumbbells from 2 to 30 kg.
nonisolated struct Weights: Codable, Hashable, Sendable {
  var from: Double, to: Double, step: Double
  /// For what has no weight of its own, so it only gets harder with more repetitions.
  static let none = Weights(from: 0, to: 0, step: 2.5)
  func round(_ kg: Double) -> Double {
    min(to, max(from, from + ((kg - from) / step).rounded() * step))
  }
  func floor(_ kg: Double) -> Double {
    min(to, max(from, from + Foundation.floor((kg - from) / step + 0.000_000_1) * step))
  }
}

/// Somewhere to train, and what there is to train with there.
nonisolated struct Spot: Codable, Identifiable, Hashable, Sendable {
  enum Kind: String, Codable, CaseIterable, Sendable { case home, hotel, gym }
  struct Point: Codable, Hashable, Sendable {
    var latitude: Double, longitude: Double
    /// Metres. The earth is flat enough within a town.
    func distance(to other: Point) -> Double {
      let north = (other.latitude - latitude) * 111_320
      let east =
        (other.longitude - longitude) * 111_320 * cos((latitude + other.latitude) / 2 * .pi / 180)
      return (north * north + east * east).squareRoot()
    }
  }
  var id = UUID()
  var name: String, kind: Kind
  /// What there is, as `Spot.kit` calls it.
  var has: Set<String>
  /// Only where they are known. Without them any weight is there.
  var weights: [String: Weights] = [:]
  var machines: [Apparatus]?
  var selectedMachines: [String: UUID]?
  /// Where it is, so it can be chosen by itself.
  var point: Point?
  /// What is done here in place of what there is no equipment for, by session.
  var swaps: [Int: [String: String]] = [:]
  /// In place of an exercise that is left out here.
  static let leftOut = ""
  /// Exercises that cannot be done here, whatever equipment there is.
  var lacks: Set<String>?
  /// The heaviest there is, by `Lift.stock`.
  var tops: [String: Double]?
  /// Which list of equipment `has` is from. Places from before the second have none.
  private var edition: Int?
  var changed: Date
  /// When it was saved first. A place from before this has none.
  private(set) var made: Date?
  var isGone = false
  /// When each part was changed last. Places from before this have only `changed`.
  private var dates: [String: Date]?

  private struct Part {
    var name: String
    var isSame: (Spot, Spot) -> Bool
    var copy: (Spot, inout Spot) -> Void
    init<Value: Equatable>(_ name: String, _ path: WritableKeyPath<Spot, Value>) {
      self.name = name
      isSame = { $0[keyPath: path] == $1[keyPath: path] }
      copy = { $1[keyPath: path] = $0[keyPath: path] }
    }
  }
  /// The machines are not here, since each has its own date.
  private static var parts: [Part] {
    [
      Part("name", \.name), Part("kind", \.kind), Part("has", \.has), Part("weights", \.weights),
      Part("selected", \.selectedMachines), Part("point", \.point), Part("swaps", \.swaps),
      Part("lacks", \.lacks), Part("tops", \.tops), Part("gone", \.isGone),
    ]
  }
  /// A part without a date in a place that has dates was not known to an older app, and says nothing.
  private func date(of part: Part) -> Date {
    dates.map { $0[part.name] ?? .distantPast } ?? changed
  }

  /// The machines there are, by name.
  var machinery: [Apparatus] {
    (machines ?? []).filter { $0.isGone != true }.sorted { $0.name < $1.name }
  }
  /// Puts a machine here, or changes the one that is.
  mutating func put(_ machine: Apparatus, at now: Date) {
    var machine = machine
    machine.changed = now
    machines = (machines ?? []).filter { $0.id != machine.id } + [machine]
  }
  /// The sets that were done on it say so themselves, and stay in the history.
  mutating func remove(_ machine: Apparatus, at now: Date) {
    var machine = machine
    machine.isGone = true
    put(machine, at: now)
    if selectedMachines?[machine.exercise] == machine.id {
      selectedMachines?[machine.exercise] = nil
    }
  }

  /// Dates what is different from how the place was.
  fileprivate mutating func change(from old: Spot?, at now: Date) {
    made = old == nil ? now : old?.made
    dates = Dictionary(
      uniqueKeysWithValues: Self.parts.map { part in
        (part.name, old.flatMap { part.isSame($0, self) ? $0.date(of: part) : nil } ?? now)
      })
    changed = now
  }
  /// The newest of each part, so that a machine chosen on the watch does not undo what was changed
  /// on the iPhone.
  mutating func merge(_ other: Spot) {
    let mine = self
    var dates: [String: Date] = [:]
    for part in Self.parts {
      if other.date(of: part) > mine.date(of: part) { part.copy(other, &self) }
      dates[part.name] = max(mine.date(of: part), other.date(of: part))
    }
    let all = Dictionary(
      ((mine.machines ?? []) + (other.machines ?? [])).map { ($0.id, $0) },
      uniquingKeysWith: { $0.changed >= $1.changed ? $0 : $1 })
    machines = all.isEmpty ? nil : all.values.sorted { $0.id.uuidString < $1.id.uuidString }
    self.dates = dates
    changed = max(mine.changed, other.changed)
    made = [mine.made, other.made].compactMap(\.self).max()
  }

  /// Everything there is to choose from, in the order it is shown. A place keeps these names.
  static let kit: [(name: String, all: [String])] = [
    (
      "Weights",
      [
        "dumbbell", "barbell", "ez-bar", "kettlebell", "trap-bar", "plate", "medicine-ball",
        "landmine", "sled",
      ]
    ),
    (
      "Stands",
      [
        "bench", "adjustable-bench", "preacher-bench", "back-extension-bench", "squat-rack",
        "pull-up-bar", "dip-bars", "box",
      ]
    ),
    (
      "Machines",
      [
        "cable", "smith", "Leg press", "Hack squat", "Leg extension", "Leg curl", "Calf raise",
        "Hip machine", "Hip thrust", "Glute machine", "Chest press", "Fly", "Shoulder press",
        "Lateral raise", "Row", "Pulldown", "Assisted pull-up", "Arm curl", "Triceps machine",
        "Back extension", "Ab machine",
      ]
    ),
    (
      "Cardio",
      [
        "Treadmill", "Exercise bike", "Air bike", "Rowing machine", "Elliptical", "Stair climber",
        "Ski erg",
      ]
    ),
    (
      "Small things",
      [
        "band", "suspension", "ball", "foam-roller", "slider", "ropes", "jump-rope", "ab-wheel",
      ]
    ),
  ]
  /// Found anywhere.
  private static let everywhere: Set<String> = ["wall", "towel", "stick", "backpack"]
  /// These come in sizes that are worth knowing.
  static let weighed = ["dumbbell", "barbell", "kettlebell"]
  static func usual(_ kit: String) -> Weights {
    switch kit {
    case "barbell": Weights(from: 20, to: 140, step: 2.5)
    case "kettlebell": Weights(from: 4, to: 24, step: 4)
    default: Weights(from: 2, to: 20, step: 2)
    }
  }

  /// A place as most of its kind are, to take away from and add to.
  static func usual(_ kind: Kind, now: Date = .distantPast) -> Spot {
    let has: Set<String>
    switch kind {
    case .home: has = ["dumbbell", "band"]
    case .hotel:
      has = [
        "dumbbell", "bench", "adjustable-bench", "ball", "Treadmill", "Exercise bike", "Elliptical",
      ]
    case .gym:
      let rare = ["kettlebell", "trap-bar", "plate", "medicine-ball", "landmine", "sled"]
      has = Set(kit.flatMap(\.all)).subtracting(rare + ["band", "suspension", "ropes"])
    }
    return Spot(
      name: kind.rawValue.prefix(1).uppercased() + kind.rawValue.dropFirst(), kind: kind, has: has,
      weights: kind == .gym ? [:] : ["dumbbell": usual("dumbbell")], edition: 2,
      changed: now)
  }
  /// A place from before the list was made longer keeps every exercise it had, so it gets what was one
  /// thing with another or was taken for granted. A gym gets what else is new.
  fileprivate mutating func update() {
    guard edition == nil else { return }
    edition = 2
    if has.contains("barbell") { has.insert("squat-rack") }
    if has.contains("bench") {
      has.formUnion(["adjustable-bench", "preacher-bench", "back-extension-bench"])
    }
    if has.contains("Glute machine") { has.insert("Hip thrust") }
    has.formUnion(["jump-rope", "ab-wheel"])
    if kind == .gym {
      has.formUnion(Self.kit.first { $0.name == "Cardio" }!.all)
      has.formUnion(["preacher-bench", "back-extension-bench"])
    }
  }
  /// The one to begin with. It has the same identity on both devices and each time the app starts, so
  /// what is added to it is found again.
  static let gym = {
    var gym = usual(.gym)
    gym.id = UUID(uuidString: "57ABE100-0000-4000-8000-000000000001")!
    return gym
  }()

  /// What an exercise needs, as `kit` calls it.
  static func needs(_ exercise: Exercise) -> [String] {
    // Which machine it is stands with the rest.
    (["body", "machine"].contains(exercise.load) ? [] : [exercise.load])
      + exercise.needs.filter { !everywhere.contains($0) }
  }
  func fits(_ exercise: Exercise) -> Bool {
    lacks?.contains(exercise.id) != true
      && Self.needs(exercise).allSatisfy {
        // One that can be raised can be flat too.
        has.contains($0) || $0 == "bench" && has.contains("adjustable-bench")
      }
  }
  /// Where there are weights enough, the body alone is not what the app asks for.
  func offers(_ exercise: Exercise) -> Bool {
    fits(exercise) && !(kind == .gym && exercise.load == "body")
  }
  /// An exercise with the weights there are here.
  func lift(_ exercise: Exercise, _ way: Way? = nil) -> Lift {
    var lift = Lift(exercise, way)
    if lift.separatesMachines { lift.place = id }
    let isPlain = ["band", "suspension"].contains(exercise.load)
    lift.weights =
      isPlain || kind != .gym && exercise.load == "body" ? Weights.none : weights[exercise.load]
    if let machine = machinery.first(where: {
      $0.id == selectedMachines?[exercise.id] && $0.exercise == exercise.id
    }) {
      lift.machine = machine
      lift.weights = Weights(
        from: machine.unit.kilograms(machine.weights.from),
        to: machine.unit.kilograms(machine.weights.to),
        step: machine.unit.kilograms(machine.weights.step))
    }
    lift.top = tops?[lift.stock]
    return lift
  }
}

/// What an exercise of the week is at a place.
nonisolated struct There: Hashable, Sendable {
  var plan: Int, from: Exercise
  /// Nothing when it is left out there.
  var to: Exercise?
  /// The session has it already, so it gets the sets.
  var isMore = false
  var isOther: Bool { to?.id != from.id }
  /// Left out, or done without weights when it had them. These change the training the most.
  var isLess: Bool {
    let plain = ["body", "band", "suspension"]
    guard let to else { return true }
    return !plain.contains(from.load) && plain.contains(to.load)
  }
}

/// The places that are saved, and the one that counts now.
nonisolated extension Log {
  /// Asked for when a log is read, from the file or the other device.
  mutating func updatePlaces() {
    for index in (places ?? []).indices { places?[index].update() }
  }
  /// The chosen gym, or the biggest, once there is one that is saved. Says if
  /// it was decided now.
  @discardableResult mutating func findOrigin(at now: Date) -> Bool {
    let gyms = spots.filter { $0.kind == .gym }
    guard origin == nil, !gyms.isEmpty else { return false }
    origin = Origin(place: (gyms.first { $0.id == spot.id } ?? biggest).id, since: now)
    return true
  }
  /// The gym with the most to train with, and the same one on both devices.
  var biggest: Spot {
    spots.filter { $0.kind == .gym }
      .max { ($0.has.count, $1.id.uuidString) < ($1.has.count, $0.id.uuidString) } ?? .gym
  }
  /// The place a set was done at. One that does not say was done at the usual gym, and so was one at
  /// the gym one began with, until that is saved.
  func home(of place: UUID?) -> UUID {
    let isKnown = { (id: UUID) in (places ?? []).contains { $0.id == id } }
    if let place, place != Spot.gym.id || isKnown(place) { return place }
    return origin?.place ?? Spot.gym.id
  }
  var spots: [Spot] { (places ?? []).filter { !$0.isGone } }
  /// A gym with everything, until something else is said. One that was saved is not forgotten, and it is
  /// the same one on both devices.
  var spot: Spot {
    spots.first { $0.id == here } ?? spots.first { $0.id == Spot.gym.id }
      ?? spots.filter { $0.kind == .gym }.min { $0.id.uuidString < $1.id.uuidString } ?? .gym
  }
  /// The places to choose from. The gym one began with is there until there is another.
  var choices: [Spot] { spots.contains { $0.kind == .gym } ? spots : [.gym] + spots }

  mutating func save(_ spot: Spot, at now: Date) {
    var spot = spot
    spot.change(from: places?.first { $0.id == spot.id }, at: now)
    if origin == nil, spot.kind == .gym { origin = Origin(place: spot.id, since: now) }
    places = (places ?? []).filter { $0.id != spot.id } + [spot]
    // What was swapped is asked about again when it can no longer be done, and `session` sees to it.
  }
  /// The latest choice counts, on both devices.
  mutating func choose(_ id: UUID?, at now: Date = .now) {
    if let id, id == Spot.gym.id, places?.contains(where: { $0.id == id && !$0.isGone }) != true {
      save(.gym, at: now)
    }
    (here, chose) = (id, now)
  }
  mutating func remove(_ spot: Spot, at now: Date) {
    var spot = spot
    spot.isGone = true
    save(spot, at: now)
    if here == spot.id { (here, chose) = (nil, now) }
    if seen == spot.id { seen = nil }
    forgetPositions()
  }
  /// Where a removed place was is not kept, also when an older app or file still has it. Says if
  /// there was something to forget.
  @discardableResult mutating func forgetPositions() -> Bool {
    var hadOne = false
    for (at, spot) in (places ?? []).enumerated() where spot.isGone && spot.point != nil {
      places?[at].point = nil
      hadOne = true
    }
    return hadOne
  }
  /// The saved place that is close enough to be in.
  func near(_ point: Spot.Point) -> Spot? {
    spots.compactMap { spot in spot.point.map { (spot, $0.distance(to: point)) } }
      .filter { $0.1 < 200 }.min { $0.1 < $1.1 }?.0
  }
  /// Chooses the place that is near. One chosen by hand stays until somewhere else is reached.
  mutating func arrive(at point: Spot.Point, _ now: Date = .now) {
    let near = near(point)?.id
    guard let near, near != seen else {
      if near == nil { seen = nil }
      return
    }
    (seen, here, chose) = (near, near, now)
  }

  /// What is done here for a part of a session. The part itself when nothing else is agreed, and
  /// nothing when it was agreed to leave it out.
  func fitted(_ id: String, in plan: Int, _ library: [String: Exercise]) -> String? {
    guard library[id].map(spot.fits) != true else { return agreed(id, in: plan, library) ?? id }
    if spot.swaps[plan]?[id] == Spot.leftOut { return nil }
    guard let to = spot.swaps[plan]?[id], let exercise = library[to], spot.fits(exercise)
    else { return id }
    return to
  }
  /// What was agreed for this place after the same swap was made twice.
  private func agreed(_ id: String, in plan: Int, _ library: [String: Exercise]) -> String? {
    changes.last { change in
      guard case .swap(plan, id, let to) = change.kind else { return false }
      return change.place == spot.id && change.answer == .yes && (change.goal ?? .size) == aim.goal
        && library[to].map(spot.fits) == true && !parts(of: plan).contains { $0.id == to }
    }.flatMap { if case .swap(_, _, let to) = $0.kind { to } else { nil } }
  }
  /// The exercise cannot be done at this place, and this is done in place of it in every session.
  mutating func lack(_ old: String, use new: String, _ library: [String: Exercise], at now: Date) {
    var spot = spot
    for plan in plans.indices {
      let parts = parts(of: plan).map(\.id)
      for id in parts where fitted(id, in: plan, library) == old && !parts.contains(new) {
        spot.swaps[plan, default: [:]][id] = new
      }
    }
    spot.lacks = (spot.lacks ?? []).subtracting([new]).union([old])
    choose(saving: spot, at: now)
  }
  /// It can be done here after all.
  mutating func unlack(_ id: String, at now: Date) {
    var spot = spot
    guard spot.lacks?.remove(id) != nil else { return }
    for plan in spot.swaps.keys { spot.swaps[plan]?[id] = nil }
    choose(saving: spot, at: now)
  }
  /// A machine is used from now on, or has other weights. The session that is going on follows.
  mutating func select(_ machine: Apparatus, _ library: [String: Exercise], now: Date) {
    var spot = spot
    spot.put(machine, at: now)
    spot.selectedMachines = spot.selectedMachines ?? [:]
    spot.selectedMachines?[machine.exercise] = machine.id
    save(spot, at: now)
    guard let exercise = library[machine.exercise],
      let entries = active?.entries,
      // It is in the session twice when it was swapped out and back in.
      let index = entries.firstIndex(where: { $0.lift.id == exercise.id && !$0.isDone })
        ?? entries.firstIndex(where: { $0.lift.id == exercise.id })
    else { return }
    let lift = spot.lift(exercise, entries[index].lift.way)
    let start = start(lift, now: now)
    active?.select(lift, start: start, for: index, at: now)
  }
  /// The heaviest there is here of what an exercise is done with, or nothing when it is not. What is
  /// left of the session follows.
  mutating func cap(_ lift: Lift, at kg: Double?, _ library: [String: Exercise], now: Date) {
    var spot = spot
    var tops = spot.tops ?? [:]
    tops[lift.stock] = kg
    spot.tops = tops.isEmpty ? nil : tops
    choose(saving: spot, at: now)
    guard var workout = active else { return }
    for index in workout.entries.indices
    where workout.entries[index].lift.stock == lift.stock && !workout.entries[index].isDone {
      let old = workout.entries[index]
      guard let exercise = library[old.lift.id] else { continue }
      let new = spot.lift(exercise, old.lift.way)
      workout.entries[index].lift = new
      // As with a changed machine, so that a set logged on the other device does not pass it.
      if new != old.lift { workout.entries[index].machineChanged = now }
      if let most = old.start.most {
        // It hurts, so it is no more repetitions.
        workout.entries[index].start.most = min(most, new.heaviest)
        workout.entries[index].start.kg = min(old.start.kg, new.heaviest)
      } else if old.done.isEmpty {
        if kg == nil {
          let replaced = old.replaced.flatMap { library[$0] }.map { Lift($0) }
          workout.entries[index].start = start(new, replacing: replaced, now: now)
        } else {
          let target = Coach.fitted(
            Target(kg: old.start.kg, reps: old.start.reps, reason: .same), to: new)
          // An easy session does not ask for more repetitions with less weight.
          (workout.entries[index].start.kg, workout.entries[index].start.reps) = (
            target.kg, workout.isEasy ? old.start.reps : target.reps
          )
          if target.kg < old.start.kg { workout.entries[index].start.gain = 0 }
        }
        workout.entries[index].start.warmups = min(
          old.start.warmups, workout.entries[index].start.warmups)
      }
    }
    workout.changed = now
    active = workout
  }
  private mutating func choose(saving spot: Spot, at now: Date) {
    save(spot, at: now)
    (here, chose) = (spot.id, now)
  }
  /// How many exercises of a session are others because of the place.
  func changedHere(in workout: Workout, _ library: [String: Exercise]) -> Int {
    let done = Set(workout.entries.map(\.lift.id))
    return parts(of: workout.plan).count { part in
      let id = fitted(part.id, in: workout.plan, library)
      return id != part.id && id.map(done.contains) == true
    }
  }
  /// What there is no equipment for in a session, and what comes nearest here. Nothing when it is
  /// left out.
  func missing(from workout: Workout, in library: [String: Exercise], now: Date)
    -> [(from: Exercise, to: Exercise?)]
  {
    var used = Set(workout.entries.map(\.lift.id))
    /// What the session has here for each muscle, once the good swaps are made.
    var kept = workout.entries.filter { library[$0.lift.id].map(spot.fits) == true }
    var poor: [String: Exercise] = [:]
    var swaps = workout.entries.compactMap { entry -> (from: Exercise, to: Exercise?)? in
      guard entry.lift.way != .stretch, let old = library[entry.lift.id], !spot.fits(old) else {
        return nil
      }
      let found = Swap.others(
        for: old, entry.lift.way, in: library.values.filter { aim.allows($0) }, without: used,
        onlyOtherEquipment: false, at: spot
      )
      let best = found.map(\.score).max() ?? 0
      let all = found.map(\.exercise)
      let known = Set(spot.swaps.values.compactMap { $0[old.id] })
      guard
        let new = all.first(where: { known.contains($0.id) })
          ?? all.first(where: { effect(on: Lift($0), at: now) != .out })
      else { return nil }
      if best < Swap.poor, entry.lift.way == nil {
        poor[old.id] = new
      } else {
        used.insert(new.id)
        var entry = entry
        entry.lift = spot.lift(new, entry.lift.way)
        kept.append(entry)
      }
      return (old, new)
    }
    // Where nothing does the same, the sets go to what trains the muscle already. Heavy sets are
    // another thing, and nobody gets more of them for a light exercise while the week has enough.
    for index in swaps.indices where poor[swaps[index].from.id] != nil {
      let main = Set(swaps[index].from.main.prefix(1))
      let same = kept.filter { $0.lift.isHard && !main.isDisjoint(with: $0.lift.main) }
        .sorted { $0.sets < $1.sets }
      if let more = same.first(where: { $0.lift.way == nil }) {
        swaps[index].to = library[more.lift.id]
      } else if !same.isEmpty {
        let sets = workout.entries.first { $0.lift.id == swaps[index].from.id }?.sets ?? 0
        let week = outlook(aim, in: library, now: now).sets(of: main) - Double(sets)
        let heavy = same.first { $0.lift.way == .heavy }
        if week >= Fit.least {
          swaps[index].to = nil
        } else if let heavy {
          swaps[index].to = library[heavy.lift.id]
        }
      }
    }
    return swaps
  }
  /// Whether a swap gives its sets to something the session has already.
  func addsSets(
    _ swap: (from: Exercise, to: Exercise?), among swaps: [(from: Exercise, to: Exercise?)],
    in workout: Workout
  ) -> Bool {
    guard let to = swap.to else { return false }
    return workout.entries.contains { $0.lift.id == to.id }
      || swaps.first { $0.to?.id == to.id }?.from.id != swap.from.id
  }
  /// What was left out at a place was right for the week it was asked about. In another week the muscle
  /// can need it, so it is asked about again.
  mutating func askAgain(at now: Date) {
    for var spot in spots
    where spot.swaps.values.contains(where: { $0.values.contains(Spot.leftOut) }) {
      spot.swaps = spot.swaps.mapValues { $0.filter { $0.value != Spot.leftOut } }
      save(spot, at: now)
    }
  }
  /// Every exercise of the week at a place, whether it is chosen or not, and what is done there when
  /// there is one. Pain comes and goes, so it says nothing here. `asIs` is with what was agreed
  /// before. Without it, only what somebody said cannot be done there is kept.
  func week(at spot: Spot, asIs: Bool = false, in library: [String: Exercise], now: Date) -> [There]
  {
    var log = self
    var spot = spot
    if !asIs {
      let lacks = spot.lacks ?? []
      let had = spot.swaps
      spot.swaps = had.mapValues { $0.filter { lacks.contains($0.key) } }
      // What was chosen in place of a swap is with the exercise in the plan.
      var open = spot
      (open.lacks, open.swaps) = (nil, [:])
      let first = lacks.isEmpty ? [] : week(at: open, in: library, now: now)
      for there in first where there.to.map({ lacks.contains($0.id) }) == true {
        spot.swaps[there.plan, default: [:]][there.from.id] = had[there.plan]?[there.from.id]
      }
    }
    (log.pains, log.places, log.here) = ([], [spot], spot.id)
    return plans.indices.flatMap { plan in
      let parts = log.parts(of: plan).filter { $0.way != .stretch }
      let entries = parts.compactMap { part in
        log.fitted(part.id, in: plan, library).flatMap { library[$0] }.map {
          Workout.Entry(
            lift: spot.lift($0, part.way), sets: part.sets,
            start: Workout.Start(kg: 0, reps: 0, isFirst: false, warmups: 0, gain: 0))
        }
      }
      let swaps = log.missing(
        from: Workout(name: "", plan: plan, began: now, changed: now, entries: entries),
        in: library, now: now)
      var week = parts.compactMap { part -> There? in
        guard let from = library[part.id] else { return nil }
        let here = log.fitted(part.id, in: plan, library).flatMap { library[$0] }
        let swap = swaps.first { $0.from.id == here?.id }
        return There(
          plan: plan, from: from, to: swap.map(\.to) ?? here.flatMap { spot.fits($0) ? $0 : nil })
      }
      for index in week.indices where week[index].to != nil && week[index].isOther {
        week[index].isMore = week.indices.contains {
          $0 != index && week[$0].to?.id == week[index].to?.id
            && ($0 < index || !week[$0].isOther)
        }
      }
      return week
    }
  }
  /// One yes for the whole week. It is remembered for the place.
  mutating func agree(to week: [There], at spot: Spot, now: Date) {
    var spot = spot
    for there in week {
      spot.swaps[there.plan, default: [:]][there.from.id] =
        there.isOther ? there.to?.id ?? Spot.leftOut : nil
    }
    save(spot, at: now)
  }
  /// Yes to what `missing` came with. It is remembered for the place.
  mutating func agree(to swaps: [(from: Exercise, to: Exercise?)], in plan: Int, at now: Date) {
    var spot = spot
    let parts = parts(of: plan).map(\.id)
    for swap in swaps {
      // One that was swapped before is known by what the plan calls it.
      let from = spot.swaps[plan]?.first { $0.value == swap.from.id }?.key
      let id = parts.contains(swap.from.id) ? swap.from.id : from ?? swap.from.id
      spot.swaps[plan, default: [:]][id] = swap.to?.id ?? Spot.leftOut
    }
    save(spot, at: now)
    (here, chose) = (spot.id, now)
  }
}

/// How high the sun stands, in degrees, near enough to light a room by.
nonisolated enum Sun {
  static func height(at date: Date, _ point: Spot.Point) -> Double {
    let days = date.timeIntervalSince1970 / 86_400
    let tilt =
      -23.44 * cos(2 * .pi * (days.truncatingRemainder(dividingBy: 365.2425) + 10) / 365.2425)
    let hour = 2 * .pi * (days.truncatingRemainder(dividingBy: 1) + point.longitude / 360 - 0.5)
    let (north, down) = (point.latitude * .pi / 180, tilt * .pi / 180)
    return asin(sin(north) * sin(down) + cos(north) * cos(down) * cos(hour)) * 180 / .pi
  }
}
