import Foundation
import Testing

@testable import Media

struct ShelvesTests {
  let works = [
    Work(id: "a", kind: .film, numbers: [.imdb: "tt1"]), Work(id: "b", kind: .film),
    Work(id: "same", kind: .film, numbers: [.imdb: "tt1"]), Work(id: "g", kind: .game),
    Work(id: "s", kind: .series),
    Work(id: "e", kind: .episode, episode: Work.Episode(series: "s", season: 1, number: 1)),
  ]

  func fact(
    _ work: String, _ event: Fact.Event = .watched(), on day: Int? = 1,
    from source: Fact.Source = .service(.trakt), added: Double = 0
  ) -> Fact {
    Fact(
      id: UUID().uuidString, work: work, event: event,
      day: day.map { Day(year: 2026, month: 12, day: $0) }, source: source,
      added: Date(timeIntervalSince1970: added))
  }

  func shelves(_ facts: [Fact]) -> Shelves { Shelves(facts: facts, works: works) }

  @Test func `each kind has its shelf, with the last one first`() {
    let found = shelves([
      fact("a", on: 1), fact("b", on: 2), fact("same", on: 3, from: .person), fact("e"),
      fact("g", .played(minutes: nil)),
    ])
    #expect(found.films == ["a", "b"])
    #expect(found.series == ["s"])
    #expect(found.games == ["g"])
  }

  @Test func `one without a date is last`() {
    #expect(shelves([fact("a", on: nil, added: 9), fact("b")]).films == ["b", "a"])
  }

  @Test func `what is only rated is not in the library`() {
    #expect(shelves([fact("a", .rated(outOfTen: 8))]).films.isEmpty)
  }

  @Test func `what the person takes away does not come back when Trakt is read again`() {
    let away = fact("a", .unwanted, from: .person, added: 5)
    #expect(shelves([fact("a", .wanted), away]).savedForLater.isEmpty)
    #expect(shelves([fact("a", .wanted, added: 9), away]).savedForLater.isEmpty)
    #expect(
      shelves([fact("a", .wanted), away, fact("a", .wanted, from: .person, added: 6)])
        .savedForLater == ["a"])
  }

  @Test func `one that is watched after it was saved is done, and one from before is not`() {
    #expect(shelves([fact("a", .wanted, on: 2), fact("a", on: 2)]).savedForLater.isEmpty)
    #expect(shelves([fact("a", .wanted, on: 2), fact("a", on: 1)]).savedForLater == ["a"])
  }
}
