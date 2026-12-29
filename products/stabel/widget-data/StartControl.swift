import AppIntents
import Foundation

/// The button on the Lock Screen and in the Dynamic Island. It runs in the app.
struct SetAction: LiveActivityIntent {
  static let title: LocalizedStringResource = "Done or Skip Rest"
  static let isDiscoverable = false
  static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

  @Parameter(title: "Set")
  var key: String
  @Parameter(title: "Skip Rest")
  var skips: Bool

  init() {}
  init(key: String, skips: Bool) {
    self.key = key
    self.skips = skips
  }

  @MainActor
  func perform() async throws -> IntentResultContainer<Never, Never, Never, Never> {
    #if WIDGET_EXTENSION
      throw ControlError.appRequired
    #else
      _ = try await press(Wish(set: key, skips: skips))
      return .result()
    #endif
  }
}

enum WorkoutDestination: String, AppEnum {
  case today

  static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Session")
  static let caseDisplayRepresentations: [WorkoutDestination: DisplayRepresentation] = [
    .today: "Today"
  ]
}

struct OpenWorkout: OpenIntent {
  static let title: LocalizedStringResource = "Start Session"

  @Parameter(title: "Session")
  var target: WorkoutDestination

  init() { target = .today }

  @MainActor
  func perform() async throws -> IntentResultContainer<Never, Never, Never, IntentDialog> {
    #if WIDGET_EXTENSION
      throw ControlError.appRequired
    #else
      return try await StartToday().perform()
    #endif
  }
}

private enum ControlError: LocalizedError {
  case appRequired

  var errorDescription: String? {
    "Stabel could not open the workout from the widget. Open Stabel and try again."
  }
}
