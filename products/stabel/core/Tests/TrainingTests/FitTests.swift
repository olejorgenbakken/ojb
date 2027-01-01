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
private let log = Log.example(in: byID, until: now)

private let kinds = Goal.allCases.flatMap { [Aim(goal: $0), Aim(goal: $0, stretches: true)] }
private func fit(_ aim: Aim, _ minutes: Int) -> Aim {
  var aim = aim
  aim.minutes = minutes
  return log.fitted(aim, in: byID, now: now)
}

/// An hour is a little short for two sessions with all the heavy lifts, and the page says how much.
private func hour(_ goal: Goal, _ days: Int) -> Int { days == 2 && goal != .size ? 65 : 60 }

@Suite struct Lengths {
  @Test(arguments: kinds, [45, 50, 55, 60, 75, 90])
  func noSessionIsLongerThanWanted(aim: Aim, minutes: Int) {
    let week = log.outlook(fit(aim, minutes), in: byID, now: now)
    #expect(week.sessions.count == 5)
    // Two heavy lifts in one session, warmed up, and four stretches: it gets no shorter than 47.
    let isLong = aim.goal == .strength && aim.stretches == true && minutes == 45
    #expect(week.minutes <= (isLong ? 47 : minutes))
  }
  @Test func bothSidesTakeTheirTime() throws {
    let one = Lift(try #require(byID["dumbbell-row-unilateral"]))
    let both = Lift(try #require(byID["machine-seated-cable-row"]))
    #expect(one.work == 80 && both.work == 40 && one.rest == both.rest)
    #expect(Lift(try #require(byID["barbell-landmine-row"])).isOneSided != true)
  }
  /// The weights of somebody new need no warm-up, and those they get to do.
  @Test(arguments: Goal.allCases, [2, 3, 5])
  func thereIsRoomForWarmingUpLater(goal: Goal, days: Int) {
    for minutes in [45, 60, 75] {
      let aim = Log().fitted(Aim(goal: goal, minutes: minutes, days: days), in: byID, now: now)
      // Where the goal needs more than was asked for, the page says how much.
      let longest = Log().outlook(aim, in: byID, now: now).minutes
      #expect(
        longest <= (minutes == 60 ? hour(goal, days) : minutes)
          || days < 4 && goal != .size && minutes < 60, "\(longest)")
      #expect(log.outlook(aim, in: byID, now: now).sessions.allSatisfy { $0.minutes <= longest })
    }
  }
  @Test(arguments: Goal.allCases, [2, 3, 4, 5])
  func absAndShouldersGetTheirOwn(goal: Goal, days: Int) {
    for minutes in [30, 45, 60, 90] {
      let aim = Log().fitted(Aim(goal: goal, minutes: minutes, days: days), in: byID, now: now)
      let entries = Log().outlook(aim, in: byID, now: now).entries
      func direct(_ muscle: String) -> Int {
        entries.filter { $0.lift.main.contains(muscle) }.reduce(0) { $0 + $1.sets }
      }
      #expect(direct("abs") >= 4 && direct("deltoids") >= 2, "\(goal) \(days) \(minutes)")
    }
  }
  /// Strength twice a week gave the same plan whatever came first.
  @Test(arguments: [Area.chest, .quads, .hamstrings, .glutes, .back, .shoulders])
  func whatIsChosenChangesThePlan(area: Area) {
    let aim = Aim(goal: .strength, focus: [area], minutes: 75, days: 2)
    let made = Log().proposal(for: aim, in: byID, now: now)
    let week = made.new
    #expect(made.unmoved.isEmpty && week.minutes <= 75)
    for session in week.sessions {
      #expect(Set(session.entries.map(\.lift.id)).count == session.entries.count)
    }
  }
  @Test(arguments: Goal.allCases, [2, 4])
  func whatIsChosenNeverGetsLess(goal: Goal, days: Int) {
    for minutes in [30, 45, 60] {
      let plain = Aim(goal: goal, minutes: minutes, days: days)
      let known = Log().outlook(Log().fitted(plain, in: byID, now: now), in: byID, now: now)
      for area in [Area.shoulders, .back, .glutes] {
        var aim = plain
        aim.focus = [area]
        let week = Log().outlook(Log().fitted(aim, in: byID, now: now), in: byID, now: now)
        #expect(week.sets(of: [area.rawValue]) >= known.sets(of: [area.rawValue]))
      }
    }
  }
  /// Shoulders help so much in a long week that they once kept the chest from getting more.
  @Test func whatHelpsDoesNotKeepTheChosenBack() {
    func sets(_ goal: Goal, _ minutes: Int, _ area: Area, _ focus: Set<Area>?) -> Double {
      let aim = Aim(goal: goal, focus: focus, minutes: minutes, days: 3)
      return Log().outlook(Log().fitted(aim, in: byID, now: now), in: byID, now: now)
        .sets(of: [area.rawValue])
    }
    #expect(sets(.power, 90, .chest, [.chest]) >= sets(.power, 90, .chest, nil) + 3)
    #expect(sets(.strength, 60, .back, [.back]) >= sets(.strength, 60, .back, nil) + 2)
  }
  @Test func aFastLiftHasOneWarmUpAndTheHeavyOneAfterItAllThree() throws {
    let squat = try #require(byID["barbell-squat"])
    #expect(Coach.warmup(Lift(squat, .fast), to: 60).map(\.kg) == [42.5])
    #expect(Coach.warmup(Lift(squat, .heavy), to: 100).count == 3)
  }
  @Test func sizeUsesWhatTrainsTheMuscleLong() {
    let short = ["machine-seated-calf-raise", "lying-leg-curl", "cable-rope-pushdown"]
    for days in Program.counts {
      for week in Program.weeks(for: Aim(focus: Area.legs, days: days)) {
        #expect(week.flatMap(\.parts).allSatisfy { !short.contains($0.id) })
      }
    }
  }
  @Test(arguments: kinds, [30, 45, 60, 90])
  func whatTheGoalNeedsStays(aim: Aim, minutes: Int) {
    let fitted = fit(aim, minutes)
    let week = log.outlook(fitted, in: byID, now: now)
    let areas: [Set<String>] = [
      ["chest"], ["biceps"], ["triceps"], ["upper-back"], ["deltoids"], ["quadriceps"],
      ["hamstring"], ["gluteal"], ["calves"], ["abs"],
    ]
    for area in areas { #expect(week.sets(of: area) >= 4, "\(area)") }
    for (old, new) in zip(Program.plans(for: aim), fitted.fitted ?? Program.plans(for: aim)) {
      #expect(old.parts[0].id == new.parts[0].id)
      func sets(_ plan: Plan, _ way: Way) -> [Int] {
        plan.parts.filter { $0.way == way }.map(\.sets)
      }
      let fast = zip(sets(old, .fast), sets(new, .fast))
      #expect(fast.allSatisfy { $0 == $1 || minutes <= 45 && $1 == 4 })
      #expect(sets(old, .heavy).map { min($0, 3) } == sets(new, .heavy).map { min($0, 3) })
      #expect(sets(new, .stretch).allSatisfy { $0 >= 2 && $0 % 2 == 0 })
      #expect(new.parts.allSatisfy { $0.sets >= 2 })
    }
  }
  @Test func chestAndArmsLoseTheLeast() {
    let (all, short) = (Aim(), fit(Aim(), 45))
    let (old, new) = [all, short].map { log.outlook($0, in: byID, now: now) }.pair
    func kept(_ area: Set<String>) -> Double { new.sets(of: area) / old.sets(of: area) }
    // Two sessions are only chest and arms, so there they are what there is to cut.
    func lost(_ areas: [String]) -> Double {
      1 - areas.map { kept([$0]) }.reduce(0, +) / Double(areas.count)
    }
    #expect(
      lost(["chest", "biceps", "triceps"]) * 1.25
        < lost(["upper-back", "deltoids", "quadriceps", "hamstring", "gluteal", "calves", "abs"]))
  }
  @Test func oneSetLessIsOneChange() {
    let short = fit(Aim(), 60)
    var long = short
    long.fitted![0].parts[1].sets += 1
    var log = log
    log.chosen = long
    let changes = log.fittings(short, in: byID, now: now)
    #expect(changes.count == 1)
    #expect(changes[0].from > changes[0].to && changes[0].to <= 60)
    #expect(changes[0].parts.map { $0.from - $0.to } == [1])
  }
  @Test func aPlanThatFitsIsLeftAlone() {
    var log = log
    log.chosen = Aim(goal: .strength)
    let aim = fit(Aim(goal: .strength), 60)
    #expect(aim.fitted == Program.plans(for: aim))
    #expect(log.fittings(aim, in: byID, now: now).isEmpty)
  }
  /// An older app stored no plans for the usual week, so the week it had is the one that is followed.
  @Test func aPlanFromAnOlderAppIsTheSameAfterTheUsualOnesChange() {
    var log = Log()
    log.chosen = Aim(since: now)
    #expect(log.plans[0].parts.contains { $0.id == "cable-rope-pushdown" })
    #expect(log.plans[1].parts.contains { $0.id == "machine-seated-calf-raise" })
    #expect(log.plans[4].parts.contains { $0.id == "lying-leg-curl" })
    let old = log.plans
    log.follow(log.fitted(Aim(goal: .strength), in: byID, now: now), at: now)
    #expect(log.chosen?.fitted != nil)
    log.answer(log.changes.last!.id, .no, at: now)
    #expect(log.plans == old)
  }
  @Test func aNewPersonGetsTheNewWeekAndKeepsIt() {
    var log = Log()
    let new = log.plans
    #expect(new == Program.plans(for: Aim()) && new != Program.before(for: Aim()))
    log.keepPlan()
    var other = Log()
    other.merge(log)
    other.workouts = [log.session(0, in: byID, now: now)]
    #expect(log.plans == new && other.plans == new)
  }
  /// A new watch can begin a session before the log has come to it.
  @Test func anEmptyDeviceDoesNotChangeThePlan() {
    var old = Log()
    old.workouts = [old.session(0, in: byID, now: now - 40 * 86_400)]
    let week = Program.before(for: Aim())
    #expect(old.plans == week)
    var empty = Log()
    empty.keepPlan()
    empty.active = empty.session(0, in: byID, now: now)
    var (one, two) = (old, empty)
    one.merge(empty)
    two.merge(old)
    #expect(one.plans == week && two.plans == week)
    // A goal that is chosen is later than both.
    var chosen = old
    chosen.follow(chosen.fitted(Aim(goal: .strength), in: byID, now: now), at: now)
    chosen.merge(two)
    two.merge(chosen)
    #expect(chosen.aim.goal == .strength && two.aim == chosen.aim)
    // Also when it was chosen before the first session on a device that has not got it.
    var (first, late) = (Log(), Log())
    first.follow(first.fitted(Aim(goal: .power), in: byID, now: now), at: now - 86_400)
    late.workouts = [late.session(0, in: byID, now: now)]
    let goal = first.aim
    let before = first
    first.merge(late)
    late.merge(before)
    #expect(first.aim == goal && late.aim == goal)
  }
  /// The plan is made once, and says the same as each part asked for alone.
  @Test func aProposalIsWhatIsFollowed() {
    let choice = Aim(goal: .strength, focus: [.back], minutes: 60, days: 4)
    let made = log.proposal(for: choice, in: byID, now: now)
    #expect(made.aim == log.fitted(choice, in: byID, now: now) && !made.isFitted)
    var next = log
    next.follow(made.aim, at: now)
    let again = next.proposal(for: next.aim, in: byID, now: now)
    #expect(again.isFitted && again.changes.isEmpty && again.unmoved == made.unmoved)
  }
  @Test func moreTimeIsMoreSetsUntilTheyGiveLittle() {
    let old = log.outlook(Aim(), in: byID, now: now)
    let new = log.outlook(fit(Aim(), 90), in: byID, now: now)
    #expect(new.sets(of: ["quadriceps"]) > old.sets(of: ["quadriceps"]))
    for area in ["upper-back", "quadriceps", "hamstring", "calves", "abs"] {
      #expect(new.sets(of: [area]) <= 18)
    }
    #expect(new.sessions.flatMap(\.entries).allSatisfy { $0.sets <= 5 })
  }
  @Test func painAndEasyWeeksDoNotDecideTheLength() {
    var hurt = log
    hurt.hurts(Pain(part: "chest", level: .strong, at: now))
    hurt.changes.append(
      Change(date: now, kind: .easyWeek(until: now + 7 * 86_400), answer: .yes))
    let aim = Aim(minutes: 45)
    #expect(hurt.fitted(aim, in: byID, now: now) == log.fitted(aim, in: byID, now: now))
  }
  @Test func theNextSessionFollowsWhatWasAccepted() {
    var log = log
    log.chosen = fit(Aim(), 45)
    for plan in log.plans.indices {
      let session = log.session(plan, in: byID, now: now)
      #expect(session.entries.map(\.sets) == log.plans[plan].parts.map(\.sets))
    }
  }
  @Test func aSwapStandsInAShorterPlan() {
    var log = log
    log.changes = [
      Change(
        date: now,
        kind: .swap(plan: 0, from: "barbell-bench-press", to: "dumbbell-bench-press"),
        answer: .yes, goal: .size)
    ]
    log.chosen = log.fitted(Aim(minutes: 45), in: byID, now: now)
    #expect(log.parts(of: 0)[0].id == "dumbbell-bench-press")
  }
}
/// Every muscle alone, and every two together.
private let firsts: [Set<Area>] = Area.allCases.indices.flatMap { at in
  Area.allCases[at...].map { [Area.allCases[at], $0] }
}

@Suite struct Priorities {
  private func sets(_ aim: Aim) -> (Area) -> Double {
    let week = log.outlook(aim, in: byID, now: now)
    return { area in week.sets(of: [area.rawValue]) }
  }
  @Test(arguments: Goal.allCases, firsts)
  func whatComesFirstNeverGetsLessInTheSameTime(goal: Goal, areas: Set<Area>) {
    let usual = fit(Aim(goal: goal), 60)
    let first = fit(Aim(goal: goal, focus: areas), 60)
    for area in areas { #expect(sets(first)(area) >= sets(usual)(area), "\(area)") }
    let week = log.outlook(first, in: byID, now: now)
    #expect(week.minutes <= 60 && week.sessions.count == 5)
    for muscle in Area.allCases.map(\.rawValue) {
      #expect(week.sets(of: [muscle]) >= 4, "\(muscle)")
    }
  }
  @Test(arguments: [Area.back, .shoulders, .abs, .quads, .hamstrings, .glutes, .calves])
  func theDifferenceCanBeFelt(area: Area) {
    let usual = sets(Aim())(area)
    // From thirty more adds little, and with rows the shoulders are nearly there already.
    #expect(sets(fit(Aim(focus: [area]), 60))(area) >= min(usual * 1.1, 30))
  }
  @Test func chestStaysWhenTheCoreComesFirst() {
    let core = sets(fit(Aim(focus: [.abs]), 60))
    #expect(core(.chest) >= sets(Aim())(.chest) * 0.9)
  }
  @Test func aGoalSavedBeforePrioritiesIsChestAndArms() throws {
    let old = #"{"goal":"size","stretches":false,"since":0}"#
    let aim = try JSONDecoder().decode(Aim.self, from: Data(old.utf8))
    #expect(aim.areas == [.chest, .biceps, .triceps])
  }
}

@Suite struct Optimizing {
  private let swap = Change(
    date: now, kind: .swap(plan: 0, from: "barbell-bench-press", to: "dumbbell-bench-press"),
    goal: .size)

