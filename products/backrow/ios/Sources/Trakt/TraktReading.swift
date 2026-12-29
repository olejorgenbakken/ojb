import Foundation
import Media
import Network

nonisolated enum TraktState: Equatable {
  case off
  /// When it was fetched last, if it has been.
  case connected(Date?)
  /// How many so far. Trakt's own count is not always right, so there is no total.
  case fetching(Int)
  case stopped(reason: String, isOffline: Bool, fetched: Int)
  /// Trakt has ended the sign-in.
  case ended
  /// Until it is stopped here and what was asked for is deleted.
  case leaving
}

extension Model {
  private static let fetched = "traktFetched"
  /// A token in the Keychain is used only while this is set. It goes with the app when that is
  /// deleted, and the Keychain does not. It is taken away before anything else, so that the person
  /// is signed out also when the app is stopped halfway.
  private static let isSignedIn = "traktIsSignedIn"

  /// If everything there has been fetched once. After that it is done in silence.
  var hasFetchedTrakt: Bool { UserDefaults.standard.object(forKey: Self.fetched) != nil }

  func openTrakt() throws {
    guard UserDefaults.standard.bool(forKey: Self.isSignedIn) else {
      try Keychain.delete(.trakt)
      return
    }
    if let token = try Keychain.token(for: .trakt) { useTrakt(token) }
  }

  private func useTrakt(_ token: Trakt.Token) {
    access = Trakt.Access(
      token, save: { try Keychain.save($0, for: .trakt) }, ask: { try await Web.ask($0) })
    trakt = .connected(UserDefaults.standard.object(forKey: Self.fetched) as? Date)
  }

  /// Asked before the sign-in too, so that nobody signs in for nothing.
  func checkCanConnect() throws {
    if isExample { throw AccountFailure.example }
    if !isOpen { throw AccountFailure.notOpen }
    if isChangingAccount { throw AccountFailure.busy }
  }

  func beginChangingAccount() throws -> Store {
    guard let store else { throw AccountFailure.notOpen }
    if isChangingAccount { throw AccountFailure.busy }
    isChangingAccount = true
    return store
  }

  /// - Parameter request: the one that gives the token, from a sign-in that has just been done.
  func connectTrakt(_ request: URLRequest) async throws {
    try checkCanConnect()
    let store = try beginChangingAccount()
    defer { isChangingAccount = false }
    let answer = try await Web.ask(request)
    guard answer.status == 200 else {
      throw Trakt.Access.Failure.refused(status: answer.status)
    }
    let token = try Trakt.Token(from: answer.body, now: .now)
    // An answer to the old sign-in must not be saved after the service is on again.
    _ = await stopTrakt()
    trakt = .off
    do {
      try await store.connect(.trakt)
      try Keychain.save(token, for: .trakt)
    } catch {
      let left = await revoke(token)
      throw AccountFailure.notSaved(
        [error.localizedDescription, left].compactMap(\.self).joined(separator: " "))
    }
    UserDefaults.standard.set(true, forKey: Self.isSignedIn)
    useTrakt(token)
    fetchTrakt()
  }

  /// Once a day is enough, and by hand when the person wants.
  func fetchTraktIfOld() {
    switch trakt {
    case .connected(let last):
      if let last, Calendar.current.isDateInToday(last) { return }
      fetchTrakt()
    case .stopped: fetchTrakt()
    case .off, .fetching, .ended, .leaving: break
    }
  }

  func fetchTrakt() {
    guard reading == nil, let access else { return }
    trakt = .fetching(0)
    reading = Task {
      await read(with: access)
      reading = nil
    }
  }

