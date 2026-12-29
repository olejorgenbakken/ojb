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
  /// Why the diary could not be opened.
  private(set) var couldNotOpen: String?
  /// Lines in the diary that are saved and cannot be read.
  private(set) var unreadLines = 0
  var tab = Tab.home
  /// The pages that are open on Home.
  var homePath: [Route] = []
  /// What went wrong last, for the person to read.
  var problem: String?
  var hasProblem: Bool {
    get { problem != nil }
    set { if !newValue { problem = nil } }
  }

  @ObservationIgnored let posters = Posters()

  // Trakt.swift
  var trakt = TraktState.off
  var unread: [String?] = []
  /// While Trakt is connected or disconnected, or everything is deleted. One at a time.
  var isChangingAccount = false
  @ObservationIgnored var access: Trakt.Access?
  @ObservationIgnored var reading: Task<Void, Never>?

  @ObservationIgnored private(set) var store: Store?
  @ObservationIgnored private var works: [Work.ID: Work] = [:]
  @ObservationIgnored private(set) var facts: [Fact.ID: Fact] = [:]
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
        couldNotOpen = nil
      } catch {
        couldNotOpen = Self.reason(error)
        return
      }
    } else if today != Day(.now, in: .current) {
      await count()
    }
    fetchTraktIfOld()
  }

  /// The diary itself, and not a page that was left open there.
  func showHome() {
    homePath = []
    tab = .home
  }

  private func openFile() async throws {
    let folder = URL.applicationSupportDirectory
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    store = try await Store.open(folder.appending(path: "media.store"))
    do {
      try openTrakt()
    } catch {
      // The diary can be used without Trakt.
      problem = "The sign-in for Trakt could not be read. \(Self.reason(error))"
    }
  }

  private func load() async throws {
    guard let store else { return }
    let all = try await store.all()
    works = Dictionary(all.works.map { ($0.id, $0) }) { _, new in new }
    facts = Dictionary(all.facts.map { ($0.id, $0) }) { _, new in new }
    unreadLines = all.unread
    await count()
  }

  /// Saves first, so that a page never shows what is not saved.
  func keep(_ works: [Work], _ facts: [Fact]) async throws {
    // What is saved before the rest is read would not be on the pages.
    guard let store, isOpen else { throw AccountFailure.notOpen }
    try await store.save(works, facts)
    if unreadLines > 0 {
      // The store has kept the row that cannot be read, and not what is new about it.
      try await load()
      return
    }
    for work in works { self.works[work.id] = work }
    for fact in facts where fact.source == .person || self.facts[fact.id] == nil {
      self.facts[fact.id] = fact
    }
    await count()
  }

  /// Takes facts away, and the works that only they were about.
  func forget(_ facts: Set<Fact.ID>) async throws {
    guard let store, isOpen else { throw AccountFailure.notOpen }
    if facts.isEmpty { return }
    let works = try await store.delete(facts)
    let gone = works.compactMap { self.works[$0] }
    for work in works { self.works[work] = nil }
    for fact in facts { self.facts[fact] = nil }
    await count()
    try posters.delete(gone)
  }

  /// Takes away what the person added by hand.
  func remove(_ fact: Fact) async {
    do {
      try await forget([fact.id])
    } catch {
      problem = "Not removed. \(Self.reason(error))"
    }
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
      // The one it is about can be taken away while this is saved, so it is saved once more.
      let known = works[new.fact.work]
      let series = known?.episode.flatMap { works[$0.series] }
      try await keep(new.works + [series, known].compactMap(\.self), [new.fact])
      return true
    } catch {
      problem = "Not saved. \(Self.reason(error))"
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
    _ = await leaveTrakt(orSay: "Not disconnected.", deletingPosters: deleting) { store in
      try await store.disconnect(.trakt, deleting: deleting, now: .now)
    }
  }

  func deleteEverything() async {
    let isDone = await leaveTrakt(orSay: "Not deleted.", deletingPosters: true) { store in
      try await store.deleteEverything(now: .now)
    }
    if isDone { showHome() }
  }

  /// Nothing says that it is done before it is.
  ///
  /// - Returns: if it was done.
  private func leaveTrakt(
    orSay failure: String, deletingPosters: Bool, _ change: (Store) async throws -> Void
  ) async -> Bool {
    let store: Store
    do {
      store = try beginChangingAccount()
    } catch {
      problem = "\(failure) \(error.localizedDescription)"
      return false
    }
    defer { isChangingAccount = false }
    if trakt != .off { trakt = .leaving }
    let token = await stopTrakt()
    var isDone = false
    do {
      if !isExample { try Keychain.delete(.trakt) }
      try await change(store)
      try await load()
      if deletingPosters { try posters.deleteAll() }
      isDone = true
    } catch {
      problem = "\(failure) \(Self.reason(error))"
    }
    trakt = .off
    if let token, let left = await revoke(token) {
      problem = [problem, left].compactMap(\.self).joined(separator: "\n\n")
    }
    return isDone
  }

  var isExample: Bool { UserDefaults.standard.bool(forKey: "example") }
}
