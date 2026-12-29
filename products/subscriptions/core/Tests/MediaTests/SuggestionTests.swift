import Foundation
import Testing

@testable import Media

struct SuggestionTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)

  func film(_ number: Int) -> Work {
    Work(id: "f\(number)", kind: .film, title: "Film\(number)", numbers: [.trakt: "\(number)"])
  }

  func library(liked: [Int], seen: [Int] = [], disliked: [Int] = []) -> Library {
    let facts =
      (liked + seen + disliked).map {
        Fact(.seen(times: 1), film($0).id, source: .person, changed: now - Double($0))
      } + liked.map { Fact(.answered(.like), film($0).id, source: .person, changed: now) }
      + disliked.map { Fact(.answered(.dislike), film($0).id, source: .person, changed: now) }
    return Library(facts: facts, works: (liked + seen + disliked).map(film))
  }

  func named(_ number: Int, _ title: String, year: Int? = nil) -> Work {
    Work(id: "f\(number)", kind: .film, title: title, year: year, numbers: [.trakt: "\(number)"])
  }

  /// Answers what the walk asks for, as the app does.
  func walk(_ library: Library, _ related: [Work.ID: [Work]]) -> Seeds {
    var answers: [Work.ID: [Work]] = [:]
    while let next = library.seeds(answers).next { answers[next.id] = related[next.id] ?? [] }
    return library.seeds(answers)
  }

  @Test func `two that lead to each other are one seed, and the next is asked about`() {
    let library = library(liked: [1, 2, 3])
    // The first leads to the second, so that is not asked about. The third leads to the first.
    let seeds = walk(
      library, ["f1": [film(2), film(10)], "f3": [film(1), film(11)]])
    #expect(seeds.chosen.map(\.id) == ["f1"])
    #expect(seeds.asked == ["f1", "f3"])
  }

  @Test func `five are chosen, and ten are asked about at most`() {
    let library = library(liked: Array(1...30))
    let apart = Dictionary(uniqueKeysWithValues: (1...30).map { ("f\($0)", [film($0 + 100)]) })
    #expect(walk(library, apart).chosen.count == 5)
    #expect(walk(library, [:]).asked.count == 10)
    #expect(walk(library, [:]).chosen.isEmpty)
  }

  @Test func `without a connection the old ones stay when more are liked`() {
    let old = ["f3": [film(103)], "f4": [film(104)]]
    let library = library(liked: Array(1...20))
    #expect(library.seeds(old).next?.id == "f1")
    let seeds = library.seeds(old, isAsking: false)
    #expect(seeds.chosen.map(\.id) == ["f3", "f4"])
    #expect(seeds.asked == ["f3", "f4"])
    #expect(seeds.next == nil)
  }

  @Test func `a disliked series does not hide a film with the same name`() {
    let series = Work(id: "s1", kind: .series, title: "Example", numbers: [.trakt: "1"])
    let facts = [
      Fact(.seen(times: 1), "s1", source: .person, changed: now),
      Fact(.answered(.dislike), "s1", source: .person, changed: now),
      Fact(.seen(times: 1), "f1", source: .person, changed: now),
    ]
    let library = Library(facts: facts, works: [series, film(1)])
    let related = ["f1": [named(10, "Example 2")]]
    #expect(library.suggestions(related, from: ["f1"], year: 2026).map(\.id) == ["f10"])
  }

  @Test func `the newest is first, and the others are mixed`() {
    let library = library(liked: [1, 11, 12, 21, 22])
    let apart = Dictionary(
      uniqueKeysWithValues: [1, 11, 12, 21, 22].map { ("f\($0)", [film($0 + 100)]) })
    #expect(walk(library, apart).chosen.map(\.id) == ["f1", "f11", "f21", "f12", "f22"])
  }

  @Test func `one from each seed in turn, two from each at most, and nothing that is seen`() {
    let library = library(liked: [1, 2], seen: [3], disliked: [4])
    let found = library.suggestions(
      [
        "f1": [film(3), film(10), film(11), film(14)], "f2": [film(4), film(10), film(12)],
        "f4": [film(13)],
      ], from: ["f1", "f2", "f4"], year: 2026)
    #expect(found.map(\.id) == ["f10", "f12", "f11"])
    #expect(found.map(\.from.id) == ["f1", "f2", "f1"])
  }

  @Test func `one of each series, none from a disliked one, and nothing from next year`() {
    let facts = [1, 2, 3].flatMap {
      [
        Fact(.seen(times: 1), "f\($0)", source: .person, changed: now),
        Fact(.answered($0 == 2 ? .dislike : .like), "f\($0)", source: .person, changed: now),
      ]
    }
    let library = Library(facts: facts, works: [film(1), named(2, "The Bad One"), film(3)])
    let related = [
      "f1": [
        named(10, "Bad One 2"), named(11, "Later", year: 2027), named(12, "Example: Part One"),
        named(13, "New Example 2"), named(14, "It", year: 2026),
      ],
      // Short names are in too many others.
      "f3": [named(15, "Example III"), named(16, "As It Was")],
    ]
    #expect(
      library.suggestions(related, from: ["f1", "f3"], year: 2026).map(\.id)
        == ["f12", "f16", "f14"])
  }

  @Test(arguments: [
    ("The Example: Part Two", "example"), ("Example 3", "example"), ("Example Part II", "example"),
    ("Example (2020)", "example"), ("Example - Again", "example"), ("An Example Vol. 2", "example"),
    ("1917", "1917"), ("(500) Examples", "(500) examples"), ("The Ten", "ten"),
    ("Part Two", "part"),
    ("Example-Man", "example-man"),
  ])
  func `the name of a series`(title: String, name: String) {
    #expect(named(1, title).seriesName == name)
  }

  @Test func `one that is saved for later is not suggested`() {
    let wanted = Fact(.wanted, "f10", source: .person, changed: now)
    let library = Library(
      facts: [
        Fact(.seen(times: 1), "f1", source: .person, changed: now),
        Fact(.answered(.like), "f1", source: .person, changed: now), wanted,
      ], works: [film(1), film(10)])
    #expect(
      library.suggestions(["f1": [film(10), film(11)]], from: ["f1"], year: 2026).map(\.id) == [
        "f11"
      ])
  }

  @Test func `one that is refused goes, and the others stay where they are`() {
    let related = ["f1": [film(10), film(11), film(12)]]
    let before = library(liked: [], seen: [1])
    #expect(
      before.suggestions(related, from: ["f1"], year: 2026).map(\.id) == ["f10", "f11"])
    for change in [
      before.refusing(film(11), true, now: now), before.marking(film(11), seen: true, now: now + 9),
    ] {
      let seen = Fact(.seen(times: 1), "f1", source: .person, changed: now)
      let after = Library(facts: [seen] + change.facts, works: [film(1)] + change.works)
      #expect(after.suggestions(related, from: ["f1"], year: 2026).map(\.id) == ["f10", "f12"])
    }
  }

  @Test func `when what is liked is not enough it goes on with what is seen, never a dislike`() {
    let related = ["f1": [film(10)], "f3": [film(11)], "f4": [film(12)]]
    let ids = { (library: Library) in walk(library, related).chosen.map(\.id) }
    #expect(ids(library(liked: [], seen: [3], disliked: [4])) == ["f3"])
    #expect(ids(library(liked: [1], seen: [3])) == ["f1", "f3"])
    #expect(ids(library(liked: [], disliked: [4])).isEmpty)
  }
}
