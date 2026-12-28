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
    return NextSet(set: "\(id) \(current.lift.id) \(done)", kg: target.kg, reps: target.reps)
  }
}

/// What the two devices have to agree on before a set is logged without looking at the other one.
nonisolated struct Meeting: Codable, Sendable {
  var log: Log, set: NextSet?
}

nonisolated extension Log {
  /// Small enough for a message. The rest is sent as a file.
  var latest: Log {
    Log(workouts: Array(workouts.suffix(1)), active: active, closed: closed)
  }
}
