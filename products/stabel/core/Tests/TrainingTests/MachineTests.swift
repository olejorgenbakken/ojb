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
      Workout.Entry(lift: lift, sets: 1, together: nil, start: log.start(lift, now: at))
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
  @Test func aNewCableStartsAtHalfAndGetsThereFast() {
    var log = away
    train(&log, cable, kg: 60, days: 3)
    log.choose(hotel.id, at: now - 2 * day)
    let lift = log.spot.lift(byID[cable]!)
    let start = log.start(lift, now: now)
    #expect(start.isNewCable == true && start.kg <= 32.5 && start.kg >= 25)
    var workout = log.next(in: byID, now: now)
    workout.entries = [Workout.Entry(lift: lift, sets: 3, together: nil, start: start)]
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
  @Test func setsFromBeforeCountAtOneGymOnBothDevices() {
    var phone = Log()
    phone.save(.gym, at: now - 60 * day)
    phone.save(hotel, at: now - 60 * day)
    train(&phone, press, kg: 100, days: 3, isOld: true)
    (phone.origin, phone.here) = (nil, hotel.id)
    var watch = phone
    watch.here = Spot.gym.id
    phone.updatePlaces()
    watch.updatePlaces()
    #expect(phone.origin == hotel.id && watch.origin == Spot.gym.id)
    let sent = phone
    phone.merge(watch)
    watch.merge(sent)
    #expect(phone.origin == watch.origin && phone.origin != nil)
    // It does not move when another place is chosen later.
    let origin = phone.origin
    phone.choose(Spot.gym.id, at: now)
    phone.choose(hotel.id, at: now + 1)
    phone.updatePlaces()
    #expect(phone.origin == origin)
    #expect(phone.history(of: press).count == 1)
  }
  @Test func theGymOneBeganWithKeepsItsSetsWhenItIsSaved() {
    var log = Log()
    train(&log, press, kg: 100, days: 6)
    #expect(log.workouts[0].entries[0].done[0].place == Spot.gym.id)
    log.updatePlaces()
    #expect(log.origin == nil)
    log.save(.gym, at: now - 5 * day)
    log.save(hotel, at: now - 5 * day)
    #expect(log.origin == Spot.gym.id && kg(log, press) >= 100)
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
