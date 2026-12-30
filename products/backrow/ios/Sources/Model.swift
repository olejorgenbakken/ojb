import Foundation
import Media
import Network
import Observation

/// What the pages show, and the only one that writes to the store.
@Observable
final class Model {
  nonisolated enum Tab { case taste, history, search }

  private(set) var library: Library
  /// What Wikidata says, from the file in the app.
  private(set) var openFacts = OpenFacts.none
  /// Nothing is said to be missing before the store has been read.
  private(set) var isOpen = false
  /// Why what is saved could not be opened.
  private(set) var couldNotOpen: String?
  /// Lines that are saved and cannot be read.
  private(set) var unreadLines = 0
  var tab = Tab.taste
  /// The pages that are open on Taste.
  var tastePath: [Route] = []
  var historyPath: [Route] = []
  var searchPath: [Route] = []
  /// The row in Settings that the privacy page goes back to.
  @ObservationIgnored var rowInSettings: String?
  /// When it comes back, what failed is asked for again.
  private(set) var isOnline = true
  /// What went wrong last, for the person to read.
  var problem: String?
  /// While one title at a time lies over the tabs.
  var isAnswering = false
  /// While the filters of History lie over the tabs.
  var isFiltering = false
  /// Where the network starts, while it lies over the tabs.
  var networkStart: NetworkStart?
  var networkZoom: NetworkZoom?

  /// What can be felt. The repo owner chooses each one.
  nonisolated enum Haptic { case letsGo, like, dislike, done, choose, enter }
  nonisolated struct Felt: Equatable { let haptic: Haptic, turn: Int }
  var hasHaptics = UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true {
    didSet { UserDefaults.standard.set(hasHaptics, forKey: "haptics") }
  }
  /// The last one, for the page in front to play.
  private(set) var felt: Felt?

  /// What History is narrowed to.
  var chosen = Narrowing()
  /// What is searched for in History.
  var historyText = ""
  /// What is searched for in Search.
  var searched = "" {
    didSet {
      guard searched != oldValue else { return }
      // Words that somebody has changed are their own, but the question is answered first.
      if searched.isEmpty || maySearchShared != nil { isFromSharing = false }
      if !searched.isEmpty { sharedWithoutTitle = nil }
    }
  }
  var isSearching = false
  /// While what is searched for came from another app and is not changed.
  var isFromSharing = false
  /// If words from another app are sent to Trakt at once. Nothing until it is answered.
  var maySearchShared = UserDefaults.standard.object(forKey: "shared") as? Bool {
    didSet { UserDefaults.standard.set(maySearchShared, forKey: "shared") }
  }
  /// What was shared when no title was found in it, until somebody writes or leaves Search.
  var sharedWithoutTitle: String?
  /// Changes when the same is to be searched for again.
  var searchTurn = 0

  @ObservationIgnored let posters = Posters()
  @ObservationIgnored let finder = Finder()
  /// The pages that have been open since the start, so that they are whole the next time.
  @ObservationIgnored var pages: [Work.ID: More] = [:]
  @ObservationIgnored var listings: [Listing: [Trakt.Listed]] = [:]
  /// What the lists have said of titles, for the pages that have not been open.
  @ObservationIgnored private(set) var details: [Work.ID: Trakt.Details] = [:]

  // Suggestions.swift
  /// If Trakt may be asked about what follows from what is marked and liked.
  var isSuggesting = UserDefaults.standard.object(forKey: "suggestions") as? Bool ?? true {
    didSet {
      UserDefaults.standard.set(isSuggesting, forKey: "suggestions")
      if isSuggesting { return }
      do {
        try forgetAnswers()
      } catch {
        problem = "The last suggestions could not be deleted. \(Self.reason(error))"
      }
    }
  }
  /// What the person has said that they should follow.
  var following = Model.savedFollowing() {
    didSet {
      saveFollowing()
      suggest()
    }
  }
  /// What Screen Time lets through. It is read again each time the app comes to the front.
  var limit = AgeLimit() { didSet { suggest() } }
  /// What Trakt has said, under the id of each question.
  @ObservationIgnored var answers: [Question.ID: Answer] = [:]
  /// Changes when the answers are deleted, so that one on its way is not kept.
  @ObservationIgnored var answersTurn = 0
  var followed: [Followed] = []
  var taste = Taste()
  /// While Trakt is asked for more.
  var isLooking = false
  /// Why there are no suggestions.
  var suggestionsFailed: String?
  /// What Trakt has said of genres and countries for the filters in History.
  var groups: [Question.ID: Answer] = [:]
  @ObservationIgnored var groupsTurn = 0
  /// How many titles are left to ask about.
  var groupsLeft = 0
  var groupsFailed: String?

