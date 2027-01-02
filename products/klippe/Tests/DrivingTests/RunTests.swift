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

/// Speed from the finish of one track is still there on the next, also after the leap from the ledge.
@Test func speedFromOneTrackIsKeptOnTheNext() {
  var run = Run(seed: 1)
  #expect(run.game().speed == 0)
  drive(&run)
  #expect(run.stage == .workshop)
  run.choose(.tracks)
  run.choose(.track(0))
  var next = run.game()
  #expect(next.speed > 10, "\(next.speed)")
  let kept = next.speed
  next.arrive(rolling: true)
  while next.isArriving { next.advance(by: 1.0 / 120, input: Input()) }
  #expect(next.speed == kept, "\(next.speed) \(kept)")
  next.advance(by: 0.2, input: Input())
  #expect(next.speed >= kept - 1e-9, "\(next.speed) \(kept)")
}

@Test(arguments: 1...60 as ClosedRange<UInt64>, [false, true])
func everyRunCanBeWon(seed: UInt64, isBuying: Bool) {
  var run = Run(seed: seed)
  while run.stage == .ready {
    drive(&run, takingLeft: seed.isMultiple(of: 2))
    if run.stage == .workshop {
      while isBuying, let one = run.offers.first(where: { run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
      run.choose(.tracks)
      run.choose(.track(run.plans.count - 1))
      #expect(run.owned.count <= Run.slots)
    }
  }
  #expect(run.stage == .won, "Lost track \(run.number), \(run.plan), \(run.upgrades)")
  #expect(run.number == Run.tracks)
}

@Test(arguments: Driving.Trait.allCases, 1...6 as ClosedRange<UInt64>)
func everyTrackWithATraitCanBeFinished(trait: Driving.Trait, seed: UInt64) {
  for takingLeft in [true, false] {
    var game = Game(track: Track(seed: seed, trait: trait, difficulty: 1))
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
private func workshop(_ seed: UInt64) throws -> Run {
  var run = Run(seed: seed)
  run.choose(.go)
  let box = Box(centre: [0, -0.5, 100], size: [8, 1, 220])
  run.end(finished(Game(track: Track(platforms: [box], length: 60))))
  // Nuts can only be earned.
  return rewritten(run) { $0["nuts"] = 500 }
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
    #expect(game.upgrades == [offers[0]: 1])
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
      upgrades: game.upgrades)))
    #expect(run.upgrades == [bought: 1])
    #expect(run.nextLevel(bought) == min(2, bought.highestLevel))
  }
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

@Test func theRunIsOverWhenAFallCannotBePaid() {
  var run = Run(seed: 1)
  run.choose(.go)
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 300])], length: 4000))
  game.advance(by: 30, input: Input())
  run.end(game)
  #expect(run.stage == .over && run.options == [.newRun])
  run.choose(.newRun)
  #expect(run.stage == .ready && run.number == 1 && run.nuts == 0 && run.upgrades.isEmpty)
}

