import Foundation
import Testing

@testable import Media

struct TraktListsTests {
  @Test func `the most watched is asked for as a whole, and in a group`() {
    let all = Trakt.list(.film, in: Trakt.Group(), page: 2)
    #expect(
      all.url?.absoluteString
        == "https://api.trakt.tv/movies/watched/all?extended=full&page=2&limit=100")
    #expect(all.value(forHTTPHeaderField: "Authorization") == nil)
    let group = Trakt.Group(genre: "science-fiction", decade: 1990, country: "no")
    #expect(
      Trakt.list(.series, in: group, page: 1).url?.absoluteString
        == "https://api.trakt.tv/shows/watched/all?extended=full&page=1&limit=100"
        + "&genres=science-fiction&years=1990-1999&countries=no")
    #expect(Trakt.genres(of: .series).url?.path() == "/genres/shows")
  }

  @Test func `a title is read with a count beside it and without`() throws {
    let film = """
      {"title":"A Film","year":1994,"ids":{"trakt":5,"imdb":"tt1"},"genres":["crime"],
       "runtime":90,"images":{"poster":["walter-r2.trakt.tv/a"],"fanart":["media.trakt.tv/b"]}}
      """
    let work = Work(
      id: "trakt film 5", kind: .film, title: "A Film", year: 1994,
      numbers: [.trakt: "5", .imdb: "tt1"])
    let expected = Trakt.Listed(
      work: work, genres: ["crime"], poster: URL(string: "https://walter-r2.trakt.tv/a"),
      details: try Trakt.details(in: Data(film.utf8)))
    #expect(expected.details?.runtime == 90)
    #expect(expected.details?.picture == URL(string: "https://media.trakt.tv/b"))
    for answer in ["[\(film)]", #"[{"watcher_count":3,"movie":\#(film)}]"#] {
      #expect(try Trakt.listed(.film, in: Data(answer.utf8)) == [expected])
    }
    // One that cannot be read is not the end of the list.
    #expect(try Trakt.listed(.film, in: Data(#"[{"movie":{}},7]"#.utf8)) == [nil, nil])
    #expect(try Trakt.listed(.film, in: Data("[]".utf8)).isEmpty)
    #expect(throws: DecodingError.self) { try Trakt.listed(.film, in: Data("{}".utf8)) }
  }

  @Test func `what is like a title is asked for by its number`() {
    let film = Work(id: "a", kind: .film, numbers: [.trakt: "5"])
    #expect(
      Trakt.related(to: film)?.url?.absoluteString
        == "https://api.trakt.tv/movies/5/related?extended=full&limit=20")
    #expect(Trakt.related(to: Work(id: "b", kind: .game)) == nil)
  }

  @Test func `the names of the genres`() throws {
    let answer = Data(#"[{"name":"Science Fiction","slug":"science-fiction"}]"#.utf8)
    #expect(try Trakt.genres(in: answer).map(\.name) == ["Science Fiction"])
  }
}
