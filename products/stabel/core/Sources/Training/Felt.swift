import Foundation

/// What the watch felt of a set. It is all that is kept of how the wrist moved.
nonisolated struct Felt: Codable, Hashable, Sendable {
  /// What the network counted, before anything that is learned is added.
  var reps: Int
}

nonisolated enum Count {
  case planned, counted, turned

  func withoutFelt(reps: Int, target: Int?) -> (count: Count, reps: Int) {
    guard self == .counted, let target else { return (self, reps) }
    return (.planned, target)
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
}
