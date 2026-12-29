import Foundation
import Testing

@testable import Media

struct TraktPostersTests {
  let film = Work(id: "a", kind: .film, numbers: [.trakt: "5"])

  @Test func `only a film or a series with a number is asked about, and without a sign-in`() {
    let request = Trakt.details(of: film)
    #expect(request?.url?.absoluteString == "https://api.trakt.tv/movies/5?extended=full")
    #expect(request?.value(forHTTPHeaderField: "Authorization") == nil)
    let series = Work(id: "b", kind: .series, numbers: [.trakt: "6"])
    #expect(Trakt.details(of: series)?.url?.path() == "/shows/6")
    #expect(Trakt.details(of: Work(id: "c", kind: .film)) == nil)
    #expect(Trakt.details(of: Work(id: "d", kind: .film, numbers: [.trakt: "../users"])) == nil)
    #expect(Trakt.details(of: Work(id: "e", kind: .game, numbers: [.trakt: "5"])) == nil)
  }

  @Test(arguments: [
    (#"{"images":{"poster":["walter-r2.trakt.tv/a.jpg.webp","walter-r2.trakt.tv/b"]}}"#, true),
    (#"{"images":{"poster":[]}}"#, false), (#"{"images":{}}"#, false), ("{}", false),
    (#"{"images":[]}"#, false), (#"{"images":{"poster":["example.com/a.webp"]}}"#, false),
    (#"{"images":{"poster":["nottrakt.tv/a.webp"]}}"#, false),
    (#"{"images":{"poster":["a@example.com/.trakt.tv"]}}"#, false),
  ])
  func `a poster is at Trakt or nowhere`(answer: String, isThere: Bool) throws {
    let poster = try Trakt.poster(in: Data(answer.utf8))
    #expect(
      poster == (isThere ? URL(string: "https://walter-r2.trakt.tv/a.jpg.webp") : nil))
  }

  @Test func `a search has the poster of each`() throws {
    let answer = """
      [{"type":"list","list":{"name":"Mine"}},
       {"type":"movie","movie":{"title":"A","ids":{"trakt":1},
        "images":{"poster":["walter-r2.trakt.tv/1"]}}},
       {"type":"show","show":{"title":"B","ids":{"trakt":2}}}]
      """
    #expect(
      try Trakt.posters(in: Data(answer.utf8))
        == ["trakt film 1": URL(string: "https://walter-r2.trakt.tv/1")])
  }
}
