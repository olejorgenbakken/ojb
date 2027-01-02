import Foundation

/// What the watch felt of a set. It is all that is kept of how the wrist moved.
nonisolated struct Felt: Codable, Hashable, Sendable {
  /// What the network counted, before anything that is learned is added.
  var reps: Int

  /// A count under half of `reps`, and at least 4 below, more likely missed than the set did. A
  /// smaller miss than that is still learned from.
  static func isFar(_ counted: Int, below reps: Int) -> Bool {
    counted * 2 < reps && reps - counted >= 4
  }
}

/// Where the number of repetitions for a set is from. `taken` is a count that was set aside and then
/// tapped, and `turned` was chosen with the crown.
nonisolated enum Count {
  case planned, counted, taken, turned

  /// The number to show when the watch has felt `counted`, or is unsure of it.
  func hearing(_ counted: Int?, reps: Int, target: Int?) -> (count: Count, reps: Int) {
    switch (self, counted) {
    case (.turned, _), (.taken, nil): return (self, reps)
    case (.taken, let counted?): return (.taken, counted)
    case (_, let counted?) where target.map({ !Felt.isFar(counted, below: $0) }) ?? true:
      return (.counted, counted)
    default:
      // Without a count that holds, the planned number stands.
      guard self == .counted, let target else { return (self, reps) }
      return (.planned, target)
    }
  }
}

nonisolated extension Log {
  /// What to add to the count for an exercise, from how it was corrected before.
  ///
  /// The last three have to be wrong in the same direction, and the smallest of them is used. One
  /// that is off by more than three was not felt well, and adding to it would not help. One far below
  /// what was logged was set aside, and says nothing about the next.
  func learned(_ id: String) -> Int {
    let misses = (workouts + [active].compactMap(\.self)).flatMap(\.entries)
      .filter { $0.lift.id == id }.flatMap(\.done)
      .compactMap { set in
        set.felt.flatMap { Felt.isFar($0.reps, below: set.reps) ? nil : set.reps - $0.reps }
      }.suffix(3)
    guard misses.count == 3, let low = misses.min(), let high = misses.max() else { return 0 }
    let miss = low > 0 ? low : min(high, 0)
    return abs(miss) <= 3 ? miss : 0
  }
}
