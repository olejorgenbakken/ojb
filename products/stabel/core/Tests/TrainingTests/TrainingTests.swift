import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let day: TimeInterval = 86_400
private let library: [Exercise] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  return try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
}()
private let byID = Dictionary(uniqueKeysWithValues: library.map { ($0.id, $0) })
private let bench = Lift(byID["barbell-bench-press"]!)
private let raise = Lift(byID["dumbbell-lateral-raise"]!)

/// Once a week for 16 weeks and a day, the last three days ago.
private let weekly = (0...16).map { 115 - 7 * Double($0) }
private func did(_ sets: [(Double, Int, Int)], daysAgo: Double = 5) -> Exposure {
  let date = now - daysAgo * day
  return Exposure(date: date, sets: sets.map { Done(kg: $0.0, reps: $0.1, left: $0.2, at: date) })
}

@Suite struct WithoutAWeight {
  private let push = Lift(byID["close-grip-push-up"]!)
  private func did(_ reps: Int, kg: Double = 0, daysAgo: Double) -> Exposure {
    let date = now - daysAgo * day
    return Exposure(
      date: date, sets: [Done(kg: kg, reps: reps, left: 2, at: date)], body: push.body)
  }
  @Test func theRepetitionsGoOnPastTheRange() {
    let high = push.reps.upperBound
    let start = Coach.start(push, [did(high + 3, daysAgo: 3)], now: now)
    #expect(start.kg == 0 && start.reps == high + 4 && start.reason == .moreReps)
    let next = Coach.next(push, after: Done(kg: 0, reps: high + 3, left: 2, at: now))
    #expect(next.kg == 0 && next.reps == high + 3)
    // A weight that has been chosen is still added to.
    #expect(Coach.start(push, [did(high, kg: 10, daysAgo: 3)], now: now).kg > 10)
  }
  @Test func standingStillAndTirednessAreSeen() {
    #expect(Coach.standsStill(weekly.map { did(15, daysAgo: $0) }))
    #expect(
      !Coach.standsStill(weekly.enumerated().map { did(8 + $0 / 3, daysAgo: $1) }))
    let tired = [did(15, daysAgo: 10), did(15, daysAgo: 6), did(12, daysAgo: 2)]
    #expect(Coach.needsEasyWeek(Array(repeating: tired, count: 4), now: now))
  }
  @Test func aWeightCountsOnTopOfTheBody() {
    #expect(did(10, kg: 10, daysAgo: 1).strength > did(10, daysAgo: 1).strength)
    #expect(abs(did(10, daysAgo: 1).best - 12) < 0.001)
    var log = Log()
    log.workouts = [
      Workout(
        name: "Test", plan: 0, began: now, changed: now,
        entries: [
          .init(
            lift: push, sets: 1,
            start: .init(kg: 0, reps: 10, isFirst: false, warmups: 0, gain: 0),
            done: [Done(kg: 0, reps: 10, left: 2, at: now)])
        ])
    ]
    #expect(log.history(of: push.id).last!.strength > 0)
  }
}

