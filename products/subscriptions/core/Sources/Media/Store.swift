#if canImport(SwiftData)
  public import Foundation
  import SwiftData

  /// What is saved on the device. Its own sync is off, since it cannot have unique names.
  ///
  /// Each row has its content as one piece, the same that goes encrypted to iCloud. Beside it is
  /// only what a row is found by.
  @ModelActor
  public actor Store {
    public enum Failure: Error, Equatable {
      /// The person has disconnected the service, perhaps while it was being read.
      case off(Service)
    }

    /// - Parameter file: where it is saved, or nothing to keep it in memory for a test.
    ///   The folder must be there.
    ///
    /// Made away from the main thread, since a store works on the thread it was made on.
    @concurrent public static func open(_ file: URL?) async throws -> Store {
      let configuration =
        if let file {
          ModelConfiguration(url: file, cloudKitDatabase: .none)
        } else {
          ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        }
      return Store(
        modelContainer: try ModelContainer(
          for: SavedWork.self, SavedFact.self, SavedSource.self,
          configurations: configuration))
    }

    /// Everything, for the pages to join and count, and how many facts could not be read.
    ///
    /// Those stay in the store as they are, since a newer version of the app can have written them.
    /// A fact with a work that cannot be read is one of them. What is from the time when there was a
    /// diary is moved first.
    public func all() throws -> (works: [Work], facts: [Fact], unread: Int) {
      let decoder = JSONDecoder()
      let works = try modelContext.fetch(FetchDescriptor<SavedWork>()).compactMap {
        try? decoder.decode(Work.self, from: $0.content)
      }
      let known = Set(works.map(\.id))
      let saved = try modelContext.fetch(FetchDescriptor<SavedFact>())
      let facts = saved.compactMap { row in
        known.contains(row.work) ? try? decoder.decode(Fact.self, from: row.content) : nil
      }
      if saved.count > facts.count, try leaveDiary() { return try all() }
      return (works, facts, saved.count - facts.count)
    }

    /// Saves all of it or nothing. A fact takes the place of the one with the same name, unless a
    /// service says the same as before.
    public func save(_ works: [Work], _ facts: [Fact]) throws {
      try change {
        let off = Set(try modelContext.fetch(FetchDescriptor<SavedSource>()).map(\.service))
        for case .service(let service) in Set(facts.map(\.source))
        where off.contains(service.rawValue) {
          throw Failure.off(service)
        }
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let newWorks = Dictionary(works.map { ($0.id, $0) }, uniquingKeysWith: { $1 })
        let savedWorks = Dictionary(
          uniqueKeysWithValues: try saved(newWorks.keys, FetchDescriptor<SavedWork>()) { names in
            #Predicate { names.contains($0.name) }
          }.map { ($0.name, $0) })
        for work in newWorks.values {
          let content = try encoder.encode(work)
          if let saved = savedWorks[work.id] {
            // Each change goes to iCloud, so one that is the same is not written. One that cannot be
            // read can be from a newer version, and stays.
            if let known = try? decoder.decode(Work.self, from: saved.content), known != work {
              saved.content = content
            }
          } else {
            modelContext.insert(SavedWork(name: work.id, content: content))
          }
        }
        let newFacts = Dictionary(facts.map { ($0.id, $0) }, uniquingKeysWith: { $1 })
        let savedFacts = Dictionary(
          uniqueKeysWithValues: try saved(newFacts.keys, FetchDescriptor<SavedFact>()) { names in
            #Predicate { names.contains($0.name) }
          }.map { ($0.name, $0) })
        for fact in newFacts.values {
          let content = try encoder.encode(fact)
          if let saved = savedFacts[fact.id] {
            let known = try? decoder.decode(Fact.self, from: saved.content)
            if fact.source == .person || (known != nil && known?.event != fact.event) {
              saved.content = content
            }
          } else {
            modelContext.insert(SavedFact(fact, content))
          }
        }
      }
    }

    /// The rows with these names. Few are asked for by name, and with many it is faster to read all.
    private func saved<Row: PersistentModel>(
      _ names: some Collection<String>, _ all: FetchDescriptor<Row>,
      where named: ([String]) -> Predicate<Row>
    ) throws -> [Row] {
      guard names.count <= 2_000 else { return try modelContext.fetch(all) }
      let names = Array(names)
      return try stride(from: 0, to: names.count, by: 500).flatMap { start in
        var some = all
        some.predicate = named(Array(names[start..<min(start + 500, names.count)]))
        return try modelContext.fetch(some)
      }
    }

    /// The services that are off, and since when.
    public func off() throws -> [Service: Date] {
      Dictionary(
        uniqueKeysWithValues: try modelContext.fetch(FetchDescriptor<SavedSource>())
          .compactMap { source in Service(rawValue: source.service).map { ($0, source.since) } })
    }

    /// The services whose facts every device deletes.
    func emptied() throws -> Set<Service> {
      Set(
        try modelContext.fetch(FetchDescriptor<SavedSource>()).filter(\.isEmptied)
          .compactMap { Service(rawValue: $0.service) })
    }

    /// Turns a service off. What it gave is kept or deleted, as the person chose.
    public func disconnect(_ service: Service, deleting: Bool, now: Date) throws {
      try change {
        let name = service.rawValue
        try turnOff(service, isEmptied: deleting, now: now)
        if deleting { _ = try deleteFacts { $0.service == name } }
      }
    }

    /// Deletes facts, and the works that only they were about.
    ///
    /// - Returns: the works that are deleted.
    public func delete(_ facts: Set<Fact.ID>) throws -> Set<Work.ID> {
      var works: Set<Work.ID> = []
      try change { works = try deleteFacts { facts.contains($0.name) } }
      return works
    }

    private func deleteFacts(where isGone: (SavedFact) -> Bool) throws -> Set<Work.ID> {
      var used: Set<Work.ID> = []
      for fact in try modelContext.fetch(FetchDescriptor<SavedFact>()) {
        if isGone(fact) {
          modelContext.delete(fact)
        } else {
          used.insert(fact.work)
        }
      }
      var gone: Set<Work.ID> = []
      for work in try modelContext.fetch(FetchDescriptor<SavedWork>())
      where !used.contains(work.name) {
        gone.insert(work.name)
        modelContext.delete(work)
      }
      return gone
    }

    /// Turns a service on again.
    public func connect(_ service: Service) throws {
      try change {
        for source in try modelContext.fetch(FetchDescriptor<SavedSource>())
        where source.service == service.rawValue {
          modelContext.delete(source)
        }
      }
    }

    /// Deletes everything, and turns every service off so that an answer on its way is not saved.
    public func deleteEverything(now: Date) throws {
      try change {
        for row in try modelContext.fetch(FetchDescriptor<SavedWork>()) { modelContext.delete(row) }
        for row in try modelContext.fetch(FetchDescriptor<SavedFact>()) { modelContext.delete(row) }
        for service in Service.allCases { try turnOff(service, isEmptied: true, now: now) }
      }
    }

    private func turnOff(_ service: Service, isEmptied: Bool, now: Date) throws {
      let sources = try modelContext.fetch(FetchDescriptor<SavedSource>())
      guard let known = sources.first(where: { $0.service == service.rawValue }) else {
        modelContext.insert(
          SavedSource(service: service.rawValue, since: now, isEmptied: isEmptied))
        return
      }
      known.since = now
      // Another device can have been away since the person chose to delete.
      known.isEmptied = known.isEmptied || isEmptied
    }

    /// The first builds had a diary, with a fact for each day and works for the episodes. Each title
    /// there is seen, and the days go. What cannot be read stays as it is.
    ///
    /// - Returns: if there was anything to move.
    private func leaveDiary() throws -> Bool {
      let decoder = JSONDecoder()
      var titles: Set<Work.ID> = []
      var episodes: [Work.ID: Work.ID] = [:]
      let works = try modelContext.fetch(FetchDescriptor<SavedWork>())
      for row in works {
        if let episode = try? decoder.decode(DiaryEpisode.self, from: row.content) {
          episodes[row.name] = episode.episode.series
        } else if (try? decoder.decode(Work.self, from: row.content)) != nil {
          titles.insert(row.name)
        }
      }
      var moved: [Fact.ID: Fact] = [:]
      var old: [SavedFact] = []
      for row in try modelContext.fetch(FetchDescriptor<SavedFact>()) {
        let title = episodes[row.work] ?? row.work
        guard titles.contains(title),
          let line = try? decoder.decode(DiaryLine.self, from: row.content)
        else { continue }
        old.append(row)
        // A rating of an episode is not one of the series.
        if case .rated = line.event, title != row.work { continue }
        let fact = Fact(
          line.event.now, title, source: line.source, account: line.account,
          changed: line.time ?? line.added)
        guard let known = moved[fact.id] else {
          moved[fact.id] = fact
          continue
        }
        let newest = fact.isNewer(than: known) ? fact : known
        moved[fact.id] =
          if case .seen(let times) = known.event {
            Fact(
              .seen(times: times + 1), title, source: line.source, account: line.account,
              changed: newest.changed)
          } else {
            newest
          }
      }
      if old.isEmpty { return false }
      try change {
        // An episode without its series is one that cannot be read.
        for row in works {
          if let series = episodes[row.name], titles.contains(series) { modelContext.delete(row) }
        }
        let encoder = JSONEncoder()
        for row in old {
          // Some keep their name, and a name can only be there once.
          if let fact = moved.removeValue(forKey: row.name) {
            row.work = fact.work
            row.content = try encoder.encode(fact)
          } else {
            modelContext.delete(row)
          }
        }
        for fact in moved.values {
          modelContext.insert(SavedFact(fact, try encoder.encode(fact)))
        }
      }
      return true
    }

    private func change(_ body: () throws -> Void) throws {
      do {
        try body()
        try modelContext.save()
      } catch {
        modelContext.rollback()
        throw error
      }
    }
  }

  /// An episode as it was saved when there was a diary.
  private struct DiaryEpisode: Decodable {
    struct Place: Decodable { let series: Work.ID }
    let episode: Place
  }

  /// A fact as it was saved when there was a diary. Only those have `added`.
  private struct DiaryLine: Decodable {
    enum Event: Decodable {
      case watched(again: Bool)
      case played(minutes: Int?)
      case rated(outOfTen: Double)
      case wanted, unwanted
      case answered(Fact.Opinion)

      var now: Fact.Event {
        switch self {
        case .watched, .played: .seen(times: 1)
        case .rated(let rating): .rated(outOfTen: rating)
        case .wanted: .wanted
        case .unwanted: .notWanted
        case .answered(let opinion): .answered(opinion)
        }
      }
    }
    let id: String
    let event: Event
    let source: Fact.Source
    let time: Date?
    let added: Date

    /// It is the second word of a fact from a service.
    var account: String? {
      source == .person ? nil : id.split(separator: " ").dropFirst().first.map(String.init)
    }
  }

  @Model
  final class SavedWork {
    @Attribute(.unique) var name: String
    /// Not used any more. The form of the database is only changed when that is tried on a device.
    var series: String?
    var content: Data

    init(name: String, content: Data) {
      self.name = name
      self.content = content
    }
  }

  @Model
  final class SavedFact {
    @Attribute(.unique) var name: String
    var work: String
    /// Nothing when the person added it.
    var service: String?
    var content: Data

    init(_ fact: Fact, _ content: Data) {
      name = fact.id
      work = fact.work
      if case .service(let source) = fact.source { service = source.rawValue }
      self.content = content
    }
  }

  /// A service that is off. One that is on has no row.
  @Model
  final class SavedSource {
    @Attribute(.unique) var service: String
    var since: Date
    /// The other devices delete what it gave too.
    var isEmptied: Bool

    init(service: String, since: Date, isEmptied: Bool) {
      self.service = service
      self.since = since
      self.isEmptied = isEmptied
    }
  }
#endif
