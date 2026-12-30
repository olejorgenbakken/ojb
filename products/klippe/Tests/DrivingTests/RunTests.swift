import Foundation
import Testing

@testable import Driving

/// Drives the track it is on to the end.
private func drive(_ run: inout Run, takingLeft: Bool = true) {
  run.choose(.go)
  var game = run.game()
  var pilot = Pilot(takingLeft: takingLeft)
  var steps = 0
  while !game.isStopped, steps < 120 * 240 {
    game.advance(by: 1.0 / 120, input: pilot.input(for: game))
    steps += 1
  }
  run.end(game)
}

@Test func aRunGoesFromTrackToWorkshopToTrack() {
  var run = Run(seed: 1)
  #expect(run.stage == .ready)
  #expect(run.options == [.go])
  drive(&run)
  #expect(run.stage == .workshop)
  #expect(run.options.contains(.buy(run.offers[0])) && !run.options.contains(.track(1)))
  #expect(run.nuts == run.pay.reduce(0) { $0 + $1.nuts })
  #expect(run.nuts >= 5)
  let plan = run.plans[1]
  run.choose(.tracks)
  // And not back.
  #expect(Array(run.options.prefix(run.plans.count)) == run.plans.indices.map { .track($0) })
  #expect(!run.options.contains(.tracks) && !run.options.contains(.newOffers))
  run.choose(.track(1))
  #expect(run.stage == .ready)
  #expect(run.plan == plan)
  #expect(run.number == 2)
  let track = run.game().track
  #expect(track.trait == plan.trait && track.weather == plan.weather && track.biome == plan.biome)
}

@Test(arguments: 1...60 as ClosedRange<UInt64>, [false, true])
func everyRunCanBeWon(seed: UInt64, isBuying: Bool) {
  let isBurdened = seed.isMultiple(of: 3)
  var run = Run(seed: seed)
  while run.stage == .ready {
    drive(&run, takingLeft: seed.isMultiple(of: 2))
    if run.stage == .workshop {
      while isBuying, let one = run.offers.first(where: { run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
      run.choose(.tracks)
      let burdened = isBurdened ? run.plans.firstIndex { $0.burden != nil } : nil
      run.choose(.track(burdened ?? run.plans.count - 1))
      #expect(run.owned.count <= Run.slots)
    }
  }
  #expect(run.stage == .won, "Lost track \(run.number), \(run.plan), \(run.levels)")
  #expect(run.number == Run.tracks)
}

@Test(arguments: Driving.Trait.allCases, 1...6 as ClosedRange<UInt64>)
func everyTrackWithATraitCanBeFinishedWithOnePart(trait: Driving.Trait, seed: UInt64) {
  for takingLeft in [true, false] {
    var game = Game(track: Track(seed: seed, trait: trait, difficulty: 1), parts: 1)
    var pilot = Pilot(takingLeft: takingLeft)
    var steps = 0
    while game.status == .driving, steps < 120 * 240 {
      game.advance(by: 1.0 / 120, input: pilot.input(for: game))
      steps += 1
    }
    #expect(game.status == .finished)
    #expect(game.tally.falls == 0)
    #expect(Driving.Trait.choices(trait).contains(game.track.choices.count))
    #expect(game.track.trait == trait)
  }
}

@Test func aTraitChangesWhatIsOffered() {
  for seed in 1...60 as ClosedRange<UInt64> {
    let lucky = Track(seed: seed, trait: .lucky).choices[0]
    let loaded = Track(seed: seed, trait: .loaded).choices[0]
    #expect([lucky.left, lucky.right].contains { $0.raise != nil })
    #expect(loaded.left.item != nil && loaded.right.item != nil)
  }
}

@Test func thereAreTwoTracksAndSometimesThree() {
  var threes = 0
  for seed in 1...300 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    run.choose(.go)
    run.end(finished())
    #expect(run.plans.count == 2 || run.plans.count == 3)
    #expect(Set(run.plans.map(\.trait)).count == run.plans.count)
    if run.plans.count == 3 { threes += 1 }
  }
  #expect(threes > 60 && threes < 140)
}

/// A short track that is driven to its end.
private func finished(_ game: Game? = nil) -> Game {
  var game =
    game ?? Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60))
  while !game.isStopped { game.advance(by: 1.0 / 120, input: Input()) }
  return game
}