@Suite struct UnknownLeft {
  private let low = bench.reps.lowerBound
  private let high = bench.reps.upperBound
  private func times(_ reps: [Int], left: [Int?], daysAgo: [Double]) -> [Exposure] {
    zip(zip(reps, left), daysAgo).map {
      let date = now - $1 * day
      return Exposure(date: date, sets: [Done(kg: 80, reps: $0.0, left: $0.1, at: date)])
    }
  }
  private func start(_ reps: [Int], _ left: Int? = nil) -> Target {
    let date = now - 5 * day
    var sets = reps.map { Done(kg: 80, reps: $0, left: 2, at: date) }
    sets[0].left = left
    return Coach.start(bench, [Exposure(date: date, sets: sets)], now: now)
  }
  @Test func theNextSetOnlyChangesWellOutsideTheRange() {
    let next = { (reps: Int) in
      Coach.next(bench, after: Done(kg: 80, reps: reps, left: nil, at: now), isFirst: true)
    }
    #expect(next(high + 2).kg == 80 + bench.step)
    for reps in (low - 1)...(high + 1) {
      #expect(next(reps) == Target(kg: 80, reps: min(max(reps, low), high), reason: .same))
    }
    #expect(next(low - 2).kg < 80 && next(low - 2).reps == low)
  }
  @Test func theNextTimeFollowsTheRepetitionsDone() {
    #expect(start([high, high]).kg == 80 + bench.step)
    #expect(start([high, high - 1]) == Target(kg: 80, reps: high, reason: .moreReps))
    #expect(start([low, low - 1]) == Target(kg: 80, reps: low, reason: .same))
    #expect(start([low - 1, low - 1]).kg < 80)
  }
  @Test func aLargeStepWaitsForMoreRepetitions() {
    let date = now - 5 * day
    let light = Done(kg: raise.lightest, reps: raise.reps.upperBound, left: nil, at: date)
    let start = Coach.start(raise, [Exposure(date: date, sets: [light])], now: now)
    #expect(start.kg == light.kg && start.reps == light.reps + 1)
  }
  @Test func noAnswerDoesNotLookLikeLessStrength() {
    let tired = times([8, 8, 8], left: [3, 3, nil], daysAgo: [10, 6, 2])
    #expect(!Coach.needsEasyWeek(Array(repeating: tired, count: 4), now: now))
    let weaker = times([10, 10, 8], left: [3, 3, nil], daysAgo: [10, 6, 2])
    #expect(Coach.needsEasyWeek(Array(repeating: weaker, count: 4), now: now))
    #expect(Set(tired.comparable.map(\.strength)).count == 1)
    let count = weekly.count
    let one = times(
      (0..<count).map { 8 + $0 / 4 }, left: [4] + Array(repeating: nil, count: count - 1),
      daysAgo: weekly)
    #expect(!Coach.standsStill(one))
    let two = times(
      Array(repeating: 8, count: count), left: [nil] + Array(repeating: 3, count: count - 1),
      daysAgo: weekly)
    #expect(Coach.standsStill(two))
  }
  @Test func itIsKeptInTheFileAndAnOlderVersionStillReadsIt() throws {
    struct Older: Decodable { var left: Int }
    let set = Done(kg: 80, reps: 8, left: nil, at: now)
    let data = try JSONEncoder().encode(set)
    #expect(try JSONDecoder().decode(Older.self, from: data).left == 0)
    #expect(try JSONDecoder().decode(Done.self, from: data) == set)
    let old = Data(#"{"kg":80,"reps":8,"left":0,"at":0,"isWarmup":false}"#.utf8)
    #expect(try JSONDecoder().decode(Done.self, from: old).left == 0)
    #expect(set.version != Done(kg: 80, reps: 8, left: 0, at: now).version)
  }
}

@Suite struct LoggingEditsAndSync {
  private func workout(_ set: Done) -> Workout {
    Workout(
      name: "Test", plan: 0, began: now, changed: now,
      entries: [
        .init(
          lift: bench, sets: 3,
          start: .init(kg: 80, reps: 8, isFirst: false, warmups: 0, gain: 0), done: [set])
      ])
  }
  private var set: Done {
    Done(kg: 80, reps: 8, left: 2, at: now, id: UUID(), revision: UUID())
  }
  @Test func imperialStepsKeepTheirExactPhysicalWeight() throws {
    let unit = WeightUnit.lb
    #expect(abs(unit.kilograms(45) - 20.41165665) < 0.000_000_1)
    let weights = Weights(
      from: unit.kilograms(10), to: unit.kilograms(100),
      step: unit.kilograms(10))
    #expect(abs(unit.value(weights.floor(unit.kilograms(20))) - 20) < 0.000_001)
    #expect(abs(unit.value(weights.floor(unit.kilograms(29))) - 20) < 0.000_001)
    var saved = set
    saved.revise(kg: unit.kilograms(20), reps: 12, left: 4, value: 20, unit: unit)
    let read = try JSONDecoder().decode(Done.self, from: JSONEncoder().encode(saved))
    #expect(read.enteredWeight == 20 && read.unit == .lb && read.kg == unit.kilograms(20))
  }
  @Test func independentSetsMergeWithoutLosingEither() {
    let first = set
    var phone = workout(first)
    var watch = phone
    phone.log(kg: 82.5, reps: 8, left: 2, at: now + 60)
    watch.log(kg: 80, reps: 9, left: 2, at: now + 61)
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone == watch && phone.current.done.count == 3)
    let once = phone
    phone.merge(watch)
    #expect(phone == once)
  }
  @Test func anUnknownNumberLeftSurvivesCorrectionAndConflict() throws {
    var log = Log(workouts: [workout(set)])
    log.workouts[0].ended = now + 120
    let id = log.workouts[0].id
    var watch = log.workouts[0]
    let before = log.workouts[0].current.done[0]
    let corrected = log.correct(
      workout: id, entry: 0, set: before.key, version: before.version,
      value: 80, unit: .kg, reps: 8, left: nil, now: now + 121)
    #expect(corrected)
    let unknown = log.workouts[0].current.done[0]
    #expect(unknown.left == nil && unknown.merged(with: before) == unknown)
    var other = before
    other.revise(kg: 80, reps: 8, left: 0, value: 80, unit: .kg)
    watch.entries[0].done = [other]
    log.workouts[0].merge(watch)
    #expect(log.workouts[0].current.done[0].alternatives?.count == 2)
    let resolved = log.resolve(
      workout: id, entry: 0, key: before.key, choice: unknown.version, now: now + 122)
    #expect(resolved)
    #expect(log.workouts[0].current.done[0].left == nil)
  }
  @Test func conflictsUseOneConservativeSetUntilResolved() {
    let original = set
    var phone = original
    var watch = original
    phone.revise(kg: 85, reps: 8, left: 2, value: 85, unit: .kg)
    watch.revise(kg: 75, reps: 8, left: 2, value: 75, unit: .kg)
    let merged = phone.merged(with: watch)
    #expect(merged.kg == 75 && merged.alternatives?.count == 2)
    #expect(merged == watch.merged(with: phone))
    var log = Log(workouts: [workout(merged)])
    log.workouts[0].ended = now + 120
    let resolved = log.resolve(
      workout: log.workouts[0].id, entry: 0, key: merged.key,
      choice: phone.version, now: now + 121)
    #expect(resolved)
    let chosen = log.workouts[0].current.done[0]
    #expect(chosen.kg == 85 && chosen.alternatives == nil)
    #expect(chosen.merged(with: watch) == chosen)
    #expect(chosen.merged(with: original) == chosen)
  }
  @Test func theLighterVersionIsShownWhenTheBodyIsLifted() {
    let push = Lift(byID["close-grip-push-up"]!)
    let versions = [(0.0, 12, 8), (0, 8, 12), (5, 5, 14)]
    for (kg, fewer, more) in versions {
      for _ in 0..<8 {
        var phone = workout(set)
        phone.entries[0].lift = push
        var watch = phone
        // With a weight on, more repetitions without it can still be the most.
        phone.entries[0].done[0].revise(kg: kg, reps: fewer, left: 2, value: kg, unit: .kg)
        watch.entries[0].done[0].revise(kg: 0, reps: more, left: 2, value: 0, unit: .kg)
        phone.merge(watch)
        #expect(phone.current.done[0].reps == min(fewer, more))
      }
    }
  }
  @Test func undoDoesNotResurrectAndConcurrentCorrectionIsKept() {
    let original = set
    var phone = workout(original)
    let old = phone
    phone.undo(at: now + 1)
    phone.merge(old)
    #expect(phone.current.done.isEmpty && phone.current.removed?.count == 1)
    var watch = old
    watch.entries[0].done[0].revise(kg: 85, reps: 9, left: 1, value: 85, unit: .kg)
    phone.merge(watch)
    #expect(phone.current.done.count == 1 && phone.current.done[0].alternatives?.count == 2)
  }
  @Test func correctionKeepsMetadataRestAndCursor() {
    var original = set
    original.isWarmup = true
    var active = workout(original)
    active.restFrom = now
    active.restUntil = now + 120
    var log = Log(active: active)
    let corrected = log.correct(
      workout: active.id, entry: 0, set: original.key,
      version: original.version, value: 70, unit: .kg, reps: 6, left: 3, now: now + 10)
    #expect(corrected)
    #expect(log.active?.current.done[0].at == original.at)
    #expect(log.active?.current.done[0].isWarmup == true)
    #expect(log.active?.restUntil == active.restUntil && log.active?.at == active.at)
    let stale = log.correct(
      workout: active.id, entry: 0, set: original.key,
      version: original.version, value: 80, unit: .kg, reps: 8, left: 2, now: now + 11)
    #expect(!stale)
  }
  @Test func equipmentHistoriesAndLegacyAssociationStaySeparate() {
    let exercise = library.first { $0.load == "machine" }!
    var spot = Spot.gym
    var a = Apparatus(
      name: "A", exercise: exercise.id, unit: .lb,
      weights: .init(from: 10, to: 100, step: 10), changed: now)
    let b = Apparatus(
      name: "B", exercise: exercise.id, unit: .kg,
      weights: .init(from: 5, to: 100, step: 5), changed: now)
    spot.machines = [a, b]
    spot.selectedMachines = [exercise.id: a.id]
    let lift = spot.lift(exercise)
    var trained = workout(set)
    trained.entries[0].lift = lift
    trained.entries[0].done = [
      Done(kg: 20, reps: 10, left: 2, at: now, machine: a),
      Done(kg: 60, reps: 10, left: 2, at: now + 1, machine: b),
      Done(kg: 40, reps: 10, left: 2, at: now + 2),
    ]
    var log = Log(workouts: [trained], places: [spot])
    #expect(log.history(for: lift).last?.sets.count == 1)
    a.linksOldSets = true
    log.places?[0].machines = [a, b]
    #expect(log.history(for: lift).last?.sets.count == 2)
    a.linksOldSets = false
    log.places?[0].machines = [a, b]
    #expect(log.history(for: lift).last?.sets.count == 1)
    #expect(log.workouts[0].current.done.last?.machine == nil)
  }
  @Test func aRemovedMachineIsGoneOnBothDevicesAndItsSetsAreKept() {
    let exercise = library.first { $0.load == "machine" }!
    let machine = Apparatus(
      name: "A", exercise: exercise.id, unit: .lb,
      weights: .init(from: 10, to: 100, step: 10), changed: now)
    var spot = Spot.gym
    (spot.machines, spot.selectedMachines) = ([machine], [exercise.id: machine.id])
    let lift = spot.lift(exercise)
    var trained = workout(set)
    trained.entries[0].lift = lift
    trained.entries[0].done = [Done(kg: 20, reps: 10, left: 2, at: now, machine: machine)]
    var log = Log(workouts: [trained], places: [spot])
    let other = log
    spot.remove(machine, at: now + 1)
    log.save(spot, at: now + 1)
    #expect(log.spot.machinery.isEmpty && log.spot.lift(exercise).machine == nil)
    #expect(log.history(for: lift).last?.sets.count == 1)
    var synced = other
    synced.merge(log)
    #expect(synced.spot.machinery.isEmpty)
    // Undo comes last, and is what counts.
    spot.put(machine, at: now + 2)
    log.save(spot, at: now + 2)
    synced.merge(log)
    #expect(synced.spot.machinery.map(\.name) == ["A"])
  }
  @Test func anotherMachineIsLighterAfterABreakAndWithPain() {
    let exercise = byID["machine-chest-press"]!
    let machines = ["A", "B"].map {
      Apparatus(
        name: $0, exercise: exercise.id, unit: .kg,
        weights: .init(from: 5, to: 200, step: 5), changed: now)
    }
    /// The start on one of the machines, or on none, after sets on them so many days ago.
    func start(
      on machine: Int?, after sets: [(machine: Int, kg: Double, days: Double)],
      _ change: (inout Log) -> Void = { _ in }
    ) -> Double {
      var spot = Spot.gym
      spot.machines = machines
      func lift(_ machine: Int?) -> Lift {
        spot.selectedMachines = machine.map { [exercise.id: machines[$0].id] } ?? [:]
        return spot.lift(exercise)
      }
      var log = Log(places: [spot])
      log.workouts = sets.map { set in
        let date = now - set.days * day
        var trained = workout(
          Done(kg: set.kg, reps: 10, left: 2, at: date, machine: machines[set.machine]))
        trained.id = UUID()
        trained.began = date
        trained.entries[0].lift = lift(set.machine)
        return trained
      }
      change(&log)
      return log.start(lift(machine), now: now).kg
    }
    for other in [1, nil] {
      let kilos = [10.0, 30, 100, 400].map { start(on: other, after: [(0, 100, $0)]) }
      #expect(kilos[0] > kilos[1] && kilos[1] > kilos[2] && kilos[2] > kilos[3])
      #expect(kilos[0] <= 90 && kilos[3] <= 65)
      let hurt = start(on: other, after: [(0, 100, 10)]) {
        $0.hurts(Pain(part: "chest", level: .mild, at: now))
      }
      #expect(hurt < kilos[0])
    }
    // Kept up on the other machine, and after a long break with only a little since.
    #expect(start(on: 0, after: [(0, 100, 30), (1, 80, 15), (1, 80, 5)]) == 100)
    #expect(start(on: 0, after: [(0, 100, 800), (1, 40, 5)]) == 70)
  }
  @Test func coarseImperialStepsAdjustEasyWeekRepetitions() {
    let machine = Apparatus(
      name: "Bench", exercise: bench.id, unit: .lb,
      weights: .init(from: 10, to: 100, step: 10), changed: now)
    var spot = Spot.gym
    spot.machines = [machine]
    spot.selectedMachines = [bench.id: machine.id]
    let lift = spot.lift(byID[bench.id]!)
    var previous = workout(
      Done(
        kg: WeightUnit.lb.kilograms(30), reps: 8, left: 2,
        at: now - day, machine: machine, enteredWeight: 30, unit: .lb))
    previous.began = now - day
    previous.entries[0].lift = lift
    let easy = Change(date: now - day, kind: .easyWeek(until: now + day), answer: .yes)
    let log = Log(workouts: [previous], changes: [easy], places: [spot])
    let start = log.start(lift, now: now)
    #expect(abs(WeightUnit.lb.value(start.kg) - 20) < 0.000_001)
    #expect(start.reps > lift.reps.lowerBound)
    let warmups = Coach.warmup(lift, to: start.kg)
    #expect(Set(warmups.map(\.kg)).count == warmups.count)
    #expect(warmups.allSatisfy { $0.kg < start.kg && $0.kg >= lift.lightest })
  }
  @Test func aLateSetIsRetainedAndReplayChangesNothing() {
    var live = workout(set)
    var finished = live
    finished.ended = now + 10
    finished.changed = now + 10
    live.log(kg: 80, reps: 8, left: 2, at: now + 11)
    var log = Log(workouts: [finished])
    log.merge(Log(active: live))
    #expect(log.active == nil && log.workouts[0].ended == now + 11)
    #expect(log.workouts[0].current.done.count == 2)
    let first = log
    log.merge(Log(active: live))
    #expect(log == first)
  }
  @Test func finishedCorrectionDoesNotDecideAgain() {
    let original = set
    var finished = workout(original)
    finished.ended = now + 10
    var log = Log(workouts: [finished])
    let changed = log.correct(
      workout: finished.id, entry: 0, set: original.key,
      version: original.version, value: 90, unit: .kg, reps: 10, left: 2, now: now + day)
    #expect(changed && log.changes.isEmpty)
    #expect(log.workouts[0].ended == finished.ended)
    #expect(log.workouts[0].gains(after: log).isEmpty)
  }
  @Test func olderFilesStillDecode() throws {
    let old = """
      {"kg":80,"reps":8,"left":2,"at":0,"isWarmup":false}
      """
    let set = try JSONDecoder().decode(Done.self, from: Data(old.utf8))
    #expect(set.id == nil && set.machine == nil && set.unit == nil)
    var corrected = set
    corrected.revise(kg: 85, reps: 8, left: 2, value: 85, unit: .kg)
    #expect(corrected.key == set.key && corrected.merged(with: set) == corrected)
  }
  @Test func ofTwoSessionsTheOneWithMostSetsGoesOnAndTheOtherWaits() throws {
    var phone = Log(active: workout(set))
    var watch = Log(active: workout(set))
    phone.active?.log(kg: 80, reps: 8, left: 2, at: now + 90)
    let phoneID = try #require(phone.active?.id)
    let watchID = try #require(watch.active?.id)
    func meet() {
      let sent = phone
      phone.merge(watch)
      watch.merge(sent)
    }
    meet()
    for log in [phone, watch] {
      #expect(log.active?.id == phoneID && log.otherSessions?.map(\.id) == [watchID])
      #expect(log.active?.sets == 2 && log.otherSessions?.first?.sets == 1 && log.workouts.isEmpty)
    }
    // The one that waits is not lost when the other ends, and does not start by itself.
    phone.end(at: now + 200, in: [])
    meet()
    for log in [phone, watch] {
      #expect(log.active == nil && log.otherSessions?.map(\.id) == [watchID])
    }
  }
  @Test func setsAreKeptWhenTheSessionEndsWhereTheyHadNotCome() throws {
    // The one that was away has the session going on, or has started another since.
    for isWaiting in [false, true] {
      let logged = set
      var watch = Log(active: workout(logged))
      var phone = watch
      phone.active?.entries[0].done = []
      phone.end(at: now + 60, in: [])
      #expect(phone.workouts.isEmpty)
      if isWaiting {
        watch.otherSessions = [try #require(watch.active)]
        watch.active = nil
      }
      let sent = phone
      phone.merge(watch)
      watch.merge(sent)
      for log in [phone, watch] {
        #expect(log.active == nil && log.otherSessions == nil)
        #expect(log.workouts.flatMap(\.entries).flatMap(\.done).map(\.key) == [logged.key])
        #expect(log.workouts.allSatisfy { $0.ended != nil })
      }
      #expect(phone.workouts == watch.workouts)
      let first = phone
      phone.merge(watch)
      #expect(phone == first)
    }
  }
  /// Three exercises without a set.
  private var three: Workout {
    var workout = workout(set)
    workout.entries[0].done = []
    for lift in [raise, Lift(library.first { ![bench.id, raise.id].contains($0.id) }!)] {
      var entry = workout.entries[0]
      entry.lift = lift
      workout.entries.append(entry)
    }
    workout.at = 0
    return workout
  }
  @Test func anotherExerciseCanComeFirst() {
    var workout = three
    workout.log(kg: 10, reps: 8, left: 2, at: now)
    let until = workout.restUntil
    workout.go(to: workout.entries[2], at: now + 1)
    // The rest after the last set goes on.
    #expect(workout.at == 2 && until != nil && workout.restUntil == until)
    for _ in 0..<workout.entries[2].sets {
      workout.log(kg: 10, reps: 8, left: 2, at: now + 2)
    }
    #expect(workout.entries[2].isDone && workout.at == 0)
    workout.go(to: workout.entries[2], at: now + 3)
    #expect(workout.at == 0)
  }
  @Test func anExerciseThatWasLeftOutStaysOutAndCanComeBack() {
    let old = three
    var workout = old
    workout.leaveOut(old.entries[1], at: now + 1)
    #expect(workout.entries.map(\.lift) == [old.entries[0].lift, old.entries[2].lift])
    workout.merge(old)
    #expect(workout.entries.count == 2)
    var back = workout
    back.bringBack(old.entries[1], to: 1, at: now + 2)
    back.merge(workout)
    #expect(back.entries == old.entries && back.at == 0)
    // The last one with something left is not left out.
    workout.leaveOut(old.entries[0], at: now + 3)
    #expect(workout.current.lift == old.entries[2].lift)
    workout.leaveOut(old.entries[2], at: now + 4)
    #expect(workout.entries.count == 1 && workout.minutesLeft == workout.minutes)
  }
  @Test func aWarmupDoesNotBringBackWhatWasLeftOut() {
    var old = three
    var warmup = set
    warmup.isWarmup = true
    old.entries[1].done = [warmup]
    var workout = old
    workout.leaveOut(old.entries[1], at: now + 1)
    workout.merge(old)
    #expect(workout.entries.allSatisfy { $0.lift != old.entries[1].lift || $0.sets == 0 })
    #expect(workout.undoneCount == 2)
  }
  @Test func aForgottenSessionEndsAtTheLastSet() throws {
    let last = try #require(workout(set).entries[0].done.last?.at)
    var log = Log(active: workout(set))
    log.active?.changed = last
    let unended = log
    let early = log.endForgotten(at: last + 11 * 3600, in: [])
    #expect(!early && log.active != nil)
    let late = log.endForgotten(at: last + 13 * 3600, in: [])
    #expect(late && log.active == nil)
    #expect(log.workouts.map(\.ended) == [last])
    // The other ends it too, and it is still one.
    var other = unended
    _ = other.endForgotten(at: last + 20 * 3600, in: [])
    other.merge(log)
    log.merge(unended)
    #expect(other.workouts == log.workouts && log.workouts.count == 1 && log.active == nil)
    // A new one was started where the forgotten one had ended. It does not come back to wait.
    var ahead = log
    ahead.active = three
    ahead.active?.id = UUID()
    ahead.active?.began = last + 14 * 3600
    var behind = unended
    behind.merge(ahead)
    #expect(behind.active?.id == ahead.active?.id && behind.otherSessions == nil)
    #expect(behind.workouts.count == 1)
    // One without a set leaves nothing.
    var empty = Log(active: three)
    _ = empty.endForgotten(at: now + 13 * 3600, in: [])
    #expect(empty.active == nil && empty.workouts.isEmpty)
  }
  @Test func aNewApparatusMinimumDoesNotKeepImpossiblePlannedReps() {
    let exercise = library.first { $0.load == "machine" }!
    let machine = Apparatus(
      name: "Heavy minimum", exercise: exercise.id, unit: .kg,
      weights: .init(from: 100, to: 200, step: 5), changed: now)
    var spot = Spot.gym
    spot.machines = [machine]
    spot.selectedMachines = [exercise.id: machine.id]
    let log = Log(places: [spot])
    let start = log.start(spot.lift(exercise), now: now)
    #expect(start.kg == 100 && start.reps == 1 && start.tooHeavy == true)
  }
  @Test func removedEmptyExercisesAndSwapsStayRemoved() {
    var latest = workout(set)
    var unused = latest.entries[0]
    unused.done = []
    unused.lift = raise
    latest.entries.append(unused)
    let old = latest
    latest.leaveOut(at: now + 1) { $0.id == raise.id }
    latest.merge(old)
    #expect(latest.entries.count == 1)
    var swapped = old
    swapped.entries[1].lift = bench
    swapped.entries[1].replaced = raise.id
    swapped.changed = now + 1
    swapped.merge(old)
    #expect(swapped.entries.count == 2 && swapped.entries[1].replaced == raise.id)
  }
  @Test func differentWaysDoNotDuplicateSetsOnMerge() {
    var latest = workout(set)
    var otherWay = latest.entries[0]
    otherWay.lift.way = .fast
    otherWay.done = [set]
    latest.entries.append(otherWay)
    let original = latest
    latest.merge(original)
    #expect(latest == original)
  }
  @Test func apparatusNeverAddsWeightToStretchingOrRestoresFullSpeedWeight() {
    let exercise = library.first { $0.load == "machine" }!
    let machine = Apparatus(
      name: "Machine", exercise: exercise.id, unit: .kg,
      weights: .init(from: 5, to: 200, step: 5), changed: now)
    var spot = Spot.gym
    spot.machines = [machine]
    spot.selectedMachines = [exercise.id: machine.id]
    var trained = workout(Done(kg: 100, reps: 10, left: 2, at: now - 30 * day, machine: machine))
    trained.began = now - 30 * day
    trained.entries[0].lift = spot.lift(exercise)
    var recent = trained
    recent.id = UUID()
    recent.began = now - day
    recent.entries[0].done[0].machine = nil
    let easy = Change(date: now - day, kind: .easyWeek(until: now + day), answer: .yes)
    let log = Log(workouts: [trained, recent], changes: [easy], places: [spot])
    let stretched = log.start(spot.lift(exercise, .stretch), now: now)
    #expect(stretched.kg == 0 && stretched.reps == 60)
    let fast = log.start(spot.lift(exercise, .fast), now: now)
    #expect(fast.kg < 90)
    var unknown = spot.lift(exercise)
    unknown.machine = nil
    #expect(log.start(unknown, now: now).kg > unknown.opening)
    trained.entries[0].lift.way = .fast
    let fastOnly = Log(workouts: [trained], places: [spot])
    let empty = Log(places: [spot])
    #expect(
      fastOnly.start(spot.lift(exercise), now: now).kg
        == empty.start(spot.lift(exercise), now: now).kg)
  }
}

