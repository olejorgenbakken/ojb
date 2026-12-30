import Foundation
import Testing

@testable import Media

struct LibraryTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)
  let film = Work(
    id: "trakt film 1", kind: .film, title: "The Film", year: 2017, numbers: [.imdb: "tt1"])
  let series = Work(id: "trakt series 2", kind: .series, title: "The Series")

  /// What is saved, changed as the store does it.
  struct Saved {
    var works: [Work] = []
    var facts: [Fact.ID: Fact] = [:]
    var library: Library { Library(facts: Array(facts.values), works: works) }

    mutating func make(_ change: Library.Change) {
      works += change.works
      for id in change.gone { facts[id] = nil }
      for fact in change.facts { facts[fact.id] = fact }
    }
  }

  func trakt(_ event: Fact.Event, _ work: Work) -> Saved {
    let fact = Fact(event, work.id, source: .service(.trakt), account: "me", changed: now)
    return Saved(works: [work], facts: [fact.id: fact])
  }

  @Test func `one that is found is known by its number`() {
    let mine = Work(id: "mine", kind: .film, year: 2017, numbers: [.imdb: "tt1"])
    #expect(Library(facts: [], works: [mine]).known(film)?.id == "mine")
    #expect(Library(facts: [], works: [mine]).known(series) == nil)
    #expect(Library(facts: [], works: [mine, film])["trakt film 1"]?.work.title == "The Film")
  }

  @Test func `a tap is seen, and one more takes it back and leaves nothing`() {
    var saved = Saved()
    saved.make(saved.library.marking(film, seen: true, now: now))
    #expect(saved.library.known(film)?.isSeen == true)
    #expect(saved.library.known(film)?.times == 1)
    saved.make(saved.library.marking(film, seen: false, now: now + 1))
    #expect(saved.facts.isEmpty)
    #expect(saved.library.known(film)?.isSeen == false)
    // One that is not there is not saved by saying no.
    #expect(Saved().library.marking(film, seen: false, now: now) == Library.Change())
  }

  @Test func `marking one that is seen again does not lose how many times`() {
    let three = Fact(.seen(times: 3), film.id, source: .person, changed: now)
    var saved = Saved(works: [film], facts: [three.id: three])
    saved.make(saved.library.saving(film, forLater: true, now: now + 1))
    saved.make(saved.library.marking(film, seen: true, now: now + 2))
    #expect(saved.library.known(film)?.times == 3)
    #expect(saved.library.known(film)?.isSavedForLater == false)
  }

  @Test func `a slip does not cost the opinion`() {
    var saved = Saved()
    saved.make(saved.library.marking(film, seen: true, now: now))
    saved.make(saved.library.answering(.like, about: film, now: now))
    saved.make(saved.library.marking(film, seen: false, now: now + 1))
    #expect(saved.library.known(film)?.opinion == nil)
    #expect(saved.library.known(film)?.keptOpinion == .like)
    #expect(saved.library.questions([:], Following(), tried: []).isEmpty)
    // It is on no page, so the app says what it says to a new person.
    #expect(saved.library.isEmpty)
    saved.make(saved.library.marking(film, seen: true, now: now + 2))
    #expect(saved.library.known(film)?.opinion == .like)
    #expect(saved.library.known(film)?.keptOpinion == nil)
    #expect(saved.library.unanswered.isEmpty)
  }

  @Test func `not interested, for later and seen take the place of each other`() {
    var saved = Saved()
    saved.make(saved.library.saving(film, forLater: true, now: now))
    saved.make(saved.library.refusing(film, true, now: now + 1))
    #expect(saved.library.known(film)?.isNotInterested == true)
    #expect(saved.library.known(film)?.isSavedForLater == false)
    #expect(!saved.library.isEmpty)
    saved.make(saved.library.saving(film, forLater: true, now: now + 2))
    #expect(saved.library.known(film)?.isNotInterested == false)
    saved.make(saved.library.refusing(film, true, now: now + 3))
    saved.make(saved.library.marking(film, seen: true, now: now + 4))
    #expect(saved.library.known(film)?.isNotInterested == false)
    saved.make(saved.library.marking(film, seen: false, now: now + 5))
    #expect(saved.library.known(film)?.isNotInterested == true)
    saved.make(saved.library.refusing(film, false, now: now + 6))
    #expect(saved.facts.isEmpty)
  }

  @Test func `what Trakt says is seen can be taken back here, and stays so when it is read again`()
  {
    var saved = trakt(.seen(times: 3), film)
    #expect(saved.library.known(film)?.times == 3)
    saved.make(saved.library.marking(film, seen: false, now: now + 1))
    #expect(saved.library.known(film)?.isSeen == false)
    #expect(saved.library.known(film)?.times == nil)
    let again = Fact(
      .seen(times: 4), film.id, source: .service(.trakt), account: "me", changed: now + 2)
    saved.facts[again.id] = again
    #expect(saved.library.known(film)?.isSeen == false)
    saved.make(saved.library.marking(film, seen: true, now: now + 3))
    // Counted once more by hand, it is still what Trakt has.
    #expect(saved.library.known(film)?.times == 4)
  }

  @Test func `one that is seen is no longer for later, until it is saved again`() {
    for start in [Saved(), trakt(.wanted, film)] {
      var saved = start
      if saved.facts.isEmpty {
        saved.make(saved.library.saving(film, forLater: true, now: now))
      }
      #expect(saved.library.known(film)?.isSavedForLater == true)
      saved.make(saved.library.marking(film, seen: true, now: now + 1))
      #expect(saved.library.known(film)?.isSavedForLater == false)
      saved.make(saved.library.saving(film, forLater: true, now: now + 2))
      #expect(saved.library.known(film)?.isSavedForLater == true)
      #expect(saved.library.known(film)?.isSeen == true)
      saved.make(saved.library.saving(film, forLater: false, now: now + 3))
      #expect(saved.library.known(film)?.isSavedForLater == false)
    }
  }

  @Test func `taking back a tap brings back what was for later`() {
    var saved = trakt(.wanted, film)
    saved.make(saved.library.marking(film, seen: true, now: now + 1))
    saved.make(saved.library.marking(film, seen: false, now: now + 2))
    #expect(saved.library.known(film)?.isSavedForLater == true)
  }

  @Test func `only what is seen is asked about, and once`() {
    var saved = trakt(.wanted, series)
    saved.make(saved.library.marking(film, seen: true, now: now))
    #expect(saved.library.unanswered.map(\.id) == [film.id])
    saved.make(saved.library.answering(.pass, about: film, now: now + 1))
    #expect(saved.library.unanswered.isEmpty)
    saved.make(saved.library.answering(.like, about: film, now: now + 2))
    #expect(saved.library.known(film)?.opinion == .like)
    saved.make(saved.library.answering(nil, about: film, now: now + 3))
    #expect(saved.library.unanswered.map(\.id) == [film.id])
  }

  @Test func `the same film from two sources is one title`() {
    let theirs = Work(id: "other", kind: .film, numbers: [.imdb: "tt1"])
    var saved = trakt(.seen(times: 2), film)
    saved.works.append(theirs)
    for (event, later) in [(Fact.Event.answered(.like), 1.0), (.answered(.dislike), 2)] {
      let fact = Fact(event, theirs.id, source: .person, changed: now + later)
      saved.facts[fact.id] = fact
    }
    #expect(saved.library.titles.count == 1)
    #expect(saved.library.known(film)?.opinion == .dislike)
    #expect(saved.library.known(theirs)?.times == 2)
    // An answer about each of them from before they were joined is one answer afterwards.
    saved.make(saved.library.answering(nil, about: film, now: now + 3))
    #expect(saved.library.known(film)?.opinion == nil)
  }

  @Test func `the last changed is first`() {
    var saved = Saved()
    saved.make(saved.library.marking(film, seen: true, now: now))
    saved.make(saved.library.marking(series, seen: true, now: now + 1))
    #expect(saved.library.titles.map(\.id) == [series.id, film.id])
    saved.make(saved.library.answering(.like, about: film, now: now + 2))
    #expect(saved.library.titles.map(\.id) == [film.id, series.id])
  }

  @Test func `the file has each title once, with no date and no account`() throws {
    var saved = trakt(.seen(times: 3), film)
    saved.make(saved.library.answering(.like, about: film, now: now))
    var following = Following()
    following[Lead(.director, "7", "A Director")] = .down
    let text = String(decoding: try saved.library.export(following), as: UTF8.self)
    let file = try #require(
      try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
    #expect(text.contains("A Director") && text.contains("down"))
    let lines = try #require(file["titles"] as? [[String: Any]])
    #expect(lines.count == 1)
    #expect(
      Set(lines[0].keys) == [
        "kind", "title", "year", "numbers", "isSeen", "times", "isSavedForLater", "isNotInterested",
        "opinion",
      ])
    #expect(lines[0]["times"] as? Int == 3)
  }

  @Test func `what a service has on its list is not for later when it is seen`() {
    let now = Date(timeIntervalSince1970: 1_798_500_000)
    let work = Work(id: "f1", kind: .film, title: "Film", numbers: [.trakt: "1"])
    let wanted = Fact(.wanted, "f1", source: .service(.trakt), changed: now)
    let seen = Fact(.seen(times: 1), "f1", source: .service(.trakt), changed: now)
    #expect(Library(facts: [wanted], works: [work])["f1"]?.isSavedForLater == true)
    #expect(Library(facts: [wanted, seen], works: [work])["f1"]?.isSavedForLater == false)
  }

  @Test func `the history has all that is seen, in each order, with what is known of its genres`() {
    let works = [
      Work(id: "f1", kind: .film, title: "Bb", year: 1994, numbers: [.trakt: "1"]),
      Work(id: "f2", kind: .film, title: "aa", numbers: [.trakt: "2"]),
      Work(id: "f3", kind: .film, title: "Cc", year: 2017, numbers: [.trakt: "3"]),
      Work(id: "f4", kind: .film, title: "Not seen", numbers: [.trakt: "4"]),
    ]
    let facts = works.prefix(3).enumerated().map {
      Fact(.seen(times: 1), $1.id, source: .person, changed: now - Double($0))
    }
    let library = Library(
      facts: facts + [Fact(.wanted, "f4", source: .person, changed: now)], works: works)
    let ids = { (order: Library.Order) in library.history([:], order).map(\.id) }
    #expect(ids(.lastChanged) == ["f1", "f2", "f3"])
    #expect(ids(.name) == ["f2", "f1", "f3"])
    #expect(ids(.newest) == ["f3", "f1", "f2"])
    #expect(ids(.oldest) == ["f1", "f3", "f2"])

    let answers = [
      "about f1": Answer(
        asked: now,
        leads: [
          Lead(.genre, "crime", "crime"), Lead(.country, "no", "no"),
          Lead(.channel, "NRK1", "NRK1"), Lead(.language, "se", "se"),
        ])
    ]
    #expect(library.groupsToAsk(answers).map(\.id) == ["about f2", "about f3"])
    let first = library.history(answers)[0]
    #expect(first.genres == ["crime"] && first.country == "no")
    var chosen = Narrowing()
    (chosen.channel, chosen.language) = ("NRK1", "se")
    #expect(chosen.titles(in: library.history(answers), library).map(\.id) == ["f1"])
    #expect(chosen.options(in: library.history(answers), library).languages == ["se"])
    chosen = Narrowing()
    chosen.state = .unanswered
    #expect(chosen.titles(in: library.history(answers), library).count == 3)
    chosen.state = .disliked
    #expect(chosen.titles(in: library.history(answers), library).isEmpty)
  }
}