@Test func theCarStopsBeforeTheRoadEnds() {
  for upgrades in [[:], [.turbo: 3, .noLimit: 3]] as [[Upgrade: Int]] {
    var game = Game(track: Track(seed: 4), upgrades: upgrades)
    game.tally.times = game.mostTimes
    var pilot = Pilot(takingLeft: true)
    while !game.isStopped { game.advance(by: 1.0 / 120, input: pilot.input(for: game)) }
    #expect(game.status == .finished && game.isOnPlatform)
    // In the middle of the ledge, where the next track begins.
    let stand = game.track.after!.stand
    #expect(abs(game.car.z - stand.z) < 0.5 && abs(game.car.x - stand.x) < 0.1)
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

/// In the first workshop with these on the car.
private func workshop(with upgrades: [Upgrade: Int]) throws -> Run {
  rewritten(with(upgrades, try workshop(5))) { ($0["shelf"], $0["otherModel"]) = (["turbo", "spoiler", "ramp"], nil) }
}

private let six: [Upgrade: Int] = [.turbo: 1, .taximeter: 1, .jets: 1, .wings: 1, .tuneUp: 1, .magnet: 1]

@Test func thereIsRoomForSixUpgrades() throws {
  var run = try workshop(with: six)
  #expect(run.canChoose(.tracks))
  // No room for another, but for a level more.
  #expect(run.canChoose(.buy(.turbo)) && !run.canChoose(.buy(.spoiler)))
  run.choose(.remove(.magnet))
  #expect(run.canChoose(.buy(.spoiler)))
}

/// There are three places. What is sold leaves its own empty, and the others stay where they are.
@Test func theShopHasThreePlaces() throws {
  var run = try workshop(with: [:])
  // What is no longer made leaves its place empty too.
  #expect(run.shelf == [.turbo, .spoiler, nil])
  run.choose(.buy(.turbo))
  #expect(run.shelf == [nil, .spoiler, nil] && run.offers == [.spoiler])
  run.choose(.newOffers)
  #expect(run.offers.count == run.shelf.count && run.shelf.count + (run.otherModel == nil ? 0 : 1) == 3)
}

@Test func thereAreNeverMoreThanThreeThingsForSale() {
  for seed in 1...200 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    run.choose(.go)
    run.end(finished())
    for _ in 0..<3 {
      #expect(run.shelf.count + (run.otherModel == nil ? 0 : 1) == 3)
      run.choose(.newOffers)
    }
  }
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
  var run = try workshop(with: [.turbo: 3, .wings: 1, .spoiler: 1])
  #expect(run.owned == [.turbo, .wings, .spoiler])
  for upgrade in [Upgrade.turbo, .spoiler] { run.choose(.remove(upgrade)) }
  #expect(run.nuts == 500 && run.owned == [.wings] && run.nextLevel(.turbo) == 1)
  #expect(!run.canChoose(.remove(.turbo)))
}

/// After the last track the run can go on, and then it only ends with a fall that cannot be paid.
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
      #expect(Run(seed: seed).game(at: daytime).track.phenomena(at: 0, at: daytime).isEmpty)
    }
  }
}

/// The time of the day moves on with what is driven, also after the run is saved.
@Test func theDayGoesOnFromTrackToTrack() throws {
  var run = Run(seed: 1)
  #expect(run.later() == 0)
  drive(&run)
  let later = run.later()
  #expect(later > 20 * Run.pace)
  run = try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run))
  #expect(run.later() == later)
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
  #expect(run.nuts == 494 + 8 && run.plans.map(\.biome) == [.canyon, .desert])
  run.choose(.track(1))
  #expect(run.stage == .ready && run.game().track.biome == .desert)
}

/// What did nothing more without parts comes off, and what it cost is paid back. So is the car.
@Test func aRunWithWhatIsGoneOpens() throws {
  let saved = """
    {"changes":["steering","garage","brink","towing"],"hasBetterOffer":false,"isEndless":false,"isEscaped":false,"isLuckier":false,
    "levels":["steering",1,"garage",2,"brink",1,"towing",3],"number":4,"nuts":10,"parts":1,"pay":[],"model":"soapbox",
    "plan":{"biome":"canyon","seed":309689372594955804,"weather":0,"burden":"fragile"},"plans":[],
    "shelf":["dynamo","lamps",null],"stage":"workshop","timesRenewed":0,
    "story":{"isWhole":true,"isCoded":false,"daytimes":[],"places":[],"falls":0,"ownParts":1,"hasHadUpgrade":true,"hasHadBetter":true,
    "removed":["garage"],"hasTaken":true,"horizon":[]}}
    """
  var run = try JSONDecoder().decode(Run.self, from: Data(saved.utf8))
  #expect(run.owned == [.spareWheel] && run.level(.spareWheel) == 1 && run.nuts == 10 + 8 + 2 * 14 + 22 + 2 * 32 + 22)
  #expect(run.shelf == [nil, nil, nil] && run.story.isWhole && run.model == .commuter && !run.hasUsedSpare)
  let again = try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run))
  #expect(again == run)
  run.choose(.tracks)
  #expect(run.stage == .tracks && run.game().tally.times == 1)
}

