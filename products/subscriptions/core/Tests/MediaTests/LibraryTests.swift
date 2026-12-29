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

  @Test func `a game that is typed in twice is one game`() {
    func typed(_ id: String, _ title: String, _ kind: Work.Kind = .game) -> Work {
      Work(id: id, kind: kind, title: title)
    }
    let first = library().adding(
      .played(minutes: 30), to: typed("a", "Paper Mountains"), on: day, now: now)
    let after = library([first.fact], first.works)
    let second = after.adding(
      .played(minutes: nil), to: typed("b", "paper mountains"), on: day, now: now + 1)
    #expect(second.works.isEmpty)
    #expect(second.fact.work == "a")
    #expect(after.known(typed("c", "Paper Mountains", .film)) == nil)
    // One with a number is another thing, however alike the names are.
    let numbered = Work(
      id: "d", kind: .game, title: "Paper Mountains", numbers: [.imdb: "tt9"])
    #expect(after.known(numbered) == nil)
  }

  @Test func `the next episode is after the last one that is watched`() {
    #expect(library().nextEpisode(of: series) == (1, 1))
    let episodes = [(1, 9), (2, 3), (2, 1)].map {
      library().episode($0.1, season: $0.0, of: series)
    }
    let facts = episodes.dropLast().map {
      Fact(id: $0.id, work: $0.id, event: .watched(), day: day, source: .person, added: now)
    }
    let wanted = library().episode(1, season: 3, of: series)
    let all = library(facts, [series, wanted] + episodes)
    #expect(all.nextEpisode(of: series) == (2, 4))
  }

  @Test func `the last rating counts`() {
    func rated(_ rating: Double, _ later: Double) -> Fact {
      Fact(
        id: "\(rating)", work: film.id, event: .rated(outOfTen: rating), day: day,
        time: now + later, source: .service(.trakt), added: now)
    }
    #expect(library([rated(8, 1), rated(3, 0)], [film]).rating(of: film) == 8)
    #expect(library([], [film]).rating(of: film) == nil)
  }

  @Test func `an episode has its own days`() {
    let episode = library().episode(3, season: 1, of: series)
    let mine = library().adding(.watched(), to: episode, series: series, on: day, now: now)
    let trakt = Fact(
      id: "t", work: episode.id, event: .watched(), day: Day(year: 2020, month: 1, day: 1),
      source: .service(.trakt), added: now)
    let lines = library([trakt, mine.fact], mine.works).lines(of: episode)
    #expect(lines.map(\.day) == [day, Day(year: 2020, month: 1, day: 1)])
    #expect(lines.map(\.entry.byHand) == [[mine.fact], []])
    let undated = Fact(
      id: "u", work: episode.id, event: .watched(), day: nil, source: .service(.trakt), added: now)
    #expect(library([undated], mine.works).undated(episode) == 1)
    #expect(library([undated], mine.works).undated(series) == 1)
  }

  @Test func `a line knows what was added by hand, and is there without it`() {
    let mine = library().adding(.watched(), to: film, on: day, now: now)
    let trakt = Fact(
      id: "t", work: film.id, event: .watched(), day: day, source: .service(.trakt), added: now)
    let both = library([mine.fact, trakt], [film]).lines(of: film)
    #expect(both.map(\.entry.byHand) == [[mine.fact]])
    #expect(both.map(\.entry.isAtService) == [true])
    #expect(library([mine.fact], [film]).lines(of: film).map(\.entry.isAtService) == [false])
    #expect(library([trakt], [film]).lines(of: film).map(\.entry.byHand) == [[]])
  }

  @Test func `what is behind a line has the same order each time`() {
    let game = Work(id: "g", kind: .game, title: "Paper Mountains")
    let facts = (0..<5).map { number in
      Fact(
        id: "\(9 - number)", work: "g", event: .played(minutes: 10), day: day, source: .person,
        added: now + Double(number))
    }
    #expect(library(facts.reversed(), [game]).lines(of: game).map(\.entry.byHand) == [facts])
  }

  @Test func `too many minutes do not end the app`() {
    let games = ["a", "b"].map { Work(id: $0, kind: .game, title: $0) }
    let facts = ["a", "a", "b"].enumerated().map { number, work in
      Fact(
        id: "\(number)", work: work, event: .played(minutes: .max), day: day, source: .person,
        added: now)
    }
    #expect(library(facts, games).diary.week.minutes == .max)
  }

  @Test func `one that is watched later the same day is done, and so is an episode`() {
    let episode = Work(
      id: "e", kind: .episode, episode: Work.Episode(series: series.id, season: 1, number: 1))
    func fact(_ event: Fact.Event, _ work: Work, hour: Double, added: Double) -> Fact {
      Fact(
        id: "\(event) \(work.id)", work: work.id, event: event, day: day,
        time: now + hour * 3600, source: .service(.trakt), added: now + added)
    }
    // The history is read before the watchlist, so what is saved is always added last.
    for work in [film, episode] {
      let works = [series, work]
      let watched = fact(.watched(), work, hour: 2, added: 0)
      #expect(
        library([watched, fact(.wanted, work, hour: 1, added: 1)], works)
          .shelves.savedForLater.isEmpty)
      #expect(
        library([watched, fact(.wanted, work, hour: 3, added: 1)], works)
          .shelves.savedForLater == [work.id])
    }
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