@Suite struct NextWeight {
  @Test func goesUpWhenEverySetReachedTheTop() {
    let target = Coach.start(bench, [did([(80, 8, 2), (80, 8, 1)])], now: now)
    #expect(target.kg == 82.5)
    #expect(target.reason == .up(2.5))
  }
  @Test func oneSetThatFailedKeepsTheWeight() {
    let target = Coach.start(bench, [did([(80, 8, 2), (80, 8, 0)])], now: now)
    #expect(target == Target(kg: 80, reps: 8, reason: .same))
  }
  @Test func addsARepetitionFirst() {
    let target = Coach.start(bench, [did([(80, 6, 2), (80, 6, 3)])], now: now)
    #expect(target == Target(kg: 80, reps: 7, reason: .moreReps))
  }
  @Test func goesDownWhenItWasTooHeavy() {
    let target = Coach.start(bench, [did([(100, 4, 0), (100, 3, 0)])], now: now)
    #expect(target == Target(kg: 95, reps: 5, reason: .down(5)))
    // Far off is put right at once, and not five per cent at a time.
    let next = Coach.next(raise, after: Done(kg: 20, reps: 1, left: 0, at: now))
    #expect(next == Target(kg: 14, reps: 10, reason: .down(6)))
  }
  @Test func lightDumbbellsGetRepetitionsUntilTheNextPairIsWithinReach() {
    let target = Coach.start(raise, [did([(6, 15, 1), (6, 15, 1)])], now: now)
    #expect(target == Target(kg: 6, reps: 16, reason: .moreReps))
  }
  @Test func startsLighterAfterALongBreak() {
    let target = Coach.start(bench, [did([(80, 8, 2)], daysAgo: 30)], now: now)
    #expect(target == Target(kg: 70, reps: 5, reason: .away))
  }
  @Test(arguments: [
    (21.0, 80.0), (22, 70), (90, 70), (92, 62.5), (365, 62.5), (366, 55), (1_900, 20),
  ])
  func theLongerTheBreakTheLighter(days: Double, kg: Double) {
    #expect(Coach.start(bench, [did([(80, 6, 2)], daysAgo: days)], now: now).kg == kg)
    let hurt = Coach.start(bench, [did([(80, 6, 2)], daysAgo: days)], now: now, isEasy: true)
    #expect(hurt.kg == min(kg, 70))
    // For someone who lifts little, a new exercise would start heavier.
    #expect(Coach.start(raise, [did([(4, 12, 2)], daysAgo: 1_900)], now: now).kg == 2)
  }
  @Test func aLightWeightIsLighterWhenItShouldBe() {
    for kg in [4.0, 6, 8, 10] {
      let easy = Coach.start(raise, [did([(kg, 12, 2)])], now: now, isEasy: true)
      #expect(easy == Target(kg: kg - 2, reps: 10, reason: .easy))
    }
  }
  @Test func aBreakIsNotTiredness() {
    let before = [46.0, 42, 38].map { did([(80, 8, 2)], daysAgo: $0) }
    let back = before + [did([(70, 5, 2)], daysAgo: 1)]
    #expect(!Coach.needsEasyWeek(Array(repeating: back, count: 5), now: now))
    let tired = [9.0, 5].map { did([(80, 8, 2)], daysAgo: $0) } + [did([(70, 5, 2)], daysAgo: 1)]
    #expect(Coach.needsEasyWeek(Array(repeating: tired, count: 5), now: now))
  }
  @Test func aBreakIsNotStandingStill() {
    let flat = weekly.map { did([(80, 8, 2)], daysAgo: $0) }
    #expect(Coach.standsStill(flat))
    // Four weeks away in the middle.
    #expect(
      !Coach.standsStill(flat.filter { !(40...62).contains(now.timeIntervalSince($0.date) / day) }))
    #expect(Coach.standsStill([did([(90, 8, 2)], daysAgo: 160)] + flat))
  }
  @Test func anEasyWeekIsNotWhatTheNextOneIsBuiltOn() {
    var easy = did([(72.5, 5, 4)], daysAgo: 2)
    easy.isEasy = true
    #expect(Coach.start(bench, [did([(80, 6, 2)], daysAgo: 9), easy], now: now).kg == 80)
  }
  @Test func followsTheSetBefore() {
    func after(_ reps: Int, _ left: Int) -> Target {
      Coach.next(bench, after: Done(kg: 80, reps: reps, left: left, at: now))
    }
    #expect(after(8, 2) == Target(kg: 80, reps: 8, reason: .same))
    #expect(after(8, 1).reps == 7)
    #expect(after(8, 4).kg == 82.5)
    #expect(after(4, 0) == Target(kg: 75, reps: 5, reason: .down(5)))
  }
  @Test(arguments: [false, true])
  func keepsWeightWhenTheNextStepIsTooHeavy(isFirst: Bool) {
    let pound = 0.45359237
    var lift = raise
    lift.weights = Weights(from: 10 * pound, to: 100 * pound, step: 10 * pound)
    let done = Done(kg: 20 * pound, reps: 12, left: 4, at: now)

    let target = Coach.next(lift, after: done, isFirst: isFirst)

    #expect(target.kg == done.kg)
    #expect(target.reps == 14)
    #expect(target.reason == .moreReps)
  }
  @Test(arguments: [false, true])
  func permitsAOneThirdIncrease(isFirst: Bool) {
    let pound = 0.45359237
    var lift = raise
    lift.weights = Weights(from: 10 * pound, to: 100 * pound, step: 10 * pound)
    let done = Done(kg: 30 * pound, reps: 12, left: 4, at: now)

    let target = Coach.next(lift, after: done, isFirst: isFirst)

    #expect(abs(target.kg - 40 * pound) < 0.000_001)
  }
  @Test(arguments: [(100.0, 115.0), (40.0, 45.0)])
  func increasesWeightOnTheFirstExercise(kg: Double, expected: Double) {
    let done = Done(kg: kg, reps: 8, left: 4, at: now)

    #expect(Coach.next(bench, after: done, isFirst: true).kg == expected)
  }
  @Test func warmupsClimbAndStayBelow() {
    #expect(Coach.warmup(bench, to: 80).map(\.kg) == [40, 55, 67.5])
    #expect(Coach.warmup(bench, to: 25).isEmpty)
    #expect(Coach.warmup(raise, to: 80).isEmpty)
  }
}

