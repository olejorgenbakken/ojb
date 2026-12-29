#if canImport(SwiftData)
  import Foundation
  import SwiftData
  import Testing

  @testable import Media

  extension Store {
    private var spoilt: Data { Data("{}".utf8) }

    fileprivate func spoil(fact name: String) throws {
      for row in try modelContext.fetch(FetchDescriptor<SavedFact>()) where row.name == name {
        row.content = spoilt
      }
      try modelContext.save()
    }

    fileprivate func spoil(work name: String) throws {
      for row in try modelContext.fetch(FetchDescriptor<SavedWork>()) where row.name == name {
        row.content = spoilt
      }
      try modelContext.save()
    }
  }

  extension Store {
    /// Rows as the first builds wrote them.
    fileprivate func old(
      works: [(name: String, content: String)],
      facts: [(name: String, work: String, content: String)]
    ) throws {
      for work in works {
        modelContext.insert(SavedWork(name: work.name, content: Data(work.content.utf8)))
      }
      for fact in facts {
        let row = SavedFact(
          Fact(.wanted, fact.work, source: .person, changed: .now), Data(fact.content.utf8))
        row.name = fact.name
        row.service = fact.content.contains("service") ? "trakt" : nil
        modelContext.insert(row)
      }
      try modelContext.save()
    }

    fileprivate func contents() throws -> [String] {
      try modelContext.fetch(FetchDescriptor<SavedFact>()).map {
        String(decoding: $0.content, as: UTF8.self)
      }
    }
  }

  struct StoreTests {
    let store: Store
    let now = Date(timeIntervalSince1970: 1_800_000_000.25)
    let series = Work(id: "s", kind: .series, title: "A Series", numbers: [.trakt: "3"])
    let film = Work(id: "f", kind: .film, title: "A Film", year: 2001, numbers: [.imdb: "tt1"])

    init() async throws { store = try await Store.open(nil) }

    func fact(
      _ work: Work, _ event: Fact.Event = .seen(times: 1),
      _ source: Fact.Source = .service(.trakt), at time: Double = 0
    ) -> Fact {
      Fact(event, work.id, source: source, account: "me", changed: now + time)
    }

    @Test func `what is saved comes back as it was`() async throws {
      let facts = [
        fact(film, .seen(times: 3)), fact(film, .notSeen, .person), fact(film, .wanted),
        fact(film, .notWanted, .person), fact(film, .rated(outOfTen: 7.5)),
        fact(film, .answered(.like), .person), fact(series),
      ]
      try await store.save([series, film], facts)
      let all = try await store.all()
      #expect(Set(all.works) == [series, film])
      #expect(Set(all.facts) == Set(facts))
    }

    @Test func `the same from a service changes nothing, and something new takes its place`()
      async throws
    {
      try await store.save([film], [fact(film), fact(film, .wanted, .person)])
      try await store.save([film], [fact(film, at: 9), fact(film, .notWanted, .person, at: 9)])
      #expect(
        Set(try await store.all().facts) == [fact(film), fact(film, .notWanted, .person, at: 9)])
      var renamed = film
      renamed.title = "The Film"
      try await store.save([renamed], [fact(film, .seen(times: 2), at: 9)])
      let all = try await store.all()
      #expect(all.works == [renamed])
      #expect(all.facts.contains(fact(film, .seen(times: 2), at: 9)))
      #expect(all.facts.count == 2)
    }

    @Test func `what cannot be read is counted and kept, and stops nothing else`() async throws {
      let facts = [fact(film), fact(series), fact(film, .wanted)]
      try await store.save([series, film], facts)
      try await store.spoil(fact: facts[2].id)
      #expect(try await store.all().facts.count == 2)
      #expect(try await store.all().unread == 1)
      try await store.spoil(work: "s")
      #expect(try await store.all().facts == [facts[0]])
      #expect(try await store.all().unread == 2)
      // Fetched again, it is still not written over.
      try await store.save([series, film], facts)
      #expect(try await store.all().unread == 2)
      try await store.deleteEverything(now: now)
      #expect(try await store.all().unread == 0)
    }

    @Test func `the diary becomes one state for each title, without the days`() async throws {
      func line(_ id: String, _ work: String, _ event: String, day: Int, by: String? = "trakt")
        -> (name: String, work: String, content: String)
      {
        let source = by.map { #"{"service":{"_0":"\#($0)"}}"# } ?? #"{"person":{}}"#
        return (
          id, work,
          #"{"id":"\#(id)","work":"\#(work)","event":\#(event),"day":{"year":2026,"month":3,"day":\#(day)},"time":\#(day * 1000),"source":\#(source),"added":\#(day)}"#
        )
      }
      let watched = #"{"watched":{"again":false}}"#
      try await store.old(
        works: [
          ("f", #"{"id":"f","kind":"film","title":"A Film","year":2001,"numbers":{"imdb":"tt1"}}"#),
          ("g", #"{"id":"g","kind":"game","title":"A Game","numbers":{}}"#),
          ("s", #"{"id":"s","kind":"series","title":"A Series","numbers":{"trakt":"3"}}"#),
          (
            "e1",
            #"{"id":"e1","kind":"episode","episode":{"series":"s","season":1,"number":1},"numbers":{}}"#
          ),
          (
            "e2",
            #"{"id":"e2","kind":"episode","episode":{"series":"s","season":1,"number":2},"numbers":{}}"#
          ),
          (
            "x",
            #"{"id":"x","kind":"episode","episode":{"series":"gone","season":1,"number":2},"numbers":{}}"#
          ),
        ],
        facts: [
          line("trakt me 1", "f", watched, day: 1), line("trakt me 2", "f", watched, day: 2),
          line("u1", "f", watched, day: 3, by: nil),
          line("trakt me rating f a 6.0", "f", #"{"rated":{"outOfTen":6}}"#, day: 1),
          line("trakt me rating f b 8.0", "f", #"{"rated":{"outOfTen":8}}"#, day: 2),
          line("trakt me wanted f", "f", #"{"wanted":{}}"#, day: 4),
          line("u2", "g", #"{"played":{"minutes":70}}"#, day: 5, by: nil),
          line("trakt me 3", "e1", watched, day: 1), line("trakt me 4", "e2", watched, day: 1),
          line("trakt me rating e1 a 2.0", "e1", #"{"rated":{"outOfTen":2}}"#, day: 1),
          line("u3", "s", #"{"wanted":{}}"#, day: 1, by: nil),
          line("u4", "s", #"{"unwanted":{}}"#, day: 2, by: nil),
          line("trakt me 5", "x", watched, day: 1),
        ])
      let all = try await store.all()
      #expect(all.unread == 1)
      #expect(Set(all.works) == [film, series, Work(id: "g", kind: .game, title: "A Game")])
      let events = Dictionary(uniqueKeysWithValues: all.facts.map { ($0.id, $0.event) })
      #expect(
        events == [
          "trakt me seen f": .seen(times: 2), "person seen f": .seen(times: 1),
          "trakt me rated f": .rated(outOfTen: 8), "trakt me wanted f": .wanted,
          "person seen g": .seen(times: 1), "trakt me seen s": .seen(times: 2),
          "person wanted s": .notWanted,
        ])
      let library = Library(facts: all.facts, works: all.works)
      #expect(library.titles.filter(\.isSeen).count == 3)
      // Once is enough, and nothing about the days is left.
      let again = try await store.all()
      #expect(Set(again.facts) == Set(all.facts))
      #expect(try await store.contents().filter { $0.contains("\"day\"") }.count == 1)
    }

    @Test func `disconnecting deletes what only the service gave`() async throws {
      try await store.save(
        [series, film], [fact(film), fact(series), fact(series, .wanted, .person)])
      try await store.disconnect(.trakt, deleting: true, now: now)
      let all = try await store.all()
      #expect(all.works == [series])
      #expect(all.facts == [fact(series, .wanted, .person)])
    }

    @Test func `what is taken away takes only its own works with it`() async throws {
      try await store.save(
        [series, film], [fact(film), fact(series), fact(series, .wanted, .person)])
      #expect(try await store.delete([fact(film).id, fact(series).id, "not there"]) == ["f"])
      #expect(try await store.all().facts == [fact(series, .wanted, .person)])
      #expect(try await store.delete([fact(series, .wanted, .person).id]) == ["s"])
      #expect(try await store.all().works.isEmpty)
    }

    @Test func `disconnecting can keep what was fetched`() async throws {
      try await store.save([film], [fact(film)])
      try await store.disconnect(.trakt, deleting: false, now: now)
      #expect(try await store.all().facts.count == 1)
      #expect(try await store.off() == [.trakt: now])
    }

    @Test func `an answer on its way when the person disconnects is not saved`() async throws {
      try await store.disconnect(.trakt, deleting: true, now: now)
      await #expect(throws: Store.Failure.off(.trakt)) {
        try await store.save([film], [fact(film)])
      }
      #expect(try await store.all().works.isEmpty)
      try await store.connect(.trakt)
      try await store.save([film], [fact(film)])
      #expect(try await store.all().facts.count == 1)
    }

    @Test func `nothing comes back after everything is deleted`() async throws {
      try await store.save([film], [fact(film), fact(film, .wanted, .person)])
      try await store.deleteEverything(now: now)
      await #expect(throws: Store.Failure.off(.trakt)) {
        try await store.save([film], [fact(film)])
      }
      let all = try await store.all()
      #expect(all.works.isEmpty && all.facts.isEmpty)
      // Every service alike, so it does not tell which was used.
      #expect(try await store.off().count == Service.allCases.count)
    }

    @Test func `a choice to delete stands until the service is connected`() async throws {
      try await store.disconnect(.trakt, deleting: true, now: now)
      try await store.disconnect(.trakt, deleting: false, now: now)
      #expect(try await store.emptied() == [.trakt])
      try await store.connect(.trakt)
      #expect(try await store.emptied().isEmpty)
    }

    @Test func `it is there after the app is started again`() async throws {
      let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      defer { try? FileManager.default.removeItem(at: folder) }
      let file = folder.appending(path: "media.store")
      try await Store.open(file).save([film], [fact(film)])
      #expect(try await Store.open(file).all().facts == [fact(film)])
    }

    @Test func `keeping first and deleting afterwards deletes`() async throws {
      try await store.save([film], [fact(film)])
      try await store.disconnect(.trakt, deleting: false, now: now)
      try await store.disconnect(.trakt, deleting: true, now: now)
      #expect(try await store.all().facts.isEmpty)
      #expect(try await store.off().count == 1)
    }

    @Test(.timeLimit(.minutes(2))) func `a large library is saved and read`() async throws {
      let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      defer { try? FileManager.default.removeItem(at: folder) }
      // In a file, since a question about names is answered there by the database itself.
      let store = try await Store.open(folder.appending(path: "media.store"))
      let works = (0..<5_000).map { Work(id: "f\($0)", kind: .film, title: "Film \($0)") }
      let clock = ContinuousClock()
      let all = try await clock.measure { try await store.save(works, works.map { fact($0) }) }
      let one = try await clock.measure {
        try await store.save([works[0]], [fact(works[0], .answered(.like), .person)])
      }
      let read = try await clock.measure { _ = try await store.all() }
      print("5,000 titles: all in \(all), one more in \(one), read in \(read)")
      #expect(try await store.all().facts.count == 5_001)
    }
  }
#endif
