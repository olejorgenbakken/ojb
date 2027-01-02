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
private let bench = byID["barbell-bench-press"]!
private let press = Lift(bench)

private func aim(_ goal: Goal, stretches: Bool = false) -> Aim {
  Aim(goal: goal, stretches: stretches, since: now)
}
private func did(_ kg: Double, _ reps: Int, _ left: Int, daysAgo: Double, _ way: Way? = nil)
  -> Exposure
{
  let date = now - daysAgo * day
  return Exposure(date: date, sets: [Done(kg: kg, reps: reps, left: left, at: date)], way: way)
}
private let areas: [Set<String>] = [
  ["chest"], ["biceps"], ["triceps"], ["upper-back"], ["deltoids"], ["quadriceps"], ["hamstring"],
  ["abs"],
]

@Suite struct MusclesThatHelp {
  private func all(_ movements: Set<String>) -> [Exercise] {
    library.filter { movements.contains($0.movement ?? "") }
  }
  @Test func hamstringsDoNotHelpInSquatsLungesAndHipThrusts() {
    let thrusts = all(["hip-extension"]).filter {
      $0.name.contains(/thrust|bridge|frog pump|glute drive|hip (lift|raise)/.ignoresCase())
    }
    let none = all(["squat", "lunge"]) + thrusts
    #expect(!thrusts.isEmpty && none.count > thrusts.count)
    #expect(none.filter { $0.helps.contains("hamstring") }.map(\.id) == [])
    // They still help where the knee stays as it is, as in a kickback.
    #expect(byID["cable-kickback"]?.helps.contains("hamstring") == true)
  }
  @Test func everyRowCountsForTheShoulders() {
    let rows = all(["row"])
    #expect(!rows.isEmpty)
    #expect(rows.filter { Lift($0).share(of: ["deltoids"]) < 0.5 }.map(\.id) == [])
    // Rows are half a set each, so they never stand in for the two direct ones.
    #expect(Lift(byID["machine-seated-cable-row"]!).share(of: ["deltoids"]) == 0.5)
  }
  @Test(arguments: Goal.allCases)
  func twoSessionsTrainTheHamstringsOnBothDaysAndReachTheFloor(goal: Goal) {
    let plans = Program.plans(for: Aim(goal: goal, days: 2))
    let sets = plans.map { plan in
      plan.parts.reduce(0) {
        $0 + Double($1.sets) * Lift(byID[$1.id]!, $1.way).share(of: ["hamstring"])
      }
    }
    #expect(sets.allSatisfy { $0 > 0 } && sets.reduce(0, +) >= Fit.least, "\(sets)")
  }
}

