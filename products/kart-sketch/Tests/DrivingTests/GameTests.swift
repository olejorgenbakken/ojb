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
    let isUp = game.kart.y > 0
    if isUp, !wasUp { takeOffs += 1 }
    wasUp = isUp
  }
  #expect(takeOffs == 1)
  #expect(!wasUp)
}

@Test func clearsTheWidestGap() {
  var game = Game(track: track([(-10, 60), (72, 500)]))
  while game.kart.z < 59.5 { game.advance(by: tick, input: Input()) }
  game.advance(by: 1, input: Input(jump: true))
  #expect(game.kart.z > 72)
  #expect(game.kart.y == 0)
  #expect(game.speed == 24)
}

@Test func fallingPutsTheKartBack() {
  var game = Game(track: track([(-10, 1500), (1500, 1540), (1600, 2000)]))
  while game.kart.y == 0 { game.advance(by: tick, input: Input()) }
  while game.kart.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.kart.z < 1502)
  #expect(game.speed == 0)
  #expect(game.parts == 4)
}

@Test func missingALedgeCostsSpeed() {
  var ledge = track([(-10, 60), (60, 500)])
  ledge.floors[1].centre.y += 1.5
  var game = Game(track: ledge)
  while game.kart.z < 60 { game.advance(by: tick, input: Input()) }
  #expect(game.kart.y == 1.5)
  #expect(game.speed == 8)
}

/// The gap is too wide, so the kart falls every time.
private let tooWide = track([(-10, 100), (160, 500)])

@Test func chaserTearsOffOnePart() {
  var game = Game(track: tooWide)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  #expect(game.parts == 3)
  #expect(abs(game.kart.z - game.chaser - 30) < 1e-9)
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
  #expect(slowFrame.kart == fast.kart)
  #expect(slowFrame.chaser == fast.chaser)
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
  while game.kart.y > -5 {
    let jump = game.kart.z > 999 && game.kart.z < 1005
    game.advance(by: tick, input: Input(jump: jump))
  }
  #expect(game.kart.z > 1022)
  while game.kart.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.kart.z < 1000)
}

@Test func doubleJumpCrossesWhatOneJumpCannot() {
  for hasDoubleJump in [false, true] {
    var game = Game(track: track([(-10, 60), (80, 500)]))
    game.hasDoubleJump = hasDoubleJump
    while game.kart.z < 59.5 { game.advance(by: tick, input: Input()) }
    game.advance(by: 0.4, input: Input(jump: true))
    game.advance(by: tick, input: Input())
    // Held from here, so a third jump would need another press.
    game.advance(by: 0.9, input: Input(jump: true))
    #expect((game.kart.z > 80) == hasDoubleJump)
  }
}

@Test func onlyTwoJumpsInTheAir() {
  var game = Game(track: straight)
  game.hasDoubleJump = true
  var highest = 0.0
  for step in 0..<120 {
    game.advance(by: tick, input: Input(jump: step % 2 == 0))
    highest = max(highest, game.kart.y)
  }
  #expect(highest < 5)
}

@Test func everySeedIsItsOwnTrack() {
  #expect(Track(seed: 7) == Track(seed: 7))
  let lengths = Set((1...100).map { Track(seed: $0).length })
  #expect(lengths.count == 100)
}

/// Drives in the middle of each floor and jumps at its edge, with no upgrades.
private func isFinishedWithoutAFall(_ track: Track) -> Bool {
  var game = Game(track: track)
  let floors = track.floors
  while game.status == .driving {
    let kart = game.kart
    let here = floors.lastIndex { $0.start <= kart.z }!
    let next = floors[min(here + 1, floors.count - 1)]
    let isUp = kart.y != floors[here].top
    let jump = !isUp && floors[here].end - kart.z < 1.5
    let lane = isUp && kart.z > floors[here].end - 2 ? next.centre.x : floors[here].centre.x
    game.advance(
      by: tick, input: Input(steer: max(-1, min(1, (lane - kart.x) * 5)), jump: jump))
    if kart.z > 40, game.speed < 24 { return false }
  }
  return game.status == .finished && game.parts == 4
}

@Test(arguments: 1...500)
func everyTrackCanBeFinishedWithoutUpgrades(seed: UInt64) {
  let track = Track(seed: seed)
  #expect(isFinishedWithoutAFall(track))
  #expect(track.length > 1000 && track.length < 1400)
}
