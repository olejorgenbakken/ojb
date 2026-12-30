import Testing

@testable import Driving

/// It costs no parts and no jump, for any car, and all is another place on the other side.
@Test(arguments: Biome.allCases) func everyCarGetsThroughATunnel(biome: Biome) {
  let cars: [[Change: Int]] = [[:], [.turbo: 3, .unlimited: 3], [.springs: 3], [.wings: 3], [.steering: 3], [.piston: 3, .turbo: 3]]
  for goal in Biome.allCases where goal != biome {
    for car in cars {
      let whole = Game(track: Track(seed: 1, biome: biome), changes: Set(car.keys), levels: car)
      for seed in 1...4 as ClosedRange<UInt64> {
        let track = Track(seed: seed, biome: biome, tunnel: goal, room: whole.extraReach, reach: whole.reach, difficulty: 0.5)
        var game = Game(track: track, changes: Set(car.keys), levels: car)
        var pilot = Pilot(takingLeft: track.choices[0].left.roadType == .tunnel)
        var places: [Biome] = []
        while game.status == .driving {
          game.advance(by: 1.0 / 60, input: pilot.input(for: game))
          if places.last != game.place { places.append(game.place) }
          if game.isInTunnel { #expect(game.weather.isEmpty && game.isOnPlatform || game.car.y > game.platform.top) }
        }
        #expect(game.status == .finished && places == [biome, goal], "seed \(seed) to \(goal) with \(car.keys)")
      }
    }
  }
}
