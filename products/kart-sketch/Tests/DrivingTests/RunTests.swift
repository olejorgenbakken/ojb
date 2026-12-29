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
  // The tracks can be read before anything is bought.
  run.choose(.tracks)
  #expect(run.options.contains(.track(1)))
  run.choose(.workshop)
  #expect(run.options.contains(.buy(run.offers[0])))
  #expect(run.nuts == run.pay.reduce(0) { $0 + $1.nuts })
  #expect(run.nuts >= 5)
  let plan = run.plans[1]
  run.choose(.tracks)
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
      run.choose(.repair)
      while isBuying, let one = run.offers.first(where: { run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
      run.choose(.tracks)
      let last = run.plans.count - 1
      // It is not there when the car would not feel it.
      run.choose(isBurdened && run.options.contains(.burdened(last)) ? .burdened(last) : .track(last))
      #expect(run.modifiers.count <= Run.slots)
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
    run.choose(.tracks)
    run.choose(.track(0))
    let game = run.game()
    #expect(game.changes == [offers[0]])
    #expect(game.level(offers[0]) == 1)
    #expect(game.parts == (offers[0] == .garage ? 5 : 4))
  }
}

@Test func whatIsBoughtLastsAsLongAsItsKind() throws {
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
    while game.car.z < 500 {
      let isInFirst = game.car.z < 200
      game.advance(by: 1.0 / 120, input: Input(steer: isInFirst && game.car.x < 3 ? steer : 0))
    }
    return game.tally.bends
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

@Test func changesMakeEachOtherBetter() {
  // Alone, these do nothing.
  for change in [Change.scrap, .streak, .echo] { #expect(jumping([change: 3], parts: 2).gain == 0) }
  let one = jumping([.piston: 1]).gain
  #expect(one > 1.9)
  #expect(jumping([.piston: 1, .scrap: 1], parts: 2).gain > one * 1.5)
  #expect(jumping([.piston: 1, .echo: 1]).gain > one * 1.9)
  #expect(jumping([.piston: 1, .streak: 3], jumps: 8).gain > one * 1.6)
  // Never faster than a car can land.
  #expect(jumping([.piston: 3, .echo: 3, .scrap: 3, .streak: 3], parts: 1, jumps: 9).gain <= Feel.mostBoost)

  // Fifteen boosts put a part back, and no more than the car had.
  func parts(_ levels: [Change: Int], jumps: Int) -> Int { jumping(levels, parts: 1, jumps: jumps).game.parts }
  #expect(parts([.piston: 1], jumps: 16) == 1 && parts([.piston: 1, .dynamo: 1], jumps: 16) == 2)
  #expect(parts([.piston: 1, .dynamo: 1, .echo: 1], jumps: 16) == 3)
  #expect(jumping([.piston: 3, .dynamo: 3, .echo: 3], jumps: 8).game.parts == 4)
}

@Test func twinRaisesTheOthers() {
  let levels: [Change: Int] = [.turbo: 1, .steering: 3, .airjump: 1, .nomad: 1]
  func level(_ change: Change, twin: Int) -> Int {
    Game(track: road, changes: Set(levels.keys).union([.twin]), levels: levels.merging([.twin: twin]) { $1 }).level(change)
  }
  #expect(level(.turbo, twin: 1) == 2 && level(.steering, twin: 1) == 3 && level(.airjump, twin: 1) == 1)
  #expect(level(.airjump, twin: 2) == 2 && level(.nomad, twin: 2) == 1 && level(.nomad, twin: 3) == 2)
  // It can still be taken again.
  let game = Game(track: road, changes: [.turbo, .twin], levels: [.turbo: 2, .twin: 1])
  #expect(game.level(.turbo) == 3 && game.nextLevel(.turbo) == 3)
}

@Test func nutsAndTheLastPartGiveSpeed() {
  func speed(_ change: Change, nuts: Int = 0, parts: Int = 4) -> Double {
    Game(track: road, changes: [change], levels: [change: 1], parts: parts, nuts: nuts).topSpeed
  }
  #expect(speed(.hoarder) == 24 && speed(.hoarder, nuts: 20) == 25 && speed(.hoarder, nuts: 500) == 25.5)
  #expect(speed(.brink, parts: 2) == 24 && speed(.brink, parts: 1) == 26)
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
  saved["offers"] = ["turbo", "nomad", "shelter"]
  return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

private let six: [Change] = [.turbo, .steering, .springs, .airjump, .piston, .paper]

@Test func thereIsRoomForSixModifiers() throws {
  var run = try workshop(with: six)
  #expect(run.canChoose(.tracks))
  // No room for another, but for a level more and for what lasts one track.
  #expect(!run.canChoose(.buy(.nomad)))
  #expect(run.canChoose(.buy(.turbo)) && run.canChoose(.buy(.shelter)))
  run.choose(.sell(.paper))
  #expect(run.canChoose(.buy(.nomad)))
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

@Test func sellingGivesHalfAndForgetsTheLevel() throws {
  var run = try workshop(with: [.turbo, .airjump, .paper], levels: [.turbo: 3])
  #expect(run.value(of: .turbo) == 9 && run.value(of: .airjump) == 5 && run.value(of: .paper) == 0)
  run.choose(.sell(.turbo))
  #expect(run.nuts == 509 && !run.changes.contains(.turbo) && run.nextLevel(.turbo) == 1)
  #expect(!run.canChoose(.sell(.turbo)))
}

@Test func aNetThrowsTheCarUpOnThePlatformItMissed() {
  // Too far for the car, which does not jump.
  for gap in [8.0, 11] {
    func driving(_ changes: Set<Change>) -> Game {
      var game = Game(
        track: Track(
          platforms: [
            Box(centre: [0, -0.5, 100], size: [8, 1, 220]), Box(centre: [0, -0.5, 210 + gap + 7], size: [8, 1, 14]),
            Box(centre: [0, -0.5, 1000 + gap], size: [8, 1, 1530]),
          ], length: 1500), changes: changes)
      while game.car.z < 205 + gap, game.tally.falls == 0 { game.advance(by: 1.0 / 120, input: Input()) }
      while !game.isOnPlatform, game.tally.falls == 0 { game.advance(by: 1.0 / 120, input: Input()) }
      return game
    }
    #expect(driving([]).tally.falls == 1)
    let saved = driving([.escape])
    #expect(saved.tally.falls == 0 && saved.car.y == 0, "gap \(gap)")
    #expect(saved.car.z > 210 + gap && saved.car.z < 224 + gap)
    // It is used up.
    #expect(!saved.changes.contains(.escape))
  }
}

@Test func aNetDoesNothingOnTheWayDownToALowerPlatform() {
  var game = Game(
    track: Track(
      platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220]), Box(centre: [0, -4.5, 500], size: [8, 1, 564])],
      length: 700), changes: [.escape])
  while game.car.z < 300 { game.advance(by: 1.0 / 120, input: Input()) }
  #expect(game.changes.contains(.escape) && game.car.y == -4 && game.tally.falls == 0)
}

@Test func consumablesDoWhatTheySay() {
  func game(_ change: Change, level: Int = 1) -> Game { Game(track: road, changes: [change], levels: [change: level]) }
  #expect(game(.fuel).topSpeed == 26 && game(.fuel, level: 3).topSpeed == 28)
  #expect(game(.ramp).jumpHeight > Game(track: road).jumpHeight)
  // A flying start, and one boost.
  #expect(game(.highway).speed == 30 && game(.highway, level: 3).speed == 34 && game(.highway).tally.boosts == 1)
  #expect(game(.circuit).isWagerKept && !Game(track: road).isWagerKept)
  // How far to the side the next platform can begin, in tenths of a metre, for a car that drives straight.
  func reach(_ change: Change?, level: Int = 1) -> Int {
    (0...40).last { tenths in
      let next = Box(centre: [4 + Double(tenths) / 10, -0.5, 420], size: [8, 1, 400])
      var game = Game(
        track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220]), next], length: 600),
        changes: change.map { [$0] } ?? [], levels: change.map { [$0: level] } ?? [:])
      while game.car.z < 300, game.tally.falls == 0 {
        game.advance(by: 1.0 / 120, input: Input(jump: game.car.z > 205))
      }
      return game.tally.falls == 0
    } ?? -1
  }
  let reaches = [reach(nil), reach(.chains), reach(.chains, level: 2), reach(.chains, level: 3)]
  #expect(zip(reaches, reaches.dropFirst()).allSatisfy { $0 < $1 }, "\(reaches)")
}

