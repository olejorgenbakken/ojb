import Foundation
import Testing

@testable import Training

@Suite struct Locked {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  var files: LogFiles { LogFiles(folder: folder) }
  let now = Date(timeIntervalSince1970: 1_800_000_000)
  func lock(_ url: URL, _ on: Bool) throws {
    try FileManager.default.setAttributes(
      [.posixPermissions: on ? 0 : 0o600], ofItemAtPath: url.path)
  }
  func incoming(_ log: Log) throws -> URL {
    let url = folder.appending(path: UUID().uuidString)
    try JSONEncoder().encode(log).write(to: url)
    return url
  }
  @Test(arguments: ["training.json", "NotInBackup/pain.json"])
  func lockedLogSurvives(name: String) throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let log = Log(
      changes: [Change(date: now, kind: .easyWeek(until: now))],
      pains: [Pain(part: "knees", level: .mild, at: now)])
    try files.write(log)
    let url = folder.appending(path: name)
    try lock(url, true)
    #expect(throws: (any Error).self) { try files.read(at: now) }
    try lock(url, false)
    #expect(try files.read(at: now).log == log)
  }
  @Test func receivedWhileLockedKeepsPainAndConflict() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let decoded = try JSONDecoder().decode(
      Lift.self,
      from: Data(
        #"{"id":"x","name":"X","main":["chest"],"helps":[],"load":"barbell","isCompound":true}"#
          .utf8))
    var set = Done(kg: 50, reps: 8, left: 2, at: now)
    set.id = UUID()
    set.revision = UUID()
    func log(_ set: Done, _ pains: [Pain]) -> Log {
      var w = Workout(
        id: id, name: "X", plan: 0, began: now, changed: now,
        entries: [
          .init(
            lift: decoded, sets: 3, together: nil,
            start: .init(kg: 50, reps: 8, isFirst: false, warmups: 0, gain: 0), done: [set])
        ])
      w.ended = now + 60
      return Log(workouts: [w], pains: pains)
    }
    let id = UUID()
    var (a, b) = (set, set)
    a.revise(kg: 52, reps: 8, left: 2, value: 52, unit: .kg)
    b.revise(kg: 54, reps: 8, left: 2, value: 54, unit: .kg)
    let knee = Pain(part: "knees", level: .mild, at: now)
    let shoulder = Pain(part: "deltoids", isLeft: true, level: .moderate, at: now)
    try files.write(log(a, [knee]))
    let sent = try incoming(log(b, [shoulder]))
    try lock(sent, true)
    try files.receive(sent, at: now)
    let inbox = folder.appending(path: "NotInBackup/Inbox")
    let kept = try FileManager.default.contentsOfDirectory(
      at: inbox, includingPropertiesForKeys: nil)
    #expect(kept.count == 1)
    var mine = try files.read(at: now).log
    let before = mine
    #expect(throws: (any Error).self) {
      try files.mergeReceived(at: now, into: &mine, save: files.write)
    }
    #expect(mine == before)
    try lock(kept[0], false)
    struct Full: Error {}
    #expect(throws: Full.self) {
      try files.mergeReceived(at: now, into: &mine) { _ in throw Full() }
    }
    #expect(mine == before && FileManager.default.fileExists(atPath: kept[0].path))
    let copy = try Data(contentsOf: kept[0])
    try files.mergeReceived(at: now, into: &mine, save: files.write)
    #expect(Set(mine.pains) == [knee, shoulder])
    #expect(mine.workouts[0].entries[0].done[0].alternatives?.count == 2)
    #expect(try FileManager.default.contentsOfDirectory(atPath: inbox.path).isEmpty)
    // The app stopped after saving and before removing: the same log is merged once more.
    try copy.write(to: kept[0])
    let once = mine
    try files.mergeReceived(at: now, into: &mine, save: files.write)
    #expect(mine == once)
    #expect(try files.read(at: now).log.workouts == once.workouts)
  }
}
