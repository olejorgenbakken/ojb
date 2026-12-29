import Testing

@testable import Driving

private let tick = 1.0 / 120

/// Floors from the start and forward, each as (start, end), with the top at 0.
private func track(_ floors: [(Double, Double)], length: Double = 10_000) -> Track {
  Track(
    floors: floors.map { start, end in
      Box(centre: [0, -0.5, (start + end) / 2], size: [8, 1, end - start])
    },
    length: length)
}

private let straight = track([(-10, 11_000)])

@Test func acceleratesToTopSpeed() {
  var game = Game(track: straight)
  game.advance(by: 3, input: Input())
  #expect(game.speed == 24)
}

@Test func jumpsOncePerPress() {
  var game = Game(track: straight)
  var takeOffs = 0
  var wasUp = false
  for _ in 0..<360 {
    game.advance(by: tick, input: Input(jump: true))
    let isUp = game.sled.y > 0
    if isUp, !wasUp { takeOffs += 1 }
    wasUp = isUp
  }
  #expect(takeOffs == 1)
  #expect(!wasUp)
}

@Test func clearsTheWidestGap() {
  var game = Game(track: track([(-10, 60), (72, 500)]))
  while game.sled.z < 59.5 { game.advance(by: tick, input: Input()) }
  game.advance(by: 1, input: Input(jump: true))
  #expect(game.sled.z > 72)
  #expect(game.sled.y == 0)
  #expect(game.speed == 24)
}

@Test func fallingPutsTheKartBack() {
  var game = Game(track: track([(-10, 1500), (1500, 1540), (1600, 2000)]))
  while game.sled.y == 0 { game.advance(by: tick, input: Input()) }
  while game.sled.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.sled.z < 1502)
  #expect(game.speed == 0)
  #expect(game.parts == 4)
}

@Test func missingALedgeCostsSpeed() {
  var ledge = track([(-10, 60), (60, 500)])
  ledge.floors[1].centre.y += 1.5
  var game = Game(track: ledge)
  while game.sled.z < 60 { game.advance(by: tick, input: Input()) }
  #expect(game.sled.y == 1.5)
  #expect(game.speed == 8)
}

/// The gap is too wide, so the sled falls every time.
private let tooWide = track([(-10, 100), (160, 500)])

@Test func avalancheTearsOffOnePart() {
  var game = Game(track: tooWide)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  #expect(game.parts == 3)
  #expect(abs(game.sled.z - game.avalanche - 30) < 1e-9)
}

@Test func caughtRightAfterAFallLosesOnePart() {
  var game = Game(track: tooWide)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  game.advance(by: 1, input: Input())
  #expect(game.parts == 3)
}

@Test func runIsOverWithoutParts() {
  var game = Game(track: tooWide)
  game.advance(by: 60, input: Input())
  #expect(game.parts == 0)
  #expect(game.status == .over)
}

@Test func finishes() {
  var game = Game(track: track([(-10, 200)], length: 100))
  game.advance(by: 10, input: Input())
  #expect(game.status == .finished)
  let end = game
  game.advance(by: 1, input: Input(steer: 1, jump: true))
  #expect(game == end)
}

@Test func slowFrameGivesTheSameResult() {
  let input = Input(steer: 0.3, jump: true)
  var slowFrame = Game(track: Track(seed: 1))
  var fast = Game(track: Track(seed: 1))
  slowFrame.advance(by: 0.5, input: input)
  for _ in 0..<60 { fast.advance(by: tick, input: input) }
  #expect(slowFrame.sled == fast.sled)
  #expect(slowFrame.avalanche == fast.avalanche)
}

@Test func sameInputSameResult() {
  var one = Game(track: Track(seed: 1))
  var two = Game(track: Track(seed: 1))
  for step in 0..<3000 {
    let input = Input(steer: Double(step % 7 - 3) / 3, jump: step % 90 < 10)
    one.advance(by: 0.016, input: input)
    two.advance(by: 0.016, input: input)
  }
  #expect(one == two)
}

@Test func shortFloorIsNotACheckpoint() {
  var game = Game(track: track([(-10, 1000), (1008, 1022), (1080, 2000)]))
  while game.sled.y > -5 {
    let jump = game.sled.z > 999 && game.sled.z < 1005
    game.advance(by: tick, input: Input(jump: jump))
  }
  #expect(game.sled.z > 1022)
  while game.sled.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.sled.z < 1000)
}

@Test func doubleJumpCrossesWhatOneJumpCannot() {
  for hasDoubleJump in [false, true] {
    var game = Game(track: track([(-10, 60), (80, 500)]))
    if hasDoubleJump { game.changes = [.feather] }
    while game.sled.z < 59.5 { game.advance(by: tick, input: Input()) }
    game.advance(by: 0.4, input: Input(jump: true))
    game.advance(by: tick, input: Input())
    // Held from here, so a third jump would need another press.
    game.advance(by: 0.9, input: Input(jump: true))
    #expect((game.sled.z > 80) == hasDoubleJump)
  }
}