/// In the first workshop, with nuts enough for all of it.
private func workshop(_ seed: UInt64, parts: Int = 4) throws -> Run {
  var run = Run(seed: seed)
  run.choose(.go)
  let box = Box(centre: [0, -0.5, 100], size: [8, 1, 220])
  run.end(finished(Game(track: Track(platforms: [box], length: 60), parts: parts)))
  // Nuts can only be earned, so they are written into what is saved.
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["nuts"] = 500
  return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

@Test func theWorkshopSellsWhatTheCarHasOnTheNextTrack() throws {
  for seed in 1...40 as ClosedRange<UInt64> {
    var run = try workshop(seed)
    let offers = run.offers
    #expect(Set(offers).count == run.shelf.count)
    let price = run.price(.buy(offers[0]))
    run.choose(.buy(offers[0]))
    #expect(run.nuts == 500 - price)
    #expect(!run.options.contains(.buy(offers[0])))
    run.choose(.tracks)
    run.choose(.track(0))
    let game = run.game()
    #expect(game.changes == [offers[0]])
    #expect(game.level(offers[0]) == 1)
    #expect(game.parts == 4)
  }
}

@Test func whatIsBoughtLastsTheRestOfTheRun() throws {
  for seed in 1...20 as ClosedRange<UInt64> {
    var run = try workshop(seed)
    let bought = run.offers[0]
    run.choose(.buy(bought))
    run.choose(.tracks)
    run.choose(.track(0))
    let game = run.game()
    run.choose(.go)
    run.end(finished(Game(
      track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60),
      changes: game.changes, levels: game.levels, parts: game.parts)))
    #expect(run.changes == [bought])
    #expect(run.nextLevel(bought) == 2)
    #expect(run.parts <= 4)
  }
}

/// Only what is found and what is on the car give parts back.
@Test func theWorkshopDoesNotMend() throws {
  #expect(try (1...4).map { try workshop(3, parts: $0).parts } == [1, 2, 3, 4])
}

@Test func newOffersCostMoreEachTime() throws {
  var run = try workshop(3)
  let offers = run.offers
  run.choose(.newOffers)
  #expect(run.nuts == 497 && run.offers != offers)
  run.choose(.newOffers)
  #expect(run.nuts == 493)
}

@Test func nothingIsBoughtWithoutNuts() {
  var run = Run(seed: 3)
  run.choose(.go)
  run.end(finished())
  while run.canChoose(.newOffers) { run.choose(.newOffers) }
  let before = run
  for option in run.options where run.price(option) > run.nuts { run.choose(option) }
  #expect(run == before)
}

@Test func aSavedRunGoesOnWhereItWas() throws {
  var run = Run(seed: 9)
  drive(&run)
  var loaded = try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run))
  #expect(loaded == run)
  run.choose(.newOffers)
  loaded.choose(.newOffers)
  #expect(loaded == run)
}

@Test func theBestOfTheRunIsKeptForItsEnd() {
  var run = Run(seed: 1)
  #expect(run.record == Run.Record())
  drive(&run)
  let first = run.record
  // Longer than the shortest gap, and shorter than a track.
  #expect(first.jump > 5 && first.jump < 150)
  #expect(first.nuts == run.nuts && first.nuts > 0)
  run.choose(.newOffers)
  #expect(run.record == first && run.nuts < first.nuts)
  run.choose(.tracks)
  run.choose(.track(0))
  drive(&run)
  #expect(run.record.nuts == first.nuts + run.pay.reduce(0) { $0 + $1.nuts })
  #expect(run.record.jump >= first.jump && run.record.times >= first.times)
  run = Run(seed: 2)
  #expect(run.record == Run.Record())
}

@Test func aLostRunHasARecordAndNoNuts() {
  var run = Run(seed: 1)
  run.choose(.go)
  var game = run.game()
  while !game.isStopped { game.advance(by: 1.0 / 120, input: Input()) }
  run.end(game)
  #expect(run.stage == .over && run.record.nuts == 0 && run.record.jump == game.tally.jump)
}

@Test func aRunFromBeforeItWasCountedIsLoaded() throws {
  var run = Run(seed: 1)
  drive(&run)
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  #expect(saved.removeValue(forKey: "counted") != nil)
  var older = try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
  #expect(older.record == Run.Record() && older.nuts == run.nuts && older.plans == run.plans)
  older.choose(.tracks)
  older.choose(.track(0))
  drive(&older)
  #expect(older.record.jump > 5)
}

@Test func toBePutBackIsNotAJump() {
  var game = Run(seed: 1).game()
  game.place(on: 3)
  #expect(game.tally.jump == 0 && game.platform == game.track.platforms[3])
}

@Test func whatIsWrongInACodeIsKnownWhileItIsWritten() {
  #expect(Run.signs(in: "k7m-2 ol") == ["K", "7", "M", "2", "0", "1"])
  #expect(Run.signs(in: "7u!").map(Run.isInCodes) == [true, false, false])
}

