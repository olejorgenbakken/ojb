import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let day = 86_400.0
private let library: [Exercise] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  return try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
}()
private let byID = Dictionary(uniqueKeysWithValues: library.map { ($0.id, $0) })
private let press = "machine-leg-press"
private let cable = "machine-seated-cable-row"

/// The same number is another weight on another machine, so each place has its own.
@Suite struct MachinesAtPlaces {
  private let hotel = {
    var gym = Spot.usual(.gym)
    gym.name = "Other gym"
    return gym
  }()
  /// Sessions with one exercise, `days` before now, at the place that is chosen.
  private func train(
    _ log: inout Log, _ id: String, kg: Double, days: Double, reps: Int = 10, isOld: Bool = false
  ) {
    let at = now - days * day
    var workout = log.next(in: byID, now: at)
    let lift = log.spot.lift(byID[id]!)
    workout.entries = [
      Workout.Entry(lift: lift, sets: 1, start: log.start(lift, now: at))
    ]
    workout.entries[0].start.warmups = 0
    workout.log(kg: kg, reps: reps, left: 2, at: at)
    if isOld {
      (workout.entries[0].done[0].place, workout.entries[0].lift.place) = (nil, nil)
    }
    log.workouts.append(workout)
  }
  private func kg(_ log: Log, _ id: String) -> Double {
    log.start(log.spot.lift(byID[id]!), now: now).kg
  }
  private var away: Log {
    var log = Log()
    log.save(.gym, at: now - 60 * day)
    log.save(hotel, at: now - 60 * day)
    log.choose(Spot.gym.id, at: now - 60 * day)
    return log
  }

