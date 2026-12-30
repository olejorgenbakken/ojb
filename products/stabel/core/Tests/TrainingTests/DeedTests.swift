import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let bench: Lift = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  let all = try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
  return Lift(all.first { $0.id == "barbell-bench-press" }!)
}()
private func workout(_ at: Date, sets: Int = 3) -> Workout {
  var entry = Workout.Entry(
    lift: bench, sets: sets, together: nil,
    start: .init(kg: 100, reps: 6, isFirst: false, warmups: 0, gain: 0))
  entry.done = (0..<sets).map {
    Done(kg: 100, reps: 6, left: 2, at: at + Double($0) * 180, id: UUID(), revision: UUID())
  }
  return Workout(
    name: "Chest", plan: 0, began: at, changed: at + 600, ended: at + 600, entries: [entry])
}
private func food(_ id: String) -> Edible {
  Edible(id: id, name: id, per100: Nutrients(kcal: 100, protein: 10, carbs: 10, fat: 2))
}

/// The log and the food with their journal, as the app keeps them.
private struct Kept {
  var log = Log(), diary = Diary(), deeds = Deeds()
  mutating func train(_ at: Date = now, _ change: (inout Log) -> Void) {
    let before = log
    change(&log)
    deeds.note(from: before, to: log, at: at)
  }
  mutating func eat(_ at: Date = now, _ change: (inout Diary) -> Void) {
    let before = diary
    change(&diary)
    deeds.note(from: before, to: diary, at: at)
  }
  mutating func undo(_ index: Int, at: Date = now + 60) {
    let deed = deeds.all[index]
    let (trained, eaten) = (log, diary)
    log.undo(deed, at: at)
    diary.undo(deed, at: at)
    deeds.turn(
      deed.id,
      Deed.turns(from: trained, to: log, isTurned: true) + Deed.turns(from: eaten, to: diary))
  }
}

