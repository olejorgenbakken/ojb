import UIKit
import XCTest

/// Thrown away after one run. What is said fails on purpose, and comes out in the check at GitHub.
final class SearchTests: XCTestCase {
  var app = XCUIApplication()

  override func setUp() { continueAfterFailure = true }

  private func say(_ text: String) { XCTFail("UI \(text)") }

  private func state(_ step: String, _ app: XCUIApplication) {
    Thread.sleep(forTimeInterval: 2)
    let bars = app.navigationBars.allElementsBoundByIndex.map(\.identifier)
    let field = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch : app.textFields.firstMatch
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


  private func tree(_ step: String) {
    let lines = app.debugDescription.split(separator: "\n").filter { line in
      ["Search", "NavigationBar", "Scan", "Close"].contains { line.contains($0) }
    }
    say("\(step) tree=\(lines.prefix(12).map { $0.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "0x[0-9a-f]+, ", with: "", options: .regularExpression) }.joined(separator: " | "))")
  }
  /// The top of the screen, small enough for the check.
  private func picture(_ step: String) {
    let whole = XCUIScreen.main.screenshot().image
    let width = 260.0, size = CGSize(width: width, height: 200)
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
      whole.draw(in: CGRect(x: 0, y: 0, width: width, height: width * whole.size.height / whole.size.width))
    }
    say("PIC \(step) \(small.jpegData(compressionQuality: 0.3)!.base64EncodedString())")
  }
  private func told(_ step: String) {
    let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'told'")).firstMatch
    say("\(step) \(text.exists ? text.label : "no told")")
  }
  private func start(_ mode: String) {
    app = XCUIApplication(bundleIdentifier: "ojb.stabel")
    app.launchArguments = ["-example", "YES", "-mode", mode]
    app.launch()
    _ = tab("Search").waitForExistence(timeout: 20)
    tap("\(mode)1", "Search")
    tree("\(mode)1")
    picture("\(mode)1")
    tap("\(mode)2 again", "Search")
    told("\(mode)2")
    tree("\(mode)2")
    picture("\(mode)2")
    if app.buttons["Continue"].exists { app.buttons["Continue"].tap() }
    if app.keyboards.count > 0 { app.typeText("bench"); state("\(mode)3 typed", app) }
    close("\(mode)4")
    tap("\(mode)5", "Search")
    if app.keyboards.count > 0 { app.typeText("bench\n"); state("\(mode)6 key", app) }
    tap("\(mode)7", "Plan")
    tap("\(mode)8", "Search")
    close("\(mode)8")
    let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'bench press'")).firstMatch
    if row.exists { row.tap(); state("\(mode)9 pushed", app) } else { say("\(mode)9 no row") }
    tap("\(mode)10 pushed", "Search")
    told("\(mode)10")
    if app.keyboards.count == 0 { tap("\(mode)11", "Search"); told("\(mode)11") }
    close("\(mode)12")
    app.swipeUp()
    state("\(mode)13 scrolled", app)
    tree("\(mode)13")
  }
  func testPrincipal() { start("principal") }
  func testItem() { start("item") }
  func testDrawer() { start("drawer") }
  func testOwn() { start("own") }
}