  @Test func itIsDoneOnceAndThenThereIsNothingLeft() {
    var log = log
    log.changes = [swap]
    let aim = fit(Aim(focus: Area.legs), 60)
    #expect(!log.isFitted(aim, in: byID, now: now))
    log.follow(aim, at: now)
    #expect(log.isFitted(aim, in: byID, now: now))
    #expect(log.parts(of: 0)[0].id == "dumbbell-bench-press")
    #expect(log.fittings(aim, in: byID, now: now).isEmpty)
  }
  @Test func undoTakesAllOfItBackAndRedoDoesItAgain() {
    var log = log
    log.changes = [swap]
    let before = log.plans.indices.map(log.parts)
    log.follow(fit(Aim(goal: .strength, focus: [.back]), 45), at: now)
    #expect(log.changes.count == 1, "The swap belongs to a plan that is no longer followed")
    log.changes = [swap]
    log.chosen = nil
    log.follow(fit(Aim(focus: Area.legs), 45), at: now)
    let after = log.plans.indices.map(log.parts)
    let id = log.changes.last!.id
    log.answer(id, .no, at: now)
    #expect(log.plans.indices.map(log.parts) == before)
    #expect(log.pending.map(\.id) == [swap.id])
    log.answer(id, .yes, at: now)
    #expect(log.plans.indices.map(log.parts) == after)
  }
  @Test func whatIsShownIsWhatIsDone() {
    var log = log
    let aim = fit(Aim(focus: Area.legs), 60)
    let old = log.plans.indices.map(log.parts)
    let shown = log.fittings(aim, in: byID, now: now)
    log.follow(aim, at: now)
    for session in log.plans.indices {
      var sets = Dictionary(uniqueKeysWithValues: old[session].map { ($0.id, $0.sets) })
      for part in shown.first(where: { $0.id == session })?.parts ?? [] {
        #expect(sets[part.id] ?? 0 == part.from)
        sets[part.id] = part.to == 0 ? nil : part.to
      }
      let new = Dictionary(uniqueKeysWithValues: log.parts(of: session).map { ($0.id, $0.sets) })
      #expect(sets == new)
    }
  }
}
extension Array {
  fileprivate var pair: (Element, Element) { (self[0], self[1]) }
}

@Suite struct Days {
  private static let few = Array(2...4)
  private func sets(_ aim: Aim) -> [Double] {
    let week = log.outlook(aim, in: byID, now: now)
    return Area.allCases.map { week.sets(of: [$0.rawValue]) }
  }
  @Test(arguments: Goal.allCases, few)
  func fewerSessionsAreWholeWeeksInAnHour(goal: Goal, days: Int) {
    let aim = fit(Aim(goal: goal, days: days), 60)
    let week = log.outlook(aim, in: byID, now: now)
    #expect(week.sessions.count == days && week.minutes <= hour(goal, days))
    #expect(week.sessions.map(\.entries.count) == log.settled(aim).plans.map(\.parts.count))
    for (area, sets) in zip(Area.allCases, sets(aim)) { #expect(sets >= 4, "\(area)") }
    for (_, days) in week.lifts(.heavy) { #expect(days == (goal == .strength ? 2 : 1)) }
    for session in week.sessions {
      #expect(Set(session.entries.map(\.lift.id)).count == session.entries.count)
      let fast = session.entries.filter { $0.lift.way == .fast }
      #expect(fast.reduce(0) { $0 + $1.sets * $1.lift.reps.upperBound } <= 24)
    }
  }
  /// Two hard days a week for each muscle, whichever number is chosen.
  @Test(arguments: few) func eachMuscleIsTrainedTwice(days: Int) {
    let week = Log().outlook(Aim(days: days), in: byID, now: now)
    for area in Area.allCases {
      #expect(
        week.sessions.count { session in
          session.entries.contains {
            $0.lift.isHard && ($0.lift.main + $0.lift.helps).contains(area.rawValue)
          }
        } >= 2, "\(area)")
    }
  }
  @Test(arguments: few, Area.allCases)
  func whatComesFirstGetsMore(days: Int, area: Area) {
    let at = Area.allCases.firstIndex(of: area)!
    let usual = sets(fit(Aim(days: days), 60))[at]
    #expect(sets(fit(Aim(focus: [area], days: days), 60))[at] >= usual)
  }
  @Test func theStretchesFollowTheNumberOfSessions() {
    for days in Program.counts {
      let week = Log().outlook(Aim(stretches: true, days: days), in: byID, now: now)
      #expect(week.sessions.count == days)
      for (entry, times) in week.lifts(.stretch) {
        #expect((2...6).contains(entry.sets * times / 2), "\(entry.lift.id)")
      }
    }
  }
  @Test func balanceEndsEverySessionAndIsNeverCut() {
    let week = log.outlook(
      fit(Aim(balance: true, days: 3), 45), in: byID, now: now)
    for session in week.sessions {
      #expect(session.entries.last?.lift.id == Program.balance && session.entries.last?.sets == 2)
    }
  }
  @Test func goingFromFiveToThreeAndBackShowsWhatHappens() {
    var log = log
    log.changes = [
      Change(
        date: now, kind: .swap(plan: 4, from: "machine-leg-press", to: "barbell-squat"),
        goal: .size)
    ]
    let aim = fit(Aim(days: 3), 60)
    #expect(!log.aim.asks(aim) && log.aim.asks(Aim(days: 5)))
    let shown = log.fittings(aim, in: byID, now: now)
    #expect(shown.map(\.id) == Array(0..<5))
    #expect(shown[3].name == nil && shown[3].to == 0 && shown[0].was != nil)
    log.follow(aim, at: now)
    #expect(log.plans.count == 3 && log.nextPlan < 3)
    #expect(log.pending.isEmpty)
    _ = log.next(in: byID, now: now)
    let back = log.fittings(fit(Aim(), 60), in: byID, now: now)
    #expect(back[4].was == nil && back[4].from == 0)
  }
  @Test func aSwapNeverGivesTheSameExerciseTwice() {
    var log = log
    log.chosen = Aim(days: 3)
    log.changes = [
      Change(
        date: now, kind: .swap(plan: 0, from: "barbell-squat", to: "lat-pulldown"),
        answer: .yes, goal: .size)
    ]
    let ids = log.parts(of: 0).map(\.id)
    #expect(Set(ids).count == ids.count)
  }
}

@Suite struct LessTimeToday {
  /// Every session of the week, for every goal.
  private static let sessions: [(Log, Workout)] = kinds.flatMap { aim in
    let log = log.settled(aim)
    return log.plans.indices.map { (log, log.session($0, in: byID, now: now)) }
  }
  @Test func itFitsAndKeepsWhatTheSessionIsBuiltAround() {
    for (log, whole) in Self.sessions {
      for minutes in log.times(for: whole) {
        let short = log.shortened(whole, to: minutes)
        #expect(short.seconds <= Double(minutes * 60) && minutes < whole.minutes)
        #expect(short.entries.first?.lift == whole.entries.first?.lift)
        for entry in short.entries {
          let old = whole.entries.first { $0.lift == entry.lift }!
          #expect(entry.sets <= old.sets && entry.start.kg == old.start.kg)
          #expect(entry.start.reps == old.start.reps && entry.start.warmups >= old.start.warmups)
        }
        func sets(_ workout: Workout, _ way: Way) -> [Int] {
          workout.entries.filter { $0.lift.way == way }.map(\.sets)
        }
        #expect(sets(short, .fast) == sets(whole, .fast))
        #expect(sets(short, .heavy).map { min($0, 3) } == sets(whole, .heavy).map { min($0, 3) })
      }
      #expect(
        log.shortened(whole, to: whole.minutes + 1).entries.map(\.sets) == whole.entries.map(\.sets)
      )
    }
    #expect(Self.sessions.contains { !$0.0.times(for: $0.1).isEmpty })
  }
  @Test func stretchesGoFirst() {
    for (log, whole) in Self.sessions
    where whole.entries.contains(where: { $0.lift.way == .stretch }) {
      for minutes in log.times(for: whole) {
        let short = log.shortened(whole, to: minutes)
        let isStretched = short.entries.contains { $0.lift.way == .stretch }
        let kept = zip(whole.entries.filter { $0.lift.way != .stretch }, short.entries)
        #expect(!isStretched || kept.allSatisfy { $0.sets == $1.sets })
      }
    }
  }
  @Test func whatWasLeftOutComesBackTheNextTime() throws {
    var isSeen = false
    for (log, whole) in Self.sessions {
      guard
        let minutes = log.times(for: whole).first(where: {
          log.shortened(whole, to: $0).entries.count < whole.entries.count
        })
      else { continue }
      let short = log.shortened(whole, to: minutes)
      let out = Set(whole.entries.map(\.lift.id)).subtracting(short.entries.map(\.lift.id))
      var after = log
      var done = short
      for index in done.entries.indices {
        done.entries[index].done = [Done(kg: 10, reps: 8, left: 2, at: now)]
      }
      (done.ended, done.began) = (now, max(now, log.aim.since))
      after.workouts.append(done)
      // With as little to cut, what stood over is done now.
      guard let next = after.times(for: whole).last else { continue }
      let ids = Set(after.shortened(whole, to: next).entries.map(\.lift.id))
      let first = Set(log.shortened(whole, to: next).entries.map(\.lift.id))
      let again = Set(whole.entries.map(\.lift.id)).subtracting(ids).intersection(out)
      let before = Set(whole.entries.map(\.lift.id)).subtracting(first).intersection(out)
      #expect(again.count <= before.count)
      if !before.isEmpty, again.count < before.count { isSeen = true }
    }
    #expect(isSeen)
  }
}

@Suite struct WhatIsLeftOut {
  private func made(_ aim: Aim) -> (aim: Aim, week: Outlook) {
    let made = log.fitted(aim, in: byID, now: now)
    return (made, log.outlook(made, in: byID, now: now))
  }
  @Test(arguments: Without.allCases, Goal.allCases)
  func nothingOfItIsInThePlan(without: Without, goal: Goal) {
    for days in [2, 3, 5] {
      let (aim, week) = made(Aim(goal: goal, days: days, without: [without]))
      #expect(week.sessions.count == days)
      for part in aim.plans.flatMap(\.parts) {
        #expect(byID[part.id].map(without.covers) == false, "\(part.id)")
      }
      #expect(week.minutes <= hour(goal, days), "\(goal) \(days) \(week.minutes)")
      // Others take their place, so every muscle is still trained.
      for area in Area.allCases {
        #expect(week.sets(of: [area.rawValue]) > 0, "\(area) \(goal) \(days)")
      }
    }
  }
  @Test(arguments: Goal.allCases)
  func thighsAreTrainedWithoutSquatsAndLoadOnTheBack(goal: Goal) {
    for days in [2, 3, 5] {
      let week = made(Aim(goal: goal, days: days, without: [.squats, .back])).week
      #expect(week.sets(of: [Area.quads.rawValue]) >= 4, "\(goal) \(days)")
    }
  }
  @Test func allOfItLeavesAPlan() {
    let (aim, week) = made(Aim(without: Set(Without.allCases)))
    #expect(!aim.plans.isEmpty && week.sessions.allSatisfy { !$0.entries.isEmpty })
    #expect(aim.plans.flatMap(\.parts).allSatisfy { byID[$0.id].map(aim.allows) == true })
  }
  @Test func namedOnesAreAlwaysOrNeverThere() throws {
    let first = made(Aim()).aim.plans[0].parts[0].id
    let (aim, _) = made(Aim(never: [first]))
    #expect(!aim.plans.flatMap(\.parts).contains { $0.id == first })
    let extra = try #require(
      byID.values.filter {
        $0.main.first == "biceps" && $0.kind == .strength && $0.isHeld != true
          && !Program.known.contains($0.id)
      }.map(\.id).min())
    for minutes in [30, 60] {
      let with = made(Aim(minutes: minutes, always: [extra])).aim
      #expect(with.plans.flatMap(\.parts).contains { $0.id == extra })
    }
    // Asked for by name, it is there although its kind is left out.
    let squat = made(Aim(without: [.squats], always: ["barbell-squat"])).aim
    #expect(squat.plans.flatMap(\.parts).contains { $0.id == "barbell-squat" })
  }
  @Test func anotherAnswerIsAnotherPlanAndNoAnswerIsTheOldOne() throws {
    #expect(!Aim().asks(Aim(without: [.jumping])))
    #expect(Aim(without: []).asks(Aim()))
    let old = String(decoding: try JSONEncoder().encode(Aim()), as: UTF8.self)
    #expect(!old.contains("without") && !old.contains("never"))
  }
}
