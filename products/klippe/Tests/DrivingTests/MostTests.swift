import Foundation
import Testing

@testable import Driving

/// No drive gives more than the most that was told before it began, whatever the car has, whichever ways it takes and however often it
/// falls. The number is the same all the way, and cannot be so high that nobody comes near it.
@Test(arguments: 0..<4) func noDriveGivesMoreThanTheMost(part: Int) {
  var random = SeededRandom(state: UInt64(0xA0 + part))
  var closest = 0.0
  for number in 0..<150 {
    let changes = Set((0..<Int.random(in: 0...6, using: &random)).map { _ in Change.allCases.randomElement(using: &random)! })
      .union(number.isMultiple(of: 3) ? [.radar, .rocket, .airjump, .piston, .turbo] : [])
    let levels = Dictionary(uniqueKeysWithValues: changes.map { ($0, Int.random(in: 1...3, using: &random)) })
    let (seed, trait, biome) = (random.next(), ([nil, .long, .short, .lucky, .bends] as [Driving.Trait?]).randomElement(using: &random)!, Biome.allCases.randomElement(using: &random)!)
    let (difficulty, notices) = (Double.random(in: 0...1, using: &random), Set([Item.quarry, .roadwork, .shortcut].filter { _ in random.happens(0.2) }))
    let model = Model.allCases.randomElement(using: &random)!
    // Made as `Run` makes it, with room for the car.
    func made(room: Double, reach: Track.Reach) -> Game {
      let track = Track(seed: seed, trait: trait, biome: biome, room: room, reach: reach, difficulty: difficulty, notices: notices)
      return Game(track: track, changes: changes, levels: levels, parts: model.parts, model: model)
    }
    let plain = made(room: 0, reach: Track.Reach())
    var game = made(room: plain.extraReach, reach: plain.reach)
    let most = game.mostNuts
    let side = [Side.left, .middle, .right].randomElement(using: &random)!
    var pilot = Pilot(taking: side, skill: number.isMultiple(of: 2) ? nil : [.new, .good].randomElement(using: &random)!, seed: random.next())
    pilot.isGreedy = random.happens(0.3)
    while game.status == .driving, game.car.z < 6000 {
      game.advance(by: 1.0 / 60, input: pilot.input(for: game))
      // On the last stretch it is what this track has, and no more than what was told.
      if game.track.nextChoice == nil, game.tally.falls == 0 { #expect(game.mostNuts <= most) }
      if game.tally.earned > most { break }
    }
    #expect(game.tally.earned <= most, "seed \(seed): \(game.tally.earned) of \(most), \(levels), \(model), falls \(game.tally.falls)")
    guard game.status == .finished, most > 0 else { continue }
    closest = max(closest, Double(game.tally.earned) / Double(most))
  }
  #expect(closest > 0.5)
}

/// It is the sum of what lies on the best ways, and a sign for more nuts is in it.
@Test func theMostIsWhatLiesOnTheBestWays() {
  for seed in 1...20 as ClosedRange<UInt64> {
    func best(_ track: Track) -> Int {
      guard let choice = track.nextChoice else {
        return track.pickups.count { $0.kind == .nut } + track.hazards.reduce(0) { $0 + $1.nuts }
      }
      return choice.sides.map { best(track.taking($0)) }.max()!
    }
    let track = Track(seed: seed)
    let game = Game(track: track)
    #expect(game.mostNuts >= best(track))
    let doubled = Track(seed: seed, notices: [.quarry])
    let (more, plain) = (Game(track: doubled).mostNuts, Game(track: track).mostNuts)
    #expect(plain == 0 ? more == 0 : more > plain)
  }
}

/// It is worked out in the first frame of a track, on the road with the most ways. It takes about 6 ms, and the limit is for a busy machine.
@Test func theMostIsFoundAtOnce() {
  var slowest = Duration.zero
  for seed in 1...20 as ClosedRange<UInt64> {
    let game = Game(track: Track(seed: seed, trait: .long, difficulty: 1), changes: [.radar, .turbo])
    slowest = max(slowest, ContinuousClock().measure { _ = game.mostNuts })
  }
  #expect(slowest < .milliseconds(120))
}
