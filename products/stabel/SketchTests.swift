import XCTest

// Only on the branch of the pictures of issues 162 and 651. All the data in them is made up.
final class SketchTests: XCTestCase {
  @MainActor private func capture(_ name: String) {
    sleep(2)
    let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    image.name = "sketch_" + name
    image.lifetime = .keepAlways
    add(image)
  }

  @MainActor private func library(_ app: XCUIApplication) {
    app.launchArguments = [
      "-example", "YES", "-quiet", "YES", "-tab", "training", "-library", "all",
    ]
    app.launch()
    XCTAssert(app.navigationBars["Exercises"].waitForExistence(timeout: 90), "No library")
    sleep(4)
  }

  @MainActor private func barbell(_ app: XCUIApplication) {
    app.navigationBars.buttons["Filter"].firstMatch.tap()
    let equipment = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Equipment'"))
      .firstMatch
    var tries = 0
    while !(equipment.exists && equipment.isHittable), tries < 4 {
      app.swipeUp()
      tries += 1
    }
    equipment.tap()
    app.buttons["Barbell"].firstMatch.tap()
    app.navigationBars["Filter"].buttons.element(boundBy: 1).tap()
    sleep(2)
  }

  @MainActor private func field(_ app: XCUIApplication) -> XCUIElement {
    let field = app.searchFields.firstMatch
    if !field.waitForExistence(timeout: 3) {
      let button = app.navigationBars.buttons["Search"].firstMatch
      if button.exists { button.tap() } else { app.swipeDown() }
    }
    return field
  }

  @MainActor private func state(_ app: XCUIApplication, _ at: String) {
    let field = app.searchFields.firstMatch
    let value = field.exists ? String(describing: field.value) : "closed"
    let labels = app.buttons.allElementsBoundByIndex.prefix(40).map(\.label)
    print("SKETCH \(at): field \(value), buttons \(labels)")
  }

  /// A search that finds nothing, with a filter on, and whether each of them can be cleared.
  @MainActor func testExercises() {
    let app = XCUIApplication()
    for (mode, appearance) in [("light", XCUIDevice.Appearance.light), ("dark", .dark)] {
      XCUIDevice.shared.appearance = appearance
      library(app)
      barbell(app)
      let search = field(app)
      XCTAssert(search.waitForExistence(timeout: 10), "No search field")
      search.tap()
      search.typeText("zzzz")
      capture("\(mode)-162-1typing")
      search.typeText("\n")
      capture("\(mode)-162-2nothing")
      state(app, "\(mode) nothing")
      app.swipeUp()
      capture("\(mode)-162-3scrolled")
      state(app, "\(mode) scrolled")
      app.swipeDown()
      app.swipeDown()
      let clear = app.buttons["Clear filter"].firstMatch
      if clear.waitForExistence(timeout: 5), clear.isHittable {
        clear.tap()
        capture("\(mode)-162-4filter-cleared")
        state(app, "\(mode) filter cleared")
      } else {
        XCTFail("The filter cannot be cleared, \(mode)")
      }
      let close = app.buttons.matching(
        NSPredicate(format: "label IN {'Close', 'Cancel', 'close'}")
      ).firstMatch
      if close.waitForExistence(timeout: 5) {
        close.tap()
        capture("\(mode)-162-5closed")
        state(app, "\(mode) closed")
      } else {
        XCTFail("No button closes the search, \(mode)")
      }
      app.terminate()
    }
  }
}
