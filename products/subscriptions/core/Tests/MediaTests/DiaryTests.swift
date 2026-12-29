import Foundation
import Testing

@testable import Media

struct DiaryTests {
  let today = Day(year: 2027, month: 1, day: 3)
  let calendar = Calendar(identifier: .gregorian)
  let film = Work(id: "f", kind: .film, title: "A Film")
  let game = Work(id: "g", kind: .game, title: "A Game")

  func fact(
    _ work: String, _ event: Fact.Event = .watched(), on day: Day? = nil, at time: Double? = nil,
    from source: Fact.Source = .service(.trakt), added: Double = 0
  ) -> Fact {
    Fact(
      id: UUID().uuidString, work: work, event: event, day: day ?? today,
      time: time.map { Date(timeIntervalSince1970: $0) }, source: source,
      added: Date(timeIntervalSince1970: added))
  }

  func episodes(_ count: Int, of series: String) -> [Work] {
    [Work(id: series, kind: .series)]
      + (0..<count).map {
        Work(
          id: "\(series)\($0)", kind: .episode,
          episode: Work.Episode(series: series, season: 1, number: $0))
      }
  }

  func diary(_ facts: [Fact], _ works: [Work]) -> Diary {
    Diary(facts: facts, works: works, today: today, calendar: calendar)
  }

  @Test func `a series is one line for each day`() {
    let works = episodes(3, of: "s")
    let yesterday = Day(year: 2027, month: 1, day: 2)
    let found = diary([fact("s0"), fact("s1"), fact("s2", on: yesterday)], works)
    #expect(found.pages.map(\.day) == [today, yesterday])
    #expect(found.pages.map { $0.entries.map(\.event) } == [[.episodes(2)], [.episodes(1)]])
    #expect(found.pages.first?.entries.first?.work == "s")
  }

  @Test func `the week is today and the six days before, also across a new year`() {
    let first = Day(year: 2026, month: 12, day: 28)
    let before = Day(year: 2026, month: 12, day: 27)
    let found = diary(
      [
        fact("f", on: first), fact("f", on: before), fact("g", .played(minutes: 70)),
        fact("g", .played(minutes: nil), on: first),
        fact("f", on: Day(year: 2027, month: 1, day: 4)),
      ], [film, game])
    #expect(found.week == Diary.Week(films: 1, games: 1, minutes: 70))
  }

  @Test func `the last is first, and what has no time is on top`() {
    let works = ["a", "b", "c", "d"].map { Work(id: $0, kind: .film) }
    let found = diary(
      [
        fact("a", at: 100), fact("b", at: 200), fact("c", from: .person, added: 1),
        fact("d", from: .person, added: 2),
      ], works)
    #expect(found.pages.first?.entries.map(\.work) == ["d", "c", "b", "a"])
  }

  @Test func `more than three series leaves the three with most episodes`() {
    let works = (1...5).flatMap { episodes($0, of: "s\($0)-") }
    let found = diary(works.filter { $0.kind == .episode }.map { fact($0.id) }, works)
    #expect(Set(found.pages[0].entries.map(\.work)) == ["s5-", "s4-", "s3-"])
    #expect(found.pages[0].moreSeries.map(\.event) == [.episodes(2), .episodes(1)])
    #expect(found.week.episodes == 15)
  }

  @Test func `two sources that tell of the same game do not add up`() {
    let found = diary(
      [
        fact("g", .played(minutes: 30), from: .service(.steam)),
        fact("g", .played(minutes: 20), from: .service(.steam)),
        fact("g", .played(minutes: 45), from: .person), fact("g", .played(minutes: nil)),
      ], [game])
    #expect(found.pages[0].entries.map(\.event) == [.game(minutes: 50)])
  }

  @Test func `a game without a time is still played`() {
    let found = diary([fact("g", .played(minutes: nil))], [game])
    #expect(found.pages[0].entries.map(\.event) == [.game(minutes: nil)])
    #expect(found.week == Diary.Week(games: 1))
  }

  @Test func `a film watched twice on a day is two lines with their own names`() {
    let found = diary(
      [fact("f", from: .person), fact("f", .watched(again: true), from: .person, added: 1)], [film])
    #expect(found.pages[0].entries.map(\.event) == [.film, .film])
    #expect(Set(found.pages[0].entries.map(\.id)).count == 2)
  }

  @Test func `what has no date, and what is only rated or wanted, is not in the diary`() {
    let undated = Fact(
      id: "u", work: "f", event: .watched(), day: nil, source: .service(.trakt), added: .now)
    let found = diary([undated, fact("f", .wanted), fact("f", .rated(outOfTen: 8))], [film])
    #expect(found.pages.isEmpty)
    #expect(found.week.isEmpty)
  }
}
