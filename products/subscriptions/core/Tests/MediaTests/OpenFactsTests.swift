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
    "facts":["place","subject","source","award","period"],
    "values":["A town","the sea","A book"],
    "sites":{"Example Films":"http://www.example.com/","Odd":"javascript:alert(1)"},
    "films":[["tt0000001",[0],[1],[2]],["tt0000002",[],[1]]],
    "series":[["tt0000003",[0,1]]]}
    """
  private let town = Lead(.place, "A town", "A town")
  private let sea = Lead(.subject, "the sea", "the sea")

  @Test func `what a title has is read, also when the row is short`() throws {
    let facts = try facts(file)
    #expect(facts.leads(of: film("tt0000001")) == [town, sea, Lead(.source, "A book", "A book")])
    #expect(facts.leads(of: film("tt0000002")) == [sea])
    #expect(facts.leads(of: film("tt0000003")).map(\.id) == ["place A town", "place the sea"])
    #expect(facts.count == 3)
  }

  @Test func `the titles of a name are in the order of the file, films and series apart`() throws {
    let facts = try facts(file)
    #expect(facts.titles(of: sea, .film) == ["tt0000001", "tt0000002"])
    #expect(facts.titles(of: town, .series) == ["tt0000003"])
    #expect(facts.titles(of: Lead(.place, "No town", "No town"), .film).isEmpty)
    // The same word can be a place and a subject.
    #expect(
      facts.leads.map(\.id) == [
        "place A town", "place the sea", "subject the sea", "source A book",
      ])
  }

  @Test func `a title that is not there has nothing`() throws {
    #expect(try facts(file).leads(of: film("tt9999999")).isEmpty)
    #expect(try facts(file).leads(of: film(nil)).isEmpty)
  }

  @Test func `a newer file with an unknown fact and a wrong place is read`() throws {
    let newer = """
      {"facts":["colour","director","place"],"values":["A town"],"sites":{},
      "films":[["tt0000001",[0],[0],[0,7,-1],[0]]],"series":[]}
      """
    #expect(try facts(newer).leads(of: film("tt0000001")) == [town])
  }

  @Test func `the page of a studio is found without regard to case, and only on the web`() throws {
    let facts = try facts(file)
    #expect(facts.page(ofStudio: "EXAMPLE films")?.name == "example.com")
    #expect(facts.page(ofStudio: "Odd") == nil)
    #expect(facts.page(ofStudio: "Another") == nil)
  }

  @Test func `a file that is cut off is an error`() {
    #expect(throws: DecodingError.self) { try facts(String(file.dropLast(20))) }
  }

  /// The one in the app.
  static let bundled = URL(filePath: #filePath)
    .appending(path: "../../../../../backrow/ios/Sources/wikidata.json").standardized

  @Test func `the file in the app can be read`() throws {
    let data = try Data(contentsOf: Self.bundled)
    let clock = ContinuousClock()
    var facts = OpenFacts.none
    let time = try clock.measure { facts = try OpenFacts(data) }
    print("read in", time)
    #expect(facts.count > 10_000)
    #expect(facts.titles(of: Lead(.source, "Dracula", "Dracula"), .film).count > 4)
    #expect(facts.page(ofStudio: "Studio Ghibli") != nil)
    // One that has got a new name in the file would be followed without a like.
    #expect(Library.openOnlyWhenLiked.isSubset(of: facts.leads.map(\.id)))
  }
}
