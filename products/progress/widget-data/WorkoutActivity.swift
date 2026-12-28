import ActivityKit
import Foundation

nonisolated struct WorkoutActivity: ActivityAttributes {
  var workoutID: UUID

  struct ContentState: Codable, Hashable {
    var exercise: String
    var set: String
    var restFrom: Date?
    var restUntil: Date?
  }
}
