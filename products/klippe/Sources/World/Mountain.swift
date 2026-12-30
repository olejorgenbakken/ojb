import Driving
import Shapes

/// The rock that a tunnel goes through. Inside it is the same whichever place is outside, so that nothing is seen to change there.
enum Mountain {
  private static let road = SIMD3<Float>(hex: 0xC9BFB4)
  private static let line = SIMD3<Float>(hex: 0x8A7C74)
  private static let wall = SIMD3<Float>(hex: 0x8A7C80)
  /// From the floor to the roof, and from the road out into the rock.
  static let high = 7.6
  private static let thick = 0.6
  private static let out = 7.0
  /// Metres between two lamps.
  private static let lamps = 12.0

  /// Only the lamps give light in there, so that it looks the same whatever sky is outside. `at` is metres from the mouth.
  private static func lit(_ colour: SIMD3<Float>, at: Double) -> SIMD3<Float> {
    let away = abs((at - first).remainder(dividingBy: lamps))
    return colour * (Palette.light * 0.5 + 0.6) * Float(0.5 + 0.42 * max(0, 1 - away / 6))
  }
  private static let first = 6.0

  /// One piece of the road, or of the line along it.
  static func pave(_ low: SIMD3<Double>, _ high: SIMD3<Double>, isLine: Bool = false, in tunnel: Tunnel, on site: inout Site) {
    let at = (low.z + high.z) / 2 - tunnel.range.lowerBound
    site.put(0, (low + high) / 2, high - low, lit(isLine ? line : road, at: at), casts: false, isLit: true)
  }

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
        site.put(0, [x + side * (half + thick / 2), floor + high / 2 - 0.5, z], [thick, high + 1, length + 0.5], lit(wall, at: z - from), isLit: true)
        site.put(0, [x + side * (half - 0.05), floor + 0.35, z], [0.12, 0.7, length + 0.5], lit(wall * 0.7, at: z - from), casts: false, isLit: true)
      }
      site.put(0, [x, floor + high + thick / 2, z], [2 * half + 2 * thick, thick, length + 0.5], lit(wall, at: z - from), isLit: true)
    }
    for z in stride(from: from + first, to: to, by: lamps) {
      for side in [-1.0, 1] {
        site.put(0, [x + side * (half - 0.08), floor + 4.6, z], [0.16, 0.35, 1.6], Palette.light * 1.3, casts: false, isLit: true)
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
        site.put(0, [x + side * (half + 0.55), floor + high / 2 - 0.5, z], [1.1, high + 1, 1], Palette.stone, isSecret: z == from)
      }
      site.put(0, [x, floor + high + 0.5, z], [2 * half + 2.8, 1.2, 1.2], Palette.stone, isSecret: z == from)
    }
  }
}