@Suite struct Sessions {
  @Test func everyExerciseInTheProgramIsInTheLibraryAndTakesAboutAnHour() {
    var log = Log()
    for index in Program.plans(for: Aim()).indices {
      let workout = log.next(in: byID, now: now)
      #expect(workout.plan == index)
      #expect(workout.entries.count == Program.plans(for: Aim())[index].parts.count)
      #expect((45...65).contains(workout.minutes), "\(workout.name) takes \(workout.minutes)")
      log.active = workout
      log.active?.log(kg: 40, reps: 8, left: 2, at: now)
      log.end(at: now, in: library)
      if log.workouts.count <= index {
        Issue.record("\(workout.name) was not kept")
      }
    }
    #expect(log.nextPlan == 0)
  }
  @Test func aWeekGivesEveryMuscleWhatItNeedsAndChestAndArmsMost() {
    func sets(_ group: Set<String>) -> Double {
      Program.plans(for: Aim()).flatMap(\.parts).reduce(0) {
        $0 + Double($1.sets) * Lift(byID[$1.id]!).share(of: group)
      }
    }
    #expect((14...20).contains(sets(["chest"])))
    #expect((14...20).contains(sets(["biceps"])))
    #expect((14...20).contains(sets(["triceps"])))
    #expect((10...20).contains(sets(["upper-back", "trapezius"])))
    #expect((8...16).contains(sets(["quadriceps"])))
    #expect((8...16).contains(sets(["hamstring"])))
    #expect((6...14).contains(sets(["abs"])))
  }
  /// Two of them used to be done in turn, which looked like going on too early (#641).
  @Test func allSetsOfAnExerciseAreDoneBeforeTheNext() {
    var workout = Log().next(in: byID, now: now)
    var order: [String] = []
    var clock = now
    while !workout.isOver && order.count < 60 {
      order.append(workout.current.lift.id)
      let target = workout.target
      clock += 60
      workout.log(kg: target.kg, reps: target.reps, left: 2, at: clock)
    }
    #expect(workout.isOver && workout.restUntil == nil)
    let wanted = workout.entries.flatMap { Array(repeating: $0.lift.id, count: $0.done.count) }
    #expect(order == wanted)
  }
  @Test func undoTakesBackTheLastSetEvenInAnotherExercise() {
    var workout = Log().next(in: byID, now: now)
    workout.at = 2
    workout.log(kg: 12, reps: 12, left: 2, at: now)
    workout.go(to: workout.entries[3], at: now)
    workout.undo(at: now)
    #expect(workout.at == 2 && workout.current.done.isEmpty && workout.restUntil == nil)
  }
  @Test func laterKeepsTheExerciseAndGoesToTheNext() {
    var workout = Log().next(in: byID, now: now)
    var last = workout
    last.go(to: workout.entries.last!, at: now)
    let chosen = last.current.lift
    last.later(at: now)
    #expect(last.current.lift == workout.current.lift && last.entries.last?.lift == chosen)
    workout.later(at: now)
    #expect(workout.current.lift.id == "dumbbell-incline-bench-press")
    #expect(workout.entries.last?.lift.id == "barbell-bench-press")
  }
  @Test func aRestGoesOnWhateverComesNext() throws {
    var resting = Log().next(in: byID, now: now)
    resting.log(kg: 20, reps: 8, left: 2, at: now)
    let (from, until) = (try #require(resting.restFrom), try #require(resting.restUntil))
    let lift = Lift(byID["dumbbell-lateral-raise"]!)
    let (doing, last) = (resting.current, resting.entries.last!)
    let moves: [(inout Workout) -> Void] = [
      { $0.go(to: last, at: now + 5) },
      { $0.later(at: now + 5) },
      { $0.swap(to: lift, start: Log().start(lift, now: now), at: now + 5) },
      { $0.leaveOut(doing, at: now + 5) },
      { $0.leaveOut(last, at: now + 5) },
    ]
    for (index, move) in moves.enumerated() {
      var workout = resting
      move(&workout)
      #expect(workout.changed == now + 5, "Move \(index) did nothing")
      #expect(workout.restFrom == from && workout.restUntil == until, "Move \(index)")
    }
    resting.leaveOut(at: now + 5) { _ in true }
    #expect(resting.isOver && resting.restUntil == nil)
  }
  @Test func aSwapInTheMiddleKeepsWhatIsDone() {
    var workout = Log().next(in: byID, now: now)
    workout.log(kg: 20, reps: 8, left: 2, at: now)
    let other = Lift(Swap.others(for: byID["barbell-bench-press"]!, in: library)[0].exercise)
    #expect(other.load != "barbell" && other.main.contains("chest"))
    workout.swap(to: other, start: Log().start(other, now: now), at: now)
    #expect(workout.entries[0].working.count == 1 && workout.entries[0].isDone)
    #expect(workout.current.lift == other && workout.current.sets == 3)
  }
}

@Suite struct Hurting {
  private func log(_ part: String, _ level: Pain.Level) -> Log {
    Log(pains: [Pain(part: part, level: level, at: now)])
  }
  private func names(_ log: Log, plan: Int = 0, at date: Date = now) -> [String] {
    log.session(plan, in: byID, now: date).entries.map(\.lift.id)
  }
  @Test func moderatePainLeavesOutWhatTrainsItAndStrongPainWhatUsesIt() {
    #expect(names(log("deltoids", .mild)).count == 6)
    let moderate = names(log("deltoids", .moderate))
    #expect(
      !moderate.contains("dumbbell-lateral-raise") && moderate.contains("barbell-bench-press"))
    #expect(!names(log("deltoids", .strong)).contains("barbell-bench-press"))
  }
  @Test func itIsForgottenAfterAWeek() {
    #expect(names(log("deltoids", .strong), at: now + 8 * day).count == 6)
  }
  @Test func aSoreKneeMovesTheLegSessionButNotTheRest() {
    var log = log("knees", .strong)
    log.active = log.session(0, in: byID, now: now)
    log.active?.log(kg: 40, reps: 8, left: 2, at: now)
    log.end(at: now, in: library)
    #expect(!log.next(in: byID, now: now).entries.contains { $0.lift.main.contains("quadriceps") })
  }
  @Test func sayingItIsGoneTakesNothingOutAndLeavesTheWeightToday() throws {
    var log = Log.example(in: byID, until: now)
    log.active = log.next(in: byID, now: now)
    let before = try #require(log.active)
    let part = before.entries[0].lift.main[0]
    log.hurts(Pain(part: part, level: .mild, at: now))
    #expect(log.active!.entries[0].start.kg < before.entries[0].start.kg)
    log.hurts(Pain(part: part, level: .mild, at: now, isGone: true))
    #expect(log.active!.entries[0].start.kg < before.entries[0].start.kg)
    #expect(log.active!.entries.count == before.entries.count)
  }
  @Test func painInTheMiddleOfASessionKeepsTheSetsThatAreDone() {
    var log = Log()
    log.active = log.next(in: byID, now: now)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    log.hurts(Pain(part: "chest", level: .strong, at: now + 1))
    let active = log.active!
    #expect(active.entries[0].working.count == 1 && active.entries[0].isDone)
    #expect(!active.current.lift.main.contains("chest") && !active.isOver)
  }
}

