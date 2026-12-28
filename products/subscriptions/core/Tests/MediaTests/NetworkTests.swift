import Testing

@testable import Media

struct NetworkTests {
  let ada = Node.person("ada"), crime = Node.genre("crime")
  let film = Node.work("film"), series = Node.work("series"), game = Node.work("game")

  func link(
    _ from: Node, _ role: Link.Role, _ to: Node, by source: Fact.Source = .service(.trakt)
  ) -> Link {
    Link(from, role, to, source: source)
  }

  /// A film and a series share a director, and the series and a game share a genre.
  var network: Network {
    Network([
      link(ada, .directed, film), link(ada, .directed, series),
      link(series, .hasGenre, crime), link(game, .hasGenre, crime, by: .person),
    ])
  }

  @Test func `it is the same from both sides`() {
    #expect(network.around(film, steps: 1, limit: 60) == [film: 0, ada: 1])
    #expect(network.around(ada, steps: 1, limit: 60) == [ada: 0, film: 1, series: 1])
  }

  @Test(arguments: [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (9, 5)])
  func `each step goes one further`(steps: Int, count: Int) {
    #expect(network.around(film, steps: steps, limit: 60).count == count)
  }

  @Test func `the nearest are kept when there is no room for all`() {
    #expect(network.around(ada, steps: 3, limit: 3) == [ada: 0, film: 1, series: 1])
  }

  @Test func `one with more lines to what is there comes first`() {
    let bo = Node.person("bo")
    let one = Node.work("x")
    let two = Node.work("y")
    let network = Network([
      link(ada, .directed, film), link(bo, .wrote, film), link(bo, .wrote, one),
      link(ada, .directed, two), link(bo, .wrote, two),
    ])
    let found = network.around(film, steps: 2, limit: 4)
    #expect(found[two] == 2)
    #expect(found[one] == nil)
  }

  @Test func `an artist leads to a film through a member who made its music`() {
    let band = Node.work("band")
    let network = Network([link(ada, .memberOf, band), link(ada, .composed, film)])
    #expect(network.paths(from: band, to: film, longest: 3) == [[band, ada, film]])
    #expect(network.paths(from: film, to: band, longest: 2) == [[film, ada, band]])
    #expect(network.paths(from: band, to: film, longest: 1) == [])
  }

  @Test func `every way is found, the shortest first`() {
    let book = Node.work("book")
    let network = Network([
      link(film, .basedOn, book), link(ada, .wrote, book), link(ada, .directed, film),
    ])
    #expect(network.paths(from: film, to: book, longest: 3) == [[film, book], [film, ada, book]])
    #expect(network.paths(from: film, to: .work("unknown"), longest: 3) == [])
  }

  @Test func `a line keeps each role and each source`() {
    let claims: Set = [
      link(ada, .directed, film), link(ada, .wrote, film), link(ada, .wrote, film, by: .person),
    ]
    let network = Network(claims)
    #expect(network.links(between: film, and: ada) == claims)
    #expect(network.links(between: ada, and: crime) == [])
  }

  @Test func `the same film from two sources is one node`() {
    let works = [
      Work(id: "a", kind: .film, numbers: [.imdb: "1"]),
      Work(id: "b", kind: .film, numbers: [.imdb: "1", .trakt: "2"]),
    ]
    let network = Network(
      [link(ada, .directed, .work("a")), link(.work("b"), .hasGenre, crime)], of: works)
    #expect(network.nodes == [.work("a"), ada, crime])
    #expect(network.around(.work("b"), steps: 1, limit: 60).count == 3)
    #expect(network.links(between: .work("b"), and: ada).count == 1)
  }
}