@Suite struct Goals {
  @Test(arguments: Goal.allCases, [false, true])
  func everyWeekIsWholeAndFitsInAnHour(goal: Goal, stretches: Bool) {
    let week = Log().outlook(aim(goal, stretches: stretches), in: byID, now: now)
    let plans = Program.plans(for: aim(goal, stretches: stretches))
    #expect(plans.count == 5)
    #expect(week.sessions.map(\.entries.count) == plans.map(\.parts.count))
    #expect(week.minutes <= (stretches ? 80 : 70))
    // Under four sets a week, no growth can be counted on (10.1007/s40279-025-02344-w).
    for area in areas { #expect(week.sets(of: area) >= 4, "\(area)") }
    #expect(week.sets(of: ["chest"]) >= 10)
    #expect(week.sets(of: ["biceps"]) >= 10)
  }
  @Test func strengthIsHeavyFirstAndTwiceAWeek() {
    let week = Log().outlook(aim(.strength), in: byID, now: now)
    for (_, days) in week.lifts(.heavy) { #expect(days == 2) }
    for session in week.sessions {
      let heavy = session.entries.map { $0.lift.way == .heavy }
      #expect(heavy == heavy.sorted { $0 && !$1 })
    }
    // Five repetitions with two left has to be over 80 % of the most that can be lifted.
    let share = 1 / (1 + Double(5 + Coach.aim) / 30)
    #expect(share > 0.8)
  }
  @Test func powerIsAtMostTwentyFourFastRepetitionsInASession() {
    for session in Log().outlook(aim(.power), in: byID, now: now).sessions {
      let fast = session.entries.filter { $0.lift.way == .fast }
      #expect(fast.reduce(0) { $0 + $1.sets * $1.lift.reps.upperBound } <= 24)
    }
    #expect((0.3...0.7).contains(Coach.speed))
  }
  @Test func stretchingIsUnderTheMostThatHelps() {
    let week = Log().outlook(aim(.size, stretches: true), in: byID, now: now)
    for (entry, days) in week.lifts(.stretch) {
      let minutes = Double(entry.sets * days) * entry.lift.work / 60 / 2
      #expect((4...10).contains(minutes))
    }
    let plain = Log().outlook(aim(.size), in: byID, now: now)
    for area in areas { #expect(week.sets(of: area) == plain.sets(of: area)) }
  }
  @Test func theSameStrengthInOtherRepetitions() {
    let heavy = Lift(bench, .heavy)
    let target = Coach.start(heavy, [did(80, 8, 2, daysAgo: 5)], now: now)
    // 80 × (1 + 10/30) = 106.7, and 106.7 / (1 + 7/30) = 86.5.
    #expect(target == Target(kg: 85, reps: 5, reason: .newWay))
    // And back again, once it has been done heavy.
    let back = Coach.start(press, [did(85, 5, 2, daysAgo: 5, .heavy)], now: now)
    #expect(back == Target(kg: 77.5, reps: 8, reason: .newWay))
    let away = Coach.start(heavy, [did(80, 8, 2, daysAgo: 40)], now: now)
    #expect(away == Target(kg: 75, reps: 5, reason: .away))
  }
  @Test func aNewExerciseStartsFromTheOneMostLikeIt() {
    let log = Log.example(in: byID, until: now)
    let known = log.history(of: "barbell-romanian-deadlift").last!.sets.map(\.kg).max()!
    let session = log.outlook(aim(.strength), in: byID, now: now).sessions[1]
    let start = session.entries.first { $0.lift.id == "barbell-deadlift" }!.start
    #expect(start.isFirst)
    #expect(start.kg <= known && start.kg > known * 0.7)
  }
  @Test func aMachineSaysNothingAboutAFreeBar() {
    let squat = Lift(byID["barbell-squat"]!)
    let legPress = Lift(byID["machine-leg-press"]!)
    #expect(Swap.guess(squat, from: legPress, at: 200) == nil)
    #expect(Swap.guess(legPress, from: squat, at: 100).map { $0 < 100 } == true)
  }
  @Test(arguments: [
    // Another movement.
    ("barbell-deadlift", "barbell-overhead-press"),
    ("barbell-bench-press", "barbell-overhead-press"),
    // The same movement with far less.
    ("barbell-romanian-deadlift", "good-morning"), ("barbell-deadlift", "good-morning"),
    ("barbell-squat", "smith-machine-pistol-squat"), ("barbell-squat", "dumbbell-overhead-squat"),
    ("barbell-deadlift", "kettlebell-swing"), ("machine-leg-press", "machine-hack-squat"),
    ("barbell-deadlift", "barbell-romanian-deadlift"),
    // How much a cable carries differs, and then the bar would be heavier than the stack.
    ("machine-seated-cable-row", "barbell-bent-over-row"),
    // One arm or leg after two. The library does not mark the last two.
    ("machine-seated-cable-row", "seated-single-arm-cable-row"),
    ("lat-pulldown", "single-arm-lat-pulldown"), ("machine-leg-press", "single-leg-press"),
    ("machine-seated-cable-row", "kneeling-single-arm-high-pulley-row"),
    ("barbell-bench-press", "single-arm-floor-press"),
    // A small exercise finds its weight in a set or two.
    ("barbell-curl", "cable-hammer-curls-rope-attachment"),
  ])
  func aWeightThatMayBeTooHeavyIsNotSuggested(from old: String, to new: String) throws {
    let (old, new) = (try #require(byID[old]), try #require(byID[new]))
    #expect(Swap.guess(Lift(new), from: Lift(old), at: 100) == nil)
  }
  @Test(arguments: [
    ("barbell-bench-press", "dumbbell-bench-press", 34.0),
    ("barbell-bench-press", "barbell-incline-bench-press", 70),
    ("dumbbell-bench-press", "barbell-bench-press", 170),
    ("barbell-incline-bench-press", "barbell-bench-press", 85),
    ("barbell-incline-bench-press", "dumbbell-incline-bench-press", 34),
    ("barbell-squat", "front-squat", 70), ("front-squat", "barbell-squat", 85),
    ("barbell-romanian-deadlift", "barbell-deadlift", 85),
  ])
  func aWeightIsSuggestedForTheSameMovement(from old: String, to new: String, kg: Double) throws {
    let (old, new) = (try #require(byID[old]), try #require(byID[new]))
    let guess = try #require(Swap.guess(Lift(new), from: Lift(old), at: 100))
    #expect(abs(guess - kg) < 0.001)
  }
  @Test func aFirstWeightIsOnlyFromWhatWasLiftedLately() {
    let new = Lift(byID["barbell-incline-bench-press"]!)
    func kg(_ lift: Lift, daysAgo days: Double, _ change: (inout Log) -> Void = { _ in }) -> Double
    {
      var log = Log()
      log.workouts = [
        Workout(
          name: "", plan: 0, began: now - days * day, changed: now - days * day,
          entries: [
            .init(
              lift: press, sets: 1,
              start: .init(kg: 100, reps: 8, isFirst: false, warmups: 0, gain: 0),
              done: [Done(kg: 100, reps: 8, left: 2, at: now - days * day)])
          ])
      ]
      change(&log)
      return log.start(lift, replacing: press, now: now).kg
    }
    #expect(kg(new, daysAgo: 5) == 70)
    #expect(kg(new, daysAgo: 30) == new.opening)
    var fast = new
    fast.way = .fast
    #expect(kg(fast, daysAgo: 5) == fast.opening)
    // Three heavy repetitions are not the weight for eight.
    #expect(
      kg(new, daysAgo: 5) {
        $0.workouts[0].entries[0].done = [Done(kg: 100, reps: 3, left: 0, at: now)]
      } < 60)
    #expect(
      kg(new, daysAgo: 5) { $0.hurts(Pain(part: "chest", level: .mild, at: now)) } == new.opening)
  }
  @Test func setsAreHalvedAfterThreeMonthsWithoutTheMuscle() throws {
    var log = Log(chosen: aim(.size))
    let first = log.session(0, in: byID, now: now)
    func sets(daysAgo days: Double, only: String? = nil) -> [Int] {
      var old = first
      old.began = now - days * day
      for index in old.entries.indices where only == nil || old.entries[index].lift.id == only {
        old.entries[index].done = [Done(kg: 20, reps: 8, left: 2, at: old.began)]
      }
      log.workouts = [old]
      return log.session(0, in: byID, now: now).entries.map(\.sets)
    }
    let all = first.entries.map(\.sets)
    #expect(sets(daysAgo: 60) == all)
    #expect(sets(daysAgo: 100) == all.map { ($0 + 1) / 2 })
    // What was never done keeps its sets.
    let one = sets(daysAgo: 100, only: first.entries[0].lift.id)
    #expect(one[0] == (all[0] + 1) / 2 && Array(one.dropFirst()) == Array(all.dropFirst()))
  }
  @Test func fastIsHalfAndStaysThere() {
    let fast = Lift(bench, .fast)
    let first = Coach.start(fast, [did(80, 8, 2, daysAgo: 5)], now: now)
    #expect(first == Target(kg: 52.5, reps: 3, reason: .fast))
    let next = Coach.next(fast, after: Done(kg: 52.5, reps: 3, left: 4, at: now))
    #expect(next == Target(kg: 52.5, reps: 3, reason: .fast))
  }
  @Test func fastSetsSayNothingAboutStrength() {
    var log = Log(chosen: aim(.power))
    log.active = log.session(0, in: byID, now: now)
    #expect(log.active?.current.lift.way == .fast)
    while log.active!.current.lift.way == .fast {
      let target = log.active!.target
      log.active!.log(kg: target.kg, reps: target.reps, left: 4, at: now)
    }
    log.end(at: now, in: library)
    #expect(log.history(of: bench.id).isEmpty)
  }
  @Test func theNewestGoalWinsOnBothDevices() {
    var phone = Log(chosen: aim(.strength))
    var watch = Log(chosen: Aim(goal: .size, since: now - day))
    let (one, two) = (phone, watch)
    phone.merge(two)
    watch.merge(one)
    #expect(phone.aim.goal == .strength)
    #expect(watch.aim.goal == .strength)
  }
  @Test func theGoalIsAssumedUntilItIsChosenOrTrainedFor() {
    var log = Log()
    #expect(log.isNew)
    #expect(!Log(chosen: Aim(since: now)).isNew)
    log.active = log.next(in: byID, now: now)
    #expect(!log.isNew)
    log.end(at: now, in: library)
    #expect(log.isNew, "A session that was left without a set is not training")
  }
  @Test func anAssumedGoalCanBeConfirmedAsItIs() {
    var log = Log()
    log.follow(log.aim, at: now)
    #expect(!log.isNew)
  }
  @Test func aWarmupDoesNotAnswerHowManyWereLeft() {
    var log = Log()
    log.active = log.next(in: byID, now: now)
    log.active?.entries[0].done = [Done(kg: 20, reps: 8, left: 4, at: now, isWarmup: true)]
    #expect(log.hasNeverAnswered)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    #expect(!log.hasNeverAnswered)
    log.end(at: now, in: library)
    #expect(!log.hasNeverAnswered)
  }
  @Test func aSwapBelongsToItsGoal() {
    var log = Log()
    log.changes = [
      Change(
        date: now, kind: .swap(plan: 0, from: bench.id, to: "dumbbell-bench-press"), goal: .size)
    ]
    log.changes[0].answer = .yes
    #expect(log.parts(of: 0)[0].id == "dumbbell-bench-press")
    log.chosen = aim(.strength)
    #expect(log.parts(of: 0)[0].id == bench.id)
  }
  @Test func aLogFromBeforeGoalsIsForSize() throws {
    var file = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Log())) as! [String: Any]
    file["chosen"] = nil
    let log = try JSONDecoder().decode(Log.self, from: JSONSerialization.data(withJSONObject: file))
    #expect(log.aim.asks(Aim()))
  }
}

@Suite struct Swaps {
  private func best(_ id: String, _ way: Way? = nil, _ count: Int = 5) -> [Exercise] {
    Swap.others(for: byID[id]!, way, in: library).prefix(count).map(\.exercise)
  }
  @Test func theBestTrainTheSameWithTheSameMovement() {
    for plan in Goal.allCases.flatMap({ Program.plans(for: aim($0)) }) {
      for part in plan.parts {
        let old = byID[part.id]!
        let found = Swap.others(for: old, part.way, in: library)
        #expect(found.count >= 3, "\(old.name)")
        #expect(found[0].exercise.movement == old.movement || old.id == "machine-leg-extension")
        #expect(found[2].score > 0.6, "\(old.name)")
        #expect(found.allSatisfy { (0...1).contains($0.score) })
      }
    }
  }
  @Test func aBetterChoiceForTheBackSaysSo() throws {
    let match = try #require(
      Swap.others(for: byID["barbell-bent-over-row"]!, in: library).first {
        $0.exercise.back == 0
      })
    #expect(match.why.first == .easierOnBack)
  }
  @Test func onlyWhatThereIsToTrainWith() {
    let home = Swap.others(
      for: bench, in: library, onlyOtherEquipment: false, at: .usual(.home))
    #expect(!home.isEmpty)
    #expect(home.allSatisfy { ["dumbbell", "body", "band"].contains($0.exercise.load) })
  }
  @Test func stretchesAreSwappedForStretches() {
    #expect(best("leg-up-hamstring-stretch").allSatisfy { $0.kind == .stretch })
  }
}