@Suite struct Journal {
  @Test func aSessionIsTakenAwayAndDoneAgain() {
    var kept = Kept()
    kept.train { $0.workouts = [workout(now - 3600)] }
    #expect(kept.deeds.all.map(\.how) == [.added])
    #expect(kept.deeds.all[0].name == "Chest")
    let marks = kept.log.workouts[0].marks
    kept.undo(0)
    #expect(kept.log.workouts.isEmpty)
    #expect(kept.deeds.all.count == 1 && kept.deeds.all[0].isUndone)
    kept.undo(0, at: now + 120)
    #expect(kept.log.workouts.map(\.marks) == [marks])
    #expect(!kept.deeds.all[0].isUndone)
  }
  @Test func aCorrectedSetGoesBackAlsoAfterTheOtherDevice() throws {
    var kept = Kept()
    kept.train { $0.workouts = [workout(now - 3600)] }
    let other = kept.log
    let set = kept.log.workouts[0].entries[0].done[1]
    kept.train {
      let isDone = $0.correct(
        workout: $0.workouts[0].id, entry: 0, set: set.key, version: set.version, value: 60,
        unit: .kg, reps: 5, left: 0, now: now)
      #expect(isDone)
    }
    #expect(kept.deeds.all.map(\.how) == [.added, .changed])
    #expect(!kept.log.canUndo(kept.deeds.all[0], at: now))
    kept.undo(1)
    #expect(kept.log.workouts[0].marks == other.workouts[0].marks)
    kept.log.merge(other)
    #expect(kept.log.workouts[0].marks == other.workouts[0].marks)
    #expect(kept.log.workouts[0].entries[0].done[1].alternatives == nil)
  }
  @Test func removedSetsComeBack() {
    var kept = Kept()
    kept.train { $0.workouts = [workout(now - 3600)] }
    let marks = kept.log.workouts[0].marks
    let key = kept.log.workouts[0].entries[0].done[0].key
    kept.train { $0.remove([key], from: $0.workouts[0].id, at: now) }
    #expect(kept.log.workouts[0].marks.count == 2)
    kept.undo(1)
    #expect(kept.log.workouts[0].marks == marks)
    #expect(kept.deeds.all[1].isUndone && kept.log.canUndo(kept.deeds.all[1], at: now + 60))
    kept.undo(1, at: now + 120)
    #expect(kept.log.workouts[0].marks.count == 2 && !kept.deeds.all[1].isUndone)
  }
  @Test func whatIsLoggedAgainIsNew() {
    var kept = Kept()
    kept.eat { $0.put([Bite(food("a"), 100, at: now)], at: now) }
    var bite = kept.diary.bites[0]
    bite.isGone = true
    kept.eat(now + 1) { $0.put([bite], at: now + 1) }
    #expect(kept.deeds.all.map(\.how) == [.added, .removed])
    bite.isGone = false
    kept.eat(now + 2) { $0.put([bite], at: now + 2) }
    #expect(kept.deeds.all.map(\.how) == [.added, .removed, .added])
    #expect(kept.deeds.all.allSatisfy { !$0.isUndone })
  }
  @Test func newPainIsNotTheOldOne() {
    var kept = Kept()
    let day = 86_400.0
    func knee(_ level: Pain.Level, _ days: Double, isGone: Bool = false) -> Pain {
      var pain = Pain(part: "knees", isLeft: true, level: level, at: now + days * day)
      pain.isGone = isGone
      return pain
    }
    kept.train { $0.hurts(knee(.mild, 0)) }
    kept.train(now + 4 * day) { $0.hurts(knee(.mild, 4, isGone: true)) }
    kept.train(now + 25 * day) { $0.hurts(knee(.strong, 25)) }
    #expect(kept.deeds.all.map(\.how) == [.added, .removed, .added])
    #expect(!kept.deeds.all[1].isUndone)
  }
  @Test func painToldAgainLeavesTheSessionOnceMore() {
    var kept = Kept()
    let pain = Pain(part: "chest", isLeft: nil, level: .strong, at: now)
    var on = workout(now)
    (on.entries[0].done, on.ended) = ([], nil)
    let session = on
    kept.log.active = session
    kept.train { $0.hurts(pain) }
    #expect(kept.log.active?.entries.isEmpty != false)
    let deed = kept.deeds.all[0]
    let trained = kept.log
    kept.log.undo(deed, session, at: now + 60)
    kept.deeds.turn(deed.id, Deed.turns(from: trained, to: kept.log, isTurned: true))
    #expect(kept.log.active?.entries.count == 1)
    kept.undo(0, at: now + 120)
    #expect(kept.log.active?.entries.isEmpty != false)
  }
  @Test func painIsForgottenHereToo() {
    var deeds = Deeds()
    let day = 86_400.0
    var (old, new) = (Log(), Log())
    old.pains = [Pain(part: "knees", isLeft: true, level: .mild, at: now)]
    new.pains = [Pain(part: "knees", isLeft: true, level: .strong, at: now + 60 * day)]
    deeds.note(from: old, to: new, at: now + 60 * day)
    deeds.tidy(at: now + 100 * day)
    guard case .pain(let was, _) = deeds.all[0].turns[0] else {
      Issue.record("No pain is left")
      return
    }
    #expect(was == nil)
  }
  @Test func aSessionFromTheWatchHasItsOwnDate() {
    var kept = Kept()
    kept.train { $0.workouts = [workout(now - 300 * 86_400), workout(now - 86_400)] }
    #expect(kept.deeds.all.map(\.at) == [now - 86_400 + 600])
  }
  @Test func aMealIsOneAndGoesBackToWhatItWas() {
    var kept = Kept()
    kept.eat { $0.put([Bite(food("a"), 100, at: now), Bite(food("b"), 50, at: now)], at: now) }
    #expect(kept.deeds.all.count == 1)
    var bite = kept.diary.bites[0]
    bite.grams = 300
    kept.eat(now + 1) { $0.put([bite], at: now + 1) }
    #expect(kept.deeds.all.last?.how == .changed)
    #expect(!kept.diary.canUndo(kept.deeds.all[0]))
    kept.undo(1)
    #expect(kept.diary.total(on: now).kcal == 150)
    kept.undo(0, at: now + 90)
    #expect(kept.diary.eaten(on: now).isEmpty)
    kept.undo(0, at: now + 120)
    #expect(kept.diary.total(on: now).kcal == 150)
  }
  @Test func everythingElseInFoodGoesBothWays() {
    let (kept, before) = (Edible.Portion(name: "slice", grams: 40), Diary())
    let changes: [(inout Diary) -> Void] = [
      { $0.water.append(.init(at: now, ml: 300)) },
      { $0.weigh(Weighing(at: now, kg: 80)) },
      { $0.foods.append(food("own:a")) },
      { $0.save(Dish(name: "Lunch", bites: [Bite(food("a"), 100, at: now)])) },
      { $0.favourites.append("a") },
      { $0.set([kept], for: food("a")) },
      { $0.waterAmount = 400 },
    ]
    for change in changes {
      var one = Kept()
      one.eat { change(&$0) }
      let after = one.diary
      #expect(one.deeds.all.count == 1 && one.diary.canUndo(one.deeds.all[0]))
      one.undo(0)
      #expect(Deed.turns(from: before, to: one.diary).isEmpty)
      one.undo(0, at: now + 120)
      #expect(Deed.turns(from: after, to: one.diary).isEmpty)
      #expect(!one.deeds.all[0].isUndone)
    }
  }
  @Test func nothingFromHealthIsKept() throws {
    var kept = Kept()
    let read = Weighing(at: now, kg: 81.25, isFromHealth: true, isOurs: true)
    kept.eat { $0.read([read], from: now - 86_400) }
    #expect(kept.deeds.all.isEmpty)
    kept.eat { $0.unweigh(read) }
    #expect(kept.deeds.all.map(\.how) == [.removed])
    #expect(!kept.diary.canUndo(kept.deeds.all[0]))
    let text = String(decoding: try JSONEncoder().encode(kept.deeds), as: UTF8.self)
    #expect(!text.contains("81.25"))
  }
  @Test func painAndPlacesGoBackAndNoPositionIsKept() throws {
    var kept = Kept()
    kept.train { $0.hurts(Pain(part: "deltoids", isLeft: true, level: .mild, at: now)) }
    kept.undo(0)
    #expect(!kept.log.pains.contains { $0.counts(at: now + 60) })

    var spot = Spot.usual(.home)
    spot.point = .init(latitude: 59.123456, longitude: 10)
    kept.train { $0.save(spot, at: now) }
    let has = spot.has
    spot.has = ["dumbbell"]
    kept.train(now + 3600) { $0.save(spot, at: now + 3600) }
    kept.undo(2, at: now + 3700)
    #expect(kept.log.spots.first { $0.id == spot.id }?.has == has)
    #expect(kept.log.spots.first { $0.id == spot.id }?.point == spot.point)
    kept.train(now + 7200) { $0.remove($0.spots.first { $0.id == spot.id }!, at: now + 7200) }
    kept.undo(3, at: now + 7300)
    #expect(kept.log.spots.first { $0.id == spot.id }?.has == has)
    let text = String(decoding: try JSONEncoder().encode(kept.deeds), as: UTF8.self)
    #expect(!text.contains("59.123456"))
  }
  @Test func editsWithinMinutesAreOne() {
    var kept = Kept()
    for (second, rest) in [Options.Rest.shorter, .longer, .shorter].enumerated() {
      kept.train(now + Double(second)) { $0.choose(Options(rest: rest), at: now + Double(second)) }
    }
    #expect(kept.deeds.all.count == 1)
    kept.undo(0)
    #expect(kept.log.options?.rest == .planned)
  }
  @Test func aChoiceThatIsChangedBackIsNoRow() {
    var kept = Kept()
    kept.train { $0.choose(Options(rest: .longer), at: now) }
    #expect(kept.deeds.all.count == 1)
    kept.train(now + 30) { $0.choose(Options(rest: .planned), at: now + 30) }
    #expect(kept.deeds.all.isEmpty)
  }
  @Test func aPlanToLoseDoesNotComeBackAfterTheAnswer() {
    func plan(_ course: FoodPlan.Course) -> FoodPlan {
      FoodPlan(
        course, goal: nil, kcal: 2000, burned: 2400, isLearned: false, kg: 80, person: Person(),
        since: now)
    }
    var kept = Kept()
    kept.eat { $0.chosen = plan(.lose) }
    kept.eat { $0.chosen = plan(.keep) }
    #expect(kept.diary.canUndo(kept.deeds.all[1]))
    kept.diary.needsCare = true
    #expect(!kept.diary.canUndo(kept.deeds.all[1]))
  }
  @Test func itBeginsWithWhatWasThereAndLastsNineWeeks() throws {
    var kept = Kept()
    kept.log.workouts = [workout(now - 100 * 86_400), workout(now - 86_400)]
    kept.diary.put([Bite(food("a"), 100, at: now - 60)], at: now - 60)
    kept.deeds.begin(with: kept.log, at: now)
    kept.deeds.begin(with: kept.diary, at: now)
    kept.deeds.begin(with: kept.log, at: now)
    #expect(kept.deeds.all.count == 2)
    let read = try JSONDecoder().decode(Deeds.self, from: JSONEncoder().encode(kept.deeds))
    #expect(read == kept.deeds)
    #expect(kept.log.canUndo(read.all[0], at: now) && kept.diary.canUndo(read.all[1]))
    kept.deeds.tidy(at: now + 64 * 86_400)
    #expect(kept.deeds.all.isEmpty)
  }
}

