import Foundation
import Testing

@testable import Media

struct TraktDetailsTests {
  let film = Work(id: "f", kind: .film, numbers: [.trakt: "7"])
  let series = Work(id: "s", kind: .series, numbers: [.trakt: "8"])

  func json(_ text: String) -> Data { Data(text.utf8) }

  @Test func `each part has its address`() {
    #expect(Trakt.people(of: film)?.url?.absoluteString == "https://api.trakt.tv/movies/7/people")
    #expect(Trakt.studios(of: series)?.url?.path() == "/shows/8/studios")
    #expect(Trakt.seasons(of: film) == nil)
    #expect(Trakt.people(of: Work(id: "x", kind: .film)) == nil)
    let person = Trakt.Person(id: 3, name: "Ada Holm")
    #expect(Trakt.titles(of: person, .film).url?.path() == "/people/3/movies")
    #expect(Trakt.titles(of: person, .series).url?.path() == "/people/3/shows")
  }

  @Test func `a title with almost nothing can be read`() throws {
    let empty = try Trakt.details(in: json(#"{"title":"A","ids":{"trakt":7}}"#))
    #expect(empty.overview == nil && empty.trailerPage == nil)
    let full = try Trakt.details(
      in: json(
        #"{"overview":"A letter.","runtime":94,"country":"no","certification":"PG-13","rating":7.8,"trailer":"https://youtube.com/watch?v=a","images":{"fanart":["media.trakt.tv/movies/7/medium/fanart.webp"]}}"#
      ))
    #expect(full.runtime == 94 && full.trailerPage?.host() == "youtube.com")
    #expect(full.certification == "PG-13" && full.rating == 7.8)
    #expect(full.picture?.absoluteString == "https://media.trakt.tv/movies/7/medium/fanart.webp")
    #expect(empty.picture == nil)
    let odd = try Trakt.details(
      in: json(#"{"trailer":"javascript:alert(1)","images":{"fanart":["example.com/a"]}}"#))
    #expect(odd.picture == nil)
    #expect(odd.trailerPage == nil)
  }

  @Test func `the maker is first, and one who did more is there once`() throws {
    let people = try Trakt.people(
      in: json(
        #"""
        {"cast":[{"characters":["Ada"],"person":{"name":"One","ids":{"trakt":1}}},
                 {"characters":["Holm"],"person":{"name":"Two","ids":{"trakt":2}}},
                 {"characters":["Nobody"],"person":{}}],
         "crew":{"writing":[{"jobs":["Writer"],"person":{"name":"Two","ids":{"trakt":2}}}],
                 "directing":[{"jobs":["Director"],"person":{"name":"Two","ids":{"trakt":2}}},
                              {"jobs":["Assistant"],"person":{"name":"Three","ids":{"trakt":3}}}]}}
        """#))
    #expect(people.map(\.person.name) == ["Two", "One", "Three"])
    #expect(people[0].work == ["Director", "Holm", "Writer"])
    #expect(try Trakt.people(in: json("{}")).isEmpty)
  }

  @Test func `a title that a person did more on is there once, with each role`() throws {
    let titles = try Trakt.titles(
      .film,
      in: json(
        #"""
        {"cast":[{"character":"Ada","movie":{"title":"A","year":1994,"genres":["crime"],"country":"no","ids":{"trakt":1}}}],
         "crew":{"directing":[{"job":"Director","movie":{"title":"A","ids":{"trakt":1}}},
                              {"job":"Director","movie":{"title":"B","ids":{"trakt":2}}}, {}]}}
        """#))
    #expect(titles.map(\.work.title) == ["A", "B"])
    #expect(titles[0].roles == ["acting", "directing"])
    #expect(titles[0].country == "no" && titles[0].work.kind == .film)
  }

  @Test func `specials are last, and a season without episodes is left out`() throws {
    let seasons = try Trakt.seasons(
      in: json(
        #"[{"number":0,"episode_count":3},{"number":2,"episode_count":8},{"number":1,"episode_count":10},{"number":3}]"#
      ))
    #expect(seasons.map(\.number) == [1, 2, 0])
    #expect(try Trakt.studios(in: json(#"[{"name":"Tall Window"}]"#)) == ["Tall Window"])
  }

  @Test func `a studio or a season that cannot be read does not take the others with it`() throws {
    let studios = try Trakt.studios(in: json(#"[{"name":null},{"name":"Tall Window"},null]"#))
    #expect(studios == ["Tall Window"])
    let seasons = try Trakt.seasons(
      in: json(#"[{"episode_count":3},{"number":1,"episode_count":8}]"#))
    #expect(seasons.map(\.number) == [1])
  }
}

struct SubgenreTests {
  @Test func `the erotic subgenres are in no answer, and their titles are`() throws {
    let title = """
      {"title": "A Film", "year": 1994, "ids": {"trakt": 1}, "subgenres": ["ecchi", "heist", "pink-film"]}
      """
    let listed = try #require(try Trakt.listed(.film, in: Data("[\(title)]".utf8)).first ?? nil)
    #expect(listed.subgenres == ["heist"])
    #expect(listed.details?.subgenres == ["heist"])
    #expect(try Trakt.details(in: Data(title.utf8)).subgenres == ["heist"])
    let genres = """
      [{"name": "Drama", "slug": "drama", "subgenres": [
        {"name": "Sexploitation", "slug": "sexploitation"}, {"name": "Heist", "slug": "heist"}]}]
      """
    #expect(try Trakt.subgenres(in: Data(genres.utf8)).map(\.slug) == ["heist"])
  }
}

struct NarrowingTests {
  let now = Date(timeIntervalSince1970: 1_798_500_000)

  func listed(
    _ number: Int, _ kind: Work.Kind, _ year: Int?, _ genres: [String], _ country: String?,
    _ roles: [String]
  ) -> Trakt.Listed {
    var title = Trakt.Listed(
      work: Work(id: "\(number)", kind: kind, year: year), genres: genres, country: country)
    title.roles = roles
    return title
  }

  var titles: [Trakt.Listed] {
    [
      listed(1, .film, 1994, ["crime"], "no", ["acting"]),
      listed(2, .film, 2009, ["crime", "drama"], "fr", ["directing"]),
      listed(3, .series, 2011, ["comedy"], "no", ["acting"]),
      listed(4, .film, nil, [], nil, ["acting", "directing"]),
    ]
  }

  var library: Library {
    Library(
      facts: [
        Fact(.seen(times: 1), "1", source: .person, changed: now),
        Fact(.answered(.like), "1", source: .person, changed: now),
        Fact(.seen(times: 1), "3", source: .person, changed: now),
      ], works: titles.map(\.work))
  }

  @Test func `with nothing chosen everything is there, and only what the list has is offered`() {
    let options = Narrowing().options(in: titles, library)
    #expect(Narrowing().titles(in: titles, library).count == 4)
    #expect(options.kinds == [.film, .series])
    #expect(options.decades == [1990, 2000, 2010])
    #expect(options.countries == ["no", "fr"])
    #expect(options.states == [.seen, .notSeen, .liked, .unanswered])
    #expect(Narrowing().options(in: [], library).states.isEmpty)
  }

  @Test func `whatever is offered leaves something`() {
    var chosen = Narrowing()
    chosen.kind = .film
    chosen.role = "directing"
    let options = chosen.options(in: titles, library)
    #expect(options.genres == ["crime", "drama"])
    #expect(options.states == [.notSeen])
    #expect(options.kinds == [.film])
    for genre in options.genres {
      var next = chosen
      next.genre = genre
      #expect(!next.titles(in: titles, library).isEmpty)
    }
    for decade in options.decades {
      var next = chosen
      next.decade = decade
      #expect(!next.titles(in: titles, library).isEmpty)
    }
  }
}
