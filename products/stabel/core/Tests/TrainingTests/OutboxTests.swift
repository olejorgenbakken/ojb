import Foundation
import Testing

@testable import Training

@Suite struct Sending {
  let folder = URL.temporaryDirectory.appending(
    path: "\(UUID().uuidString)/TrainingTransfer", directoryHint: .isDirectory)
  let first = Data("first".utf8)
  let second = Data("second".utf8)
  var kept: Set<String> {
    Set((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
  }
  /// The app after an update, where the system has given it another folder.
  func moved(_ file: URL) -> URL {
    URL(filePath: "/var/mobile/Older/TrainingTransfer").appending(path: file.lastPathComponent)
  }

  @Test func whatArrivedIsDeleted() throws {
    var box = Outbox(folder: folder)
    try box.keep(first)
    let file = try #require(try box.next(listed: []))
    #expect(try box.next(listed: [file]) == nil)
    #expect(try box.finish(file, arrived: true))
    #expect(kept.isEmpty)
    #expect(try box.next(listed: []) == nil)
  }
  @Test func whatIsLoggedMeanwhileIsSentAfter() throws {
    var box = Outbox(folder: folder)
    try box.keep(first)
    let file = try #require(try box.next(listed: []))
    try box.keep(second)
    #expect(try box.next(listed: [file]) == nil)
    #expect(try box.finish(file, arrived: true))
    let next = try #require(try box.next(listed: []))
    #expect(try Data(contentsOf: next) == second)
  }
  @Test(arguments: [true, false])
  func oneFromBeforeAnUpdateIsOurs(arrived: Bool) throws {
    var before = Outbox(folder: folder)
    try before.keep(first)
    let old = moved(try #require(try before.next(listed: [])))
    var box = Outbox(folder: folder)
    #expect(try box.next(listed: [old]) == nil)
    #expect(try box.finish(old, arrived: arrived))
    #expect(kept == (arrived ? [] : ["pending.json"]))
    #expect((try box.next(listed: []) == nil) == arrived)
  }
  @Test func theSamePlaceWrittenAnotherWayIsOurs() throws {
    var box = Outbox(folder: folder)
    try box.keep(first)
    let file = try #require(try box.next(listed: []))
    try box.keep(second)
    // As `/var` and `/private/var` are.
    let other = folder.deletingLastPathComponent().appending(path: "link")
    try FileManager.default.createSymbolicLink(at: other, withDestinationURL: folder)
    _ = try? box.finish(other.appending(path: file.lastPathComponent), arrived: true)
    #expect(try box.next(listed: []) != nil)
  }
  @Test func theSameEndIsHeardOnce() throws {
    var box = Outbox(folder: folder)
    try box.keep(first)
    let file = try #require(try box.next(listed: []))
    try box.keep(second)
    #expect(try box.finish(file, arrived: true))
    // The system still lists what is over.
    let next = try #require(try box.next(listed: [file]))
    #expect(try !box.finish(file, arrived: true))
    #expect(try box.next(listed: [next]) == nil)
    #expect(try box.finish(next, arrived: true))
    #expect(kept.isEmpty)
  }
  @Test func oneWhoseFileIsGoneIsSentAgain() throws {
    var box = Outbox(folder: folder)
    try box.keep(first)
    let file = try #require(try box.next(listed: []))
    try FileManager.default.removeItem(at: file)
    #expect(try box.finish(file, arrived: true))
    let next = try #require(try box.next(listed: []))
    #expect(try Data(contentsOf: next) == first)
  }
  @Test func ofTwoTheNewestIsStillWaitedFor() throws {
    var before = Outbox(folder: folder)
    try before.keep(first)
    let old = try #require(try before.next(listed: []))
    var box = Outbox(folder: folder)
    try box.keep(second)
    let new = try #require(try box.next(listed: []))
    #expect(try box.finish(old, arrived: true))
    #expect(kept.contains("pending.json"))
    #expect(try box.next(listed: [new]) == nil)
    #expect(try box.finish(new, arrived: true))
    #expect(kept.isEmpty)
  }
  @Test func aResetLeavesNothingThatWasSent() throws {
    var before = Outbox(folder: folder)
    try before.keep(first)
    let old = try #require(try before.next(listed: []))
    var box = Outbox(folder: folder)
    #expect(try box.next(listed: [moved(old)]) == nil)
    box.cancel(listed: [moved(old)])
    #expect(!kept.contains(old.lastPathComponent))
    try box.keep(second)
    let new = try #require(try box.next(listed: [moved(old)]))
    #expect(try !box.finish(moved(old), arrived: false))
    #expect(try !box.finish(moved(old), arrived: false))
    #expect(try box.next(listed: [new]) == nil)
    #expect(try box.finish(new, arrived: true))
    #expect(kept.isEmpty)
  }
  @Test func whatWasLeftBehindIsDeleted() throws {
    var box = Outbox(folder: folder)
    try box.keep(first)
    let left = folder.appending(path: "\(UUID().uuidString).json")
    try second.write(to: left)
    let file = try #require(try box.next(listed: []))
    #expect(kept == ["pending.json", file.lastPathComponent])
  }
  @Test func whatCouldNotBeWrittenIsSentLater() throws {
    var box = Outbox(folder: folder)
    // A file where the folder should be.
    let parent = folder.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
    try first.write(to: parent.appending(path: "TrainingTransfer"))
    #expect(throws: (any Error).self) { try box.keep(second) }
    try FileManager.default.removeItem(at: parent.appending(path: "TrainingTransfer"))
    let file = try #require(try box.next(listed: []))
    #expect(try Data(contentsOf: file) == second)
  }
}
