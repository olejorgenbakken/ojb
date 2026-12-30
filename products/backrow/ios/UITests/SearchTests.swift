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

  func testOpen() {
    walk("open")
    write("open10", "dune")
    tap("open11 while open", "Taste")
    tap("open12", "Search")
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

  func testAsk() {
    shared("Q1", "Dune", ["-forget", "YES"], answer: "Allow")
    shared("Q2", "Dune", [], answer: nil)
    close("Q3")
    tap("Q4", "Taste")
    shared("Q5", "Dune", ["-forget", "YES", "-cover", "YES"], answer: "Don't Allow")
    tap("Q6", "Taste")
    tap("Q6", "Search")
    write("Q7 key", "\n")
    shared("Q8", "Dune", [], answer: nil)
    write("Q9 changed", "a")
    shared("N1", "none", [], answer: nil)
    tap("N2", "Taste")
    tap("N3", "Search")
  }

  func testShare() {
    app.launch()
    _ = app.tabBars.buttons["Search"].waitForExistence(timeout: 20)
    app.terminate()
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    XCUIDevice.shared.system.open(URL(string: "https://example.com/")!)
    _ = safari.wait(for: .runningForeground, timeout: 20)
    Thread.sleep(forTimeInterval: 5)
    var share = safari.buttons["Share"].firstMatch
    let menu = safari.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'MoreMenuButton'")).firstMatch
    if !share.exists, menu.exists {
      menu.tap()
      Thread.sleep(forTimeInterval: 2)
      share = safari.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Share'")).firstMatch
    }
    guard share.exists else {
      say("S no share, all=\(safari.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Share'")).count) \(safari.buttons.allElementsBoundByIndex.prefix(40).map { "\($0.identifier)/\($0.label)" })")
      return
    }
    share.tap()
    Thread.sleep(forTimeInterval: 4)
    let cell = safari.cells["Backrow"].firstMatch
    if !cell.exists {
      say("S cells=\(safari.cells.allElementsBoundByIndex.prefix(20).map(\.label))")
      let row = safari.cells["More"].firstMatch
      if row.exists { row.tap() }
      Thread.sleep(forTimeInterval: 2)
    }
    let target = safari.descendants(matching: .any)["Backrow"].firstMatch
    guard target.exists else {
      say("S no Backrow, cells=\(safari.cells.allElementsBoundByIndex.prefix(30).map(\.label))")
      return
    }
    target.tap()
    let opened = app.wait(for: .runningForeground, timeout: 10)
    say("S opened=\(opened) sheet=\(safari.staticTexts["Open Backrow to find the title."].exists)")
    if !opened { app.activate() }
    state("S app", app)
    say("S texts=\(app.staticTexts.allElementsBoundByIndex.prefix(8).map(\.label))")
  }
}
