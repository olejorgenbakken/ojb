import Foundation
import Media
import Observation

/// What the pages show, and the only one that writes to the store.
@Observable
final class Model {
  nonisolated enum Tab { case home, library, search }

  private(set) var library: Library
  /// Nothing is said to be missing before the store has been read.
  private(set) var isOpen = false
  private(set) var couldNotOpen = false
  var tab = Tab.home
  /// What went wrong last, for the person to read.
  var problem: String?
  var hasProblem: Bool {
    get { problem != nil }
    set { if !newValue { problem = nil } }
  }

  // Trakt.swift
  var trakt = TraktState.off
  var unread: [String?] = []
  @ObservationIgnored var access: Trakt.Access?
  @ObservationIgnored var reading: Task<Void, Never>?

  @ObservationIgnored private(set) var store: Store?
  @ObservationIgnored private var works: [Work.ID: Work] = [:]
  @ObservationIgnored private var facts: [Fact.ID: Fact] = [:]
  @ObservationIgnored private var isOpening = false
  @ObservationIgnored private var counted = 0
  @ObservationIgnored private var today: Day

  init() {
    let today = Day(.now, in: .current)
    self.today = today
    library = Library(facts: [], works: [], today: today, calendar: .current)
  }

  /// Called each time the app comes to the front.
  func open() async {
    if !isOpen {
      guard !isOpening else { return }
      isOpening = true
      defer { isOpening = false }
      do {
        if isExample {
          let store = try await Store.open(nil)
          try await store.save(Example.works, Example.facts(today: .now))
          self.store = store
        } else {
          if store == nil { try await openFile() }
        }
        try await load()
        isOpen = true
        couldNotOpen = false
      } catch {
        couldNotOpen = true
        problem = "The diary could not be opened. \(error)"
        return
      }
    } else if today != Day(.now, in: .current) {
      await count()
    }
    fetchTraktIfOld()
  }

  private func openFile() async throws {
    let folder = URL.applicationSupportDirectory
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = folder.appending(path: "media.store")
    let isNew = !FileManager.default.fileExists(atPath: file.path(percentEncoded: false))
    let store = try await Store.open(file)
    self.store = store
    do {
      // The Keychain outlives an app that is deleted.
      if isNew { try Keychain.delete(.trakt) }
      if let token = try Keychain.token(for: .trakt) { useTrakt(token) }
    } catch {
      // The diary can be used without Trakt.
      problem = "The sign-in for Trakt could not be read. \(error)"
    }
  }

  private func load() async throws {
    guard let store else { return }
    let all = try await store.all()
    works = Dictionary(all.works.map { ($0.id, $0) }) { _, new in new }
    facts = Dictionary(all.facts.map { ($0.id, $0) }) { _, new in new }
    await count()
  }

  /// Saves first, so that a page never shows what is not saved.
  func keep(_ works: [Work], _ facts: [Fact]) async throws {
    guard let store else { return }
    try await store.save(works, facts)
    for work in works { self.works[work.id] = work }
    for fact in facts where fact.source == .person || self.facts[fact.id] == nil {
      self.facts[fact.id] = fact
    }
    await count()
  }

  private func count() async {
    today = Day(.now, in: .current)
    counted += 1
    let turn = counted
    let library = await Self.library(Array(facts.values), Array(works.values), today)
    // Another one can have begun later and be done already.
    if turn == counted { self.library = library }
  }

  @concurrent private static func library(
    _ facts: [Fact], _ works: [Work], _ today: Day
  ) async -> Library {
    Library(facts: facts, works: works, today: today, calendar: .current)
  }

  /// Saves what the person added. The answer is false when it was not saved.
  @discardableResult
  func add(
    _ event: Fact.Event, to work: Work, series: Work? = nil, on day: Day? = nil
  ) async -> Bool {
    let new = library.adding(
      event, to: work, series: series, on: day ?? Day(.now, in: .current), now: .now)
    do {
      try await keep(new.works, [new.fact])
      return true
    } catch {
      problem = "Not saved. \(error)"
      return false
    }
  }

  /// Everything, in a file the person can read.
  func export() async throws -> Data {
    try await Self.file(Export(works: Array(works.values), facts: Array(facts.values)))
  }

  private nonisolated struct Export: Encodable, Sendable {
    let works: [Work], facts: [Fact]
  }

  @concurrent private static func file(_ export: Export) async throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    encoder.dateEncodingStrategy = .iso8601
    return try encoder.encode(export)
  }

  func disconnectTrakt(deleting: Bool) async {
    await leaveTrakt { store in
      try await store.disconnect(.trakt, deleting: deleting, now: .now)
    }
  }

  func deleteEverything() async {
    await leaveTrakt { store in try await store.deleteEverything(now: .now) }
  }

  private func leaveTrakt(_ change: (Store) async throws -> Void) async {
    guard let store else { return }
    let token = await endTrakt()
    do {
      if !isExample { try Keychain.delete(.trakt) }
      try await change(store)
      try await load()
    } catch {
      problem = "Not deleted. \(error)"
    }
    if let token { await revoke(token) }
  }

  var isExample: Bool { UserDefaults.standard.bool(forKey: "example") }
}
