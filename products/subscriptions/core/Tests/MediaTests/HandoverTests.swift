import Foundation
import Testing

@testable import Media

struct HandoverTests {
  let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
  let work = Work(id: "a", kind: .film, title: "The Film", year: 1994, numbers: [.trakt: "7"])

  @Test func `what was chosen waits in the order it was chosen, and one that is broken is left`()
    throws
  {
    defer { try? FileManager.default.removeItem(at: folder) }
    #expect(Handover.waiting(in: folder).isEmpty)
    let new = Handover(.seen, work, date: Date(timeIntervalSince1970: 20))
    let old = Handover(.later, work, date: Date(timeIntervalSince1970: 10))
    try new.put(in: folder)
    try old.put(in: folder)
    let broken = folder.appending(path: "broken.json")
    try Data("{".utf8).write(to: broken)
    let waiting = Handover.waiting(in: folder)
    #expect(waiting.map(\.handover) == [old, new])
    #expect(FileManager.default.fileExists(atPath: broken.path))
    try FileManager.default.removeItem(at: waiting[0].file)
    #expect(Handover.waiting(in: folder).map(\.handover) == [new])
    try Handover.deleteAll(in: folder)
    try Handover.deleteAll(in: folder)
    #expect(Handover.waiting(in: folder).isEmpty)
  }

  @Test func `permission to search at once is not a title, and goes with the rest`() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    #expect(!Handover.maySearch(in: folder))
    try Handover.setMaySearch(false, in: folder)
    try Handover.setMaySearch(true, in: folder)
    #expect(Handover.maySearch(in: folder))
    #expect(Handover.waiting(in: folder).isEmpty)
    try Handover.setMaySearch(false, in: folder)
    #expect(!Handover.maySearch(in: folder))
    try Handover.setMaySearch(true, in: folder)
    try Handover.deleteAll(in: folder)
    #expect(!Handover.maySearch(in: folder))
  }

  @Test(arguments: [
    ("The Film https://www.imdb.com/title/tt0000007/", Shared.imdb("tt0000007")),
    ("https://example.com/a https://trakt.tv/shows/the-series", .trakt("the-series", .series)),
    ("See https://www.imdb.com/title/tt0000007.", .imdb("tt0000007")),
    ("The Film (https://www.imdb.com/title/tt0000007)", .imdb("tt0000007")),
    ("https://en.wikipedia.org/wiki/The_Film_(1994_film).", .article("The Film 1994")),
    (
      "https://en.wikipedia.org/wiki/Oslo https://www.imdb.com/title/tt0000007/",
      .imdb("tt0000007")
    ),
    ("The Film https://example.com/watch", nil),
    ("The Film", nil),
  ])
  func `only an address of a title says by itself what to look for`(text: String, found: Shared?) {
    #expect(Shared(text: text) == found)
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

  @Test func `the tallest lines of a poster are its title`() {
    #expect(
      Shared.name(in: [
        ("IDA FALK", 0.03), ("THE PAPER", 0.1), ("LIGHTHOUSE", 0.12), ("a", 0.4), ("1994", 0.02),
      ]) == "THE PAPER LIGHTHOUSE")
    #expect(Shared.name(in: [(text: String, height: Double)]()) == nil)
  }
}
