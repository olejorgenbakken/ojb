import Foundation

/// What the watch felt of a set. It is all that is kept of how the wrist moved.
nonisolated struct Felt: Codable, Hashable, Sendable {
  /// What the network counted, before anything that is learned is added.
  var reps: Int
  /// How far the wrist turned in a repetition early and late in the set, in radians. Nothing when
  /// it cannot be said.
  var early: Double?, late: Double?
}

nonisolated extension Done {
  /// The movement got clearly smaller during the set.
  ///
  /// `usual` is how far the wrist turned early in the sets before. One large repetition to begin
  /// with does not make the others small.
  fileprivate func isShorter(than usual: [Double]) -> Bool {
    // A count that was far off has its range from the wrong repetitions.
    guard let felt, abs(reps - felt.reps) <= 1, let early = felt.early, let late = felt.late,
      late < early * 0.75
    else { return false }
    return usual.count < 3 || late < usual.sorted()[usual.count / 2]
  }
}

nonisolated extension Log {
  /// What to add to the count for an exercise, from how it was corrected before.
  ///
  /// The last three have to be wrong in the same direction, and the smallest of them is used. One
  /// that is off by more than three was not felt well, and adding to it would not help.
  func learned(_ id: String) -> Int {
    let misses = (workouts + [active].compactMap(\.self)).flatMap(\.entries)
      .filter { $0.lift.id == id }.flatMap(\.done)
      .compactMap { set in set.felt.map { set.reps - $0.reps } }.suffix(3)
    guard misses.count == 3, let low = misses.min(), let high = misses.max() else { return 0 }
    let miss = low > 0 ? low : min(high, 0)
    return abs(miss) <= 3 ? miss : 0
  }

  /// Something to do better in the next set, said in the rest.
  struct Advice: Identifiable, Hashable, Sendable {
    var lift: Lift
    /// It was so the last three times the exercise was done.
    var isUsual: Bool
    var id: String { lift.id }
    var text: String {
      isUsual
        ? "Reps have got shorter 3 sessions in a row. Try fewer reps with full range."
        : "Last reps got shorter. Next set, aim for the same range on every rep."
    }
  }
  /// Said when two sets in a row had it, once for an exercise in a session.
  var advice: Advice? {
    guard let active,
      let entry = active.entries.filter({ !$0.done.isEmpty })
        .max(by: { $0.done.last!.at < $1.done.last!.at }),
      entry.done.last?.isWarmup == false, entry.lift.isHard, !entry.isDone,
      unadvised?.contains(entry.lift.id) != true
    else { return nil }
    let sessions = (workouts + [active]).map { workout in
      workout.entries.filter { $0.lift.id == entry.lift.id && $0.lift.isHard }.flatMap(\.working)
    }.filter { !$0.isEmpty }
    var usual: [Double] = []
    /// The set in each session where it had been so twice in a row.
    let second = sessions.map { sets -> Int? in
      var found: Int?
      var before = false
      for (index, set) in sets.enumerated() {
        let isShorter = set.isShorter(than: usual)
        if isShorter, before, found == nil { found = index }
        before = isShorter
        if let early = set.felt?.early { usual.append(early) }
      }
      return found
    }
    guard let last = second.last, last == sessions.last!.count - 1 else { return nil }
    return Advice(
      lift: entry.lift, isUsual: second.count >= 3 && second.suffix(3).allSatisfy { $0 != nil })
  }
}
