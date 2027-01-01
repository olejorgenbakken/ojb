import Foundation

/// The set that is about to be logged, as one device tells it to the other.
nonisolated struct NextSet: Codable, Hashable, Sendable {
  var set: String, kg: Double, reps: Int
  var felt: Felt?
  var left: Int?

  /// What to use here when `new` was told. A number that was changed here since `old` stays.
  func hearing(_ new: NextSet, after old: NextSet) -> NextSet {
    guard new.set == set else { return self }
    return NextSet(
      set: set, kg: kg == old.kg ? new.kg : kg, reps: reps == old.reps ? new.reps : reps,
      felt: new.felt, left: left == old.left ? new.left : left)
  }
}

nonisolated extension Workout {
  /// The set to do now, as planned. Nothing when all are done.
  var planned: NextSet? {
    guard !isOver else { return nil }
    let target = self.target
    let done = entries.reduce(0) { $0 + $1.done.count }
    var set = "\(id) \(current.lift.id) \(done)"
    // A number that was told for one machine is not the one for another, or for other weights on it.
    if let machine = current.lift.machine {
      let weights = machine.weights
      set += " \(machine.id) \(machine.unit) \(weights.from) \(weights.to) \(weights.step)"
    }
    return NextSet(set: set, kg: target.kg, reps: target.reps)
  }
  /// The numbers to show outside the app: what was chosen for the set to do now, and else the plan.
  /// What the watch is counting is not shown there.
  func shown(_ chosen: NextSet?) -> NextSet? {
    guard var shown = planned else { return nil }
    guard let chosen, chosen.set == shown.set else { return shown }
    shown.kg = chosen.kg
    if chosen.felt == nil { shown.reps = chosen.reps }
    return shown
  }
}

/// What a button outside the app said when it was pressed. It may have been drawn a while ago, so it is
/// only done when that is still what comes next.
nonisolated struct Wish: Codable, Hashable, Sendable {
  /// The set that was shown, and whether the rest before it was to be skipped or the set was done.
  var set: String, skips: Bool
}
nonisolated extension Workout {
  func allows(_ wish: Wish, at now: Date) -> Bool {
    planned?.set == wish.set && current.lift.way != .stretch
      && wish.skips == (restUntil.map { $0 > now } ?? false)
  }
}

/// A press on the iPhone that is carried out on the watch, so it is done once and on the right set.
nonisolated struct Press: Codable, Sendable {
  var log: Log
  /// The set as it is on the iPhone, and as the iPhone last got it.
  var set: NextSet?, base: NextSet?
  /// The iPhone has given up after this, and has said that it does not know.
  var until: Date
  /// What the button said, when it was not one that does whatever comes next.
  var wish: Wish?

  /// The set to log on the watch. A number that was changed on the iPhone is used.
  func applied(to watch: NextSet) -> NextSet {
    guard let set, let base, set.set == watch.set, base.set == watch.set else { return watch }
    return set.hearing(watch, after: base)
  }
}
/// What the watch did with a press, and its session after it.
nonisolated struct Receipt<Did: Codable & Sendable>: Codable, Sendable {
  /// Nothing when the watch has no session of its own, so a new one starts where it was asked for.
  var did: Did?
  var log: Log
  var set: NextSet?
}
/// What became of a press.
nonisolated enum Pressed<Did: Codable & Sendable>: Sendable {
  /// The watch did it, once.
  case there(Did)
  /// No watch has the app, or it has no session of its own, so it is to be done on the iPhone.
  case here
  /// Not done. The watch cannot be reached, and has not said that it is training. It may still be.
  case silent
  /// Not done. The watch cannot be reached, and last said that it is training.
  case away
  /// It was sent, and no answer came, so it may be done or not.
  case unsure
}
/// The session that keeps the watch awake. Nothing when it has none.
nonisolated struct OnWatch: Codable, Sendable {
  var session: UUID?
}

nonisolated extension Log {
  /// Small enough for a message. The rest is sent as a file.
  var latest: Log {
    Log(workouts: Array(workouts.suffix(1)), active: active, closed: closed, undone: undone)
  }
  func isOver(_ id: UUID) -> Bool {
    workouts.contains { $0.id == id } || closed == id || closedWorkouts?.contains(id) == true
  }
}
