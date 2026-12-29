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

  struct StoreTests {
    let store: Store
    let now = Date(timeIntervalSince1970: 1_800_000_000.25)
    let series = Work(id: "s", kind: .series, title: "A Series", numbers: [.trakt: "3"])
    let episode = Work(
      id: "e", kind: .episode, episode: Work.Episode(series: "s", season: 1, number: 2))
    let film = Work(id: "f", kind: .film, title: "A Film", year: 2001, numbers: [.imdb: "tt1"])

    init() async throws { store = try await Store.open(nil) }

    func fact(
      _ id: String, _ work: Work, _ event: Fact.Event = .watched(),
      _ source: Fact.Source = .service(.trakt)
    ) -> Fact {
      Fact(
        id: id, work: work.id, event: event, day: Day(year: 2026, month: 3, day: 1), time: now,
        source: source, added: now)
    }

    @Test func `what is saved comes back as it was`() async throws {
      let events: [Fact.Event] = [
        .watched(again: true), .played(minutes: nil), .heard(times: 3), .rated(outOfTen: 7.5),
        .wanted, .unwanted, .answered(.like),
      ]
      let facts = events.enumerated().map { fact("\($0.offset)", film, $0.element) }
      try await store.save([series, episode, film], facts)
      let all = try await store.all()
      #expect(Set(all.works) == [series, episode, film])
      #expect(Set(all.facts) == Set(facts))
    }

    @Test func `saving again changes no fact from a service, but one from the person`() async throws
    {
      try await store.save([film], [fact("1", film), fact("2", film, .wanted, .person)])
      var renamed = film
      renamed.title = "The Film"
      try await store.save(
        [renamed], [fact("1", film, .wanted), fact("2", film, .answered(.pass), .person)])
      let all = try await store.all()
      #expect(all.works == [renamed])
      #expect(
        Set(all.facts) == [fact("1", film), fact("2", film, .answered(.pass), .person)])
    }

    @Test func `what cannot be read is counted and kept, and stops nothing else`() async throws {
      let facts = [fact("1", film), fact("2", episode), fact("3", film, .wanted)]
      try await store.save([series, episode, film], facts)
      try await store.spoil(fact: "3")
      #expect(try await store.all().facts.count == 2)
      #expect(try await store.all().unread == 1)
      // Without its series an episode has no line.
      try await store.spoil(work: "s")
      #expect(try await store.all().facts == [facts[0]])
      #expect(try await store.all().unread == 2)
      // Fetched again, it is still not written over.
      try await store.save([series, episode, film], facts)
      #expect(try await store.all().unread == 2)
      try await store.deleteEverything(now: now)
      #expect(try await store.all().unread == 0)
    }

    @Test func `disconnecting deletes what only the service gave`() async throws {
      try await store.save(
        [series, episode, film],
        [fact("1", film), fact("2", episode), fact("3", episode, .wanted, .person)])
      try await store.disconnect(.trakt, deleting: true, now: now)
      let all = try await store.all()
      #expect(Set(all.works) == [series, episode])
      #expect(all.facts.map(\.id) == ["3"])
    }

    @Test func `what is taken away takes only its own works with it`() async throws {
      try await store.save(
        [series, episode, film],
        [fact("1", film), fact("2", episode), fact("3", episode, .wanted, .person)])
      #expect(try await store.delete(["1", "2", "not there"]) == ["f"])
      #expect(try await store.all().facts.map(\.id) == ["3"])
      #expect(try await store.delete(["3"]) == ["s", "e"])
      #expect(try await store.all().works.isEmpty)
    }

    @Test func `disconnecting can keep what was fetched`() async throws {
      try await store.save([film], [fact("1", film)])
      try await store.disconnect(.trakt, deleting: false, now: now)
      #expect(try await store.all().facts.count == 1)
      #expect(try await store.off() == [.trakt: now])
    }

    @Test func `an answer on its way when the person disconnects is not saved`() async throws {
      try await store.disconnect(.trakt, deleting: true, now: now)
      await #expect(throws: Store.Failure.off(.trakt)) {
        try await store.save([film], [fact("1", film)])
      }
      #expect(try await store.all().works.isEmpty)
      try await store.connect(.trakt)
      try await store.save([film], [fact("1", film)])
      #expect(try await store.all().facts.count == 1)
    }

    @Test func `nothing comes back after everything is deleted`() async throws {
      try await store.save([film], [fact("1", film), fact("2", film, .wanted, .person)])
      try await store.deleteEverything(now: now)
      await #expect(throws: Store.Failure.off(.trakt)) {
        try await store.save([film], [fact("1", film)])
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
      try await Store.open(file).save([film], [fact("1", film)])
      #expect(try await Store.open(file).all().facts == [fact("1", film)])
    }

    @Test func `keeping first and deleting afterwards deletes`() async throws {
      try await store.save([film], [fact("1", film)])
      try await store.disconnect(.trakt, deleting: false, now: now)
      try await store.disconnect(.trakt, deleting: true, now: now)
      #expect(try await store.all().facts.isEmpty)
      #expect(try await store.off().count == 1)
    }

    @Test(.timeLimit(.minutes(2))) func `a long diary is saved and read`() async throws {
      let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      defer { try? FileManager.default.removeItem(at: folder) }
      // In a file, since a question about names is answered there by the database itself.
      let store = try await Store.open(folder.appending(path: "media.store"))
      let works = (0..<5_000).map { Work(id: "f\($0)", kind: .film, title: "Film \($0)") }
      let facts = (0..<50_000).map { fact("\($0)", works[$0 % works.count]) }
      let clock = ContinuousClock()
      let all = try await clock.measure { try await store.save(works, facts) }
      var times = ["all in \(all)"]
      var count = facts.count
      for new in [1, 500, 5_000] {
        // As many that are there already, so that both are looked for.
        let more = (count..<count + new).map { fact("\($0)", works[$0 % works.count]) }
        let time = try await clock.measure {
          try await store.save(Array(works.prefix(new)), more + facts.prefix(new))
        }
        times.append("\(new) more in \(time)")
        count += new
      }
      let read = try await clock.measure { _ = try await store.all() }
      print("50,000 facts: \(times.joined(separator: ", ")), read in \(read)")
      #expect(try await store.all().facts.count == count)
      #expect(try await store.all().works.count == works.count)
    }
  }
#endif
