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
}

extension Model {
  private static let fetched = "traktFetched"

  func useTrakt(_ token: Trakt.Token) {
    access = Trakt.Access(
      token, save: { try Keychain.save($0, for: .trakt) }, ask: { try await Web.ask($0) })
    trakt = .connected(UserDefaults.standard.object(forKey: Self.fetched) as? Date)
  }

  /// - Parameter request: the one that gives the token, from a sign-in that has just been done.
  func connectTrakt(_ request: URLRequest) async throws {
    let answer = try await Web.ask(request)
    guard answer.status == 200 else {
      throw Trakt.Access.Failure.refused(status: answer.status)
    }
    let token = try Trakt.Token(from: answer.body, now: .now)
    // An answer to the old sign-in must not be saved after the service is on again.
    _ = await endTrakt()
    try Keychain.save(token, for: .trakt)
    try await store?.connect(.trakt)
    UserDefaults.standard.removeObject(forKey: Self.fetched)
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
    case .off, .fetching, .ended: break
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
        let answer = try await Self.read(list, of: account, with: access) { [weak self] new in
          await self?.show(before + new, from: access)
        }
        try await keep(answer.works, answer.facts)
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
      list, account: account, calendar: .current, now: .now,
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

  /// Stops all reading. The token is given back so that it can be ended at Trakt.
  func endTrakt() async -> Trakt.Token? {
    let access = access
    self.access = nil
    trakt = .off
    unread = []
    let token = await access?.end()
    await reading?.value
    return token
  }

  func revoke(_ token: Trakt.Token) async {
    do {
      let status = try await Web.ask(token.revocation).status
      if status != 200 { throw Trakt.Access.Failure.refused(status: status) }
    } catch {
      problem = """
        Disconnected here, but not at Trakt. \(Self.reason(error)) It can be ended in the settings \
        at Trakt.
        """
    }
  }
}

nonisolated enum Web {
  /// Keeps no answer on the disk.
  private static let session = URLSession(configuration: .ephemeral)

  static func ask(_ request: URLRequest) async throws -> (body: Data, status: Int) {
    let (body, answer) = try await session.data(for: request)
    return (body, (answer as? HTTPURLResponse)?.statusCode ?? 0)
  }
}

nonisolated extension URLError {
  var isOffline: Bool {
    [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed].contains(code)
  }
}
