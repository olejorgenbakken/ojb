import Foundation
import Testing

@testable import Training

private let now = Date(timeIntervalSince1970: 1_790_000_000)
private let library: [Exercise] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  return try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
}()
private let byID = Dictionary(uniqueKeysWithValues: library.map { ($0.id, $0) })
private func at(_ kind: Spot.Kind) -> Log {
  var log = Log()
  let spot = Spot.usual(kind)
  log.save(spot, at: now)
  log.choose(spot.id, at: now)
  return log
}
private let curl = byID["dumbbell-curl"]!
private func did(_ kg: Double, _ reps: Int, limit: Double? = nil) -> Exposure {
  Exposure(
    date: now - 86_400, sets: [Done(kg: kg, reps: reps, left: 2, at: now)], limit: limit)
}

@Suite struct Spots {
  @Test func everyMachineInTheLibraryIsOneThatCanBeChosen() {
    let kit = Set(Spot.kit.flatMap(\.all))
    #expect(kit.count == 53)
    for exercise in library where exercise.load == "machine" && exercise.id != "versaclimber" {
      #expect(Spot.needs(exercise).count == 1 && kit.contains(Spot.needs(exercise)[0]))
    }
  }
  /// As a place was saved before the list was made longer.
  private func old(_ kind: Spot.Kind, _ has: [String]) throws -> Log {
    var log = Log()
    log.save(Spot.usual(kind), at: now)
    var file = try JSONSerialization.jsonObject(with: JSONEncoder().encode(log)) as! [String: Any]
    var places = file["places"] as! [[String: Any]]
    places[0]["edition"] = nil
    places[0]["has"] = has
    file["places"] = places
    return try JSONDecoder().decode(Log.self, from: JSONSerialization.data(withJSONObject: file))
  }
  @Test func aPlaceThatWasSavedKeepsItsExercises() throws {
    var home = try old(.home, ["dumbbell", "barbell", "bench"])
    home.updatePlaces()
    for id in [
      "barbell-bench-press", "barbell-squat", "dumbbell-incline-bench-press",
      "dumbbell-preacher-curl", "back-extension", "ab-roller", "jump-rope", "dumbbell-bench-press",
    ] { #expect(home.spots[0].fits(byID[id]!), "\(id)") }
    #expect(!home.spots[0].fits(byID["treadmill-run"]!))
    var gym = try old(.gym, ["barbell", "Glute machine", "Row"])
    gym.updatePlaces()
    #expect(gym.spots[0].fits(byID["machine-hip-thrust"]!))
    #expect(gym.spots[0].fits(byID["treadmill-run"]!))
    #expect(!gym.spots[0].fits(byID["machine-leg-press"]!))
  }
  @Test func whatIsTakenAwayAfterwardsStaysAwayAlsoFromAnOlderWatch() throws {
    let before = try old(.home, ["dumbbell", "bench"])
    var phone = before
    phone.updatePlaces()
    var spot = phone.spots[0]
    spot.has.remove("ab-wheel")
    phone.save(spot, at: now + 1)
    phone.updatePlaces()
    #expect(!phone.spots[0].has.contains("ab-wheel"))
    // The watch still has the older app, and sends the place as it was.
    phone.merge(before)
    #expect(!phone.spots[0].has.contains("ab-wheel"))
    #expect(phone.spots[0].has.contains("adjustable-bench"))
  }
  @Test func aBenchThatCanBeRaisedIsAlsoFlat() {
    var hotel = Spot.usual(.hotel)
    hotel.has.remove("bench")
    #expect(hotel.fits(byID["dumbbell-bench-press"]!))
    hotel.has = ["dumbbell", "bench"]
    #expect(!hotel.fits(byID["dumbbell-incline-bench-press"]!))
  }
  @Test func aBarOnTheBackOrOverTheChestNeedsARack() throws {
    var home = Spot.usual(.home)
    home.has.formUnion(["barbell", "bench"])
    home.has.remove("squat-rack")
    let ids = [
      "barbell-bench-press", "barbell-floor-press", "larsen-press", "barbell-lunges",
      "nordic-hamstring-curl", "board-press",
    ]
    for id in ids { _ = try #require(byID[id]) }
    for exercise in library where exercise.kind == .strength {
      let others = Swap.others(for: exercise, in: library, onlyOtherEquipment: false, at: home)
      #expect(!others.contains { ids.contains($0.exercise.id) }, "\(exercise.id)")
    }
  }
  @Test func whatTheHandsAreOnIsNeededAndNotLifted() throws {
    let home = Spot.usual(.home)
    let pushUp = try #require(byID["dumbbell-push-up"])
    #expect(home.fits(pushUp))
    #expect(Spot.needs(pushUp) == ["dumbbell"])
    let start = at(.home).start(home.lift(pushUp), now: now)
    #expect(start.kg == 0)
    let handles = library.filter {
      $0.family == "Push-up" && ["dumbbell", "kettlebell"].contains($0.load)
    }
    #expect(handles.isEmpty)
  }
  @Test func aLegCurlOnAMachineIsNotForHome() throws {
    let curl = try #require(byID["lying-leg-curl"])
    #expect(Spot.needs(curl) == ["Leg curl"])
    #expect(!Spot.usual(.home).fits(curl))
  }
  @Test func theHamstringCurlIsForSavedSessionsOnly() throws {
    let curl = try #require(byID["hamstring-curl"])
    #expect(curl.load == "dumbbell" && curl.needs == ["bench"])
    var home = Spot.usual(.home)
    home.has.remove("bench")
    #expect(!home.fits(curl))
    let others = Swap.others(for: byID["lying-leg-curl"]!, in: library).map(\.id)
    #expect(others.contains("dumbbell-leg-curl") && !others.contains("hamstring-curl"))
  }
  @Test func oneYesSettlesTheWholeWeek() {
    for kind in Spot.Kind.allCases {
      for goal in Goal.allCases {
        for days in [2, 3, 5] {
          var log = Log(chosen: Aim(goal: goal, days: days))
          let spot = Spot.usual(kind)
          let week = log.week(at: spot, in: byID, now: now)
          let others = week.count { $0.isOther }
          let isDone = week.allSatisfy { $0.to.map(spot.fits) != false }
          #expect(isDone)
          if kind == .gym { #expect(others == 0) }
          if kind == .home { #expect(others > 0) }
          log.agree(to: week, at: spot, now: now)
          if kind != .gym { #expect(log.spot.id == Spot.gym.id) }
          log.choose(spot.id, at: now)
          #expect(log.spot.id == spot.id)
          #expect(log.week(at: log.spot, asIs: true, in: byID, now: now) == week)
          #expect(log.week(at: log.spot, in: byID, now: now) == week)
          for plan in log.plans.indices {
            let session = log.session(plan, in: byID, now: now)
            #expect(log.missing(from: session, in: byID, now: now).isEmpty)
            let done = Set(session.entries.filter { $0.lift.way != .stretch }.map { $0.lift.id })
            #expect(done == Set(week.filter { $0.plan == plan }.compactMap { $0.to?.id }))
          }
        }
      }
    }
  }
  @Test func whatIsLeftOutOrHasNoWeightsAnyMoreIsLess() {
    let (press, dumbbells) = (byID["barbell-bench-press"]!, byID["dumbbell-bench-press"]!)
    let ups = byID["push-up"]!
    #expect(There(plan: 0, from: press, to: nil).isLess)
    #expect(There(plan: 0, from: press, to: ups).isLess)
    #expect(!There(plan: 0, from: press, to: dumbbells).isLess)
    #expect(!There(plan: 0, from: ups, to: ups).isLess)
  }
  @Test func withNothingThereNobodyIsAskedToJumpOrToFindAMachine() {
    var spot = Spot.usual(.home)
    spot.has = []
    let wrong: Set = ["freehand-jump-squat", "pendulum-squat-2", "mixed-grip-chin"]
    for goal in Goal.allCases {
      for days in 2...5 {
        let week = Log(chosen: Aim(goal: goal, days: days)).week(at: spot, in: byID, now: now)
        #expect(week.contains { $0.isOther && $0.to != nil })
        #expect(wrong.isDisjoint(with: week.compactMap { $0.to?.id }))
      }
    }
    // It is held with a plate in front, and does not say how.
    let legs = Swap.others(
      for: byID["machine-leg-extension"]!, in: library, onlyOtherEquipment: false,
      at: .usual(.home))
    #expect(!legs.contains { $0.exercise.id == "braced-squat" })
    #expect(legs.first?.exercise.how != nil, "\(legs.first?.exercise.id ?? "")")
  }
  @Test func equipmentThatComesOffersTheWeekAgain() {
    var log = Log()
    var hotel = Spot.usual(.hotel)
    log.agree(to: log.week(at: hotel, in: byID, now: now), at: hotel, now: now)
    log.choose(hotel.id, at: now)
    hotel = log.spot
    let before = log.week(at: hotel, asIs: true, in: byID, now: now)
    hotel.has.insert("cable")
    let after = log.week(at: hotel, in: byID, now: now)
    let (few, many) = (after.count { $0.isOther }, before.count { $0.isOther })
    #expect(few < many)
    log.agree(to: after, at: hotel, now: now)
    #expect(log.week(at: log.spot, asIs: true, in: byID, now: now) == after)
  }
  @Test func whatSomebodySaidIsNotHereStaysSwappedForWhatTheyChose() {
    var log = Log()
    let id = log.parts(of: 0).first { $0.way != .stretch }!.id
    let other = Swap.others(for: byID[id]!, in: library).dropFirst(3).first {
      match in !log.parts(of: 0).contains { $0.id == match.id }
    }!.exercise
    log.lack(id, use: other.id, byID, at: now)
    let there = log.week(at: log.spot, in: byID, now: now).first { $0.from.id == id }
    #expect(there?.to?.id == other.id)
  }
  /// It is also so when what is not there was itself a swap.
  @Test func aSwapSomebodyMadeOfASwapIsNotOfferedBack() {
    var hotel = Log()
    let new = Spot.usual(.hotel)
    hotel.agree(to: hotel.week(at: new, in: byID, now: now), at: new, now: now)
    hotel.choose(new.id, at: now)
    var count = 0
    for there in hotel.week(at: hotel.spot, asIs: true, in: byID, now: now) where there.isOther {
      guard let old = there.to else { continue }
      let taken = Set(hotel.parts(of: there.plan).map(\.id))
      let choices = Swap.others(for: old, in: library, without: taken, at: hotel.spot)
      for match in choices.prefix(3) where hotel.spot.fits(match.exercise) {
        var log = hotel
        log.lack(old.id, use: match.exercise.id, byID, at: now + 1)
        let agreed = log.week(at: log.spot, asIs: true, in: byID, now: now)
        let fresh = log.week(at: log.spot, in: byID, now: now)
        let mine = { (one: There) in one.plan == there.plan && one.from.id == there.from.id }
        #expect(agreed.first(where: mine)?.to?.id == match.exercise.id)
        #expect(fresh.first(where: mine)?.to?.id == match.exercise.id, "\(old.id)")
        count += 1
      }
    }
    #expect(count > 10)
  }
  /// It was a machine in the library, and now it is a dumbbell between the feet.
  @Test(arguments: [1.0, 40, 200])
  func aWeightFromAMachineIsNotForADumbbell(days: Double) throws {
    let lift = Lift(try #require(byID["hamstring-curl"]))
    var before = lift
    before.load = "machine"
    let date = now - days * 86_400
    let sets = (0..<3).map { Done(kg: 40, reps: 12, left: 2, at: date + Double($0)) }
    var log = Log()
    let new = log.start(lift, now: now).kg
    log.workouts = [
      Workout(
        name: "Test", plan: 0, began: date, changed: date,
        entries: [
          .init(
            lift: before, sets: 3, together: nil,
            start: .init(kg: 40, reps: 12, isFirst: false, warmups: 0, gain: 0), done: sets)
        ])
    ]
    #expect(log.history(for: before).count == 1)
    #expect(new < 10 && log.start(lift, now: now).kg == new)
  }
  @Test func aLegCurlAtHomeNeedsNobodyToHoldTheFeet() throws {
    let found = Swap.others(
      for: byID["lying-leg-curl"]!, in: library, onlyOtherEquipment: false, at: .usual(.home)
    ).map(\.id)
    let held: Set = [
      "floor-glute-ham-raise", "natural-glute-ham-raise", "eccentric-nordic-assisted",
      "prone-manual-hamstring",
    ]
    #expect(held.isSubset(of: byID.keys))
    #expect(held.isDisjoint(with: found))
    // These need a machine, or do not say how they are done.
    let first = try #require(found.first)
    #expect(!["single-leg-hamstring-curl", "hamstring-kicks", "hamstring-chokes"].contains(first))
  }
  @Test func aHipExerciseIsNotForTheFrontOfTheThigh() {
    let others = Swap.others(
      for: byID["machine-leg-extension"]!, in: library, onlyOtherEquipment: false,
      at: .usual(.hotel))
    #expect(!others.contains { $0.id == "supine-hip-abduction" })
  }
  @Test func theGymHasWhatThePlansAskFor() {
    for goal in Goal.allCases {
      var log = Log()
      log.chosen = Aim(goal: goal, since: now)
      for plan in log.plans.indices {
        #expect(
          log.missing(from: log.session(plan, in: byID, now: now), in: byID, now: now).isEmpty)
      }
    }
  }
  @Test(arguments: [Spot.Kind.home, .hotel], Goal.allCases)
  func everySessionCanBeDoneAnywhereAfterOneYes(_ kind: Spot.Kind, _ goal: Goal) {
    var log = at(kind)
    log.chosen = Aim(goal: goal, since: now)
    for plan in log.plans.indices {
      let before = log.session(plan, in: byID, now: now)
      let swaps = log.missing(from: before, in: byID, now: now)
      let out = swaps.count { $0.to == nil }
      let more = swaps.count { $0.to == nil || log.addsSets($0, among: swaps, in: before) }
      log.agree(to: swaps, in: plan, at: now)
      let after = log.session(plan, in: byID, now: now)
      #expect(after.entries.count == before.entries.count - more)
      #expect(log.missing(from: after, in: byID, now: now).isEmpty)
      let same = Set(before.entries.map(\.lift.id)).intersection(after.entries.map(\.lift.id))
      #expect(log.changedHere(in: before, byID) == 0)
      #expect(log.changedHere(in: after, byID) == after.entries.count - same.count + more - out)
      #expect(Set(after.entries.map(\.lift.id)).count == after.entries.count)
      #expect(after.entries.allSatisfy { log.spot.fits(byID[$0.lift.id]!) })
    }
    log.choose(nil)
    #expect(
      log.session(0, in: byID, now: now).entries.map(\.lift.id) == log.plans[0].parts.map(\.id))
  }
  /// A hotel has nothing like a leg extension, and the squat trains the same muscle.
  @Test func whatHasNothingLikeItGivesItsSetsToAnother() throws {
    var log = at(.hotel)
    log.chosen = Aim(goal: .size, since: now)
    let before = log.session(1, in: byID, now: now)
    let swaps = log.missing(from: before, in: byID, now: now)
    let swap = try #require(swaps.first { $0.from.id == "machine-leg-extension" })
    #expect(log.addsSets(swap, among: swaps, in: before))
    log.agree(to: swaps, in: 1, at: now)
    let squat = try #require(
      log.session(1, in: byID, now: now).entries.first { $0.lift.id == swap.to?.id })
    #expect(squat.sets == 5 && squat.lift.main.contains("quadriceps"))
  }
  /// What strength can do without, power needs for four sets a week.
  @Test func anotherGoalAsksAgainAboutWhatWasLeftOut() throws {
    var log = at(.hotel)
    func agree() {
      for plan in log.plans.indices {
        let session = log.session(plan, in: byID, now: now)
        log.agree(to: log.missing(from: session, in: byID, now: now), in: plan, at: now)
      }
    }
    func plans(_ goal: Goal) -> Aim {
      let aim = Aim(goal: goal, days: 5)
      return Aim(goal: goal, days: 5, fitted: Program.plans(for: aim))
    }
    log.follow(plans(.power), at: now)
    log.follow(plans(.strength), at: now + 60)
    let strength = try #require(log.changes.last)
    agree()
    #expect(log.isOut)
    let elsewhere = log.spot.swaps[0]
    var undone = log
    undone.answer(strength.id, .no, at: now + 120)
    #expect(undone.aim.goal == .power && !undone.isOut)
    log.follow(plans(.power), at: now + 120)
    #expect(!log.isOut && log.spot.swaps[0] == elsewhere)
    agree()
    let thighs = log.plans.indices.flatMap { log.session($0, in: byID, now: now).entries }
      .filter { $0.lift.main.first == "quadriceps" }.reduce(0) { $0 + $1.sets }
    #expect(thighs >= 4)
  }
  @Test func oneTapIsEnoughAfterSomethingWasLeftOut() {
    var log = at(.hotel)
    let strength = Aim(goal: .strength, minutes: 90, days: 5)
    log.follow(log.proposal(for: strength, in: byID, now: now).aim, at: now)
    for plan in log.plans.indices {
      let session = log.session(plan, in: byID, now: now)
      log.agree(to: log.missing(from: session, in: byID, now: now), in: plan, at: now)
    }
    #expect(log.isOut)
    let size = Aim(goal: .size, minutes: 45, days: 5)
    let promised = log.proposal(for: size, in: byID, now: now)
    log.follow(promised.aim, at: now + 60)
    let after = log.proposal(for: size, in: byID, now: now + 60)
    #expect(after.isFitted && after.new.minutes == promised.new.minutes)
  }
  /// Three heavy sets of squats are not made five because a leg extension is missing.
  /// With power it is the only way to four sets a week, so there they become four.
  @Test(arguments: [Goal.strength, .power])
  func aHeavyExerciseGetsNoMoreThanItMust(goal: Goal) {
    var log = at(.hotel)
    log.chosen = Aim(goal: goal, fitted: Program.plans(for: Aim(goal: goal)), since: now)
    var out: [String] = []
    for plan in log.plans.indices {
      let before = log.session(plan, in: byID, now: now)
      let swaps = log.missing(from: before, in: byID, now: now)
      out += swaps.filter { $0.to == nil }.map(\.from.id)
      log.agree(to: swaps, in: plan, at: now)
      let after = log.session(plan, in: byID, now: now)
      #expect(log.missing(from: after, in: byID, now: now).isEmpty)
      #expect(after.entries.filter { $0.lift.way == .heavy }.allSatisfy { $0.sets <= 4 })
    }
    #expect(out == (goal == .strength ? ["machine-leg-extension"] : []))
    for muscle in ["quadriceps", "hamstring", "chest"] {
      #expect(log.outlook(log.aim, in: byID, now: now).sets(of: [muscle]) >= 4)
    }
    // A plan made there keeps its sets on the right exercises.
    let made = log.fitted(Aim(goal: goal, minutes: 40), in: byID, now: now)
    #expect(made.plans.flatMap(\.parts).allSatisfy { $0.sets > 0 && !$0.id.isEmpty })
  }
  /// At home the text of these needs a bench, and what is chosen has one that says how it is done.
  @Test func whatNeedsABenchIsNotOfferedAtHome() {
    let home = library.filter { Spot.usual(.home).fits($0) }.map(\.id)
    #expect(
      Set(["around-the-worlds", "helms-row", "kroc-row", "ice-cream-maker"]).isDisjoint(with: home))
    let thrust = Swap.others(
      for: byID["barbell-hip-thrust"]!, in: library, onlyOtherEquipment: false, at: .usual(.home))
    #expect(thrust.first?.id == "single-leg-glute-bridge")
  }
  @Test func aFlatPressStaysFlat() throws {
    func first(_ id: String) -> String? {
      Swap.others(for: byID[id]!, in: library, onlyOtherEquipment: false, at: .usual(.hotel))
        .first?.id
    }
    #expect(first("barbell-bench-press") == "dumbbell-bench-press")
    #expect(first("incline-machine-chest-press") == "dumbbell-incline-bench-press")
  }
  @Test func whatIsTakenAwayAfterwardsIsAskedAboutAgain() {
    var log = at(.home)
    let first = log.missing(from: log.session(0, in: byID, now: now), in: byID, now: now)
    log.agree(to: first, in: 0, at: now)
    var spot = log.spot
    spot.has = []
    log.save(spot, at: now)
    let again = log.missing(from: log.session(0, in: byID, now: now), in: byID, now: now)
    #expect(!again.isEmpty)
    log.agree(to: again, in: 0, at: now)
    #expect(log.missing(from: log.session(0, in: byID, now: now), in: byID, now: now).isEmpty)
  }
  @Test func theNearestPlaceIsChosenAndTheHandWinsUntilTheNext() {
    var log = Log()
    var (home, gym) = (Spot.usual(.home), Spot.usual(.gym))
    home.point = .init(latitude: 59.91, longitude: 10.75)
    gym.point = .init(latitude: 59.92, longitude: 10.75)
    log.save(home, at: now)
    log.save(gym, at: now)
    log.arrive(at: .init(latitude: 59.9101, longitude: 10.7501))
    #expect(log.spot.id == home.id)
    log.choose(gym.id)
    log.arrive(at: home.point!)
    #expect(log.spot.id == gym.id)
    log.arrive(at: .init(latitude: 60.4, longitude: 5.3))
    #expect(log.spot.id == gym.id)
    log.arrive(at: home.point!)
    #expect(log.spot.id == home.id)
  }
  @Test func whatIsAddedToTheFirstGymIsFoundAgain() throws {
    var log = Log()
    var gym = log.spot
    gym.machines = [
      Apparatus(
        name: "Row 1", exercise: "seated-row", unit: .lb,
        weights: .init(from: 10, to: 200, step: 10), changed: now)
    ]
    log.save(gym, at: now)
    let read = try JSONDecoder().decode(Log.self, from: JSONEncoder().encode(log))
    #expect(read.here == nil && read.spot.machines?.count == 1)
    #expect(read.choices.map(\.name) == ["Gym"])
  }
  @Test func theWayBackToTheFirstGymIsInTheList() {
    var log = at(.hotel)
    #expect(log.choices.map(\.name) == ["Gym", "Hotel"])
    log.choose(log.choices[0].id, at: now + 1)
    #expect(log.spot.id == Spot.gym.id && log.choices.count == 2)
    log.remove(log.spot, at: now + 2)
    log.choose(Spot.gym.id, at: now + 3)
    #expect(log.spot.id == Spot.gym.id && log.spots.count == 2)
  }
  @Test func theLatestChoiceCountsOnBothDevices() {
    var phone = at(.home)
    var watch = Log()
    watch.merge(phone)
    #expect(watch.spot.id == phone.spot.id)
    let hotel = Spot.usual(.hotel)
    watch.save(hotel, at: now + 1)
    watch.choose(hotel.id, at: now + 1)
    phone.merge(watch)
    #expect(phone.spot.id == hotel.id)
    watch.choose(Spot.gym.id, at: now + 2)
    phone.choose(hotel.id, at: now + 3)
    (phone, watch) = (merged(phone, watch), merged(watch, phone))
    #expect(phone.spot.id == hotel.id && watch.spot.id == hotel.id)
  }
  private func merged(_ log: Log, _ other: Log) -> Log {
    var log = log
    log.merge(other)
    return log
  }
  @Test func aRemovedPlaceComesBackWithWhatItHad() {
    var phone = at(.home)
    var home = phone.spot
    home.point = .init(latitude: 59.91, longitude: 10.75)
    home.swaps = [0: ["a": "b"]]
    phone.save(home, at: now)
    var watch = phone
    phone.remove(home, at: now + 1)
    watch.merge(phone)
    phone.save(home, at: now + 2)
    phone.choose(home.id, at: now + 2)
    watch.merge(phone)
    #expect(watch.spot.swaps == home.swaps && watch.spot.point == home.point)
  }
  @Test func aRemovedPlaceStaysGoneAfterItIsJoined() {
    var phone = at(.home)
    let watch = phone
    phone.remove(phone.spot, at: now + 1)
    phone.merge(watch)
    #expect(phone.spots.isEmpty)
    #expect(phone.spot.kind == .gym)
  }
  @Test func whereARemovedPlaceWasIsForgotten() throws {
    var home = Spot.usual(.home)
    home.point = .init(latitude: 59.91, longitude: 10.75)
    var phone = Log()
    phone.save(home, at: now)
    let watch = phone
    // As it was kept before.
    var old = phone
    home.isGone = true
    old.save(home, at: now + 1)
    #expect(old.places?[0].point != nil)

    phone.remove(home, at: now + 1)
    #expect(phone.places?.map(\.point) == [nil])
    for other in [watch, old] {
      var both = phone
      both.merge(other)
      #expect(both.spots.isEmpty && both.places?.map(\.point) == [nil])
      var new = Log()
      new.merge(old)
      new.merge(other)
      #expect(new.places?.map(\.point) == [nil])
    }

    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let files = LogFiles(folder: folder)
    try files.write(old)
    #expect(try files.read(at: now).log.places?.map(\.point) == [nil])
    let kept = try Data(contentsOf: folder.appending(path: "training.json"))
    #expect(try JSONDecoder().decode(Log.self, from: kept).places?.map(\.point) == [nil])
  }
}

@Suite struct WeightsThatAreThere {
  private var light: Lift {
    var spot = Spot.usual(.hotel)
    spot.weights["dumbbell"] = Weights(from: 2, to: 10, step: 2)
    return spot.lift(curl)
  }
  @Test func whatCannotBeDoneAtAPlaceIsAnotherThingInEverySessionThere() throws {
    var log = Log()
    let old = try #require(log.parts(of: 0).first { $0.way == nil })
    let known = Set(log.plans.flatMap(\.parts).map(\.id))
    let new = try #require(
      Swap.others(for: byID[old.id]!, in: library, without: known, at: .gym).first?.exercise)
    log.lack(old.id, use: new.id, byID, at: now)
    #expect(log.changedHere(in: log.session(0, in: byID, now: now), byID) == 1)
    for plan in log.plans.indices {
      let ids = log.session(plan, in: byID, now: now).entries.map(\.lift.id)
      #expect(!ids.contains(old.id))
      #expect(ids.contains(new.id) == log.parts(of: plan).contains { $0.id == old.id })
    }
    // The plan is as it was, so another place has the old one.
    var other = log
    var spot = Spot.usual(.gym, now: now)
    spot.name = "Other"
    other.save(spot, at: now)
    other.choose(spot.id, at: now)
    #expect(other.session(0, in: byID, now: now).entries.contains { $0.lift.id == old.id })
    log.unlack(old.id, at: now + 1)
    #expect(
      log.session(0, in: byID, now: now).entries.map(\.lift.id) == log.parts(of: 0).map(\.id))
  }
  @Test func theHeaviestHereCountsForTheRestOfTheSessionAndCanBeTakenBack() throws {
    var log = Log()
    let press = byID["dumbbell-bench-press"]!
    let sets = (1...3).map { Done(kg: 40, reps: 10, left: 2, at: now - 86_400 + Double($0)) }
    let lift = log.spot.lift(press)
    var entry = Workout.Entry(lift: lift, sets: 3, together: nil, start: log.start(lift, now: now))
    entry.done = sets
    log.workouts = [
      Workout(name: "Chest", plan: 0, began: now - 86_400, changed: now, entries: [entry])
    ]
    let start = log.start(lift, now: now)
    #expect(start.kg == 40)
    log.active = Workout(
      name: "Chest", plan: 0, began: now, changed: now,
      entries: [Workout.Entry(lift: lift, sets: 3, together: nil, start: start)])
    log.cap(lift, at: 30, byID, now: now)
    var active = try #require(log.active)
    #expect(active.target.kg == 30 && active.target.reps > lift.reps.upperBound)
    #expect(active.current.lift.isCapped(active.target))
    let reps = active.target.reps
    active.log(kg: 30, reps: reps, left: 2, at: now)
    #expect(active.target.kg == 30 && active.target.reps == reps)
    #expect(log.spot.lift(byID["dumbbell-curl"]!).heaviest == 30)
    #expect(log.spot.lift(byID["barbell-bench-press"]!).heaviest == .infinity)
    // It reaches the other device, and is read again from the file.
    var other = Log()
    other.merge(log)
    #expect(other.spot.tops == ["dumbbell": 30])
    let read = try JSONDecoder().decode(Log.self, from: JSONEncoder().encode(log))
    #expect(read == log)
    // With pain it is lighter, and not more repetitions.
    var hurt = log
    hurt.active?.entries[0].start = start
    hurt.active?.entries[0].start.most = 36
    hurt.cap(lift, at: 30, byID, now: now)
    #expect(hurt.active?.target.kg == 30 && hurt.active?.current.start.most == 30)
    #expect(hurt.active?.target.reps == start.reps)
    log.cap(lift, at: nil, byID, now: now + 1)
    #expect(log.active?.target.kg == 40 && log.spot.tops == nil)
  }
  @Test func anOlderWatchDoesNotTakeAwayWhatItDoesNotKnow() throws {
    var log = at(.gym)
    log.lack("barbell-bench-press", use: "dumbbell-bench-press", byID, at: now + 60)
    log.cap(log.spot.lift(byID["dumbbell-curl"]!), at: 30, byID, now: now + 120)
    let mine = log.spot
    #expect(mine.lacks == ["barbell-bench-press"] && mine.tops?.isEmpty == false)
    // The older app does not keep these two, or when they were said.
    var fields = try #require(
      JSONSerialization.jsonObject(with: JSONEncoder().encode(mine)) as? [String: Any])
    var dates = try #require(fields["dates"] as? [String: Any])
    for name in ["lacks", "tops"] { (fields[name], dates[name]) = (nil, nil) }
    fields["dates"] = dates
    var old = try JSONDecoder().decode(
      Spot.self, from: JSONSerialization.data(withJSONObject: fields))
    old.changed = now + 600
    var spot = mine
    spot.merge(old)
    #expect(spot.lacks == mine.lacks && spot.tops == mine.tops)
    old.merge(mine)
    #expect(old.lacks == mine.lacks && old.tops == mine.tops)
  }
  @Test func whatIsUsedInsteadIsHere() {
    var log = at(.gym)
    log.lack("barbell-bench-press", use: "dumbbell-bench-press", byID, at: now + 60)
    log.lack("machine-chest-press", use: "barbell-bench-press", byID, at: now + 120)
    #expect(log.spot.lacks == ["machine-chest-press"])
  }
  @Test func theSessionThatWasChosenCountsOnBothDevicesUntilOneIsDone() throws {
    var (phone, watch) = (Log(), Log())
    phone.pick(2, at: now)
    watch.pick(1, at: now - 1)
    let sent = watch
    watch.merge(phone)
    phone.merge(sent)
    #expect(watch.pickedPlan == 2 && phone.pickedPlan == 2)
    watch.active = watch.session(2, in: byID, now: now)
    let target = try #require(watch.active?.target)
    watch.active?.log(kg: target.kg, reps: target.reps, left: 2, at: now + 60)
    watch.end(at: now + 120, in: [])
    #expect(watch.pickedPlan == nil && watch.nextPlan == 3 % watch.plans.count)
  }
  @Test func itIsSaidWhyASessionIsLighterAfterABreak() throws {
    var log = Log(active: Log().session(0, in: byID, now: now))
    let target = try #require(log.active?.target)
    log.active?.at = 0
    log.active?.entries[0].done = [Done(kg: max(target.kg, 40), reps: 8, left: 2, at: now)]
    log.end(at: now + 60, in: [])
    func weeks(_ days: Double) -> Int? {
      let then = now + days * 86_400
      return log.weeksAway(before: log.session(0, in: byID, now: then), at: then)
    }
    #expect(weeks(7) == nil && weeks(20) == nil && weeks(37) == 5)
  }
  @Test func neverMoreThanTheHeaviestAndThenMoreRepetitions() {
    let target = Coach.start(light, [did(18, 12)], now: now)
    #expect(target.kg == 10)
    #expect(target.reps > 15 && target.reps <= 30)
    let next = Coach.start(light, [did(10, 20, limit: 10)], now: now)
    #expect(next.kg == 10 && next.reps == 21)
    let easy = Coach.next(light, after: Done(kg: 10, reps: 20, left: 4, at: now))
    #expect(easy.kg == 10 && easy.reps == 22)
  }
  /// The next set in the same session, and not only the next session.
  @Test(arguments: [Way.heavy, nil], [2, 1, nil])
  func theRepetitionsStayUpWhenThereIsNothingHeavier(_ way: Way?, _ left: Int?) {
    var lift = Lift(byID["dumbbell-bench-press"]!, way)
    lift.weights = Weights(from: 2, to: 20, step: 2)
    let next = Coach.next(lift, after: Done(kg: 20, reps: 22, left: left, at: now))
    #expect(next.kg == 20 && (21...22).contains(next.reps))
    // The next session is no easier, also after a last set with none left.
    let sets = [(22, 2), (20, 1), (18, 0)].map { Done(kg: 20, reps: $0.0, left: $0.1, at: now) }
    let did = Exposure(date: now, sets: sets, way: way, limit: 20)
    let after = Coach.start(lift, [did], now: now + 2 * 86_400)
    #expect(after.kg == 20 && after.reps == 18)
    // With a heavier one there, the range counts as before.
    lift.weights = Weights(from: 2, to: 40, step: 2)
    #expect(
      Coach.next(lift, after: Done(kg: 20, reps: 22, left: 2, at: now)).reps
        == lift.reps.upperBound)
    // So it does when the step is too large.
    var light = Lift(curl)
    light.weights = Weights(from: 4, to: 20, step: 4)
    #expect(Coach.next(light, after: Done(kg: 4, reps: 22, left: 2, at: now)).reps == 22)
  }
  @Test func aJourneyDoesNotMakeTheGymLighter() {
    let history = [did(18, 12), did(10, 20, limit: 10)]
    #expect(Coach.start(Lift(curl), history, now: now).kg == 18)
  }
  @Test func theBodyAloneHasNoWeightToAdd() {
    let push = Spot.usual(.home).lift(byID["push-up"]!)
    let next = Coach.next(push, after: Done(kg: 0, reps: 15, left: 4, at: now), isFirst: true)
    #expect(next.kg == 0 && next.reps == 17)
  }
}

