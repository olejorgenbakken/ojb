import Foundation

extension Shared {
  /// If it is about one title, and not words that can find several.
  public var isExact: Bool { if case .words = self { false } else { true } }

  /// What a text that was shared can be searched for as: the first address in it that is about a title, or
  /// the text itself when it is short. A long one can say something private, and is not sent.
  public init?(text: String) {
    let addresses = text.matches(of: /https?:\/\/[^\s<>"]+/.ignoresCase())
    for address in addresses {
      if let found = URL(string: String(address.0)).flatMap({ Shared($0) }) {
        self = found
        return
      }
    }
    let rest = text.replacing(/https?:\/\/[^\s<>"]+/.ignoresCase(), with: " ")
    guard let name = Self.name(in: rest) else { return nil }
    self = .words(name)
  }

  /// What to search for from the lines in a picture, such as a poster, the best first.
  ///
  /// - Parameter lines: from the top, and how tall each is.
  public static func names(in lines: [(text: String, height: Double)]) -> [String] {
    let lines = lines.filter {
      $0.text.count(where: \.isLetter) > 1 || $0.text.contains(/[0-9]{2}/)
    }
    let tallest = lines.map(\.height).max() ?? 0
    // A title can be on more than one line.
    let large = lines.filter { $0.height > tallest * 0.7 }.map(\.text).joined(separator: " ")
    var names: [String] = []
    for text in [large] + lines.sorted(by: { $0.height > $1.height }).map(\.text) {
      if let name = name(in: text), !names.contains(name) { names.append(name) }
    }
    return Array(names.prefix(3))
  }

  /// "The Film" from "The Film | A Shop". The name of the site stands last in the title of a page.
  private static func name(in text: String) -> String? {
    let words = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    let first = words.split(separator: /\s[|–—·\-]\s/, maxSplits: 1).first.map(String.init) ?? words
    let name = first.trimmingCharacters(in: CharacterSet(charactersIn: " \"“”«»:,.-|"))
    return name.isEmpty || name.count > 80 ? nil : name
  }
}