@Suite struct Resetting {
  private func full() -> Log {
    var log = Log()
    log.workouts = [workout(now - 86_400)]
    log.active = workout(now - 3600)
    log.chosen = Aim(goal: .strength, since: now - 86_400)
    log.save(.usual(.home), at: now - 86_400)
    log.choose(log.places![0].id, at: now - 86_400)
    log.hurts(Pain(part: "deltoids", isLeft: true, level: .mild, at: now - 86_400))
    log.choose(Options(rest: .longer), at: now - 86_400)
    return log
  }
  @Test func theOtherDeviceDoesNotBringItBack() throws {
    let watch = full()
    var phone = watch
    phone.clear(at: now)
    #expect(phone.isNew && phone.pains.isEmpty && phone.spots.isEmpty)
    #expect(phone.options?.rest == .longer)
    let cleared = phone
    phone.merge(watch)
    #expect(phone.isNew && phone.pains.isEmpty && phone.spots.isEmpty)
    var other = watch
    other.merge(try JSONDecoder().decode(Log.self, from: JSONEncoder().encode(cleared)))
    #expect(other.isNew && other.pains.isEmpty && other.spots.isEmpty)
  }
  @Test func whatIsNewerStays() {
    var (phone, watch) = (full(), full())
    phone.clear(at: now)
    watch.workouts.append(workout(now + 60))
    phone.merge(watch)
    #expect(phone.workouts.map(\.began) == [now + 60])
    watch.merge(phone)
    #expect(watch.workouts.map(\.began) == [now + 60])
  }
  @Test func aSessionThatGoesOnKeepsWhatIsNew() {
    var (phone, watch) = (full(), full())
    phone.active = nil
    phone.clear(at: now)
    watch.active = workout(now - 200)
    phone.merge(watch)
    #expect(phone.active?.id == watch.active?.id)
    #expect(phone.active?.entries.flatMap(\.done).map(\.at) == [now + 160])
  }
  @Test func aPlaceFromBeforeStaysAway() {
    var (phone, watch) = (full(), full())
    phone.clear(at: now)
    var spot = watch.places![0]
    spot.name = "Changed"
    watch.save(spot, at: now + 60)
    phone.merge(watch)
    #expect(phone.places?.isEmpty != false)
    phone.save(.usual(.home), at: now + 90)
    phone.merge(watch)
    watch.merge(phone)
    #expect(phone.spots.count == 1 && watch.spots.count == 1)
  }
  @Test func foodInHealthDoesNotComeBack() throws {
    var diary = Diary()
    diary.put([Bite(food("a"), 100, at: now - 60)], at: now - 60)
    let old = diary.bites
    diary.weigh(Weighing(at: now - 60, kg: 80))
    diary.favourites = ["a"]
    diary.clear(at: now)
    diary = try JSONDecoder().decode(Diary.self, from: JSONEncoder().encode(diary))
    diary.merge(old)
    diary.read([Weighing(at: now - 60, kg: 80, isFromHealth: true)], from: now - 86_400)
    #expect(diary.bites.isEmpty && diary.weighings.isEmpty && diary.favourites.isEmpty)
    diary.read([Weighing(at: now + 60, kg: 80, isFromHealth: true)], from: now - 86_400)
    #expect(diary.weighings.count == 1)
  }
  @Test func filesKeptAsideAreDeleted() throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let (logs, foods) = (LogFiles(folder: folder), FoodFiles(folder: folder))
    try logs.write(Log())
    try foods.write(Diary())
    try foods.writeCare(true)
    for name in ["training.json", "food.json"] {
      try Data("x".utf8).write(to: folder.appending(path: name))
    }
    _ = try logs.read(at: now)
    _ = try foods.read(at: now)
    let incoming = folder.appending(path: "in")
    try Data("x".utf8).write(to: incoming)
    try logs.receive(incoming, at: now)
    var log = Log()
    try logs.mergeReceived(at: now, into: &log, save: logs.write)
    let hidden = folder.appending(path: "NotInBackup")
    func unread() throws -> Int {
      try FileManager.default.contentsOfDirectory(atPath: hidden.path)
        .count { $0.contains("unread") }
    }
    #expect(try unread() == 3)
    try logs.removeUnread()
    #expect(try unread() == 1)
    try foods.removeCareAndUnread()
    #expect(try unread() == 0)
    #expect(try foods.read(at: now).diary.needsCare == nil)
  }
}
