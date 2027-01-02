import Foundation
import Testing

@testable import Training

private let root = URL(filePath: #filePath).appending(path: "../../../..").standardized

@Suite struct CountingReps {
  /// A shoulder press of 10 repetitions, with 15 seconds before it that are something else.
  private let press: [RepCounter.Motion]
  private let network: Data

  init() throws {
    network = try Data(contentsOf: root.appending(path: "reps/network.bin"))
    press = RepCounter.Motion.recorded(
      try Data(contentsOf: root.appending(path: "reps/set.bin")))
  }
  @Test func aSetIsCountedAndWhatCameBeforeItIsNot() throws {
    var counter = try #require(RepCounter(network: network))
    let start = 190 * 4
    for motion in press[..<start] { counter.add(motion) }
    #expect(counter.reps == 0 && counter.felt == nil)
    for motion in press[start...] { counter.add(motion) }
    #expect(counter.reps == 10 && counter.felt == Felt(reps: 10))
  }
  @Test func anUnevenMovementIsNotShown() throws {
    var counter = try #require(RepCounter(network: network))
    let start = 190 * 4
    // The same press, where the wrist goes at a pace that changes all the time.
    let uneven = press[start...].enumerated().flatMap { at, motion in
      repeatElement(motion, count: [0, 1, 1, 3][(at / 60) % 4])
    }
    for motion in press[..<start] + uneven { counter.add(motion) }
    #expect(counter.reps > 1 && counter.felt == nil)
  }
  @Test func aWristAtRestCountsNothing() throws {
    var counter = try #require(RepCounter(network: network))
    for _ in 0..<3000 { counter.add(.init(pull: [0, 0, -1], turn: .zero)) }
    #expect(counter.reps == 0)
  }
  @Test @MainActor func sensorFailureDiscardsThePartialCountAndStops() async throws {
    func told(_ readings: [(TimeInterval, RepCounter.Motion)?]) async throws -> [Int?] {
      var counter = try #require(RepCounter(network: network))
      let (motions, feed) = AsyncStream<(TimeInterval, RepCounter.Motion)?>.makeStream()
      for one in readings { feed.yield(one) }
      feed.finish()
      var counts: [Int?] = []
      await counter.follow(motions) { counts.append($0?.reps) }
      return counts
    }
    let first = press.enumerated().map { (Double($0) / RepCounter.rate, $1) }
    let second = press.enumerated().map { (Double($0 + press.count) / RepCounter.rate, $1) }
    let whole = try await told(first)
    #expect(whole.last == 10)
    #expect(try await told(first + [nil] + second) == whole + [nil])
  }
  @Test @MainActor func sensorFailureBeforeAnyMotionIsReported() async throws {
    var counter = try #require(RepCounter(network: network))
    let (motions, feed) = AsyncStream<(TimeInterval, RepCounter.Motion)?>.makeStream()
    feed.yield(nil)
    feed.finish()
    var counts: [Int?] = []
    await counter.follow(motions) { counts.append($0?.reps) }
    #expect(counts.count == 1 && counts[0] == nil)
  }
  @Test func interruptedCountingKeepsOnlyManualCorrections() {
    let automatic = Count.counted.hearing(nil, reps: 8, target: 10)
    #expect(automatic.count == .planned && automatic.reps == 10)
    let manual = Count.turned.hearing(nil, reps: 9, target: 10)
    #expect(manual.count == .turned && manual.reps == 9)
    let tapped = Count.taken.hearing(nil, reps: 3, target: 15)
    #expect(tapped.count == .taken && tapped.reps == 3)
  }
  @Test(arguments: [
    (3, 15, true), (3, 8, true), (4, 10, true), (7, 15, true),
    (5, 10, false), (8, 15, false), (4, 8, false), (2, 5, false), (11, 15, false),
  ])
  func aCountFarBelowThePlanIsSetAside(counted: Int, of plan: Int, isFar: Bool) {
    let stood = Count.planned.hearing(counted, reps: plan, target: plan)
    #expect(stood.count == (isFar ? .planned : .counted))
    #expect(stood.reps == (isFar ? plan : counted))
  }
  @Test func aTappedCountGoesOnBeingFollowed() {
    let more = Count.taken.hearing(4, reps: 3, target: 15)
    #expect(more.count == .taken && more.reps == 4)
    // A count that falls far below the plan again gives way to it.
    let fell = Count.counted.hearing(3, reps: 9, target: 15)
    #expect(fell.count == .planned && fell.reps == 15)
    let turned = Count.turned.hearing(3, reps: 12, target: 15)
    #expect(turned.count == .turned && turned.reps == 12)
  }
  @Test func anotherFileIsNoNetwork() {
    #expect(RepCounter(network: network.dropLast(2)) == nil)
  }
  @Test func onlyWhatMovesTheWristIsCounted() throws {
    let library = try JSONDecoder().decode(
      [Exercise].self, from: Data(contentsOf: root.appending(path: "library/exercises.json")))
    let moves = Set(library.filter(\.movesWrist).map(\.id))
    #expect(
      moves.isSuperset(of: [
        "barbell-bench-press", "barbell-squat", "push-up", "dips", "crunches", "machine-pulldown",
      ]))
    #expect(
      moves.isDisjoint(with: [
        "pull-ups", "machine-leg-press", "machine-hack-squat", "inverted-row", "wall-sit",
        "single-leg-romanian-deadlifts", "machine-crunch",
      ]))
  }
}

