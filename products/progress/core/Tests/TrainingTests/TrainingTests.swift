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

private func did(_ sets: [(Double, Int, Int)], daysAgo: Double = 5) -> Exposure {
  let date = now - daysAgo * day
  return Exposure(date: date, sets: sets.map { Done(kg: $0.0, reps: $0.1, left: $0.2, at: date) })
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
    #expect(target == Target(kg: 72.5, reps: 5, reason: .away))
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
  @Test func pairsAreDoneInTurnAndEverythingIsDoneInTheEnd() {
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
    let pair = order.filter { ["dumbbell-curl", "cable-rope-pushdown"].contains($0) }
    #expect(
      pair == [
        "dumbbell-curl", "cable-rope-pushdown", "dumbbell-curl", "cable-rope-pushdown",
        "dumbbell-curl", "cable-rope-pushdown",
      ])
  }
  @Test func undoTakesBackTheLastSetEvenInAnotherExercise() {
    var workout = Log().next(in: byID, now: now)
    workout.at = 2
    workout.log(kg: 12, reps: 12, left: 2, at: now)
    #expect(workout.at == 3)
    workout.undo(at: now)
    #expect(workout.at == 2 && workout.current.done.isEmpty && workout.restUntil == nil)
  }
  @Test func laterKeepsTheExerciseAndGoesToTheNext() {
    var workout = Log().next(in: byID, now: now)
    workout.later(at: now)
    #expect(workout.current.lift.id == "dumbbell-incline-bench-press")
    #expect(workout.entries.last?.lift.id == "barbell-bench-press")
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
  @Test func sayingItIsGoneTakesNothingOutAndBringsTheWeightBack() throws {
    var log = Log.example(in: byID, until: now)
    log.active = log.next(in: byID, now: now)
    let before = try #require(log.active)
    let part = before.entries[0].lift.main[0]
    log.hurts(Pain(part: part, level: .mild, at: now))
    #expect(log.active!.entries[0].start.kg < before.entries[0].start.kg)
    log.hurts(Pain(part: part, level: .mild, at: now, isGone: true))
    #expect(log.active!.entries.map(\.start.kg) == before.entries.map(\.start.kg))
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
    var log = trained([80, 80, 80, 80, 80, 80])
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
  @Test func asksOnceAndSwapsNothingBeforeTheAnswer() {
    let log = trained([80, 80, 80, 80, 80, 80], says: .waiting)
    #expect(log.changes.map(\.answer) == [.waiting])
    for plan in Program.plans(for: Aim()).indices {
      #expect(log.parts(of: plan) == Program.plans(for: Aim())[plan].parts)
    }
    let kept = trained([80, 80, 80, 80, 80, 80], says: .no).changes.map(\.kind)
    #expect(Set(kept).count == kept.count)
  }
  @Test func aQuestionGoesAwayWhenItGoesUpAgain() {
    #expect(trained([80, 80, 80, 80, 90, 95], says: .waiting).changes.isEmpty)
  }
  @Test func nothingChangesWhileItGoesUp() {
    #expect(trained([70, 72.5, 75, 77.5, 80, 82.5]).changes.isEmpty)
    let log = Log.example(in: byID, until: now)
    #expect(log.changes.isEmpty && log.workouts.count > 35)
  }
  @Test func someoneWhoOnlyKeepsTheirStrengthIsNotMovedAround() {
    let swaps = trained(Array(repeating: 80, count: 10)).changes
    #expect(swaps.count > 1 && swaps.count <= 7)
    for (one, next) in zip(swaps, swaps.dropFirst()) {
      #expect(next.date.timeIntervalSince(one.date) >= 7 * day)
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

@Suite struct ProgressAndMonths {
  private func workout(_ kg: Double, _ date: Date, way: Way? = nil, isEasy: Bool = false) -> Workout
  {
    var lift = bench
    lift.way = way
    let entry = Workout.Entry(
      lift: lift, sets: 1, together: nil,
      start: .init(kg: kg, reps: 8, isFirst: false, warmups: 0, gain: 0),
      done: [
        Done(kg: kg / 2, reps: 8, left: 9, at: date, isWarmup: true),
        Done(kg: kg, reps: 8, left: 2, at: date),
      ])
    return Workout(
      name: "A", plan: 0, began: date, changed: date, isEasy: isEasy, entries: [entry])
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
    // Estimated from ten repetitions: 80 and 96.
    #expect(times.gain == 16)
    #expect(Array(times.prefix(1)).gain == nil)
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