@Test func theRunIsOverWithoutParts() {
  var run = Run(seed: 1)
  run.choose(.go)
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 300])], length: 4000), parts: 1)
  game.advance(by: 30, input: Input())
  run.end(game)
  #expect(run.stage == .over && run.options == [.newRun])
  run.choose(.newRun)
  #expect(run.stage == .ready && run.number == 1 && run.nuts == 0 && run.changes.isEmpty)
}

@Test func theCarStopsBeforeTheRoadEnds() {
  for speedUp in [Set<Change>(), [.turbo, .splash, .spoiler]] {
    var game = Game(track: Track(seed: 4), changes: speedUp, levels: [.turbo: 3, .splash: 3, .spoiler: 3])
    var pilot = Pilot(takingLeft: true)
    while !game.isStopped { game.advance(by: 1.0 / 120, input: pilot.input(for: game)) }
    #expect(game.status == .finished && game.isOnPlatform)
    #expect(game.car.z < game.track.platforms.last!.end - 5)
  }
}

@Test func goodDrivingIsCounted() {
  var track = Track(platforms: [Box(centre: [0, -0.5, 1000], size: [8, 1, 2040])], length: 1500)
  track.bends = [Bend(start: 100, length: 50, sharpest: 1 / 50), Bend(start: 300, length: 50, sharpest: 1 / 50)]
  func bends(steer: Double) -> Int {
    var game = Game(track: track)
    while game.car.z < 500 {
      let isInFirst = game.car.z < 200
      game.advance(by: 1.0 / 120, input: Input(steer: isInFirst && game.car.x < 3 ? steer : 0))
    }
    return game.tally.boosts
  }
  #expect(bends(steer: 1) >= 1)
  #expect(bends(steer: 0) == 0)
}

private let road = Track(platforms: [Box(centre: [0, -0.5, 5000], size: [8, 1, 10_040])], length: 9000)

/// At top speed, and then up and down again for so many jumps.
private func jumping(_ levels: [Change: Int], parts: Int = 4, jumps: Int = 1) -> (gain: Double, game: Game) {
  var game = Game(track: road, changes: Set(levels.keys), levels: levels, parts: parts)
  game.advance(by: 4, input: Input())
  let before = game.speed
  var gain = 0.0
  for _ in 0..<jumps {
    game.advance(by: 1.0 / 120, input: Input(jump: true))
    while !game.isOnPlatform { game.advance(by: 1.0 / 120, input: Input()) }
    gain = max(0, game.speed - before)
    game.advance(by: 1.5, input: Input())
  }
  return (gain, game)
}

/// How much of the wind pushes a car with scrap of this level.
private func pushed(_ level: Int, parts: Int) -> Double {
  let game = Game(track: Track(seed: 3, weather: .windy), changes: level == 0 ? [] : [.scrap], levels: [.scrap: level], parts: parts)
  return abs(game.push / game.wind)
}

@Test func changesMakeEachOtherBetter() {
  // Alone, these do nothing.
  for change in [Change.echo, .radar] { #expect(jumping([change: 3], parts: 2, jumps: 5).gain == 0) }
  let one = jumping([.piston: 3]).gain
  #expect(one > 3)
  // It counts for more and is not faster.
  #expect(jumping([.piston: 3, .echo: 1]).gain == one)
  #expect(jumping([.piston: 3, .echo: 3], jumps: 3).game.tally.boosts == 12)
  // The wind has less to catch in a car with parts lost.
  #expect(pushed(1, parts: 4) == pushed(0, parts: 1) && pushed(1, parts: 1) < pushed(1, parts: 2) && pushed(3, parts: 1) < 0.3)

  // Two on one track, and not one more.
  #expect(jumping([.piston: 3, .dynamo: 3], parts: 1, jumps: 40).game.parts == 3)
  // Fifteen boosts put a part back, and no more than the car had.
  func parts(_ levels: [Change: Int], jumps: Int) -> Int { jumping(levels, parts: 1, jumps: jumps).game.parts }
  #expect(parts([.piston: 3], jumps: 16) == 1 && parts([.piston: 3, .dynamo: 1], jumps: 16) == 2)
  #expect(parts([.piston: 3, .dynamo: 1, .echo: 1], jumps: 16) == 3)
  #expect(jumping([.piston: 3, .dynamo: 3, .echo: 3], jumps: 8).game.parts == 4)
}

@Test func landingsInARowRaiseTheMultiplier() {
  func times(_ level: Int, jumps: Int) -> Double { jumping([.streak: level], jumps: jumps).game.tally.times }
  #expect(times(1, jumps: 15) == 1 && times(1, jumps: 16) == 1.25 && times(2, jumps: 24) == 1.5 && times(3, jumps: 24) == 1.75)
}

@Test func lostPartsAndNewPlacesRaiseTheMultiplier() {
  func starts(_ levels: [Change: Int], parts: Int = 4, places: Int = 1) -> Double {
    Game(track: road, changes: Set(levels.keys), levels: levels, parts: parts, places: places).tally.times
  }
  #expect((1...3).map { Int(10 * starts([.brink: $0], parts: 1) + 0.5) } == [16, 19, 22] && abs(starts([.brink: 3], parts: 3) - 1.4) < 1e-9)
  // Better steering stops it early.
  #expect(starts([.brink: 3, .camper: 3, .steering: 1], parts: 1, places: 6) == 2)
  #expect((1...3).map { starts([.camper: $0], places: 6) } == [1.25, 1.5, 1.75] && starts([.camper: 1], places: 3) == 1)
  // Also for a part that is lost on the way.
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 60], size: [8, 1, 140])], length: 900), changes: [.brink], levels: [.brink: 3], parts: 2)
  while game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: Input()) }
  #expect(game.parts == 1 && abs(game.tally.times - 2.2) < 1e-9)
}