@Suite struct Feeling {
  /// A session where each set has what was counted and logged.
  private func session(_ sets: [(counted: Int, reps: Int)], day: Double) throws -> Workout {
    let library = try JSONDecoder().decode(
      [Exercise].self, from: Data(contentsOf: root.appending(path: "library/exercises.json")))
    let row = try #require(library.first { $0.id == "barbell-bench-press" })
    let now = Date(timeIntervalSince1970: day * 86_400)
    var workout = Workout(
      name: "Push", plan: 0, began: now, changed: now,
      entries: [
        .init(
          lift: Lift(row), sets: 9,
          start: .init(kg: 40, reps: 10, isFirst: false, warmups: 0, gain: 0))
      ])
    for (index, set) in sets.enumerated() {
      workout.log(
        kg: 40, reps: set.reps, left: 2, felt: Felt(reps: set.counted),
        at: now + Double(index) * 100)
    }
    return workout
  }
  @Test func aMissedCountDoesNotLowerTheNextSet() throws {
    let planned = try session([], day: 1).target
    let stood = Count.planned.hearing(3, reps: planned.reps, target: planned.reps)
    func next(after reps: Int) throws -> Target {
      var workout = try session([], day: 1)
      workout.log(kg: planned.kg, reps: reps, left: 2, felt: Felt(reps: 3), at: workout.began)
      return workout.target
    }
    let kept = try next(after: stood.reps)
    let missed = try next(after: 3)
    #expect(kept.kg >= planned.kg)
    #expect(kept.kg * Double(kept.reps) > missed.kg * Double(missed.reps))
  }
  @Test(arguments: [
    ([9, 9], 0), ([9, 9, 9], 1), ([9, 8, 9], 1), ([9, 11, 9], 0), ([9, 10, 9], 0),
    ([12, 11, 13], -1), ([9, 9, 9, 10], 0), ([5, 5, 4], 0),
    // A count that was set aside, with 10 logged over 3, neither removes what is learned nor adds to it.
    ([9, 9, 9, 3], 1), ([9, 9, 3], 0),
  ])
  func aCountOftenCorrectedTheSameWayIsCorrected(counted: [Int], by: Int) throws {
    var log = Log()
    log.workouts = [try session([(counted[0], 10)], day: 1)]
    log.active = try session(counted.dropFirst().map { ($0, 10) }, day: 4)
    #expect(log.learned("barbell-bench-press") == by)
    #expect(log.learned("barbell-squat") == 0)
  }
}
