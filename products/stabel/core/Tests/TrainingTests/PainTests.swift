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

/// What pain does to the weights, while it hurts and after.
@Suite struct WeightsWithPain {
  private func pain(_ level: Pain.Level, _ date: Date, isGone: Bool = false) -> Pain {
    Pain(part: "chest", level: level, at: date, isGone: isGone)
  }
  private func session(_ kg: Double, _ reps: Int, _ left: Int? = 2, at date: Date) -> Workout {
    var workout = Workout(
      name: "Chest", plan: 0, began: date, changed: date,
      entries: [
        .init(
          lift: bench, sets: 2,
          start: .init(kg: kg, reps: reps, isFirst: false, warmups: 0, gain: 0))
      ])
    workout.entries[0].done = (0..<2).map {
      Done(kg: kg, reps: reps, left: left, at: date + Double($0) * 60)
    }
    return workout
  }
  private func log(_ kg: Double = 80, _ reps: Int = 8) -> Log {
    Log(workouts: [session(kg, reps, at: now)])
  }
  private func kg(_ log: Log, _ days: Double) -> Double {
    log.start(bench, now: now + days * day).kg
  }

  @Test func painInTheLowerBackReachesAllThatBendsIt() {
    for id in ["band-romanian-deadlift", "sit-up"] {
      let back = Pain(part: "lower-back", level: .strong, at: now)
      #expect(back.effect(on: Lift(byID[id]!)) == .out)
    }
    let mild = Pain(part: "lower-back", level: .mild, at: now)
    #expect(mild.effect(on: Lift(byID["band-romanian-deadlift"]!)) == .lighter)
    #expect(mild.effect(on: bench) == .none)
  }
  @Test func itIsLighterByTheSameEachTime() {
    var log = log()
    for days in [4.0, 8, 12, 16, 20, 24, 28] {
      log.hurts(pain(.mild, now + days * day))
      let start = log.start(bench, now: now + days * day + 60)
      #expect(start.kg == 70 && start.most == 70 && start.gain == 0)
      log.workouts.append(session(start.kg, 8, 4, at: now + days * day + 60))
    }
    // Not taken as weakness, and not as what it goes on from.
    #expect(log.strong(for: bench).map(\.kg) == [80])
  }
  /// As the app saved it before: 10% off the last weight each time, and only the last time told.
  private func fallen(_ kg: [Double], told: Double, isGone: Bool = false) -> Log {
    var log = Log(
      workouts: kg.enumerated().map { session($1, 8, 4, at: now + Double($0) * 4 * day) })
    log.pains = [pain(.mild, now + told * day, isGone: isGone)]
    log.findBeginnings()
    return log
  }
  @Test func whatFellBeforeTheAppKnewWhenItBeganComesBack() {
    let log = fallen([80, 70, 62.5, 55, 47.5], told: 16)
    #expect(log.pains[0].since == now + 4 * day)
    #expect(log.strong(for: bench).map(\.kg) == [80])
    #expect(kg(log, 18) == 47.5)
    #expect(kg(log, 25) == 70)
  }
  @Test func whatFellToTheLightestAndStayedThereComesBack() {
    let log = fallen([25, 22.5, 20, 20], told: 12)
    #expect(log.pains[0].since == now + 4 * day)
    #expect(kg(log, 21) == 22.5)
    // At the lightest from the start, nothing fell.
    #expect(fallen([20, 20, 20], told: 9).pains[0].since == nil)
  }
  @Test func whatFellBeforeAndIsSaidToBeGoneComesBack() {
    #expect(kg(fallen([80, 70, 62.5, 55, 47.5], told: 17, isGone: true), 20) == 70)
  }
  @Test func aWeightThatDidNotFallByPainIsNotTakenForIt() {
    #expect(fallen([80, 80, 77.5], told: 9).pains[0].since == nil)
    // An old pain that was trained away from says nothing of a new one.
    #expect(fallen([80, 70, 72.5, 75], told: 13).pains[0].since == nil)
    #expect(fallen([60, 62.5, 65], told: 9).pains[0].since == nil)
  }
  @Test func itGoesDownButNotUpWhileItHurts() {
    var log = log()
    log.hurts(pain(.mild, now + day))
    log.workouts.append(session(60, 12, 4, at: now + 2 * day))
    #expect(kg(log, 4) == 60)
    log.workouts.append(session(60, 4, 0, at: now + 4 * day))
    #expect(kg(log, 6) < 60)
  }
  @Test func aFirstWeightWithPainIsNotLoweredEachTime() {
    var log = Log()
    log.hurts(pain(.mild, now))
    log.workouts.append(session(40, 8, at: now + day))
    #expect(kg(log, 3) == 40)
  }
  // In the owner's build it lasts until it is said to be gone, and comes back in more steps.
  #if !OWN
    @Test func whatWasLeftOutComesBackLighterAndThenAsItWas() {
      var log = log(80, 12)
      log.hurts(pain(.strong, now + day))
      #expect(kg(log, 9) == 70)
      #expect(log.start(bench, now: now + 9 * day).most == 70)
      var enough = log
      enough.workouts.append(session(70, 8, at: now + 9 * day))
      #expect(kg(enough, 12) == 80)
      enough.workouts.append(session(80, 12, at: now + 12 * day))
      #expect(kg(enough, 15) == 82.5)
      for (reps, left) in [(4, 2), (8, 1), (8, nil)] as [(Int, Int?)] {
        var short = log
        short.workouts.append(session(70, reps, left, at: now + 9 * day))
        #expect(kg(short, 12) == 70)
      }
    }
  #endif
  // In the owner's build it lasts until it is said to be gone, and comes back in more steps.
  #if !OWN
    @Test func itIsLighterAndHeldAfterALongBreakToo() {
      var log = log()
      log.hurts(pain(.strong, now + 15 * day))
      let start = log.start(bench, now: now + 23 * day)
      #expect(start.kg == 70 && start.most == 70)
      #expect(log.isAfterPain(session(70, 8, at: now), at: now + 23 * day))
    }
  #endif
  @Test func whatIsFastIsLighterToo() throws {
    let fast = Lift(byID["barbell-bench-press"]!, .fast)
    var log = log()
    var active = session(80, 3, at: now + day)
    active.entries[0].lift = fast
    active.entries[0].done = []
    active.entries[0].start = log.start(fast, now: now + day)
    log.active = active
    let before = active.entries[0].start.kg
    log.hurts(pain(.mild, now + day + 1))
    #expect(try #require(log.active).entries[0].start.kg < before)
  }
  #if !OWN
    @Test func itIsAsBeforeOnlyWhenItIsGoneAndWasDoneMeanwhile() {
      var log = log(80, 12)
      log.hurts(pain(.mild, now + day))
      var gone = log
      gone.hurts(pain(.mild, now + 3 * day, isGone: true))
      #expect(kg(gone, 4) == 70)
      log.workouts.append(session(70, 8, at: now + 2 * day))
      #expect(kg(log, 9) == 70)
      gone = log
      gone.hurts(pain(.mild, now + 3 * day, isGone: true))
      let back = gone.start(bench, now: now + 4 * day)
      #expect(back.kg == 80 && back.most == 80 && back.gain == 0)
    }
  #endif
  @Test func afterALongPainItGoesOnFromWhereItIs() {
    var log = log()
    for days in stride(from: 4.0, to: 40, by: 4) {
      log.hurts(pain(.mild, now + days * day))
      log.workouts.append(session(70, 8, at: now + days * day + 60))
    }
    log.hurts(pain(.mild, now + 38 * day, isGone: true))
    // The last weight once, then ordinary steps from it, and not back to 80.
    #expect(kg(log, 40) == 70)
    log.workouts.append(session(70, 8, at: now + 40 * day))
    #expect(kg(log, 42) == 72.5)
  }
  @Test func anEarlierPainIsStillKnownWhenItHurtsAgain() {
    var log = log()
    log.hurts(pain(.mild, now + day))
    log.workouts.append(session(70, 8, at: now + 2 * day))
    log.hurts(pain(.mild, now + 3 * day, isGone: true))
    var other = log
    log.hurts(pain(.mild, now + 5 * day))
    #expect(kg(log, 6) == 70)
    // The other device had only the first of them.
    other.merge(log)
    log.merge(other)
    #expect(other.pains == log.pains && kg(other, 6) == 70)
  }
  @Test func itIsLighterInTheMiddleOfAnExerciseAndOnlyOnce() {
    var log = Log()
    log.active = session(80, 8, 4, at: now)
    log.active?.entries[0].sets = 4
    for second in [61.0, 62, 63] { log.hurts(pain(.mild, now + second)) }
    #expect(log.active?.target.kg == 70)
    log.active?.log(kg: 70, reps: 12, left: 4, at: now + 90)
    #expect(log.active?.target.kg == 70)
    log.end(at: now + 100, in: library)
    #expect(log.workouts[0].entries[0].start.most == nil)
  }
  @Test func whatCannotBeLighterHasOneSetFewer() {
    let dip = Lift(byID.values.first { Lift($0).isHard && Lift($0).lightest == 0 && $0.id != "" }!)
    var log = Log()
    log.active = Workout(
      name: "One", plan: 0, began: now, changed: now,
      entries: [
        .init(
          lift: dip, sets: 3,
          start: .init(kg: 0, reps: 8, isFirst: false, warmups: 0, gain: 0))
      ])
    log.hurts(Pain(part: dip.main[0], level: .mild, at: now + 1))
    #expect(log.active?.entries[0].sets == 2)
  }
  @Test func itIsForgottenWhenItIsOfNoUse() {
    var log = log()
    log.hurts(pain(.mild, now))
    log.hurts(pain(.mild, now + day, isGone: true))
    log.forget(at: now + 63 * day)
    #expect(log.pains.count == 1)
    log.forget(at: now + 64 * day)
    #expect(log.pains.isEmpty)
  }
}

