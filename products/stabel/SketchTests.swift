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

  @MainActor private func library(_ app: XCUIApplication, _ extra: [String] = []) {
    app.launchArguments = [
      "-example", "YES", "-quiet", "YES", "-tab", "training", "-library", "all",
    ] + extra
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

  /// A picture, and what can be typed in or tapped, without the rows of the list.
  @MainActor private func look(_ app: XCUIApplication, _ name: String) {
    capture(name)
    let keep = ["SearchField", "TextField", "NavigationBar", "Toolbar", "Button", "TabBar"]
    for line in app.debugDescription.split(separator: "\n") {
      if keep.contains(where: { line.contains($0) }), !line.contains("Cell") {
        print("SKETCH \(name): \(line.prefix(220))")
      }
    }
  }

  @MainActor private func close(_ app: XCUIApplication) -> XCUIElement {
    app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Cancel', 'close', 'Clear text'}"))
      .firstMatch
  }

  /// The Sources page: the plan first, one study, all of them, and with the largest text.
  @MainActor func skipSources() {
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

      // Searching as a person does: pull the field down, type, and clear both again.
      library(app)
      look(app, "\(mode)-162-1library")
      barbell(app)
      look(app, "\(mode)-162-2filtered")
      app.swipeDown()
      look(app, "\(mode)-162-3pulled")
      let field = app.searchFields.firstMatch
      if field.waitForExistence(timeout: 3) {
        field.tap()
        field.typeText("zzzz\n")
        look(app, "\(mode)-162-4typed")
      }
      app.terminate()

      // With the search there from the start, in case the field cannot be reached.
      library(app, ["-find", "zzzz"])
      look(app, "\(mode)-162-5found")
      barbell(app)
      look(app, "\(mode)-162-6nothing")
      app.swipeDown()
      look(app, "\(mode)-162-7pulled")
      let clear = app.buttons["Clear filter"].firstMatch
      if clear.waitForExistence(timeout: 3), clear.isHittable {
        clear.tap()
        look(app, "\(mode)-162-8filter-cleared")
      }
      if app.searchFields.firstMatch.waitForExistence(timeout: 3) {
        app.searchFields.firstMatch.tap()
        look(app, "\(mode)-162-9field")
      }
      if close(app).waitForExistence(timeout: 3) {
        close(app).tap()
        look(app, "\(mode)-162-10cleared")
      }
      app.terminate()
    }
  }
}
