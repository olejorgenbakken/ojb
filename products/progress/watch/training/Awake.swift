import HealthKit
import os

private let logger = Logger(subsystem: "party.lmfaole.progress", category: "awake")

enum Awake {
  /// Keeps the app running with the wrist down, so a whole set is felt. Goes on until cancelled.
  ///
  /// Only a workout may do that on a watch. Nothing is read from Health, and nothing is saved there.
  /// Without permission the counting works while the screen is on.
  static func stay() async {
    let kind = HKWorkoutConfiguration()
    (kind.activityType, kind.locationType) = (.traditionalStrengthTraining, .indoor)
    let store = HKHealthStore()
    do {
      try await store.requestAuthorization(toShare: [.workoutType()], read: [])
      try Task.checkCancellation()
      guard store.authorizationStatus(for: .workoutType()) == .sharingAuthorized else {
        return logger.notice("Sleeps with the screen, since Health was not allowed")
      }
      let session = try HKWorkoutSession(healthStore: store, configuration: kind)
      session.startActivity(with: .now)
      defer { session.end() }
      while true { try await Task.sleep(for: .seconds(3600)) }
    } catch is CancellationError {
      return
    } catch {
      logger.error("Sleeps with the screen: \(error.localizedDescription, privacy: .public)")
    }
  }
}
