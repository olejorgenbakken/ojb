import Foundation

extension Shared {
  /// So that a text of several megabytes does not hold the share sheet.
  private static let longest = 100_000

  /// What to put in the field in Search for what another app shared: the address of one title or person, which can be
  /// looked up, and otherwise words, which can be private.
  ///
  /// - Parameter texts: addresses, and the title of the page or the text that came with them.
  public static func field(for texts: [String]) -> String? {
    let addresses = texts.flatMap(addresses)
    var words: String?
    for address in addresses {
      switch Shared(address) {
      case .imdb, .tmdb, .tmdbPerson, .trakt, .traktPerson:
        var parts = URLComponents(url: address, resolvingAgainstBaseURL: false)
        parts?.user = nil
        parts?.password = nil
        parts?.query = nil
        parts?.fragment = nil
        return parts?.string
      // A name can be several titles, or an address, which would be looked up at once.
      case .words(let text), .article(let text): words = words ?? name(in: text)
      case nil: continue
      }
    }
    return words ?? texts.lazy.compactMap { name(in: $0) }.first
      ?? addresses.lazy.compactMap(readableName).first
  }

  /// "example.com" from the first address in the texts, to say where no title was found.
  public static func site(in texts: [String]) -> String? {
    texts.lazy.flatMap(addresses).compactMap { $0.host()?.lowercased() }
      .map { String($0.trimmingPrefix("www.")) }.first { !$0.isEmpty }
  }

  /// Without the end of the sentence they stand in. Only the beginning of a very long text is read.
  private static func addresses(in text: String) -> [URL] {
    let beginning = text.prefix(longest)
    return beginning.matches(of: /https?:\/\/[^\s<>"]+/.ignoresCase()).compactMap { match in
      // One that is cut can be the address of another title.
      if match.range.upperBound == beginning.endIndex, beginning.endIndex < text.endIndex {
        return nil
      }
      var address = match.0
      // A bracket that began before the address is not a part of it.
      let hasBracket = address.contains("(")
      while let last = address.last, ".,;:!?]".contains(last) || last == ")" && !hasBracket {
        address.removeLast()
      }
      return URL(string: String(address))
    }
  }

  /// "the film" from "/film/the-film/80192098?a=b": the last part of the path with two words or more. A number and a
  /// token are not words, and what stands after the path is never read. The page is not opened.
  private static func readableName(in address: URL) -> String? {
    address.pathComponents.reversed().lazy.compactMap { part in
      let words = part.prefix { $0 != "." }.split { "-_+ ".contains($0) }
      guard words.count > 1, words.contains(where: { $0.contains(where: \.isLetter) }),
        words.allSatisfy({ $0.wholeMatch(of: /\p{Lu}?[\p{Ll}\p{Lo}]*|[0-9]{1,4}/) != nil })
      else { return nil }
      return name(in: words.joined(separator: " "))
    }.first
  }

  /// A name to suggest from a text without its addresses, for a person to read before it is searched for. A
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
