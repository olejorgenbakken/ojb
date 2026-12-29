import Foundation
import Testing

@testable import Media

struct TraktSearchTests {
  @Test func `the text is sent as it is typed`() throws {
    let url = try #require(Trakt.search(for: "Romeo + Juliet & Ærø: 50%?").url)
    let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
    #expect(query?.first?.value == #"Romeo \+ Juliet \& Ærø\: 50%\?"#)
    #expect(url.absoluteString.contains("%2B"))
    #expect(url.path() == "/search/movie,show")
  }

  @Test func `it carries no sign-in`() {
    #expect(
      Trakt.search(for: "a").value(forHTTPHeaderField: "Authorization") == nil)
  }

  @Test func `films and series are found, and the rest is left out`() throws {
    let answer = """
      [{"type":"movie","score":9,"movie":{"title":"The Film","year":2017,
        "ids":{"trakt":1,"slug":"the-film","imdb":"tt1","tmdb":5}}},
       {"type":"list","score":8,"list":{"name":"Mine"}},
       {"type":"show","score":7,"show":{"title":"The Series","year":null,"ids":{"trakt":1}}}]
      """
    #expect(
      try Trakt.found(in: Data(answer.utf8)) == [
        Work(
          id: "trakt film 1", kind: .film, title: "The Film", year: 2017,
          numbers: [.trakt: "1", .imdb: "tt1"]),
        Work(id: "trakt series 1", kind: .series, title: "The Series", numbers: [.trakt: "1"]),
      ])
  }

  @Test func `only the number of the account is read`() throws {
    let answer = #"{"user":{"username":"ada","ids":{"slug":"ada","uuid":"u1"}}}"#
    #expect(try Trakt.account(in: Data(answer.utf8)) == "u1")
    #expect(Trakt.accountRequest.url?.absoluteString == "https://api.trakt.tv/users/settings")
  }
}
