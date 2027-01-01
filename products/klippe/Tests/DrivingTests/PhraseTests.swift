import Testing

@testable import Driving

/// No platform of a phrase is too short, too far or too much to one side for the car it is made for.
@Test(arguments: [
  [:], [.wings: 3], [.turbo: 3, .nitro: 3], [.jets: 3], [.noLimit: 3, .turbo: 3], [.wings: 3, .airBrake: 3], [.chains: 3, .spoiler: 3],
] as [[Upgrade: Int]])
func aDriverWithoutMistakesDoesNotFall(car: [Upgrade: Int]) async {
  let whole = Game(track: Track(seed: 1), upgrades: car)
  let falls = await inParallel(240) { seed -> String? in
    let track = Track(
      seed: seed, weather: seed.isMultiple(of: 2) ? .windy : .clear, biome: Biome.allCases[Int(seed % 6)], room: whole.extraReach,
      reach: whole.reach, difficulty: Double(seed % 8) / 7)
    var game = Game(track: track, upgrades: car)
    var pilot = Pilot(takingLeft: seed.isMultiple(of: 2))
    while game.status == .driving, game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    return game.tally.falls == 0 ? nil : "seed \(seed), \(track.phrases[game.lastPlatform + 1] ?? .plain) at \(Int(game.car.z))"
  }.compactMap { $0 }
  #expect(falls.isEmpty, "\(falls)")
}
