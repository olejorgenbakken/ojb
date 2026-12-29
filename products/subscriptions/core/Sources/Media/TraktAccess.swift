public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

extension Trakt {
  /// Keeps one device signed in. A renewal works once, so there is one of these in an app, and
  /// everybody who needs the token at the same time waits for the same renewal.
  public actor Access {
    public enum Failure: Error, Equatable {
      /// Disconnected here, or ended at Trakt. Only a new sign-in helps.
      case ended
      /// Trakt answered something else. The access may still be good.
      case refused(status: Int)
    }

    private var current: Token
    /// The one before may no longer work, so nothing is asked with a token that is not saved.
    private var isSaved = true
    /// Disconnected here, or ended at Trakt.
    private var hasEnded = false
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

    /// Asks Trakt as the person. A token that Trakt refuses is renewed once, since the person can end
    /// the access there, and the clock here can be wrong.
    public func data(for request: URLRequest, now: Date) async throws -> Data {
      precondition(request.url?.host() == "api.trakt.tv", "The token is for Trakt only")
      let token = try await token(now: now)
      var answer = try await ask(token.signing(request))
      if answer.status == 401 {
        let next = try await self.token(now: now, instead: token)
        answer = try await ask(next.signing(request))
      }
      guard answer.status == 200 else { throw Failure.refused(status: answer.status) }
      // The person can have disconnected while Trakt answered.
      if hasEnded { throw Failure.ended }
      return answer.body
    }

    /// Stops all use of the token here, and gives back the newest so that it can be ended at Trakt.
    /// Nothing is saved after this, so it is safe to delete it from the Keychain.
    public func end() async -> Token {
      hasEnded = true
      _ = try? await renewing?.value
      return current
    }

    /// A token that works now, renewed first when less than an hour is left, or when it is the one
    /// that was refused.
    func token(now: Date, instead refused: Token? = nil) async throws -> Token {
      if hasEnded { throw Failure.ended }
      if let renewing { return try await renewing.value }
      let isGood = current != refused && current.ends.timeIntervalSince(now) > 3600
      if isGood, isSaved { return current }
      // Its own task, so that a page that closes does not stop it halfway.
      let task = Task { try await renew(isGood: isGood, now: now) }
      renewing = task
      defer { renewing = nil }
      return try await task.value
    }

    private func renew(isGood: Bool, now: Date) async throws -> Token {
      if !isGood {
        if hasEnded { throw Failure.ended }
        let answer = try await ask(current.renewal)
        guard answer.status == 200 else {
          struct Refusal: Decodable { let error: String }
          let reason = try? JSONDecoder().decode(Refusal.self, from: answer.body).error
          guard reason == "invalid_grant" else { throw Failure.refused(status: answer.status) }
          hasEnded = true
          throw Failure.ended
        }
        current = try Token(from: answer.body, now: now)
        isSaved = false
      }
      if hasEnded { throw Failure.ended }
      try await save(current)
      isSaved = true
      if hasEnded { throw Failure.ended }
      return current
    }
  }
}
