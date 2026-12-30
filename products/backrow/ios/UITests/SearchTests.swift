import XCTest

/// Thrown away after one run. What is said fails on purpose, and comes out in the check at GitHub.
final class SearchTests: XCTestCase {
  let app = XCUIApplication()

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
    if !field.exists { app.swipeDown() }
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

  private func cover(_ name: String, _ cover: String, wait: String, late: String) {
    for turn in 1...4 {
      app.launchArguments = ["-example", "YES", "-fake", "Dune", "-forget", "YES", "-cover", cover, "-wait", wait, "-late", late]
      app.launch()
      Thread.sleep(forTimeInterval: 8)
      let told = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'asking'")).firstMatch
      say("\(name)\(turn) alerts=\(app.alerts.count) field=\(app.searchFields.count) keys=\(app.keyboards.count) told=\(told.exists ? told.label : "")")
    }
  }
  func testA() { cover("A plain", "NO", wait: "700", late: "0") }
  func testB() { cover("B cover", "YES", wait: "700", late: "0") }
  func testC() { cover("C cover wait 1500", "YES", wait: "1500", late: "0") }
  func testD() { cover("D cover late 700 wait 1400", "YES", wait: "1400", late: "700") }
  func testE() { cover("E cover late 700 wait 2000", "YES", wait: "2000", late: "700") }
}
