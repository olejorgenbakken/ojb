import Driving
import Foundation

/// A SKETCH for #572. A road on piers right outside a beach. On one side is low sand with bathing huts and a boardwalk, on the
/// other shallow water. The dunes here are low, with grass on them, and not as in the desert.
struct Beach: Setting {
  let depth = 6.5
  let reach = 240.0
  let isWater = true
  let sight: Float = 345
  let carried = Carried(size: [0.1, 0.04, 0.1], colour: Palette.sand, high: 3, tumbles: false)

  private static let sand = SIMD3<Float>(hex: 0xB4905F)
  private static let wet = SIMD3<Float>(hex: 0x87704F)
  private static let shallow = SIMD3<Float>(hex: 0x3E7F84)
  private static let grass = SIMD3<Float>(hex: 0x76804C)
  private static let plank = SIMD3<Float>(hex: 0x8C7460)
  private static let cloths = [0xA8564A, 0x3F6E8C, 0xA88244, 0x4E7C6C].map { SIMD3<Float>(hex: $0) }
  private static let huts = [0x9C5C50, 0x4E7688, 0x9E8250, 0x5E8270, 0x8A6478].map { SIMD3<Float>(hex: $0) }
  private static let cream = SIMD3<Float>(hex: 0xB0A490)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, left, right, under, wood) = (platform.box, platform.left, platform.right, platform.under, site.palette.strata)
    var random = site.random(box.start, 811)
    let hasWalk = Double.random(in: 0...1, using: &random) < 0.4 && !platform.isAside && platform.index > 0
    for (index, z) in platform.posts(about: 6).enumerated() {
      site.add([left - 0.3, under - 0.4, z - 0.25], [right + 0.3, under, z + 0.25], wood[2])
      for x in [left + 0.3, right - 0.3] { site.pole((x - 0.3)...(x + 0.3), (z - 0.3)...(z + 0.3), top: under - 0.4, wood[1], mesh: Scenery.post.mesh) }
      if !hasWalk, index.isMultiple(of: 2) {
        let low = site.floor(box.centre.x, z) + 0.8
        for (from, to) in [(left, right), (right, left)] { site.rod([from, low, z], [to, under - 0.5, z], 0.18, wood[3]) }
      }
      if hasWalk {
        // A boardwalk under the road, wider than it, with a rail.
        let deck = under - 2.9
        site.add([left - 2.4, deck - 0.3, z - 0.25], [right + 2.4, deck, z + 0.25], wood[2])
        for x in [left - 2.1, right + 2.1] {
          site.pole((x - 0.2)...(x + 0.2), (z - 0.2)...(z + 0.2), top: deck - 0.3, wood[2], mesh: Scenery.post.mesh)
          site.put(0, [x, deck + 0.7, z], [0.14, 1.3, 0.14], wood[1])
        }
      }
    }
    if hasWalk {
      let deck = under - 2.9
      site.put(0, [box.centre.x, deck + 0.08, box.centre.z], [platform.wide + 4.8, 0.16, box.size.z - 1], Self.plank)
      for x in [left - 2.1, right + 2.1] { site.put(0, [x, deck + 1.35, box.centre.z], [0.18, 0.12, box.size.z - 1.6], wood[1]) }
    }
    for z in [box.start + 1, box.end - 1] { site.ring(left, z, 1.3) }
  }

  func surround(_ site: inout Site) {
    let shore = site.track.seed.isMultiple(of: 2) ? 1.0 : -1
    for z in site.places(from: -108, every: 48) {
      var random = site.wild(z, 813)
      if site.isFree(shore * 30, z, 30) { beach(shore, z, &site, &random) }
      water(-shore, z, &site, &random)
    }
  }

  private func beach(_ side: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let water = site.floor(side * 30, z), turn = side < 0 ? 0 : Double.pi
    // First what is under water, then what the water has just left, and dry sand.
    for (edge, up, colour) in [(4.0, 0.1, Self.shallow * 0.86), (8, 0.18, Self.shallow), (13, 0.5, Self.wet), (15.5, 1.1, Self.sand)] {
      let wide = 100 - edge, high = up < 0.4 ? 0.1 : up * 3
      site.put(Coast.strand.mesh, [side * (edge + wide / 2), water + (up < 0.4 ? up : up * 1.5 - 0.35) + (Int(z / 48).isMultiple(of: 2) ? 0 : 0.04), z], [wide, high, 74], colour, turn: turn, casts: false)
    }
    let sand = water + 2.4
    // Low dunes behind it, with grass.
    for _ in 0..<4 {
      let (x, along, wide) = (side * Double.random(in: 62...92, using: &random), z + .random(in: -24...24, using: &random), Double.random(in: 22...38, using: &random))
      site.put(Wild.hill.mesh, [x, sand + 1, along], [wide, wide * 0.24, wide * 1.3], Self.sand * Float.random(in: 0.86...0.96, using: &random), turn: wide)
      for _ in 0..<5 {
        let (dx, dz, high) = (Double.random(in: -0.16...0.16, using: &random) * wide, Double.random(in: -0.2...0.2, using: &random) * wide, Double.random(in: 1...2, using: &random))
        site.put(Scenery.bush.mesh, [x + dx, sand + wide * 0.1, along + dz], [high * 1.6, high * 1.5, high * 1.6], Self.grass * Float.random(in: 0.84...1.05, using: &random))
      }
    }
    // The boardwalk, and the huts in a row behind it, in every other place.
    let isRow = Double.random(in: 0...1, using: &random) < 0.62
    site.put(0, [side * 42, sand - 0.1, z], [3.4, 0.5, 52], Self.plank)
    if isRow { for index in 0..<7 {
      let along = z - 18 + Double(index) * 6, paint = Self.huts[(index * 2 + abs(Int(z / 48))) % 5]
      hut([side * 47.5, sand + 0.3, along], side, paint, &site)
    } }
    for _ in 0..<5 {
      let at = SIMD3(side * Double.random(in: 25...38, using: &random), sand - 0.5, z + .random(in: -22...22, using: &random))
      guard site.isEmpty(at.x, at.z, 4) else { continue }
      parasol(at, Self.cloths.randomElement(using: &random)!, lean: .random(in: -0.14...0.14, using: &random), &site, &random)
    }
    if Int(z / 48).isMultiple(of: 2), site.isEmpty(side * 27, z + 12, 7) {
      // It is held by a line from the sand.
      let (from, at) = (SIMD3(side * 34, sand - 0.4, z + 2), SIMD3(side * 25, sand + 24, z + 14)), cloth = Self.cloths.randomElement(using: &random)!
      site.put(0, from + [0, 0.5, 0], [0.2, 1.4, 0.2], Self.plank)
      site.rod(from + [0, 1, 0], at, 0.07, Self.cream)
      site.put(Scenery.kite.mesh, at, [4.2, 5, 1], cloth, roll: side * 0.35, pitch: 0.3)
      site.put(Scenery.kite.mesh, at + [0, 0.2, -0.3], [2, 2.5, 0.6], Self.cream, roll: side * 0.35, pitch: 0.3)
      for tail in 1...4 { site.put(0, at - [side * -Double(tail) * 0.6, 2.2 + Double(tail) * 0.9, 0], [0.8, 0.28, 0.1], tail.isMultiple(of: 2) ? Self.cream : cloth, roll: 0.5) }
    }
  }

  private func hut(_ low: SIMD3<Double>, _ side: Double, _ paint: SIMD3<Float>, _ site: inout Site) {
    for along in [-1.5, 1.5] { site.put(0, low + [0, 0.2, along], [4, 0.6, 0.3], Self.plank * 0.8) }
    site.put(0, low + [0, 1.9, 0], [3.8, 3, 3.8], paint)
    site.put(Scenery.gable.mesh, low + [0, 4.1, 0], [4.6, 1.6, 4.6], Self.cream * 0.9, turn: .pi / 2)
    // The door, towards the water, and stairs down.
    site.put(0, low + [-side * 1.95, 1.6, 0], [0.1, 2.2, 1.3], Self.cream)
    for index in -2...2 where index != 0 { site.put(0, low + [-side * 1.92, 1.9, Double(index) * 0.85], [0.06, 3, 0.16], Self.cream * 0.96, casts: false) }
    site.put(0, low + [-side * 2.5, 0.1, 0], [1, 0.3, 1.6], Self.plank)
  }

  private func parasol(_ low: SIMD3<Double>, _ cloth: SIMD3<Float>, lean: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let top = low + [-lean * 3, 3, 0]
    site.put(Scenery.post.mesh, low + [-lean * 1.4, 1.5, 0], [0.12, 3.2, 0.12], Self.cream, roll: lean)
    for (index, colour) in [cloth, Self.cream].enumerated() { site.put(Coast.shade.mesh, top, [4.2, 1.1, 4.2], colour, turn: Double(index) * .pi / 4, roll: lean) }
    for along in [-1.0, 1.2] { site.put(0, low + [1.2, 0.34, along], [2.2, 0.12, 1], Self.cloths.randomElement(using: &random)! * 0.9, turn: .random(in: -0.3...0.3, using: &random), casts: false) }
  }

  /// Bars of sand that are seen through the water, old piles that break the waves, and a sail now and then.
  private func water(_ side: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let (x, wide) = (side * Double.random(in: 22...60, using: &random), Double.random(in: 16...30, using: &random)), low = site.floor(x, z)
    if site.isFree(x, z, wide) { site.put(Wild.pan.mesh, [x, low + 0.1, z], [wide, 1, wide * 2], Self.shallow * 0.9, turn: .random(in: -0.4...0.4, using: &random), casts: false) }
    let draw = Double.random(in: 0...1, using: &random)
    if draw < 0.4, site.hasRoom(side * 20, z, wide: 16, long: 4) {
      for index in 0..<7 {
        let at = side * (13 + Double(index) * 2)
        site.put(Scenery.post.mesh, [at, low + 0.5, z + Double(index % 2) * 0.4], [0.5, 2.4 - Double(index) * 0.18, 0.5], site.palette.strata[2] * 1.1)
      }
      site.ring(side * 20, z, 7)
    } else if draw > 0.6, site.isEmpty(side * 44, z, 10) {
      let at = SIMD3(side * 44, low, z)
      site.put(Scenery.hull.mesh, at + [0, 0.5, 0], [2.6, 1.6, 8], Self.huts[abs(Int(z / 48)) % 5] * 0.9)
      site.rod(at + [0, 1, 0.6], at + [0, 11, 0.6], 0.16, Self.plank)
      // The sail, towards the one who drives.
      site.put(Scenery.kite.mesh, at + [side * -1.1, 6.4, 0.4], [4.4, 8.4, 0.5], Self.cloths[abs(Int(z / 48)) % 4] * 0.95)
      site.ring(at.x, z, 5)
    }
  }
}
