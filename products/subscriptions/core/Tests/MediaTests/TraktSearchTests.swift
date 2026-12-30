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
        "images":{"poster":["walter-r2.trakt.tv/1"]},"ids":{"trakt":1,"slug":"the-film","imdb":"tt1","tmdb":5}}},
       {"type":"list","score":8,"list":{"name":"Mine"}},
       {"type":"show","score":7,"show":{"title":"The Series","year":null,"ids":{"trakt":1}}}]
      """
    let found = try Trakt.listed(in: Data(answer.utf8)).compactMap(\.self)
    #expect(found.map(\.poster) == [URL(string: "https://walter-r2.trakt.tv/1"), nil])
    #expect(
      found.map(\.work) == [
        Work(
          id: "trakt film 1", kind: .film, title: "The Film", year: 2017,
          numbers: [.trakt: "1", .imdb: "tt1"]),
        Work(id: "trakt series 1", kind: .series, title: "The Series", numbers: [.trakt: "1"]),
      ])
  }

  @Test func `people and series of films are found, and not the lists of others`() throws {
    #expect(Trakt.searchPeople("a").url?.path() == "/search/person")
    let list = { (name: String, type: String) in
      #"{"type":"list","list":{"name":"\#(name)","type":"\#(type)","ids":{"trakt":4}}}"#
    }
    let answer = """
      [{"type":"person","person":{"name":"One","ids":{"trakt":1}}},
       \(list("Example Collection", "official")), \(list("Example Collection", "personal")),
       \(list("Best Picture", "official"))]
      """
    #expect(
      try Trakt.leads(in: Data(answer.utf8))
        == [Lead(.person, "1", "One"), Lead(.series, "4", "Example")])
  }
}
