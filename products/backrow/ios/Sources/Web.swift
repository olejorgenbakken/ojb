import Foundation

nonisolated enum Web {
  /// The service answered something else than what was asked for.
  struct Refused: Error { let status: Int }

  /// Keeps no answer on the disk, and no cookies.
  private static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.httpCookieStorage = nil
    return URLSession(configuration: configuration)
  }()

  /// Only a good answer.
  static func data(for request: URLRequest) async throws -> Data {
    let (body, answer) = try await session.data(for: request)
    let status = (answer as? HTTPURLResponse)?.statusCode ?? 0
    guard status == 200 else { throw Refused(status: status) }
    return body
  }
}

nonisolated extension URLError {
  /// Not when the connection is lost, since the server can do that too.
  var isOffline: Bool {
    [.notConnectedToInternet, .dataNotAllowed].contains(code)
  }
}
