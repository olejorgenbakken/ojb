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

  @Test(arguments: [
    ("The Film https://www.imdb.com/title/tt0000007/", Shared.imdb("tt0000007")),
    ("https://example.com/a https://trakt.tv/shows/the-series", .trakt("the-series", .series)),
    ("“The Film”\nhttps://example.com/watch", .words("The Film")),
    ("The Film (1994) | A Shop", .words("The Film (1994)")),
    ("Spider-Woman - A Site", .words("Spider-Woman")),
  ])
  func `a shared text says what to look for`(text: String, found: Shared) {
    #expect(Shared(text: text) == found)
  }

  @Test(arguments: [
    "", " \n", "https://example.com/secret",
    "Dear you, this is a long letter that somebody wrote, and it is not the name of any film at all.",
  ])
  func `a long text, or an address alone, is not sent`(text: String) {
    #expect(Shared(text: text) == nil)
  }

  @Test func `the tallest lines of a poster are its title`() {
    let lines: [(text: String, height: Double)] = [
      ("IDA FALK", 0.03), ("THE PAPER", 0.1), ("LIGHTHOUSE", 0.12), ("a", 0.4), ("1994", 0.02),
    ]
    #expect(Shared.names(in: lines) == ["THE PAPER LIGHTHOUSE", "LIGHTHOUSE", "THE PAPER"])
    #expect(Shared.names(in: []).isEmpty)
  }
}
