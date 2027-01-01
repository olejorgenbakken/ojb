import Driving
import Foundation
import Shapes
import Sky

/// A road on rusty scaffolding through a hollow in the rock. There is rock on all sides, and it is always dark.
struct Mine: Setting {
  let depth = 26.0
  let reach = 80.0
  let isWater = false
  let isClose = true
  /// The dark comes closer than haze does.
  let haze: Float = 0.8
  let sight: Float = 300
  let hour: (altitude: Double, azimuth: Double)? = (-16, 330)
  let light: Light? = {
    var light = Light(altitude: -16)
    (light.zenith, light.horizon) = (SIMD3(0.006, 0.004, 0.006), SIMD3(0.02, 0.013, 0.014))
    light.ambient = [0.68, 0.56, 0.48]
    return light
  }()
  let carried = Carried(size: [0.4, 0.05, 0.1], colour: SIMD3(hex: 0x8A7468), high: 5, tumbles: false)

  private static let steel = SIMD3<Float>(hex: 0x7C7480)
  private static let gems = [0x2FB6C4, 0x8E56D8, 0xC8468E].map { SIMD3<Float>(hex: $0) }
  private static let crystal = Scenery.crystal.mesh

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, left, right, under) = (platform.box, platform.left, platform.right, platform.under)
    let (rust, wood) = (site.palette.strata[0], site.palette.strata[1])
    // Sleepers that stick out, with a rail on each side of the road.
    // Also one on each frame, which holds it to the road.
    for z in platform.posts(about: 2.1, in: 0.5) + platform.posts(about: 7.5) { site.add([left - 0.95, under - 0.3, z - 0.28], [right + 0.95, under, z + 0.28], wood) }
    let (middles, length) = platform.pieces(about: 5)
    for z in middles { for x in [left - 0.6, right + 0.45] {
      site.add([x, under - 0.02, z - length / 2 + 0.004], [x + 0.15, under + 0.28, z + length / 2 - 0.004], Self.steel)
    } }
    let posts = platform.posts(about: 7.5)
    for (index, z) in posts.enumerated() {
      site.add([left - 0.3, under - 0.65, z - 0.2], [right + 0.3, under - 0.3, z + 0.2], rust)
      let low = site.floor(box.centre.x, z)
      for x in [left, right] { site.pole((x - 0.16)...(x + 0.16), (z - 0.16)...(z + 0.16), top: under - 0.4, rust) }
      for level in 0..<5 {
        let up = under - 0.5 - Double(level) * 4.2
        guard up - 4.2 > low - 2 else { break }
        site.put(0, [box.centre.x, up - 4.2, z], [platform.wide, 0.2, 0.2], rust * 0.85)
        let isUp = (index + level).isMultiple(of: 2)
        site.rod([left, up - (isUp ? 4.2 : 0), z], [right, up - (isUp ? 0 : 4.2), z], 0.16, rust * 0.75)
        // Along the sides, to the next.
        if index + 1 < posts.count, level < 2 {
          for x in [left, right] { site.rod([x, up - (isUp ? 4.2 : 0), z], [x, up - (isUp ? 0 : 4.2), posts[index + 1]], 0.14, rust * 0.75) }
        }
      }
    }
  }

  func surround(_ site: inout Site) {
    for z in site.places(every: 13) {
      var random = site.random(z, 34)
      let (top, palette) = (site.top(z), site.palette)
      for side in [-1.0, 1] where site.isFree(side * 24, z, 26) {
        // The wall, in large pieces that lean every way, and further in the higher they are.
        for step in 0..<5 {
          let up = top - 22 + Double(step) * 11
          let near = 17.5 - (step == 3 ? 2 : step == 4 ? 6 : 0) + .random(in: 0...4.5, using: &random)
          let colour = (step.isMultiple(of: 2) ? palette.cap : palette.strata[1]) * Float.random(in: 0.8...1.05, using: &random)
          site.put(
            Blocks.stone, [side * (near + 9), up, z], [18, 14, 17], colour, turn: .random(in: -0.25...0.25, using: &random),
            roll: side * .random(in: -0.1...0.22, using: &random), pitch: .random(in: -0.12...0.12, using: &random))
        }
      }
      // The roof, and what hangs from it.
      let middle = Double.random(in: -4...4, using: &random), high = top + .random(in: 23...27, using: &random)
      do {
        site.put(
          Blocks.stone, [middle, high + 4, z], [46, 9, 16], palette.strata[1] * Float.random(in: 0.85...1.05, using: &random),
          turn: .random(in: -0.2...0.2, using: &random), roll: .random(in: -0.1...0.1, using: &random), pitch: .random(in: -0.1...0.1, using: &random))
        for _ in 0..<3 {
          let (x, long) = (Double.random(in: -14...14, using: &random), Double.random(in: 4...9, using: &random))
          site.put(
            Scenery.mountain.mesh, [x, high + 1.5 - long / 2, z + .random(in: -5...5, using: &random)], [long * 0.55, long, long * 0.55],
            palette.cap * Float.random(in: 0.75...0.95, using: &random), turn: .random(in: 0...6, using: &random), roll: .pi)
        }
      }
    }
    for z in site.places(from: 10, every: 26) { frame(at: z, &site) }
    // Not near a choice, where the place beside the road is another one when a way is chosen.
    let ends = site.track.choices.map(\.end) + [site.from]
    for z in site.places(from: 26, every: 34) where !ends.contains(where: { abs($0 - z) < 48 }) {
      var random = site.random(z, 35)
      let side = Bool.random(using: &random) ? 1.0 : -1
      let (x, colour) = (side * 15.5, Self.gems.randomElement(using: &random)!)
      if site.isEmpty(x, z, 6) { gems(x, site.top(z) + .random(in: -7...3, using: &random), z, side, colour, &site, &random) }
      if site.isEmpty(-x, z + 12, 5) { siding(-x * 0.86, site.top(z) - 3.5, z + 12, colour, &site, &random) }
    }
  }

  /// Timber on both sides of the road and over it, with a lantern.
  private func frame(at z: Double, _ site: inout Site) {
    let near = site.track.platforms.filter { $0.start < z + 2 && $0.end > z - 2 }
    guard near.count == 1, let road = near.first, abs(road.centre.x) < 1.5, road.size.x < 11, site.isFree(0, z, 24),
      !site.track.below.contains(where: { $0.start < z + 2 && $0.end > z - 2 }), z < site.track.length - 12, z > 12,
      !site.track.choices.contains(where: { abs(site.track.platforms[$0.approach].end - z) < 30 })
    else { return }
    let (half, up, wood) = (road.size.x / 2 + 2.2, road.top + 10.5, site.palette.strata[3])
    for side in [-1.0, 1] {
      let x = road.centre.x + side * half
      site.pole((x - 0.4)...(x + 0.4), (z - 0.4)...(z + 0.4), top: up, wood)
      site.rod([x, up - 2.6, z], [x - side * 2.4, up + 0.1, z], 0.45, wood * 0.9)
      lantern([x - side * 1.1, up - 3.4, z - 0.5], &site)
      // What it lights.
      site.put(0, [x - side * 0.02, up - 3.6, z - 0.43], [0.6, 2.4, 0.1], Palette.light * 0.4, glow: 0.3, casts: false)
    }
    site.add([road.centre.x - half - 1, up, z - 0.45], [road.centre.x + half + 1, up + 0.9, z + 0.45], wood * 1.1)
  }

  private func lantern(_ at: SIMD3<Double>, _ site: inout Site) {
    let post = Scenery.post.mesh
    site.put(0, at + [0, 1.6, 0], [0.08, 1.8, 0.08], Palette.tyre)
    site.put(post, at + [0, 0.65, 0], [0.95, 0.25, 0.95], Self.steel * 0.6)
    site.put(post, at, [0.7, 1.05, 0.7], Palette.light, glow: 1)
    site.put(post, at - [0, 0.65, 0], [0.95, 0.25, 0.95], Self.steel * 0.6)
  }

  /// They grow out of the wall towards the road, the longest in the middle.
  private func gems(_ x: Double, _ up: Double, _ z: Double, _ side: Double, _ colour: SIMD3<Float>, _ site: inout Site, _ random: inout SeededRandom) {
    // The rock that they came out of.
    site.put(Blocks.stone, [x + side * 1.5, up - 2.5, z], [9, 7, 13], site.palette.cap * 0.95, roll: side * -0.25)
    for index in -3...3 {
      let long = (10 - abs(Double(index)) * 1.9) * .random(in: 0.8...1.1, using: &random)
      let (lean, ahead) = (side * (0.5 + Double(index % 2) * 0.35), Double(index) * 0.22)
      let at = SIMD3(x - side * long * 0.16, up + long * 0.32, z + Double(index) * 1.3)
      site.put(Self.crystal, at, [long * 0.32, long, long * 0.32], colour * Float.random(in: 0.75...1.1, using: &random), roll: lean, glow: 0.5, pitch: ahead)
    }
  }

  /// A cart that was left on a ledge in the wall, full of the same.
  private func siding(_ x: Double, _ up: Double, _ z: Double, _ colour: SIMD3<Float>, _ site: inout Site, _ random: inout SeededRandom) {
    let side = x < 0 ? -1.0 : 1
    site.put(Blocks.stone, [x + side * 3, up - 1.6, z], [12, 3, 17], site.palette.cap * 0.95)
    for rail in [-0.9, 0.9] { site.put(0, [x + rail, up + 0.2, z], [0.18, 0.25, 16], Self.steel) }
    for along in -4...4 { site.put(0, [x, up, z + Double(along) * 1.8], [3, 0.2, 0.5], site.palette.strata[1]) }
    for wheel in [-0.9, 0.9] { for along in [-1.1, 1.1] {
      site.put(Scenery.post.mesh, [x + wheel, up + 0.75, z + along], [0.9, 0.25, 0.9], Palette.tyre, roll: .pi / 2)
    } }
    // Wider at the top, as a hull without a point.
    site.put(0, [x, up + 1.5, z], [2.1, 0.9, 3.2], site.palette.strata[0] * 0.8)
    site.put(0, [x, up + 2.3, z], [2.6, 0.9, 3.7], site.palette.strata[0])
    for index in 0..<5 {
      let long = Double.random(in: 1.4...2.4, using: &random)
      site.put(
        Self.crystal, [x + Double(index % 3 - 1) * 0.7, up + 3, z + Double(index - 2) * 0.65], [long * 0.4, long, long * 0.4],
        colour * Float.random(in: 0.8...1.1, using: &random), roll: .random(in: -0.6...0.6, using: &random), glow: 0.5, pitch: .random(in: -0.5...0.5, using: &random))
    }
    lantern([x + side * 2, up + 3.6, z - 3.4], &site)
    site.put(0, [x + side * 2.6, up + 2.6, z - 3.4], [0.25, 5.4, 0.25], site.palette.strata[3])
    site.put(0, [x + side * 2.2, up + 5.2, z - 3.4], [1.2, 0.2, 0.2], site.palette.strata[3])
  }
}
