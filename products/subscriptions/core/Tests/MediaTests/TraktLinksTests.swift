import Foundation
import Testing

@testable import Media

struct TraktLinksTests {
  func title(_ parts: String, _ kind: Work.Kind = .film) throws -> [String] {
    try Trakt.links(kind, in: Data("{\(parts)}".utf8)).map { "\($0.name) \($0.address)" }
  }

  func wikipedia(_ article: String) throws -> String? {
    let answer = try JSONSerialization.data(withJSONObject: ["social_ids": ["wikipedia": article]])
    return try Trakt.links(.film, in: answer).first?.address.absoluteString
  }

  func homepage(_ address: String) throws -> Trakt.Link? {
    try Trakt.links(.film, in: JSONSerialization.data(withJSONObject: ["homepage": address])).first
  }

  let known = """
    "ids":{"trakt":7,"slug":"the-film-1994","imdb":"tt0000007","tmdb":5},
    "homepage":"https://www.the-film.example/start?a=1",
    "social_ids":{"wikipedia":"The_Film_(1994_film)","instagram":"the.film_1994","twitter":"a"}
    """

  @Test func `a film has all of them, and a series is not at Letterboxd`() throws {
    #expect(
      try title(known) == [
        "Letterboxd https://letterboxd.com/imdb/tt0000007/",
        "Wikipedia https://en.wikipedia.org/wiki/The_Film_(1994_film)",
        "IMDb https://www.imdb.com/title/tt0000007/",
        "the-film.example https://www.the-film.example/start?a=1",
        "Instagram https://www.instagram.com/the.film_1994/",
        "Trakt https://trakt.tv/movies/the-film-1994",
      ])
    let series = try title(known, .series)
    #expect(series.count == 5 && series.last == "Trakt https://trakt.tv/shows/the-film-1994")
  }

  @Test func `a person has an article in a language`() throws {
    let person = Trakt.Person(id: 3, name: "Ada Holm")
    #expect(
      Trakt.about(person).url?.absoluteString == "https://api.trakt.tv/people/3?extended=full")
    let answer = { (language: String) in
      Data(
        """
        {"ids":{"slug":"ada-holm","imdb":"nm0000003"},"homepage":null,
         "social_ids":{"wikipedia":"Ada_Holm","wikipedia_language":\(language)}}
        """.utf8)
    }
    #expect(
      try Trakt.links(ofPersonIn: answer(#""no""#)).map(\.address.absoluteString) == [
        "https://no.wikipedia.org/wiki/Ada_Holm", "https://www.imdb.com/name/nm0000003/",
        "https://trakt.tv/people/ada-holm",
      ])
    for language in ["null", #""""#, #""evil.example/""#, #""en.""#, #""EN""#] {
      #expect(try Trakt.links(ofPersonIn: answer(language)).map(\.name) == ["IMDb", "Trakt"])
    }
  }

  @Test func `one with nothing has no links, and one odd part does not take the others with it`()
    throws
  {
    #expect(try title("").isEmpty)
    #expect(try title(#""ids":{"slug":null},"homepage":"","social_ids":null"#).isEmpty)
    #expect(
      try title(#""ids":{"slug":"a"},"homepage":7,"social_ids":[]"#)
        == ["Trakt https://trakt.tv/movies/a"])
  }

  @Test func `the name of an article stays one`() throws {
    #expect(
      try wikipedia("Amélie/Part_2:_What?_100%")
        == "https://en.wikipedia.org/wiki/Am%C3%A9lie/Part_2:_What%3F_100%25")
    for article in [
      "", "..", "../w/index.php", "a/../b", "//evil.example", "a#b", "a|b", "a\nb",
      String(repeating: "a", count: 256),
    ] {
      #expect(try wikipedia(article) == nil, "\(article)")
    }
  }

  @Test func `an official page is named after its host, and only a plain https address is one`()
    throws
  {
    #expect(try homepage("HTTPS://WWW.Film.Example/A")?.name == "film.example")
    for address in [
      "http://film.example", "javascript:alert(1)", "https://", "https://localhost/",
      "film.example",
      "https://127.0.0.1/", "https://[::1]/", "https://imdb.com@example.com/",
      "https://evil.example:8443/",
      "tel:123", "https:///a", "https://a..b/",
    ] {
      #expect(try homepage(address) == nil, "\(address)")
    }
    // One that looks like another is written out.
    #expect(try homepage("https://imdь.com/")?.name == "xn--imd-ggd.com")
  }

  @Test func `what does not have the form of the service is left out`() throws {
    for number in [
      "", "7", "tt", "tt12", "nm0000007", "tt0000007/../a", "tt٠٠٠٠٠٠٧", "tt0000007\\n",
    ] {
      #expect(try title(#""ids":{"imdb":"\#(number)"}"#).isEmpty, "\(number)")
    }
    for slug in ["", "..", "a/b", "a?b", "A b"] {
      #expect(try title(#""ids":{"slug":"\#(slug)"}"#).isEmpty, "\(slug)")
    }
    for name in ["", ".", "..", "a/b", "@a", "a b", String(repeating: "a", count: 31)] {
      #expect(try title(#""social_ids":{"instagram":"\#(name)"}"#).isEmpty, "\(name)")
    }
  }
}
