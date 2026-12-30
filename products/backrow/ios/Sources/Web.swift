import Foundation
import Synchronization

nonisolated enum Web {
  /// The service answered something else than what was asked for.
  struct Refused: Error { let status: Int }

  /// Keeps no answer on the disk by itself, and no cookies.
  private static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.httpCookieStorage = nil
    return URLSession(configuration: configuration)
  }()

  /// What Trakt said for the pages that were opened, in the cache of the device. It is emptied by
  /// the system when it needs the room.
  private static let answers = URLCache(
    memoryCapacity: 10_000_000, diskCapacity: 100_000_000,
    directory: .cachesDirectory.appending(path: "pages"))

  /// How many times they have been deleted. One that was on its way then is not kept.
  private static let deletions = Mutex(0)

  static func forgetAnswers() {
    deletions.withLock {
      $0 += 1
      answers.removeAllCachedResponses()
    }
  }

  /// The answer from the last time, so that a page is there at once and without a connection. When
  /// it is more than a day old, a new one is fetched for the next time, and nothing moves on a page
  /// that is being read.
  @concurrent static func keptData(for request: URLRequest) async throws -> Data {
    guard let old = answers.cachedResponse(for: request) else {
      return try await fetchToKeep(request)
    }
    let date = (old.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Date")
      .flatMap { try? Date($0, strategy: .http) }
    if date.map({ $0.timeIntervalSinceNow < -86_400 }) ?? true {
      Task { try? await fetchToKeep(request) }
    }
    return old.data
  }

  @discardableResult
  private static func fetchToKeep(_ request: URLRequest) async throws -> Data {
    let before = deletions.withLock { $0 }
    let (body, answer) = try await answer(to: request)
    deletions.withLock {
      guard $0 == before else { return }
      answers.storeCachedResponse(CachedURLResponse(response: answer, data: body), for: request)
    }
    return body
  }

  /// Only a good answer.
  static func data(for request: URLRequest) async throws -> Data {
    try await answer(to: request).0
  }

  private static func answer(to request: URLRequest) async throws -> (Data, URLResponse) {
    let (body, answer) = try await session.data(for: request)
    let status = (answer as? HTTPURLResponse)?.statusCode ?? 0
    guard status == 200 else { throw Refused(status: status) }
    return (body, answer)
  }
}

nonisolated extension URLError {
  /// Not when the connection is lost, since the server can do that too.
  var isOffline: Bool {
    [.notConnectedToInternet, .dataNotAllowed].contains(code)
  }
}
