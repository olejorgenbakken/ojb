import Foundation
import Testing

@testable import Media

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

struct TraktTests {
  let token: Trakt.Token
  let now = Date(timeIntervalSince1970: 1_800_000_000)

  init() throws {
    token = try Trakt.Token(
      from: Data(
        #"{"access_token":"a","token_type":"bearer","expires_in":60,"refresh_token":"r","scope":"public","created_at":100}"#
          .utf8), now: now)
  }

  /// Answers with one page, and then an empty one.
  func read(_ list: Trakt.List, _ page: String) async throws -> Trakt.Answer {
    return try await Trakt.read(
      list, account: "me", now: now,
      ask: { request in
        Data((request.url!.query()!.contains("page=1&") ? page : "[]").utf8)
      })
  }

  @Test func `a film is seen as many times as it is in the history`() async throws {
    func line(_ id: Int) -> String {
      """
      {"id":\(id),"watched_at":"2026-03-01T23:30:00.000Z","action":"watch","type":"movie",
       "movie":{"title":"A Film","year":2001,"ids":{"trakt":5,"slug":"a","imdb":"tt0000001","tmdb":7}}}
      """
    }
    // The last one again, as when something was added while it was read.
    let answer = try await read(.history, "[\(line(9)),\(line(8)),\(line(8))]")
    let film = Work(
      id: "trakt film 5", kind: .film, title: "A Film", year: 2001,
      numbers: [.trakt: "5", .imdb: "tt0000001"])
    #expect(answer.works == [film])
    #expect(
      answer.facts == [
        Fact(
          .seen(times: 2), film.id, source: .service(.trakt), account: "me", changed: now)
      ])
    #expect(answer.facts.first?.id == "trakt me seen trakt film 5")
  }

  @Test func `an episode is its series`() async throws {
    func episode(_ id: Int, _ number: Int) -> String {
      """
      {"id":\(id),"watched_at":"2026-03-01T20:00:00Z","action":"scrobble","type":"episode",
       "episode":{"season":1,"number":\(number),"title":null,"ids":{"trakt":\(number),"imdb":""}},
       "show":{"title":"A Series","year":2020,"ids":{"trakt":3,"imdb":null}}}
      """
    }
    let page = "[\(episode(1, 1)),\(episode(2, 2)),\(episode(2, 2))]"
    let answer = try await read(.history, page)
    #expect(answer.works.map(\.title) == ["A Series"])
    #expect(answer.facts.map(\.event) == [.seen(times: 2)])
    #expect(try await read(.watchlist, page).facts.map(\.event) == [.wanted])
  }

  @Test func `a rating keeps its scale, and one of a season or an episode is left out`()
    async throws
  {
    func rated(_ rating: Int, _ type: String) -> String {
      """
      {"rated_at":"2026-03-01T20:00:00.000Z","rating":\(rating),"type":"\(type)",
       "show":{"title":"A Series","year":2020,"ids":{"trakt":3}}}
      """
    }
    let answer = try await read(
      .ratings, "[\(rated(7, "show")),\(rated(2, "season")),\(rated(3, "episode"))]")
    #expect(answer.facts.map(\.event) == [.rated(outOfTen: 7)])
    #expect(answer.unread.isEmpty)
  }

  @Test func `what is on the watchlist is wanted`() async throws {
    let answer = try await read(
      .watchlist,
      """
      [{"rank":1,"id":4,"listed_at":"2026-03-01T20:00:00.000Z","type":"movie",
        "movie":{"title":"A Film","year":2001,"ids":{"trakt":5}}}]
      """)
    #expect(answer.facts.map(\.event) == [.wanted])
  }

  @Test func `what is no longer in a list is gone, and only from that list and account`()
    async throws
  {
    func fact(_ event: Fact.Event, _ work: String, _ account: String? = "me") -> Fact {
      Fact(
        event, work, source: account == nil ? .person : .service(.trakt), account: account,
        changed: now)
    }
    let film = #"{"title":"A Film","ids":{"trakt":5}}"#
    let page = #"[{"id":9,"type":"movie","movie":\#(film)}]"#
    let known = [
      fact(.seen(times: 1), "trakt film 5"), fact(.seen(times: 1), "trakt film 6"),
      fact(.wanted, "trakt film 5"), fact(.seen(times: 1), "trakt film 7", "you"),
      fact(.seen(times: 1), "trakt film 8", nil),
    ]
    let whole = try await read(.history, page)
    #expect(whole.gone(from: known, in: .history, of: "me") == ["trakt me seen trakt film 6"])
    #expect(
      try await read(.watchlist, "[]").gone(from: known, in: .watchlist, of: "me")
        == ["trakt me wanted trakt film 5"])
    let partly = try await read(.history, #"[{"id":9,"type":"movie","movie":\#(film)},{"id":8}]"#)
    #expect(partly.unread == [nil])
    #expect(partly.gone(from: known, in: .history, of: "me").isEmpty)
    let endless = try await Trakt.read(
      .history, account: "me", now: now, ask: { _ in Data(page.utf8) })
    #expect(endless.gone(from: known, in: .history, of: "me").isEmpty)
  }

  @Test func `a page that fails is an error and not the end of the list`() async {
    await #expect(throws: URLError.self) {
      try await Trakt.read(
        .history, account: "me", now: now,
        ask: { _ in throw URLError(.timedOut) })
    }
  }

  @Test func `a list that gives the same page each time ends`() async throws {
    let page = """
      [{"id":9,"watched_at":"2026-03-01T20:00:00.000Z","action":"watch","type":"movie",
        "movie":{"title":"A Film","year":2001,"ids":{"trakt":5}}}]
      """
    let answer = try await Trakt.read(
      .history, account: "me", now: now,
      ask: { _ in Data(page.utf8) })
    #expect(answer.facts.count == 1)
  }

  @Test func `one that cannot be read does not stop the others, and is told of`() async throws {
    let answer = try await read(
      .history,
      """
      [{"id":8,"watched_at":"2026-03-01T20:00:00.000Z","type":"movie",
        "movie":{"title":"No Number","year":2001,"ids":{}}},
       {"watched_at":"2026-03-01T20:00:00.000Z","type":"episode",
        "show":{"title":"No Viewing","ids":{"trakt":3}}},
       "nothing",
       {"id":9,"watched_at":"2026-03-01T20:00:00.000Z","type":"movie",
        "movie":{"title":"A Film","year":2001,"ids":{"trakt":5}}}]
      """)
    #expect(answer.works.map(\.title) == ["A Film"])
    #expect(answer.unread == ["No Number", "No Viewing", nil])
  }

  @Test func `a page that is not a list is an error`() async {
    await #expect(throws: DecodingError.self) { try await read(.history, #"{"error":"no"}"#) }
  }

  @Test func `a list without an end is an error`() async {
    var asked = 0
    await #expect(throws: Trakt.Failure.endless) {
      try await Trakt.read(
        .history, account: "me", now: now,
        ask: { _ in
          asked += 1
          return Data(#"[{"type":"season","number":\#(asked)}]"#.utf8)
        })
    }
    #expect(asked == 1000)
  }

  func body(_ request: URLRequest) throws -> [String: String] {
    try JSONDecoder().decode([String: String].self, from: #require(request.httpBody))
  }

  @Test func `a sign-in sends back its own text and no secret`() throws {
    let signIn = Trakt.SignIn()
    #expect(signIn.verifier.count == 43)
    let request = try signIn.request(
      from: URL(string: "ojb-media://trakt?code=c&state=\(signIn.state)")!)
    let body = try body(request)
    #expect(body["code"] == "c")
    #expect(body["code_verifier"] == signIn.verifier)
    #expect(body["client_secret"] == nil)
  }

  @Test func `an answer to another sign-in is refused`() {
    let signIn = Trakt.SignIn()
    #expect(throws: Trakt.SignIn.Failure.notOurs) {
      try signIn.request(from: URL(string: "ojb-media://trakt?code=c&state=other")!)
    }
    for address in [
      "ojb-media://trakt?code=&state=\(signIn.state)", "https://trakt?code=c&state=\(signIn.state)",
      "ojb-media://other?code=c&state=\(signIn.state)",
    ] {
      #expect(throws: Trakt.SignIn.Failure.notOurs) {
        try signIn.request(from: URL(string: address)!)
      }
    }
    #expect(throws: Trakt.SignIn.Failure.declined) {
      try signIn.request(
        from: URL(string: "ojb-media://trakt?error=access_denied&state=\(signIn.state)")!)
    }
    #expect(throws: Trakt.SignIn.Failure.failed) {
      try signIn.request(
        from: URL(string: "ojb-media://trakt?error=server_error&state=\(signIn.state)")!)
    }
  }

  @Test func `a token knows when it ends and asks for the next`() throws {
    #expect(token.ends == now + 60)
    #expect(try body(token.renewal)["refresh_token"] == "r")
  }

  @Test func `a token does not show itself`() throws {
    let secret = try Trakt.Token(
      from: Data(
        #"{"access_token":"open-sesame","expires_in":1,"refresh_token":"open-sesame","created_at":1}"#
          .utf8), now: now)
    var dumped = ""
    dump(secret, to: &dumped)
    for text in [String(describing: secret), String(reflecting: secret), dumped] {
      #expect(!text.contains("open-sesame"))
    }
  }

  #if canImport(CryptoKit)
    @Test func `the address has the challenge from the standard`() {
      // The example in RFC 7636, appendix B.
      let signIn = Trakt.SignIn(
        state: "s", verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
      #expect(
        signIn.address.query()!.contains(
          "code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"))
    }
  #endif
}
