import Foundation
import Testing

@testable import Media

struct SuggestionTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)

  func film(_ number: Int) -> Work {
    Work(id: "f\(number)", kind: .film, title: "Film \(number)", numbers: [.trakt: "\(number)"])
  }

  func library(liked: [Int], seen: [Int] = [], disliked: [Int] = []) -> Library {
    let facts =
      (liked + seen + disliked).map {
        Fact(.seen(times: 1), film($0).id, source: .person, changed: now - Double($0))
      } + liked.map { Fact(.answered(.like), film($0).id, source: .person, changed: now) }
      + disliked.map { Fact(.answered(.dislike), film($0).id, source: .person, changed: now) }
    return Library(facts: facts, works: (liked + seen + disliked).map(film))
  }

  @Test func `one that two lead to is first, and nothing that is seen`() {
    let library = library(liked: [1, 2], seen: [3], disliked: [4])
    let found = library.suggestions(
      [
        "f1": [film(3), film(10), film(11)], "f2": [film(4), film(11), film(12)],
        "f4": [film(13)],
      ], from: ["f1", "f2", "f4"])
    #expect(found.map(\.id) == ["f11", "f10", "f12"])
    #expect(found[0].from.map(\.id) == ["f1", "f2"])
  }

  @Test func `one that is saved for later is not suggested`() {
    let wanted = Fact(.wanted, "f10", source: .person, changed: now)
    let library = Library(
      facts: [
        Fact(.seen(times: 1), "f1", source: .person, changed: now),
        Fact(.answered(.like), "f1", source: .person, changed: now), wanted,
      ], works: [film(1), film(10)])
    #expect(library.suggestions(["f1": [film(10), film(11)]], from: ["f1"]).map(\.id) == ["f11"])
  }

  @Test func `one that is refused goes, and the others stay where they are`() {
    let related = ["f1": [film(10), film(11), film(12)]]
    let before = library(liked: [], seen: [1])
    #expect(before.suggestions(related, from: ["f1"]).map(\.id) == ["f10", "f11", "f12"])
    for change in [
      before.refusing(film(11), true, now: now), before.marking(film(11), seen: true, now: now + 9),
    ] {
      let seen = Fact(.seen(times: 1), "f1", source: .person, changed: now)
      let after = Library(facts: [seen] + change.facts, works: [film(1)] + change.works)
      #expect(after.suggestions(related, from: ["f1"]).map(\.id) == ["f10", "f12"])
    }
  }

  @Test func `until something is liked it comes from what is seen, and never from a dislike`() {
    #expect(library(liked: [], seen: [3], disliked: [4]).seeds.map(\.id) == ["f3"])
    #expect(library(liked: [1], seen: [3]).seeds.map(\.id) == ["f1"])
    #expect(library(liked: [], disliked: [4]).seeds.isEmpty)
  }
}
