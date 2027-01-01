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
    // The next set is not asked for with a weight that is not there.
    log.active?.log(kg: 25, reps: entry.start.reps, left: 2, at: now + 60)
    #expect(log.active?.entries[0].isDone == true && log.active?.at == 1)
  }
  @Test func aLimitFromPainHasNoSlack() throws {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    select(&log, Weights(from: 5, to: 100, step: 5))
    log = going(log, kg: 20, most: 20)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    select(&log, Weights(from: 20.04, to: 100, step: 5))
    #expect(log.active?.entries[0].isDone == true)
  }
  @Test func aHeaviestUnderTheNewLightestDoesNotHideThatItIsTooHeavy() throws {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    select(&log, Weights(from: 5, to: 100, step: 5))
    log = going(log, kg: 20, most: 20)
    log.cap(log.spot.lift(byID[cable]!), at: 20, byID, now: now)
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    select(&log, Weights(from: 25, to: 100, step: 5))
    #expect(log.active?.entries[0].isDone == true)
    #expect(log.spot.lift(byID[cable]!).heaviest == 25)
  }
  @Test func anEasySessionThatHasNotBegunGetsNoMoreRepetitions() throws {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    select(&log, Weights(from: 5, to: 100, step: 5))
    log = going(log, kg: 20, reps: 7)
    log.active?.isEasy = true
    var lighter = log
    select(&lighter, Weights(from: 4, to: 18, step: 7))
    #expect(try #require(lighter.active?.target).reps == 7)
    select(&log, Weights(from: 40, to: 100, step: 5))
    let target = try #require(log.active?.target)
    #expect(target.kg == 40 && target.reps == log.active?.current.lift.reps.lowerBound)
  }
  @Test func theMachineIsChangedWhereItIsLeftToDo() throws {
    var log = Log()
    log.save(.gym, at: now - day)
    log.choose(Spot.gym.id, at: now - day)
    select(&log, Weights(from: 5, to: 100, step: 5))
    log = going(log, kg: 20)
    let again = try #require(log.active?.entries[0])
    log.active?.entries.append(again)
    log.active?.entries[0].sets = 1
    log.active?.log(kg: 20, reps: 8, left: 2, at: now)
    let new = Weights(from: 4, to: 100, step: 7)
    select(&log, new)
    #expect(log.active?.entries[0].lift.weights?.from == 5)
    #expect(log.active?.entries[2].lift.weights == new)
  }
  @Test func aNumberTooLargeToCountIsNotACrash() {
    let bar = Lift(byID["barbell-bench-press"]!)
    #expect(bar.position(of: 1e20) > 0 && bar.turned(1e20, by: -1) < 1e20)
  }
  @Test(arguments: [(21.0, -1, 20.0), (20, 0, 20), (15, 0, 20), (26, 0, 25)])
  func theCrownReachesTheLightestFromATypedWeight(kg: Double, first: Int, down: Double) {
    let lift = lift(press, .kg, Weights(from: 20, to: 50, step: 5))
    #expect(lift.positions(from: kg) == first...6)
    #expect(lift.turned(kg, by: -1) == down)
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
    #expect(line.count == 3 && line.gain! > 0)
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
