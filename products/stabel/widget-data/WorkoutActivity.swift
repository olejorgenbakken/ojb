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
    var restFrom: Date?
    var restUntil: Date?

    func staleDate(at now: Date) -> Date {
      max(now, restUntil ?? now).addingTimeInterval(120)
    }
  }
}
#endif
