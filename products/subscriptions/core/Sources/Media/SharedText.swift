import Foundation

extension Shared {
  /// So that a text of several megabytes does not hold the share sheet.
  private static let longest = 100_000

  /// The first address in a text that is about a title, and otherwise the first of an article. Only the
  /// beginning of a very long text is read.
  public init?(text: String) {
    let beginning = text.prefix(Self.longest)
    var article: Shared?
    for match in beginning.matches(of: /https?:\/\/[^\s<>"]+/.ignoresCase()) {
      // One that is cut can be the address of another title.
      if match.range.upperBound == beginning.endIndex, beginning.endIndex < text.endIndex { break }
      var address = match.0
      let hasBracket = address.contains("(")
      // The end of a sentence is not a part of it, and neither is a bracket that began before it.
      while let last = address.last,
        ".,;:!?]".contains(last) || last == ")" && !hasBracket
      { address.removeLast() }
      switch URL(string: String(address)).flatMap({ Shared($0) }) {
      case .article(let name)?: article = article ?? .article(name)
      case let title?:
        self = title
        return
      case nil: continue
      }
    }
    guard let article else { return nil }
    self = article
  }

  /// A name to suggest from a text without such an address, for a person to read before it is searched for. A
  /// long text is not a name, and what looks like an address is left out, since it can say something private.
  ///
  /// "The Film" from "The Film | A Shop", since the name of the site stands last in the title of a page.
  public static func name(in text: String) -> String? {
    guard text.utf8.count <= longest else { return nil }
    let words = text.replacing(/https?:\/\/[^\s<>"]+/.ignoresCase(), with: " ")
      .split(whereSeparator: \.isWhitespace).filter { !looksLikeAddress($0) }
      .joined(separator: " ")
    guard words.count <= 80 else { return nil }
    let first = words.split(separator: /\s[|–—·\-]\s/, maxSplits: 1).first.map(String.init) ?? words
    let name = first.trimmingCharacters(in: CharacterSet(charactersIn: " \"“”«»:,.-|"))
    return name.contains { $0.isLetter || $0.isNumber } ? name : nil
  }

  /// "example.com/a", "10.0.0.1", "app://a", "a?b=c" and an e-mail address, but not "S.W.A.T.", "Vol.2" or "9/11".
  /// "Mr.Robot" without a space looks like one too.
  private static func looksLikeAddress(_ word: Substring) -> Bool {
    word.contains(/:\/\/|[^.]\.\p{L}{2}|[0-9](\.[0-9]+){3}|[?&#][^?&#=]*=/)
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
