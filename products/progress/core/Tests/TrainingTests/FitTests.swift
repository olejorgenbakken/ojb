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

@Suite struct Lengths {
  @Test(arguments: kinds, [45, 50, 55, 60, 75, 90])
  func noSessionIsLongerThanWanted(aim: Aim, minutes: Int) {
    let week = log.outlook(fit(aim, minutes), in: byID, now: now)
    #expect(week.sessions.count == 5)
    #expect(week.minutes <= minutes)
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
      #expect(sets(old, .fast) == sets(new, .fast))
      #expect(sets(old, .heavy).map { min($0, 3) } == sets(new, .heavy).map { min($0, 3) })
      #expect(sets(new, .stretch).allSatisfy { $0 >= 2 && $0 % 2 == 0 })
      #expect(new.parts.allSatisfy { $0.sets >= 2 })
    }
  }
  @Test func chestAndArmsLoseTheLeast() {
    let (all, short) = (Aim(), fit(Aim(), 45))
    let (old, new) = [all, short].map { log.outlook($0, in: byID, now: now) }.pair
    func kept(_ area: Set<String>) -> Double { new.sets(of: area) / old.sets(of: area) }
    let rest = [["upper-back"], ["deltoids"], ["quadriceps"], ["calves"], ["abs"]].map {
      kept(Set($0))
    }
    for area in ["chest", "biceps", "triceps"] { #expect(kept([area]) > rest.max()!) }
  }
  @Test func oneMinuteTooMuchIsOneSet() {
    let short = fit(Aim(), 60)
    let changes = log.fittings(short, in: byID, now: now)
    #expect(changes.count == 1)
    #expect(changes[0].from == 61 && changes[0].to <= 60)
    #expect(changes[0].parts.map { $0.from - $0.to } == [1])
  }
  @Test func aPlanThatFitsIsLeftAlone() {
    let aim = fit(Aim(goal: .strength), 60)
    #expect(aim.fitted == nil)
    #expect(log.fittings(aim, in: byID, now: now).isEmpty)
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
extension Array {
  fileprivate var pair: (Element, Element) { (self[0], self[1]) }
}
