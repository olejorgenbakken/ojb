import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let day = 86_400.0
private let press: Lift = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  let all = try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
  return Lift(all.first { $0.id == "machine-leg-press" }!)
}()

/// What is recorded in other apps, in the energy of the food plan and in how active someone is.
@Suite struct OtherSessions {
  private func diary(_ sex: Person.Sex = .male, age: Int = 40, height: Double = 180, kg: Double = 80)
    -> Diary
  {
    var diary = Diary()
    diary.person = Person(
      sex: sex, birth: Calendar.current.date(byAdding: .year, value: -age, to: now), height: height)
    diary.weigh(Weighing(at: now, kg: kg))
    return diary
  }
  /// Nine, the first 21 days ago and one every other day.
  private func nine<T>(_ one: (Date) -> T) -> [T] {
    (0..<9).map { one(now - Double(21 - 2 * $0) * day) }
  }
  private func plan(_ cardio: Cardio, _ log: Log = Log(), _ diary: Diary? = nil) throws -> (
    others: Double, level: Person.Activity, burned: Int, kcal: Int
  ) {
    let diary = diary ?? self.diary()
    let kg = try #require(diary.kg)
    let besides = cardio.besides(log, at: now)
    let level = diary.activity(steps: 6000, sessions: Int(besides.sessions.rounded()))
    let training = log.energy(kg: kg, at: now) + besides.energy * kg
    let plan = try #require(
      diary.draft(.lose, goal: nil, level, training: training, at: now))
    return (besides.energy * kg, level, plan.burned, plan.kcal)
  }
  private func logged(_ at: Date) -> Log {
    let start = Workout.Start(kg: 100, reps: 8, isFirst: false, warmups: 0, gain: 0)
    var workout = Workout(
      name: "", plan: 0, began: at, changed: at,
      entries: [Workout.Entry(lift: press, sets: 3, start: start)])
    workout.log(kg: 100, reps: 8, left: 2, at: at + 300)
    var log = Log()
    log.workouts = [workout]
    return log
  }
  private func rides() -> [Effort] { nine { Effort(at: $0, minutes: 45, mets: nil)! } }
  private func lifting(_ minutes: Double, isCore: Bool = false) -> [Lifting] {
    nine { Lifting(at: $0, minutes: minutes, isCore: isCore) }
  }

  @Test func withoutAnyTheNumbersAreAsBefore() throws {
    let plan = try plan(Cardio())
    #expect(plan.others == 0 && plan.level == .low && plan.burned == 2840 && plan.kcal == 2400)
  }
  @Test func ridesGiveNoStepsAndRaiseTheLevel() throws {
    let plan = try plan(Cardio(rides()))
    #expect(abs(plan.others - 128.6) < 0.1 && plan.level == .active)
    #expect(plan.burned == 3020 && plan.kcal == 2580)
  }
  @Test func runsAreAlreadyInTheSteps() throws {
    let runs = nine { Effort(at: $0, minutes: 40, mets: 7.5, hasSteps: true)! }
    let plan = try plan(Cardio(runs))
    #expect(abs(plan.others - 148.6) < 0.1 && plan.level == .low && plan.kcal == 2400)
  }
  @Test func muchSwimmingRaisesTheLowestEnergy() throws {
    let swims = nine { Effort(at: $0, minutes: 200, mets: 9)! }
    let woman = diary(.female, age: 30, height: 168, kg: 65)
    let plan = try plan(Cardio(swims), Log(), woman)
    #expect(abs(plan.others - 742.9) < 0.1 && plan.level == .active)
    #expect(plan.burned == 2400 && plan.kcal == 2130)
  }
  @Test func oneLongHikeIsSharedOverTwoWeeks() throws {
    let hike = Effort(at: now - 2 * day, minutes: 600, mets: 5.3, hasSteps: true)!
    let plan = try plan(Cardio([hike]))
    #expect(abs(plan.others - 245.7) < 0.1 && plan.level == .low && plan.kcal == 2400)
  }
  @Test func aRideThatIsASessionHereCountsOnce() throws {
    let tenth = Effort(at: now - day, minutes: 45, mets: nil)!
    let besides = Cardio(rides() + [tenth]).besides(logged(now - day + 900), at: now)
    #expect(abs(besides.energy * 80 - 128.6) < 0.1)
  }
  @Test func strengthElsewhereCounts() throws {
    let plan = try plan(Cardio(lifting: lifting(60)))
    #expect(abs(plan.others - 85.7) < 0.1 && plan.level == .active)
    #expect(plan.burned == 3020 && plan.kcal == 2580)
    // One that was forgotten to be ended counts for an hour and a half.
    let long = Cardio(lifting: lifting(600)).besides(Log(), at: now)
    #expect(abs(long.energy * 80 - 128.6) < 0.1)
  }
  @Test func coreTrainingIsNoSession() throws {
    let plan = try plan(Cardio(lifting: lifting(30, isCore: true)))
    #expect(abs(plan.others - 30.9) < 0.1 && plan.level == .low && plan.kcal == 2400)
    #expect(Cardio(lifting: lifting(30)).efforts.isEmpty)
  }
  @Test func strengthThatOverlapsASessionHereOrCardioCountsOnce() {
    let tenth = Lifting(at: now - day, minutes: 60)
    let log = logged(now - day - 240)
    let besides = Cardio(lifting: lifting(60) + [tenth]).besides(log, at: now)
    #expect(abs(besides.energy * 80 - 85.7) < 0.1)
    // Nothing is left over of one that a second app has for longer.
    let longer = Lifting(at: now - day + 120, minutes: 90)
    let twice = Cardio(lifting: lifting(60) + [tenth, longer]).besides(log, at: now)
    #expect(abs(twice.energy * 80 - 85.7) < 0.1)
    let ride = Effort(at: now - day + 3000, minutes: 45, mets: nil)!
    let both = Cardio([ride], lifting: [tenth]).besides(Log(), at: now)
    #expect(abs(both.energy - 0.75 * 5 / 14) < 0.001)
  }
}