@Suite struct Joints {
  @Test func itIsKnownHowManyWorkWhereThatIsClear() {
    for id in ["smith-press", "paused-squats", "upright-row-w-dumbbells", "dumbbell-hip-thrust"] {
      #expect(byID[id]?.joints == "compound", "\(id)")
    }
    #expect(byID["butterfly-reverse"]?.joints == "isolation")
    // A source says so, and the rule does not.
    #expect(byID["jm-press"]?.joints == "compound")
    // Held, a stretch, and one that is not what its family is.
    for id in ["front-plank", "toe-touch", "reverse-nordic-curl"] {
      #expect(byID[id] != nil && byID[id]?.joints == nil, "\(id)")
    }
  }
  @Test func painStopsWhatBendsTheJointAndNotOnlyWhatTrainsBesideIt() {
    let knee = Pain(part: "knees", isLeft: true, level: .strong, at: now)
    let back = Pain(part: "lower-back", isLeft: nil, level: .strong, at: now)
    #expect(knee.effect(on: Lift(byID["seated-leg-curl"]!)) == .out)
    #expect(knee.effect(on: Lift(byID["leg-up-hamstring-stretch"]!, .stretch)) == .none)
    #expect(back.effect(on: Lift(byID["barbell-squat"]!)) == .out)
    #expect(back.effect(on: Lift(byID["leg-press"] ?? byID["machine-leg-extension"]!)) == .none)
    #expect(knee.effect(on: press) == .none)
    for id in [
      "pull-ups", "lat-pulldown", "dips", "cable-rope-overhead-triceps-extension",
      "hanging-leg-raise",
    ] {
      let lift = Lift(byID[id]!)
      let effects = Pain.Level.allCases.map {
        Pain(part: "deltoids", level: $0, at: now).effect(on: lift)
      }
      #expect(effects == [.lighter, .lighter, .out])
    }
    let shoulder = Pain(part: "deltoids", level: .strong, at: now)
    #expect(shoulder.effect(on: Lift(byID["machine-leg-extension"]!)) == .none)
  }
}