@Test func treasureAndWagerPayAtTheFinish() {
  func pay(_ change: Change, level: Int) -> Int {
    var run = Run(seed: 2)
    run.choose(.go)
    let box = Box(centre: [0, -0.5, 100], size: [8, 1, 220])
    run.end(finished(Game(track: Track(platforms: [box], length: 60), changes: [change], levels: [change: level])))
    return run.pay.first { $0.reason == .castle || $0.reason == .circuit }?.nuts ?? 0
  }
  #expect(pay(.castle, level: 1) == 4 && pay(.castle, level: 3) == 9)
  #expect(pay(.circuit, level: 1) == 6 && pay(.circuit, level: 3) == 13 && pay(.fuel, level: 1) == 0)
}

/// Each fifth landing in a row is a boost for every car. `streak` makes it bigger, and gives a nut at level 3.
@Test func aLongRowIsABoostForEveryCar() {
  #expect(jumping([:], jumps: 4).gain == 0)
  let plain = jumping([:], jumps: 5)
  #expect(plain.gain > 3.8 && plain.game.tally.rows == 1 && plain.game.rowSteps == 5)
  #expect(jumping([:], jumps: 6).game.rowSteps == 1)
  let gains = (1...3).map { jumping([.streak: $0], jumps: 5).gain }
  #expect(plain.gain < gains[0] && gains[0] < gains[1] && gains[1] < gains[2])
  let run = Run(seed: 1)
  #expect(run.collected(in: jumping([:], jumps: 10).game) == 0)
  #expect(run.collected(in: jumping([.streak: 2], jumps: 10).game) == 0)
  #expect(run.collected(in: jumping([.streak: 3], jumps: 10).game) == 2)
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
  #expect(run.options == [.endless, .newRun])
  run.choose(.endless)
  #expect(run.isEndless && run.stage == .workshop && run.number == Run.tracks)
  run.choose(.tracks)
  run.choose(.track(0))
  drive(&run)
  #expect(run.stage == .workshop && run.number == Run.tracks + 1)
  #expect(run.price(.repair) == Run.repairPrice + 2)
}

