import HealthKit
import os

private let logger = Logger(subsystem: "party.lmfaole.progress", category: "awake")

enum Awake {
  /// Keeps the app running with the wrist down, so a whole set is felt. Goes on until cancelled, and
  /// is then saved in Health as a workout if `isTrained` says that something was done.
  ///
  /// Only a workout may run with the wrist down on a watch. Without permission the counting works
  /// while the screen is on, and nothing is saved.
  ///
  /// The watch measures heart rate in every workout, and no setting stops that. When sleep and pulse
  /// are off under Shown, the app neither asks for it nor puts it in the workout.
  static func stay(_ name: String, isTrained: @escaping () -> Bool) async {
    let kind = HKWorkoutConfiguration()
    (kind.activityType, kind.locationType) = (.traditionalStrengthTraining, .indoor)
    let store = HKHealthStore()
    let hasPulse = Shown.recovery.isOn
    let measured = Set([HKQuantityType(.activeEnergyBurned)])
      .union(hasPulse ? [HKQuantityType(.heartRate)] : [])
    do {
      try await store.requestAuthorization(
        toShare: Set<HKSampleType>(measured).union([.workoutType()]), read: measured)
      try Task.checkCancellation()
      guard store.authorizationStatus(for: .workoutType()) == .sharingAuthorized else {
        return logger.notice("Sleeps with the screen, since Health was not allowed")
      }
      let session = try HKWorkoutSession(healthStore: store, configuration: kind)
      let builder = session.associatedWorkoutBuilder()
      let source = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: kind)
      if !hasPulse { source.disableCollection(for: HKQuantityType(.heartRate)) }
      builder.dataSource = source
      session.startActivity(with: .now)
      // A task of its own, since this one is already cancelled when there is something to save.
      defer { Task { await close(session, builder, named: name, saves: isTrained()) } }
      try await builder.beginCollection(at: .now)
      while true { try await Task.sleep(for: .seconds(3600)) }
    } catch is CancellationError {
      return
    } catch {
      logger.error("Sleeps with the screen: \(error.localizedDescription, privacy: .public)")
    }
  }
  private static func close(
    _ session: HKWorkoutSession, _ builder: HKLiveWorkoutBuilder, named name: String, saves: Bool
  ) async {
    defer { session.end() }
    guard saves else { return builder.discardWorkout() }
    do {
      session.stopActivity(with: .now)
      try await builder.endCollection(at: .now)
      try await builder.addMetadata([HKMetadataKeyWorkoutBrandName: name])
      _ = try await builder.finishWorkout()
      logger.notice("Saved the session in Health")
    } catch {
      logger.error("Not saved in Health: \(error.localizedDescription, privacy: .public)")
    }
  }
}
