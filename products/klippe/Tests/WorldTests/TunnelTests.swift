import Driving
import Foundation
import Shapes
import Sky
import Testing
@testable import World

/// Drives in, as fast as it goes.
private func drive(seed: UInt64, _ from: Biome, _ to: Biome, shape: Float, _ body: (Game, World, Frame) -> Void) {
  let track = Track(seed: seed, biome: from, tunnel: to, difficulty: 0.5)
  var pilot = Pilot(takingLeft: track.choices[0].left.roadType == .tunnel)
  var game = Game(track: track)
  var world = World(track: track)
  while game.status == .driving, game.car.z < game.track.tunnel?.range.upperBound ?? .infinity {
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    let frame = world.frame(game, step: 1.0 / 60, sun: Sun(at: Date(timeIntervalSince1970: 1_750_000_000), from: Place(latitude: 60, longitude: 10)), shape: shape)
    if let tunnel = game.track.tunnel, game.car.z > tunnel.range.lowerBound { body(game, world, frame) }
  }
}

/// How far along the track a place in the world is, and how far from the middle.
private func along(_ path: Path, _ at: SIMD3<Float>, near: ClosedRange<Double>) -> (z: Double, x: Float) {
  var best = (z: 0.0, away: Float.infinity)
  for z in stride(from: near.lowerBound, through: near.upperBound, by: 0.5) {
    let away = ((path.place([0, 0, z]) - at) * [1, 0, 1]).length
    if away < best.away { best = (z, away) }
  }
  let (to, heading) = (at - path.place([0, 0, best.z]), path.heading(at: best.z))
  return (best.z, to.x * cos(heading) - to.z * sin(heading))
}

@Test(arguments: [Float(0.42), 0.48, 1.6]) func theFarMouthIsNotSeenWhenThePlaceChanges(shape: Float) {
  var (first, inside) = (Double.infinity, Double.infinity)
  for seed in 1...12 as ClosedRange<UInt64> {
    var isSeen = false
    drive(seed: seed, .canyon, .sea, shape: shape) { game, world, frame in
      let (track, tunnel) = (game.track, game.track.tunnel!)
      let (platform, path, eye) = (track.platforms[tunnel.platform], Path(track), frame.camera.eye)
      let near = tunnel.range.lowerBound - 20...tunnel.range.upperBound + 5
      if game.place == .sea, game.car.z < tunnel.turn + 0.6 { inside = min(inside, along(path, eye, near: near).z - tunnel.range.lowerBound) }
      guard !isSeen else { return }
      isSeen = stride(from: -0.5, through: 0.5, by: 0.1).contains { share in
        let mouth = path.place([platform.centre.x + share * platform.size.x, platform.top + 3, tunnel.range.upperBound])
        return (1..<40).allSatisfy { step in
          let at = along(path, eye + (mouth - eye) * (Float(step) / 40), near: near)
          return abs(Double(at.x) - platform.centre.x) < platform.size.x / 2
        }
      }
      if isSeen { first = min(first, game.car.z - tunnel.turn) }
    }
  }
  print("MOUTH", shape, "eye inside by", inside, "seen after the change by", first)
  #expect(inside > 1)
  #expect(first > 1.5)
}

/// Nor in the stone around the mouths, when the car comes out along one side.
@Test(arguments: [-1.0, 0, 1]) func theEyeIsNeverInTheRock(steer: Double) {
  for seed in 1...8 as ClosedRange<UInt64> {
    let track = Track(seed: seed, biome: .canyon, tunnel: .roofs, difficulty: 0.5)
    let isLeft = track.choices[0].left.roadType == .tunnel
    var (game, world, pilot) = (Game(track: track), World(track: track), Pilot(takingLeft: isLeft))
    let sun = Sun(at: Date(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
    while game.status == .driving, game.car.z < game.track.tunnel?.range.upperBound.advanced(by: 9) ?? .infinity {
      let input = game.isInTunnel ? Input(steer: steer) : pilot.input(for: game)
      game.advance(by: 1.0 / 60, input: input)
      let eye = world.frame(game, step: 1.0 / 60, sun: sun, shape: 0.46).camera.eye
      guard let tunnel = game.track.tunnel, game.car.z > tunnel.range.lowerBound - 6 else { continue }
      let isInside = Blocks(track: game.track, path: Path(game.track)).sides[game.place]!.rocks[0].still.contains { one in
        let (block, away) = (one.block.transform, eye - one.block.transform.w.xyz)
        func share(_ side: SIMD3<Float>) -> Float { (away * side).sum() / (side * side).sum() }
        return abs(share(block.x.xyz)) < 0.5 && abs(share(block.y.xyz)) < 0.5 && abs(share(block.z.xyz)) < 0.5
          && abs(one.z - game.car.z) < 90 && one.mesh != Scenery.mountain.mesh && one.mesh != Scenery.crown.mesh
      }
      #expect(!isInside, "seed \(seed), \(game.car.z - tunnel.range.lowerBound) m in")
    }
  }
}

@Test func theLightDoesNotJumpWhenThePlaceChanges() {
  for (from, to) in [(Biome.peaks, Biome.desert), (.forest, .sea), (.desert, .roofs)] {
    var (last, most): (Frame?, Float) = (nil, 0)
    drive(seed: 3, from, to, shape: 0.46) { _, _, frame in
      if let last {
        for side in [\Light.zenith, \.horizon, \.ambient, \.sun] {
          let step = frame.light[keyPath: side] - last.light[keyPath: side]
          most = max(most, abs(step.x), abs(step.y), abs(step.z))
        }
      }
      last = frame
    }
    #expect(most < 0.09, "\(from) to \(to)")
  }
}

/// The next band of the windsock, on the island where the car can get it, and only for a car that lacks one.
@Test(arguments: [Pickup.Kind.part, .oldCar]) func aLostBandHangsWhereItCanBeTaken(kind: Pickup.Kind) {
  let track = Track(seed: 4, difficulty: 0.5, find: kind)
  func bands(_ parts: Int) -> Int {
    var (game, world, pilot, most) = (Game(track: track, parts: parts), World(track: track), Pilot(takingLeft: true), 0)
    let sun = Sun(at: Date(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
    while game.status == .driving {
      game.advance(by: 1.0 / 60, input: pilot.input(for: game))
      guard let spot = game.track.spot, abs(game.track.platforms[spot.platform].start - game.car.z - 40) < 1 else { continue }
      most = max(most, world.frame(game, step: 1.0 / 60, sun: sun, shape: 0.46).batches.first { $0.mesh == Blocks.sleeve }?.instances.count ?? 0)
    }
    return most
  }
  #expect(bands(3) == 4 && bands(4) == (kind == .oldCar ? 4 : 0))
}
