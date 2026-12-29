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

private func isFinishedWithoutAFall(
  _ track: Track, takingLeft: Bool, changes: Set<Change> = []
) -> Bool {
  var game = Game(track: track, changes: changes)
  var pilot = Pilot(track, takingLeft: takingLeft)
  while game.status == .driving {
    game.advance(by: tick, input: pilot.input(for: game))
    if game.parts < 4 || (game.sled.z > 40 && game.speed < 24) { return false }
  }
  return game.status == .finished
}

@Test(arguments: 1...300)
func everyTrackCanBeFinished(seed: UInt64) {
  let track = Track(seed: seed)
  #expect(isFinishedWithoutAFall(track, takingLeft: seed % 2 == 0))
  #expect(track.length > 1000 && track.length < 1500)
}

@Test(arguments: 1...300)
func everyTrackCanBeFinishedAfterTwoLosses(seed: UInt64) {
  let losses: Set<Change> = [.noSki, .noBallast]
  let track = Track(seed: seed, without: losses)
  #expect(isFinishedWithoutAFall(track, takingLeft: seed % 2 == 0, changes: losses))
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
  let fork = track.fork!
  #expect(fork.left != fork.right)
  for (index, change) in [(fork.leftFloor, fork.left), (fork.rightFloor, fork.right)] {
    var game = Game(track: track)
    game.place(on: index)
    game.advance(by: 2, input: Input())
    #expect(game.changes == [change])
  }
}

@Test func nothingIsOfferedTwice() {
  let taken: Set<Change> = [.feather, .sail]
  for seed in UInt64(1)...50 {
    let fork = Track(seed: seed, without: taken).fork
    #expect(fork.map { !taken.contains($0.left) && !taken.contains($0.right) } ?? false)
  }
  #expect(Track(seed: 1, without: Set(Change.allCases)).fork == nil)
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