@Test func aRadarPaysForFastBoosts() {
  func nuts(_ levels: [Change: Int]) -> Int { jumping(levels.merging([.piston: 3, .turbo: 3]) { $1 }, parts: 1, jumps: 120).game.tally.nuts }
  let paid = (1...3).map { nuts([.radar: $0]) }
  #expect(nuts([:]) == 0 && paid[0] > 0 && paid[0] < paid[1] && paid[1] < paid[2], "\(paid)")
  #expect(nuts([.radar: 1, .echo: 3]) > 3 * paid[0])
  #expect(jumping([.piston: 1, .radar: 3], jumps: 30).game.tally.nuts == 0)
}

@Test func aGaragePutsPartsBackAfterATrack() throws {
  /// After the second track and the third, on which none are lost.
  func parts(_ level: Int) throws -> [Int] {
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(try workshop(with: [.garage], levels: [.garage: level]))) as! [String: Any]
    saved["parts"] = 1
    var run = try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
    return (0..<2).map { _ in
      run.choose(.tracks)
      run.choose(.track(0))
      run.choose(.go)
      let box = Box(centre: [0, -0.5, 100], size: [8, 1, 220])
      run.end(finished(Game(track: Track(platforms: [box], length: 60), changes: [.garage], levels: [.garage: level], parts: run.parts)))
      return run.parts
    }
  }
  #expect(try (1...3).map(parts) == [[2, 2], [2, 3], [3, 4]])
}

@Test func savedNutsRaiseTheMultiplier() {
  func times(_ nuts: Int) -> Double { Game(track: road, changes: [.hoarder], levels: [.hoarder: 2], nuts: nuts).tally.times }
  #expect([9, 10, 29, 30, 500].map(times) == [1, 1.25, 1.5, 1.75, 1.75])
}

@Test func monsoonChangesTheTracksThatCanBeChosen() throws {
  // Written into what is saved, as with the nuts.
  let run = try workshop(5)
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = ["monsoon"]
  var wet = try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
  for plan in run.plans {
    #expect(wet.weather(of: plan).contains(.rain) && Weather.allCases.contains(wet.weather(of: plan)))
    #expect(wet.pay(for: plan) >= run.pay(for: plan) + 2)
  }
  wet.choose(.tracks)
  wet.choose(.track(0))
  #expect(wet.game().track.weather.contains(.rain))
}

