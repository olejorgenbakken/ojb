import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let byID: [String: Exercise] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  let all = try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
  return Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}()

/// The same numbers each time, so that a run that fails can be run again.
private struct Dice: RandomNumberGenerator {
  var state: UInt64
  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = (state ^ (state >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }
}

/// An iPhone and a watch that train, correct and end without always hearing each other.
private struct TwoDevices {
  var logs = [Log(), Log()]
  private var inbox: [[Log]] = [[], []]
  private(set) var logged: Set<String> = []
  private(set) var undone: Set<String> = []
  private(set) var corrected: Set<String> = []
  private(set) var returned: Set<String> = []
  private var removed: [Workout?] = [nil, nil]
  private var clock = now
  private var dice: Dice
  private static let session = Log().next(in: byID, now: now)

  init(seed: Int) { dice = Dice(state: UInt64(seed)) }

  static func sets(_ log: Log) -> [Done] {
    (log.workouts + [log.active].compactMap { $0 } + (log.otherSessions ?? []))
      .flatMap(\.entries).flatMap(\.done)
  }
  mutating func act() {
    clock += Double.random(in: 1...60, using: &dice)
    let me = Int.random(in: 0...1, using: &dice)
    let before = Set(Self.sets(logs[me]).map(\.key))
    switch Int.random(in: 0...19, using: &dice) {
    case 0...4:
      if let active = logs[me].active {
        guard !active.isOver else { return }
        logs[me].active?.log(kg: active.target.kg, reps: active.target.reps, left: 2, at: clock)
        logged.formUnion(Self.sets(logs[me]).map(\.key))
      } else {
        var session = Self.session
        (session.id, session.began, session.changed) = (UUID(), clock, clock)
        logs[me].active = session
        // Most sessions are known to both, since that is where they can disagree.
        if Int.random(in: 0...3, using: &dice) > 0 { logs[1 - me].merge(logs[me].latest) }
      }
    case 5:
      logs[me].active?.undo(at: clock)
      undone.formUnion(before.subtracting(Self.sets(logs[me]).map(\.key)))
    case 6:
      guard let session = logs[me].active ?? logs[me].workouts.last,
        let entry = session.entries.indices.filter({ !session.entries[$0].done.isEmpty })
          .randomElement(using: &dice),
        let set = session.entries[entry].done.randomElement(using: &dice)
      else { return }
      let kg = Double(Int.random(in: 1...200, using: &dice))
      if logs[me].correct(
        workout: session.id, entry: entry, set: set.key, version: set.version, value: kg,
        unit: .kg, reps: 7, left: 1, now: clock)
      {
        corrected.insert(set.key)
      }
    case 7: logs[me].end(at: clock, in: [])
    case 18: logs[me].active?.skipRest(at: clock)
    case 19:
      guard let active = logs[me].active, !active.isOver else { return }
      var (lift, start) = (active.current.lift, active.current.start)
      let weights = Weights(from: Double(Int.random(in: 1...9, using: &dice)) * 5, to: 90, step: 5)
      lift.machine = Apparatus(
        id: Spot.gym.id, name: "One", exercise: lift.id, unit: .kg, weights: weights, changed: clock)
      lift.weights = weights
      start.most = Bool.random(using: &dice) ? start.kg : nil
      logs[me].active?.select(lift, start: start, for: active.at, at: clock)
    case 8: logs[me].active?.later(at: clock)
    case 9:
      guard let active = logs[me].active, !active.isOver else { return }
      let id = Bool.random(using: &dice) ? "barbell-bench-press" : "dumbbell-lateral-raise"
      logs[me].active?.swap(to: Lift(byID[id]!), start: active.current.start, at: clock)
    case 14:
      guard let active = logs[me].active,
        let entry = active.entries.filter({ !$0.isDone }).randomElement(using: &dice)
      else { return }
      logs[me].active?.go(to: entry, at: clock)
    case 15:
      guard let active = logs[me].active,
        let place = active.entries.indices.filter({ !active.entries[$0].isDone })
          .randomElement(using: &dice)
      else { return }
      logs[me].active?.leaveOut(active.entries[place], at: clock)
      if Bool.random(using: &dice) {
        logs[me].active?.bringBack(active.entries[place], to: place, at: clock)
      }
    case 16:
      guard
        let session = [logs[me].active, logs[me].workouts.last].compactMap({ $0 })
          .randomElement(using: &dice), session.hasSets
      else { return }
      let one = session.entries.flatMap(\.done).randomElement(using: &dice)!.key
      logs[me].remove(Bool.random(using: &dice) ? [one] : nil, from: session.id, at: clock)
      let left = Set(Self.sets(logs[me]).map(\.key))
      undone.formUnion(before.subtracting(left))
      removed[me] = session
    case 17:
      guard let session = removed[me] else { return }
      removed[me] = nil
      logs[me].bringBack(session, at: clock)
      // It may be back, and may be taken away again on the other device.
      returned.formUnion(session.entries.flatMap(\.done).map(\.key))
    case 10...11:
      inbox[1 - me].append(Bool.random(using: &dice) ? logs[me].latest : logs[me])
    default: hear(me)
    }
  }
  /// One that is waiting, in any order. It may come again later.
  private mutating func hear(_ me: Int) {
    guard let index = inbox[me].indices.randomElement(using: &dice) else { return }
    logs[me].merge(inbox[me][index])
    if Bool.random(using: &dice) { inbox[me].remove(at: index) }
  }
  /// Once is enough, since nothing is sent back only because something came.
  mutating func meet() {
    let sent = logs[0]
    logs[0].merge(logs[1])
    logs[1].merge(sent)
  }
  /// They find each other, and then old copies come.
  mutating func settle() {
    meet()
    for me in 0...1 { for old in inbox[me].shuffled(using: &dice) { logs[me].merge(old) } }
    meet()
  }
}

@Suite struct TwoDevicesApart {
  @Test func bothEndWithTheSameWhateverWasDoneAndHeard() {
    for seed in 0..<1000 {
      var pair = TwoDevices(seed: seed)
      for _ in 0..<30 { pair.act() }
      pair.settle()
      for log in pair.logs {
        let sets = TwoDevices.sets(log).map(\.key)
        #expect(Set(sets).count == sets.count, "A set is there twice, seed \(seed)")
        #expect(
          pair.logged.subtracting(pair.undone).isSubset(of: sets), "A set is lost, seed \(seed)")
        // One that was corrected on the other device is asked about.
        #expect(
          pair.undone.subtracting(pair.corrected).subtracting(pair.returned).isDisjoint(with: sets),
          "An undone set is back, seed \(seed)")
      }
      let (phone, watch) = (pair.logs[0], pair.logs[1])
      #expect(phone.workouts == watch.workouts, "Finished sessions differ, seed \(seed)")
      // Of two that were started apart, the same one goes on and the same one waits.
      #expect(phone.active == watch.active, "The session going on differs, seed \(seed)")
      #expect(phone.otherSessions == watch.otherSessions, "Waiting sessions differ, seed \(seed)")
    }
  }
  /// A set is logged on the watch before it hears that the machine has other weights.
  @Test(arguments: [0.0, 60], [false, true])
  func aMachineChangedOnOneDeviceStands(later: Double, isBegun: Bool) throws {
    func lift(_ weights: Weights) -> Lift {
      var gym = Spot.usual(.gym)
      let id = "machine-seated-cable-row"
      let machine = Apparatus(
        id: Spot.gym.id, name: "Cable", exercise: id, unit: .kg, weights: weights, changed: now)
      (gym.machines, gym.selectedMachines) = ([machine], [id: machine.id])
      return gym.lift(byID[id]!)
    }
    let start = Workout.Start(
      kg: 20, reps: 8, isFirst: false, warmups: 0, gain: 0, most: 20)
    var phone = Log().next(in: byID, now: now)
    phone.entries[0] = .init(lift: lift(.init(from: 5, to: 100, step: 5)), sets: 3, start: start)
    // One that was not changed in the session has no date.
    #expect(phone.entries[0].selected == nil)
    var watch = phone
    let new = lift(.init(from: 25, to: 100, step: 5))
    phone.select(new, start: start, for: 0, at: now + 30)
    if isBegun { watch.log(kg: 20, reps: 8, left: 2, at: now + 30 + later) }
    watch.changed = now + 30 + later
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone == watch && phone.entries[0].lift == new)
    // Nothing there is as light as the limit, so it is the lightest once, or no more.
    #expect(phone.entries[0].sets == (isBegun ? 1 : 2))
    #expect(phone.entries[0].start.kg == 25 && phone.entries[0].isDone == isBegun)
    let before = phone
    phone.merge(sent)
    #expect(phone == before)
  }
  @Test func twoMachinesChosenAtTheSameTimeBecomeTheSame() {
    var phone = Log().next(in: byID, now: now)
    var watch = phone
    let (id, start) = (phone.entries[0].lift.id, phone.entries[0].start)
    func choose(_ from: Double, in workout: inout Workout) {
      var lift = workout.entries[0].lift
      let weights = Weights(from: from, to: 100, step: 5)
      lift.machine = Apparatus(
        id: Spot.gym.id, name: "One", exercise: id, unit: .kg, weights: weights, changed: now)
      lift.weights = weights
      workout.select(lift, start: start, for: 0, at: now + 30)
    }
    choose(5, in: &phone)
    choose(10, in: &watch)
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone == watch)
  }
  @Test func onlyTheRestThatWasSkippedEnds() throws {
    var phone = Log().next(in: byID, now: now)
    phone.log(kg: 20, reps: 8, left: 2, at: now + 10)
    var watch = phone
    // The iPhone has not heard of the second set when the first rest is skipped there.
    watch.skipRest(at: now + 100)
    watch.log(kg: 20, reps: 8, left: 2, at: now + 110)
    phone.skipRest(at: now + 111)
    let (sent, until) = (phone, try #require(watch.restUntil))
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone == watch && phone.restUntil == until)
    let before = phone
    phone.skipRest(at: now + 120)
    watch.merge(phone)
    phone.merge(before)
    #expect(phone == watch && phone.restUntil == nil)
  }
  @Test func aRestThatWasSkippedDoesNotComeBack() {
    var phone = Log().next(in: byID, now: now)
    phone.log(kg: 20, reps: 8, left: 2, at: now + 10)
    var watch = phone
    watch.log(kg: 20, reps: 8, left: 2, at: now + 110)
    let resting = watch
    watch.skipRest(at: now + 115)
    // The iPhone has not heard of the second set, and skips the rest after the first.
    phone.skipRest(at: now + 120)
    var direct = phone
    direct.merge(watch)
    phone.merge(resting)
    #expect(phone.restUntil == resting.restUntil)
    phone.merge(watch)
    #expect(phone == direct && phone.restUntil == nil)
    // An older copy comes late.
    phone.merge(resting)
    #expect(phone.restUntil == nil)
  }
  @Test func aPlaceKeepsWhatWasChangedOnEach() {
    var phone = Log()
    phone.save(.gym, at: now)
    var watch = phone
    var place = Spot.gym
    place.name = "Work"
    place.has = ["dumbbell"]
    phone.save(place, at: now + 5)
    place = .gym
    place.selectedMachines = ["leg-press": UUID()]
    watch.save(place, at: now + 9)
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone.places == watch.places)
    let both = phone.places?.first
    #expect(both?.name == "Work" && both?.has == ["dumbbell"])
    #expect(both?.selectedMachines == place.selectedMachines)
  }
  @Test func aSessionEndedOnBothAsksOnce() {
    let id = UUID()
    let kind = Change.Kind.easyWeek(until: now)
    var phone = Log(changes: [Change(id: id, date: now + 5, kind: kind)])
    var watch = Log(changes: [Change(id: id, date: now, kind: .easyWeek(until: now + 9))])
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone.changes.count == 1 && phone.changes == watch.changes)
  }
  private func workout() throws -> Workout {
    var workout = Log().next(in: byID, now: now)
    workout.entries = [try #require(workout.entries.first { $0.lift.way != .stretch })]
    return workout
  }
  @Test func painThatLeavesNothingEndsTheSessionAndWhatWasUndoneStaysSo() throws {
    var phone = Log(active: try workout())
    let part = try #require(phone.active?.current.lift.main.first)
    phone.active?.log(kg: 20, reps: 8, left: 2, at: now + 1)
    let before = phone
    phone.active?.undo(at: now + 2)
    for var watch in [before, phone] {
      var phone = phone
      phone.hurts(Pain(part: part, level: .strong, at: now + 3))
      #expect(phone.active == nil)
      let sent = phone
      phone.merge(watch)
      watch.merge(sent)
      phone.merge(watch)
      for log in [phone, watch] {
        #expect(log.active == nil && log.workouts.isEmpty && log.undone?.count == 1)
      }
    }
  }
  /// It ends only when no set was done, so after a wrong tap the same session can be started again.
  @Test func aSessionPainEndedComesAgainWhenThePainIsGone() throws {
    var log = Log()
    log.active = log.next(in: byID, now: now)
    let before = try #require(log.active)
    let parts = Set(before.entries.flatMap(\.lift.main))
    for part in parts { log.hurts(Pain(part: part, level: .strong, at: now + 1)) }
    #expect(log.active == nil && log.workouts.isEmpty)
    for part in parts { log.hurts(Pain(part: part, level: .strong, at: now + 2, isGone: true)) }
    let again = log.next(in: byID, now: now + 3)
    #expect(again.plan == before.plan && again.entries.map(\.lift) == before.entries.map(\.lift))
  }
  @Test func aCopyWithoutExercisesMeetsASetThatWasUndone() throws {
    var old = try workout()
    old.log(kg: 20, reps: 8, left: 2, at: now + 1)
    old.undo(at: now + 2)
    var empty = old
    (empty.entries, empty.at, empty.changed) = ([], 0, now + 3)
    let sent = empty
    empty.merge(old)
    old.merge(sent)
    #expect(empty == old && empty.isOver && empty.undone.count == 1)
  }
  @Test func aForgottenSessionDoesNotTakeOver() throws {
    /// Whether two sets so long ago go on, against one now.
    func goesOn(hours: Double) throws -> Bool {
      var watch = Log(active: try workout())
      var phone = Log(active: try workout())
      let id = watch.active?.id
      for minute in [0.0, 2] {
        watch.active?.log(kg: 20, reps: 8, left: 2, at: now + minute * 60 - hours * 3600)
      }
      phone.active?.log(kg: 20, reps: 8, left: 2, at: now + 120)
      let sent = phone
      phone.merge(watch)
      watch.merge(sent)
      #expect(phone.active == watch.active && phone.otherSessions == watch.otherSessions)
      #expect(phone.otherSessions?.count == 1)
      return phone.active?.id == id
    }
    #expect(try goesOn(hours: 2.9))
    #expect(try !goesOn(hours: 3.1))
    #expect(try !goesOn(hours: 5 * 24))
  }
  @Test func painsAreInTheSameOrderOnBoth() {
    var phone = Log()
    phone.hurts(Pain(part: "chest", level: .mild, at: now))
    phone.hurts(Pain(part: "knees", level: .mild, at: now + 1))
    var watch = phone
    watch.hurts(Pain(part: "chest", level: .strong, at: now + 2))
    phone.merge(watch)
    #expect(phone.pains == watch.pains)
  }
  @Test func bothStandOnTheSameExerciseWhenChangedAtTheSameTime() throws {
    var phone = Log(active: Log().next(in: byID, now: now))
    var watch = phone
    watch.active?.at = 1
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone.active == watch.active)
  }
  @Test func aSessionThatIsRemovedStaysAwayAndCanComeBack() throws {
    var phone = Log(active: Log().next(in: byID, now: now))
    for minute in 1...4 {
      let target = try #require(phone.active?.target)
      phone.active?.log(kg: target.kg, reps: target.reps, left: 2, at: now + Double(minute) * 60)
    }
    phone.end(at: now + 300, in: [])
    var watch = phone
    let (stale, session) = (phone, try #require(phone.workouts.first))
    phone.remove(from: session.id, at: now + 400)
    #expect(phone.workouts.isEmpty)
    phone.merge(stale)
    watch.merge(phone)
    #expect(phone.workouts.isEmpty && watch.workouts.isEmpty)
    phone.bringBack(session, at: now + 500)
    let kept = try #require(phone.workouts.first)
    #expect(kept.entries.map(\.lift) == session.entries.map(\.lift))
    #expect(kept.entries.map(\.working.count) == session.entries.map(\.working.count))
    watch.merge(phone)
    phone.merge(watch)
    phone.merge(stale)
    #expect(watch.workouts == phone.workouts && phone.workouts.first?.sets == session.sets)
  }
  @Test func undoHoursLaterDoesNotMakeASessionLonger() throws {
    var log = Log(active: Log().next(in: byID, now: now))
    for minute in 1...3 {
      let target = try #require(log.active?.target)
      log.active?.log(kg: target.kg, reps: target.reps, left: 2, at: now + Double(minute) * 60)
    }
    let before = try #require(log.active)
    let key = try #require(before.entries.flatMap(\.done).first?.key)
    log.remove([key], from: before.id, at: now + 200)
    log.end(at: now + 300, in: [])
    log.bringBack(before, at: now + 6 * 3600)
    #expect(log.workouts.map(\.ended) == [now + 300] && log.workouts.first?.hasSets == true)
  }
  @Test func aSetThatIsRemovedAndComesBackIsWhereItWas() throws {
    var log = Log(active: Log().next(in: byID, now: now))
    for minute in 1...3 {
      let target = try #require(log.active?.target)
      log.active?.log(kg: target.kg, reps: target.reps, left: 2, at: now + Double(minute) * 60)
    }
    let before = try #require(log.active)
    let key = try #require(before.entries.flatMap(\.done).first?.key)
    log.remove([key], from: before.id, at: now + 200)
    #expect(log.active?.entries.flatMap(\.done).contains { $0.key == key } == false)
    log.active?.skipRest(at: now + 210)
    log.bringBack(before, at: now + 220)
    #expect(
      log.active?.entries.map { $0.done.map(\.key) } == before.entries.map { $0.done.map(\.key) })
    #expect(log.active?.restUntil == nil)
  }
}
