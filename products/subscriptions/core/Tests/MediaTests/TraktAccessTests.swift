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

    /// The person has removed the app at Trakt.
    var isRemoved = false
    var questions = 0

    func answer(_ request: URLRequest) async throws -> (body: Data, status: Int) {
      questions += 1
      if let token = request.value(forHTTPHeaderField: "Authorization") {
        let isGood = !isRemoved && token == "Bearer a\(renewals)"
        return isGood ? (Data("list".utf8), 200) : (Data(), 401)
      }
      if let refusal { return refusal }
      let body = try JSONDecoder().decode([String: String].self, from: request.httpBody!)
      guard !isRemoved, body["refresh_token"] == valid else {
        return (Data(#"{"error":"invalid_grant","error_description":"Used"}"#.utf8), 400)
      }
      renewals += 1
      valid = "r\(renewals)"
      let answer = TraktAccessTests.answer(renewals)
      // Long enough for others to ask in the meantime.
      try await Task.sleep(for: .milliseconds(20))
      return (answer, 200)
    }

    func save(_ token: Trakt.Token) throws {
      guard isKeychainOpen else { throw CocoaError(.fileWriteNoPermission) }
      saved.append(token.access)
    }

    func remove() { isRemoved = true }
    func open(_ isOpen: Bool) { isKeychainOpen = isOpen }
    func refuse(_ body: String, _ status: Int) { refusal = (Data(body.utf8), status) }
  }

  static func answer(_ number: Int) -> Data {
    Data(
      """
      {"access_token":"a\(number)","expires_in":604800,"refresh_token":"r\(number)",
       "created_at":0}
      """.utf8)
  }

  let world = World()
  let access: Trakt.Access
  let early = Date(timeIntervalSince1970: 0)
  /// When the first token has ended.
  let late = Date(timeIntervalSince1970: 1_000_000)

  init() throws {
    let world = world
    access = Trakt.Access(
      try Trakt.Token(from: Self.answer(0), now: early), save: { try await world.save($0) },
      ask: { try await world.answer($0) })
  }

  @Test func `a token with time left is used as it is`() async throws {
    #expect(try await access.token(now: Date(timeIntervalSince1970: 0)).access == "a0")
    #expect(await world.renewals == 0)
  }

  @Test func `a clock years ahead does not renew each time`() async throws {
    let ahead = Date(timeIntervalSince1970: 4_000_000_000)
    for _ in 0..<20 { _ = try await access.token(now: ahead) }
    #expect(await world.renewals == 1)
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

  let page = URLRequest(url: URL(string: "https://api.trakt.tv/sync/history")!)

  @Test func `a token that is refused is renewed, whatever the clock says`() async throws {
    // Renewed somewhere else, so the one here no longer works.
    _ = try await world.answer(Trakt.Token(from: Self.answer(0), now: early).renewal)
    await #expect(throws: Trakt.Access.Failure.ended) {
      try await access.data(for: page, now: early)
    }
  }

  @Test func `many who are refused at once share one renewal`() async throws {
    let world = World()
    let old = Trakt.Access(
      try Trakt.Token(
        from: Data(
          #"{"access_token":"old","expires_in":604800,"refresh_token":"r0","created_at":0}"#.utf8),
        now: early),
      save: { try await world.save($0) }, ask: { try await world.answer($0) })
    try await withThrowingTaskGroup { group in
      for _ in 0..<50 { group.addTask { try await old.data(for: page, now: early) } }
      for try await data in group { #expect(data == Data("list".utf8)) }
    }
    #expect(await world.renewals == 1)
  }

  @Test func `an access ended at Trakt is asked about once`() async throws {
    #expect(try await access.data(for: page, now: early) == Data("list".utf8))
    await world.remove()
    await #expect(throws: Trakt.Access.Failure.ended) {
      try await access.data(for: page, now: early)
    }
    let questions = await world.questions
    await #expect(throws: Trakt.Access.Failure.ended) {
      try await access.data(for: page, now: early)
    }
    #expect(await world.questions == questions)
  }

  @Test func `a new token that is refused too is an error`() async throws {
    let access = Trakt.Access(
      try Trakt.Token(from: Self.answer(0), now: early), save: { _ in },
      ask: { request in
        request.httpMethod == "POST" ? (Self.answer(1), 200) : (Data(), 401)
      })
    await #expect(throws: Trakt.Access.Failure.refused(status: 401)) {
      try await access.data(for: page, now: early)
    }
  }

  @Test func `an answer that comes after disconnecting is thrown away`() async throws {
    let (asked, isAsked) = AsyncStream.makeStream(of: Void.self)
    let (answer, isAnswered) = AsyncStream.makeStream(of: Void.self)
    let access = Trakt.Access(
      try Trakt.Token(from: Self.answer(0), now: early), save: { _ in },
      ask: { _ in
        isAsked.finish()
        for await _ in answer {}
        return (Data("list".utf8), 200)
      })
    let reading = Task { try await access.data(for: page, now: early) }
    for await _ in asked {}
    _ = await access.end()
    isAnswered.finish()
    await #expect(throws: Trakt.Access.Failure.ended) { try await reading.value }
  }

  @Test func `disconnecting during a renewal saves nothing and gives the newest`() async throws {
    let reading = Task { try await access.token(now: late) }
    while await world.renewals == 0 { await Task.yield() }
    #expect(await access.end().access == "a1")
    #expect(await world.saved.isEmpty)
    await #expect(throws: Trakt.Access.Failure.ended) { try await reading.value }
    await #expect(throws: Trakt.Access.Failure.ended) { try await access.token(now: early) }
    #expect(await world.saved.isEmpty)
  }
}
