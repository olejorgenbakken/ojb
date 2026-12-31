import Testing

@testable import Driving

private let tick = 1.0 / 120

@Test(arguments: Model.allCases) func theCarLeapsDownFromTheLedge(model: Model) {
  for seed in 1...5 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    var game = Game(track: track, changes: [.springs, .tripod], model: model)
    #expect(game.car == [0, 0, track.start] && !game.isArriving)
    game.arrive(rolling: true)
    #expect(game.car == track.before.stand && game.isArriving && !game.hasBegun)
    // A thumb that moves before it is on the road does nothing.
    var time = 0.0
    while game.isArriving {
      game.advance(by: tick, input: Input(steer: 1, jump: true, moved: 0.3))
      time += tick
      #expect(game.car.x == 0 && game.parts == Game(track: track, model: model).parts)
    }
    #expect(time < 1 && game.isOnPlatform && game.car.z < track.start - 3, "\(time), \(game.car.z)")
    #expect(game.tally.falls == 0)

    // Without thumbs it stands where a track has always begun.
    var waiting = Game(track: track, model: model)
    waiting.arrive(rolling: false)
    for _ in 0..<240 { waiting.wait(by: tick) }
    #expect(waiting.speed == 0 && abs(waiting.car.z - track.start) < 2, "\(waiting.car.z)")
    let place = waiting.car
    waiting.wait(by: 1)
    #expect(waiting.car == place)
    // And it is driven from there.
    waiting.advance(by: 1, input: Input())
    #expect(waiting.car.z > place.z + 3)
  }
}

/// A new run comes down from a cloud, and stands where a track has always begun when no thumb is there.
@Test(arguments: Model.allCases) func theCarFallsDownToTheRoad(model: Model) {
  for seed in 1...5 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    var game = Game(track: track, changes: [.springs, .wings], model: model)
    game.arriveFromAbove()
    let road = track.platforms[0]
    #expect(game.isArriving && !game.isOnPlatform && game.car.y > road.top + 8)
    var time = 0.0
    while !game.isOnPlatform, time < 2 {
      game.wait(by: tick)
      time += tick
    }
    #expect(abs(time - 0.55) < 0.05 && game.car.z > road.start && game.tally.falls == 0, "\(time), \(game.car)")
    for _ in 0..<240 { game.wait(by: tick) }
    #expect(game.speed == 0 && abs(game.car.z - track.start) < 2, "\(game.car.z)")
    game.advance(by: 1, input: Input())
    #expect(game.car.z > track.start + 1)
  }
}

/// Somebody who does not drive on in the middle of a track does not have the car braked.
@Test func onlyTheLeapGoesOnByItself() {
  var game = Game(track: Track(seed: 1))
  game.advance(by: 1, input: Input())
  let before = game
  game.wait(by: 1)
  #expect(game.car == before.car && game.speed == before.speed)
}

@Test func theCarComesToTheLedge() {
  var track = Track(seed: 2)
  #expect(track.after == nil)
  while track.nextChoice != nil { track = track.taking(.right) }
  let ledge = track.after!
  #expect(track.length == ledge.edge.z - 30 && !track.bends.contains { $0.end > track.length })
  var game = Game(track: track)
  game.place(on: track.platforms.count - 1)
  while !game.isDone { game.advance(by: tick, input: Input(steer: game.car.x < ledge.edge.x + 2 ? 0.4 : 0)) }
  // The run goes on while it still rolls.
  #expect(game.status == .finished && !game.isStopped && game.speed > 10)
  var hurried = game
  hurried.stop()
  while !game.isStopped { game.advance(by: tick, input: Input()) }
  for one in [game, hurried] { #expect(abs(one.car.z - ledge.stand.z) < 0.5 && abs(one.car.x - ledge.stand.x) < 0.15, "\(one.car)") }
}

/// The run is over as soon as nothing can save it, and never while something can. The same car with more parts is driven on in
/// many ways, and comes to a fall in all of them.
@Test(arguments: Biome.allCases) func theLastFallIsNeverTooEarly(biome: Biome) {
  var early = 0
  for seed in 1...60 as ClosedRange<UInt64> {
    var random = SeededRandom(state: seed)
    var track = Track(seed: seed, biome: biome)
    while track.nextChoice != nil { track = track.taking(.left) }
    let owned = Set(Change.allCases.filter { $0 != .towing }.shuffled(using: &random).prefix(4))
    let levels = Dictionary(uniqueKeysWithValues: owned.map { ($0, Int.random(in: 1...3, using: &random)) })
    var last = Game(track: track, changes: owned, levels: levels, parts: 1)
    var other = last
    let from = Int.random(in: 1..<track.platforms.count - 3, using: &random)
    last.place(on: from)
    var input = Input()
    while !last.isDone {
      if Int.random(in: 0..<20, using: &random) == 0 { input = Input(steer: .random(in: -1...1, using: &random), jump: .random(using: &random)) }
      other = last
      last.advance(by: tick, input: input)
    }
    guard last.status == .over else { continue }
    other.parts = 9
    other.advance(by: tick, input: input)
    if other.tally.falls < last.tally.falls { early += 1 } else { continue }
    for way in 0..<12 {
      var saved = other
      for frame in 0..<240 where saved.tally.falls == other.tally.falls {
        saved.advance(by: tick, input: Input(steer: [-1, 0, 1][way % 3], jump: way < 6 ? frame % 12 < 4 + way / 3 * 4 : way < 9))
        #expect(!saved.isOnPlatform || saved.tally.falls > other.tally.falls, "seed \(seed), \(owned), way \(way)")
        if saved.isOnPlatform { break }
      }
    }
  }
  #expect(early > 20, "\(early)")
}

/// A track that is chosen in a run under way starts from the button, and there is time to put the thumbs on the screen.
@Test(arguments: Model.allCases) func nobodyFallsBeforeTheThumbsAreThere(model: Model) {
  for seed in 1...400 as ClosedRange<UInt64> {
    let track = Track(seed: seed, difficulty: Double(seed % 5) / 4)
    // The fastest and the slowest car, with the leap from the ledge and with Reduce Motion.
    for (changes, leaps) in [(Set<Change>(), true), ([], false), ([.turbo, .piston], true), ([.turbo, .piston], false)] {
      var game = Game(track: track, changes: changes, levels: [.turbo: 4, .piston: 4], model: model)
      if leaps { game.arrive(rolling: true) }
      var time = 0.0
      while game.car.z < track.platforms[0].end, time < 9 {
        // A finger that has not come yet, which is what a screen without one says.
        game.advance(by: tick, input: Input(moved: 0))
        time += tick
        #expect(game.car.x == track.platforms[0].centre.x && track.curvature(at: game.car.z) == 0)
      }
      // The paper car gains speed faster than the others.
      #expect(time > (model == .paper ? 1.7 : 2.5) && game.tally.falls == 0 && game.parts == 4, "\(seed): \(time)")
    }
  }
}

/// The thumb that touched the button is not known, and the first one that comes steers.
@Test func theFirstThumbSteersOnANewTrack() {
  for controls in [PlayerSettings.Controls.twoThumbs, .oneThumb] {
    var hands = Hands(controls: controls)
    #expect(!hands.isWaiting && hands.input() == Input(moved: 0))
    hands.move(1, x: 300, y: 700, at: 0)
    hands.lift(1, at: 0.1)
    #expect(hands.input() == Input(moved: 0))
    hands.touch(2, x: 80, y: 600, at: 0.5)
    hands.move(2, x: 100, y: 600, at: 0.6)
    let input = hands.input()
    #expect(input.moved == 1 && !input.jump)
  }
}