@Test func theSpeedometerSaysWhatWorksNow() {
  func effects(_ levels: [Change: Int], parts: Int = 4, nuts: Int = 0, weather: Weather = .clear) -> [SpeedEffect] {
    Game(track: Track(seed: 3, weather: weather), changes: Set(levels.keys), levels: levels, parts: parts, nuts: nuts).speedEffects
  }
  #expect(effects([:]).isEmpty && effects([.steering: 1]).isEmpty)
  #expect(effects([.turbo: 1]) == [.change(.turbo)])
  #expect(effects([.brink: 1]).isEmpty && effects([.brink: 1], parts: 1) == [.change(.brink)])
  #expect(effects([.hoarder: 1]).isEmpty && effects([.hoarder: 1], nuts: 9) == [.change(.hoarder)])
  #expect(effects([.splash: 1], weather: .rain).isEmpty && effects([.splash: 2], weather: .rain) == [.change(.splash)])
  #expect(effects([.highway: 1]) == [.boost])
}

@Test func aBurdenIsForOneTrackAndTheWorkshopAfterIt() throws {
  var run = try workshop(5)
  run.choose(.tracks)
  let index = try #require(run.plans.indices.first { run.options.contains(.burdened($0)) })
  run.choose(.burdened(index))
  #expect(run.isBurdened && run.game().burden == run.plan.burden)
  drive(&run)
  #expect(run.isLuckier && run.offers.count >= 3)
  run.choose(.tracks)
  run.choose(.track(0))
  #expect(!run.isBurdened && run.game().burden == nil)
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

/// One that is not felt would be luck for nothing.
@Test func aBurdenIsOnlyOfferedWhenItIsFelt() {
  var seen: Set<Burden> = []
  for seed in UInt64(1)...30 {
    var run = Run(seed: seed, trying: [.shelter])
    run.choose(.go)
    drive(&run)
    guard run.stage == .workshop else { continue }
    run.choose(.tracks)
    for (index, plan) in run.plans.enumerated() where run.options.contains(.burdened(index)) {
      seen.insert(plan.burden)
      #expect(plan.burden != .fragile || run.parts > 1)
    }
  }
  #expect(seen.count == 3)
}

@Test func theFirstTrackHasNothingThatNeedsLuck() {
  for seed in UInt64(1)...60 {
    for daytime in [Daytime.night, .morning, .midday, .evening] {
      #expect(Run(seed: seed).game(at: daytime).track.phenomenon == nil)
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
