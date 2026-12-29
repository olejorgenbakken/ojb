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
  game.storm = -10_000
  while game.car.z < 135, game.tally.falls == 0 { game.advance(by: tick, input: input(game)) }
  while !game.isOnPlatform, game.tally.falls == 0 { game.advance(by: tick, input: input(game)) }
  return game
}

@Test func theCarJumpsWhenThePlayerForgets() {
  #expect(crossing([]) { _ in Input() }.tally.falls == 1)
  let helped = crossing([.hopper, .piston]) { _ in Input() }
  #expect(helped.tally.falls == 0)
  // It earns nothing.
  #expect(helped.row == 0 && helped.tally.boosts == 0)
  // A jump the player makes is as before.
  let own = crossing([.hopper, .piston]) { Input(jump: $0.car.z > 117) }
  #expect(own.row == 1 && own.tally.boosts == 1)
}

@Test func theFirstLevelJumpsOnceBetweenTwoRests() {
  func falls(_ level: Int) -> Int {
    var platforms = [Box(centre: [0, -0.5, 60], size: [8, 1, 120])]
    for index in 0..<3 { platforms.append(Box(centre: [0, -0.5, 144 + 40 * Double(index)], size: [8, 1, 30])) }
    platforms.append(Box(centre: [0, -0.5, 450], size: [8, 1, 440]))
    var game = Game(track: Track(platforms: platforms, length: 600), changes: [.hopper], levels: [.hopper: level])
    game.storm = -10_000
    while game.car.z < 300, game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
    return game.tally.falls
  }
  #expect(falls(1) == 1 && falls(2) == 1 && falls(3) == 0)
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

@Test func timeGoesSlowerWhenItMatters() {
  func seconds(_ changes: Set<Change>, level: Int = 1) -> (all: Double, slowest: Double) {
    var game = Game(track: gap(), changes: changes, levels: [.focus: level])
    var pilot = Pilot(takingLeft: true)
    var (steps, slowest) = (0, 1.0)
    while game.car.z < 200 {
      game.advance(by: tick, input: pilot.input(for: game))
      steps += 1
      slowest = min(slowest, game.pace)
    }
    #expect(game.tally.falls == 0)
    // Back again on the long platform.
    #expect(game.pace > 0.95)
    return (Double(steps) * tick, slowest)
  }
  let (without, first, third) = (seconds([]), seconds([.focus]), seconds([.focus], level: 3))
  #expect(without.slowest == 1 && first.slowest < 0.85 && third.slowest < first.slowest)
  #expect(first.all > without.all + 0.1 && third.all > first.all && third.all < without.all + 2)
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

@Test func onlyInsightShowsWhatWorksTogether() {
  func run(_ changes: Set<Change>) -> Run { Run(seed: 1, trying: changes) }
  #expect(!run([.echo]).isLinked(.buy(.piston), to: .echo))
  let seeing = run([.echo, .insight])
  #expect(seeing.isLinked(.buy(.piston), to: .echo) && seeing.isLinked(.sell(.echo), with: .buy(.piston)))
  #expect(!seeing.isLinked(.buy(.lamps), to: .echo))
  for one in Change.allCases {
    #expect(!one.isLinked(to: one))
    for two in Change.allCases { #expect(one.isLinked(to: two) == two.isLinked(to: one)) }
  }
}

@Test func theBestHelpersAreTheRarest() {
  #expect(Change.hopper.rarity == .legendary && Change.homing.rarity == .legendary)
  #expect(Change.focus.rarity == .rare && Change.insight.rarity == .rare)
}