/// The next track starts with the revs there were at the finish of the last, also after the run is saved. A new run starts at 1.
@Test func theRevsGoOnToTheNextTrack() throws {
  var run = try workshop(3)
  #expect(Run(seed: 3).game().tally.times == 1)
  run.choose(.tracks)
  run.choose(.track(0))
  run.choose(.go)
  let box = Box(centre: [0, -0.5, 100], size: [8, 1, 220])
  run.end(finished(Game(track: Track(platforms: [box], length: 60), revs: 2.5)))
  run = try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run))
  run.choose(.tracks)
  run.choose(.track(0))
  #expect(run.game().tally.times == 2.5 && run.game().tally.mostTimes == 2.5)
  // No limit may be gone since, and then they stop where they do without it.
  #expect(Game(track: Track(seed: 3), revs: 6).tally.times == 4)
}

/// Both did nothing more when a hill and a bad landing stopped costing speed. They come off, and what they cost is paid back.
@Test func aRunWithGearboxAndHydraulicsOpens() throws {
  let saved = """
    {"isEndless":false,"isEscaped":false,"model":"commuter","number":4,"nuts":10,"pay":[],"plan":{"biome":"canyon","seed":309689372594955804,"weather":0},
    "plans":[],"shelf":["gearbox","turbo","hydraulics"],"stage":"workshop","timesRenewed":0,
    "upgrades":["gearbox",2,"hydraulics",3,"wings",1]}
    """
  var run = try JSONDecoder().decode(Run.self, from: Data(saved.utf8))
  #expect(run.upgrades == [.wings: 1] && run.shelf == [nil, .turbo, nil] && run.nuts == 10 + 2 * 22 + 3 * 14)
  #expect(try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run)) == run)
  run.choose(.tracks)
  #expect(run.stage == .tracks)
}

/// Five that were taken away. They come off, also by their older names, and what each level cost is paid back.
@Test(arguments: [
  ("nitro", 14), ("airBrake", 14), ("chains", 8), ("headlights", 8), ("gps", 14), ("lamps", 8), ("scout", 8), ("junction", 14),
])
func aRunWithAnUpgradeThatIsTakenAwayOpens(name: String, price: Int) throws {
  let saved = """
    {"isEndless":false,"isEscaped":false,"model":"commuter","number":4,"nuts":10,"pay":[],"plan":{"biome":"canyon","seed":309689372594955804,"weather":0},
    "plans":[],"shelf":["\(name)","turbo",null],"stage":"workshop","timesRenewed":0,"upgrades":["\(name)",2,"wings",1]}
    """
  var run = try JSONDecoder().decode(Run.self, from: Data(saved.utf8))
  #expect(run.upgrades == [.wings: 1] && run.shelf == [nil, .turbo, nil] && run.nuts == 10 + 2 * price)
  #expect(try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run)) == run)
  run.choose(.tracks)
  #expect(run.stage == .tracks)
}

/// The nuts from the tracks before go with those from this one, and the run remembers that the spare wheel is used.
@Test func aFallAtTheLowestRevsTakesAllTheNutsOfTheRun() throws {
  var run = try workshop(3)
  run.choose(.tracks)
  run.choose(.track(0))
  run.choose(.go)
  let road = Track(
    platforms: [Box(centre: [0, -0.5, 60], size: [8, 1, 140]), Box(centre: [0, -0.5, 240], size: [8, 1, 200])], length: 260)
  func over(_ falls: Int, _ upgrades: [Upgrade: Int]) -> Game {
    var game = Game(track: road, upgrades: upgrades, nuts: 500)
    while !game.isStopped { game.advance(by: 1.0 / 120, input: Input(jump: game.tally.falls == falls && game.car.z > 127)) }
    return game
  }
  let saved = over(1, [.spareWheel: 1])
  #expect(saved.status == .finished && saved.hasUsedSpare && !saved.tally.isBroke && saved.nuts == 500)
  #expect(over(2, [.spareWheel: 1]).tally.isBroke)
  var broke = run
  broke.end(over(1, [:]))
  #expect(broke.nuts == broke.pay.reduce(0) { $0 + $1.nuts } && !broke.hasUsedSpare)
  run.end(saved)
  #expect(run.nuts > 500 && run.hasUsedSpare)
  // It is not for sale again, since it would do nothing.
  for _ in 0..<60 {
    run.choose(.newOffers)
    #expect(!run.offers.contains(.spareWheel))
  }
}