@Suite struct Decisions {
  private func trained(_ kilos: [Double], says: Change.Answer = .yes) -> Log {
    var log = Log()
    for (week, kg) in kilos.enumerated() {
      let date = now - Double(kilos.count - 1 - week) * 7 * day
      for plan in Program.plans(for: Aim()).indices {
        log.active = log.next(in: byID, now: date + Double(plan) * 3600)
        guard let count = log.active?.entries.count else { continue }
        for entry in 0..<count {
          log.active?.entries[entry].done = [Done(kg: kg, reps: 8, left: 2, at: date)]
        }
        log.end(at: date, in: library)
        if says != .waiting {
          for index in log.changes.indices where log.changes[index].answer == .waiting {
            log.changes[index].answer = says
          }
        }
      }
    }
    return log
  }
  @Test func takesAnEasyWeekWhenMostIsWeaker() {
    let log = trained([80, 80, 72])
    #expect(log.isEasy(at: now + 1))
    let next = log.next(in: byID, now: now + 1)
    #expect(next.isEasy && next.entries[0].sets == 2)
  }
  @Test func swapsWhatStandsStillAndCanBeUndone() throws {
    var log = trained(Array(repeating: 80, count: 18))
    let index = try #require(
      log.changes.firstIndex { if case .swap = $0.kind { true } else { false } })
    guard case .swap(let plan, let from, let to) = log.changes[index].kind else { return }
    #expect(log.parts(of: plan).contains { $0.id == to })
    log.changes[index].answer = .no
    #expect(log.parts(of: plan).contains { $0.id == from })
    for plan in Program.plans(for: Aim()).indices {
      let ids = log.parts(of: plan).map(\.id)
      #expect(Set(ids).count == ids.count)
    }
  }
  /// Sessions of the first plan, a week apart, where an exercise is swapped by hand or not.
  private func swapping(_ swaps: [Bool], pain: Date? = nil, in places: Log = Log())
    -> (log: Log, from: String, to: String)?
  {
    var log = places
    let plan = 0
    for part in log.parts(of: plan).dropFirst() where part.way == nil {
      guard let old = byID[part.id] else { continue }
      let known = Set(log.plans.flatMap(\.parts).map(\.id))
      let others = Swap.others(for: old, in: library, without: known, at: .gym)
      // The most alike keeps the week as good.
      guard let new = others.first(where: { Set($0.exercise.main) == Set(old.main) })?.exercise
      else { continue }
      if let pain {
        log.pains = [Pain(part: old.main[0], isLeft: nil, level: .mild, at: pain, isGone: true)]
      }
      for (week, isSwapped) in swaps.enumerated() {
        let date = now - Double(swaps.count - 1 - week) * 7 * day
        log.active = log.session(plan, in: byID, now: date)
        for index in log.active!.entries.indices {
          if isSwapped, log.active!.entries[index].lift.id == old.id {
            log.active!.at = index
            log.active!.swap(to: Lift(new), start: log.start(Lift(new), now: date), at: date)
          }
          log.active!.entries[index].done = [Done(kg: 20, reps: 8, left: 2, at: date)]
        }
        log.end(at: date, in: library)
      }
      return (log, old.id, new.id)
    }
    return nil
  }
  /// Goal can be opened while a session is on, and the new week can be shorter than the old one.
  @Test func theLastSessionOfAWeekEndsAfterAGoalWithFewerSessions() throws {
    var log = Log()
    log.follow(log.fitted(Aim(goal: .size, days: 5), in: byID, now: now), at: now)
    let plan = log.plans.count - 1
    log.active = log.session(plan, in: byID, now: now)
    let target = try #require(log.active?.target)
    log.active?.log(kg: target.kg, reps: target.reps, left: 2, at: now + 60)
    log.follow(log.fitted(Aim(goal: .size, days: 2), in: byID, now: now), at: now + 120)
    #expect(log.plans.count <= plan)
    var forgotten = log
    log.end(at: now + 180, in: library)
    #expect(log.active == nil && log.workouts.count == 1)
    let hasEnded = forgotten.endForgotten(at: now + 13 * 3600, in: library)
    #expect(hasEnded && forgotten.active == nil && forgotten.workouts.count == 1)
  }
  /// With more than one place it says something about the place, and the plan stays.
  @Test func theSameSwapTwiceIsAboutThePlaceWhenThereAreMore() throws {
    var places = Log()
    places.save(.gym, at: now - 100 * day)
    places.save(.usual(.hotel), at: now - 100 * day)
    places.choose(Spot.gym.id, at: now - 100 * day)
    var (log, from, to) = try #require(swapping([false, true, true], in: places))
    let change = try #require(log.changes.last)
    #expect(change.place == Spot.gym.id && change.answer == .waiting)
    func ids() -> [String] { log.session(0, in: byID, now: now).entries.map(\.lift.id) }
    #expect(ids().contains(from))
    log.answer(change.id, .yes, at: now)
    #expect(ids().contains(to) && !ids().contains(from))
    #expect(log.parts(of: 0).contains { $0.id == from })
    log.choose(log.spots.first { $0.kind == .hotel }!.id, at: now)
    #expect(!ids().contains(to))
    log.choose(Spot.gym.id, at: now)
    log.answer(change.id, .no, at: now)
    #expect(ids().contains(from) && !ids().contains(to))
  }
  @Test func theSameSwapTwiceIsAskedAbout() throws {
    var (log, from, to) = try #require(swapping([false, true, true]))
    let change = try #require(log.changes.last)
    #expect(log.changes.count == 1 && change.isRepeated == true && change.answer == .waiting)
    #expect(change.kind == .swap(plan: 0, from: from, to: to))
    #expect(log.parts(of: 0).contains { $0.id == from })
    log.answer(change.id, .yes, at: now)
    #expect(
      log.parts(of: 0).contains { $0.id == to } && !log.parts(of: 0).contains { $0.id == from })
    log.answer(change.id, .no, at: now)
    #expect(log.parts(of: 0).contains { $0.id == from })
    let file = try JSONEncoder().encode(log)
    #expect(try JSONDecoder().decode(Log.self, from: file).changes == log.changes)
  }
  @Test func oneSwapOrAnotherReasonIsNotAskedAbout() throws {
    #expect(try #require(swapping([true])).log.changes.isEmpty)
    #expect(try #require(swapping([true, false, true])).log.changes.isEmpty)
    #expect(try #require(swapping([true, true], pain: now - 8 * day)).log.changes.isEmpty)
    #expect(try #require(swapping([true, true], pain: now - 60 * day)).log.changes.count == 1)
  }
  @Test func aRepeatedSwapIsDroppedWhenTheOldOneIsDoneAgainAndANoIsRemembered() throws {
    let dropped = try #require(swapping([true, true, false])).log
    #expect(dropped.changes.map(\.isGone) == [true])
    var (log, from, _) = try #require(swapping([true, true]))
    log.answer(log.changes[0].id, .no, at: now)
    for week in 1...3 {
      let date = now + Double(week) * 7 * day
      var again = log.workouts.last!
      (again.id, again.began, again.ended) = (UUID(), date, nil)
      #expect(again.entries.contains { $0.replaced == from })
      log.active = again
      log.end(at: date, in: library)
    }
    #expect(log.changes.count == 1)
  }
  @Test func asksOnceAndSwapsNothingBeforeTheAnswer() {
    let log = trained(Array(repeating: 80, count: 18), says: .waiting)
    #expect(log.changes.map(\.answer) == [.waiting])
    for plan in Program.plans(for: Aim()).indices {
      #expect(log.parts(of: plan) == Program.before(for: Aim())[plan].parts)
    }
    let kept = trained(Array(repeating: 80, count: 30), says: .no).changes.map(\.kind)
    #expect(Set(kept).count == kept.count)
  }
  @Test func aQuestionGoesAwayWhenItGoesUpAgain() {
    let log = trained(Array(repeating: 80, count: 17) + [90, 95, 100], says: .waiting)
    #expect(log.changes.map(\.isGone) == [true] && log.pending.isEmpty)
  }
  @Test func aQuestionThatWentAwayStillCountsForWhenToAskAgain() throws {
    // It turns up a little, and then falls again within the month.
    var log = trained(Array(repeating: 80, count: 17) + [81, 78, 78], says: .waiting)
    let first = try #require(log.changes.first)
    #expect(first.answer == .no && first.isGone == true)
    let swaps = log.changes.filter { if case .swap = $0.kind { true } else { false } }
    #expect(swaps == [first], "It stands still again within the month")
    // The other device had an answer to it, and that is kept both ways.
    var other = log
    (other.changes[0].answer, other.changes[0].isGone) = (.yes, nil)
    var here = log
    here.merge(other)
    #expect(here.changes[0].answer == .yes && here.changes[0].isGone == nil)
    here.merge(log)
    #expect(here.changes[0].answer == .yes)
    // One that still waits there does not come back.
    (other.changes[0].answer, other.changes[0].isGone) = (.waiting, nil)
    log.merge(other)
    #expect(log.changes[0].answer == .no && log.changes[0].isGone == true)
    other.merge(log)
    #expect(other.changes[0].isGone == true)
  }
  @Test func nothingChangesWhileItGoesUp() {
    #expect(trained((0..<20).map { 70 + 2.5 * Double($0) }).changes.isEmpty)
    let log = Log.example(in: byID, until: now)
    #expect(log.changes.isEmpty && log.workouts.count > 35)
  }
  @Test func someoneWhoOnlyKeepsTheirStrengthIsNotMovedAround() {
    let swaps = trained(Array(repeating: 80, count: 40)).changes
    #expect(swaps.count > 1 && swaps.count <= 6)
    for (one, next) in zip(swaps, swaps.dropFirst()) {
      #expect(next.date.timeIntervalSince(one.date) >= 30 * day)
    }
  }
  @Test func bothDevicesEndWithTheSame() {
    var phone = Log()
    var watch = Log()
    phone.active = phone.next(in: byID, now: now)
    watch.merge(phone)
    watch.active?.log(kg: 80, reps: 8, left: 2, at: now + 60)
    let old = phone
    phone.merge(watch)
    #expect(phone.active == watch.active)
    phone.end(at: now + 120, in: library)
    watch.merge(phone)
    #expect(watch.active == nil && watch.workouts == phone.workouts)
    phone.merge(old)
    #expect(phone.active == nil)
  }
}

