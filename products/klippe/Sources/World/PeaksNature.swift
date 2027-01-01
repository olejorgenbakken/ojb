import Driving
import Foundation

/// A SKETCH for #555. High and sharp where ice has carved it, and where it is still cold enough the ice lies in the valley. Old
/// mountains are worn round. Where the rock is hard and split from top to bottom, it stands as towers over what has fallen from it.
extension Peaks {
  static let kinds = ["spires", "glacier", "fells", "towers"]

  /// Sharp ridges on both sides of a river of ice, with stripes of the stones that it carries.
  func glacier(_ site: inout Site) {
    for z in site.places(every: 62) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 301 : 302)
        for (step, near) in [72.0, 128, 190].enumerated() {
          let up = [46.0, 84, 124][step] * .random(in: 0.78...1.12, using: &random), wide = up * .random(in: 1.5...1.8, using: &random)
          let (x, along) = (side * (near + .random(in: 0...8, using: &random)), z + Double(step) * 21 + .random(in: -6...6, using: &random))
          let turn = Double.random(in: -0.35...0.35, using: &random) + (Bool.random(using: &random) ? .pi : 0), shade = Float.random(in: 0.92...1.05, using: &random)
          guard site.isEmpty(x, along, wide * 0.5 + 4) else { continue }
          let (at, size) = (SIMD3(x, site.floor(x, along) - 2 + up / 2, along), SIMD3(wide, up, 96))
          site.put(Wild.ridge.mesh, at, size, site.palette.strata[3] * 0.84 * shade, turn: turn)
          site.put(Wild.ridgeSnow.mesh, at, size, site.palette.cap, turn: turn)
        }
      }
    }
    // Ice, paler than the ground at its sides.
    for z in site.places(every: 24) where site.isFree(0, z, 30) {
      site.put(0, [1, site.floor(0, z) + 0.05, z], [82, 0.24, 24.6], Self.ice, casts: false)
    }
    // Stones from both sides, in lines that follow the ice. Heaps that are not alike, with gaps, and more of them at the sides.
    for z in site.places(every: 7) {
      var random = site.wild(z, 303)
      for (line, count, spread, large) in [(-38.0, 3, 5.0, 4.4), (-14, 1, 1.5, 2.4), (20, 2, 1.8, 2.6), (41, 3, 5.5, 4.8)] {
        for _ in 0..<count {
          let x = line + 4 * sin(z / 60 + line) + .random(in: -spread...spread, using: &random), along = z + .random(in: -3.5...3.5, using: &random)
          let size = large * .random(in: 0.5...1.25, using: &random), shade = Float.random(in: 0.72...0.95, using: &random)
          guard site.isFree(x, along, 20) else { continue }
          site.put(Wild.boulder.mesh, [x, site.floor(x, along) + size * 0.12, along], [size * 1.5, size * 0.6, size * 2], site.palette.strata[2] * shade, turn: size * 0.3, casts: false)
        }
      }
    }
    for z in site.places(every: 52) {
      var random = site.wild(z, 304)
      for x in [-26.0, 3, 30] {
        let wide = Double.random(in: 22...30, using: &random), turn = Double.random(in: -0.2...0.2, using: &random), at = z + .random(in: -12...12, using: &random)
        guard site.isFree(x, at, 24) else { continue }
        site.put(Wild.crevasses.mesh, [x, site.floor(x, at) + 0.25, at], [wide, 1, 34], SIMD3(hex: 0x3E6480), turn: turn, casts: false)
      }
    }
  }

  private static let ice = SIMD3<Float>(hex: 0x86A2B6)

  /// Round and wide, with what is left of the snow and small lakes between them.
  func fells(_ site: inout Site) {
    for z in site.places(every: 48) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 311 : 312)
        for (step, near) in [48.0, 104, 176].enumerated() {
          let up = [22.0, 42, 70][step] * .random(in: 0.75...1.2, using: &random), wide = up * .random(in: 3.2...4, using: &random)
          let (x, along) = (side * (near + .random(in: 0...12, using: &random)), z + .random(in: -10...10, using: &random))
          let (turn, shade) = (Double.random(in: 0...6, using: &random), Float.random(in: 0.92...1.05, using: &random))
          guard site.isEmpty(x, along, wide * 0.44) else { continue }
          let (at, size) = (SIMD3(x, site.floor(x, along) - 1 + up / 2, along), SIMD3(wide, up, wide * 1.1))
          site.put(Wild.hill.mesh, at, size, Self.heath[step] * shade, turn: turn)
          if step > 0 { site.put(Wild.hillSnow.mesh, at, size, site.palette.cap, turn: turn, casts: false) }
          // A lower one that goes into it, so that no hill is a round heap by itself.
          let low = SIMD3(x + side * wide * 0.1, at.y - up * 0.14, along + wide * 0.44)
          if site.isEmpty(low.x, low.z, wide * 0.36) { site.put(Wild.hill.mesh, low, size * [0.8, 0.72, 0.9], Self.heath[step] * shade * 0.95, turn: turn + 2) }
        }
        // A lake in the hollow under it, and the stones that the ice left.
        let (x, along, wide) = (side * .random(in: 12...26, using: &random), z + .random(in: 14...32, using: &random), Double.random(in: 18...30, using: &random))
        if site.isFree(x, along, 24) {
          site.put(Wild.pan.mesh, [x, site.floor(x, along) + 0.3, along], [wide, 1, wide * 1.5], SIMD3(hex: 0x2C4258), turn: wide, casts: false)
        }
        for _ in 0..<7 {
          let (x, along, size) = (side * .random(in: 9...48, using: &random), z + .random(in: 0...48, using: &random), Double.random(in: 1.4...5, using: &random))
          guard site.isEmpty(x, along, size) else { continue }
          site.put(Wild.boulder.mesh, [x, site.floor(x, along) + size * 0.25, along], [size * 1.3, size * 0.9, size], site.palette.strata[0], turn: size)
        }
      }
    }
  }
  /// Lichen and dry grass over stone, and bluer further up.
  private static let heath = [0x5F6A58, 0x5A6864, 0x566676].map { SIMD3<Float>(hex: $0) }

  /// Groups of towers, each on a slope of stones, with snow where they begin.
  func towers(_ site: inout Site) {
    for z in site.places(every: 46) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 321 : 322)
        for (step, near) in [44.0, 92, 152].enumerated() {
          let up = [46.0, 78, 112][step] * .random(in: 0.75...1.15, using: &random), wide = up * .random(in: 0.86...1.1, using: &random)
          let (x, along) = (side * (near + .random(in: 0...10, using: &random)), z + .random(in: -9...9, using: &random))
          let (turn, shade) = (Double.random(in: 0...6, using: &random), Float.random(in: 0.92...1.05, using: &random))
          let skips = Double.random(in: 0...1, using: &random)
          guard skips < [0.75, 0.85, 1][step], site.isEmpty(x, along, wide * 0.5 + 3) else { continue }
          let low = site.floor(x, along) - 3, foot = up * 0.62
          site.put(Wild.hill.mesh, [x, low + foot / 2, along], [wide * 1.75, foot, wide * 1.75], Self.limestone * 0.7 * shade, turn: turn)
          // Close together, as one wall that has split, the tallest in the middle. All begin well down in the stones.
          for (index, (away, high, thick)) in [(0.0, 0.8, 0.38), (0.22, 0.62, 0.32), (-0.21, 0.54, 0.34), (0.38, 0.36, 0.22)].enumerated() {
            let high = up * high * .random(in: 0.88...1.08, using: &random), thick = wide * thick * .random(in: 0.85...1.15, using: &random)
            let at = SIMD3(x + cos(turn) * away * wide, low + foot * 0.3 + high / 2, along + sin(turn) * away * wide)
            site.put(Wild.tower.mesh, at, [thick, high, thick * 1.25], Self.limestone * shade * [1, 0.93, 0.96, 0.9][index], turn: Double(index) * 2 + turn)
          }
        }
      }
    }
    clouds(&site)
  }
  private static let limestone = SIMD3<Float>(hex: 0x827E88)

  /// In the valley, far below the road.
  private func clouds(_ site: inout Site) {
    for z in site.places(every: 34) {
      var random = site.wild(z, 331)
      for _ in 0..<3 {
        let (x, along, wide) = (Double.random(in: -70...70, using: &random), z + .random(in: 0...30, using: &random), Double.random(in: 24...40, using: &random))
        site.put(Scenery.crown.mesh, [x, site.floor(x, along) + 1, along], [wide, 6, wide * 0.8], site.palette.ring, turn: wide, casts: false)
      }
    }
  }
}