@Suite struct FewerSessions {
  /// `done` is how many sessions there were in each of the last weeks, the newest first.
  private func log(_ done: [Int], days: Int = 4, chosen weeks: Double = 8) -> Log {
    var log = Log()
    log.chosen = Aim(days: days, since: now - weeks * 7 * 86_400)
    for (week, count) in done.enumerated().reversed() {
      for one in (0..<count).reversed() {
        let began = now - (Double(week * 7 + one) + 0.5) * day
        let entry = Workout.Entry(
          lift: press, sets: 1,
          start: .init(kg: 100, reps: 8, isFirst: false, warmups: 0, gain: 0), done: [])
        log.workouts.append(
          Workout(name: "", plan: 0, began: began, changed: began, entries: [entry]))
      }
    }
    return log
  }
  @Test func whatIsDoneIsSuggestedWhenThePlanHasMore() {
    #expect(log([3, 2, 3, 2]).fewer(at: now) == 3)
    #expect(log([1, 1, 1, 1]).fewer(at: now) == 2)
    // They are shown as time went.
    let weeks = log([3, 2, 1, 4]).lastWeeks(at: now)
    #expect(weeks.map(\.count) == [4, 1, 2, 3])
    #expect(weeks.map(\.from) == [28, 21, 14, 7].map { now - $0 * day })
  }
  @Test func aLongPauseIsCountedInDays() {
    var log = log([3, 2])
    let last = log.workouts.last!.began
    #expect(log.daysAway(at: last + day) == nil)
    #expect(log.daysAway(at: last + 9 * day) == 9)
    // Twice the days between two sessions, and five at least.
    let limit = max(5, (14 + log.plans.count - 1) / log.plans.count)
    #expect(log.daysAway(at: last + Double(limit - 1) * day) == nil)
    #expect(log.daysAway(at: last + Double(limit) * day) == limit)
    #expect(Log().daysAway(at: now) == nil)
    log.active = log.workouts.last
    #expect(log.daysAway(at: last + 9 * day) == nil)
  }
  @Test func oneFullWeekABreakOrANewPlanSaysNothing() {
    #expect(log([3, 4, 3, 2]).fewer(at: now) == nil)
    #expect(log([3, 0, 3, 2]).fewer(at: now) == nil)
    #expect(log([3, 2, 3, 2], chosen: 3).fewer(at: now) == nil)
    #expect(log([1, 1, 1, 1], days: 2).fewer(at: now) == nil)
  }
}

