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
  /// Why what is saved could not be opened.
  private(set) var couldNotOpen: String?
  /// Lines that are saved and cannot be read.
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

  // Suggestions.swift
  var related: [Work.ID: [Work]] = [:]
  /// Why there are no suggestions.
  var suggestionsFailed: String?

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
  /// Fast taps are saved in the order they came.
  @ObservationIgnored private var changing: Task<Bool, Never>?

  init() { library = Library(facts: [], works: []) }

  /// Called each time the app comes to the front.
  func open() async {
    if !isOpen {
      guard !isOpening else { return }
      isOpening = true
      defer { isOpening = false }
      do {
        if isExample {
          let store = try await Store.open(nil)
          try await store.save(Example.works, Example.facts)
          self.store = store
        } else {
          if store == nil { try await openFile() }
        }
        try await load()
        // A new person begins with the posters.
        if library.titles.isEmpty, unreadLines == 0, trakt == .off { homePath = [.choose] }
        isOpen = true
        couldNotOpen = nil
      } catch {
        couldNotOpen = Self.reason(error)
        return
      }
    }
    fetchTraktIfOld()
  }

  /// Home itself, and not a page that was left open there.
  func showHome() {
    homePath = []
    tab = .home
  }

  func showChoices() {
    homePath = [.choose]
    tab = .home
  }

  private func openFile() async throws {
    let folder = URL.applicationSupportDirectory
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    store = try await Store.open(folder.appending(path: "media.store"))
    do {
      try openTrakt()
    } catch {
      // The app can be used without Trakt.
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
    // One from a service that says the same as before stays as it was, as in the store.
    for fact in facts where fact.source == .person || self.facts[fact.id]?.event != fact.event {
      self.facts[fact.id] = fact
    }
    await count()
  }

  /// Takes facts away, and the works that only they were about.
  func forget(_ facts: Set<Fact.ID>) async throws {
    guard let store, isOpen else { throw AccountFailure.notOpen }
    if facts.isEmpty { return }
    let works = try await store.delete(facts)
    for work in works { self.works[work] = nil }
    for fact in facts { self.facts[fact] = nil }
    await count()
  }

  private func count() async {
    counted += 1
    let turn = counted
    let library = await Self.library(Array(facts.values), Array(works.values))
    // Another one can have begun later and be done already.
    if turn == counted { self.library = library }
  }

  @concurrent private static func library(_ facts: [Fact], _ works: [Work]) async -> Library {
    Library(facts: facts, works: works)
  }

  @discardableResult
  func mark(_ work: Work, seen isSeen: Bool) async -> Bool {
    await change { $0.marking(work, seen: isSeen, now: .now) }
  }

  @discardableResult
  func save(_ work: Work, forLater isSaved: Bool) async -> Bool {
    await change { $0.saving(work, forLater: isSaved, now: .now) }
  }

  /// - Parameter opinion: nothing to take the answer back.
  @discardableResult
  func answer(_ opinion: Fact.Opinion?, about work: Work) async -> Bool {
    await change { $0.answering(opinion, about: work, now: .now) }
  }

  /// Saves what the person said. The answer is false when it was not saved.
  private func change(_ say: @escaping (Library) -> Library.Change) async -> Bool {
    let before = changing
    let task = Task {
      _ = await before?.value
      return await make(say(library))
    }
    changing = task
    return await task.value
  }

  private func make(_ change: Library.Change) async -> Bool {
    do {
      if !change.facts.isEmpty {
        // The one it is about can be taken away while this is saved, so it is saved once more.
        let known = change.facts.compactMap { works[$0.work] }
        try await keep(change.works + known, change.facts)
      }
      try await forget(change.gone)
      return true
    } catch {
      problem = "Not saved. \(Self.reason(error))"
      return false
    }
  }

  /// Everything, in a file the person can read.
  func export() async throws -> Data { try await Self.file(library) }

  @concurrent private static func file(_ library: Library) async throws -> Data {
    try library.export()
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
