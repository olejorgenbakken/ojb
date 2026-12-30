import Foundation
import Testing

@testable import Media

struct SharedTests {
  func read(_ address: String) -> Shared? { URL(string: address).flatMap { Shared($0) } }

  @Test(arguments: [
    ("https://www.imdb.com/title/tt0000007/?ref_=ext_shr_lnk", Shared.imdb("tt0000007")),
    ("https://m.imdb.com/de/title/tt0000007/reviews", .imdb("tt0000007")),
    ("HTTP://IMDB.com/title/tt0000007", .imdb("tt0000007")),
    ("https://www.themoviedb.org/movie/278-the-film?language=no", .tmdb(278, .film)),
    ("https://www.themoviedb.org/tv/1396/season/1", .tmdb(1396, .series)),
    ("https://trakt.tv/movies/the-film-1994", .trakt("the-film-1994", .film)),
    ("https://app.trakt.tv/shows/the-series/seasons/1/episodes/2", .trakt("the-series", .series)),
    ("https://letterboxd.com/film/the-film-1994/", .words("the film 1994")),
    ("https://letterboxd.com/somebody/film/the-film/1/", .words("the film")),
    ("https://letterboxd.com/imdb/tt0000007/", .imdb("tt0000007")),
    ("https://letterboxd.com/tmdb/278/", .tmdb(278, .film)),
    ("https://en.wikipedia.org/wiki/The_Film_(1994_film)#Plot", .article("The Film 1994")),
    ("https://no.m.wikipedia.org/wiki/Bl%C3%A5b%C3%A6r_(film,_1994)", .article("Blåbær 1994")),
    ("https://en.wikipedia.org/wiki/The_Series_(TV_series)", .article("The Series")),
    ("https://en.wikipedia.org/wiki/Day/night_(or_not)_again", .article("Day/night (or not) again")),
  ])
  func `an address says which title it is`(address: String, title: Shared) {
    #expect(read(address) == title)
  }

  /// Foundation makes no URL of the first five.
  @Test(arguments: [
    "https://a b/secret", "https://[bad/secret", "https://x:abc/secret", "https://%/secret",
    "https://a^b.com/x", "HTTP://example.com",
  ])
  func `a text that begins as an address is one`(text: String) {
    #expect(Shared.isAddress(text))
  }

  @Test(arguments: ["The Film", "http", "https and more", "see https://example.com"])
  func `other texts are not`(text: String) {
    #expect(!Shared.isAddress(text))
  }

  @Test(arguments: [
    // Another host, or another kind of address.
    "https://imdb.com.example/title/tt0000007/", "https://notimdb.com/title/tt0000007/",
    "https://imdb.com@example.com/title/tt0000007/",
    "https://example.com/?u=https://imdb.com/title/tt0000007",
    "ftp://imdb.com/title/tt0000007/", "javascript:alert(1)", "file:///title/tt0000007",
    "imdb.com/title/tt0000007",
    "https:///title/tt0000007",
    // Not a title, or not only one.
    "https://www.imdb.com/", "https://www.imdb.com/title/", "https://www.imdb.com/name/nm0000003/",
    "https://www.themoviedb.org/person/192", "https://trakt.tv/movies/trending",
    "https://trakt.tv/shows",
    "https://trakt.tv/users/somebody/movies/watched", "https://letterboxd.com/somebody/",
    "https://boxd.it/a1b2",
    "https://en.wikipedia.org/wiki/", "https://en.wikipedia.org/w/index.php?title=The_Film",
    // Something else where the number or the name is to be.
    "https://www.imdb.com/title/tt7%2F..%2F..%2Fusers/", "https://www.imdb.com/title/tt0000007%0A/",
    "https://www.imdb.com/title/tt00000070000007/",
    "https://www.imdb.com/title/tt%D9%A7%D9%A7%D9%A7%D9%A7%D9%A7%D9%A7%D9%A7/",
    "https://www.themoviedb.org/movie/99999999999999999999",
    "https://www.themoviedb.org/movie/278abc",
    "https://www.themoviedb.org/movie/-1", "https://trakt.tv/movies/..%2Fusers",
    "https://trakt.tv/movies/a%3Fb=c",
    "https://letterboxd.com/film/a%26b/", "https://en.wikipedia.org/wiki/The%00Film",
    "https://en.wikipedia.org/wiki/___",
  ])
  func `anything else is nothing`(address: String) {
    #expect(read(address) == nil)
  }

  @Test func `a name that is too long is nothing`() {
    #expect(read("https://en.wikipedia.org/wiki/" + String(repeating: "a", count: 256)) == nil)
  }

  @Test func `each has its question`() {
    func asked(_ shared: Shared) -> String? {
      shared.request.url.map { String($0.absoluteString.dropFirst("https://api.trakt.tv/".count)) }
    }
    #expect(asked(.imdb("tt0000007")) == "search/imdb/tt0000007?extended=full")
    #expect(asked(.tmdb(278, .film)) == "search/tmdb/278?type=movie&extended=full")
    #expect(asked(.tmdb(1396, .series)) == "search/tmdb/1396?type=show&extended=full")
    #expect(asked(.trakt("the-series", .series)) == "shows/the-series?extended=full")
    #expect(Shared.words("a").request == Trakt.search(for: "a"))
    #expect(Shared.article("a").request == Trakt.search(for: "a"))
  }

  @Test func `the answer is read as titles`() throws {
    let film = #"{"title":"The Film","year":1994,"ids":{"trakt":7}}"#
    let series = #"{"title":"The Series","ids":{"trakt":8}}"#
    let one = try Shared.trakt("the-film", .film).titles(in: Data(film.utf8))
    #expect(one.map(\.work.id) == ["trakt film 7"])
    let episode =
      #"[{"type":"episode","episode":{"title":"One","ids":{"trakt":1}},"show":\#(series)}]"#
    #expect(
      try Shared.imdb("tt0000007").titles(in: Data(episode.utf8)).map(\.work.id)
        == ["trakt series 8"])
    #expect(try Shared.imdb("tt0000007").titles(in: Data("[]".utf8)).isEmpty)
    #expect(try Shared.trakt("a", .film).titles(in: Data("{}".utf8)).isEmpty)
  }
}