@Suite struct PainUndone {
  private func started() -> Log {
    var log = Log.example(in: byID, until: now)
    log.active = log.next(in: byID, now: now)
    log.active?.log(kg: 40, reps: 8, left: 2, at: now + 1)
    return log
  }
  @Test func theSessionIsAsItWasAndTheSetsSinceAreKept() throws {
    var log = started()
    let before = try #require(log.active)
    for level in Pain.Level.allCases {
      let pain = Pain(part: before.entries[0].lift.main[0], level: level, at: now + 2)
      log.hurts(pain)
      #expect(log.active != before)
      log.active?.log(kg: 10, reps: 8, left: 2, at: now + 3)
      log.undo(pain, to: nil, before, at: now + 4)
      let after = try #require(log.active)
      #expect(after.entries.map(\.sets) == before.entries.map(\.sets))
      #expect(after.entries.map(\.start) == before.entries.map(\.start))
      #expect(Set(after.entries.map(\.lift)) == Set(before.entries.map(\.lift)))
      #expect(after.entries.flatMap(\.done).count == before.entries.flatMap(\.done).count + 1)
      #expect(log.effect(on: before.entries[0].lift, at: now + 5) == .none)
      log = started()
      log.active = before
    }
  }
  @Test func whatAnotherPainLeftOutStaysOutAlsoWhenTheOneBeforeIsUndone() throws {
    var phone = started()
    let before = try #require(phone.active)
    let lift = before.entries[0].lift
    let other = try #require(
      before.entries.flatMap(\.lift.main).first {
        Pain(part: $0, level: .mild, at: now).effect(on: lift) == .none
      })
    let first = Pain(part: other, level: .mild, at: now + 2)
    phone.hurts(first)
    var watch = phone
    watch.hurts(Pain(part: lift.main[0], level: .strong, at: now + 3))
    phone.undo(first, to: nil, before, at: now + 4)
    for (mine, theirs) in [(phone, watch), (watch, phone)] {
      var log = mine
      log.merge(theirs)
      #expect(log.active?.entries.contains { $0.lift.id == lift.id && !$0.isDone } == false)
    }
  }
  @Test func aSetKeptByASwappedExerciseStaysWhenNothingIsLeftOut() throws {
    var log = started()
    log.active?.entries[0].sets = 0
    let done = log.active?.entries.flatMap(\.done)
    let other = log
    log.merge(other)
    #expect(log.active?.entries.flatMap(\.done) == done)
  }
  @Test func itReachesTheOtherDeviceAndLeavesNothingBehind() throws {
    var phone = started()
    let before = try #require(phone.active)
    let pain = Pain(part: before.entries[0].lift.main[0], level: .strong, at: now + 2)
    phone.hurts(pain)
    var watch = phone
    phone.undo(pain, to: nil, before, at: now + 4)
    watch.merge(phone)
    #expect(watch.active == phone.active && watch.pains == phone.pains)
    #expect(watch.pains.flatMap(\.times).isEmpty)
    let lift = before.entries[0].lift
    var never = phone
    never.pains = []
    #expect(watch.start(lift, now: now + 9 * day) == never.start(lift, now: now + 9 * day))
  }
  @Test func thePainFromBeforeCountsAsLongAsItDid() throws {
    var log = Log()
    let old = Pain(part: "chest", level: .mild, at: now)
    log.hurts(old)
    let new = Pain(part: "chest", level: .strong, at: now + 5 * day)
    log.hurts(new)
    log.undo(new, to: old, nil, at: now + 5 * day + 10)
    #expect(log.effect(on: bench, at: now + 6 * day) == .lighter)
    #expect(log.effect(on: bench, at: now + 7.1 * day) == .none)
    #expect(log.pains[0].began == now)
  }
  @Test func aSessionThatWasClosedGoesOnAsANewOne() throws {
    var log = Log()
    log.active = log.next(in: byID, now: now)
    log.active?.entries.removeSubrange(1...)
    let before = try #require(log.active)
    let pain = Pain(part: before.entries[0].lift.main[0], level: .strong, at: now + 1)
    log.hurts(pain)
    #expect(log.active == nil)
    var watch = log
    log.undo(pain, to: nil, before, at: now + 2)
    watch.merge(log)
    #expect(log.active?.entries == before.entries && log.active?.id != before.id)
    #expect(watch.active == log.active)
  }
}

