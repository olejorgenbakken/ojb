import Driving
import Foundation

/// A SKETCH for #572. A road right over still, dark water, on roots and old logs. Trees with wide feet stand in the water, and moss
/// hangs from them. The mist is thicker than elsewhere.
struct Swamp: Setting {
  let depth = 3.4
  let reach = 200.0
  let isWater = true
  let isClose = true
  let haze: Float = 0.34
  let sight: Float = 300
  let carried = Carried(size: [0.3, 0.05, 0.12], colour: SIMD3(hex: 0x8A8A5E), high: 4, tumbles: true)

  private static let bark = SIMD3<Float>(hex: 0x6A5A50)
  private static let moss = SIMD3<Float>(hex: 0x7C8468)
  private static let leaves = [0x56683C, 0x64703E, 0x4A5E3C].map { SIMD3<Float>(hex: $0) }
  private static let lily = SIMD3<Float>(hex: 0x4F7044)
  private static let mud = SIMD3<Float>(hex: 0x4C4A36)
  private static let reed = SIMD3<Float>(hex: 0x86834E)
  private static let glow = SIMD3<Float>(hex: 0xC8E08A)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, left, right, under, wood) = (platform.box, platform.left, platform.right, platform.under, site.palette.strata)
    var random = site.random(box.start, 831)
    let post = Scenery.post.mesh, isLog = Double.random(in: 0...1, using: &random) < 0.35 && platform.index > 0 && !platform.isAside
    for z in platform.posts(about: isLog ? 9 : 6, in: 1) {
      let water = site.floor(box.centre.x, z)
      site.add([left + 0.1, under - 0.5, z - 0.3], [right - 0.1, under, z + 0.3], wood[2])
      for side in [-1.0, 1] {
        let x = box.centre.x + side * (platform.wide / 2 - 0.7)
        site.pole((x - 0.42)...(x + 0.42), (z - 0.42)...(z + 0.42), top: under - 0.5, Self.bark * 0.9, mesh: post)
        guard !isLog, !platform.isAside else { continue }
        // Roots that come up from the water, over the beam and down again.
        for along in [-1.0, 1] {
          let (bend, far) = (Double.random(in: 1...1.9, using: &random), Double.random(in: 2.2...3.4, using: &random)), colour = Self.bark * Float.random(in: 0.8...1.05, using: &random)
          let knee = SIMD3(x + side * bend, (under + water) / 2 + 0.5, z + along * 0.9)
          site.rod([x, under - 0.35, z + along * 0.2], knee, 0.5, colour)
          site.rod(knee, [x + side * far, water - 0.6, z + along * 1.9], 0.4, colour)
        }
      }
    }
    if isLog {
      // Old trunks lie side by side under it, half in the water.
      let (middles, length) = platform.pieces(about: 17)
      for z in middles { for side in [-1.0, 0, 1] {
        let water = site.floor(box.centre.x, z), thick = Double.random(in: 2.6...3.3, using: &random), x = box.centre.x + side * platform.wide * 0.36
        let long = length + .random(in: 0.4...2.6, using: &random), turn = Double.random(in: -0.03...0.03, using: &random)
        site.put(post, [x, water + 0.5, z], [thick, long, thick], Self.bark * Float.random(in: 0.8...1, using: &random), turn: turn, pitch: .pi / 2)
        site.put(post, [x, water + 0.5, z], [thick * 0.72, long + 0.06, thick * 0.72], wood[0] * 0.86, turn: turn, pitch: .pi / 2)
        if side != 0 { site.put(Wild.pan.mesh, [x + side * thick * 0.3, water + 0.5 + thick * 0.42, z + .random(in: -4...4, using: &random)], [1.5, 1, 6], site.palette.cap, roll: -side * 0.5, casts: false) }
      } }
      site.ring(box.centre.x, box.start, 5)
    }
  }

  func surround(_ site: inout Site) {
    for z in site.places(every: 14) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 833 : 834)
        for (step, near) in [12.0, 25, 42, 66].enumerated() {
          let x = side * (near + .random(in: 0...11, using: &random)), along = z + .random(in: -5...5, using: &random), draw = Double.random(in: 0...1, using: &random)
          if draw < [0.36, 0.52, 0.54, 0.56][step], site.isOwn(x, along), site.isEmpty(x, along, 6) {
            if draw < 0.07 { snag(x, along, &site, &random) } else { cypress(x, along, isNear: step < 2, &site, &random) }
          } else if step < 3, draw > 0.74, site.isOwn(x, along), site.isEmpty(x, along, 6) { bank(x, along, &site, &random) }
        }
        lilies(side * .random(in: 7.5...19, using: &random), z, &site, &random)
        if Double.random(in: 0...1, using: &random) < 0.28 { log(side * .random(in: 12...24, using: &random), z + 5, &site, &random) }
        // Small lights that come from nobody.
        if Double.random(in: 0...1, using: &random) < 0.6 { for _ in 0..<2 {
          let (x, along, up) = (side * Double.random(in: 9...28, using: &random), z + .random(in: -6...6, using: &random), Double.random(in: 1.2...3.6, using: &random))
          site.put(Scenery.crystal.mesh, [x, site.floor(x, along) + up, along], [0.34, 0.34, 0.34], Self.glow, glow: 1, casts: false, life: .floats(0.4, phase: along))
        } }
      }
    }
  }

  private func cypress(_ x: Double, _ z: Double, isNear: Bool, _ site: inout Site, _ random: inout SeededRandom) {
    let water = site.floor(x, z), high = Double.random(in: 15...25, using: &random), wide = high * .random(in: 0.24...0.34, using: &random), turn = Double.random(in: 0...6, using: &random)
    let bark = Self.bark * Float.random(in: 0.82...1.08, using: &random), leaf = Self.leaves.randomElement(using: &random)! * Float.random(in: 0.88...1.05, using: &random)
    site.put(Coast.flare.mesh, [x, water - 0.5 + high / 2, z], [wide, high, wide], bark, turn: turn)
    let crown = high * .random(in: 0.5...0.66, using: &random)
    site.put((isNear ? Scenery.aspen : .bush).mesh, [x, water + high * 0.93, z], [crown, high * 0.36, crown], leaf, turn: turn)
    guard isNear else { return }
    // Moss that hangs from the crown, each tuft thinner at its end.
    for index in 0..<4 {
      let (angle, out, long) = (turn + Double(index) * 1.57, crown * .random(in: 0.12...0.27, using: &random), Double.random(in: 3...6, using: &random))
      let at = SIMD3(x + cos(angle) * out, water + high * 0.9, z + sin(angle) * out)
      site.put(Coast.wisp.mesh, at - [0, long * 0.42, 0], [0.7, long, 0.7], Self.moss * Float.random(in: 0.86...1.04, using: &random), casts: false)
    }
    if Bool.random(using: &random) {
      let angle = turn + 0.4, out = wide * 0.5 + 1, tall = Double.random(in: 0.9...2, using: &random)
      site.put(Coast.flare.mesh, [x + cos(angle) * out, water + tall * 0.3, z + sin(angle) * out], [tall * 0.9, tall, tall * 0.9], bark, turn: angle)
    }
    if Bool.random(using: &random) { site.ring(x, z, min(6, wide * 0.7)) }
  }

  /// One that died, and stands there still.
  private func snag(_ x: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let high = Double.random(in: 10...15, using: &random)
    site.put(Wild.dead.mesh, [x, site.floor(x, z) - 0.6 + high / 2, z], [high * 0.9, high, high * 0.9], Self.bark * 1.1, turn: .random(in: 0...6, using: &random))
    site.ring(x, z, 3)
  }

  /// Mud that has gathered, with ferns and reeds.
  private func bank(_ x: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let (water, wide) = (site.floor(x, z), Double.random(in: 9...15, using: &random))
    site.put(Wild.hill.mesh, [x, water + 0.2, z], [wide, 1.9, wide * 1.3], Self.mud, turn: wide, casts: false)
    for index in 0..<7 {
      let (dx, dz, high) = (Double.random(in: -0.36...0.36, using: &random) * wide, Double.random(in: -0.42...0.42, using: &random) * wide, Double.random(in: 1.6...3.4, using: &random))
      if index < 1 {
        site.put(Coast.fern.mesh, [x + dx, water + 1, z + dz], [3, 1.8, 3], Self.leaves[1], turn: high)
      } else {
        // Reeds stand close together at one end of it.
        site.put(0, [x + dx * 0.5, water + high * 0.5 + 0.3, z + wide * 0.4 + dz * 0.3], [0.1, high, 0.1], Self.reed * Float.random(in: 0.8...1.05, using: &random), roll: dx * 0.05, casts: false, pitch: dz * 0.04)
      }
    }
  }

  private func log(_ x: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    guard site.isEmpty(x, z, 7) else { return }
    let (long, thick, turn) = (Double.random(in: 8...14, using: &random), Double.random(in: 1...1.6, using: &random), Double.random(in: 0...3, using: &random)), at = SIMD3(x, site.floor(x, z) + 0.2, z)
    site.put(Scenery.post.mesh, at, [thick, long, thick], Self.bark * 0.86, turn: turn, pitch: .pi / 2)
    site.put(Wild.pan.mesh, at + [0, thick * 0.5, 0], [thick * 0.9, 1, long * 0.5], site.palette.cap, turn: turn, casts: false)
    site.ring(x, z, 4)
  }

  private func lilies(_ x: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    guard site.isOwn(x, z), site.isEmpty(x, z, 3) else { return }
    let water = site.floor(x, z)
    for index in 0..<6 {
      let (dx, dz, wide) = (Double.random(in: -3.4...3.4, using: &random), Double.random(in: -4.6...4.6, using: &random), Double.random(in: 0.9...2, using: &random))
      site.put(Wild.pan.mesh, [x + dx, water + 0.12 + Double(index) * 0.01, z + dz], [wide, 1, wide], Self.lily * Float.random(in: 0.84...1.08, using: &random), turn: dx * 3, casts: false)
      if index == 0, Double.random(in: 0...1, using: &random) < 0.4 { frog([x + dx, water + 0.2, z + dz], turn: dx, &site) }
      if index == 1 { site.put(Scenery.crystal.mesh, [x + dx, water + 0.34, z + dz], [0.6, 0.5, 0.6], SIMD3(hex: 0xA8707C), casts: false) }
    }
  }

  private func frog(_ at: SIMD3<Double>, turn: Double, _ site: inout Site) {
    let green = SIMD3<Float>(hex: 0x6E8C3A), (ahead, aside) = (SIMD3(sin(turn), 0, cos(turn)), SIMD3(cos(turn), 0, -sin(turn)))
    site.put(Scenery.puff.mesh, at + [0, 0.3, 0], [0.62, 0.5, 0.8], green, turn: turn, pitch: -0.3)
    for side in [-1.0, 1] {
      site.put(Scenery.bush.mesh, at + aside * (side * 0.3) - ahead * 0.2 + [0, 0.16, 0], [0.26, 0.3, 0.52], green * 0.86, turn: turn)
      site.put(Scenery.crystal.mesh, at + aside * (side * 0.15) + ahead * 0.26 + [0, 0.56, 0], [0.17, 0.17, 0.17], Palette.tyre)
    }
  }
}
