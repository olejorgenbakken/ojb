#if canImport(ActivityKit)
import ActivityKit
import Foundation

nonisolated struct WorkoutActivity: ActivityAttributes {
  var workoutID: UUID

  struct ContentState: Codable, Hashable {
    var exercise: String
    var set: String
    /// Missing in a session that was started before the app was updated.
    var number: Int?
    var sets: Int?
    var restFrom: Date?
    var restUntil: Date?
    /// Which set the button is for. Nothing for a stretch, which counts down in the app.
    var key: String?
    /// The picture of the exercise, when pictures are on.
    var picture: String?

    /// Such as "Set 2 of 4". A set more than was planned is only counted.
    var place: String? {
      number.map { number in
        sets.flatMap { number <= $0 ? "Set \(number) of \($0)" : nil } ?? "Set \(number)"
      }
    }

    /// It is drawn again then: when the rest is over, or when a set with no rest before it has taken so long
    /// that it may have been logged elsewhere. After a rest that ran out it is not said.
    func staleDate(at now: Date) -> Date {
      if let restUntil, restUntil > now { return restUntil }
      return now.addingTimeInterval(15 * 60)
    }
  }
}
#endif