@Test func onlyTwoJumpsInTheAir() {
  var game = Game(track: straight)
  game.changes = [.feather]
  var highest = 0.0
  for step in 0..<120 {
    game.advance(by: tick, input: Input(jump: step % 2 == 0))
    highest = max(highest, game.sled.y)
  }
  #expect(highest < 5)
}

@Test func everySeedIsItsOwnTrack() {
  #expect(Track(seed: 7) == Track(seed: 7))
  let lengths = Set((1...100).map { Track(seed: $0).length })
  #expect(lengths.count == 100)
}

/// How it went on the ways that were taken, or nothing after a fall.
private func finishing(_ track: Track, takingLeft: Bool, changes: Set<Change> = []) -> Track? {
  var game = Game(track: track, changes: changes)
  var pilot = Pilot(takingLeft: takingLeft)
  while game.status == .driving {
    game.advance(by: tick, input: pilot.input(for: game))
    if game.parts < 4 || (game.sled.z > 40 && game.speed < 24) { return nil }
  }
  return game.status == .finished ? game.track : nil
}

@Test(arguments: 1...300)
func everyTrackCanBeFinished(seed: UInt64) {
  for takingLeft in [true, false] {
    let track = finishing(Track(seed: seed), takingLeft: takingLeft)
    #expect(track != nil, "left \(takingLeft)")
    if let track { #expect(track.length > 1100 && track.length < 1700 && track.ways.count == 3) }
  }
}

@Test(arguments: 1...300)
func everyTrackCanBeFinishedAfterTwoLosses(seed: UInt64) {
  let losses: Set<Change> = [.noSki, .noBallast]
  #expect(finishing(Track(seed: seed, without: losses), takingLeft: seed % 2 == 0, changes: losses) != nil)
}

@Test(arguments: 1...100)
func aWayGoesOnFromTheSamePlace(seed: UInt64) {
  let track = Track(seed: seed)
  let fork = track.nextFork!
  let (left, right) = (track.taking(.left), track.taking(.right))
  for one in [left, right] {
    #expect(Array(one.floors.prefix(track.floors.count)) == track.floors)
    #expect(Array(one.winds.prefix(track.winds.count)) == track.winds)
    #expect(one.forks[0] == fork)
  }
  let count = track.floors.count
  #expect(left.floors[count...] != right.floors[count...])
  // They bend away from each other, and not back while the other can be seen.
  func turns(_ track: Track) -> [Double] {
    track.bends.filter { $0.start > fork.end && $0.start < fork.end + Track.seen }.map(\.sharpest)
  }
  #expect(!turns(left).isEmpty && turns(left).allSatisfy { $0 < 0 })
  #expect(!turns(right).isEmpty && turns(right).allSatisfy { $0 > 0 })
}

@Test func aFallAfterAChoiceLeadsBackToTheWayThatWasTaken() {
  var game = Game(track: Track(seed: 3))
  let fork = game.track.nextFork!
  game.place(on: fork.rightFloor)
  while game.track.ways.isEmpty { game.advance(by: tick, input: Input()) }
  // Off the end, without a jump.
  while game.sled.y >= game.track.floors[fork.rightFloor].top { game.advance(by: tick, input: Input()) }
  while !game.isOnFloor { game.advance(by: tick, input: Input()) }
  #expect(game.track.ways == [.right] && game.sled.x == 6.5)
}

@Test func someWaysAreOnlyAnotherKindOfTrack() {
  let forks = (1...400 as ClosedRange<UInt64>).map { Track(seed: $0).nextFork! }
  #expect(forks.allSatisfy { $0.left.change != nil || $0.right.change != nil })
  #expect(forks.allSatisfy { ($0.left.change == nil) == ($0.left.route != .plain) })
  let routes = forks.flatMap { [$0.left, $0.right] }.filter { $0.change == nil }.map(\.route)
  #expect((140...260).contains(routes.count))
  #expect(Set(routes) == [.easy, .winding, .stairs])
}

/// Everything that is not a loss makes a track no harder, alone and all at once.
@Test(arguments: Change.allCases)
func everyTrackCanBeFinishedWithEachChange(change: Change) {
  let finished = (1...40 as ClosedRange<UInt64>).count {
    finishing(Track(seed: $0, without: [change]), takingLeft: $0 % 2 == 0, changes: [change]) != nil
  }
  #expect(finished == 40)
}

@Test func windPushesOnlyInTheAir() {
  var windy = track([(-10, 60), (68, 500)])
  windy.winds = [3, 0]
  var game = Game(track: windy)
  while game.sled.z < 59 { game.advance(by: tick, input: Input()) }
  #expect(game.sled.x == 0)
  game.advance(by: 1, input: Input(jump: true))
  #expect(game.sled.x > 1.8 && game.sled.x < 2.3)
}

@Test func withoutBallastTheWindPushesTwiceAsHard() {
  func pushed(_ changes: Set<Change>) -> Double {
    var windy = straight
    windy.winds = [2]
    var game = Game(track: windy, changes: changes)
    game.advance(by: 1, input: Input(jump: true))
    return game.sled.x
  }
  #expect(abs(pushed([.noBallast]) - 2 * pushed([])) < 1e-9)
}

@Test func theWayTakenDecidesWhatChanges() {
  let track = Track(seed: 3)
  let fork = track.nextFork!
  for side in [Side.left, .right] {
    var game = Game(track: track)
    game.place(on: fork.floor(side))
    game.advance(by: 2, input: Input())
    #expect(game.track.ways == [side])
    #expect(game.changes == Set([fork[side].change].compactMap { $0 }))
  }
}

@Test func nothingIsOfferedTwice() {
  let taken: Set<Change> = [.feather, .sail]
  for seed in UInt64(1)...50 {
    let forks = Track(seed: seed, without: taken, ways: [.left, .right]).forks
    let offers = forks.flatMap { [$0.left, $0.right] }.compactMap(\.change)
    #expect(forks.count == 3)
    #expect(Set(offers).count == offers.count && taken.isDisjoint(with: offers))
  }
  #expect(Track(seed: 1, without: Set(Change.allCases)).forks.isEmpty)
}

@Test func aSailFloatsWhileJumpIsHeld() {
  func reach(_ changes: Set<Change>, holding: Bool) -> Double {
    var game = Game(track: straight, changes: changes)
    game.advance(by: 3, input: Input())
    let start = game.sled.z
    game.advance(by: tick, input: Input(jump: true))
    while game.sled.y > 0 { game.advance(by: tick, input: Input(jump: holding)) }
    return game.sled.z - start
  }
  let plain = reach([], holding: true)
  #expect(reach([.sail], holding: false) == plain)
  #expect(reach([.sail], holding: true) > plain + 1)
  // Losing the ballast makes the sail better.
  #expect(reach([.sail, .noBallast], holding: true) > reach([.sail], holding: true) + 1)
}

@Test func aLostSkiTurnsWorseAndJumpsHigher() {
  let whole = Game(track: straight)
  let lame = Game(track: straight, changes: [.noSki])
  #expect(lame.steering == 0.75)
  #expect(lame.jumpHeight > whole.jumpHeight + 0.5)
}

@Test(arguments: 1...100)
func windKeepsItsDirectionAndChangesSlowly(seed: UInt64) {
  let winds = Track(seed: seed).winds
  #expect(winds.allSatisfy { $0 > 0 } || winds.allSatisfy { $0 < 0 })
  #expect(zip(winds, winds.dropFirst()).allSatisfy { abs($0 - $1) < 0.3 })
  #expect(winds.allSatisfy { abs($0) < 4 })
}

/// Drives off the end of a floor at 60 with a touch at a time after the edge.
private func height(touching delay: Double) -> Double {
  var game = Game(track: track([(-10, 60), (200, 500)]))
  while game.isOnFloor { game.advance(by: tick, input: Input()) }
  if delay > 0 { game.advance(by: delay, input: Input()) }
  var highest = game.sled.y
  for _ in 0..<60 {
    game.advance(by: tick, input: Input(jump: true))
    highest = max(highest, game.sled.y)
  }
  return highest
}

@Test func aTouchRightAfterTheEdgeIsStillAJump() {
  #expect(height(touching: 0.05) > 2)
  #expect(height(touching: 0.1) < 0)
}

@Test(arguments: [(0.1, true), (0.2, false)])
func aTouchRightBeforeLandingIsKept(early: Double, isKept: Bool) {
  var game = Game(track: straight)
  game.advance(by: 3, input: Input())
  game.advance(by: tick, input: Input(jump: true))
  // A jump on level ground takes 0.7 seconds.
  game.advance(by: 0.7 - early, input: Input())
  #expect(!game.isOnFloor)
  game.advance(by: tick, input: Input(jump: true))
  game.advance(by: 0.3, input: Input())
  #expect(!game.isOnFloor == isKept)
}

@Test func aJumpIsAsHighAsItSays() {
  var game = Game(track: straight)
  var highest = 0.0
  for _ in 0..<100 {
    game.advance(by: tick, input: Input(jump: true))
    highest = max(highest, game.sled.y)
  }
  #expect(abs(highest - game.jumpHeight) < 0.1)
}

@Test(arguments: [(0.2, true), (0.4, false)])
func aLandingThatJustMissesIsMovedIn(miss: Double, lands: Bool) {
  var beside = track([(-10, 60), (68, 500)])
  beside.floors[1].centre.x = 4 + miss
  var game = Game(track: beside)
  while game.sled.z < 59 { game.advance(by: tick, input: Input()) }
  for _ in 0..<90 where !game.isOnFloor || game.sled.z < 60 {
    game.advance(by: tick, input: Input(jump: true))
  }
  #expect(game.isOnFloor == lands)
  if lands { #expect(abs(game.sled.x - miss) < 1e-9) }
}

@Test func theSledSlidesOnAfterTheThumbIsLifted() {
  var game = Game(track: straight)
  game.advance(by: tick, input: Input(steer: 1))
  #expect(game.sled.x < 0.01)
  game.advance(by: 0.2, input: Input(steer: 1))
  let lifted = game.sled.x
  game.advance(by: 0.5, input: Input())
  #expect(game.sled.x > lifted + 0.5 && game.sled.x < lifted + 0.9)
}

@Test func everythingStandsStillWhenAPartIsTornOff() {
  var game = Game(track: tooWide)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  let torn = game.sled
  game.advance(by: 0.07, input: Input(steer: 1))
  #expect(game.sled == torn)
  game.advance(by: 0.1, input: Input(steer: 1))
  #expect(game.sled.z > torn.z)
}

@Test func theRarestIsSeldomOffered() {
  var counts: [Change.Rarity: Int] = [:]
  for seed in 1...2000 as ClosedRange<UInt64> {
    let fork = Track(seed: seed).forks[0]
    if let change = fork.left.change { counts[change.rarity, default: 0] += 1 }
  }
  // Of about 1500.
  #expect((950...1150).contains(counts[.common]!))
  #expect((290...430).contains(counts[.uncommon]!))
  #expect((50...120).contains(counts[.rare]!))
  #expect((1...20).contains(counts[.legendary, default: 0]))
  for kind in [Change.Kind.modifier, .consumable] {
    #expect(Set(Change.allCases.filter { $0.kind == kind }.map(\.rarity)).count == 4)
  }
}

@Test func onlyModifiersAreKeptForTheNextTrack() {
  let game = Game(track: straight, changes: [.engine, .calm, .noSki, .shield])
  #expect(game.kept == [.engine, .noSki])
}

/// Stands in the way of the storm until something is gone.
private func caught(_ changes: Set<Change>, times: Int = 1) -> Game {
  var game = Game(track: straight, changes: changes)
  game.advance(by: 3, input: Input())
  for _ in 0..<times {
    // It is slower than the car.
    game.avalanche = game.sled.z + 1
    game.advance(by: 0.2, input: Input())
  }
  return game
}

@Test func theShieldTakesOneMeetingWithTheStorm() {
  #expect(caught([]).parts == 3)
  #expect(caught([.shield]).parts == 4)
  #expect(caught([.shield]).changes.isEmpty)
  #expect(caught([.shield], times: 2).parts == 3)
}

@Test func theStormIsRiddenOnceOnATrack() {
  let once = caught([.stormRider])
  #expect(once.parts == 4 && once.speed > 26)
  #expect(caught([.stormRider], times: 2).parts == 3)
}

@Test func aStillStormStandsStill() {
  var game = Game(track: straight, changes: [.stillStorm])
  let storm = game.avalanche
  game.advance(by: 5, input: Input())
  #expect(game.avalanche == storm)
}

@Test func aSpareAndAHeadStartWorkAtOnce() {
  func taking(_ change: Change) -> (before: Game, after: Game) {
    var track = Track(seed: 3)
    track.forks[0].left.change = change
    var game = Game(track: track)
    game.place(on: track.forks[0].leftFloor)
    var before = game
    while !game.changes.contains(change) {
      before = game
      game.advance(by: tick, input: Input())
    }
    return (before, game)
  }
  #expect(taking(.sparePart).after.parts == 5)
  let start = taking(.headStart)
  #expect(start.before.avalanche - start.after.avalanche > 29)
}

@Test func whatIsBetterIsBetter() {
  func game(_ changes: Set<Change>) -> Game {
    var game = Game(track: straight, changes: changes)
    game.advance(by: 4, input: Input())
    return game
  }
  #expect(game([.engine]).speed == 25.5)
  #expect(game([.tyres]).steering > 1)
  #expect(game([.springs]).jumpHeight > game([]).jumpHeight + 0.3)
  var windy = straight
  windy.winds = [3]
  #expect(Game(track: windy, changes: [.calm]).wind == 0)
  var fallen = Game(track: straight, changes: [.softFall])
  fallen.place(on: 0)
  #expect(fallen.speed == 24)
}