  @Test func aNewPlaceStartsLighterAndBothAreKept() throws {
    var log = away
    train(&log, press, kg: 100, days: 6)
    #expect(kg(log, press) >= 100)
    log.choose(hotel.id, at: now - 4 * day)
    let new = kg(log, press)
    #expect(new < 100 && new >= 75)
    train(&log, press, kg: 60, days: 3)
    #expect(kg(log, press) < 70)
    log.choose(Spot.gym.id, at: now - 2 * day)
    #expect(kg(log, press) >= 100)
    let read = try JSONDecoder().decode(Log.self, from: JSONEncoder().encode(log))
    #expect(read == log && read.workouts[1].entries[0].done[0].place == hotel.id)
  }
  private func lift(_ id: String, _ unit: WeightUnit, _ weights: Weights) -> Lift {
    var gym = Spot.usual(.gym)
    let machine = Apparatus(name: "One", exercise: id, unit: unit, weights: weights, changed: now)
    gym.put(machine, at: now)
    gym.selectedMachines = [id: machine.id]
    return gym.lift(byID[id]!)
  }
  /// 10 kg was told for the machine in kilos, and was then 22.05 lb on the one in pounds.
  @Test func aNumberForOneMachineIsNotUsedOnAnother() throws {
    let kilos = Weights(from: 5, to: 100, step: 5), pounds = Weights(from: 10, to: 200, step: 2.5)
    var workout = Log().next(in: byID, now: now)
    workout.entries[0].lift = lift(cable, .kg, kilos)
    workout.entries[0].start = Workout.Start(kg: 10, reps: 10, isFirst: true, warmups: 0, gain: 0)
    let told = try #require(workout.planned)
    #expect(told.kg == 10 && workout.allows(Wish(set: told.set, skips: false), at: now))

    var other = workout
    other.entries[0].lift = lift(cable, .lb, pounds)
    other.entries[0].start = Log().start(other.entries[0].lift, now: now)
    let planned = try #require(other.planned)
    #expect(planned.hearing(told, after: planned) == planned && other.shown(told) == planned)
    #expect(!other.allows(Wish(set: told.set, skips: false), at: now))
    #expect(isThere(planned.kg, on: other.current.lift))

    // The same machine is in pounds after a set in kilos.
    workout.log(kg: 10, reps: 10, left: 2, at: now)
    workout.at = 0
    var machine = try #require(workout.current.lift.machine)
    (machine.unit, machine.weights) = (.lb, pounds)
    var gym = Spot.usual(.gym)
    (gym.machines, gym.selectedMachines) = ([machine], [cable: machine.id])
    workout.entries[0].lift = gym.lift(byID[cable]!)
    #expect(workout.target.reason == .same && isThere(workout.target.kg, on: workout.current.lift))
    #expect(abs(WeightUnit.lb.value(workout.target.kg) - 20) < 0.000_001)
  }
  private func isThere(_ kg: Double, on lift: Lift) -> Bool {
    abs(lift.lighter(kg) - kg) < 0.000_001
  }
  @Test func theCrownOnlyGivesWeightsThereAre() {
    func all(_ lift: Lift, from kg: Double, by steps: [Int]) -> [Double] {
      steps.map { (lift.unit.value(lift.turned(kg, by: $0)) * 1000).rounded() / 1000 }
    }
    let odd = lift(press, .kg, Weights(from: 7, to: 52, step: 5))
    #expect(all(odd, from: 12, by: [-3, -1, 1, 2, 20]) == [7, 7, 17, 22, 52])
    #expect(all(odd, from: 3, by: [1]) == [7])
    let pounds = lift(cable, .lb, Weights(from: 12.5, to: 100, step: 5))
    #expect(all(pounds, from: WeightUnit.lb.kilograms(22.5), by: [-1, 1]) == [17.5, 27.5])
    // The heaviest is less than a whole step from the one before.
    #expect(all(pounds, from: WeightUnit.lb.kilograms(97.5), by: [1, 2]) == [100, 100])
    #expect(all(pounds, from: pounds.heaviest, by: [-1]) == [97.5])
    #expect(pounds.position(of: pounds.heaviest) == 18)
    // The steps are not known here, so they are the usual ones, and none is allowed.
    let bar = Lift(byID["barbell-bench-press"]!)
    #expect(all(bar, from: 0, by: [1, 2]) == [20, 22.5])
    #expect(all(bar, from: 20, by: [-1, 1]) == [0, 22.5])
    // A typed number between two goes to the next one in the direction it is turned.
    #expect(all(bar, from: 21.3, by: [-1, 1]) == [20, 22.5])
    #expect(bar.position(of: 21.3) == bar.position(of: 20))
    // Just over the lightest there is one step under, and turning down never adds weight.
    #expect(odd.crownRange(for: 9).lowerBound == -1 && odd.turned(9, by: -1) == 7)
    #expect(odd.crownRange(for: 7).lowerBound == 0 && odd.crownRange(for: 12).lowerBound == 0)
    #expect(odd.turned(3, by: -1) == 3)
    // Anything can be typed on the phone, and it stays until it is turned.
    let huge = 1e20
    #expect(bar.crownRange(for: huge).upperBound == Double(bar.position(of: huge)))
    #expect(bar.turned(huge, by: -1) < huge && bar.turned(huge, by: 1) > 0)
  }
  /// A slip of the finger is not to end the app when the next set is worked out.
  @Test(arguments: [press, "barbell-bench-press"]) func aHugeLoggedWeightIsSurvived(id: String) {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    // A top weight is what repetitions are made up for on, so it is given.
    log.select(
      Apparatus(
        name: "One", exercise: id, unit: .kg, weights: Weights(from: 20, to: 100, step: 5),
        changed: now - day), byID, now: now - day)
    var workout = log.next(in: byID, now: now)
    let lift = log.spot.lift(byID[id]!)
    workout.entries = [Workout.Entry(lift: lift, sets: 3, start: log.start(lift, now: now))]
    workout.entries[0].start.warmups = 0
    workout.log(kg: 1e20, reps: 8, left: 2, at: now)
    #expect(workout.target.reps > 0)
    log.workouts.append(workout)
    _ = log.start(lift, now: now + day)
    _ = log.next(in: byID, now: now + day)
    let times = log.progress(of: lift, until: now + day)
    #expect(times.allSatisfy { $0.best.isFinite && $0.best <= 1_000_000 })
    _ = times.climb
    log.choose(Spot.usual(.hotel).id, at: now + day)
    _ = log.start(log.spot.lift(byID[id]!), now: now + 2 * day)
  }
  private func going(_ log: Log, kg: Double, reps: Int = 8, most: Double? = nil) -> Log {
    var log = log
    var workout = log.next(in: byID, now: now)
    workout.entries = [
      Workout.Entry(
        lift: log.spot.lift(byID[cable]!), sets: 3,
        start: .init(kg: kg, reps: reps, isFirst: false, warmups: 0, gain: 0, most: most)),
      Workout.Entry(
        lift: Lift(byID["barbell-bench-press"]!), sets: 2, start: .init(kg: 50, reps: 8, isFirst: false, warmups: 0, gain: 0)),
    ]
    log.active = workout
    return log
  }
  @Test func painOverALimitOnTheOtherDeviceLeavesOutWhatNothingIsLightEnoughFor() throws {
    var phone = onCable(kg: 25)
    var watch = try #require(phone.active)
    select(&phone, Weights(from: 30, to: 100, step: 5))
    watch.log(kg: 25, reps: 8, left: 2, at: now + 90)
    watch.entries[0].start.most = 20
    var one = try #require(phone.active)
    var other = watch
    one.merge(watch)
    other.merge(try #require(phone.active))
    #expect(one == other && one.entries[0].isDone && one.at == 1)
  }
  @Test func painToldAfterASetBothHaveLeavesOutWhatNothingIsLightEnoughFor() throws {
    var phone = onCable(kg: 20)
    phone.active?.log(kg: 20, reps: 8, left: 2, at: now)
    var watch = try #require(phone.active)
    select(&phone, Weights(from: 25, to: 100, step: 5))
    watch.entries[0].start.most = 15
    watch.changed = now + 90
    watch.merge(try #require(phone.active))
    #expect(watch.entries[0].isDone && watch.at == 1)
  }
  @Test func painOnTheOtherDeviceIsNotMoreRepetitionsOnNewWeights() throws {
    var phone = onCable(kg: 30)
    var watch = try #require(phone.active)
    select(&phone, Weights(from: 4, to: 100, step: 14))
    watch.entries[0].start.most = 25
    watch.changed = now + 90
    let reps = watch.current.start.reps
    watch.merge(try #require(phone.active))
    #expect(watch.target.kg == 18 && watch.target.reps <= reps)
  }
  @Test func painOnTheOtherDeviceDoesNotRaiseTheFewRepetitionsOfATooHeavyWeight() throws {
    var phone = onCable(kg: 25)
    var watch = try #require(phone.active)
    select(&phone, Weights(from: 30, to: 100, step: 5))
    watch.entries[0].start.most = 25
    let reps = try #require(phone.active).current.start.reps
    watch.merge(try #require(phone.active))
    #expect(watch.current.start.reps <= reps)
  }
  @Test(arguments: [false, true]) func takingOnePainBackKeepsTheOtherOnesLimit(isTrained: Bool)
    throws
  {
    var log = onCable(kg: 30)
    if isTrained { log.active?.log(kg: 30, reps: 8, left: 2, at: now) }
    let before = try #require(log.active)
    let back = Pain(part: "upper-back", level: .mild, at: now + 10)
    log.hurts(back)
    log.hurts(Pain(part: "biceps", level: .mild, at: now + 20))
    let hurt = try #require(log.active).entries[0]
    log.undo(back, to: nil, before, at: now + 30)
    let entry = try #require(log.active).entries[0]
    #expect(entry.start == hurt.start && entry.sets == hurt.sets)
    #expect(entry.start.kg < 30 || entry.start.most.map { $0 < 30 } == true)
  }
  @Test func whatAnotherPainTookOutStaysOutWhenOneIsTakenBack() throws {
    var log = onCable(kg: 30)
    let before = try #require(log.active)
    let back = Pain(part: "upper-back", level: .strong, at: now + 10)
    log.hurts(back)
    log.hurts(Pain(part: "biceps", level: .strong, at: now + 20))
    log.undo(back, to: nil, before, at: now + 30)
    #expect(log.active?.entries.contains { $0.lift.id == cable } != true)
  }
  @Test func aLimitStaysWhenThePhoneHadNotHeardOfTheSecondPain() throws {
    var phone = onCable(kg: 30)
    phone.active?.log(kg: 30, reps: 8, left: 2, at: now)
    let before = try #require(phone.active)
    let back = Pain(part: "upper-back", level: .mild, at: now + 10)
    phone.hurts(back)
    var watch = phone
    watch.hurts(Pain(part: "biceps", level: .mild, at: now + 20))
    watch.active?.log(kg: 25, reps: 8, left: 2, at: now + 40)
    phone.undo(back, to: nil, before, at: now + 30)
    var one = phone
    var other = watch
    one.merge(watch)
    other.merge(phone)
    for log in [one, other] {
      #expect(try #require(log.active).entries[0].start.most != nil)
    }
  }
  @Test func whatTheOtherPainStoppedStaysStoppedWhenOneIsTakenBack() throws {
    var log = onCable(kg: 30)
    log.active?.log(kg: 30, reps: 8, left: 2, at: now)
    let before = try #require(log.active)
    let back = Pain(part: "upper-back", level: .mild, at: now + 10)
    log.hurts(back)
    log.hurts(Pain(part: "biceps", level: .strong, at: now + 20))
    log.undo(back, to: nil, before, at: now + 30)
    #expect(log.active?.entries.contains { $0.lift.id == cable && !$0.isDone } != true)
  }
  @Test func whatOnlyTheUndonePainStoppedIsOpenAgainAndLighter() throws {
    var log = onCable(kg: 30)
    log.hurts(Pain(part: "biceps", level: .mild, at: now - 60))
    log.active?.log(kg: 25, reps: 8, left: 2, at: now)
    let before = try #require(log.active)
    let back = Pain(part: "upper-back", level: .strong, at: now + 10)
    log.hurts(back)
    log.undo(back, to: nil, before, at: now + 30)
    let entry = try #require(log.active?.entries.first { $0.lift.id == cable })
    #expect(!entry.isDone && entry.sets == 3 && entry.start.most == before.entries[0].start.most)
  }
  @Test(arguments: [30.0, 5]) func theFirstSetStaysLighterWhenThePhoneHadNotHeardOfTheSecondPain(
    kg: Double
  ) throws {
    var log = onCable(kg: kg)
    train(&log, cable, kg: kg, days: 3, reps: 11)
    var phone = going(log, kg: kg, reps: 11)
    let before = try #require(phone.active)
    let back = Pain(part: "upper-back", level: .mild, at: now + 10)
    phone.hurts(back)
    var watch = phone
    watch.hurts(Pain(part: "biceps", level: .mild, at: now + 20))
    let light = try #require(watch.active).entries[0].start
    let sets = try #require(watch.active).entries[0].sets
    phone.undo(back, to: nil, before, at: now + 30)
    var one = phone
    var other = watch
    one.merge(watch)
    other.merge(phone)
    #expect((light.kg, light.reps) < (kg, 11))
    for log in [one, other] {
      let start = try #require(log.active).entries[0].start
      #expect(start.kg <= light.kg && start.reps <= light.reps)
      #expect(try #require(log.active).entries[0].sets <= sets)
    }
  }
  @Test(arguments: [true, false]) func aLimitKeptInTheMergeFollowsTheMergeRules(isPhoneFirst: Bool)
    throws
  {
    var phone = onCable(kg: 30)
    phone.active?.log(kg: 30, reps: 8, left: 2, at: now)
    let before = try #require(phone.active)
    let back = Pain(part: "upper-back", level: .mild, at: now + 10)
    phone.hurts(back)
    var watch = phone
    watch.hurts(Pain(part: "biceps", level: .mild, at: now + 20))
    phone.undo(back, to: nil, before, at: now + 30)
    select(&phone, Weights(from: 40, to: 100, step: 5))
    var log = isPhoneFirst ? phone : watch
    log.merge(isPhoneFirst ? watch : phone)
    let workout = try #require(log.active)
    let entry = try #require(workout.entries.first { $0.lift.id == cable })
    #expect(entry.isDone && workout.current.lift.id != cable)
  }
  private func select(_ log: inout Log, _ weights: Weights) {
    log.select(
      Apparatus(
        id: machineID, name: "Cable", exercise: cable, unit: .kg, weights: weights, changed: now),
      byID, now: now + 30)
  }
  private let machineID = UUID()
  @Test func aLimitFromPainStandsWhenTheMachineChanges() throws {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    select(&log, Weights(from: 5, to: 100, step: 5))
    log = going(log, kg: 20, most: 20)

    var lighter = log
    lighter.active?.log(kg: 20, reps: 8, left: 2, at: now)
    select(&lighter, Weights(from: 4, to: 100, step: 7))
    let target = try #require(lighter.active?.target)
    #expect(lighter.active?.entries[0].start.most == 20 && target.kg == 18)
    #expect(target.reps <= 8 && target.reason != .moreReps)

    // Nothing is as light as the last set, so what is left of it is left out.
    var heavier = log
    heavier.active?.log(kg: 20, reps: 8, left: 2, at: now)
    select(&heavier, Weights(from: 25, to: 100, step: 5))
    #expect(heavier.active?.entries[0].isDone == true && heavier.active?.at == 1)
    #expect(heavier.active?.entries[0].done.count == 1)

    // Before the first set it is as when a session starts with pain.
    select(&log, Weights(from: 25, to: 100, step: 5))
    let entry = try #require(log.active?.entries[0])
    #expect(entry.sets == 2 && entry.start.kg == 25 && entry.start.most == 20)
    #expect(entry.start.reps == entry.lift.reps.lowerBound)
    // The machine has nothing as light as the limit, so the next set is not asked to be.
    log.active?.log(kg: 25, reps: entry.start.reps, left: 2, at: now + 60)
    let next = try #require(log.active?.target)
    #expect(next.kg == 25 && next.reason == .easy && log.active?.entries[0].start.most == 20)
  }
  /// The cable with weights from 5 kg, in a session where it comes first.
  private func onCable(kg: Double, reps: Int = 8, most: Double? = nil) -> Log {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    select(&log, Weights(from: 5, to: 100, step: 5))
    return going(log, kg: kg, reps: reps, most: most)
  }
  @Test func lessWeightBeforeTheFirstSetOfAnEasySessionIsNotMoreRepetitions() throws {
    var workout = try #require(onCable(kg: 20).active)
    workout.isEasy = true
    var start = workout.current.start
    (start.kg, start.reps) = (18, 14)
    workout.select(workout.current.lift, start: start, for: 0, at: now)
    #expect(workout.target.kg == 18 && workout.target.reps == 8)
  }
  @Test func aHeaviestUnderAllThereIsNowIsLetGo() throws {
    var log = onCable(kg: 20, most: 20)
    let lift = try #require(log.active?.current.lift)
    log.cap(lift, at: 20, byID, now: now)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    select(&log, Weights(from: 25, to: 100, step: 5))
    let entry = try #require(log.active?.entries[0])
    #expect(entry.isDone && entry.done.count == 1 && entry.lift.lighter(20) == 25)
  }
  @Test func aLimitFromPainIsNotPassedByAFewGrams() throws {
    let limit = WeightUnit.lb.kilograms(44)
    var log = onCable(kg: limit, most: limit)
    log.active?.log(kg: limit, reps: 8, left: 2, at: now)
    select(&log, Weights(from: 20, to: 100, step: 5))
    #expect(log.active?.entries[0].isDone == true)
  }
  @Test(arguments: [true, false]) func aSetOnTheOtherDeviceDoesNotUndoANewMachine(
    hasSet: Bool
  ) throws {
    var phone = onCable(kg: 20, most: 20)
    if hasSet { phone.active?.log(kg: 20, reps: 8, left: 2, at: now) }
    var watch = try #require(phone.active)
    select(&phone, Weights(from: 25, to: 100, step: 5))
    watch.log(kg: 20, reps: 8, left: 2, at: now + 90)
    var one = try #require(phone.active)
    var other = watch
    one.merge(watch)
    other.merge(try #require(phone.active))
    #expect(one == other)
    let entry = one.entries[0]
    #expect(entry.lift.machine?.weights.from == 25 && entry.start.most == 20)
    // A set is done either way, and nothing is as light as it, so the rest is left out.
    #expect(entry.isDone && entry.done.count == (hasSet ? 2 : 1) && one.at == 1)
  }
  @Test func painToldOnTheOtherDeviceHoldsForTheNewMachine() throws {
    var phone = onCable(kg: 30)
    var watch = try #require(phone.active)
    select(&phone, Weights(from: 25, to: 100, step: 5))
    watch.entries[0].start.most = 20
    watch.changed = now + 90
    watch.merge(try #require(phone.active))
    #expect(watch.target.kg == 25 && watch.target.reps == watch.current.lift.reps.lowerBound)
    #expect(watch.current.start.most == 20)
  }
  @Test func aWeightTypedUnderTheMachineIsNotRaisedWithPain() throws {
    var log = onCable(kg: 20, most: 20)
    select(&log, Weights(from: 25, to: 100, step: 5))
    log.active?.log(kg: 22, reps: 8, left: 2, at: now + 60)
    #expect(log.active?.target.kg == 22)
  }
  @Test func theOneThatIsLeftIsChangedWhenAnExerciseIsInTwice() throws {
    var log = onCable(kg: 20)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    var workout = try #require(log.active)
    let first = workout.entries[0]
    workout.entries[0].sets = 1
    var again = first
    (again.done, again.replaced) = ([], "lat-pulldown")
    workout.entries.insert(again, at: 1)
    (workout.at, log.active) = (1, workout)
    select(&log, Weights(from: 25, to: 100, step: 5))
    #expect(log.active?.entries[0].lift.machine?.weights.from == 5)
    #expect(log.active?.entries[1].lift.machine?.weights.from == 25)
  }
  @Test func aLimitFromPainStandsWhenTheOtherDeviceLogsWithoutKnowing() throws {
    var phone = onCable(kg: 20)
    phone.active?.log(kg: 20, reps: 8, left: 2, at: now)
    var watch = try #require(phone.active)
    hurt(&phone, at: now + 30)
    watch.log(kg: 20, reps: 12, left: 2, at: now + 90)
    var one = try #require(phone.active)
    var other = watch
    one.merge(watch)
    other.merge(try #require(phone.active))
    #expect(one == other)
    let start = one.entries[0].start
    #expect(start.most == 15 && start.kg == 15 && start.reps <= 8)
    // A set was done without knowing of it, and the machine has lighter ones, so the rest stays.
    #expect(one.entries[0].done.count == 2 && !one.entries[0].isDone)
  }
  @Test func painTakenBackIsNotBroughtBackByTheOtherDevice() throws {
    var log = onCable(kg: 20)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    let before = try #require(log.active)
    hurt(&log, at: now + 30)
    var watch = try #require(log.active)
    log.active?.restore(before, at: now + 60)
    watch.log(kg: 15, reps: 8, left: 2, at: now + 90)
    var one = try #require(log.active)
    var other = watch
    one.merge(watch)
    other.merge(try #require(log.active))
    #expect(one == other && one.entries[0].start.most == nil && one.entries[0].start.kg == 20)
  }
  @Test func painAfterTheMachineChangedLeavesOutWhatNothingIsLightEnoughFor() throws {
    var log = onCable(kg: 20)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    select(&log, Weights(from: 25, to: 100, step: 5))
    hurt(&log, at: now + 60)
    #expect(log.active?.entries[0].isDone == true && log.active?.at == 1)
  }
  @Test func painAndASetOverItLeaveOutWhatTheNewMachineCannotGoDownTo() throws {
    var phone = onCable(kg: 30)
    var watch = try #require(phone.active)
    phone.active?.entries[0].start.most = 25
    phone.active?.entries[0].painChanged = now
    watch.log(kg: 30, reps: 8, left: 2, at: now + 60)
    phone.active?.merge(watch)
    var other = watch
    select(&phone, Weights(from: 40, to: 100, step: 5))
    other.merge(try #require(phone.active))
    #expect(phone.active?.entries[0].isDone == true && other.entries[0].isDone)
  }
  @Test func wrongWeightsCorrectedInAnEasySessionDoNotLeaveTheFewRepetitions() throws {
    var workout = try #require(onCable(kg: 25).active)
    workout.isEasy = true
    var start = workout.current.start
    (start.kg, start.reps) = (25, 11)
    workout.select(workout.current.lift, start: start, for: 0, at: now)
    (start.kg, start.reps) = (40, 1)
    workout.select(workout.current.lift, start: start, for: 0, at: now + 1)
    (start.kg, start.reps) = (25, 11)
    workout.select(workout.current.lift, start: start, for: 0, at: now + 2)
    #expect(workout.target.kg == 25 && workout.target.reps == 8)
  }
  @Test func takingPainBackDoesNotBringBackWhatWasLeftOutSince() throws {
    var log = onCable(kg: 20)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    let before = try #require(log.active)
    hurt(&log, at: now + 30)
    var watch = try #require(log.active)
    log.active?.restore(before, at: now + 60)
    watch.leaveOut(at: now + 90) { _ in true }
    var merged = try #require(log.active)
    merged.merge(watch)
    #expect(merged.entries[0].start.most == nil && merged.entries[0].sets == 1)
  }
  @Test func takingPainBackKeepsSetsLeftOutAtTheLightestWeight() throws {
    var log = onCable(kg: 10)
    let lightest = try #require(log.active).current.lift.lightest
    log.active?.log(kg: 10, reps: 8, left: 2, at: now)
    log.active?.entries[0].start.most = lightest
    log.active?.entries[0].painChanged = now + 30
    log.active?.entries[0].sets = 2
    var stale = try #require(log.active)
    log.active?.entries[0].start.most = nil
    log.active?.entries[0].painChanged = now + 60
    log.active?.entries[0].sets = 3
    stale.leaveOut(at: now + 90) { _ in true }
    var merged = try #require(log.active)
    merged.merge(stale)
    #expect(merged.entries[0].sets == 1)
  }
  @Test func wrongWeightsDoNotLeaveTheirRepetitionsWhenPainIsMerged() throws {
    var workout = try #require(onCable(kg: 25).active)
    var start = workout.current.start
    (start.kg, start.reps) = (40, 1)
    workout.select(workout.current.lift, start: start, for: 0, at: now)
    let wrong = workout
    (start.kg, start.reps) = (25, 8)
    workout.select(workout.current.lift, start: start, for: 0, at: now + 1)
    let entry = workout.entries[0]
    (workout.entries[0].start.kg, workout.entries[0].start.most) = (15, 15)
    workout.entries[0].painChanged = now + 2
    workout.merge(wrong)
    #expect(workout.entries[0].start.reps == entry.start.reps)
  }
  @Test func aHeaviestInAnEasySessionIsNotMoreRepetitions() throws {
    var log = onCable(kg: 25, reps: 11)
    log.active?.isEasy = true
    let lift = try #require(log.active?.current.lift)
    log.cap(lift, at: 20, byID, now: now)
    let target = try #require(log.active?.target)
    #expect(target.kg == 20 && target.reps <= 11)
    // One set under the heaviest that is lifted already goes on under it.
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    log.cap(try #require(log.active?.current.lift), at: 15, byID, now: now + 30)
    #expect(log.active?.target.kg == 15)
  }
  @Test(arguments: [nil, 20.0]) func aHeaviestStandsWhenTheOtherDeviceLogsASet(
    most: Double?
  ) throws {
    var phone = onCable(kg: 20, most: most)
    var watch = phone
    let lift = try #require(phone.active?.current.lift)
    phone.cap(lift, at: 15, byID, now: now + 30)
    watch.active?.log(kg: 20, reps: 8, left: 2, at: now + 90)
    var one = phone
    one.merge(watch)
    var other = watch
    other.merge(phone)
    #expect(one.active == other.active)
    let entry = try #require(one.active?.entries[0])
    #expect(entry.lift.heaviest == 15 && entry.done.count == 1)
    #expect(one.active?.target.kg == 15)
    // Taking the cap away is newer than the cap.
    var lifted = phone
    lifted.cap(lift, at: nil, byID, now: now + 120)
    lifted.merge(one)
    #expect(lifted.active?.entries[0].lift.heaviest == 100)
  }
  @Test func aHeaviestStandsAfterAWarmUpAndWhenASetIsUndone() throws {
    var log = onCable(kg: 40)
    log.active?.entries[0].start.warmups = 1
    let lift = try #require(log.active?.current.lift)
    log.active?.entries[0].done = [Done(kg: 20, reps: 8, left: nil, at: now, isWarmup: true)]
    log.cap(lift, at: 30, byID, now: now + 30)
    #expect(log.active?.target.kg == 30)
    let before = try #require(log.active)
    log.active?.log(kg: 30, reps: 12, left: 2, at: now + 60)
    var undone = before
    undone.entries[0].lift.top = nil
    log.putBack(undone, at: now + 90)
    #expect(log.active?.entries[0].lift.heaviest == 30 && (log.active?.target.kg ?? 99) <= 30)
  }
  @Test(arguments: [true, false]) func aHeaviestStandsWhenUndoOpensAFinishedExercise(
    isRemoved: Bool
  ) throws {
    var phone = onCable(kg: 30)
    phone.active?.entries[0].sets = 2
    phone.active?.log(kg: 30, reps: 8, left: 2, at: now)
    var watch = phone
    phone.cap(try #require(phone.active?.current.lift), at: 10, byID, now: now + 30)
    watch.active?.log(kg: 30, reps: 8, left: 2, at: now + 60)
    phone.merge(watch)
    let active = try #require(phone.active)
    #expect(active.entries[0].isDone)
    if isRemoved {
      let last = try #require(active.entries[0].done.last?.key)
      phone.remove([last], from: active.id, at: now + 90)
      let first = try #require(phone.active?.entries.first)
      phone.active?.go(to: first, at: now + 90)
    } else {
      phone.undoSet(at: now + 90)
    }
    #expect((phone.active?.target.kg ?? 99) <= 10)
  }
  @Test func aHeaviestStandsOnWhatTheOtherDeviceSwappedIn() throws {
    let barbell = try #require(byID["barbell-bench-press"])
    let dumbbell = try #require(byID["dumbbell-bench-press"])
    var phone = Log()
    var entry = Workout.Entry(
      lift: phone.spot.lift(barbell), sets: 3, start: phone.start(phone.spot.lift(barbell), now: now))
    entry.start.kg = 40
    phone.active = Workout(
      name: "Chest", plan: 0, began: now, changed: now, entries: [entry])
    var watch = phone
    var start = entry.start
    start.kg = 20
    let swapped = watch.spot.lift(dumbbell)
    watch.active?.swap(to: swapped, start: start, at: now + 60)
    phone.cap(
      phone.spot.lift(try #require(byID["dumbbell-curl"])), at: 10, byID, now: now + 30)
    var one = watch
    one.merge(phone)
    var two = phone
    two.merge(watch)
    #expect(one.active == two.active)
    let active = try #require(one.active)
    #expect(active.current.lift.id == dumbbell.id && active.target.kg == 10)
  }
  @Test(arguments: [(Way.fast, "barbell-bench-press", 3), (nil, "pull-ups", 13)])
  func missingWeightIsNotMadeUpForWithTooMuch(way: Way?, id: String, reps: Int) throws {
    var lift = Lift(try #require(byID[id]), way)
    lift.top = way == .fast ? 40 : 10
    let kg = way == .fast ? 50.0 : 20
    let target = Target(kg: kg, reps: way == .fast ? 3 : 8, reason: .same)
    #expect(Coach.fitted(target, to: lift).reps == reps)
  }
  @Test func mergingAgainGivesTheSameEitherWay() throws {
    var log = onCable(kg: 20)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    let before = try #require(log.active)
    hurt(&log, at: now + 30)
    let hurting = try #require(log.active)
    var merged = hurting
    merged.merge(before)
    var other = hurting
    other.merge(merged)
    merged.merge(hurting)
    #expect(merged == other && merged.entries[0].start.kg == 15)
    // A mark that it was taken back is kept when neither has a limit.
    log.active?.restore(before, at: now + 60)
    var watch = before
    watch.log(kg: 20, reps: 8, left: 2, at: now + 90)
    var back = try #require(log.active)
    back.merge(watch)
    back.merge(hurting)
    #expect(back.entries[0].start.most == nil)
  }
  @Test func painDoesNotTakeSetsThatWereBroughtBack() throws {
    var log = onCable(kg: 20)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    var old = try #require(log.active)
    old.entries[0].sets = 1
    hurt(&log, at: now + 30)
    var workout = try #require(log.active)
    workout.merge(old)
    #expect(workout.entries[0].sets == 3)
  }
  #if OWN
    @Test func painAnsweredAfterItWasTakenBackElsewhereIsKept() throws {
      var log = onCable(kg: 20)
      log.active?.log(kg: 20, reps: 8, left: 2, at: now)
      let before = try #require(log.active)
      hurt(&log, at: now + 30)
      var watch = try #require(log.active)
      log.active?.restore(before, at: now + 60)
      watch.log(kg: 15, reps: 8, left: 2, at: now + 80)
      watch.lightenMore(watch.current.lift, at: now + 90)
      var merged = try #require(log.active)
      merged.merge(watch)
      #expect(merged.entries[0].start.most == 10)
    }
  #endif
  @Test func aLighterWeightWithPainIsNotVeryManyRepetitions() {
    var log = Log()
    log.save(.gym, at: now - 60 * day)
    log.choose(Spot.gym.id, at: now - 60 * day)
    select(&log, Weights(from: 5, to: 100, step: 40))
    log.hurts(Pain(part: "deltoids", level: .mild, at: now - day))
    let lift = log.spot.lift(byID[cable]!)
    let start = log.start(lift, now: now)
    #expect(start.kg == 5 && start.reps <= lift.reps.upperBound)
  }
  /// As when pain is told during the session.
  private func hurt(_ log: inout Log, at: Date) {
    guard var workout = log.active else { return }
    let lift = workout.entries[0].lift
    workout.changed = at
    workout.lighten(lift, to: log.start(lift, now: at), at: at)
    log.active = workout
  }
  @Test func lessWeightInAnEasySessionIsNotMoreRepetitions() throws {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    select(&log, Weights(from: 5, to: 100, step: 5))
    log = going(log, kg: 20)
    log.active?.isEasy = true
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    let next = try #require(log.active?.target)
    select(&log, Weights(from: 4, to: 100, step: 7))
    let target = try #require(log.active?.target)
    #expect(target.kg < next.kg && target.reps == next.reps && target.reason == next.reason)
    // Only heavier ones are there, and that is not easy.
    select(&log, Weights(from: 40, to: 100, step: 5))
    let heavy = try #require(log.active?.target)
    #expect(heavy.kg == 40 && heavy.reason == .same && heavy.reps == 8)
    #expect(log.active?.entries[0].sets == 3)
  }
  @Test func aCableOnlyUsedWithPainIsNotANewOne() {
    var log = Log()
    log.save(.gym, at: now - 60 * day)
    log.choose(Spot.gym.id, at: now - 60 * day)
    log.hurts(Pain(part: "deltoids", level: .mild, at: now - 10 * day))
    train(&log, cable, kg: 25, days: 9)
    train(&log, cable, kg: 25, days: 6)
    log.hurts(Pain(part: "deltoids", level: .mild, at: now - 4 * day, isGone: true))
    log.hurts(Pain(part: "deltoids", level: .mild, at: now - 2 * day))
    let start = log.start(log.spot.lift(byID[cable]!), now: now)
    #expect(start.isNewCable == nil && start.kg == 17.5)
  }
  @Test func aNewCableStartsAtHalfAndGetsThereFast() {
    var log = away
    train(&log, cable, kg: 60, days: 3)
    log.choose(hotel.id, at: now - 2 * day)
    let lift = log.spot.lift(byID[cable]!)
    let start = log.start(lift, now: now)
    #expect(start.isNewCable == true && start.kg <= 32.5 && start.kg >= 25)
    var workout = log.next(in: byID, now: now)
    workout.entries = [Workout.Entry(lift: lift, sets: 3, start: start)]
    workout.entries[0].start.warmups = 0
    workout.log(kg: 30, reps: 12, left: 4, at: now)
    #expect(workout.target.kg == lift.round(45))
    workout.log(kg: 45, reps: 12, left: 4, at: now + 100)
    #expect(workout.target.kg < 55)
  }
  @Test func oneOfOnesOwnWeightsIsTheSameEverywhere() {
    var log = away
    train(&log, "barbell-bench-press", kg: 80, days: 3)
    let before = kg(log, "barbell-bench-press")
    log.choose(hotel.id, at: now - 2 * day)
    #expect(kg(log, "barbell-bench-press") == before)
    #expect(log.site(of: "barbell-bench-press", until: now) == nil)
    #expect(log.workouts[0].entries[0].done[0].place == nil)
  }
  @Test func aBreakIsFromTheExerciseAndNotFromTheMachine() {
    var log = away
    train(&log, press, kg: 100, days: 40)
    log.choose(hotel.id, at: now - 39 * day)
    for days in [30.0, 20, 10, 3] { train(&log, press, kg: 60, days: days) }
    log.choose(Spot.gym.id, at: now - 2 * day)
    #expect(kg(log, press) >= 100)
  }
  /// The log as an older app sends it back.
  private func old(_ log: Log) -> Log {
    var log = log
    log.origin = nil
    log.workouts = log.workouts.map(old)
    return log
  }
  private func old(_ workout: Workout) -> Workout {
    var workout = workout
    for index in workout.entries.indices {
      workout.entries[index].lift.place = nil
      for at in workout.entries[index].done.indices { workout.entries[index].done[at].place = nil }
    }
    return workout
  }
  @Test func theFirstDecisionOnOldSetsCountsOnBothDevices() {
    var phone = away
    phone.origin = nil
    train(&phone, press, kg: 100, days: 3, isOld: true)
    var watch = phone
    phone.findOrigin(at: now)
    watch.choose(hotel.id, at: now + 1)
    // The watch has an older app, and then gets the new one.
    phone.merge(old(watch))
    #expect(phone.origin?.place == Spot.gym.id)
    watch.findOrigin(at: now + day)
    #expect(watch.origin?.place == hotel.id)
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone.origin?.place == Spot.gym.id && watch.origin == phone.origin)
    #expect(phone.history(of: press).count == 1)
  }
  /// Each device gets the new app at its own time, and decides when it reads its file.
  @Test func theDeviceThatReadFirstDecides() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    func files(_ name: String) throws -> LogFiles {
      let own = folder.appending(path: name)
      try FileManager.default.createDirectory(at: own, withIntermediateDirectories: true)
      return LogFiles(folder: own)
    }
    // The other gym is the lowest, and the watch lacks the last session.
    var lowest = hotel
    lowest.id = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
    var before = Log()
    before.save(.gym, at: now - 60 * day)
    before.save(lowest, at: now - 60 * day)
    before.choose(Spot.gym.id, at: now - 50 * day)
    train(&before, press, kg: 95, days: 12, isOld: true)
    var other = before
    other.choose(lowest.id, at: now + 3600)
    train(&before, press, kg: 100, days: 9, isOld: true)
    let (one, two) = (try files("phone"), try files("watch"))
    try one.write(old(before))
    try two.write(old(other))
    var phone = try one.read(at: now).log
    #expect(phone.origin == Log.Origin(place: Spot.gym.id, since: now))
    // It is kept, also when nothing is saved after.
    #expect(try one.read(at: now + 60).log.origin == phone.origin)
    var watch = try two.read(at: now + day).log
    #expect(watch.origin == Log.Origin(place: lowest.id, since: now + day))
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone.origin?.place == Spot.gym.id && watch.origin == phone.origin)
    // A new device takes over the choice before it decides.
    let new = try files("new")
    let file = folder.appending(path: "sent.json")
    try JSONEncoder().encode(old(other)).write(to: file)
    try new.receive(file, at: now)
    var fresh = Log()
    try new.mergeReceived(at: now, into: &fresh) { _ in }
    #expect(fresh.origin == Log.Origin(place: lowest.id, since: now))
  }
  @Test(arguments: [0.0, 60]) func anOlderAppDoesNotTakeThePlaceOfASet(later: Double) {
    var phone = away
    phone.choose(hotel.id, at: now - 5 * day)
    train(&phone, press, kg: 60, days: 3)
    phone.workouts[0].entries[0].sets = 3
    var back = old(phone)
    back.workouts[0].changed += later
    if later > 0 {
      // It corrects the first set and logs another.
      back.workouts[0].entries[0].done[0].revise(kg: 65, reps: 9, left: 2, value: 65, unit: .kg)
      var more = Done(kg: 60, reps: 10, left: 2, at: now - 3 * day + 90)
      more.id = UUID()
      back.workouts[0].entries[0].done.append(more)
    }
    var watch = back
    let sent = phone
    phone.merge(back)
    watch.merge(sent)
    #expect(phone.workouts == watch.workouts)
    let entry = phone.workouts[0].entries[0]
    #expect(entry.lift.place == hotel.id && entry.done.allSatisfy { $0.place == hotel.id })
    #expect(entry.done.count == (later > 0 ? 2 : 1) && entry.done[0].alternatives == nil)
    #expect(entry.done[0].kg == (later > 0 ? 65 : 60))
  }
  @Test func theGymOneBeganWithKeepsItsSetsWhenItIsSaved() {
    var log = Log()
    train(&log, press, kg: 100, days: 6)
    #expect(log.workouts[0].entries[0].done[0].place == Spot.gym.id)
    log.findOrigin(at: now)
    #expect(log.origin == nil)
    log.save(.gym, at: now - 5 * day)
    log.save(hotel, at: now - 5 * day)
    #expect(log.origin?.place == Spot.gym.id && kg(log, press) >= 100)
  }
  @Test func strengthOverTimeIsFromOnePlaceAndSaysWhich() {
    var log = away
    for days in [30.0, 20, 10] { train(&log, press, kg: 100 + 30 - days, days: days) }
    let lift = log.spot.lift(byID[press]!)
    #expect(log.site(of: press, until: now) == nil)
    log.choose(hotel.id, at: now - 5 * day)
    train(&log, press, kg: 60, days: 3)
    let line = log.progress(of: lift, until: now)
    #expect(line.count == 3 && line[2].best > line[0].best)
    #expect(log.site(of: press, until: now) == Spot.gym.name)
    #expect(log.strong(of: press).allSatisfy { $0.kg >= 100 })
  }
  @Test func theLineMovesWhenSomebodyChangesGym() {
    var log = away
    for days in stride(from: 112.0, to: 50, by: -3.5) {
      train(&log, press, kg: 100, days: days)
    }
    log.choose(hotel.id, at: now - 49 * day)
    for days in stride(from: 48.0, to: 0, by: -3.5) { train(&log, press, kg: 60, days: days) }
    let line = log.progress(of: log.spot.lift(byID[press]!), until: now)
    #expect(line.count == 14 && line.allSatisfy { $0.kg == 60 })
    #expect(log.site(of: press, until: now) == hotel.name)
  }
  /// The cable at the gym has a name, and the exercise that takes over is on a cable elsewhere.
  @Test func aNamedCableIsNotTakenForOneAtTheNextPlace() {
    var log = away
    let machine = Apparatus(
      name: "A", exercise: cable, unit: .kg, weights: Weights(from: 5, to: 100, step: 5),
      changed: now - 50 * day)
    var gym = log.spot
    (gym.machines, gym.selectedMachines) = ([machine], [cable: machine.id])
    log.save(gym, at: now - 50 * day)
    train(&log, cable, kg: 60, days: 3)
    let old = log.spot.lift(byID[cable]!)
    #expect(old.machine != nil)
    let new = byID["wide-grip-seated-cable-row"]!
    let same = log.start(log.spot.lift(new), replacing: old, now: now)
    log.choose(hotel.id, at: now - 2 * day)
    let away = log.start(log.spot.lift(new), replacing: old, now: now)
    #expect(away.isNewCable == true && same.isNewCable == nil)
    #expect(away.kg <= same.kg * 0.6, "\(new.id) \(away.kg) \(same.kg)")
  }
}
