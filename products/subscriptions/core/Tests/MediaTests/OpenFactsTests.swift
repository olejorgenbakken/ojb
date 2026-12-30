import Foundation
import Testing

@testable import Media

struct OpenFactsTests {
  private func film(_ number: String?) -> Work {
    Work(id: "a", kind: .film, numbers: number.map { [.imdb: $0] } ?? [:])
  }

  private func facts(_ file: String) throws -> OpenFacts { try OpenFacts(Data(file.utf8)) }

  private let file = """
    {"made":"2026-01-01","from":"Wikidata, CC0",
    "facts":["place","subject","source","award","period","studio"],
    "values":[[1,"A town"],[2,"A studio","https://studio.example/"],[3,"The sea"]],
    "films":{"tt0000001":[[0],[2],[],[],[],[1]],"tt0000002":[[],[2]]},
    "series":{"tt0000003":[[0,2]]}}
    """

  @Test func `what a title has is read, with the page of its studio`() throws {
    let found = try facts(file).values(of: film("tt0000001"))
    #expect(found[.place]?.map(\.name) == ["A town"])
    #expect(found[.subject]?.map(\.id) == [3])
    #expect(found[.studio]?.first?.site == URL(string: "https://studio.example/"))
    #expect(found[.source] == nil)
  }

  @Test func `a short row has nothing more`() throws {
    let found = try facts(file).values(of: film("tt0000002"))
    #expect(Set(found.keys) == [.subject])
  }

  @Test func `a series is read too`() throws {
    let found = try facts(file).values(of: film("tt0000003"))
    #expect(found[.place]?.map(\.name) == ["A town", "The sea"])
  }

  @Test func `a title that is not there has nothing`() throws {
    #expect(try facts(file).values(of: film("tt9999999")).isEmpty)
    #expect(try facts(file).values(of: film(nil)).isEmpty)
  }

  @Test func `a newer file with an unknown kind is read, and only a page on the web is kept`()
    throws
  {
    let newer = """
      {"facts":["colour","place"],"values":[[1,"A town","javascript:alert(1)"]],
      "films":{"tt0000001":[[0],[0,7,-1]]},"series":{}}
      """
    let found = try facts(newer).values(of: film("tt0000001"))
    #expect(Set(found.keys) == [.place])
    #expect(found[.place]?.map(\.id) == [1])
    #expect(found[.place]?.first?.site == nil)
  }

  @Test func `a file that is cut off is an error`() {
    #expect(throws: DecodingError.self) { try facts(String(file.dropLast(20))) }
  }
}
