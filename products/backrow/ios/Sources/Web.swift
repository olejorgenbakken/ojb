import Foundation
import Synchronization

nonisolated enum Web {
  /// The service answered something else than what was asked for.
  struct Refused: Error {
    var service = "Trakt"
    let status: Int
  }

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
  /// that is being read. One that can no longer be read is fetched again at once.
  @concurrent static func kept<Answer: Sendable>(
    _ request: URLRequest, _ read: @escaping @Sendable (Data) throws -> Answer
  ) async throws -> Answer {
    guard let old = answers.cachedResponse(for: request), let answer = try? read(old.data) else {
      return try await fetchToKeep(request, read)
    }
    let date = (old.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Date")
      .flatMap { try? Date($0, strategy: .http) }
    if date.map({ $0.timeIntervalSinceNow < -86_400 }) ?? true {
      Task { try? await fetchToKeep(request, read) }
    }
    return answer
  }

  /// Keeps only what could be read, so that a bad answer never takes the place of a good one.
  @discardableResult
  private static func fetchToKeep<Answer: Sendable>(
    _ request: URLRequest, _ read: @Sendable (Data) throws -> Answer
  ) async throws -> Answer {
    let before = deletions.withLock { $0 }
    let (body, response) = try await answer(to: request)
    let answer = try read(body)
    deletions.withLock {
      guard $0 == before else { return }
      answers.storeCachedResponse(CachedURLResponse(response: response, data: body), for: request)
    }
    return answer
  }

  /// Only a good answer.
  static func data(for request: URLRequest) async throws -> Data {
    try await answer(to: request).0
  }

  /// Puts a large file in its place, and says how far it has come.
  static func download(
    _ address: URL, to place: URL, _ progress: Progress, size: Int64
  ) async throws {
    let (file, answer) = try await session.download(
      from: address, delegate: Following(progress: progress, size: size))
    let status = (answer as? HTTPURLResponse)?.statusCode ?? 0
    guard status == 200 else { throw Refused(service: "GitHub", status: status) }
    try FileManager.default.moveItem(at: file, to: place)
  }

  private final class Following: NSObject, URLSessionTaskDelegate {
    let progress: Progress, size: Int64

    init(progress: Progress, size: Int64) { (self.progress, self.size) = (progress, size) }

    func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
      progress.addChild(task.progress, withPendingUnitCount: size)
    }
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
