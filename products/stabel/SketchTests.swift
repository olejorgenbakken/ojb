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

  /// The Sources page: the plan first, one study, all of them, and with the largest text.
  @MainActor func testSources() {
    let app = XCUIApplication()
    let large = [
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    for (mode, appearance, extra) in [
      ("light", XCUIDevice.Appearance.light, [String]()), ("dark", .dark, []),
      ("large", .light, large),
    ] {
      XCUIDevice.shared.appearance = appearance
      app.launchArguments =
        ["-example", "YES", "-quiet", "YES", "-tab", "training", "-library", "all", "-sources", "YES"]
        + extra
      app.launch()
      XCTAssert(app.navigationBars["Sources"].waitForExistence(timeout: 90), "No sources, \(mode)")
      sleep(4)
      capture("\(mode)-651-1top")
      app.swipeUp()
      capture("\(mode)-651-2more")
      app.swipeDown()
      app.swipeDown()
      let study = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ten sets'"))
        .firstMatch
      if study.waitForExistence(timeout: 3), study.isHittable {
        study.tap()
        capture("\(mode)-651-3study")
        app.navigationBars.buttons.element(boundBy: 0).tap()
      }
      let food = app.buttons["Food and health"].firstMatch
      if food.exists {
        if !food.isHittable { app.swipeUp() }
        food.tap()
        capture("\(mode)-651-4food")
        app.navigationBars.buttons.element(boundBy: 0).tap()
      }
      let all = app.buttons["All studies and credits"].firstMatch
      if all.waitForExistence(timeout: 3) {
        var tries = 0
        while !all.isHittable, tries < 6 {
          app.swipeUp()
          tries += 1
        }
        all.tap()
        capture("\(mode)-651-5all")
        for page in 1...(mode == "large" ? 4 : 2) {
          app.swipeUp()
          app.swipeUp()
          capture("\(mode)-651-6all-\(page)")
        }
      }
      app.terminate()
    }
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