/// In the first workshop with these on the car, at the first level.
private func workshop(with changes: [Change], levels: [Change: Int] = [:]) throws -> Run {
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(try workshop(5))) as! [String: Any]
  saved["changes"] = changes.map(\.rawValue)
  saved["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
  saved["shelf"] = ["turbo", "lamps", "ramp"]
  return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

private let six: [Change] = [.turbo, .steering, .springs, .airjump, .piston, .magnet]

@Test func thereIsRoomForSixUpgrades() throws {
  var run = try workshop(with: six)
  #expect(run.canChoose(.tracks))
  // No room for another, but for a level more and for what takes the place of another.
  #expect(run.canChoose(.buy(.turbo)) && !run.canChoose(.buy(.lamps)))
  #expect(run.hasRoom(for: .splash) && run.replaced(by: .splash) == .steering && !run.hasRoom(for: .sail))
  run.choose(.remove(.magnet))
  #expect(run.canChoose(.buy(.lamps)))
}

/// There are three places. What is sold leaves its own empty, and the others stay where they are.
@Test func theShopHasThreePlaces() throws {
  var run = try workshop(with: [])
  // What is no longer made leaves its place empty too.
  #expect(run.shelf == [.turbo, .lamps, nil])
  run.choose(.buy(.turbo))
  #expect(run.shelf == [nil, .lamps, nil] && run.offers == [.lamps])
  run.choose(.newOffers)
  #expect(run.offers.count == run.shelf.count && run.shelf.count + (run.tool == nil && run.otherModel == nil ? 0 : 1) == 3)
}

@Test func aTrackIsFree() throws {
  let run = try workshop(5)
  for index in run.plans.indices {
    var next = run
    #expect(next.price(.track(index)) == 0)
    next.choose(.tracks)
    next.choose(.track(index))
    #expect(next.stage == .ready && next.nuts == run.nuts)
  }
}

/// It gives nothing back, and what comes off is gone with its level.
@Test func whatIsOnTheCarCanBeRemoved() throws {
  var run = try workshop(with: [.turbo, .airjump, .lamps], levels: [.turbo: 3])
  #expect(run.owned == [.turbo, .airjump, .lamps])
  for change in [Change.turbo, .lamps] { run.choose(.remove(change)) }
  #expect(run.nuts == 500 && run.owned == [.airjump] && run.nextLevel(.turbo) == 1)
  #expect(!run.canChoose(.remove(.turbo)))
}

/// A new one on the wheels or on the roof takes the place of the old one, and its level is gone.
@Test func thereIsOnePlaceOnTheWheelsAndOneOnTheRoof() throws {
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(try workshop(with: [.steering, .sail], levels: [.steering: 3]))) as! [String: Any]
  saved["shelf"] = ["tripod", "camper", "turbo"]
  var run = try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
  #expect(run.replaced(by: .tripod) == .steering && run.replaced(by: .camper) == .sail && run.replaced(by: .turbo) == nil)
  for change in [Change.tripod, .camper, .turbo] { run.choose(.buy(change)) }
  #expect(run.owned == [.turbo, .tripod, .camper] && run.nextLevel(.steering) == 1)
}

/// No car has boosts for landings from the start. `streak` gives no nuts.
@Test func boostsForLandingsAreBought() {
  #expect(jumping([:], jumps: 10).game.tally.boosts == 0 && jumping([:], jumps: 5).gain == 0)
  #expect((1...3).map { jumping([.piston: $0], jumps: 15).game.tally.boosts } == [3, 5, 15])
  let run = Run(seed: 1)
  #expect(run.collected(in: jumping([.streak: 3], jumps: 10).game) == 0)
}

@Test func theFourthLevelIsABoostThatNeverEnds() {
  let best = jumping([.piston: 4], jumps: 3).game
  #expect(best.speed == best.topSpeed + Feel.pistonBoost && best.speedEffects.contains(.boost))
}

@Test func otherFourthLevelsHaveARuleOfTheirOwn() {
  // The wind pushes as little as with one part left, also when it is whole.
  #expect(abs(pushed(4, parts: 4) - pushed(3, parts: 1)) < 1e-9 && pushed(3, parts: 4) == 1)
  // A bend gives speed from its middle and its outside too.
  func fastest(_ level: Int, x: Double) -> Double {
    var track = Track(platforms: [Box(centre: [0, -0.5, 300], size: [8, 1, 600])], length: 500)
    track.bends = [Bend(start: 150, length: 60, sharpest: 0.02)]
    var game = Game(track: track, changes: [.spoiler], levels: [.spoiler: level])
    var most = 0.0
    while game.car.z < 210 {
      let steer = max(-1, min(1, (x - game.car.x) * 2))
      game.advance(by: 1.0 / 120, input: Input(steer: steer))
      most = max(most, game.speed - game.topSpeed)
    }
    return most
  }
  #expect(fastest(3, x: -3) < 0.1 && fastest(4, x: -3) > 5)
}

@Test func theBestStreakLivesThroughAFall() {
  func row(_ level: Int) -> Int {
    var track = Track(
      platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 200]), Box(centre: [0, -0.5, 700], size: [8, 1, 800])], length: 900)
    track.bends = []
    var game = Game(track: track, changes: [.streak], levels: [.streak: level])
    while game.tally.falls == 0 { game.advance(by: 1.0 / 120, input: Input(jump: Int(game.car.z / 40) % 2 == 1)) }
    return game.row
  }
  #expect(row(3) == 0 && row(4) > 0)
}

@Test func aFourthLevelIsSeldomOfferedAndLegendary() throws {
  var (count, workshops) = (0, 0)
  for level in 1...4 {
    var run = try workshop(with: [.piston], levels: [.piston: level])
    for _ in 0..<60 {
      run.choose(.newOffers)
      guard run.offers.contains(.piston) || level > 2 else { continue }
      #expect(level < 4 || !run.offers.contains(.piston))
      #expect(level > 2 || run.rarity(of: .piston) == .common)
      if level == 3 { (count, workshops) = (count + (run.offers.contains(.piston) ? 1 : 0), workshops + 1) }
      #expect(run.offers.count == Set(run.offers).count)
    }
  }
  #expect(workshops > 10 && count > 0 && count < workshops / 3, "\(count) of \(workshops)")
  let run = try workshop(with: [.piston], levels: [.piston: 3])
  #expect(run.nextLevel(.piston) == 4 && run.rarity(of: .piston) == .legendary && run.price(.buy(.piston)) == 32)
  #expect(run.nextLevel(.turbo) == 1)
}

