import Foundation
import Testing

@testable import Media

@Suite struct PrivacyTextTests {
  private let short = """
    # Privacy

    - {iphone} Kept here: All of it. Not sent.

    ## What Trakt is asked {eye}

    When.

    ### In short {eye}

    - {eye.slash} No name
    - {link} [Its page](https://example.com/a): What it does

    ### The full text {doc.text}

    It gets:

    - a number

    ## More {info.circle}

    - {envelope} Write: [address]

    The last line.
    """

  @Test func theTextIsReadAsGroups() throws {
    let text = PrivacyText(short)
    #expect(text.name == "Privacy")
    #expect(
      text.rows == [
        .init(symbol: "iphone", name: "Kept here", about: "All of it. Not sent.", link: nil)
      ])
    #expect(text.parts.map(\.name) == ["What Trakt is asked", "More"])
    let asked = try #require(text.asked)
    #expect(asked.about == "When.")
    #expect(asked.parts.map(\.symbol) == ["eye", "doc.text"])
    #expect(
      asked.parts[0].rows == [
        .init(symbol: "eye.slash", name: "No name", about: "", link: nil),
        .init(
          symbol: "link", name: "Its page", about: "What it does", link: "https://example.com/a"),
      ])
    #expect(asked.parts[1].lines == ["It gets:", "a number"])
    #expect(text.parts[1].lines == ["The last line."])
  }

  @Test func whatIsNotDecidedKeepsThePageAway() {
    #expect(!PrivacyText(short).isWhole)
    #expect(
      PrivacyText(short.replacing("[address]", with: "[a@example.com](mailto:a@example.com)"))
        .isWhole)
    #expect(!PrivacyText("").isWhole)
  }

  /// Each line stands somewhere, and what Settings opens is there with nothing left to decide.
  @Test func theRealTextIsWhole() throws {
    let file = URL(filePath: #filePath)
      .appending(path: "../../../../../backrow/ios/store/privacy.md").standardized
    let written = try String(contentsOf: file, encoding: .utf8)
    let text = PrivacyText(written)
    func all(_ part: PrivacyText) -> [String] {
      part.rows.map(\.name) + part.lines + part.parts.flatMap { [$0.name] + all($0) }
    }
    #expect(all(text).count == written.split(separator: "\n").count - 1)
    #expect(all(text).allSatisfy { !$0.contains(/[{}]|^#/) })
    let asked = try #require(text.asked)
    #expect(all(asked).allSatisfy { !$0.contains("[") })
    // A page with only text has some, and one with parts has a line under its name.
    for group in text.parts where !group.parts.isEmpty {
      #expect(!group.about.isEmpty)
      // Such a row goes one page back, and that is Settings only from the first page.
      #expect(group.parts.flatMap(\.rows).allSatisfy { $0.link?.hasPrefix("backrow:") != true })
      #expect(group.parts.allSatisfy { $0.rows.isEmpty != $0.lines.isEmpty })
    }
  }
}
