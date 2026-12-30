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
    Thread.sleep(forTimeInterval: 10)
    state("\(step) shared", app)
    guard let answer else { return }
    let button = app.alerts.buttons[answer].firstMatch
    guard button.exists else { return say("\(step) no \(answer)") }
    button.tap()
    Thread.sleep(forTimeInterval: 2)
    state("\(step) \(answer)", app)
  }

  func testAsk() {
    shared("Q1", "Dune", ["-forget", "YES", "-cover", "YES"], answer: "Don't Allow")
    write("Q2 key", "\n")
    shared("Q3", "Dune", [], answer: nil)
    write("Q4 changed", "a")
    shared("Q5", "Dune", ["-forget", "YES", "-cover", "YES"], answer: "Allow")
    close("Q6")
    tap("Q7", "Taste")
    shared("Q8", "Dune", ["-cover", "YES"], answer: nil)
  }

  /// Something is shared while another page is open in Search.
  func testPushed() {
    for forget in ["YES", "NO"] {
      app.launchArguments = ["-example", "YES", "-fake", "Dune", "-forget", forget]
      app.launch()
      tab("Search").tap()
      let row = app.staticTexts["Describe a film or series"].firstMatch
      if row.waitForExistence(timeout: 2) { row.tap() }
      say("P\(forget) before page=\(app.navigationBars.allElementsBoundByIndex.map(\.identifier))")
      Thread.sleep(forTimeInterval: 10)
      state("P\(forget)", app)
      if app.alerts.buttons["Allow"].exists { app.alerts.buttons["Allow"].tap(); state("P\(forget) Allow", app) }
    }
  }
}
