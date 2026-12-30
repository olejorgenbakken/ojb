import XCTest

/// Thrown away after one run. What is said fails on purpose, and comes out in the check at GitHub.
final class SearchTests: XCTestCase {
  var app = XCUIApplication()

  override func setUp() { continueAfterFailure = true }

  private func say(_ text: String) { XCTFail("UI \(text)") }

  private func state(_ step: String, _ app: XCUIApplication) {
    Thread.sleep(forTimeInterval: 2)
    let bars = app.navigationBars.allElementsBoundByIndex.map(\.identifier)
    let field = app.searchFields.firstMatch
    let isThere = field.exists
    let focus = isThere ? (field.value(forKey: "hasKeyboardFocus") as? Bool ?? false) : false
    let tabs = app.tabBars.buttons.allElementsBoundByIndex.map { "\($0.label)\($0.isSelected ? "*" : "")" }
    say("\(step): page=\(bars) field=\(isThere) focus=\(focus) text=\(isThere ? field.value as? String ?? "" : "") keys=\(app.keyboards.count) tabs=\(tabs) alerts=\(app.alerts.allElementsBoundByIndex.map(\.label)) texts=\(app.staticTexts.allElementsBoundByIndex.prefix(7).map(\.label))")
  }

  private func close(_ step: String) {
    let names = ["Close", "Cancel", "close", "Dismiss", "Close search", "Dismiss search"]
    for name in names where app.buttons[name].firstMatch.exists {
      app.buttons[name].firstMatch.tap()
      state("\(step) x[\(name)]", app)
      return
    }
    say("\(step) no x, buttons=\(app.buttons.allElementsBoundByIndex.prefix(25).map(\.label))")
  }

  private func tab(_ name: String) -> XCUIElement {
    let one = app.tabBars.buttons[name].firstMatch
    return one.exists ? one : app.buttons[name].firstMatch
  }

  private func tap(_ step: String, _ name: String) {
    let one = tab(name)
    if one.exists, one.isHittable { one.tap(); state("\(step) tab \(name)", app) } else { say("\(step) no tab \(name)") }
  }

  private func openField(_ step: String) {
    let field = app.searchFields.firstMatch
    if field.exists, field.isHittable { field.tap(); state("\(step) field tapped", app) } else { tap("\(step) no field,", "Search") }
  }

  /// The words that teach the keyboard lie over it the first time.
  private func write(_ step: String, _ text: String) {
    let field = app.searchFields.firstMatch
    guard field.waitForExistence(timeout: 5) else { return say("\(step) no field, all=\(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'search' OR label CONTAINS 'Titles' OR placeholderValue != nil")).allElementsBoundByIndex.prefix(12).map { "\($0.elementType.rawValue)/\($0.label)/\($0.isHittable)" })") }
    field.tap()
    Thread.sleep(forTimeInterval: 1)
    if app.buttons["Continue"].exists { app.buttons["Continue"].tap() }
    field.typeText(text)
    state("\(step) written", app)
  }

  private func walk(_ mode: String) {
    app.launchArguments = ["-example", "YES", "-mode", mode]
    app.launch()
    _ = tab("Search").waitForExistence(timeout: 20)
    tap("\(mode)1", "Search")
    write("\(mode)2", "dune")
    close("\(mode)3")
    tap("\(mode)4", "Taste")
    tap("\(mode)5", "Search")
    write("\(mode)6", "dune\n")
    tap("\(mode)7 with words", "Taste")
    tap("\(mode)8 with words", "Search")
    close("\(mode)9")
  }

  private func tree(_ step: String) {
    let lines = app.debugDescription.split(separator: "\n").filter { line in
      ["Search", "TabBar", "Toolbar", "TextField", "NavigationBar"].contains { line.contains($0) }
    }
    say("\(step) tree=\(lines.prefix(14).map { $0.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "0x[0-9a-f]+, ", with: "", options: .regularExpression) }.joined(separator: " | "))")
  }

  /// Where the field is, and what brings it out.
  private func look(_ mode: String) {
    _ = tab("Search").waitForExistence(timeout: 20)
    tap("\(mode)1", "Search")
    tree("\(mode)1")
    if !app.searchFields.firstMatch.exists {
      tap("\(mode)2 again", "Search")
      tree("\(mode)2 again")
    }
    if !app.searchFields.firstMatch.exists {
      app.swipeDown()
      tree("\(mode)3 down")
    }
    guard app.searchFields.firstMatch.exists else { return }
    write("\(mode)4", "dune")
    close("\(mode)5")
    tap("\(mode)6", "Taste")
    tap("\(mode)7", "Plan")
  }

  private func start(_ mode: String) {
    app.launchArguments = ["-example", "YES", "-mode", mode]
    app.launch()
    look(mode)
  }

  func testOpen() { start("open") }
  func testDrawer() { start("drawer") }
  func testBottom() { start("bottom") }
  func testStabel() {
    app = XCUIApplication(bundleIdentifier: "ojb.stabel")
    app.launchArguments = ["-example", "YES"]
    app.launch()
    Thread.sleep(forTimeInterval: 5)
    state("stabel0", app)
    look("stabel")
  }

  private func shared(_ step: String, _ text: String, _ more: [String], answer: String?) {
    app.launchArguments = ["-example", "YES", "-fake", text] + more
    app.launch()
    Thread.sleep(forTimeInterval: 7)
    state("\(step) shared", app)
    guard let answer else { return }
    let button = app.alerts.buttons[answer].firstMatch
    guard button.exists else { return say("\(step) no \(answer)") }
    button.tap()
    Thread.sleep(forTimeInterval: 2)
    state("\(step) \(answer)", app)
  }

}
