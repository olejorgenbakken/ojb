import Driving
import Foundation

/// A SKETCH for #555. Rivers that cut down through sandstone make all of these, often along the same river: a narrow cleft first, then
/// a wide canyon, and at last only what is left standing. Where the bottom is wide and wet, trees grow along the foot of the walls.
extension Canyon {
  static let kinds = ["terraces", "buttes", "narrows", "riverside"]

  /// Flat hills and towers in a canyon that has filled with water, each on the stones that fell from it.
  func buttes(_ site: inout Site) {
    for z in site.places(every: 34) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 101 : 102)
        for (step, near) in [34.0, 78, 138].enumerated() {
          let wide = [20.0, 34, 62][step] * .random(in: 0.75...1.3, using: &random), long = wide * .random(in: 0.8...1.7, using: &random)
          let x = side * (near + .random(in: 0...16, using: &random)), along = z + .random(in: -9...9, using: &random)
          let high = [19.0, 32, 44][step] * .random(in: 0.7...1.2, using: &random), turn = Double.random(in: 0...3, using: &random)
          let skips = Double.random(in: 0...1, using: &random)
          guard step < 2 || Int(z / 34).isMultiple(of: 2), skips < [0.72, 0.8, 0.95][step], site.isEmpty(x, along, max(wide, long) * 0.85) else { continue }
          butte(x, along, wide: wide, long: long, top: site.top(z) - 6 + high, turn: turn, &site, &random)
        }
      }
    }
  }

  private func butte(_ x: Double, _ z: Double, wide: Double, long: Double, top: Double, turn: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let (low, strata) = (site.floor(x, z) - 1.5, site.palette.strata), all = top - low
    let shade = Float.random(in: 0.92...1.05, using: &random), foot = all * .random(in: 0.34...0.46, using: &random)
    // What fell from it, and a ledge of harder rock halfway up that.
    site.put(Wild.talus.mesh, [x, low + foot / 2, z], [wide * 2, foot, long * 2], strata[1] * 0.86 * shade, turn: turn)
    site.put(Wild.cliff.mesh, [x, low + foot * 0.44, z], [wide * 1.52, foot * 0.16, long * 1.52], strata[2] * shade, turn: turn + 0.2)
    // Straight walls, with a thin soft layer in them.
    let mesh = Bool.random(using: &random) ? Wild.buttress.mesh : Wild.cliff.mesh
    let wall = all - foot
    site.put(mesh, [x, low + foot + wall * 0.3, z], [wide * 1.04, wall * 0.64, long * 1.04], strata[0] * 0.9 * shade, turn: turn)
    site.put(mesh, [x, low + foot + wall * 0.65, z], [wide * 1.1, wall * 0.07, long * 1.1], strata[2] * shade, turn: turn)
    site.put(mesh, [x, low + foot + wall * 0.8, z], [wide * 0.97, wall * 0.28, long * 0.97], site.palette.cap * shade, turn: turn)
    site.put(mesh, [x, low + all - wall * 0.03, z], [wide * 0.86, wall * 0.08, long * 0.86], strata[1] * shade, turn: turn)
  }

  /// A cleft with soft sides, close by below the road and further away above it.
  func narrows(_ site: inout Site) {
    let long = 24.0
    var layering = site.wild(0, 110)
    // How high each layer is, and how far from the road.
    var (layers, down): ([(top: Double, high: Double, near: Double, colour: SIMD3<Float>)], Double) = ([], 20)
    while down > -19 {
      let high = Double.random(in: 2...4.4, using: &layering)
      let wider = max(0, min(1, (down + 7) / 13))
      let near = 12.6 + 3.4 * wider * wider * (3 - 2 * wider) + 0.9 * sin(down / 3.1) + .random(in: -0.35...0.35, using: &layering)
      let isDark = Double.random(in: 0...1, using: &layering) < 0.16
      let colour = site.palette.strata[isDark ? 2 : layers.count % 2] * Float.random(in: 0.84...0.98, using: &layering)
      layers.append((down, high, near, colour))
      down -= high
    }
    for z in site.places(every: long) {
      let top = site.top(z)
      for side in [-1.0, 1] where site.isFree(side * 20, z, 28) {
        let below = site.track.below.filter { $0.start < z + 14 && $0.end > z - 14 }.map { side * $0.centre.x + $0.size.x / 2 }.max() ?? 0
        for (index, layer) in layers.enumerated() {
          let near = max(layer.near, below + 2), wide = 15.0
          // The waves go aslant through all of the layers.
          let along = (Double(index) * Wild.slant).truncatingRemainder(dividingBy: 1) * long
          let at = SIMD3(side * (near + wide / 2), top + layer.top - layer.high / 2, z - side * along)
          site.put(Wild.wave.mesh, at, [wide, layer.high + 0.02, long + 1.2], index == 0 ? site.palette.cap : layer.colour, turn: side < 0 ? 0 : .pi, casts: false)
        }
        // What is further away is flat land, seen only from a jump.
        site.put(0, [side * 62, top + layers[0].top - 22.1, z], [70, 44, long + 6], site.palette.cap * 0.94, casts: false)
      }
    }
  }

  /// A wide bottom with banks of sand, and trees in a row along them.
  func riverside(_ site: inout Site) {
    for z in site.places(every: 13) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 121 : 122)
        let near = 17 + 4 * sin(z / 31 + side), x = side * (near + 9), low = site.floor(x, z)
        guard site.isOwn(x, z), site.isEmpty(x, z, 12) else { continue }
        site.put(Blocks.stone, [x, low + 0.1, z], [22, 1.5, 15.5], site.palette.strata[0] * 0.72, turn: .random(in: -0.15...0.15, using: &random))
        site.put(Blocks.stone, [x + side * 4, low + 1.1, z], [16, 1.4, 14.5], site.palette.strata[1] * 0.8, turn: .random(in: -0.15...0.15, using: &random))
        for _ in 0..<Int.random(in: 0...3, using: &random) {
          let (out, along) = (Double.random(in: -5...6, using: &random), z + .random(in: -6...6, using: &random))
          tree(x + side * out, along, low: low + (out > -3 ? 1.7 : 0.8), high: .random(in: 6...13, using: &random), &site, &random)
        }
        for _ in 0..<2 {
          let (out, along) = (Double.random(in: -10...4, using: &random), z + .random(in: -6.5...6.5, using: &random)), high = Double.random(in: 1.2...2.6, using: &random)
          site.put(Scenery.bush.mesh, [x + side * out, low + 0.6 + high / 2, along], [high * 1.5, high, high * 1.5], Self.willow * Float.random(in: 0.8...1.05, using: &random))
        }
      }
    }
  }

  private static let willow = SIMD3<Float>(hex: 0x66704A)

  /// A cottonwood: a pale trunk that parts low, and a wide crown.
  private func tree(_ x: Double, _ z: Double, low: Double, high: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let leaves = [0x66743E, 0x5A6A3E, 0x7A7A40].map { SIMD3<Float>(hex: $0) }.randomElement(using: &random)! * Float.random(in: 0.88...1.04, using: &random)
    let lean = Double.random(in: -0.1...0.1, using: &random), turn = Double.random(in: 0...6, using: &random)
    site.put(Scenery.bole.mesh, [x, low + high * 0.25, z], [high * 0.09, high * 0.56, high * 0.09], SIMD3(hex: 0x7E6A5C), roll: lean)
    site.put(Scenery.beech.mesh, [x - lean * high * 0.3, low + high * 0.62, z], [high * 0.86, high * 0.76, high * 0.86], leaves, turn: turn)
  }
}
