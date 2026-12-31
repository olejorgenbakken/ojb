import Testing

@testable import Driving

/// It costs no parts and no jump, for any car, and all is another place on the other side.
@Test(arguments: Biome.allCases) func everyCarGetsThroughATunnel(biome: Biome) {
  let cars: [[Change: Int]] = [[:], [.turbo: 3], [.springs: 3], [.wings: 3], [.steering: 3], [.piston: 3, .turbo: 3]]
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

/// One run in three, on one track from the third to the seventh, and never to a place that is chosen next.
@Test func aTunnelIsOnTheSameTrackWhateverIsChosen() {
  var found: [Int] = []
  for seed in 1...150 as ClosedRange<UInt64> {
    let numbers = [0, 1].map { index in
      var run = Run(seed: seed)
      var numbers: [Int] = []
      while run.stage != .won, run.stage != .over {
        if run.stage == .workshop {
          run.choose(.tracks)
          run.choose(.track(index))
        }
        let track = run.game().track
        if let goal = track.taking(.left).tunnel?.to ?? track.taking(.right).tunnel?.to {
          numbers.append(run.number)
          #expect(goal != run.plan.biome && !run.horizon.contains(goal))
        }
        run.choose(.go)
        let end = Track(platforms: [Box(centre: [0, -0.5, 10], size: [8, 1, 60])], length: 1)
        var game = Game(track: end)
        while game.status == .driving { game.advance(by: 0.1, input: Input()) }
        run.end(game)
      }
      return numbers
    }
    #expect(numbers[0] == numbers[1] && numbers[0].count <= 1, "\(seed)")
    found += numbers[0]
  }
  #expect((35...65).contains(found.count) && Set(found) == Set(3...7), "\(found.count)")
}