  @ObservationIgnored private var store: Store?
  @ObservationIgnored private var works: [Work.ID: Work] = [:]
  @ObservationIgnored private var facts: [Fact.ID: Fact] = [:]
  @ObservationIgnored private var isOpening = false
  /// Fast taps are saved in the order they came.
  @ObservationIgnored private var changing: Task<Bool, Never>?

  init() { library = Library(facts: [], works: []) }

  /// Called each time the app comes to the front.
  func open() async {
    readLimit()
    guard !isOpen, !isOpening else { return }
    isOpening = true
    defer { isOpening = false }
    // Beside the store, since it takes a moment to read.
    async let openFacts = Self.openFacts()
    do {
      if isExample {
        let store = try await Store.open(nil)
        try await store.save(Example.works, Example.facts)
        self.store = store
      } else if store == nil {
        try await openFile()
      }
      self.openFacts = await openFacts
      try await load()
      readAnswers()
      // A new person begins with the posters.
      if library.isEmpty, unreadLines == 0 { tastePath = [.choose] }
      isOpen = true
      couldNotOpen = nil
    } catch {
      couldNotOpen = Self.reason(error)
    }
  }

  /// Shows what was shared to the app since the last time. Another app can ask for this too, so nothing is saved.
  func takeOver() {
    let given = UserDefaults.standard
    if isExample, let fake = given.string(forKey: "fake"), searchTurn == 0 {
      searchTurn = 1
      if given.bool(forKey: "forget") { maySearchShared = nil }
      if given.bool(forKey: "cover") { isAnswering = true }
      Task {
        try? await Task.sleep(for: .seconds(3))
        show(fake == "none" ? .noTitle(in: "link") : .field(fake))
      }
      return
    }
    guard isOpen, !isExample, let shared = Handover.folder.flatMap(Handover.take) else { return }
    show(shared)
  }

  private func show(_ shared: Handover) {
    (isAnswering, isFiltering, networkStart, networkZoom) = (false, false, nil, nil)
    searchPath = []
    tab = .search
    let late = UserDefaults.standard.integer(forKey: "late")
    if late == 0 { isSearching = true } else {
      Task {
        try? await Task.sleep(for: .milliseconds(late))
        isSearching = true
      }
    }
    switch shared {
    case .field(let text):
      searched = text
      isFromSharing = true
    case .noTitle(let origin):
      searched = ""
      sharedWithoutTitle = origin
    }
    searchTurn += 1
  }

  /// Taste itself, and not a page that was left open there.
  func showTaste() {
    tastePath = []
    tab = .taste
  }

  func showChoices() {
    tastePath = [.choose]
    tab = .taste
  }

  /// A page on top of where the person is.
  func open(_ route: Route) {
    switch tab {
    case .taste: tastePath.append(route)
    case .history: historyPath.append(route)
    case .search: searchPath.append(route)
    }
  }

  func watchNetwork() async {
    for await path in NWPathMonitor() { isOnline = path.status != .unsatisfied }
  }

