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

  private func openField() {
    if app.searchFields.firstMatch.exists {
      app.searchFields.firstMatch.tap()
    } else if app.tabBars.buttons["Search"].exists {
      app.tabBars.buttons["Search"].tap()
    }
  }

  private func walk(_ mode: String) {
    app.launchArguments = ["-example", "YES", "-mode", mode]
    app.launch()
    _ = app.tabBars.buttons["Search"].waitForExistence(timeout: 20)
    app.tabBars.buttons["Search"].tap()
    let field = app.searchFields.firstMatch
    _ = field.waitForExistence(timeout: 5)
    Thread.sleep(forTimeInterval: 1)
    if app.keyboards.count == 0 { field.tap() }
    field.typeText("dune")
    state("\(mode)1 typed", app)
    close("\(mode)2")
    openField()
    state("\(mode)3 opened", app)
    close("\(mode)4")
    openField()
    let before = app.tabBars.buttons["Taste"].exists ? app.tabBars.buttons["Taste"] : app.tabBars.buttons.firstMatch
    if before.exists { before.tap() }
    state("\(mode)5 tab before", app)
    if app.tabBars.buttons["Search"].exists { app.tabBars.buttons["Search"].tap() }
    state("\(mode)6 search", app)
  }

  func testAgain() { walk("again") }
  func testRefuse() { walk("refuse") }
  func testAutomatic() { walk("automatic") }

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
    shared("Q1", "Dune", ["-forget", "YES"], answer: nil)
    shared("Q2", "Dune", [], answer: "Allow")
    shared("Q3", "Dune", [], answer: nil)
    shared("Q4", "Dune", ["-forget", "YES", "-cover", "YES"], answer: "Don\u{2019}t Allow")
    if app.alerts.buttons["Don't Allow"].exists { app.alerts.buttons["Don't Allow"].tap(); state("Q4 no", app) }
    shared("Q5", "Dune", [], answer: nil)
    app.searchFields.firstMatch.typeText("a")
    state("Q6 changed", app)
    shared("N1", "none", [], answer: nil)
    close("N2")
  }

  func testShare() {
    app.launch()
    _ = app.tabBars.buttons["Search"].waitForExistence(timeout: 20)
    app.terminate()
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    XCUIDevice.shared.system.open(URL(string: "https://example.com/")!)
    _ = safari.wait(for: .runningForeground, timeout: 20)
    Thread.sleep(forTimeInterval: 5)
    var share = safari.buttons["ShareButton"].firstMatch
    if !share.exists { share = safari.buttons["Share"].firstMatch }
    if !share.exists, safari.buttons["MoreMenuButton"].exists {
      safari.buttons["MoreMenuButton"].tap()
      Thread.sleep(forTimeInterval: 1)
      share = safari.buttons["Share"].firstMatch
    }
    guard share.exists else {
      say("S no share, buttons=\(safari.buttons.allElementsBoundByIndex.prefix(25).map { "\($0.identifier)/\($0.label)" })")
      return
    }
    share.tap()
    Thread.sleep(forTimeInterval: 4)
    let cell = safari.cells["Backrow"].firstMatch
    if !cell.exists {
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
