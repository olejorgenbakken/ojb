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
    #expect(away == Target(kg: 77.5, reps: 5, reason: .away))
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
    #expect(log.workouts[0].records(before: Log()).isEmpty)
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
    #expect(log.aim == Aim())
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
      for: bench, in: library, onlyOtherEquipment: false, with: ["dumbbell", "body"])
    #expect(!home.isEmpty)
    #expect(home.allSatisfy { ["dumbbell", "body"].contains($0.exercise.load) })
  }
  @Test func stretchesAreSwappedForStretches() {
    #expect(best("leg-up-hamstring-stretch").allSatisfy { $0.kind == .stretch })
  }
}

@Suite struct Joints {
  @Test func painStopsWhatBendsTheJointAndNotOnlyWhatTrainsBesideIt() {
    let knee = Pain(part: "knees", isLeft: true, level: .strong, at: now)
    let back = Pain(part: "lower-back", isLeft: nil, level: .strong, at: now)
    #expect(knee.effect(on: Lift(byID["seated-leg-curl"]!)) == .out)
    #expect(knee.effect(on: Lift(byID["leg-up-hamstring-stretch"]!, .stretch)) == .none)
    #expect(back.effect(on: Lift(byID["barbell-squat"]!)) == .out)
    #expect(back.effect(on: Lift(byID["leg-press"] ?? byID["machine-leg-extension"]!)) == .none)
    #expect(knee.effect(on: press) == .none)
  }
}
