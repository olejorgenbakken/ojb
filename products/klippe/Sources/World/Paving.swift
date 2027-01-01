import Driving

/// A SKETCH for #558: what the road is laid with in each place. Only its surface, its edges and the line in its middle. It is as
/// pale as before, since what lies on it is a little darker at most, and narrow where it is a colour. All of it is laid in short
/// pieces along the road, so that it follows a bend or a slope.
public enum Paving {
  /// What `Preview` asks for. Without it the road is as it is today.
  public nonisolated(unsafe) static var isAsked = false

  /// Where the line in the middle is, grass grows in the forest instead.
  static func hasLine(_ biome: Biome) -> Bool { !isAsked || biome != .forest }

  static func lay(_ road: Box, isIcy: Bool, on site: inout Site) {
    guard isAsked else { return }
    let (pale, strata, top, half) = (site.palette.road, site.palette.strata, road.top, road.size.x / 2)
    // In the tunnel the light comes from the lamps, and it is paved there by `Mountain`.
    let tunnel = site.track.tunnel?.range
    func isOpen(_ z: Double) -> Bool { tunnel?.contains(z) != true }
    // Ice lies on the left, and covers what is there.
    let left = isIcy ? -0.3 : -half

    /// Something flat, from `from` to `to` across, as metres from the middle.
    func flat(_ from: Double, _ to: Double, _ z: Double, _ long: Double, _ colour: SIMD3<Float>, up: Double = 0.015, mesh: Int = 0, turn: Double = 0) {
      guard to - from > 0.05 else { return }
      site.put(mesh, [road.centre.x + (from + to) / 2, top + up / 2, z], [to - from, mesh == 0 ? up : 1, long], colour, turn: turn, casts: false)
    }
    func each(_ step: Double, in end: Double = 0, _ lay: (Double, Double, inout SeededRandom) -> Void) {
      let count = max(1, Int(((road.size.z - 2 * end) / step).rounded())), long = (road.size.z - 2 * end) / Double(count)
      for index in 0..<count {
        let z = road.start + end + (Double(index) + 0.5) * long
        guard isOpen(z), z + long / 2 > site.from else { continue }
        var random = site.random(z, 701)
        lay(z, long, &random)
      }
    }
    /// An edge that is a little higher than the road.
    func edge(_ wide: Double, _ up: Double, _ step: Double, gap: Double = 0, _ colours: [SIMD3<Float>]) {
      each(step) { z, long, random in
        for side in [-1.0, 1] where side > 0 || !isIcy {
          let x = road.centre.x + side * (half - wide / 2)
          site.put(0, [x, top + up / 2 - 0.1, z], [wide, up + 0.2, long - gap], colours.randomElement(using: &random)! * Float.random(in: 0.92...1.04, using: &random), casts: false)
        }
      }
    }

    switch site.biome {
    case .canyon:
      // Large slabs of sandstone, cut by hand.
      each(3.2) { z, long, random in
        let split = Double.random(in: -0.45...0.45, using: &random) * half
        for (from, to) in [(left, max(left, split)), (max(left, split), half)] {
          let shade = [1, 0.95, 0.89].randomElement(using: &random)! as Float
          if shade < 1 { flat(from, to, z, long, pale * [1, 0.985, 0.95] * shade) }
        }
      }
      edge(0.42, 0.05, 1.6, gap: 0.08, [strata[0], site.palette.cap])
    case .desert:
      // Clay, hard from the sun, with two tracks in it and sand that has blown in from the sides.
      each(3) { z, long, random in
        for x in [-1.25, 1.25] where x > left { flat(x - 0.5, x + 0.5, z, long + 0.02, pale * 0.93) }
        for side in [-1.0, 1] where side > left / half && Double.random(in: 0...1, using: &random) < 0.42 {
          let wide = Double.random(in: 1...2.1, using: &random), x = side * (half - 0.3 - wide / 2)
          flat(x - wide / 2, x + wide / 2, z, .random(in: 2.4...5, using: &random), Palette.sand * 0.82, up: 0.036, mesh: Wild.pan.mesh, turn: wide)
        }
      }
      edge(0.34, 0.14, 6, gap: 0.1, [strata[3], strata[1]])
    case .forest:
      // Gravel, with grass where no wheel goes.
      each(2.5) { z, _, random in
        let grass = SIMD3<Float>(hex: 0x7E8450) * Float.random(in: 0.86...1.06, using: &random)
        if Double.random(in: 0...1, using: &random) < 0.8 {
          let wide = Double.random(in: 0.28...0.5, using: &random), x = Double.random(in: -0.1...0.1, using: &random)
          flat(x - wide / 2, x + wide / 2, z, .random(in: 1.4...2.4, using: &random), grass, up: 0.04, mesh: Wild.pan.mesh)
        }
        for side in [-1.0, 1] where side > left / half {
          let wide = Double.random(in: 0.5...1.1, using: &random), x = side * (half - wide / 2)
          flat(x - wide / 2, x + wide / 2, z, .random(in: 2.4...3.4, using: &random), grass * 0.94, up: 0.036, mesh: Wild.pan.mesh)
        }
        for x in [-1.25, 1.25] where x > left { flat(x - 0.45, x + 0.45, z, 2.52, pale * 0.95) }
      }
    case .peaks:
      // Concrete in large pieces, snow along the sides, and posts that show where the road is under it.
      each(6) { z, long, random in
        if Bool.random(using: &random) { flat(left, half, z, long, pale * [0.93, 0.95, 0.97]) }
        flat(left, half, z + long / 2 - 0.05, 0.1, strata[0] * 1.3, up: 0.02)
        for side in [-1.0, 1] where side > left / half {
          let wide = Double.random(in: 0.6...1.5, using: &random), x = side * (half - wide / 2)
          flat(x - wide / 2, x + wide / 2, z + .random(in: -2...2, using: &random), .random(in: 4...8, using: &random), SIMD3(hex: 0xB4C8DC), up: 0.036, mesh: Wild.pan.mesh)
        }
      }
      each(12, in: 3) { z, _, _ in
        for side in [-1.0, 1] {
          let x = road.centre.x + side * (half - 0.12)
          site.put(0, [x, top + 0.9, z], [0.12, 1.8, 0.12], strata[2] * 0.7)
          site.put(0, [x, top + 1.5, z], [0.15, 0.3, 0.15], Palette.evening)
        }
      }
    case .sea:
      // Planks that the salt has bleached, with a beam along each side and posts for a rope.
      each(0.95) { z, long, random in
        let shade = [1, 1, 0.95, 0.9].randomElement(using: &random)! as Float
        if shade < 1 { flat(left, half, z, long, pale * [1, 0.99, 0.97] * shade) }
      }
      edge(0.3, 0.16, 5, gap: 0.06, [strata[2], strata[1]])
      each(15, in: 2) { z, _, _ in
        for side in [-1.0, 1] {
          let x = road.centre.x + side * (half - 0.15)
          site.put(Scenery.post.mesh, [x, top + 0.34, z], [0.4, 0.5, 0.4], strata[2] * 0.9)
          site.put(Scenery.post.mesh, [x, top + 0.62, z], [0.54, 0.12, 0.54], strata[2] * 0.7)
        }
      }
    case .roofs:
      // Tiles as on a terrace, and a row of bricks around it.
      let count = max(2, Int((road.size.x / 2).rounded())), wide = road.size.x / Double(count)
      var row = 0
      each(wide) { z, long, random in
        row += 1
        for column in 0..<count where (row + column).isMultiple(of: 2) {
          let from = -half + Double(column) * wide
          flat(max(left, from), from + wide, z, long, pale * [1, 0.98, 0.96] * Float.random(in: 0.89...0.94, using: &random))
        }
      }
      edge(0.36, 0.06, 1.3, gap: 0.08, [strata[0], strata[2], strata[1]])
    default: break
    }
  }
}
