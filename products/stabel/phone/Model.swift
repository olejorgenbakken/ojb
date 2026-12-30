import SwiftUI

@Observable final class Model {
  static let shared = Model()
  var training = false
  var shortcut = 0
  var shortcutNeedsWelcome = false
  var shortcutNeedsSession = false
  var shortcutProblem: String?
  var foodShortcut = false
  /// Everything was deleted, so the welcome comes when Settings is closed.
  var beginsAgain = false
  var welcomes = false
  /// The tab to go to.
  var page: Page?
  /// What is open on top of Training. Today opens the page for sleep there.
  var trainingPath = NavigationPath()
  func openSleep() {
    trainingPath = NavigationPath([Place.sleep])
    page = .training
  }
}