@Test func theNextSessionIsSmallWhenEnoughIsDone() {
  var calendar = Calendar(identifier: .gregorian)
  calendar.timeZone = .gmt
  let noon = calendar.startOfDay(for: now) + 12 * 3_600
  func log(_ days: [Double]) -> Log {
    Log(
      workouts: days.map {
        Workout(name: "Legs", plan: 0, began: noon - $0 * 86_400, changed: noon, entries: [])
      })
  }
  #expect(!Log().hasTrainedEnough(at: noon, calendar))
  #expect(log([0]).hasTrainedEnough(at: noon, calendar))
  #expect(!log([0]).hasTrainedEnough(at: noon + 86_400, calendar))
  let count = Log().plans.count
  let week = (1...count).map { Double($0) }
  #expect(log([0, 6, 7]).sessionsInWeek(to: noon, calendar) == 2)
  #expect(log(week).hasTrainedEnough(at: noon, calendar) == (count <= 6))
  #expect(!log(Array(week.dropLast())).hasTrainedEnough(at: noon, calendar))
}
@Test func someAdviceFitsOnlyAnHour() {
  let weigh = Advice.weigh(days: 7)
  let sleep = Advice.sleep(hours: 6)
  #expect(weigh.fits(4) && weigh.fits(10) && !weigh.fits(11) && !weigh.fits(20))
  #expect(sleep.fits(17) && sleep.fits(3) && !sleep.fits(4) && !sleep.fits(12))
  #expect(Advice.unwritten.fits(12))
}
@Test func theSunIsHighInSummerAndGoneInWinter() throws {
  let oslo = Spot.Point(latitude: 59.91, longitude: 10.75)
  let noon = try Date("2026-06-21T11:17:00Z", strategy: .iso8601)
  let dark = try Date("2026-12-21T16:00:00Z", strategy: .iso8601)
  #expect(abs(Sun.height(at: noon, oslo) - 53.5) < 1)
  #expect(Sun.height(at: dark, oslo) < -5)
}

extension Log {
  fileprivate var isOut: Bool {
    spot.swaps.values.contains { $0.values.contains(Spot.leftOut) }
  }
}
