import XCTest

// Only on the branch of the pictures of issue 739. All the training in them is made up.
final class SketchTests: XCTestCase {
  private let largest = [
    "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
  ]

  @MainActor private func capture(_ name: String) {
    sleep(2)
    let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    image.name = "sketch_" + name
    image.lifetime = .keepAlways
    add(image)
  }

  @MainActor private func open(_ app: XCUIApplication, _ extra: [String]) {
    app.launchArguments = ["-example", "YES", "-quiet", "YES", "-tab", "training"] + extra
    app.launch()
    XCTAssert(app.buttons["Start"].firstMatch.waitForExistence(timeout: 90), "No card")
    sleep(3)
  }

  @MainActor func testCard() {
    let app = XCUIApplication()
    // The script sets light or dark, and puts it in front of each name.
    for (size, extra) in [("normal", [String]()), ("largest", largest)] {
      open(app, extra)
      capture("\(size)-1card")
      if size == "largest" {
        app.swipeUp()
        capture("\(size)-2below")
      }
      let more = app.buttons["More"].firstMatch
      if more.exists {
        more.tap()
        capture("\(size)-3more")
        let time = app.buttons.matching(NSPredicate(format: "label ENDSWITH ' min'")).firstMatch
        if time.waitForExistence(timeout: 5) {
          time.tap()
          capture("\(size)-4time")
        } else {
          XCTFail("No time in More, \(size)")
        }
      }
      app.terminate()
    }
  }

  /// While a session is on, More has only the place.
  @MainActor func testDuringSession() {
    XCUIDevice.shared.appearance = .light
    let app = XCUIApplication()
    open(app, [])
    app.buttons["Start"].firstMatch.tap()
    let anyway = app.buttons["Start without swapping"]
    if anyway.waitForExistence(timeout: 3) { anyway.tap() }
    let hide = app.buttons["Hide"].firstMatch
    XCTAssert(hide.waitForExistence(timeout: 30), "The session did not open")
    hide.tap()
    capture("light-normal-4session")
    let more = app.buttons["More"].firstMatch
    if more.exists {
      more.tap()
      capture("light-normal-5session-more")
    }
  }
}
