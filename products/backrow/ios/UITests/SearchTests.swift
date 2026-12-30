import UIKit
import XCTest

/// Thrown away after one run. What is said fails on purpose, and comes out in the check at GitHub.
final class SearchTests: XCTestCase {
  var app = XCUIApplication()
  var lines: [String] = []
  override func setUp() { continueAfterFailure = true }
  override func tearDown() {
        XCTFail("UI \(name) \(lines.joined(separator: " ¦ "))")
  }
  private func say(_ text: String) { lines.append(text) }
  private var field: XCUIElement { app.searchFields.firstMatch }
  private func state(_ step: String) {
    Thread.sleep(forTimeInterval: 1.5)
    if app.buttons["Continue"].exists { app.buttons["Continue"].tap() }
    let isThere = field.exists
    let bar = app.navigationBars.firstMatch
    let tabs = app.tabBars.buttons.allElementsBoundByIndex.filter(\.isSelected).map(\.label)
    say("\(step): page=\(bar.exists ? bar.identifier : "none") field=\(isThere ? "\(field.frame.integral)" : "no") focus=\(isThere && (field.value(forKey: "hasKeyboardFocus") as? Bool ?? false)) text=\(isThere ? field.value as? String ?? "" : "") keys=\(app.keyboards.count) tab=\(tabs) alert=\(app.alerts.firstMatch.exists) \(app.buttons["Scan"].exists ? "Scan " : "")\(app.buttons["Close"].exists ? "x " : "")\(app.buttons["Clear text"].exists ? "clear " : "") \(app.cells.allElementsBoundByIndex.prefix(3).map { String(($0.staticTexts.firstMatch.exists ? $0.staticTexts.firstMatch.label : "").prefix(24)) })")
  }
  private func tap(_ step: String, _ name: String) {
    let one = app.tabBars.buttons[name].firstMatch
    if one.exists, one.isHittable { one.tap(); state("\(step) \(name)") } else { say("\(step) no \(name)") }
  }
  private func press(_ step: String, _ name: String) {
    let one = app.buttons[name].firstMatch
    if one.exists { one.tap(); state("\(step) [\(name)]") } else { say("\(step) no [\(name)]") }
  }
  private func type(_ step: String, _ text: String) {
    guard app.keyboards.count > 0 else { return say("\(step) no keyboard") }
    app.typeText(text)
    state("\(step) typed")
  }
  private func picture(_ step: String) {
    let whole = XCUIScreen.main.screenshot().image
    let size = CGSize(width: 200, height: 435)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in whole.draw(in: CGRect(origin: .zero, size: size)) }
    XCTFail("UI PIC \(step) \(small.jpegData(compressionQuality: 0.25)!.base64EncodedString())")
  }
  private func start(_ id: String, _ more: [String] = []) {
    app = XCUIApplication(bundleIdentifier: id)
    app.launchArguments = ["-example", "YES"] + more
    app.launch()
    _ = app.tabBars.buttons["Search"].waitForExistence(timeout: 20)
  }
  private func walk(_ id: String, _ other: String, _ words: String, _ row: String) {
    start(id)
    tap("1", "Search")
    tap("2", "Search")
    type("3", words)
    press("4", "Close")
    tap("5", "Search")
    type("6 key", words + "\n")
    tap("7 with words", "Search")
    type("8 key", "\n")
    tap("9", other)
    tap("10", "Search")
    press("11", "Close")
    let cell = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
    if cell.exists { cell.tap(); state("12 pushed") } else { say("12 no row") }
    tap("13 pushed", "Search")
    press("14", "Close")
    app.swipeUp()
    state("15 scrolled")
    say("16 buttons \(app.tabBars.buttons.allElementsBoundByIndex.map(\.label)) \(app.tabBars.firstMatch.exists)")
    app.buttons.matching(NSPredicate(format: "label == 'Search'")).allElementsBoundByIndex.last?.tap()
    state("16 after scroll")
    if app.keyboards.count == 0 { tap("16 once more", "Search") }
    app.swipeUp()
    state("17 scrolled while open")
    tap("18", other)
  }
  private func shared(_ step: String, _ more: [String], answer: String?) {
    start("ojb.backrow", ["-fake", "Dune"] + more)
    Thread.sleep(forTimeInterval: 9)
    state("\(step) shared")
    if let answer {
      let button = app.alerts.buttons[answer].firstMatch
      if button.exists { button.tap(); state("\(step) \(answer)") } else { say("\(step) no \(answer)") }
    }
  }
  private func keys(_ id: String) {
    start(id)
    tap("1", "Search")
    app.typeKey("f", modifierFlags: .command)
    state("2 cmd f")
    if app.keyboards.count == 0 { tap("3", "Search") }
    app.typeText("bench")
    app.typeKey(.escape, modifierFlags: [])
    state("4 escape")
    app.typeKey("f", modifierFlags: .command)
    state("5 cmd f")
  }
  func testKeysStabel() { keys("ojb.stabel") }
  func testKeysBackrow() { keys("ojb.backrow") }
  func testNo() {
    shared("Q1", ["-forget", "YES"], answer: "Don't Allow")
    if app.keyboards.count == 0 { field.tap(); state("Q2 tapped") }
    type("Q3 key", "\n")
  }
  func testLarge() {
    let large = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    start("ojb.stabel", large)
    tap("1", "Search")
    picture("s1large")
    tap("2", "Search")
    type("3", "bench")
    picture("s2large")
    start("ojb.backrow", large)
    tap("4", "Search")
    picture("b1large")
  }
  func testPad() {
    app = XCUIApplication(bundleIdentifier: "ojb.backrow")
    app.launchArguments = ["-example", "YES"]
    app.launch()
    let one = app.buttons["Search"].firstMatch
    _ = one.waitForExistence(timeout: 20)
    one.tap()
    state("1")
    app.buttons["Search"].firstMatch.tap()
    state("2")
    if app.keyboards.count > 0 { app.typeText("dune"); state("3 typed") }
    press("4", "Close")
    picture("pad")
  }
}
