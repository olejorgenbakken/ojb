import Foundation
import Testing

@testable import Media

/// The films are invented. The file is made as `products/subscriptions/open-data/stories.py` makes it.
struct StoriesTests {
  static let vocabulary = "[UNK]\n[CLS]\n[SEP]\nlight\n##house\n##s\nkeep\n,\n?\ncafe\n2\n##0"

  /// Three titles and 8 numbers. The first two have "keeper", and the third has "robots" twice.
  static func file(
    parts: [Int] = [1, 2, 1], starts: [Int] = [0, 2], meanings: [UInt8] = [1, 2, 4, 8]
  ) -> Data {
    let head = """
      {"titles":[["tt01","The Paper Lighthouse",1984,0],["tt02","Keeper of Bees",null,0],["tt03","Tin",2011,1]],
      "lengths":[4,4,4],"parts":\(parts),"fame":[3.0,2.0,1.0],"terms":"keeper robots","vocabulary":\(
        String(decoding: try! JSONEncoder().encode(vocabulary), as: UTF8.self)),
      "starts":\(starts),"counts":[2,1],"words":3,"middle":[0,0,0,0,0,0,0,0]}
      """
    var file = Data("STORIES1".utf8)
    let size = UInt32(head.utf8.count)
    file.append(contentsOf: (0..<4).map { UInt8(size >> ($0 * 8) & 255) })
    file.append(contentsOf: head.utf8)
    // Each step to the next title times three, and how many times it is there, less one.
    file.append(contentsOf: [0, 3, 7])
    file.append(contentsOf: meanings)
    return file
  }

  @Test func `words find the title they are in`() throws {
    let stories = try Stories(Self.file())
    #expect(stories.titles(for: "Robots!", meaning: []).first?.number == "tt03")
    #expect(
      stories.titles(for: "the KÉEPERS", meaning: []).map(\.number).prefix(2) == ["tt01", "tt02"])
    let last = try #require(stories.titles(for: "robots", meaning: []).first)
    #expect(last.name == "Tin" && last.year == 2011 && last.kind == .series)
  }

  @Test func `the part that fits best counts`() throws {
    let stories = try Stories(Self.file())
    for (place, number) in [(0, "tt01"), (1, "tt02"), (2, "tt02"), (3, "tt03")] {
      var meaning = [Float](repeating: 0, count: 8)
      meaning[place] = 1
      #expect(stories.titles(for: "", meaning: meaning, limit: 1).map(\.number) == [number])
    }
  }

  @Test func `the best known comes first when nothing tells them apart`() throws {
    let stories = try Stories(Self.file())
    #expect(stories.titles(for: "", meaning: []).map(\.number) == ["tt01", "tt02", "tt03"])
    #expect(stories.titles(for: "", meaning: [1, 2]).count == 3)
  }

  @Test func `a file that is cut off or wrong is not read`() {
    let whole = Self.file()
    for size in [0, 7, 11, 40, whole.count - 1] {
      #expect(throws: (any Error).self) { try Stories(whole.prefix(size)) }
    }
    #expect(throws: (any Error).self) { try Stories(whole + [0]) }
    #expect(throws: (any Error).self) { try Stories(Self.file(parts: [1, -1, 4])) }
    #expect(throws: (any Error).self) { try Stories(Self.file(starts: [0, 9])) }
  }

  @Test func `text is read as the model was taught`() throws {
    let pieces = try #require(WordPieces(vocabulary: Self.vocabulary))
    #expect(pieces.numbers(for: "Lighthouses, café?", limit: 64) == [1, 3, 4, 5, 7, 9, 8, 2])
    #expect(pieces.numbers(for: "20 \u{200B}zebra\tkeep", limit: 64) == [1, 10, 11, 0, 6, 2])
    #expect(pieces.numbers(for: "light light light", limit: 4) == [1, 3, 3, 2])
    #expect(pieces.numbers(for: "", limit: 64) == [1, 2])
    #expect(WordPieces(vocabulary: "light") == nil)
  }
}
