import HealthKit
import WatchKit
import os

nonisolated private let logger = Logger(subsystem: "ojb.stabel", category: "awake")

/// Keeps the app running with the wrist down, so a whole set is felt. It is then saved in Health as
/// a workout if something was done.
///
/// Only a workout may run with the wrist down on a watch. Without permission the counting works
/// while the screen is on, and nothing is saved.
///
/// The watch measures heart rate in every workout, and no setting stops that. When sleep and pulse
/// are off under Settings, the app neither asks for it nor puts it in the workout.
@Observable final class Awake: NSObject, HKWorkoutSessionDelegate {
  static let shared = Awake()
  /// The workout ended before the training did, and nobody has been told yet.
  var isLost = false
  /// Why, as watchOS says it.
  private(set) var cause: (any Error)?

  private struct Running {
    var workout: Workout, session: HKWorkoutSession, builder: HKLiveWorkoutBuilder
  }
  @ObservationIgnored private let store = HKHealthStore()
  @ObservationIgnored private var running: Running?
  @ObservationIgnored private var last: Task<Bool, Never>?
  @ObservationIgnored private var hasRecovered = false
  @ObservationIgnored private var donated: UUID?
  /// The training that lost its workout. A new one would end the workout in the other app, also after
  /// this app has been closed and opened again.
  private var lost: String? {
    get { UserDefaults.standard.string(forKey: "lost") }
    set { UserDefaults.standard.set(newValue, forKey: "lost") }
  }

