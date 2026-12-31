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
private let bench = Lift(byID["barbell-bench-press"]!)

/// A session where the first lift is heavy enough to warm up for.
private func strong() -> Log {
  let entry = Workout.Entry(
    lift: bench, sets: 3, together: nil, start: .init(kg: 100, reps: 6, isFirst: false, warmups: 0, gain: 0),
    done: [Done(kg: 100, reps: 6, left: 2, at: now - 3 * 86_400)])
  var log = Log()
  log.workouts = [
    Workout(
      name: "A", plan: 4, began: now - 3 * 86_400, changed: now - 3 * 86_400, entries: [entry])
  ]
  return log
}
private func session(_ log: Log) -> Workout {
  (0..<log.plans.count).map { log.session($0, in: byID, now: now) }
    .first { $0.entries.contains { $0.start.warmups > 1 } }
    ?? log.session(0, in: byID, now: now)
}

@Suite struct Choices {
  @Test func restIsScaledAndStretchesAreNot() {
    var stretch = bench
    stretch.way = .stretch
    #expect(Options().rest(after: bench) == bench.rest)
    #expect(Options(rest: .shorter).rest(after: bench) == 120)
    #expect(Options(rest: .longer).rest(after: bench) == 240)
    let raise = Lift(byID["dumbbell-lateral-raise"]!)
    #expect(Options(rest: .shorter).rest(after: raise) == 60)
    #expect(Options(rest: .longer).rest(after: raise) == 100)
    var fast = bench
    fast.way = .fast
    #expect(Options(rest: .shorter).rest(after: fast) == 90)
    for rest in Options.Rest.allCases {
      #expect(Options(rest: rest).rest(after: stretch) == stretch.rest)
    }
  }
  @Test func timeFollowsTheRestAndThePlanStays() {
    var log = strong()
    let before = session(log)
    log.choose(Options(rest: .longer), at: now)
    let after = log.session(before.plan, in: byID, now: now)
    #expect(after.minutes > before.minutes)
    #expect(after.entries.map(\.sets) == before.entries.map(\.sets))
    #expect(after.entries.map(\.start) == before.entries.map(\.start))
    #expect(log.plans == strong().plans)
    #expect(log.pending.isEmpty)
  }
  @Test func warmUpsGoAndComeBackInASessionThatIsOn() throws {
    var log = strong()
    log.active = session(log)
    let warmups = try #require(log.active).entries.map(\.start.warmups)
    #expect(warmups.contains { $0 > 0 })
    log.choose(Options(warmsUp: false), at: now)
    #expect(log.active?.entries.allSatisfy { $0.start.warmups == 0 } == true)
    #expect(log.active?.grown.entries.allSatisfy { $0.start.warmups == 0 } == true)
    #expect(session(log).entries.allSatisfy { $0.start.warmups == 0 })
    log.choose(Options(), at: now + 1)
    #expect(log.active?.entries.map(\.start.warmups) == warmups)
  }
  @Test func lighterRepsAreAdvisedOnceBeforeTheFirstHeavyLift() throws {
    var log = strong()
    var usual = session(log)
    for at in usual.entries.indices {
      usual.at = at
      #expect(!usual.isUnwarmed)
    }
    let plan = session(log).plan
    log.choose(Options(warmsUp: false), at: now)
    var workout = log.session(plan, in: byID, now: now)
    let heavy = try #require(
      workout.entries.firstIndex { !Coach.warmup($0.lift, to: $0.start.kg).isEmpty })
    workout.at = heavy
    #expect(workout.isUnwarmed)
    workout.log(kg: workout.target.kg, reps: workout.target.reps, left: 2, at: now)
    for at in workout.entries.indices {
      workout.at = at
      #expect(!workout.isUnwarmed)
    }
    // A light one says nothing.
    var light = log.session(plan, in: byID, now: now)
    light.at = heavy
    light.entries[heavy].start.kg = light.entries[heavy].lift.lightest
    #expect(!light.isUnwarmed)
  }
  @Test func anExerciseThatHasBegunKeepsItsWarmUp() throws {
    var log = strong()
    var workout = session(log)
    workout.at = try #require(workout.entries.firstIndex { $0.start.warmups > 1 })
    let target = workout.target
    workout.log(kg: target.kg, reps: target.reps, left: 4, at: now)
    log.active = workout
    log.choose(Options(warmsUp: false), at: now)
    #expect(log.active?.target.reason == .warmup)
  }
  @Test func aChoiceReachesASessionThatWentOnElsewhere() throws {
    var phone = strong()
    phone.active = session(phone)
    var watch = phone
    phone.choose(Options(rest: .longer, warmsUp: false), at: now)
    let target = try #require(watch.active).target
    watch.active?.log(kg: target.kg, reps: target.reps, left: 2, at: now + 2)
    let before = phone
    phone.merge(watch)
    watch.merge(before)
    #expect(phone.active?.options == phone.options)
    #expect(phone.active?.options?.rest == .longer)
    #expect(watch.active == phone.active)
    #expect(phone.active?.entries.allSatisfy { !$0.done.isEmpty || $0.start.warmups == 0 } == true)
    let once = phone
    phone.merge(watch)
    #expect(phone == once)
  }
  @Test func theNewestChoiceCountsOnBothDevices() throws {
    var (phone, watch) = (Log(), Log())
    watch.choose(Options(rest: .longer), at: now)
    phone.choose(Options(rest: .shorter), at: now + 1)
    watch.merge(phone)
    phone.merge(watch)
    #expect(watch.options?.rest == .shorter)
    #expect(phone.options == watch.options)
    let saved = try JSONDecoder().decode(Log.self, from: JSONEncoder().encode(phone))
    #expect(saved.options == phone.options)
  }
}
