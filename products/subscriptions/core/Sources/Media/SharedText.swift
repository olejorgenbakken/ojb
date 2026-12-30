import Foundation

extension Shared {
  /// The first address in a text that is about a title.
  public init?(text: String) {
    for address in text.matches(of: /https?:\/\/[^\s<>"]+/.ignoresCase()) {
      if let found = URL(string: String(address.0)).flatMap({ Shared($0) }) {
        self = found
        return
      }
    }
    return nil
  }

  /// A name to suggest from a text without such an address, for a person to read before it is searched for. A
  /// long text is not a name.
  ///
  /// "The Film" from "The Film | A Shop", since the name of the site stands last in the title of a page.
  public static func name(in text: String) -> String? {
    let words = text.replacing(/https?:\/\/[^\s<>"]+/.ignoresCase(), with: " ")
      .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    guard words.count <= 80 else { return nil }
    let first = words.split(separator: /\s[|–—·\-]\s/, maxSplits: 1).first.map(String.init) ?? words
    let name = first.trimmingCharacters(in: CharacterSet(charactersIn: " \"“”«»:,.-|"))
    return name.isEmpty ? nil : name
  }

  /// A name to suggest from the lines in a picture, such as a poster. The title is usually the largest, and can
  /// be on more than one line.
  ///
  /// - Parameter lines: from the top, and how tall each is.
  public static func name(in lines: [(text: String, height: Double)]) -> String? {
    let lines = lines.filter {
      $0.text.count(where: \.isLetter) > 1 || $0.text.contains(/[0-9]{2}/)
    }
    guard let tallest = lines.max(by: { $0.height < $1.height }) else { return nil }
    let large = lines.filter { $0.height > tallest.height * 0.7 }.map(\.text)
    return name(in: large.joined(separator: " ")) ?? name(in: tallest.text)
  }
}