/// The one answer the body gives for a muscle.
@Suite struct MuscleStates {
  private func log(_ sets: Int, hours: Double, pain: Pain? = nil) -> Log {
    let date = now - hours * 3600
    var workout = Workout(
      name: "Chest", plan: 0, began: date, changed: date,
      entries: [
        .init(
          lift: bench, sets: sets,
          start: .init(kg: 80, reps: 8, isFirst: false, warmups: 0, gain: 0))
      ])
    workout.entries[0].done = (0..<sets).map { _ in Done(kg: 80, reps: 8, left: 2, at: date) }
    return Log(workouts: [workout], pains: [pain].compactMap(\.self))
  }
  private func state(_ log: Log, goal: Int = 10) -> MuscleState {
    log.state(of: ["chest"], goal: goal, at: now)
  }

  @Test func everyMuscleIsReadyBeforeTheFirstSession() {
    #expect(state(Log()) == .ready)
  }
  @Test func aMuscleIsDoneOnlyWithTheWholeLowerGoal() {
    #expect(state(log(9, hours: 100)) == .ready)
    #expect(state(log(10, hours: 100)) == .done)
    #expect(state(log(10, hours: 170)) == .ready)
  }
  @Test func theSetsAreFromTheDaysTheWeekShows() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    // Nine in the morning, and the first of the seven days began 153 hours ago.
    let nine = calendar.startOfDay(for: now) + 9 * 3600
    func state(_ hours: Double) -> MuscleState {
      log(10, hours: hours + now.timeIntervalSince(nine) / 3600)
        .state(of: ["chest"], goal: 10, at: nine, calendar)
    }
    #expect(state(152) == .done)
    #expect(state(154) == .ready)
  }
  @Test func restComesBeforeDone() {
    #expect(state(log(10, hours: 10)) == .resting)
  }
  @Test func painComesBeforeRest() {
    let hurts = Pain(part: "chest", level: .mild, at: now - day)
    #expect(state(log(10, hours: 10, pain: hurts)) == .pain)
    #expect(state(log(0, hours: 10, pain: hurts)) == .pain)
    let elsewhere = Pain(part: "knees", level: .strong, at: now - day)
    #expect(state(log(0, hours: 10, pain: elsewhere)) == .ready)
    var gone = hurts
    gone.isGone = true
    #expect(state(log(0, hours: 10, pain: gone)) == .ready)
  }
  @Test func nothingIsDoneWhenThePlanGivesNothing() {
    #expect(state(log(0, hours: 10), goal: 0) == .ready)
  }
}

