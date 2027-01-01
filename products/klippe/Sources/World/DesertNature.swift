import Driving
import Foundation

/// A SKETCH for #555. Dunes lie only where the wind leaves the sand. Around them are plains that it has blown clean, clay where a
/// river ended and dried, and the beds of rivers that run once in some years, with trees that reach the water below.
extension Desert {
  static let kinds = ["dunes", "stones", "clay", "river"]

  private static let straw = SIMD3<Float>(hex: 0x94763E)
  private static let granite = SIMD3<Float>(hex: 0xA2664A)
  private static let clay = SIMD3<Float>(hex: 0xA87E5A)
  private static let wood = SIMD3<Float>(hex: 0x40302C)

  /// Hills of hard rock that stand alone on a plain of gravel, with the stones that have come loose from them.
  func stones(_ site: inout Site) {
    for z in site.places(every: 44) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 201 : 202)
        for (step, near) in [34.0, 76, 140].enumerated() {
          let wide = [17.0, 36, 74][step] * .random(in: 0.7...1.25, using: &random), high = wide * .random(in: 0.42...0.66, using: &random)
          let (x, along) = (side * (near + .random(in: 0...20, using: &random)), z + .random(in: -14...14, using: &random))
          let (turn, shade) = (Double.random(in: 0...6, using: &random), Float.random(in: 0.88...1.04, using: &random))
          let skips = Double.random(in: 0...1, using: &random)
          guard skips < [0.62, 0.6, 0.72][step], site.isEmpty(x, along, wide * 0.6) else { continue }
          let low = site.floor(x, along)
          site.put(Wild.dome.mesh, [x, low + high * 0.42, along], [wide, high, wide * 1.3], Self.granite * shade, turn: turn)
          site.put(Wild.dome.mesh, [x + wide * 0.38 * cos(turn), low + high * 0.2, along + wide * 0.45 * sin(turn)], [wide * 0.7, high * 0.56, wide * 0.66],
            Self.granite * shade * 0.93, turn: turn + 2)
          guard step < 2 else { continue }
          for _ in 0..<5 {
            let (size, angle) = (Double.random(in: 1.2...4.2, using: &random), Double.random(in: 0...6.28, using: &random)), out = wide * .random(in: 0.66...0.95, using: &random)
            let (at, to) = (x + cos(angle) * out, along + sin(angle) * out)
            guard site.isEmpty(at, to, size) else { continue }
            site.put(Wild.boulder.mesh, [at, low + size * 0.3, to], [size * 1.2, size * 0.9, size], Self.granite * shade * 0.9, turn: angle)
          }
        }
      }
    }
    tufts(&site, every: 15, count: 5)
  }

  /// Clay as flat as a floor, between high dunes, with trees that died when the water no longer came.
  func clay(_ site: inout Site) {
    for z in site.places(every: 46) {
      var random = site.wild(z, 211)
      for side in [-1.0, 1] {
        let wide = Double.random(in: 52...66, using: &random), x = side * .random(in: 20...27, using: &random)
        let (turn, shade) = (Double.random(in: 0...6, using: &random), Float.random(in: 0.95...1.03, using: &random))
        guard site.isFree(x, z, 34) else { continue }
        // The ground is not one height everywhere, so it lies over the highest of it.
        let low = site.floor(x, z) + 0.12 + (side > 0 ? 0.03 : 0)
        site.put(Wild.pan.mesh, [x, low, z], [wide, 1, 58], Self.clay * shade, turn: turn, casts: false)
        site.put(Wild.cracks.mesh, [x, low + 0.07, z], [wide * 0.94, 1, 54], Self.clay * 0.62, turn: turn + 1, casts: false)
        for _ in 0..<Int.random(in: 1...3, using: &random) {
          let (at, to, high) = (side * .random(in: 13...44, using: &random), z + .random(in: -20...20, using: &random), Double.random(in: 5...9.5, using: &random))
          let (turn, skips) = (Double.random(in: 0...6, using: &random), Float.random(in: 0.85...1.1, using: &random))
          guard site.isEmpty(at, to, high * 0.5) else { continue }
          site.put(Wild.dead.mesh, [at, low + high / 2 - 0.2, to], [high, high, high], Self.wood * skips, turn: turn)
        }
        let (at, up) = (side * .random(in: 86...104, using: &random), Double.random(in: 22...40, using: &random))
        if site.isFree(at, z, 52) {
          let turn = Double.random(in: -0.3...0.3, using: &random)
          site.put(Scenery.dune.mesh, [at, site.floor(at, z) + up / 2 - 0.6, z], [78, up, 84], site.palette.cap * Float.random(in: 0.94...1.06, using: &random), turn: side > 0 ? turn : .pi - turn)
        }
      }
    }
  }

  /// A bed of sand that winds from one side of the road to the other, with trees along it.
  func river(_ site: inout Site) {
    func middle(_ z: Double) -> Double { 26 * sin(z / 47) }
    for z in site.places(every: 9) {
      var random = site.wild(z, 221)
      let x = middle(z), turn = atan2(middle(z + 1) - x, 1)
      if site.isFree(x, z, 18) {
        site.put(Blocks.stone, [x, site.floor(x, z) - 0.3, z], [13.5, 0.9, 13], Self.clay * Float.random(in: 0.95...1.02, using: &random), turn: turn, casts: false)
      }
      for side in [-1.0, 1] {
        let (near, draw) = (x + side * .random(in: 9.5...17, using: &random), Double.random(in: 0...1, using: &random))
        let high = Double.random(in: 6...10, using: &random), size = Double.random(in: 1...2.8, using: &random)
        if draw < 0.5, site.isEmpty(near, z, 5) { acacia(near, z, high: high, &site, &random) }
        let (at, to) = (x + side * .random(in: 6...8.5, using: &random), z + .random(in: -4...4, using: &random))
        if draw > 0.35, site.isEmpty(at, to, 2) {
          site.put(Wild.boulder.mesh, [at, site.floor(at, to) + size * 0.25, to], [size * 1.4, size, size], Self.granite * 0.8, turn: high)
        }
      }
    }
    for z in site.places(every: 54) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 222 : 223)
        for (step, near) in [62.0, 118].enumerated() {
          let (x, up) = (side * (near + .random(in: 0...16, using: &random)), [7.0, 20][step] * .random(in: 0.7...1.3, using: &random))
          guard site.isFree(x, z, 40) else { continue }
          site.put(Wild.hill.mesh, [x, site.floor(x, z) + up * 0.44, z], [[46, 92][step], up, 66], site.palette.cap * [0.98, 0.82][step], turn: up)
        }
      }
    }
    tufts(&site, every: 15, count: 4)
  }

  /// A flat crown in two or three layers, on a trunk that parts low.
  private func acacia(_ x: Double, _ z: Double, high: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let (low, wide, turn) = (site.floor(x, z), high * .random(in: 1.05...1.4, using: &random), Double.random(in: 0...6, using: &random))
    let leaves = SIMD3<Float>(hex: 0x686C38) * Float.random(in: 0.85...1.05, using: &random)
    site.put(Wild.fork.mesh, [x, low + high * 0.43, z], [wide * 0.8, high * 0.9, wide * 0.8], Self.wood * 1.3, turn: turn)
    site.put(Scenery.crown.mesh, [x, low + high * 0.9, z], [wide, high * 0.2, wide * 0.9], leaves, turn: turn)
    site.put(Scenery.bush.mesh, [x + cos(turn) * wide * 0.36, low + high * 0.76, z + sin(turn) * wide * 0.36], [wide * 0.6, high * 0.15, wide * 0.56], leaves * 0.9, turn: turn)
  }

  /// Dry grass.
  private func tufts(_ site: inout Site, every step: Double, count: Int) {
    for z in site.places(every: step) {
      var random = site.wild(z, 231)
      for _ in 0..<count {
        let (x, along, size) = (Double.random(in: -48...48, using: &random), z + .random(in: 0...step, using: &random), Double.random(in: 0.6...1.2, using: &random))
        let shade = Float.random(in: 0.82...1.05, using: &random)
        guard site.isEmpty(x, along, 1.5) else { continue }
        site.put(Scenery.bush.mesh, [x, site.floor(x, along) + size * 0.25, along], [size * 1.1, size * 0.9, size], Self.straw * shade, turn: size * 3, casts: false)
      }
    }
  }
}
