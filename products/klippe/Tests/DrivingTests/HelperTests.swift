import Foundation
import Testing

@testable import Driving

private let tick = 1.0 / 120

/// Two platforms with a gap that needs a jump, and then a long rest.
private func gap(_ x: Double = 0) -> Track {
  Track(
    platforms: [
      Box(centre: [0, -0.5, 60], size: [8, 1, 120]), Box(centre: [x, -0.5, 145], size: [6, 1, 32]),
      Box(centre: [x, -0.5, 420], size: [6, 1, 500]),
    ], length: 600)
}

/// Until it has landed on the second platform, or fallen.
private func crossing(_ changes: Set<Change>, level: Int = 1, x: Double = 0, input: (Game) -> Input) -> Game {
  var game = Game(track: gap(x), changes: changes, levels: [:].merging(changes.map { ($0, level) }) { $1 })
  while game.car.z < 135, game.tally.falls == 0 { game.advance(by: tick, input: input(game)) }
  while !game.isOnPlatform, game.tally.falls == 0 { game.advance(by: tick, input: input(game)) }
  return game
}

@Test func theCarJumpsWhenThePlayerForgets() {
  #expect(crossing([]) { _ in Input() }.tally.falls == 1)
  let helped = crossing([.hopper, .piston], level: 3) { _ in Input() }
  #expect(helped.tally.falls == 0)
  // It earns nothing.
  #expect(helped.row == 0 && helped.tally.boosts == 0)
  // A jump the player makes is as before.
  let own = crossing([.hopper, .piston], level: 3) { Input(jump: $0.car.z > 117) }
  #expect(own.row == 1 && own.tally.boosts == 1)
}

/// It pays for each jump, and stops when nothing can be taken.
@Test func aJumpItMakesTakesFromTheMultiplier() {
  func jumping(_ level: Int) -> Game {
    var platforms = [Box(centre: [0, -0.5, 60], size: [8, 1, 120])]
    for index in 0..<3 { platforms.append(Box(centre: [0, -0.5, 144 + 40 * Double(index)], size: [8, 1, 30])) }
    platforms.append(Box(centre: [0, -0.5, 450], size: [8, 1, 440]))
    var game = Game(track: Track(platforms: platforms, length: 600), changes: [.hopper], levels: [.hopper: level])
    while game.car.z < 300, game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
    return game
  }
  #expect([1, 2, 3].map { jumping($0).tally.falls } == [1, 1, 0])
  #expect(abs(jumping(3).tally.times - 0.7) < 1e-9)
}

@Test func theCarSteersOnlyWhenThePlayerDoesNotAndItWouldMiss() {
  let jumping: (Game) -> Input = { Input(jump: $0.car.z > 117) }
  // Its side is more than a metre away.
  #expect(crossing([], x: 4.2, input: jumping).tally.falls == 1)
  let helped = crossing([.homing], x: 4.2, input: jumping)
  #expect(helped.tally.falls == 0 && helped.row == 0)
  // Straight ahead it does nothing.
  #expect(crossing([.homing], input: jumping).row == 1)
  // Against the player it does nothing either.
  #expect(crossing([.homing], x: 4.2) { Input(steer: $0.car.z > 120 ? -0.3 : 0, jump: $0.car.z > 117) }.tally.falls == 1)
}

@Test func onlyLampsShowHowMuchIsLeft() {
  var game = Game(track: Track(seed: 3), changes: [.lamps])
  var pilot = Pilot(takingLeft: true)
  #expect(Game(track: Track(seed: 3)).choicesLeft == nil)
  #expect(game.choicesLeft == game.track.allChoices && game.toChoice == nil)
  #expect(Game(track: Track(seed: 3), changes: [.lamps], levels: [.lamps: 2]).toChoice! > 50)
  while game.status == .driving { game.advance(by: tick, input: pilot.input(for: game)) }
  #expect(game.choicesLeft == 0 && game.track.choices.count == game.track.allChoices)
}

@Test func theBestHelpersAreTheRarest() {
  #expect(Change.hopper.rarity == .legendary && Change.homing.rarity == .legendary)
}

/// Three times before each edge, closer and closer, and nothing after it or where the road ends.
@Test(arguments: 1...3) func theEdgeIsFeltBeforeItComes(level: Int) {
  let road = [Box(centre: [0, -0.5, 30], size: [8, 1, 70]), Box(centre: [0, -0.5, 170], size: [8, 1, 180])]
  var game = Game(track: Track(platforms: road, length: 240), changes: [.rumble], levels: [.rumble: level])
  #expect(game.strips(on: road[0]).count == 3 && game.strips(on: road[1]).isEmpty)
  var (felt, clock): ([Double], Double) = ([], 0)
  while game.isOnPlatform {
    let before = game.rumble
    game.advance(by: 1.0 / 120, input: Input())
    clock += 1.0 / 120
    if game.rumble > before { felt.append(clock) }
  }
  #expect(felt.count == 3 && game.rumble == 0)
  #expect(abs(clock - felt[0] - [0.3, 0.45, 0.6][level - 1]) < 0.03 && felt[1] - felt[0] > felt[2] - felt[1])
  while !game.isStopped, game.tally.falls == 0, game.car.z < 200 {
    game.advance(by: 1.0 / 120, input: Input())
    if game.isOnPlatform, game.car.z > 80 { #expect(game.rumble == 0) }
  }
  #expect(Game(track: Track(platforms: road, length: 240)).strips(on: road[0]).isEmpty)
}
