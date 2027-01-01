import Driving
import Foundation

/// A SKETCH for #555. Around an old town with steep roofs lie the quarters that were built later: houses of five floors with flat
/// roofs, and works by the railway. Between them are streets and squares where the trees have grown as high as the houses.
extension Roofs {
  static let kinds = ["gables", "flats", "works", "trees"]

  private static let leaves = [0x56683C, 0x64713E, 0x4A5E40, 0x7A7440].map { SIMD3<Float>(hex: $0) }

  /// One place in the rows that the houses stand in. False where a house with a steep roof is to stand.
  func other(_ kind: String, _ x: Double, _ z: Double, step: Int, wide: Double, top: Double, _ site: inout Site) -> Bool {
    var random = site.wild(z, UInt64(401 + step) + (x < 0 ? 10 : 0))
    let draw = Double.random(in: 0...1, using: &random)
    switch kind {
    case "flats":
      if draw < 0.12 { return false }
      flat(x, z, wide: wide + 1.2, top: top + 2, isNear: step < 2, &site, &random)
    case "works":
      if draw < 0.16 { return false }
      if draw < 0.42 {
        flat(x, z, wide: wide + 2, top: top + 1, isNear: step < 2, &site, &random)
        return true
      }
      // Large halls, lower than the houses, and tall chimneys among them.
      if draw > 0.9, step > 0 { chimney(x, z, top: top, &site, &random) } else if draw > 0.78, step > 0 { tanks(x, z, top: top, &site, &random) } else {
        hall(x, z, wide: wide + 2.6, top: top + 1, &site, &random)
      }
    case "trees":
      // Whole blocks of it, and not one here and there.
      let isPark = sin(z / 23 + Double(step) * 0.9 + (x < 0 ? 2 : 0) + Double(site.track.seed % 7)) > 0.15
      guard isPark else { return false }
      for (dx, dz) in [(-2.9, -3.2), (3, 2.8)] {
        let (at, to) = (x + dx + .random(in: -1...1, using: &random), z + dz + .random(in: -1...1, using: &random))
        let low = site.floor(at, to), high = (top - low) * .random(in: 0.86...1.08, using: &random), crown = Double.random(in: 8...10.5, using: &random)
        let leaf = Self.leaves.randomElement(using: &random)! * Float.random(in: 0.88...1.04, using: &random)
        site.put(Scenery.bole.mesh, [at, low + high * 0.3, to], [1.2, high * 0.7, 1.2], SIMD3(hex: 0x5A463E))
        site.put([Scenery.beech, .aspen].randomElement(using: &random)!.mesh, [at, low + high * 0.72, to], [crown, high * 0.56, crown], leaf, turn: crown * 3)
      }
    default: return false
    }
    return true
  }