/// After the last track the run can go on, and then it only ends without parts.
@Test func endlessGoesOnAfterTheLastTrack() {
  var run = Run(seed: 3)
  while run.stage != .won {
    drive(&run)
    if run.stage == .workshop {
      run.choose(.tracks)
      run.choose(.track(0))
    }
    #expect(run.stage != .over)
    if run.stage == .over { return }
  }
  #expect(run.options == [.newRun, .endless])
  run.choose(.endless)
  #expect(run.isEndless && run.stage == .workshop && run.number == Run.tracks)
  run.choose(.tracks)
  run.choose(.track(0))
  drive(&run)
  #expect(run.stage == .workshop && run.number == Run.tracks + 1)
}

@Test func theSpeedometerSaysWhatWorksNow() {
  func effects(_ levels: [Change: Int], weather: Weather = .clear) -> [SpeedEffect] {
    Game(track: Track(seed: 3, weather: weather), changes: Set(levels.keys), levels: levels).speedEffects
  }
  #expect(effects([:]).isEmpty && effects([.steering: 1]).isEmpty)
  #expect(effects([.turbo: 1]) == [.change(.turbo)])
  #expect(effects([.splash: 1]).isEmpty && effects([.splash: 1], weather: .dust) == [.change(.splash)])
}

@Test func aBurdenIsForOneTrackAndTheWorkshopAfterIt() throws {
  var run = try #require(
    (1...40 as ClosedRange<UInt64>).lazy.map { seed -> Run in
      var run = Run(seed: seed)
      drive(&run)
      run.choose(Run.Option.tracks)
      return run
    }.first { $0.stage == .tracks && $0.plans.contains { $0.burden != nil } })
  run.choose(.track(try #require(run.plans.firstIndex { $0.burden != nil })))
  #expect(run.plan.burden != nil && run.game().burden == run.plan.burden)
  drive(&run)
  #expect(run.isLuckier && run.offers.count >= 2)
  run.choose(.tracks)
  run.choose(.track(try #require(run.plans.firstIndex { $0.burden == nil })))
  #expect(run.game().burden == nil)
  drive(&run)
  #expect(!run.isLuckier)
}

@Test func aBurdenMakesLegendaryOffersMoreCommonButStillRare() {
  func share(_ legendary: Int) -> Double {
    var random = SeededRandom(state: 7)
    let count = (0..<20_000).count { _ in
      Change.draw(from: Change.allCases, legendary: legendary, using: &random)?.rarity == .legendary
    }
    return Double(count) / 20_000
  }
  #expect(share(0) < 0.01)
  #expect(share(Run.burdenLegendary) > 0.03 && share(Run.burdenLegendary) < 0.06)
}

/// One that is not felt would be luck for nothing, and there is always a track without.
@Test func someTracksHaveABurdenThatIsFelt() {
  var burdens: [Burden?] = []
  for seed in UInt64(1)...60 {
    var run = Run(seed: seed, trying: [.steering])
    run.choose(.go)
    drive(&run)
    guard run.stage == .workshop else { continue }
    #expect(run.plans.contains { $0.burden == nil })
    #expect(!run.plans.contains { $0.burden == .fragile } || run.parts > 1)
    burdens += run.plans.map(\.burden)
  }
  let share = Double(burdens.count { $0 != nil }) / Double(burdens.count)
  #expect((0.2...0.45).contains(share), "\(share)")
  #expect(Set(burdens.compactMap(\.self)).count == 3)
}

@Test func aPreviewIsTheTrackThatIsDriven() throws {
  var run = try workshop(5)
  run.choose(.tracks)
  for index in run.plans.indices {
    var next = run
    next.choose(.track(index))
    #expect(run.preview(of: index) == next.game())
  }
}

@Test func theFirstTrackHasNothingThatNeedsLuck() {
  for seed in UInt64(1)...60 {
    for daytime in [Daytime.night, .morning, .midday, .evening] {
      #expect(Run(seed: seed).game(at: daytime).track.phenomena.isEmpty)
    }
  }
}

@Test func eachBurdenMakesItHarder() {
  func game(_ burden: Burden?) -> Game { Game(track: Track(seed: 3), burden: burden) }
  #expect(game(.trailer).turning < game(nil).turning)
  #expect(abs(game(.crosswind).wind) > abs(game(nil).wind))
  func afterFall(_ burden: Burden?) -> Int {
    var game = game(burden)
    while game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: Input()) }
    return game.parts
  }
  #expect(afterFall(nil) == 3 && afterFall(.fragile) == 2)
}

/// What the first version in TestFlight saved, before there was a sea or a town.
@Test func anOlderRunGoesOn() throws {
  let saved = """
    {"changes":["steering"],"hasBetterOffer":false,"isEndless":false,"isEscaped":false,"isLuckier":false,
    "levels":["steering",1],"number":1,"nuts":494,"parts":4,"pay":[{"nuts":5,"reason":"finish"}],
    "plan":{"biome":"canyon","seed":309689372594955804,"weather":0},
    "plans":[{"biome":"canyon","seed":7621113624420504425,"trait":"bumps","weather":0},
    {"biome":"desert","burden":"crosswind","seed":15938128224054089190,"weather":1}],
    "random":{"state":1270680123050334761},"shelf":[null,"lamps","castle"],"stage":"tracks","timesRenewed":0}
    """
  var run = try JSONDecoder().decode(Run.self, from: Data(saved.utf8))
  #expect(run.nuts == 494 && run.plans.map(\.biome) == [.canyon, .desert])
  run.choose(.track(1))
  #expect(run.stage == .ready && run.game().track.biome == .desert)
}

@Test func theFirstTrackIsInTheCanyon() {
  for seed in UInt64(1)...50 { #expect(Run(seed: seed).plan.biome == .canyon) }
}

@Test func aCodeMakesTheSameRun() throws {
  for seed in [0, 1, 31, 32, 123_456_789, Run.seeds.upperBound - 1] {
    let run = Run(seed: seed)
    let code = try #require(run.code)
    #expect(code.count == 6 && Run(code: code) == run && Run(code: " \(code.lowercased())\n") == run)
  }
  #expect(Run(code: "OIL000") == Run(code: "011000"))
  for wrong in ["", "12345", "1234567", "12345U", "12345é", "🚗🚗🚗🚗🚗🚗"] { #expect(Run(code: wrong) == nil, "\(wrong)") }
  var next = try workshop(3)
  next = Run(seed: next.game().track.seed % Run.seeds.upperBound)
  #expect(next.code != nil)
}

@Test func whatIsBoughtDoesNotChangeTheTracks() throws {
  for seed in 1...20 as ClosedRange<UInt64> {
    var (plain, buying) = (try workshop(seed), try workshop(seed))
    let offer = buying.offers[0]
    // It brings one more track, after the same ones.
    guard offer != .junction else { continue }
    buying.choose(.buy(offer))
    buying.choose(.newOffers)
    for _ in 0..<3 {
      #expect(plain.plans.map(\.seed) == buying.plans.map(\.seed) && plain.plans.map(\.biome) == buying.plans.map(\.biome))
      for option in [Run.Option.tracks, .track(0), .go] { plain.choose(option); buying.choose(option) }
      plain.end(finished())
      buying.end(finished())
    }
  }
}

@Test func theNextPlacesAreSeenBehindTheFinish() throws {
  for seed in 1...20 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    while run.stage == .ready {
      run.choose(.go)
      let track = run.game().track
      let (seen, isLast) = (track.horizon, run.number == Run.tracks)
      #expect(track.choices.isEmpty || track.taking(.left).horizon == seen)
      run.end(finished())
      #expect(isLast ? seen.isEmpty : seen == run.plans.map(\.biome), "seed \(seed)")
      guard run.stage == .workshop else { break }
      run.choose(.tracks)
      run.choose(.track(0))
    }
    #expect(run.number == Run.tracks)
  }
}

@Test func thePlaceItLeavesIsNotAmongTheNext() throws {
  var (seen, canyons): ([Int], Int) = ([], 0)
  for seed in 1...200 as ClosedRange<UInt64> {
    var run = try workshop(seed)
    var places: Set<Biome> = [run.plan.biome]
    while run.stage == .workshop {
      #expect(!run.plans.map(\.biome).contains(run.plan.biome))
      for option in [Run.Option.tracks, .track(0), .go] { run.choose(option) }
      places.insert(run.plan.biome)
      canyons += run.plan.biome == .canyon ? 1 : 0
      run.end(finished())
    }
    #expect(run.stage == .won)
    seen.append(places.count)
  }
  // Most runs come to nearly all of the six.
  #expect(seen.filter { $0 >= 5 }.count > 150, "\(seen.filter { $0 >= 5 }.count)")
  // Where every run begins is not lost for the rest of it.
  #expect(canyons > 100, "\(canyons)")
}

@Test func onlyCommonOffersDoNotGoOnForLong() throws {
  var (plain, all, longest) = (0, 0, 0)
  for seed in 1...300 as ClosedRange<UInt64> {
    var run = try workshop(seed)
    var row = 0
    while run.stage == .workshop {
      let isPlain = run.offers.allSatisfy { run.rarity(of: $0) == .common }
      row = isPlain ? row + 1 : 0
      (plain, all, longest) = (plain + (isPlain ? 1 : 0), all + 1, max(longest, row))
      for option in [Run.Option.tracks, .track(0), .go] { run.choose(option) }
      run.end(finished())
    }
  }
  #expect(longest <= 3 && plain * 100 < all * 40, "\(plain) of \(all), \(longest)")
}

@Test func junctionBringsOneMoreTrackAtOnce() throws {
  var count = 0
  for seed in 1...400 as ClosedRange<UInt64> {
    var run = try workshop(seed)
    guard run.offers.contains(.junction) else { continue }
    count += 1
    let before = run.plans.map(\.seed)
    run.choose(.buy(.junction))
    #expect(run.plans.count == 3 && Array(run.plans.map(\.seed).prefix(before.count)) == before)
    run.choose(.remove(.junction))
    #expect(run.plans.map(\.seed) == before)
  }
  #expect(count > 5)
}

/// What is felt when the run goes on like this.
private func haptic(_ run: inout Run, _ option: Run.Option) -> Haptic? {
  let old = run
  run.choose(option)
  return Haptic(from: old, to: run)
}

@Test func aPurchaseAndAChosenTrackAreFeltAndNothingElse() throws {
  var run = try workshop(with: [.airjump])
  #expect(Haptic(from: run, to: run) == nil)
  #expect(haptic(&run, .buy(.lamps)) == .bought && haptic(&run, .remove(.airjump)) == nil)
  // It is there already, so nothing is bought.
  #expect(haptic(&run, .buy(.lamps)) == nil)
  #expect(haptic(&run, .tracks) == nil && haptic(&run, .track(0)) == .trackChosen && haptic(&run, .go) == nil)
  // A new run in the middle of this one.
  run = try workshop(3)
  #expect(Haptic(from: run, to: Run(seed: 1)) == nil)
  run.choose(.tracks)
  #expect(Haptic(from: run, to: Run(seed: 1)) == nil)
}

@Test func somethingLegendaryIsFeltWhenItComesForSale() throws {
  var run = try workshop(with: [.piston], levels: [.piston: 3])
  var (felt, renewed) = (0, 0)
  while run.canChoose(.newOffers) {
    let now = haptic(&run, .newOffers)
    #expect(now == (run.hasLegendaryOffer ? .legendary : nil))
    renewed += 1
    guard now != nil else { continue }
    felt += 1
    // Only when it comes, and not again when something beside it is bought.
    var next = run
    if let other = run.offers.first(where: { run.rarity(of: $0) != .legendary && run.canChoose(.buy($0)) }) {
      #expect(haptic(&next, .buy(other)) == .bought && next.hasLegendaryOffer)
    }
  }
  #expect(felt > 0 && felt < renewed / 3, "\(felt) of \(renewed)")
}

@Test func somethingLegendaryIsFeltWhenTheWorkshopOpens() throws {
  var (felt, opened) = (0, 0)
  for seed in 1...400 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    run.choose(.go)
    let driving = run
    run.end(finished())
    let now = Haptic(from: driving, to: run)
    #expect(now == (run.hasLegendaryOffer ? .legendary : nil))
    (felt, opened) = (felt + (now == nil ? 0 : 1), opened + 1)
  }
  #expect(felt > 0 && felt < opened / 10, "\(felt) of \(opened)")
}

@Test func aNameHasOneCapitalAndACodeStaysAsItIs() {
  var titles = Change.allCases.map(\.title) + Item.allCases.map(\.title) + RoadType.allCases.map(\.title)
  titles += Biome.allCases.map(\.title) + Daytime.allCases.map(\.title) + Phenomenon.allCases.map(\.title)
  titles += Model.allCases.map(\.title) + Trait.allCases.map(\.title) + Burden.allCases.map(\.title) + Achievement.allCases.map(\.title)
  for biome in Biome.allCases { titles += Weather.allCases.map { $0.title(in: biome) } }
  for title in titles {
    #expect(title.first!.isUppercase && !title.dropFirst().contains(where: \.isUppercase), "\(title)")
  }
  // What was achieved is saved by a name of its own.
  #expect(Achievement(name: "fogsea")?.title == "Fogsea" && Achievement(name: "skipstone") == .skipstone)
  #expect(Achievement.allCases.allSatisfy { Achievement(name: $0.name) == $0 })
}
