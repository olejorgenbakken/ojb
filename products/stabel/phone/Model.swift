import SwiftUI

@Observable final class Model {
  static let shared = Model()
  var training = false
  var shortcut = 0
  var shortcutNeedsWelcome = false
  var shortcutNeedsSession = false
  var shortcutProblem: String?
  var foodShortcut = false
  /// The tab to go to.
  var page: Page?
  /// What is open on top of Training. A widget and Today open pages there.
  var trainingPath = NavigationPath()
  func openRecovery() {
    trainingPath = NavigationPath([Place.recovery])
    page = .training
  }
}
