import AppIntents
import Foundation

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
