import Driving
import Shapes

/// The rock that a tunnel goes through. Inside it is the same whichever place is outside, so that nothing is seen to change there.
enum Mountain {
  static let road = SIMD3<Float>(hex: 0xC9BFB4)
  static let line = SIMD3<Float>(hex: 0x8A7C74)
  private static let wall = SIMD3<Float>(hex: 0x6E6468)
  /// From the floor to the roof, and from the road out into the rock.
  static let high = 7.6
  private static let thick = 0.6
  private static let out = 7.0
  /// Metres between two lamps.
  private static let lamps = 12.0

  static func build(_ tunnel: Tunnel, on site: inout Site) {
    let platform = site.track.platforms[tunnel.platform]
    let (x, half, floor) = (platform.centre.x, platform.size.x / 2, platform.top)
    let (from, to) = (tunnel.range.lowerBound, tunnel.range.upperBound)
    // In short pieces, as the road is where it turns. Each goes into the next.
    let count = Int(((to - from) / 3).rounded(.up))
    let length = (to - from) / Double(count)
    for piece in 0..<count {
      let z = from + (Double(piece) + 0.5) * length
      for side in [-1.0, 1] {
        site.put(0, [x + side * (half + thick / 2), floor + high / 2 - 0.5, z], [thick, high + 1, length + 0.5], wall)
        site.put(0, [x + side * (half - 0.05), floor + 0.35, z], [0.12, 0.7, length + 0.5], wall * 0.7, casts: false)
      }
      site.put(0, [x, floor + high + thick / 2, z], [2 * half + 2 * thick, thick, length + 0.5], wall * 0.85)
    }
    for z in stride(from: from + 6, to: to, by: lamps) {
      for side in [-1.0, 1] {
        site.put(0, [x + side * (half - 0.08), floor + 4.6, z], [0.16, 0.35, 1.6], Palette.light, glow: 1, casts: false)
      }
    }
    // The mountain itself, as layered as the rock beside the road, and the highest over the middle.
    var random = site.random(from, 31)
    let bands = site.bands(&random, 2...4, out: -0.3...0.3)
    let steps = 6
    let step = (to - from) / Double(steps)
    for index in 0..<steps {
      let z = from + Double(index) * step
      let up = floor + high + 3 + 2.5 * Double(min(index, steps - 1 - index))
      for side in [-1.0, 1] {
        let (near, far) = (x + side * (half + thick), x + side * (half + thick + out))
        site.stack(
          min(near, far)...max(near, far), z...(z + step), top: up - .random(in: 0...1.5, using: &random), bands, mesh: Blocks.stone, uneven: 0.2,
          ends: false, &random)
      }
      site.put(
        Blocks.stone, [x, (floor + high + thick + up) / 2, z + step / 2], [2 * (half + thick) + 1.5, up - floor - high - thick, step + 0.4],
        site.palette.strata[index % 4])
    }
    // Hewn stone around both mouths.
    for z in [from, to] {
      for side in [-1.0, 1] {
        site.put(0, [x + side * (half + 0.55), floor + high / 2 - 0.5, z], [1.1, high + 1, 1], Palette.stone)
      }
      site.put(0, [x, floor + high + 0.5, z], [2 * half + 2.8, 1.2, 1.2], Palette.stone)
    }
  }
}
