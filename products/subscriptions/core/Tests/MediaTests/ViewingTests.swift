import Foundation
import Testing

@testable import Media

struct ViewingTests {
  let friday = Day(year: 2026, month: 12, day: 25)
  let film = Work(id: "a", kind: .film, title: "A Film", numbers: [.imdb: "tt0000001"])

  func fact(
    _ id: String, _ work: String = "a", again: Bool = false, from source: Fact.Source = .person,
    on day: Day? = nil, added: Double = 0
  ) -> Fact {
    Fact(
      id: id, work: work, event: .watched(again: again), day: day ?? friday, source: source,
      added: Date(timeIntervalSince1970: added))
  }

  func ids(_ facts: [Fact], _ works: [Work]? = nil) -> [[String]] {
    Viewing.all(from: facts, of: works ?? [film]).map { $0.facts.map(\.id) }
  }

  @Test func `one that Trakt brings later joins the one added by hand, which is first`() {
    let trakt = Work(id: "b", kind: .film, numbers: [.trakt: "7", .imdb: "tt0000001"])
    let found = ids([fact("t", "b", from: .service(.trakt)), fact("p", added: 9)], [film, trakt])
    #expect(found == [["p", "t"]])
  }

  @Test func `another day is another viewing, and the last day is first`() {
    let saturday = Day(year: 2026, month: 12, day: 26)
    #expect(ids([fact("1"), fact("2", on: saturday)]) == [["2"], ["1"]])
  }

  @Test func `watched again counts, also when only Trakt has the first`() {
    let facts = [
      fact("t", from: .service(.trakt), added: 1), fact("again", again: true, added: 2),
    ]
    #expect(ids(facts) == [["again"], ["t"]])
  }

  @Test func `once more than two at Trakt is three`() {
    let facts = [
      fact("t1", from: .service(.trakt), added: 1), fact("t2", from: .service(.trakt), added: 2),
      fact("again", again: true, added: 3),
    ]
    #expect(ids(facts) == [["again"], ["t2"], ["t1"]])
  }

  @Test func `two at Trakt are the first and the one watched again`() {
    let facts = [
      fact("p", added: 1), fact("again", again: true, added: 2),
      fact("t1", from: .service(.trakt), added: 3), fact("t2", from: .service(.trakt), added: 4),
    ]
    #expect(ids(facts) == [["again", "t2"], ["p", "t1"]])
  }

  @Test func `the same film added on two devices is one viewing`() {
    #expect(ids([fact("phone", added: 1), fact("mac", added: 2)]) == [["phone", "mac"]])
  }

  @Test func `without a number nothing is joined, and the last added is first`() {
    let typed = Work(id: "c", kind: .film, title: "A Film")
    #expect(ids([fact("1"), fact("2", "c", added: 5)], [film, typed]) == [["2"], ["1"]])
  }

  @Test func `a film and a game with the same number are not the same`() {
    let works = [
      Work(id: "f", kind: .film, numbers: [.trakt: "1"]),
      Work(id: "g", kind: .game, numbers: [.trakt: "1"]),
    ]
    #expect(Work.same(in: works) == ["f": "f", "g": "g"])
  }

  @Test(arguments: [[0, 1, 2], [0, 2, 1], [2, 1, 0], [1, 2, 0]])
  func `works that share a number through a third are the same in any order`(order: [Int]) {
    let works = [
      Work(id: "x", kind: .film, numbers: [.trakt: "1"]),
      Work(id: "y", kind: .film, numbers: [.imdb: "2"]),
      Work(id: "z", kind: .film, numbers: [.trakt: "1", .imdb: "2"]),
    ]
    #expect(Set(Work.same(in: order.map { works[$0] }).values) == ["x"])
  }

  @Test func `the day is where the person was`() throws {
    var oslo = Calendar(identifier: .gregorian)
    oslo.timeZone = try #require(TimeZone(identifier: "Europe/Oslo"))
    let late = try Date("2026-12-25T23:30:00Z", strategy: .iso8601)
    #expect(Day(late, in: oslo) == Day(year: 2026, month: 12, day: 26))
  }

  @Test func `one without a day is last, and is not the one on a day`() {
    var undated = fact("t", from: .service(.trakt), added: 9)
    undated.day = nil
    #expect(ids([undated, fact("p")]) == [["p"], ["t"]])
  }

  @Test func `an answer about a film is not a viewing of it`() {
    let answer = Fact(
      id: "1", work: "a", event: .answered(.like), day: friday, source: .person, added: .now)
    #expect(ids([answer]) == [])
  }

  @Test func `a fact is the same after it is written and read`() throws {
    let one = fact("1", from: .service(.trakt))
    #expect(try JSONDecoder().decode(Fact.self, from: JSONEncoder().encode(one)) == one)
  }
}
