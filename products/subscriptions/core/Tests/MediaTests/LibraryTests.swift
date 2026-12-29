import Foundation
import Testing

@testable import Media

struct LibraryTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)
  let day = Day(year: 2026, month: 12, day: 28)
  let film = Work(
    id: "trakt film 1", kind: .film, title: "The Film", year: 2017, numbers: [.imdb: "tt1"])
  let series = Work(id: "trakt series 2", kind: .series, title: "The Series")

  func library(_ facts: [Fact] = [], _ works: [Work] = []) -> Library {
    Library(facts: facts, works: works, today: day, calendar: Calendar(identifier: .gregorian))
  }

  @Test func `one that is found is known by its number`() {
    let mine = Work(id: "mine", kind: .film, year: 2017, numbers: [.imdb: "tt1"])
    let known = library([], [mine]).known(film)
    #expect(known?.id == "mine")
    #expect(library([], [mine]).known(series) == nil)
    #expect(library([], [mine, film])["trakt film 1"]?.title == "The Film")
  }

  @Test func `adding the same day again means once more`() {
    let first = library().adding(.watched(), to: film, on: day, now: now)
    #expect(first.works == [film])
    #expect(first.fact.event == .watched(again: false))
    let after = library([first.fact], first.works)
    let second = after.adding(.watched(), to: film, on: day, now: now + 1)
    #expect(second.works.isEmpty)
    #expect(second.fact.event == .watched(again: true))
    #expect(library([first.fact, second.fact], [film]).lines(of: film).count == 2)
  }

  @Test func `an episode added by hand is the same as the one from Trakt`() {
    let added = library()
    let episode = added.episode(3, season: 1, of: series)
    let mine = added.adding(.watched(), to: episode, series: series, on: day, now: now)
    #expect(mine.works == [series, episode])
    let theirs = Work(
      id: "trakt episode 9", kind: .episode,
      episode: Work.Episode(series: series.id, season: 1, number: 3), numbers: [.trakt: "9"])
    let fact = Fact(
      id: "t", work: theirs.id, event: .watched(), day: day, source: .service(.trakt), added: now)
    let both = library([mine.fact, fact], mine.works + [theirs])
    #expect(both.lines(of: series).map(\.entry.event) == [.episodes(1)])
    #expect(both.episode(3, season: 1, of: series).id == both[theirs.id]?.id)
  }

  @Test func `saving for later and taking it away`() {
    let saved = library().adding(.wanted, to: film, on: day, now: now)
    #expect(library([saved.fact], [film]).isSavedForLater(film))
    let away = library([saved.fact], [film]).adding(.unwanted, to: film, on: day, now: now + 1)
    #expect(!library([saved.fact, away.fact], [film]).isSavedForLater(film))
    #expect(!library([saved.fact], [film]).isWantedAtService(film))
  }

  @Test func `one that is saved after it was watched the same day stands there`() {
    let watched = library().adding(.watched(), to: film, on: day, now: now).fact
    let saved = library().adding(.wanted, to: film, on: day, now: now + 1).fact
    #expect(library([watched, saved], [film]).isSavedForLater(film))
  }

  @Test func `one without a date is counted and has no line`() {
    let fact = Fact(
      id: "t", work: film.id, event: .watched(), day: nil, source: .service(.trakt), added: now)
    let library = library([fact], [film])
    #expect(library.diary.undated == [film.id: 1])
    #expect(library.lines(of: film).isEmpty)
    #expect(library.shelves.films == [film.id])
  }
}
