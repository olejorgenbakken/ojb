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
    let poster = try Trakt.picture(in: Data(answer.utf8))
    #expect(
      poster == (isThere ? URL(string: "https://walter-r2.trakt.tv/a.jpg.webp") : nil))
  }

  @Test func `a person is asked about by number alone`() {
    #expect(
      Trakt.details(ofPerson: "7")?.url?.absoluteString
        == "https://api.trakt.tv/people/7?extended=full")
    #expect(Trakt.details(ofPerson: "../users") == nil)
  }

  @Test func `the picture of a person is in the answer about them`() throws {
    let answer = #"{"name":"Ada","images":{"headshot":["media.trakt.tv/a.webp"],"fanart":[]}}"#
    #expect(
      try Trakt.picture(in: Data(answer.utf8)) == URL(string: "https://media.trakt.tv/a.webp"))
  }

  @Test(arguments: [
    // The second time Ada is without a picture.
    #"{"cast":[LINES],"crew":{"sound":[{"person":{"ids":{"trakt":1}}},{"person":null}]}}"#,
    #"{"crew":{"directing":[LINES]}}"#, "[LINES]",
  ])
  func `pictures of people are found by number, and who has none`(answer: String) throws {
    let lines = """
      {"person":{"name":"Ada","ids":{"trakt":1},"images":{"headshot":["media.trakt.tv/a.webp"]}}},
      {"person":{"name":"Bo","ids":{"trakt":2},"images":{"headshot":["example.com/b.webp"]}}}
      """
    let found = try Trakt.portraits(
      in: Data(answer.replacing("LINES", with: lines).utf8))
    #expect(found == ["1": URL(string: "https://media.trakt.tv/a.webp"), "2": nil])
  }
}
