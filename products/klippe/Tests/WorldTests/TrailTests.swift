import Driving
import Foundation
import Shapes
import Testing

@testable import World

@Test func theStonesShineOnTheInsideOnly() throws {
  let track = Track(seed: 3), bend = try #require(track.bends.first { $0.length > 40 })
  for step in [1.0 / 30, 1.0 / 60, 1.0 / 120] {
    for (side, isInside) in [(1.0, true), (0, false), (-1, false)] {
      var (game, trail, brightest) = (Game(track: track), Trail(), Float(0))
      game.put(at: [0, 0, bend.start])
      while game.car.z < bend.end - 2 {
        let road = try #require(track.platforms.last { $0.start <= game.car.z })
        let aside = side * (bend.sharpest > 0 ? 1 : -1) * (road.size.x / 2 - 0.9)
        game.put(at: [road.centre.x + aside, road.top, game.car.z])
        game.advance(by: step, input: Input())
        trail.follow(game, step: step, isStill: true)
        brightest = max(brightest, trail.light)
        if !game.isOnPlatform || game.tally.boosts > 0 { break }
      }
      #expect((brightest == 1) == isInside)
    }
  }
}

@Test(arguments: Biome.allCases + Biome.coming) func theStonesLieAtTheEdgeOfTheRoad(biome: Biome) {
  for seed in UInt64(0)..<12 {
    let track = Track(seed: seed, biome: biome)
    let all = Blocks.kerbs(Stretch(track: track, path: Path(track), from: -.infinity, to: .infinity, biome: biome))
    #expect(track.bends.isEmpty || !all.isEmpty)
    for z in stride(from: 0, to: track.length, by: 20) { #expect(all.count { $0.z > z && $0.z < z + 160 } < 45) }
    for one in all {
      #expect(track.bends.contains { $0.start < one.z && $0.end > one.z })
      #expect(track.platforms.contains { $0.start <= one.z - 1.4 && $0.end >= one.z + 1.4 })
    }
  }
}

@Test func theNearerTheEdgeTheMoreStones() {
  let start = Game(track: Track(seed: 3))
  for step in [1.0 / 30, 1.0 / 120] {
    var (game, trail, still, pilot, landed, left) = (start, Trail(), Trail(), Pilot(takingLeft: true), 0, 0)
    while game.status == .driving, game.car.z < 900 {
      let before = game
      game.advance(by: step, input: pilot.input(for: game))
      trail.follow(game, step: step, isStill: false)
      still.follow(game, step: step, isStill: true)
      let new = trail.hits.filter { $0.since == 0 }
      if game.landings > before.landings { #expect(new.contains { $0.isLanding } == (game.landedAfter < 5.5)) }
      for hit in new {
        #expect(hit.near > 0 && hit.near <= 1)
        if hit.isLanding { landed += 1 } else { left += 1 }
        #expect(hit.isLanding || game.track.platforms.contains { $0.end == hit.at.z })
      }
      #expect(still.hits.isEmpty)
      #expect(trail.hits.count < 4)
    }
    #expect(landed + left > 0)
  }
}

/// Past a tunnel it is still the road of the car, in another place.
@Test func theStonesShineOnBothSidesOfATunnel() {
  var seen = 0
  for seed in UInt64(0)..<12 {
    let before = Track(seed: seed, biome: .canyon, tunnel: .forest)
    let sides: [Side] = [.left, .right]
    guard let track = sides.map({ before.taking($0) }).first(where: { $0.tunnel != nil }), let turn = track.tunnel?.turn else { continue }
    let own: [Blocks.Kerb] = Blocks(track: track, path: Path(track)).kerbs.own
    for kerb in own { #expect(kerb.biome == track.place(at: kerb.z)) }
    for bend in track.bends where bend.start > turn && bend.end - bend.start > 8 {
      let there = own.filter { $0.z > bend.start && $0.z < bend.end }
      #expect(!there.isEmpty)
      seen += 1
    }
  }
  #expect(seen > 0)
}