@Suite struct Parts {
  private func of(_ id: String) -> Set<MusclePart> {
    Set(MusclePart.allCases.filter { $0.has(byID[id]!) })
  }
  @Test func theUpperChestIsAnInclineOrFromLowToHigh() {
    for id in [
      "barbell-incline-bench-press", "decline-push-up", "cable-low-to-high-fly",
      "high-incline-smith-machine-press", "pike-push-up",
    ] {
      #expect(of(id).contains(.upperChest) && !of(id).contains(.middleChest), "\(id)")
    }
    // Raised hands are the other way round from a raised bench.
    for id in ["barbell-bench-press", "incline-push-up", "cable-pec-fly"] {
      #expect(of(id).contains(.middleChest) && !of(id).contains(.upperChest), "\(id)")
    }
  }
  @Test func aStraightArmPulldownIsForTheLats() {
    #expect(of("straight-arm-lat-pulldown").contains(.lats))
  }
  @Test func anExerciseThatOnlyHelpsIsShownUntilOneForThePartIsDone() {
    func log(_ ids: [String]) -> Log {
      var log = Log()
      log.workouts = [
        Workout(
          name: "", plan: 0, began: now, changed: now,
          entries: ids.map {
            .init(
              lift: Lift(byID[$0]!), sets: 1,
              start: .init(kg: 10, reps: 8, isFirst: false, warmups: 0, gain: 0),
              done: [Done(kg: 10, reps: 8, left: 2, at: now)])
          })
      ]
      return log
    }
    let row = "barbell-bent-over-row"
    #expect(log([row]).mainLift(of: .rearShoulder, in: byID)?.id == row)
    let raise = "barbell-rear-delt-row"
    #expect(byID[raise]!.main.contains("deltoids"))
    #expect(log([row, row, raise]).mainLift(of: .rearShoulder, in: byID)?.id == raise)
    #expect(log([row]).mainLift(of: .upperChest, in: byID) == nil)
  }
}