@Suite struct MoreThanLastTime {
  private func gain(_ last: [(Double, Int)], _ now: [(Double, Int)]) -> Gain? {
    func sets(_ all: [(Double, Int)]) -> [Done] {
      all.map { Done(kg: $0.0, reps: $0.1, left: 2, at: Date(timeIntervalSince1970: 0)) }
    }
    return Gain(from: sets(last), to: sets(now))
  }

  @Test func weightIsSaidBeforeSetsAndSetsBeforeRepetitions() {
    #expect(gain([(80, 8), (80, 8)], [(82.5, 5), (82.5, 5)]) == .kg(2.5))
    #expect(gain([(80, 8), (80, 8)], [(80, 8), (80, 8), (80, 8)]) == .sets(1))
    #expect(gain([(80, 8), (80, 7)], [(80, 8), (80, 8)]) == .reps(1))
  }

  @Test func lessOrTheSameIsNotMore() {
    #expect(gain([(80, 8)], [(80, 8)]) == nil)
    #expect(gain([(80, 8)], [(75, 12)]) == nil)
    #expect(gain([(80, 8)], []) == nil)
  }

  @Test func anEasySessionIsNeitherComparedNorComparedWith() {
    func session(_ kg: Double, daysAgo: Double, isEasy: Bool = false) -> Workout {
      let date = now - daysAgo * day
      var workout = Log().next(in: byID, now: date)
      workout.entries = Array(workout.entries.filter(\.lift.isHard).prefix(1))
      workout.entries[0].done = [Done(kg: kg, reps: 5, left: 2, at: date)]
      workout.isEasy = isEasy
      return workout
    }
    var log = Log()
    log.workouts = [session(80, daysAgo: 9), session(70, daysAgo: 4, isEasy: true)]
    #expect(session(80, daysAgo: 0).gains(after: log).isEmpty)
    #expect(session(85, daysAgo: 0).gains(after: log).map(\.gain) == [.kg(5)])
    #expect(session(85, daysAgo: 0, isEasy: true).gains(after: log).isEmpty)
  }
}