@Test func theFirstTrackIsInTheCanyon() {
  for seed in UInt64(1)...50 { #expect(Run(seed: seed).plan.biome == .canyon) }
}

@Test func aCodeMakesTheSameRun() throws {
  for seed in [0, 1, 31, 32, 123_456_789, Run.seeds.upperBound - 1] {
    let run = Run(seed: seed)
    let code = try #require(run.code)
    let same = try #require(Run(code: code))
    #expect(code.count == 6 && same.plan == run.plan && same.code == code && same.story.isCoded && Run(code: " \(code.lowercased())\n") == same)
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
    // It makes rare places more common.
    guard offer != .satnav else { continue }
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
      let isPlain = run.offers.allSatisfy { $0.rarity == .common }
      row = isPlain ? row + 1 : 0
      (plain, all, longest) = (plain + (isPlain ? 1 : 0), all + 1, max(longest, row))
      for option in [Run.Option.tracks, .track(0), .go] { run.choose(option) }
      run.end(finished())
    }
  }
  #expect(longest <= 3 && plain * 100 < all * 40, "\(plain) of \(all), \(longest)")
}

/// What is felt when the run goes on like this.
private func haptic(_ run: inout Run, _ option: Run.Option) -> Haptic? {
  let old = run
  run.choose(option)
  return Haptic(from: old, to: run)
}

@Test func aPurchaseAndAChosenTrackAreFeltAndNothingElse() throws {
  var run = try workshop(with: [.wings: 1])
  #expect(Haptic(from: run, to: run) == nil)
  #expect(haptic(&run, .buy(.spoiler)) == .fastened && haptic(&run, .remove(.wings)) == nil)
  // It is there already, so nothing is bought.
  #expect(haptic(&run, .buy(.spoiler)) == nil)
  #expect(haptic(&run, .tracks) == nil && haptic(&run, .track(0)) == .trackChosen && haptic(&run, .go) == nil)
  // A new run in the middle of this one.
  run = try workshop(3)
  #expect(Haptic(from: run, to: Run(seed: 1)) == nil)
  run.choose(.tracks)
  #expect(Haptic(from: run, to: Run(seed: 1)) == nil)
}

@Test func somethingLegendaryIsFeltWhenItComesForSale() throws {
  var (felt, renewed) = (0, 0)
  for seed in 1...20 as ClosedRange<UInt64> {
  var run = try workshop(seed)
  while run.canChoose(.newOffers) {
    let now = haptic(&run, .newOffers)
    #expect(now == (run.hasLegendaryOffer ? .legendary : nil))
    renewed += 1
    guard now != nil else { continue }
    felt += 1
    // Only when it comes, and not again when something beside it is bought.
    var next = run
    if let other = run.offers.first(where: { $0.rarity != .legendary && run.canChoose(.buy($0)) }) {
      #expect(haptic(&next, .buy(other)) == .fastened && next.hasLegendaryOffer)
    }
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
  var titles = Upgrade.allCases.map(\.title) + RoadType.allCases.map(\.title)
  titles += Biome.allCases.map(\.title) + Daytime.allCases.map(\.title) + Phenomenon.allCases.map(\.title)
  titles += Model.allCases.map(\.title) + Trait.allCases.map(\.title) + Achievement.allCases.map(\.title)
  for biome in Biome.allCases { titles += Weather.allCases.map { $0.title(in: biome) } }
  for title in titles {
    #expect(title.first!.isUppercase && !title.dropFirst().contains(where: \.isUppercase), "\(title)")
  }
  // What was achieved is saved by a name of its own.
  #expect(Achievement(rawValue: "fogsea")?.title == "Fogsea" && Achievement(rawValue: "skipstone") == .skipstone)
}