  private func read(with access: Trakt.Access) async {
    var count = 0
    var unread: [String?] = []
    do {
      let account = try Trakt.account(
        in: await access.data(for: Trakt.accountRequest, now: .now))
      for list in Trakt.List.allCases {
        let before = count
        let known = facts.values
        let answer = try await Self.read(list, of: account, with: access) { [weak self] new in
          await self?.show(before + new, from: access)
        }
        try await keep(answer.works, answer.facts)
        try await forget(answer.gone(from: known, in: list, of: account))
        count += answer.facts.count
        unread += answer.unread
      }
      guard self.access === access else { return }
      self.unread = unread
      UserDefaults.standard.set(Date.now, forKey: Self.fetched)
      trakt = .connected(.now)
    } catch {
      // The person has disconnected, so there is nothing to say.
      guard self.access === access else { return }
      if error as? Trakt.Access.Failure == .ended {
        trakt = .ended
        return
      }
      let isOffline = (error as? URLError)?.isOffline ?? false
      trakt = .stopped(reason: Self.reason(error), isOffline: isOffline, fetched: count)
      if isOffline { Task { await fetchWhenOnline(with: access) } }
    }
  }

  @concurrent private static func read(
    _ list: Trakt.List, of account: String, with access: Trakt.Access,
    fetched: @escaping @Sendable (Int) async -> Void
  ) async throws -> Trakt.Answer {
    try await Trakt.read(
      list, account: account, now: .now,
      ask: { try await access.data(for: $0, now: .now) }, fetched: fetched)
  }

  private func show(_ count: Int, from access: Trakt.Access) {
    if self.access === access { trakt = .fetching(count) }
  }

  private func fetchWhenOnline(with access: Trakt.Access) async {
    for await path in NWPathMonitor() where path.status == .satisfied { break }
    if self.access === access, case .stopped = trakt { fetchTrakt() }
  }

  static func reason(_ error: any Error) -> String {
    switch error {
    case Trakt.Access.Failure.refused(let status): "Trakt answered \(status)."
    case let error as URLError where error.isOffline: "Offline."
    default: "\(error.localizedDescription)"
    }
  }

  /// Signs out and stops all reading. The token is given back so that it can be ended at Trakt, and
  /// nothing is saved to the Keychain after this.
  func stopTrakt() async -> Trakt.Token? {
    if !isExample {
      UserDefaults.standard.removeObject(forKey: Self.isSignedIn)
      UserDefaults.standard.removeObject(forKey: Self.fetched)
    }
    let access = access
    self.access = nil
    unread = []
    reading?.cancel()
    let token = await access?.end()
    await reading?.value
    return token
  }

  /// - Returns: what to say when it did not work.
  func revoke(_ token: Trakt.Token) async -> String? {
    do {
      let status = try await Web.ask(token.revocation).status
      if status != 200 { throw Trakt.Access.Failure.refused(status: status) }
      return nil
    } catch {
      return """
        The sign-in is not ended at Trakt. \(Self.reason(error)) It can be ended in the settings \
        at Trakt.
        """
    }
  }
}

nonisolated enum AccountFailure: LocalizedError, CustomStringConvertible {
  case notOpen, busy, example
  case notSaved(String)

  var errorDescription: String? { description }
  var description: String {
    switch self {
    case .notOpen: "What is saved is not open yet."
    case .busy: "Trakt is still being connected or disconnected."
    case .example: "The example has no accounts."
    case .notSaved(let reason): "It could not be saved here. \(reason)"
    }
  }
}

nonisolated enum Web {
  /// Keeps no answer on the disk, and no cookies.
  private static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    // A search must not be tied to the person who is signed in.
    configuration.httpCookieStorage = nil
    return URLSession(configuration: configuration)
  }()

  static func ask(_ request: URLRequest) async throws -> (body: Data, status: Int) {
    let (body, answer) = try await session.data(for: request)
    return (body, (answer as? HTTPURLResponse)?.statusCode ?? 0)
  }

  /// Only a good answer.
  static func data(for request: URLRequest) async throws -> Data {
    let answer = try await ask(request)
    guard answer.status == 200 else { throw Trakt.Access.Failure.refused(status: answer.status) }
    return answer.body
  }
}

nonisolated extension URLError {
  /// Not when the connection is lost, since the server can do that too, and it would be asked again
  /// at once.
  var isOffline: Bool {
    [.notConnectedToInternet, .dataNotAllowed].contains(code)
  }
}
