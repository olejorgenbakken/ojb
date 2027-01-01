import Driving
import Foundation
import Shapes
import Sky
import Testing

@testable import World

extension Land {
  fileprivate mutating func follow(
    _ game: Game, step: Double, shot: Shot = .driving, isDay: Bool = true, areLampsLit: Bool = false, untouched: Double = 0, isStill: Bool = false
  ) {
    follow(game, step: step, shot: shot, isDay: isDay, areLampsLit: areLampsLit, untouched: untouched, isHeld: false, isStill: isStill)
  }
  /// What has begun so far, as long as it is there.
  fileprivate var begun: Int { gusts.count { $0.since == 0 } + (fish?.since == 0 ? 1 : 0) + (isSwitching ? 1 : 0) }
}

@Test(arguments: Biome.allCases + Biome.coming) func atMostTwoThingsLive(biome: Biome) {
  var (gusts, birds, fish, windows) = (0, 0, 0, 0)
  for seed in UInt64(1)...4 {
    for step in [1.0 / 30, 1.0 / 60, 1.0 / 120] {
      var (game, land, still, pilot) = (Game(track: Track(seed: seed, biome: biome)), Land(), Land(), Pilot(takingLeft: true))
      while game.status == .driving {
        game.advance(by: step, input: pilot.input(for: game))
        // The lamps are lit while the sun is still up.
        land.follow(game, step: step, areLampsLit: true)
        still.follow(game, step: step, areLampsLit: true, isStill: true)
        #expect(land.seen(on: biome) <= (land.flock?.since == nil ? 2 : 3))
        #expect(land.begun == 0 || !land.matters(game, .driving))
        #expect(still.gusts.isEmpty && still.flock == nil && still.fish == nil && !still.isSwitching)
        if land.isFlockUp {
          birds += 1
          let away = land.flock!.at.z - game.car.z
          #expect(away < Land.flight && away > Land.flight - 45 * step - 1)
        }
        gusts += land.gusts.count { $0.since == 0 }
        fish += land.fish?.since == 0 ? 1 : 0
        windows += land.isSwitching ? 1 : 0
        for z in stride(from: game.car.z, to: game.car.z + 200, by: 40) { #expect(abs(land.bent(at: z)) < 1.6) }
      }
    }
  }
  #expect((gusts > 0 || biome.kinds.isEmpty) && birds > 0)
  #expect((fish > 0) == (biome == .sea) && (windows > 0) == (biome == .roofs))
}

@Test func nobodyIsHomeByDayAndNoBirdsFlyAtNight() {
  var (game, land, pilot) = (Game(track: Track(seed: 2, biome: .roofs)), Land(), Pilot(takingLeft: true))
  while game.status == .driving {
    game.advance(by: 1.0 / 30, input: pilot.input(for: game))
    land.follow(game, step: 1.0 / 30, isDay: false, areLampsLit: false)
    #expect(land.flock == nil && !land.isSwitching)
  }
}

@Test func theBirdLeavesWhenItIsTouched() {
  let game = Game(track: Track(seed: 2))
  for step in [1.0 / 30, 1.0 / 120] {
    var (land, time) = (Land(), 0.0)
    while time < 26 {
      time += step
      land.follow(game, step: step, shot: .workshop, untouched: time)
      #expect((land.guest != nil) == (time >= Land.alone))
    }
    land.follow(game, step: step, shot: .workshop, untouched: 0)
    #expect(land.guest?.gone == 0)
    for _ in 0..<Int(5 / step) { land.follow(game, step: step, shot: .workshop, untouched: 60) }
    // Once in a run.
    #expect(land.guest == nil && land.hadGuest)
    #expect(Land(after: land).hadGuest)
  }
}

/// What lives beside the road, what grows on it and the stones that come loose cost no more than was said.
@Test(arguments: Biome.allCases + Biome.coming) func whatLivesIsCheap(biome: Biome) throws {
  let track = Track(seed: 5, biome: biome)
  var (game, world, pilot, most) = (Game(track: track), World(track: track), Pilot(takingLeft: true), 0)
  var still = world
  still.isStill = true
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = 12
  while game.car.z < 700, game.status == .driving {
    for _ in 0..<4 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    func triangles(_ frame: Frame) -> Int { frame.batches.reduce(0) { $0 + $1.instances.count * World.meshes[$1.mesh].triangles } }
    let frame = world.frame(game, step: 1.0 / 15, sun: sun, shape: 0.5), quiet = still.frame(game, step: 1.0 / 15, sun: sun, shape: 0.5)
    #expect(frame.batches.allSatisfy { $0.instances.allSatisfy { $0.transform.w.sum().isFinite && $0.colour.sum().isFinite } })
    most = max(most, triangles(frame) - triangles(quiet))
  }
  #expect(most < 2200)
}

@Test func theClockShowsTheHour() throws {
  let track = Track(seed: 5, biome: .roofs)
  let blocks = Blocks(track: track, path: Path(track))
  let hand = try #require(blocks.sides[.roofs]!.rocks[0].still.first { if case .hand(12) = $0.life { true } else { false } })
  func shown(_ hour: Double) -> SIMD3<Float> {
    var game = Game(track: track)
    game.put(at: [0, 0, hand.z - 50])
    var moment = Moment(game: game, path: Path(track), clock: 0, step: 0, camera: Camera(), dark: 0)
    (moment.hour, moment.isStill) = (hour, true)
    var block = hand.block
    blocks.live(&block, .hand(hours: 12), hand.z, moment)
    return (block.transform.w - hand.block.transform.w).xyz
  }
  #expect(shown(0).y > 0.4 && shown(6).y < -0.4)
  #expect(abs(shown(3).y) < 0.01 && shown(3).length > 0.4 && (shown(3) + shown(9)).length < 0.01)
}
