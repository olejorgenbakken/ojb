import Testing

@testable import Driving

private let tick = 1.0 / 120

/// Floors from the start and forward, each as (start, end), with the top at 0.
private func track(_ floors: [(Double, Double)], blocks: [Box] = [], length: Double = 10_000) -> Track {
  Track(
    floors: floors.map { start, end in
      Box(centre: [0, -0.5, (start + end) / 2], size: [8, 1, end - start])
    },
    blocks: blocks, length: length)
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
  var game = Game(track: track([(-10, 1000), (1000, 1010), (1060, 2000)]))
  while game.kart.y == 0 { game.advance(by: tick, input: Input()) }
  while game.kart.y < 0 { game.advance(by: tick, input: Input()) }
  #expect(game.kart.z < 1002)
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

/// Blocks close together, so that the kart never gets up to speed.
private let slow = track(
  [(-10, 11_000)],
  blocks: (1...400).map { Box(centre: [0, 0.5, Double($0) * 4], size: [8, 1, 1]) })

@Test func chaserTearsOffOnePart() {
  var game = Game(track: slow)
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  #expect(game.parts == 3)
  #expect(abs(game.kart.z - game.chaser - 30) < 1e-9)
}

@Test func caughtRightAfterAFallLosesOnePart() {
  var game = Game(track: track([(-1, 100), (160, 500)]))
  while game.parts == 4 { game.advance(by: tick, input: Input()) }
  game.advance(by: 1, input: Input())
  #expect(game.parts == 3)
}

@Test func runIsOverWithoutParts() {
  var game = Game(track: slow)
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
  var slowFrame = Game(track: .first)
  var fast = Game(track: .first)
  slowFrame.advance(by: 0.5, input: input)
  for _ in 0..<60 { fast.advance(by: tick, input: input) }
  #expect(slowFrame.kart == fast.kart)
  #expect(slowFrame.chaser == fast.chaser)
}

@Test func sameInputSameResult() {
  var one = Game(track: .first)
  var two = Game(track: .first)
  for step in 0..<3000 {
    let input = Input(steer: Double(step % 7 - 3) / 3, jump: step % 90 < 10)
    one.advance(by: 0.016, input: input)
    two.advance(by: 0.016, input: input)
  }
  #expect(one == two)
}

@Test func firstTrackHasWhatThePlanSays() {
  let floors = Track.first.floors
  let gaps = zip(floors, floors.dropFirst()).map { $1.start - $0.end }.filter { $0 > 0.01 }
  let ledges = zip(floors, floors.dropFirst()).filter { $1.top - $0.top == 1.5 }
  #expect(gaps.count == 12)
  #expect(gaps.allSatisfy { $0 > 7.99 && $0 < 12.01 })
  #expect(ledges.count == 6)
  #expect(Track.first.blocks.count == 25)
}

@Test func firstTrackCanBeFinishedWithoutAHit() {
  var game = Game(track: .first)
  var slowest = 24.0
  while game.status == .driving {
    let kart = game.kart
    let ahead = Track.first.blocks.filter { $0.end > kart.z - 2 && $0.start < kart.z + 40 }
    // The nearest lane that is clear of the blocks ahead.
    let lane = [0, -3.2, 3.2]
      .filter { x in ahead.allSatisfy { abs($0.centre.x - x) > 1.9 } }
      .min { abs($0 - kart.x) < abs($1 - kart.x) }!
    let steer = max(-1, min(1, (lane - kart.x) * 5))
    let onFloor = Track.first.floors.last { $0.start <= kart.z }!
    let isLedge = Track.first.floors.contains { $0.start == onFloor.end }
    let jump = kart.y == onFloor.top && onFloor.end - kart.z < (isLedge ? 6 : 2)
    game.advance(by: tick, input: Input(steer: steer, jump: jump))
    if kart.z > 40 { slowest = min(slowest, game.speed) }
  }
  #expect(game.status == .finished)
  #expect(game.parts == 4)
  #expect(slowest == 24)
}

@Test func drivingOffABlockIsNotAHit() {
  let block = Box(centre: [0, 0.5, 48], size: [2, 1, 10])
  var game = Game(track: track([(-10, 500)], blocks: [block]))
  while game.kart.z < 30 { game.advance(by: tick, input: Input()) }
  var wasOnBlock = false
  while game.kart.z < 60 {
    game.advance(by: tick, input: Input(jump: true))
    if game.kart.y == 1 { wasOnBlock = true }
  }
  #expect(wasOnBlock)
  #expect(game.speed == 24)
  #expect(game.track.blocks.count == 1)
}
