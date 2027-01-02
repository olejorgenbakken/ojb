import Foundation
import Testing

@testable import Driving

/// The text of the app, with what is left to fill in replaced by invented words.
private func text() throws -> String {
  let file = URL(filePath: #filePath).appending(path: "../../../ios/store/privacy.md").standardized
  return try String(contentsOf: file, encoding: .utf8)
}

@Test func thePrivacyPageIsHiddenWhileSomethingIsLeftToFillIn() {
  #expect(Privacy("- {eye} Seen: By [name].") == nil)
  #expect(Privacy("- {eye} [Apple](https://www.apple.com)") != nil)
}

@Test func thePrivacyTextIsShownAsLinesAndGroups() throws {
  let filled = try text().replacing("[address]", with: "Street 1").replacing("[E-mail service]", with: "Post")
  let page = try #require(Privacy(filled))
  #expect(page.answer.items.count == 4 && page.answer.lines.isEmpty)
  #expect(page.groups.map(\.name) == ["On the device", "What is shared", "Crash reports", "More information"])
  #expect(page.groups[0].parts.map(\.name) == ["What is kept", "Read, and not kept", "Deleting"])
  #expect(page.groups[2].items.last?.link == "https://www.apple.com/legal/privacy/")
  // Nothing is lost on the way: a line that is not an item is a paragraph.
  let all = page.groups.flatMap { [$0] + $0.parts } + [page.answer]
  let shown = all.reduce(0) { $0 + $1.items.count + $1.lines.count }
  #expect(shown == filled.split(separator: "\n").count { !$0.hasPrefix("#") })
  #expect(all.flatMap(\.lines).allSatisfy { !$0.hasPrefix("- ") })
}
