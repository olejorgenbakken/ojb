import Foundation
import Testing

@testable import Media

struct QuestionTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)
  let film = Work(id: "f1", kind: .film, title: "Film", numbers: [.trakt: "1"])
  let show = Work(id: "s1", kind: .series, title: "Series", numbers: [.trakt: "2"])

  func read(_ part: Question.Part, _ answer: String) throws -> Answer {
    try #require(Question(part)).read(Data(answer.utf8), now: now).0
  }

  @Test func `the addresses`() {
    let address = { Question($0)?.request.url?.absoluteString.dropFirst(20) }
    #expect(address(.series(film)) == "/movies/1/lists/official?limit=100")
    #expect(address(.series(show)) == nil)
    #expect(
      address(.list(Lead(.series, "41", "Example"), .film))
        == "/lists/41/items/movies?extended=full&limit=100")
    #expect(
      address(.list(Lead(.director, "7", "D"), .film)) == "/people/7/movies?extended=full")
    #expect(address(.list(Lead(.creator, "7", "D"), .series)) == "/people/7/shows?extended=full")
    #expect(address(.list(Lead(.title, "f1", "Film"), .film)) == nil)
    #expect(address(.list(Lead(.country, "no", "no"), .film))?.contains("countries=no") == true)
    #expect(
      address(.list(Lead(.studio, "tall-window", "Tall Window"), .film))?.hasSuffix(
        "studios=tall-window") == true)
  }

  @Test func `a channel is asked for by its name, and has only its own series`() throws {
    let hbo = Lead(.channel, "HBO", "HBO")
    let address = { (name: String) in
      Question(.list(Lead(.channel, name, name), .series))?.request.url?.query() ?? ""
    }
    #expect(address("HBO").hasSuffix("&networks=HBO"))
    #expect(address("A&E").hasSuffix("&networks=A%26E"))
    #expect(address("Prime Video").hasSuffix("&networks=Amazon"))
    let line = { (number: Int, name: String) in
      #"{"title": "S", "votes": 900, "network": "\#(name)", "ids": {"trakt": \#(number)}}"#
    }
    let answer = try read(.list(hbo, .series), "[\(line(1, "HBO")), \(line(2, "Other"))]")
    #expect(answer.found.map(\.work.id) == ["trakt series 1"])
    #expect(answer.found.first?.channel == "HBO")
    #expect(try read(.groups(show), line(1, "HBO")).leads == [hbo])
  }

  @Test func `a list in a language has only what was made in it`() throws {
    let no = Lead(.language, "no", "no")
    let query = { (code: String) in
      Question(.list(Lead(.language, code, code), .film))?.request.url?.query() ?? ""
    }
    // One where Norwegian is only spoken would come too.
    #expect(query("no").hasSuffix("&languages=no,-en"))
    #expect(query("en").hasSuffix("&languages=en"))
    let line = { (number: Int, code: String) in
      #"{"title": "F", "votes": 900, "language": "\#(code)", "ids": {"trakt": \#(number)}}"#
    }
    let answer = try read(.list(no, .film), "[\(line(1, "no")), \(line(2, "sv"))]")
    #expect(answer.found.map(\.work.id) == ["trakt film 1"])
    #expect(try read(.groups(film), line(1, "no")).leads == [no])
    // Nobody speaks in it.
    #expect(try read(.groups(film), line(1, "xx")).leads.isEmpty)
  }

  @Test func `the makers are those with the job itself`() throws {
    let crew = """
      {"crew": {
        "directing": [
          {"jobs": ["Director"], "person": {"name": "One", "ids": {"trakt": 1}}},
          {"jobs": ["First Assistant Director"], "person": {"name": "No", "ids": {"trakt": 2}}}],
        "writing": [
          {"jobs": ["Characters"], "person": {"name": "No", "ids": {"trakt": 6}}},
          {"jobs": ["Screenplay", "Writer"], "person": {"name": "One", "ids": {"trakt": 1}}}],
        "camera": [
          {"jobs": ["Camera Operator"], "person": {"name": "No", "ids": {"trakt": 7}}},
          {"jobs": ["Director of Photography"], "person": {"name": "Four", "ids": {"trakt": 8}}}],
        "sound": [
          {"jobs": ["Music Supervisor"], "person": {"name": "No", "ids": {"trakt": 3}}},
          {"jobs": ["Original Music Composer"], "person": {"name": "Two", "ids": {"trakt": 4}}}],
        "created by": [{"jobs": ["Creator"], "person": {"name": "Three", "ids": {"trakt": 5}}}]}}
      """
    #expect(
      try read(.makers(film), crew).leads
        == [
          Lead(.director, "1", "One"), Lead(.writer, "1", "One"),
          Lead(.cinematographer, "8", "Four"), Lead(.composer, "4", "Two"),
        ])
    #expect(try read(.makers(show), crew).leads == [Lead(.creator, "5", "Three")])
    let cast = (1...4).map {
      #"{"characters": ["A"], "person": {"name": "P\#($0)", "ids": {"trakt": \#($0)}}}"#
    }
    #expect(
      try read(.makers(film), #"{"cast": [\#(cast.joined(separator: ","))]}"#).leads
        == [Lead(.actor, "1", "P1"), Lead(.actor, "2", "P2"), Lead(.actor, "3", "P3")])
    #expect(try read(.makers(film), "{}").leads.isEmpty)
  }

  @Test func `the series is the short list that is called a collection`() throws {
    let list = { (name: String, count: Int, number: Int) in
      #"{"name": "\#(name)", "item_count": \#(count), "ids": {"trakt": \#(number)}}"#
    }
    let lists = [
      list("Best Picture: Winners", 98, 1), list("The Long Collection", 1729, 2),
      list("The Example spin off collection", 4, 3), list("Example Collection", 9, 4),
    ]
    #expect(
      try read(.series(film), "[\(lists.joined(separator: ","))]").leads
        == [Lead(.series, "4", "Example")])
    #expect(try read(.series(film), "[\(lists[0])]").leads.isEmpty)
  }

  @Test func `the films of a person are those with that job itself, the most seen first`() throws {
    let entry = { (number: Int, votes: Int, job: String) in
      #"{"jobs": ["\#(job)"], "movie": {"title": "F\#(number)", "ids": {"trakt": \#(number)}, "votes": \#(votes)}}"#
    }
    let career = """
      {"cast": [\(entry(9, 9000, ""))],
        "crew": {
          "directing": [
            \(entry(1, 200, "Director")), \(entry(2, 5000, "Director")),
            \(entry(3, 99, "Director")), \(entry(4, 9000, "Assistant"))],
          "writing": [\(entry(5, 9000, "Characters")), \(entry(1, 200, "Screenplay"))]}}
      """
    let found = try read(.list(Lead(.director, "7", "D"), .film), career).found
    #expect(found.map(\.work.title) == ["F2", "F1"])
    #expect(found.map(\.votes) == [5000, 200])
    let written = try read(.list(Lead(.writer, "7", "D"), .film), career).found
    #expect(written.map(\.work.title) == ["F1"])
  }

  @Test func `what a person did in any role`() throws {
    let career = """
      {"cast": [{"movie": {"title": "F1", "ids": {"trakt": 1}, "votes": 200}}],
        "crew": {"sound": [{"movie": {"title": "F2", "ids": {"trakt": 2}, "votes": 300}}]}}
      """
    let titles = { (kind: Lead.Kind) in
      try read(.list(Lead(kind, "7", "D"), .film), career).found.map(\.work.title)
    }
    #expect(try titles(.person) == ["F2", "F1"])
    #expect(try titles(.actor) == ["F1"])
  }
}
