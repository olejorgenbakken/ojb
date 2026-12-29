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

@Test func aRunGoesFromTrackToTrackToWorkshop() {
  var run = Run(seed: 1)
  #expect(run.stage == .ready)
  #expect(run.options == [.go])
  drive(&run)
  #expect(run.stage == .tracks)
  #expect(run.nuts == run.pay.reduce(0) { $0 + $1.nuts })
  #expect(run.nuts >= 5)
  let plan = run.plans[1]
  run.choose(.track(1))
  #expect(run.stage == .workshop)
  #expect(run.plan == plan)
  #expect(run.number == 2)
  run.choose(.leave)
  #expect(run.stage == .ready)
  let track = run.game().track
  #expect(track.trait == plan.trait && track.weather == plan.weather)
}

@Test(arguments: 1...8 as ClosedRange<UInt64>)
func everyRunCanBeWonWithoutBuying(seed: UInt64) {
  var run = Run(seed: seed)
  while run.stage == .ready {
    drive(&run, takingLeft: seed.isMultiple(of: 2))
    // The one that is last is as good as any.
    if run.stage == .tracks {
      run.choose(.track(run.plans.count - 1))
      run.choose(.repair)
      run.choose(.leave)
    }
  }
  #expect(run.stage == .won, "Lost track \(run.number), \(run.plan)")
  #expect(run.number == Run.tracks)
}

@Test(arguments: Driving.Trait.allCases, 1...6 as ClosedRange<UInt64>)
func everyTrackWithATraitCanBeFinishedWithOnePart(trait: Driving.Trait, seed: UInt64) {
  for takingLeft in [true, false] {
    var game = Game(track: Track(seed: seed, trait: trait), parts: 1, stormGain: 0.9)
    // The storm is not what is tried here.
    game.storm = -100_000
    var pilot = Pilot(takingLeft: takingLeft)
    var steps = 0
    while game.status == .driving, steps < 120 * 240 {
      game.advance(by: 1.0 / 120, input: pilot.input(for: game))
      steps += 1
    }
    #expect(game.status == .finished)
    #expect(game.tally.falls == 0)
    #expect(game.track.choices.count == trait.choices)
    #expect(game.track.trait == trait)
  }
}

@Test func aTraitChangesWhatIsOffered() {
  for seed in 1...60 as ClosedRange<UInt64> {
    let lucky = Track(seed: seed, trait: .lucky).choices[0]
    let loaded = Track(seed: seed, trait: .loaded).choices[0]
    #expect([lucky.left, lucky.right].allSatisfy { $0.change?.rarity != .common })
    #expect(loaded.left.change != nil && loaded.right.change != nil)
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
  run.choose(.track(0))
  // Nuts can only be earned, so they are written into what is saved.
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["nuts"] = 500
  return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

@Test func theWorkshopSellsWhatTheCarHasOnTheNextTrack() throws {
  for seed in 1...40 as ClosedRange<UInt64> {
    var run = try workshop(seed)
    let offers = run.offers
    #expect(Set(offers).count == 3)
    let price = run.price(.buy(offers[0]))
    run.choose(.buy(offers[0]))
    #expect(run.nuts == 500 - price)
    #expect(!run.options.contains(.buy(offers[0])))
    run.choose(.leave)
    let game = run.game()
    #expect(game.changes == [offers[0]])
    #expect(game.level(offers[0]) == 1)
    #expect(game.parts == (offers[0] == .parts ? 5 : 4))
  }
}

@Test func whatIsBoughtLastsAsLongAsItsKind() throws {
  for seed in 1...20 as ClosedRange<UInt64> {
    var run = try workshop(seed)
    let bought = run.offers[0]
    run.choose(.buy(bought))
    run.choose(.leave)
    let game = run.game()
    run.choose(.go)
    run.end(finished(Game(
      track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60),
      changes: game.changes, levels: game.levels, parts: game.parts)))
    #expect(run.changes.contains(bought) == (bought.kind == .modifier))
    #expect(run.nextLevel(bought) == 2)
    #expect(run.parts <= 4)
  }
}

@Test func aRepairPutsBackOnePartUntilTheCarIsWhole() throws {
  var run = try workshop(3, parts: 2)
  #expect(run.parts == 2)
  run.choose(.repair)
  run.choose(.repair)
  #expect(run.parts == 4)
  #expect(!run.options.contains(.repair))
  run.choose(.repair)
  #expect(run.parts == 4 && run.nuts == 500 - 12)
}

@Test func newOffersCostMoreEachTime() throws {
  var run = try workshop(3)
  let offers = run.offers
  run.choose(.newOffers)
  #expect(run.nuts == 498 && run.offers != offers)
  run.choose(.newOffers)
  #expect(run.nuts == 495)
}

@Test func nothingIsBoughtWithoutNuts() {
  var run = Run(seed: 3)
  run.choose(.go)
  run.end(finished())
  run.choose(.track(0))
  while run.canChoose(.newOffers) { run.choose(.newOffers) }
  let before = run
  for option in run.options where run.price(option) > run.nuts { run.choose(option) }
  #expect(run == before)
}

@Test func aSavedRunGoesOnWhereItWas() throws {
  var run = Run(seed: 9)
  drive(&run)
  run.choose(.track(0))
  var loaded = try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run))
  #expect(loaded == run)
  run.choose(.newOffers)
  loaded.choose(.newOffers)
  #expect(loaded == run)
}

@Test func theRunIsOverWithoutParts() {
  var run = Run(seed: 1)
  run.choose(.go)
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 9000])], length: 4000), parts: 1)
  game.storm = 5
  game.advance(by: 0.1, input: Input())
  run.end(game)
  #expect(run.stage == .over && run.options == [.newRun])
  run.choose(.newRun)
  #expect(run.stage == .ready && run.number == 1 && run.nuts == 0 && run.changes.isEmpty)
}

@Test func theCarStopsBeforeTheRoadEnds() {
  for speedUp in [Set<Change>(), [.turbo, .nomad, .spoiler]] {
    var game = Game(track: Track(seed: 4), changes: speedUp, levels: [.turbo: 3, .nomad: 3, .spoiler: 3])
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
    game.storm = -10_000
    while game.car.z < 500 {
      let isInFirst = game.car.z < 200
      game.advance(by: 1.0 / 120, input: Input(steer: isInFirst && game.car.x < 3 ? steer : 0))
    }
    return game.tally.bends
  }
  #expect(bends(steer: 1) >= 1)
  #expect(bends(steer: 0) == 0)

  var game = Game(track: track)
  game.advance(by: 4, input: Input())
  game.storm = game.car.z - 5
  game.advance(by: 0.1, input: Input())
  #expect(game.tally.escapes == 0)
  game.storm = game.car.z - 20
  game.advance(by: 0.1, input: Input())
  #expect(game.tally.escapes == 1)
}
