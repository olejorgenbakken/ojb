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

@Test func onlyAScoutKnowsHowMuchIsLeft() {
  var game = Game(track: Track(seed: 3), changes: [.scout])
  var pilot = Pilot(takingLeft: true)
  #expect(Game(track: Track(seed: 3)).choicesLeft == nil)
  #expect(game.choicesLeft == game.track.allChoices && game.toChoice == nil)
  #expect(Game(track: Track(seed: 3), changes: [.scout], levels: [.scout: 2]).toChoice! > 50)
  while game.status == .driving { game.advance(by: tick, input: pilot.input(for: game)) }
  #expect(game.choicesLeft == 0 && game.track.choices.count == game.track.allChoices)
}

@Test func theBestHelpersAreTheRarest() {
  #expect(Change.hopper.rarity == .legendary && Change.homing.rarity == .legendary)
}