  private func openFile() async throws {
    let folder = URL.applicationSupportDirectory
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    store = try await Store.open(folder.appending(path: "media.store"))
    do {
      try Keychain.deleteToken()
    } catch {
      problem = "The old sign-in for Trakt could not be deleted. \(Self.reason(error))"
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
  private func keep(_ works: [Work], _ facts: [Fact]) async throws {
    // What is saved before the rest is read would not be on the pages.
    guard let store, isOpen else { throw NotOpen() }
    try await store.save(works, facts)
    if unreadLines > 0 {
      // The store has kept the row that cannot be read, and not what is new about it.
      try await load()
      return
    }
    for work in works { self.works[work.id] = work }
    for fact in facts { self.facts[fact.id] = fact }
    await count()
  }

  /// Takes facts away, and the works that only they were about.
  private func forget(_ facts: Set<Fact.ID>) async throws {
    guard let store, isOpen else { throw NotOpen() }
    if facts.isEmpty { return }
    let works = try await store.delete(facts)
    for work in works { self.works[work] = nil }
    for fact in facts { self.facts[fact] = nil }
    await count()
  }

  private func count() async {
    library = await Self.library(Array(facts.values), Array(works.values), openFacts)
    suggest()
  }

  @concurrent private static func library(
    _ facts: [Fact], _ works: [Work], _ openFacts: OpenFacts
  ) async -> Library {
    Library(facts: facts, works: works, openFacts: openFacts)
  }

  /// The tests read the same file, and without it the rest of the app is as it was.
  @concurrent private static func openFacts() async -> OpenFacts {
    let file = Bundle.main.url(forResource: "wikidata", withExtension: "json")
    return file.flatMap { try? OpenFacts(Data(contentsOf: $0)) } ?? OpenFacts.none
  }

  @discardableResult
  func mark(_ work: Work, seen isSeen: Bool) async -> Bool {
    await change { $0.marking(work, seen: isSeen, now: .now) }
  }

  @discardableResult
  func save(_ work: Work, forLater isSaved: Bool) async -> Bool {
    await change { $0.saving(work, forLater: isSaved, now: .now) }
  }

  @discardableResult
  func refuse(_ work: Work, _ isRefused: Bool) async -> Bool {
    await change { $0.refusing(work, isRefused, now: .now) }
  }

  /// What a list says about its titles, so that nobody has to wait for it again.
  func remember(_ titles: [Trakt.Listed]) {
    posters.remember(titles)
    for title in titles where title.details != nil { details[title.id] = title.details }
  }

  private func forgetPages() {
    pages = [:]
    listings = [:]
    details = [:]
    Web.forgetAnswers()
  }

  func feel(_ haptic: Haptic) {
    if hasHaptics { felt = Felt(haptic: haptic, turn: (felt?.turn ?? 0) + 1) }
  }

  private func feel(_ thumb: Thumb?) {
    if let thumb { feel(thumb == .up ? .like : .dislike) }
  }

  /// - Parameter thumb: nothing to take it back.
  func say(_ thumb: Thumb?, about lead: Lead) {
    feel(thumb)
    following[lead] = thumb
  }

  /// - Parameter opinion: nothing to take the answer back.
  @discardableResult
  func answer(_ opinion: Fact.Opinion?, about work: Work) async -> Bool {
    feel(opinion?.thumb)
    return await change { $0.answering(opinion, about: work, now: .now) }
  }

  /// Saves what the person said. The answer is false when it was not saved.
  private func change(_ say: @escaping (Library) -> Library.Change) async -> Bool {
    await inTurn(orSay: "Not saved.") { try await self.apply(say(self.library)) }
  }

  private func apply(_ change: Library.Change) async throws {
    if !change.facts.isEmpty {
      // The one it is about can be taken away while this is saved, so it is saved once more.
      let known = change.facts.compactMap { works[$0.work] }
      try await keep(change.works + known, change.facts)
    }
    try await forget(change.gone)
  }

  /// - Returns: if it was done.
  private func inTurn(
    orSay failure: String, _ work: @escaping () async throws -> Void
  ) async -> Bool {
    let before = changing
    let task = Task {
      _ = await before?.value
      do {
        try await work()
        return true
      } catch {
        problem = "\(failure) \(Self.reason(error))"
        return false
      }
    }
    changing = task
    return await task.value
  }

  /// Everything, in a file the person can read.
  func export() async throws -> Data { try await Self.file(library, following) }

  @concurrent private static func file(
    _ library: Library, _ following: Following
  ) async throws -> Data {
    try library.export(following)
  }

  func deleteEverything() async {
    let isDone = await inTurn(orSay: "Not deleted.") {
      guard let store = self.store, self.isOpen else { throw NotOpen() }
      // First, since they can be fetched again if the rest is not deleted.
      try self.posters.deleteAll()
      self.forgetPages()
      try self.forgetAnswers()
      try self.forgetGroups()
      try await self.finder.delete()
      if let folder = Handover.folder { try Handover.delete(in: folder) }
      try await store.deleteEverything()
      try await self.load()
      // Trakt can have answered while the rest was deleted.
      self.forgetPages()
      try self.forgetAnswers()
      try self.forgetGroups()
      self.following = Following()
    }
    if isDone {
      chosen = Narrowing()
      historyText = ""
      searched = ""
      maySearchShared = nil
      historyPath = []
      searchPath = []
      showTaste()
    }
  }

  static func reason(_ error: any Error) -> String {
    switch error {
    case let error as Web.Refused: "\(error.service) answered \(error.status)."
    case let error as URLError where error.isOffline: "Offline."
    default: error.localizedDescription
    }
  }

  var isExample: Bool { UserDefaults.standard.bool(forKey: "example") }
}

extension Fact.Opinion {
  init(_ thumb: Thumb) { self = thumb == .up ? .like : .dislike }

  /// Nothing when there is no opinion.
  var thumb: Thumb? {
    switch self {
    case .like: .up
    case .dislike: .down
    case .pass: nil
    }
  }
}

private struct NotOpen: LocalizedError {
  var errorDescription: String? { "What is saved is not open yet." }
}
