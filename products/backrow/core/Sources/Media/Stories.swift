public import Foundation

/// What happens in films and series, to find one from what somebody remembers of it. All of it is on the
/// device, so what is written is not sent. Made by `products/subscriptions/open-data/stories.py`.
public struct Stories: Sendable {
  public struct Title: Sendable, Hashable, Identifiable {
    /// At IMDb.
    public let number: String
    public let name: String
    public let year: Int?
    public let kind: Work.Kind
    public var id: String { number }
  }

  public enum Failure: Error { case unreadable }

  private let titles: [Title]
  private let head: Head
  private let pieces: WordPieces
  /// Where each word starts among the bytes, and in how many titles it is.
  private let words: [Substring: (start: Int, titles: Int)]
  private let bytes: Data
  private let meanings: Int
  private let longest: Double

  private struct Head: Decodable {
    let titles: [Row]
    /// How many words each title has, how many parts of its story have a meaning, and how known it is.
    let lengths, parts: [Int]
    let fame: [Float]
    let terms, vocabulary: String
    /// The first byte of each term, and how many titles have it.
    let starts, counts: [Int]
    /// How many bytes the words take. The meanings come after them.
    let words: Int
    let middle: [Float]
  }

  private struct Row: Decodable {
    let title: Title
    init(from decoder: any Decoder) throws {
      var row = try decoder.unkeyedContainer()
      title = Title(
        number: try row.decode(String.self), name: try row.decode(String.self),
        year: try row.decode(Int?.self), kind: try row.decode(Int.self) == 0 ? .film : .series)
    }
  }

  public init(_ file: Data) throws {
    let file = file.startIndex == 0 ? file : Data(file)
    guard file.count > 12, file.prefix(8) == Data("STORIES1".utf8) else { throw Failure.unreadable }
    let size = file[8..<12].reversed().reduce(0) { $0 << 8 | Int($1) }
    guard file.count >= 12 + size else { throw Failure.unreadable }
    let head = try JSONDecoder().decode(Head.self, from: file[12..<12 + size])
    let terms = head.terms.split(separator: " ")
    let count = head.titles.count
    guard let pieces = WordPieces(vocabulary: head.vocabulary), !head.middle.isEmpty,
      head.middle.count.isMultiple(of: 8), count > 0,
      head.lengths.count == count, head.parts.count == count, head.fame.count == count,
      head.lengths.allSatisfy({ (0...1_000_000).contains($0) }),
      head.parts.allSatisfy({ (0...100).contains($0) }),
      head.starts.count == terms.count, head.counts.count == terms.count,
      (0...file.count).contains(head.words),
      head.starts.allSatisfy({ (0...head.words).contains($0) }),
      head.counts.allSatisfy({ (0...count).contains($0) }),
      file.count == 12 + size + head.words + head.parts.reduce(0, +) * head.middle.count / 8
    else { throw Failure.unreadable }
    self.head = head
    self.pieces = pieces
    titles = head.titles.map(\.title)
    bytes = file
    let start = 12 + size
    meanings = start + head.words
    words = Dictionary(
      zip(terms, zip(head.starts, head.counts)).map { ($0, (start: start + $1.0, titles: $1.1)) },
      uniquingKeysWith: { one, _ in one })
    longest = max(1, Double(head.lengths.reduce(0, +)) / Double(count))
  }

  /// What the language model reads for a text.
  public func numbers(for text: String) -> [Int32] {
    pieces.numbers(
      for: "Represent this sentence for searching relevant passages: " + text, limit: 64)
  }

  /// The best first. `meaning` is what the language model answered, and without it only the words count.
  public func titles(for text: String, meaning: [Float], limit: Int = 10) -> [Title] {
    var scores = byWords(text)
    let best = max(scores.max() ?? 0, .leastNonzeroMagnitude)
    let near = byMeaning(meaning)
    for place in scores.indices {
      scores[place] = Self.words * scores[place] / best + near[place] + Self.fame * head.fame[place]
    }
    return scores.indices.sorted { (scores[$0], $1) > (scores[$1], $0) }.prefix(limit).map {
      titles[$0]
    }
  }

  // How much the words and how known it is count beside the meaning. Chosen among 25 pairs with 136
  // descriptions, of known and less known titles. More for fame hides the less known ones.
  private static let words: Float = 0.4
  private static let fame: Float = 0.05

  /// The rarer a word is among all stories, the more it counts (BM25).
  private func byWords(_ text: String) -> [Float] {
    var scores = [Float](repeating: 0, count: titles.count)
    for term in Set(Self.terms(text)) {
      guard let (start, among) = words[term[...]] else { continue }
      let rare = log(1 + (Double(titles.count - among) + 0.5) / (Double(among) + 0.5))
      var (place, title) = (start, 0)
      for _ in 0..<among {
        guard let step = number(at: &place) else { break }
        title += step / 3
        guard titles.indices.contains(title) else { break }
        let times = Double(step % 3 + 1)
        let long = 0.25 + 0.75 * Double(head.lengths[title]) / longest
        scores[title] += Float(rare * times * 2.2 / (times + 1.2 * long))
      }
    }
    return scores
  }

  /// Seven bits in each byte, the smallest first, and the eighth says that more come.
  private func number(at place: inout Int) -> Int? {
    var (number, shift) = (0, 0)
    while place < meanings, shift < 35 {
      let byte = Int(bytes[place])
      place += 1
      number |= (byte & 127) << shift
      if byte < 128 { return number }
      shift += 7
    }
    return nil
  }

  /// Each part of a story has one bit for each number, which says if it is above the middle. The part
  /// that fits best counts.
  private func byMeaning(_ meaning: [Float]) -> [Float] {
    var scores = [Float](repeating: 0, count: titles.count)
    guard meaning.count == head.middle.count else { return scores }
    let apart = zip(meaning, head.middle).map { $0 - $1 }
    let length = apart.reduce(0) { $0 + $1 * $1 }.squareRoot() * Float(meaning.count).squareRoot()
    guard length > 0 else { return scores }
    // What each byte adds, so that eight numbers are one step.
    let wide = meaning.count / 8
    var table = [Float](repeating: 0, count: wide * 256)
    for byte in 0..<wide {
      for value in 0..<256 {
        table[byte * 256 + value] = (0..<8).reduce(0) {
          $0 + (value >> $1 & 1 == 1 ? 1 : -1) * apart[byte * 8 + $1] / length
        }
      }
    }
    bytes.withUnsafeBytes { bytes in
      var place = meanings
      for title in titles.indices {
        var best: Float = head.parts[title] == 0 ? 0 : -1
        for _ in 0..<head.parts[title] {
          var sum: Float = 0
          for byte in 0..<wide { sum += table[byte * 256 + Int(bytes[place + byte])] }
          best = max(best, sum)
          place += wide
        }
        scores[title] = best
      }
    }
    return scores
  }

  /// The start of each word, so that "magician" finds "magic". The same is in `stories.py`.
  static func terms(_ text: String) -> [String] {
    let plain = text.lowercased().decomposedStringWithCanonicalMapping.unicodeScalars
      .filter { $0.properties.generalCategory != .nonspacingMark }
    return plain.split { !("a"..."z").contains($0) }.filter { $0.count > 2 }
      .map { String(String.UnicodeScalarView($0.prefix(6))) }.filter { !common.contains($0) }
  }

  private static let common = Set(
    """
    the and who his her their with for from has have was are not one man woman film movie where they \
    them that this into out about but because all
    """.split(separator: " ").map(String.init))
}
