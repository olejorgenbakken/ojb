import Foundation
import Testing

@testable import Media

struct HandoverTests {
  @Test func `what was shared last is given once, and nothing else is`() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    #expect(Handover.take(from: folder) == nil)
    try Handover.field("The Film").put(in: folder)
    try Handover.noTitle(in: "the picture").put(in: folder)
    #expect(Handover.take(from: folder) == .noTitle(in: "the picture"))
    #expect(Handover.take(from: folder) == nil)
    // One that cannot be read does not stay.
    try Handover.field("The Film").put(in: folder)
    let file = try #require(try FileManager.default.contentsOfDirectory(atPath: folder.path).first)
    try Data([0xff]).write(to: folder.appending(path: file))
    #expect(Handover.take(from: folder) == nil)
    #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    try Handover.field("The Film").put(in: folder)
    try Handover.delete(in: folder)
    try Handover.delete(in: folder)
    #expect(Handover.take(from: folder) == nil)
  }

  @Test(arguments: [
    // A number is one title, also when it stands after something else.
    (["The Film https://www.imdb.com/title/tt0000007/"], "https://www.imdb.com/title/tt0000007/"),
    (["https://example.com/a-film https://trakt.tv/shows/the-series"], "https://trakt.tv/shows/the-series"),
    (["See https://www.imdb.com/title/tt0000007."], "https://www.imdb.com/title/tt0000007"),
    (["The Film (https://www.imdb.com/title/tt0000007)"], "https://www.imdb.com/title/tt0000007"),
    (
      ["https://en.wikipedia.org/wiki/Oslo", "https://www.imdb.com/title/tt0000007/"],
      "https://www.imdb.com/title/tt0000007/"
    ),
    (["Ada Holm https://www.imdb.com/name/nm0000003/"], "https://www.imdb.com/name/nm0000003/"),
    // Only what says which title it is.
    (["https://www.imdb.com/title/tt0000007/?ref=a-secret#x"], "https://www.imdb.com/title/tt0000007/"),
    // The name of an article can be an address too, which is not looked up.
    (["https://en.wikipedia.org/wiki/https:%2F%2Fletterboxd.com%2Ffilm%2Fthe-film"], nil),
    (["https://en.wikipedia.org/wiki/User:Ida@example.com"], nil),
    (["https://en.wikipedia.org/wiki/HIV/AIDS"], "HIV/AIDS"),
    // A name can be several titles.
    (["https://en.wikipedia.org/wiki/The_Film_(1994_film)."], "The Film 1994"),
    (["https://letterboxd.com/film/the-film/"], "the film"),
    // The title of the page goes before the address, and only the path of the address is read.
    (["https://example.com/watch/other-words", "The Film | A Shop"], "The Film"),
    (["https://example.com/watch/other-words", " "], "other words"),
    (["https://example.com/us/movie/The-Film-1994/umc.cmc.4x9?name=ida-falk#ida-falk"], "The Film 1994"),
    (["https://example.com/m/the_film_2.html"], "the film 2"),
    (["https://example.com/film/bl%C3%A5b%C3%A6r-og-is"], "blåbær og is"),
    (["The Film"], "The Film"),
    (["https://boxd.it/a1b2"], nil), (["https://example.com/title/80192098"], nil),
    (["https://example.com/watch?v=the-film"], nil),
    (["https://example.com/550e8400-e29b-41d4-a716-446655440000"], nil),
    (["https://example.com/s/aBcDe-fGhIj_kLmNo"], nil), (["https://example.com/2024-05-12"], nil),
    (["https://ida-falk:a-secret@example.com/"], nil),
    ([], nil),
  ])
  func `an address of a title is looked up, and other things are words to read first`(
    texts: [String], field: String?
  ) {
    #expect(Shared.field(for: texts) == field)
  }

  @Test(arguments: [
    ("“The Film”\nhttps://example.com/watch", "The Film"),
    ("The Film (1994) | A Shop", "The Film (1994)"),
    ("Spider-Woman - A Site", "Spider-Woman"),
    ("", nil), (" \n", nil), ("https://example.com/secret", nil),
    ("(https://example.com/secret)", nil),
    (
      "Ida is ill - this is a long letter that somebody wrote, and it is not the name of any film.",
      nil
    ),
  ])
  func `a short text suggests a name, and a long one does not`(text: String, name: String?) {
    #expect(Shared.name(in: text) == name)
  }

  @Test(arguments: [
    ("example.com", nil), ("example.com/reset?token=x", nil), ("(www.example.com/secret),", nil),
    ("Example.com:8080/secret", nil), ("example.com./secret", nil), ("10.0.0.1/secret", nil),
    ("localhost/reset?token=x", nil), ("app://reset/x", nil), ("ida@example.com", nil),
    ("The Film example.com/watch?token=x", "The Film"),
    ("The Film\nida@example.com", "The Film"),
  ])
  func `what looks like an address is not in the name, also without http`(
    text: String, name: String?
  ) {
    #expect(Shared.name(in: text) == name)
    #expect(Shared.name(in: [(text, 0.1)]) == name)
  }

  @Test(arguments: [
    "Se7en", "S.W.A.T", "S.W.A.T.: Under Siege", "E.T", "E.T. the Extra-Terrestrial", "Mr. Robot",
    "Fahrenheit 9/11", "Face/Off", "V/H/S", "Monsters, Inc", "Tick, tick...BOOM!", "Vol.2", "2.0",
    "Who?", "2+2=5", "If....",
  ])
  func `a name with a dot, a slash or a number is not an address`(name: String) {
    #expect(Shared.name(in: name) == name.trimmingCharacters(in: ["."]))
  }

  @Test(arguments: [
    (["https://www.example.com/title/80192098?a=b"], "example.com"),
    (["", "See https://play.example.com/x, and https://example.org"], "play.example.com"),
    (["https://WWW.Example.com"], "example.com"), (["https://www./x"], nil),
    (["The Film"], nil), ([], nil),
  ])
  func `a link without a title is told by its site alone`(texts: [String], site: String?) {
    #expect(Shared.site(in: texts) == site)
  }

  @Test func `only the beginning of a very long text is read, and an address that is cut is left`() {
    let address = "https://www.imdb.com/title/tt0000007"
    let before = String(repeating: " ", count: 100_000 - address.count)
    #expect(Shared.field(for: [before + address]) == address)
    #expect(Shared.field(for: [before + address + "1"]) == nil)
    #expect(Shared.field(for: [before + before + address]) == nil)
    #expect(Shared.name(in: "The Film" + before) == "The Film")
    #expect(Shared.name(in: "The Film" + before + before) == nil)
  }

  @Test func `an address followed by many brackets does not hold the sheet`() {
    let start = ContinuousClock.now
    let address = "https://www.imdb.com/title/tt0000007"
    #expect(Shared.field(for: [address + String(repeating: ")", count: 90_000)]) == address)
    // It took half a minute, and takes less than one second.
    #expect(ContinuousClock.now - start < .seconds(10))
  }

  @Test func `the tallest lines of a poster are its title`() {
    #expect(
      Shared.name(in: [
        ("IDA FALK", 0.03), ("THE PAPER", 0.1), ("LIGHTHOUSE", 0.12), ("a", 0.4), ("1994", 0.02),
      ]) == "THE PAPER LIGHTHOUSE")
    #expect(Shared.name(in: [(text: String, height: Double)]()) == nil)
  }
}