@Suite struct ASetFromTheWatch {
  private let planned = NextSet(set: "1", kg: 20, reps: 10)
  private let counted = NextSet(set: "1", kg: 22, reps: 12, felt: Felt(reps: 11))
  @Test func whatWasChosenIsShownOutsideTheApp() throws {
    let workout = Log().next(in: byID, now: now)
    let planned = try #require(workout.planned)
    var chosen = planned
    (chosen.kg, chosen.reps) = (planned.kg + 5, planned.reps - 2)
    #expect(workout.shown(chosen) == chosen && workout.shown(nil) == planned)
    // The count of the watch is not the plan, and a set that is over is not the next.
    chosen.felt = Felt(reps: 3)
    #expect(workout.shown(chosen)?.kg == chosen.kg && workout.shown(chosen)?.reps == planned.reps)
    chosen.set = "another"
    #expect(workout.shown(chosen) == planned)
  }
  @Test func sharesAnAnswerWithoutOverwritingALocalChoice() {
    var answered = counted
    answered.left = 3
    #expect(planned.hearing(answered, after: planned) == answered)
    var mine = planned
    mine.left = 1
    let heard = mine.hearing(answered, after: planned)
    #expect(heard.left == 1 && heard.reps == counted.reps && heard.kg == counted.kg)
    var cleared = answered
    cleared.left = nil
    #expect(answered.hearing(cleared, after: answered).left == nil)
  }
  @Test func readsAnOlderDraftWithoutAnAnswer() throws {
    let old = Data(#"{"set":"1","kg":20,"reps":10}"#.utf8)
    #expect(try JSONDecoder().decode(NextSet.self, from: old) == planned)
  }
  @Test func isUsedForTheSameSetOnly() {
    #expect(planned.hearing(counted, after: planned) == counted)
    let next = NextSet(set: "2", kg: 20, reps: 10)
    #expect(next.hearing(counted, after: next) == next)
  }
  @Test func leavesWhatWasChangedHere() {
    var mine = counted
    mine.reps = 9
    let more = NextSet(set: "1", kg: 24, reps: 13, felt: Felt(reps: 12))
    let heard = mine.hearing(more, after: counted)
    #expect(heard == NextSet(set: "1", kg: 24, reps: 9, felt: Felt(reps: 12)))
  }
  @Test func aReceiptBringsTheSetsAndTheEndOfASession() throws {
    let lift = Workout.Entry(
      lift: bench, sets: 3,
      start: .init(kg: 20, reps: 8, isFirst: false, warmups: 0, gain: 0), done: [])
    var phone = Log()
    phone.active = Workout(name: "A", plan: 0, began: now, changed: now, entries: [lift])
    var watch = phone
    watch.active?.entries[0].done = [Done(kg: 20, reps: 8, left: 2, at: now + 60)]
    watch.active?.changed = now + 60
    let sent = try JSONDecoder().decode(Log.self, from: JSONEncoder().encode(watch.latest))
    phone.merge(sent)
    #expect(phone.active?.planned?.set == watch.active?.planned?.set)
    // The whole log comes after it as a file, and is then nothing new.
    let first = phone
    phone.merge(watch)
    #expect(phone == first)
    watch.active?.ended = now + 90
    watch.workouts = [try #require(watch.active)]
    watch.active = nil
    phone.merge(watch.latest)
    #expect(phone.active == nil && phone.workouts == watch.workouts)
    #expect(phone.isOver(try #require(watch.workouts.first).id) && !phone.isOver(UUID()))
  }
  @Test func aPressLogsWhatTheWatchCountedAndThePhoneChanged() {
    let base = NextSet(set: "1", kg: 20, reps: 8)
    let watch = NextSet(set: "1", kg: 20, reps: 11, felt: Felt(reps: 11))
    let phone = NextSet(set: "1", kg: 24, reps: 8)
    var press = Press(log: Log(), set: phone, base: base, until: now)
    #expect(press.applied(to: watch) == NextSet(set: "1", kg: 24, reps: 11, felt: Felt(reps: 11)))
    // The watch has gone on, so what was changed was for another set.
    press.set?.set = "0"
    press.base?.set = "0"
    #expect(press.applied(to: watch) == watch)
  }
  @Test func aButtonOnlyDoesWhatItSaid() throws {
    var workout = Workout(
      name: "A", plan: 0, began: now, changed: now,
      entries: [
        .init(
          lift: bench, sets: 3,
          start: .init(kg: 20, reps: 8, isFirst: false, warmups: 0, gain: 0))
      ])
    let first = try #require(workout.planned?.set)
    #expect(workout.allows(Wish(set: first, skips: false), at: now))
    #expect(!workout.allows(Wish(set: first, skips: true), at: now))
    workout.log(kg: 20, reps: 8, left: nil, at: now)
    // It was logged on the watch, so the button on the Lock Screen is an old one.
    #expect(!workout.allows(Wish(set: first, skips: false), at: now + 1))
    let next = try #require(workout.planned?.set)
    let until = try #require(workout.restUntil)
    #expect(workout.allows(Wish(set: next, skips: true), at: now + 1))
    #expect(!workout.allows(Wish(set: next, skips: false), at: now + 1))
    // The rest ended by itself, so skipping it would have logged a set.
    #expect(!workout.allows(Wish(set: next, skips: true), at: until))
    #expect(workout.allows(Wish(set: next, skips: false), at: until))
  }
}

@Suite struct ProgressAndMonths {
  private func workout(_ kg: Double, _ date: Date, way: Way? = nil, isEasy: Bool = false) -> Workout
  {
    var lift = bench
    lift.way = way
    let entry = Workout.Entry(
      lift: lift, sets: 1,
      start: .init(kg: kg, reps: 8, isFirst: false, warmups: 0, gain: 0),
      done: [
        Done(kg: kg / 2, reps: 8, left: 9, at: date, isWarmup: true),
        Done(kg: kg, reps: 8, left: 2, at: date),
      ])
    return Workout(
      name: "A", plan: 0, began: date, changed: date, isEasy: isEasy, entries: [entry])
  }
  @Test func theTimeOfAGainIsDaysAndThenWeeks() {
    func span(_ days: Double) -> String? {
      [now - days * day, now].map {
        Exposure(date: $0, sets: [Done(kg: 60, reps: 8, left: 2, at: $0)])
      }.span
    }
    #expect(span(0.2) == "1 day")
    #expect(span(3) == "3 days")
    #expect(span(13) == "13 days")
    #expect(span(14) == "2 weeks")
    #expect(span(55) == "8 weeks")
  }
  @Test func aSmallGainLooksSmallInTheChart() {
    func part(_ kilos: [Double]) -> Double {
      let times = kilos.map {
        Exposure(date: now, sets: [Done(kg: $0, reps: 0, left: 0, at: now)])
      }
      return (kilos.max()! - kilos.min()!) / (times.room.upperBound - times.room.lowerBound)
    }
    #expect(part([100, 101]) < 0.15)
    #expect(part([100, 120]) > 0.6)
  }
  @Test func progressLeavesOutWhatCannotBeCompared() {
    var log = Log()
    log.workouts = [
      workout(20, now - 70 * day), workout(60, now - 50 * day),
      workout(100, now - 40 * day, way: .heavy),
      workout(72, now - 5 * day), workout(40, now - day, isEasy: true),
    ]
    let times = log.progress(of: bench, until: now)
    #expect(times.map { $0.sets.last?.kg } == [60, 72])
    // The time is what it was, and not the eight weeks that were looked at.
    #expect(times.span == "6 weeks")
    #expect(Array(times.prefix(1)).span == nil)
  }
  /// Once a week, the last time today. All have ten repetitions in them, so 75 kg is a best of 100.
  private func weeks(_ kilos: [Double], left: [Int] = []) -> [Exposure] {
    kilos.enumerated().map { at, kg in
      let date = now - Double(kilos.count - 1 - at) * 7 * day
      let left = at < left.count ? left[at] : 2
      return Exposure(date: date, sets: [Done(kg: kg, reps: 10 - left, left: left, at: date)])
    }
  }
  @Test func oneBadDayDoesNotUndoAGain() throws {
    let steady = try #require(weeks([75, 77, 79, 81, 83, 85, 87]).climb)
    #expect(steady.text == "+16 kg")
    #expect(abs(steady.share - 0.16) < 0.001)
    // The last time was under the first one.
    let bad = try #require(weeks([75, 78, 81, 84, 87, 90, 93, 74]).climb)
    #expect(bad.gain >= 0)
  }
  @Test func aChangeThatMayBeChanceIsAboutTheSame() throws {
    for kilos in [[75.0, 75, 75, 75, 75], [75, 78, 73, 77, 76], [75, 75.5, 76, 76.5, 77]] {
      #expect(try #require(weeks(kilos).climb).text == "About the same")
    }
    #expect(try #require(weeks([87, 84, 81, 78, 75]).climb).text == "\u{2212}16 kg")
  }
  @Test func nothingIsSaidFromFewTimesOrAShortTime() {
    #expect(weeks([75, 80, 85, 90]).climb == nil)
    let often = (0..<8).map {
      Exposure(
        date: now - Double(8 - $0) * 3 * day,
        sets: [Done(kg: 75 + Double($0) * 2, reps: 8, left: 2, at: now)])
    }
    #expect(often.climb == nil)
  }
  @Test func carefulFirstTimesAreNotAGain() throws {
    let climb = try #require(weeks([40, 55, 75, 75, 75, 75, 75], left: [4, 4]).climb)
    #expect(climb.times.count == 5 && climb.gain == 0)
    #expect(weeks([40, 45, 50, 55, 60], left: [4, 4, 4, 4, 4]).climb == nil)
  }
  @Test func withoutAWeightAGainIsRepetitions() throws {
    let times = (0..<6).map { at in
      let date = now - Double(5 - at) * 7 * day
      return Exposure(
        date: date, sets: [Done(kg: 0, reps: 5 + at * 2, left: 2, at: date)], body: 70)
    }
    #expect(try #require(times.climb).text == "+10 reps")
  }
  @Test func aMonthCountsOnlyItsOwnSets() {
    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = .gmt
    func at(_ month: Int, _ day: Int) -> Date {
      utc.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12))!
    }
    var log = Log()
    log.workouts = [workout(60, at(8, 31)), workout(60, at(9, 1)), workout(60, at(9, 30))]
    let months = log.months(in: utc)
    #expect(months.map(\.workouts.count) == [2, 1])
    #expect(months[0].sets(of: ["chest"]) == 2)
    #expect(months[0].sets(of: ["triceps"]) == 1)
    #expect(months.likely(at: at(9, 7), in: utc) == months[1])
    #expect(months.likely(at: at(9, 8), in: utc) == months[0])
    // Nothing yet this month, so the last one with a session is the one.
    #expect(months.likely(at: at(10, 3), in: utc) == months[0])
  }
}

