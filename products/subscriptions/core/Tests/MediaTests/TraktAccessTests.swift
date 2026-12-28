import Foundation
import Testing

@testable import Media

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

struct TraktAccessTests {
  /// Trakt and the Keychain, made up. A renewal works once, as at Trakt.
  actor World {
    var valid = "r0"
    var renewals = 0
    var saved: [String] = []
    var isKeychainOpen = true
    var refusal: (body: Data, status: Int)?

    func answer(_ request: URLRequest) async throws -> (body: Data, status: Int) {
      if let refusal { return refusal }
      let body = try JSONDecoder().decode([String: String].self, from: request.httpBody!)
      guard body["refresh_token"] == valid else {
        return (Data(#"{"error":"invalid_grant","error_description":"Used"}"#.utf8), 400)
      }
      renewals += 1
      valid = "r\(renewals)"
      let answer = TraktAccessTests.answer(renewals, created: 1_000_000)
      // Long enough for others to ask in the meantime.
      try await Task.sleep(for: .milliseconds(20))
      return (answer, 200)
    }

    func save(_ token: Trakt.Token) throws {
      guard isKeychainOpen else { throw CocoaError(.fileWriteNoPermission) }
      saved.append(token.access)
    }

    func open(_ isOpen: Bool) { isKeychainOpen = isOpen }
    func refuse(_ body: String, _ status: Int) { refusal = (Data(body.utf8), status) }
  }

  static func answer(_ number: Int, created: Int) -> Data {
    Data(
      """
      {"access_token":"a\(number)","expires_in":604800,"refresh_token":"r\(number)",
       "created_at":\(created)}
      """.utf8)
  }

  let world = World()
  let access: Trakt.Access
  /// When the first token has ended.
  let late = Date(timeIntervalSince1970: 1_000_000)

  init() throws {
    let world = world
    access = Trakt.Access(
      try Trakt.Token(from: Self.answer(0, created: 0)), save: { try await world.save($0) },
      ask: { try await world.answer($0) })
  }

  @Test func `a token with time left is used as it is`() async throws {
    #expect(try await access.token(now: Date(timeIntervalSince1970: 0)).access == "a0")
    #expect(await world.renewals == 0)
  }

  @Test func `many who ask at once share one renewal`() async throws {
    let tokens = try await withThrowingTaskGroup { group in
      for _ in 0..<50 { group.addTask { try await access.token(now: late).access } }
      return try await group.reduce(into: Set()) { $0.insert($1) }
    }
    #expect(tokens == ["a1"])
    #expect(await world.renewals == 1)
    #expect(await world.saved == ["a1"])
  }

  @Test func `one who stops waiting does not stop the renewal`() async throws {
    let page = Task { try await access.token(now: late) }
    page.cancel()
    _ = try? await page.value
    #expect(try await access.token(now: late).access == "a1")
    #expect(await world.renewals == 1)
  }

  @Test func `a token that could not be saved is not used, and not lost`() async throws {
    await world.open(false)
    await #expect(throws: CocoaError.self) { try await access.token(now: late) }
    await world.open(true)
    #expect(try await access.token(now: late).access == "a1")
    #expect(await world.renewals == 1)
    #expect(await world.saved == ["a1"])
  }

  @Test func `only Trakt can say that the access has ended`() async throws {
    await world.refuse("<html>", 503)
    await #expect(throws: Trakt.Access.Failure.refused(status: 503)) {
      try await access.token(now: late)
    }
    await world.refuse(#"{"error":"invalid_grant","error_description":"Ended"}"#, 400)
    await #expect(throws: Trakt.Access.Failure.ended) { try await access.token(now: late) }
  }
}
