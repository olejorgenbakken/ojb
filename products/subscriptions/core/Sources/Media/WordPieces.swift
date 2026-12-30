import Foundation

/// Text as the numbers that the language model reads. Core ML has nothing for it.
struct WordPieces: Sendable {
  private let numbers: [String: Int32]
  private let unknown, first, last: Int32

  /// The words in the order of their numbers, one on each line. `nil` without the three it needs.
  init?(vocabulary: String) {
    numbers = Dictionary(
      vocabulary.split(separator: "\n", omittingEmptySubsequences: false).enumerated()
        .map { (String($1), Int32($0)) }, uniquingKeysWith: { one, _ in one })
    guard let unknown = numbers["[UNK]"], let first = numbers["[CLS]"], let last = numbers["[SEP]"]
    else { return nil }
    (self.unknown, self.first, self.last) = (unknown, first, last)
  }

  /// At most this many, with the marks for the start and the end.
  func numbers(for text: String, limit: Int) -> [Int32] {
    let all = Self.words(text).flatMap(pieces)
    return [first] + all.prefix(limit - 2) + [last]
  }

  /// The longest known start of the word, and then the longest of what is left.
  private func pieces(of word: String) -> [Int32] {
    guard word.unicodeScalars.count <= 100 else { return [unknown] }
    var (found, rest) = ([Int32](), word.unicodeScalars[...])
    while !rest.isEmpty {
      var piece = rest
      while !piece.isEmpty, numbers[(found.isEmpty ? "" : "##") + String(piece)] == nil {
        piece.removeLast()
      }
      guard !piece.isEmpty else { return [unknown] }
      found.append(numbers[(found.isEmpty ? "" : "##") + String(piece)]!)
      rest = rest[piece.endIndex...]
    }
    return found
  }

  /// In small letters without accents, and each mark is a word.
  static func words(_ text: String) -> [String] {
    var (words, word) = ([String](), String.UnicodeScalarView())
    func end() {
      if !word.isEmpty { words.append(String(word)) }
      word = .init()
    }
    for scalar in text.lowercased().decomposedStringWithCanonicalMapping.unicodeScalars {
      let kind = scalar.properties.generalCategory
      switch kind {
      case .nonspacingMark, .format: continue
      case .control where !scalar.properties.isWhitespace: continue
      case _ where scalar.properties.isWhitespace: end()
      case _ where isMark(scalar) || scalar.properties.isIdeographic:
        end()
        words.append(String(scalar))
      default: word.append(scalar)
      }
    }
    end()
    return words
  }

  private static func isMark(_ scalar: Unicode.Scalar) -> Bool {
    if scalar.isASCII {
      return !scalar.properties.isAlphabetic && !("0"..."9").contains(scalar)
    }
    return switch scalar.properties.generalCategory {
    case .connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation,
      .initialPunctuation, .finalPunctuation, .otherPunctuation:
      true
    default: false
    }
  }
}
