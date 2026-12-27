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
    #expect(counter.reps == 0)
    for motion in press[start...] { counter.add(motion) }
    #expect(counter.reps == 10)
  }
  @Test func aWristAtRestCountsNothing() throws {
    var counter = try #require(RepCounter(network: network))
    for _ in 0..<3000 { counter.add(.init(pull: [0, 0, -1], turn: .zero)) }
    #expect(counter.reps == 0)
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
  @Test func shorterRepetitionsAreFeltAndSlowerOnesAreNot() throws {
    let curl = RepCounter.Motion.recorded(
      try Data(contentsOf: root.appending(path: "reps/curl.bin")))
    /// Recorded curls, where the last half of them is done with another size or speed.
    func change(size: Float = 1, slowed: Int = 1) throws -> Double {
      var counter = try #require(RepCounter(network: network))
      let start = 190 * 4
      let middle = start + (curl.count - start) / 2
      for motion in curl[..<middle] { counter.add(motion) }
      for var motion in curl[middle...] {
        motion.turn *= size / Float(slowed)
        for _ in 0..<slowed { counter.add(motion) }
      }
      let felt = counter.felt
      return try #require(felt.late) / #require(felt.early)
    }
    #expect(try change() > 0.85)
    #expect(try change(slowed: 2) > 0.75)
    #expect(try change(size: 0.6) < 0.75)
    // The wrist hardly turns in the press, so nothing is said about it.
    var counter = try #require(RepCounter(network: network))
    for motion in press { counter.add(motion) }
    #expect(counter.felt == Felt(reps: 10))
  }
}

@Suite struct Feeling {
  /// A session where each set has what was counted and logged, and how much of the range was left.
  private func session(_ sets: [(counted: Int, reps: Int, late: Double)], day: Double)
    throws -> Workout
  {
    let library = try JSONDecoder().decode(
      [Exercise].self, from: Data(contentsOf: root.appending(path: "library/exercises.json")))
    let row = try #require(library.first { $0.id == "barbell-bench-press" })
    let now = Date(timeIntervalSince1970: day * 86_400)
    var workout = Workout(
      name: "Push", plan: 0, began: now, changed: now,
      entries: [
        .init(
          lift: Lift(row), sets: 9, together: nil,
          start: .init(kg: 40, reps: 10, isFirst: false, warmups: 0, gain: 0))
      ])
    for (index, set) in sets.enumerated() {
      workout.log(
        kg: 40, reps: set.reps, left: 2, felt: Felt(reps: set.counted, early: 1, late: set.late),
        at: now + Double(index) * 100)
    }
    return workout
  }
  @Test(arguments: [
    ([9, 9], 0), ([9, 9, 9], 1), ([9, 8, 9], 1), ([9, 11, 9], 0), ([9, 10, 9], 0),
    ([12, 11, 13], -1), ([9, 9, 9, 10], 0), ([5, 5, 4], 0),
  ])
  func aCountOftenCorrectedTheSameWayIsCorrected(counted: [Int], by: Int) throws {
    var log = Log()
    log.workouts = [try session([(counted[0], 10, 1)], day: 1)]
    log.active = try session(counted.dropFirst().map { ($0, 10, 1) }, day: 4)
    #expect(log.learned("barbell-bench-press") == by)
    #expect(log.learned("barbell-squat") == 0)
  }
  @Test func shorterRepetitionsAreMentionedOnceWhenTheyComeAgain() throws {
    var log = Log()
    func advice(_ late: [Double], counted: Int = 10) throws -> Log.Advice? {
      log.active = try session(late.map { (counted, 10, $0) }, day: 30)
      return log.advice
    }
    #expect(try advice([0.6]) == nil)
    #expect(try advice([0.6, 1, 0.6]) == nil)
    #expect(try advice([1, 0.6, 0.6])?.isUsual == false)
    #expect(try advice([0.6, 0.6, 0.6]) == nil)
    #expect(try advice([0.6, 0.6], counted: 8) == nil)
    log.workouts = [try session([(10, 10, 0.6), (10, 10, 0.6)], day: 1)]
    #expect(try advice([0.6, 0.6])?.isUsual == false)
    log.workouts.append(try session([(10, 10, 0.6), (10, 10, 0.6)], day: 8))
    #expect(try advice([0.6, 0.6])?.isUsual == true)
    log.unadvised = ["barbell-bench-press"]
    #expect(try advice([0.6, 0.6]) == nil)
  }
}