@Suite struct StandingStill {
  private func still(_ kilos: [Double], every days: Double = 7) -> Bool {
    let last = Double(kilos.count - 1)
    return Coach.standsStill(
      kilos.enumerated().map { did([($1, 8, 2)], daysAgo: 3 + days * (last - Double($0))) })
  }
  @Test func itTakesSixteenWeeksAndTenSessions() {
    #expect(still(Array(repeating: 100, count: 17)))
    #expect(!still(Array(repeating: 100, count: 16)))
    #expect(still(Array(repeating: 100, count: 10), every: 12.5))
    #expect(!still(Array(repeating: 100, count: 9), every: 14))
  }
  @Test func theLineDecidesAndNotOneSession() {
    #expect(!still((0..<17).map { 100 * pow(1.01, Double($0)) }))
    #expect(still((0..<17).map { 100 * pow(0.995, Double($0)) }))
    #expect(still((0..<17).map { $0 == 8 ? 110 : 100 }))
    // What was won before the last 16 weeks does not count.
    #expect(still((0..<10).map { 80 + 2 * Double($0) } + Array(repeating: 100, count: 18)))
  }
}

@Suite struct PainOutOfTheBackup {
  private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  private var files: LogFiles { LogFiles(folder: folder) }
  private let shoulder = Pain(part: "deltoids", isLeft: true, level: .moderate, at: now)
  private let knee = Pain(part: "knees", level: .mild, at: now)
  /// Everything a backup would take, as text.
  private var saved: String {
    let all = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)!
    var text = ""
    for case let url as URL in all {
      if try! url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup! {
        all.skipDescendants()
      } else {
        text += (try? String(contentsOf: url, encoding: .utf8)) ?? ""
      }
    }
    return text
  }
  private func old(_ log: Log) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try JSONEncoder().encode(log).write(to: folder.appending(path: "training.json"))
  }

  @Test func whatWasInTheOldFileMovesAndStays() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let before = Log(changes: [Change(date: now, kind: .easyWeek(until: now))], pains: [shoulder])
    try old(before)
    #expect(saved.contains("deltoids"))
    #expect(try files.read(at: now).log == before)
    #expect(!saved.contains("deltoids") && saved.contains("easyWeek"))
    #expect(try files.read(at: now).log == before)
  }
  /// It stopped after the pain was written and before the old file was.
  @Test func aMoveThatStoppedIsFinished() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    var healed = shoulder
    (healed.isGone, healed.at) = (true, now + 60)
    try files.write(Log(pains: [healed]))
    try old(Log(pains: [shoulder, knee]))
    #expect(try Set(files.read(at: now).log.pains) == [healed, knee])
    #expect(!saved.contains("deltoids") && !saved.contains("knees"))
  }
  @Test func painFromTheOtherDeviceStaysOutToo() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    var phone = Log(pains: [shoulder])
    let sent = try JSONEncoder().encode(Log(pains: [knee]))
    phone.merge(try JSONDecoder().decode(Log.self, from: sent))
    try files.write(phone)
    #expect(!saved.contains("deltoids") && !saved.contains("knees"))
    #expect(try Set(files.read(at: now).log.pains) == [shoulder, knee])
  }
  @Test func aFileThatCannotBeReadIsKeptOutAndPainRemains() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    try files.write(Log(pains: [knee]))
    try Data(#"{"pains":[{"part":"deltoids""#.utf8).write(
      to: folder.appending(path: "training.json"))
    let read = try files.read(at: now)
    #expect(read.problem != nil && read.log.pains == [knee])
    #expect(!saved.contains("deltoids"))
    #expect(try files.read(at: now).log.pains == [knee])
  }
  @Test func painThatCannotBeReadIsDeletedAndDoesNotStopTheTraining() throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let changes = [Change(date: now, kind: .easyWeek(until: now))]
    try files.write(Log(changes: changes, pains: [knee]))
    let hidden = folder.appending(path: "NotInBackup")
    try Data("broken".utf8).write(to: hidden.appending(path: "pain.json"))
    // An older app kept what it could not read, in both.
    for place in [folder, hidden] {
      try Data("deltoids".utf8).write(to: place.appending(path: "training-unread-1.json"))
    }
    let read = try files.read(at: now)
    #expect(read.problem != nil && read.log == Log(changes: changes))
    for place in [folder, hidden] {
      #expect(
        try FileManager.default.contentsOfDirectory(atPath: place.path)
          .allSatisfy { !$0.contains("unread") })
    }
    #expect(try files.read(at: now).problem == nil)
  }
}
