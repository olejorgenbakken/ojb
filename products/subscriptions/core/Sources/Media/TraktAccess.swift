public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

extension Trakt {
  /// Keeps one device signed in. A renewal works once, so there is one of these in an app, and
  /// everybody who needs the token at the same time waits for the same renewal.
  public actor Access {
    public enum Failure: Error, Equatable {
      /// Trakt has ended the access. Only a new sign-in helps.
      case ended
      /// Trakt answered something else. The access may still be good.
      case refused(status: Int)
    }

    private var current: Token
    /// The one before may no longer work, so nothing is asked with a token that is not saved.
    private var isSaved = true
    private var renewing: Task<Token, any Error>?
    private let save: @Sendable (Token) async throws -> Void
    private let ask: @Sendable (URLRequest) async throws -> (body: Data, status: Int)

    /// - Parameters:
    ///   - token: the one that was saved last.
    ///   - save: puts a token in the Keychain, in place of the one before.
    ///   - ask: sends the request, and throws when there is no answer.
    public init(
      _ token: Token, save: @escaping @Sendable (Token) async throws -> Void,
      ask: @escaping @Sendable (URLRequest) async throws -> (body: Data, status: Int)
    ) {
      current = token
      self.save = save
      self.ask = ask
    }

    /// A token that works now, renewed first when less than an hour is left.
    public func token(now: Date) async throws -> Token {
      if let renewing { return try await renewing.value }
      if isSaved, current.ends.timeIntervalSince(now) > 3600 { return current }
      // Its own task, so that a page that closes does not stop it halfway.
      let task = Task { try await renew(now: now) }
      renewing = task
      defer { renewing = nil }
      return try await task.value
    }

    private func renew(now: Date) async throws -> Token {
      if current.ends.timeIntervalSince(now) <= 3600 {
        let answer = try await ask(current.renewal)
        guard answer.status == 200 else {
          struct Refusal: Decodable { let error: String }
          let reason = try? JSONDecoder().decode(Refusal.self, from: answer.body).error
          throw reason == "invalid_grant" ? Failure.ended : .refused(status: answer.status)
        }
        current = try Token(from: answer.body)
        isSaved = false
      }
      try await save(current)
      isSaved = true
      return current
    }
  }
}