  private func flat(_ x: Double, _ z: Double, wide: Double, top: Double, isNear: Bool, _ site: inout Site, _ random: inout SeededRandom) {
    let (low, long) = (site.floor(x, z) - 1, 12.4)
    let wall = Self.walls.randomElement(using: &random)! * Float.random(in: 0.86...1, using: &random)
    site.put(0, [x, (low + top) / 2 - 0.4, z], [wide, top - low - 0.8, long], wall)
    site.put(Wild.tray.mesh, [x, top - 0.1, z], [wide + 0.7, 1.5, long + 0.5], site.palette.strata.randomElement(using: &random)! * 0.9)
    // Felt and gravel, darker than any street in the sun.
    let roof = top - 0.38
    site.put(0, [x, roof - 0.2, z], [wide * 0.96, 0.44, long * 0.95], Self.felt * Float.random(in: 0.88...1.08, using: &random))
    if isNear { windows(x, z, wide: wide, long: long, top: top - 0.8, &site, &random) }
    let (left, back) = (x - wide * 0.24, z + long * 0.22)
    switch Int.random(in: 0..<5, using: &random) {
    case 0, 1:
      // Where the stairs come up, and a row of pipes.
      site.put(0, [left, roof + 1.2, back], [3, 2.6, 3.4], wall * 0.88)
      site.put(0, [left, roof + 2.6, back], [3.4, 0.25, 3.8], Self.brick)
      for index in 0..<3 { site.put(0, [x + wide * 0.24, roof + 0.9, z - 2 + Double(index) * 2.2], [0.8, 1.8, 0.8], Self.brick) }
    case 2:
      // Water, high enough to run down to the taps.
      for dx in [-1.0, 1] { for dz in [-1.0, 1] { site.put(0, [left + dx, roof + 1, back + dz], [0.25, 2, 0.25], Self.brick) } }
      site.put(Scenery.post.mesh, [left, roof + 3.4, back], [3.4, 3, 3.4], SIMD3(hex: 0x8A5C48))
      site.put(Wild.chimney.mesh, [left, roof + 5.3, back], [3.9, 1, 3.9], Self.brick)
    case 3:
      // Somebody grows something.
      for index in 0..<3 {
        let at = z - 3.4 + Double(index) * 3.2
        site.put(0, [x, roof + 0.35, at], [wide * 0.62, 0.7, 1.5], SIMD3(hex: 0x7A5440))
        for dx in [-0.18, 0.02, 0.2] { site.put(Scenery.bush.mesh, [x + dx * wide, roof + 1, at], [2, 1.3, 1.5], Self.leaves[index] * 1.05, turn: dx * 9) }
      }
    default:
      site.put(0, [x + wide * 0.2, roof + 0.7, z], [1.9, 1.3, 4.6], SIMD3(hex: 0x6E6A78))
      site.put(0, [left, roof + 1.3, back], [1, 2.6, 2.6], Self.brick)
    }
  }
  private static let felt = SIMD3<Float>(hex: 0x6A5E6A)

  private func hall(_ x: Double, _ z: Double, wide: Double, top: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let (low, long, high) = (site.floor(x, z) - 1, 12.6, 3.4)
    let wall = [0x8E4E48, 0x9A5E4E, 0x7E4850].map { SIMD3<Float>(hex: $0) }.randomElement(using: &random)! * Float.random(in: 0.9...1.04, using: &random)
    site.put(0, [x, (low + top) / 2, z], [wide, top - low, long], wall)
    site.put(Wild.teeth.mesh, [x, top + high / 2, z], [wide, high, long], Self.slate * Float.random(in: 0.88...1.05, using: &random))
    let isLit = Double.random(in: 0...1, using: &random) < 0.3
    site.put(Wild.glass.mesh, [x, top + high / 2, z], [wide, high, long], isLit ? Palette.light : Blocks.darkWindow, glow: isLit ? Blocks.windowLight : 0, casts: false)
    // Long windows between the pillars of the wall.
    let side = x < 0 ? 1.0 : -1
    for along in [-0.3, 0, 0.3] {
      site.put(0, [x + side * wide / 2, top - 3, z + along * long], [0.16, 3.6, 2.2], isLit ? Palette.light : Blocks.darkWindow, glow: isLit ? Blocks.windowLight : 0, casts: false)
    }
  }
  private static let slate = SIMD3<Float>(hex: 0x6C5660)

  private func chimney(_ x: Double, _ z: Double, top: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let (low, high) = (site.floor(x, z) - 1, top + .random(in: 15...24, using: &random))
    site.put(0, [x, low + 5, z], [8, 12, 9], SIMD3(hex: 0x7E4850))
    site.put(Wild.chimney.mesh, [x, (low + high) / 2, z], [4.6, high - low, 4.6], SIMD3(hex: 0x9A5448))
  }

  private func tanks(_ x: Double, _ z: Double, top: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let low = site.floor(x, z) - 1
    for (dz, less) in [(-3.1, 0.0), (3.1, 2.4)] {
      let high = top - low - less
      site.put(Scenery.post.mesh, [x, low + high / 2, z + dz], [6, high, 6], SIMD3(hex: 0x7A7280))
      for share in [0.55, 0.8, 0.99] { site.put(Scenery.post.mesh, [x, low + high * share, z + dz], [6.3, 0.4, 6.3], Self.brick) }
      site.put(Scenery.crown.mesh, [x, low + high, z + dz], [6.2, 2, 6.2], SIMD3(hex: 0x6A6472))
    }
  }
}