/// What the graph on Plan is made of.
@Suite struct TheWaySoFar {
  private func log(_ days: [Double]) -> Log {
    Log(
      workouts: days.enumerated().map { index, days in
        let at = now - days * day
        var workout = Workout(
          name: "Chest", plan: 0, began: at, changed: at,
          entries: [
            .init(
              lift: bench, sets: 1,
              start: .init(kg: 80, reps: 8, isFirst: false, warmups: 0, gain: 0))
          ])
        workout.entries[0].done = [Done(kg: 80 + Double(index) * 2.5, reps: 8, left: 2, at: at)]
        return workout
      })
  }
  @Test func anExerciseIsShownFromTheThirdTime() {
    #expect(log([8, 4]).climbs(of: [["chest"]], until: now).isEmpty)
    let climbs = log([12, 8, 4]).climbs(of: [["chest"], ["chest"]], until: now)
    #expect(climbs.map(\.lift.id) == [bench.id])
    #expect(climbs.first?.times.count == 3)
  }
  @Test func nobodyIsBehindForTheTimeBeforeTheyBegan() throws {
    #expect(Log().kept(until: now) == nil)
    let few = try #require(log([1]).kept(until: now))
    #expect(few.done == 1 && few.planned == log([1]).plans.count)
    let many = try #require(log([70, 40, 14, 7]).kept(until: now))
    var changed = log([30, 20, 3])
    var aim = changed.aim
    aim.since = now - 7 * day
    changed.chosen = aim
    #expect(changed.kept(until: now).map { [$0.done, $0.planned] } == [1, changed.plans.count])
    aim.since = now
    changed.chosen = aim
    #expect(changed.kept(until: now) == nil)
    #expect(many.done == 3 && many.planned == 8 * log([1]).plans.count)
  }
}
