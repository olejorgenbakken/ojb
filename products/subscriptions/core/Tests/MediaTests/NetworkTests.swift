import Testing

@testable import Media

struct NetworkTests {
  func link(
    _ work: String, _ role: Link.Role, _ node: Node, from source: Fact.Source = .service(.trakt)
  ) -> Link {
    Link(work: work, role: role, node: node, source: source)
  }

  /// One film and one series share a director, and the series and a game share a genre.
  var network: Network {
    Network([
      link("film", .director, .person("ada")), link("series", .director, .person("ada")),
      link("series", .genre, .genre("crime")),
      link("game", .genre, .genre("crime"), from: .person),
    ])
  }

  @Test func `it is the same from both sides`() {
    #expect(network.around(.work("film"), steps: 1, limit: 60).keys.contains(.person("ada")))
    #expect(network.around(.person("ada"), steps: 1, limit: 60).keys.contains(.work("film")))
  }

  @Test(arguments: [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (9, 5)])
  func `each step goes one further`(steps: Int, count: Int) {
    #expect(network.around(.work("film"), steps: steps, limit: 60).count == count)
  }

  @Test func `the nearest are kept when there is no room for all`() {
    let found = network.around(.person("ada"), steps: 3, limit: 3)
    #expect(found == [.person("ada"): 0, .work("film"): 1, .work("series"): 1])
  }

  @Test func `one with more lines to what is there comes first`() {
    let network = Network([
      link("a", .director, .person("ada")), link("a", .writer, .person("bo")),
      link("x", .writer, .person("bo")), link("y", .director, .person("ada")),
      link("y", .writer, .person("bo")),
    ])
    #expect(network.around(.work("a"), steps: 2, limit: 4)[.work("y")] == 2)
    #expect(network.around(.work("a"), steps: 2, limit: 4)[.work("x")] == nil)
  }

  @Test func `works that share something say what`() {
    #expect(network.related(to: "series") == ["film": [.person("ada")], "game": [.genre("crime")]])
    #expect(network.related(to: "unknown") == [:])
  }

  @Test func `a line keeps each role and each source`() {
    let claims: Set = [
      link("film", .director, .person("ada")), link("film", .writer, .person("ada")),
      link("film", .writer, .person("ada"), from: .person),
    ]
    let network = Network(claims)
    #expect(network.links(between: .person("ada"), and: .work("film")) == claims)
    #expect(network.links(between: .person("ada"), and: .genre("crime")) == [])
  }

  @Test func `the same film from two sources is one node`() {
    let works = [
      Work(id: "a", kind: .film, numbers: [.imdb: "1"]),
      Work(id: "b", kind: .film, numbers: [.imdb: "1", .trakt: "2"]),
    ]
    let network = Network(
      [link("a", .director, .person("ada")), link("b", .genre, .genre("crime"))], of: works)
    #expect(network.nodes == [.work("a"), .person("ada"), .genre("crime")])
    #expect(network.around(.work("b"), steps: 1, limit: 60).count == 3)
    #expect(network.related(to: "b") == [:])
    #expect(network.links(between: .work("b"), and: .person("ada")).count == 1)
  }
}
