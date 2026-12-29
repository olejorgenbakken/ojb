import AppIntents
import Foundation

enum WatchWorkoutStyle: String, AppEnum {
  case today

  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Workout"
  static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
    .today: "Today's session"
  ]
}

struct StartWatchWorkout: StartWorkoutIntent {
  static let title: LocalizedStringResource = "Start Session"
  static let suggestedWorkouts = [Self()]

  @Parameter(title: "Session")
  var workoutStyle: WatchWorkoutStyle

  init() { workoutStyle = .today }

  var displayRepresentation: DisplayRepresentation {
    WatchWorkoutStyle.caseDisplayRepresentations[workoutStyle] ?? "Today's session"
  }

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let store = Store.shared
    await store.open()
    if let problem = store.storageProblem { throw WatchWorkoutError.storage(problem) }
    if store.active == nil {
      switch store.step() {
      case .started: break
      case .failed(let reason): throw WatchWorkoutError.storage(reason)
      default: throw WatchWorkoutError.unavailable
      }
    }
    guard await Awake.shared.follow() else {
      throw WatchWorkoutError.health(Awake.shared.cause?.localizedDescription)
    }
    return .result(dialog: "Opening your session.")
  }
}

struct NextWatchWorkout: AppIntent {
  static let title: LocalizedStringResource = "Next Set or Skip Rest"

  @MainActor
  func perform() async throws -> some IntentResult & ProvidesDialog {
    let store = Store.shared
    await store.open()
    if let problem = store.storageProblem { throw WatchWorkoutError.storage(problem) }
    let result = store.step()
    switch result {
    case .failed(let reason): throw WatchWorkoutError.storage(reason)
    case .nothingToStart: throw WatchWorkoutError.unavailable
    default: break
    }
    if result == .started || result == .finished {
      await Awake.shared.follow()
    }
    return .result(dialog: IntentDialog(stringLiteral: result.spoken))
  }
}

private enum WatchWorkoutError: LocalizedError {
  case unavailable, health(String?), storage(String)

  var errorDescription: String? {
    switch self {
    case .unavailable: "No session is available. Open Stabel to set one up."
    case .health(let cause):
      "The session is open, but the Health workout could not start. "
        + (cause.map { "\($0) " } ?? "") + "Open Stabel to review the workout."
    case .storage(let problem): problem
    }
  }
}

struct WatchShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: StartWatchWorkout(),
      phrases: [
        "Start my workout with \(.applicationName)", "Start my session with \(.applicationName)",
      ],
      shortTitle: "Start Session",
      systemImageName: "figure.strengthtraining.traditional"
    )
  }
}