  /// Starts, goes on with or ends the workout, so it is as in the log. It may be called at any time,
  /// and by several at once. The answer is whether a workout is running.
  @discardableResult func follow() async -> Bool {
    let task = Task { [last] in
      _ = await last?.value
      return await match()
    }
    last = task
    let result = await task.value
    if result, let id = running?.workout.id, donated != id {
      donated = id
      do {
        try await StartWatchWorkout().donate(
          result: .result(actionButtonIntent: NextWatchWorkout()))
      } catch {
        if donated == id { donated = nil }
        logger.error("Could not register the next Action button action: \(error)")
      }
    }
    return result
  }
  private func match() async -> Bool {
    // The question about Health would cover what is to be looked at.
    guard !UserDefaults.standard.bool(forKey: "quiet") else { return false }
    // A log that is not read has no session, and the workout would be taken as over.
    await Store.shared.whenRead()
    defer { tell() }
    if !hasRecovered {
      hasRecovered = true
      await recover()
    }
    if let running, running.workout.id != Store.shared.active?.id { await close(running) }
    // One that was forgotten is ended as soon as the library is read.
    guard let workout = Store.shared.active, workout.id.uuidString != lost,
      workout.forgotten(at: .now) == nil
    else { return false }
    if running == nil { await begin(workout) }
    return running != nil
  }
  /// The iPhone does not log blindly in a session that may be going on here.
  private func tell() { Pair.shared.send(OnWatch(session: running?.workout.id), as: "workout") }
  private func begin(_ workout: Workout) async {
    let measured = Set([HKQuantityType(.activeEnergyBurned)])
      .union(Shown.recovery.isOn ? [HKQuantityType(.heartRate)] : [])
    func ask() async throws {
      try await store.requestAuthorization(
        toShare: Set<HKSampleType>(measured).union([.workoutType()]), read: measured)
    }
    cause = nil
    do {
      // A start from the Action button cannot wait for the answer, since the question is not shown
      // until the workout has started. Something new to ask about is then used from the next one.
      if store.authorizationStatus(for: .workoutType()) == .sharingAuthorized {
        Task {
          do { try await ask() } catch { logger.error("Health was not asked: \(error)") }
        }
      } else {
        try await ask()
      }
      guard store.authorizationStatus(for: .workoutType()) == .sharingAuthorized else {
        return logger.notice("Sleeps with the screen, since Health was not allowed")
      }
      // The question may have been open for a while.
      guard Store.shared.active?.id == workout.id else { return }
      let kind = HKWorkoutConfiguration()
      (kind.activityType, kind.locationType) = (.traditionalStrengthTraining, .indoor)
      let session = try HKWorkoutSession(healthStore: store, configuration: kind)
      let builder = measure(session)
      session.startActivity(with: .now)
      do {
        try await builder.beginCollection(at: .now)
      } catch {
        session.end()
        throw error
      }
      let started = Running(workout: workout, session: session, builder: builder)
      running = started
      // It never got going, so the next call tries again.
      if session.state == .ended {
        await close(started)
      } else {
        mirror(session)
      }
    } catch {
      logger.error("Sleeps with the screen: \(error.localizedDescription, privacy: .public)")
    }
  }
  /// Goes on with the workout that was running when the app crashed.
  private func recover() async {
    do {
      guard let session = try await store.recoverActiveWorkoutSession() else { return }
      let builder = measure(session)
      let began = session.startDate ?? .now
      // The training may have ended just before the crash.
      guard
        let workout = Store.shared.active
          ?? Store.shared.log.workouts.last(where: { $0.ended ?? .distantPast > began })
      else {
        builder.discardWorkout()
        return session.end()
      }
      running = Running(workout: workout, session: session, builder: builder)
      mirror(session)
      logger.notice("Goes on with the workout from before the crash")
    } catch {
      logger.error("Not recovered: \(error.localizedDescription, privacy: .public)")
    }
  }
  private func mirror(_ session: HKWorkoutSession) {
    Task {
      guard session.state != .ended else { return }
      do {
        try await session.startMirroringToCompanionDevice()
      } catch {
        logger.error("Workout mirroring failed: \(error.localizedDescription)")
      }
    }
  }
  private func measure(_ session: HKWorkoutSession) -> HKLiveWorkoutBuilder {
    session.delegate = self
    let builder = session.associatedWorkoutBuilder()
    let source = HKLiveWorkoutDataSource(
      healthStore: store, workoutConfiguration: session.workoutConfiguration)
    let pulse = HKQuantityType(.heartRate)
    if !Shown.recovery.isOn || store.authorizationStatus(for: pulse) == .notDetermined {
      source.disableCollection(for: pulse)
    }
    builder.dataSource = source
    return builder
  }
  /// Saves what was done until the workout ended, whoever ended it.
  private func close(_ old: Running) async {
    running = nil
    defer { old.session.end() }
    let log = Store.shared.log
    // It waits when one with more sets came from the iPhone.
    let now = ([log.active].compactMap(\.self) + (log.otherSessions ?? []))
      .first { $0.id == old.workout.id }
    guard
      now?.entries.contains(where: { !$0.working.isEmpty })
        ?? log.workouts.contains(where: { $0.id == old.workout.id })
    else { return old.builder.discardWorkout() }
    do {
      var end = old.session.endDate ?? .now
      // One that was forgotten was over long before now.
      if let ended = log.workouts.first(where: { $0.id == old.workout.id })?.ended,
        end.timeIntervalSince(ended) > 3600
      {
        end = ended
      }
      // It began after the last set, so there is nothing in it.
      guard end > old.session.startDate ?? .distantPast else {
        return old.builder.discardWorkout()
      }
      if old.session.state != .ended { old.session.stopActivity(with: end) }
      try await old.builder.endCollection(at: end)
      var metadata = Health.mark(old.workout.id, changed: old.workout.began)
      metadata[HKMetadataKeyWorkoutBrandName] = old.workout.name
      try await old.builder.addMetadata(metadata)
      _ = try await old.builder.finishWorkout()
      logger.notice("Saved the session in Health")
    } catch {
      logger.error("Not saved in Health: \(error.localizedDescription, privacy: .public)")
    }
  }
  private func lose(_ session: HKWorkoutSession, hadStarted: Bool) async {
    guard let running, running.session === session else { return }
    // One that was refused in the background is started when the app is opened.
    if hadStarted, running.workout.id == Store.shared.active?.id {
      (lost, isLost) = (running.workout.id.uuidString, true)
    }
    await close(running)
    tell()
  }

  nonisolated func workoutSession(
    _ session: HKWorkoutSession, didChangeTo state: HKWorkoutSessionState,
    from old: HKWorkoutSessionState, date: Date
  ) {
    guard state == .ended else { return }
    // The error may come after this, so it cannot tell whether the start was refused.
    let hadStarted = old != .notStarted && old != .prepared
    Task { @MainActor in await lose(session, hadStarted: hadStarted) }
  }
  nonisolated func workoutSession(_ session: HKWorkoutSession, didFailWithError error: any Error) {
    logger.error("The workout ended: \(error.localizedDescription, privacy: .public)")
    Task { @MainActor in cause = error }
  }
}

/// watchOS opens the app again after a crash in a workout, and it may be without any page.
final class Recovery: NSObject, WKApplicationDelegate {
  func handleActiveWorkoutRecovery() { Task { await Awake.shared.follow() } }
}
