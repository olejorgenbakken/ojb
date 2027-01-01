import Foundation
import Testing

@testable import Training

@Suite struct Locked {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  var files: LogFiles { LogFiles(folder: folder) }
  var foodFiles: FoodFiles { FoodFiles(folder: folder) }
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
  @Test(arguments: ["food.json", "NotInBackup/body.json", "NotInBackup/care.json"])
  func lockedFoodFileSurvives(name: String) throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try foodFiles.write(Diary())
    try foodFiles.writeCare(true)
    let url = folder.appending(path: name)
    let original = try Data(contentsOf: url)
    try lock(url, true)
    #expect(throws: (any Error).self) { try foodFiles.read() }
    try lock(url, false)
    #expect(try Data(contentsOf: url) == original)
    #expect(try foodFiles.read().diary.needsCare == true)
  }
  @Test func missingFoodFilesAreAFirstRun() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let read = try foodFiles.read()
    #expect(read.diary == Diary())
    #expect(read.problem == nil)
    #expect(!read.careNeedsAnswer)
  }
  @Test func missingCareWithWeightLossPlanNeedsAnAnswer() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let plan = FoodPlan(
      .lose, goal: 65, kcal: 1_800, burned: 2_000, isLearned: false, kg: 70,
      person: Person(), since: now)
    var diary = Diary()
    diary.chosen = plan
    try foodFiles.write(diary)
    #expect(try foodFiles.read().careNeedsAnswer)
  }
  @Test func corruptFoodWaitsUntilCareCanBeRead() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let food = folder.appending(path: "food.json")
    try Data("invalid".utf8).write(to: food)
    let care = folder.appending(path: "care.json")
    try JSONEncoder().encode(false).write(to: care)
    let original = try Data(contentsOf: food)
    try lock(care, true)
    #expect(throws: (any Error).self) { try foodFiles.read() }
    #expect(try Data(contentsOf: food) == original)
    try lock(care, false)
    let read = try foodFiles.read()
    #expect(read.diary.needsCare == false)
    #expect(read.problem != nil)
    #expect(!FileManager.default.fileExists(atPath: food.path))
    #expect(try unread().isEmpty)
  }
  private func unread() throws -> [URL] {
    try [folder, folder.appending(path: "NotInBackup")].flatMap {
      try FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil)
    }.filter { $0.lastPathComponent.contains("unread") }
  }
  /// Food, a person, a weight and a plan that was changed.
  func full() -> Diary {
    let person = Person(sex: .female, birth: now - 1_000_000_000, height: 171)
    func plan(_ kcal: Double) -> FoodPlan {
      FoodPlan(
        .gain, goal: 73, kcal: kcal, burned: 2_200, isLearned: false, kg: 68, person: person,
        since: now)
    }
    var diary = Diary()
    diary.put(
      [Bite(Edible(id: "x", name: "Oats", per100: Nutrients(kcal: 370)), 80, at: now)], at: now)
    diary.water = [.init(at: now, ml: 300)]
    (diary.person, diary.chosen, diary.aim) = (person, plan(2_400), .strength)
    diary.weigh(Weighing(at: now, kg: 68))
    diary.shifts = [
      Shift(
        date: now, from: plan(2_400), to: plan(2_500), reason: .reached(73), changed: now)
    ]
    return diary
  }
  @Test func theBackupHasFoodAndNothingOfTheBody() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let diary = full()
    try foodFiles.write(diary)
    #expect(try foodFiles.read().diary == diary)
    // A new phone gets only this one.
    let food = folder.appending(path: "food.json")
    let taken = try JSONDecoder().decode(Diary.self, from: Data(contentsOf: food))
    #expect(taken.body == Diary())
    #expect(taken.bites == diary.bites && taken.water == diary.water)
    try FileManager.default.removeItem(at: folder.appending(path: "NotInBackup"))
    let new = try foodFiles.read()
    #expect(new.diary == taken && new.problem == nil && !new.careNeedsAnswer)
  }
  @Test func theBodyIsMovedOutOfAnOldFile() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let food = folder.appending(path: "food.json")
    let diary = full()
    try JSONEncoder().encode(diary).write(to: food)
    // It cannot be moved, so the old file stays whole.
    let hidden = folder.appending(path: "NotInBackup")
    try Data().write(to: hidden)
    #expect(throws: (any Error).self) { try foodFiles.write(diary) }
    #expect(try JSONDecoder().decode(Diary.self, from: Data(contentsOf: food)) == diary)
    try FileManager.default.removeItem(at: hidden)
    #expect(try foodFiles.read().diary == diary)
    #expect(try JSONDecoder().decode(Diary.self, from: Data(contentsOf: food)).body == Diary())
    #expect(try foodFiles.read().diary == diary)
    // The app stopped between the two files: the body's own file is the newest.
    var changed = diary
    changed.weigh(Weighing(at: now + 60, kg: 69))
    try foodFiles.write(changed)
    try JSONEncoder().encode(diary).write(to: food)
    #expect(try foodFiles.read().diary == changed)
  }
  @Test func aBodyThatCannotBeReadLeavesTheFood() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let diary = full()
    try foodFiles.write(diary)
    try Data("invalid".utf8).write(to: folder.appending(path: "NotInBackup/body.json"))
    // An older app kept what it could not read.
    try Data("old".utf8).write(to: folder.appending(path: "food-unread-1.json"))
    try Data("old".utf8).write(to: folder.appending(path: "NotInBackup/body-unread-1.json"))
    let read = try foodFiles.read()
    #expect(read.problem != nil)
    #expect(read.diary.bites == diary.bites && read.diary.body == Diary())
    #expect(try unread().isEmpty)
    #expect(try foodFiles.read().problem == nil)
  }
  @Test func corruptFoodStaysWhenCareCannotBeAskedForAgain() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let food = folder.appending(path: "food.json")
    let care = folder.appending(path: "care.json")
    let hidden = folder.appending(path: "NotInBackup")
    let contents = Data("invalid".utf8)
    try contents.write(to: food)
    try contents.write(to: care)
    try contents.write(to: hidden)
    #expect(throws: (any Error).self) { try foodFiles.read() }
    #expect(try Data(contentsOf: food) == contents)
  }
  @Test func corruptCareIsDeletedAndAskedForAgain() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let care = folder.appending(path: "care.json")
    try Data("invalid".utf8).write(to: care)
    let read = try foodFiles.read()
    #expect(read.diary.needsCare == nil)
    #expect(read.careNeedsAnswer)
    #expect(read.problem != nil)
    #expect(!FileManager.default.fileExists(atPath: care.path))
    let hidden = folder.appending(path: "NotInBackup", directoryHint: .isDirectory)
    for file in try unread() { #expect(try Data(contentsOf: file).isEmpty) }
    #expect(
      try hidden.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    #expect(try foodFiles.read().careNeedsAnswer)
    try foodFiles.writeCare(false)
    let answered = try foodFiles.read()
    #expect(answered.diary.needsCare == false)
    #expect(!answered.careNeedsAnswer)
  }
  @Test func anAnswerAnOlderAppKeptAsideIsDeletedAndStillAskedFor() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try foodFiles.write(Diary())
    let old = folder.appending(path: "NotInBackup/care-unread-1.json")
    try Data("yes".utf8).write(to: old)
    #expect(try foodFiles.read().careNeedsAnswer)
    #expect(!FileManager.default.fileExists(atPath: old.path))
    #expect(try foodFiles.read().careNeedsAnswer)
  }
  @Test func aSavedAnswerIsReadWithOldOnesLeftBesideIt() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try foodFiles.write(Diary())
    try foodFiles.writeCare(true)
    let old = ["care.json", "NotInBackup/care-unread-1.json"].map { folder.appending(path: $0) }
    for file in old { try JSONEncoder().encode(false).write(to: file) }
    let read = try foodFiles.read()
    #expect(read.diary.needsCare == true && !read.careNeedsAnswer)
    #expect(!old.contains { FileManager.default.fileExists(atPath: $0.path) })
  }
  @Test func oldCareIsMovedIntoBackupExcludedFolder() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let oldCare = folder.appending(path: "care.json")
    try JSONEncoder().encode(true).write(to: oldCare)
    let read = try foodFiles.read()
    let care = folder.appending(path: "NotInBackup/care.json")
    #expect(read.diary.needsCare == true)
    #expect(!read.careNeedsAnswer)
    #expect(!FileManager.default.fileExists(atPath: oldCare.path))
    #expect(FileManager.default.fileExists(atPath: care.path))
    #expect(
      try care.deletingLastPathComponent()
        .resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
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
            lift: decoded, sets: 3,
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
