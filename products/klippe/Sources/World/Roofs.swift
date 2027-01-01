import Driving

/// A road from one roof to the next, over a town with windows that are lit when it gets dark.
struct Roofs: Setting {
  let depth = 20.0
  let reach = 120.0
  let isWater = false
  let isClose = true
  /// Leaves.
  let carried = Carried(size: [0.22, 0.05, 0.16], colour: SIMD3(hex: 0xE0A050), high: 9, tumbles: true)

  static let walls: [SIMD3<Float>] = [0xB87C62, 0xA86454, 0x8E7484, 0x9A5862, 0xB08A6C, 0x726C8A].map { SIMD3(hex: $0) }
  static let brick = SIMD3<Float>(hex: 0x7C4A50)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, left, right, under) = (platform.box, platform.left, platform.right, platform.under)
    var random = site.random(box.start, 28)
    let (middles, length) = platform.pieces(about: 13)
    for (index, z) in middles.enumerated() {
      let long = length / 2 - (middles.count > 1 ? 0.25 : 0.1)
      let wall = Self.walls.randomElement(using: &random)!
      let low = site.floor(box.centre.x, z) - 1
      site.add([left - 0.3, low, z - long], [right + 0.3, under - 0.5, z + long], wall)
      // The edge of the roof, all the way to the next one so that nothing hangs.
      site.add(
        [left - 0.55, under - 0.5, max(box.start, z - length / 2) + 0.05], [right + 0.55, under, min(box.end, z + length / 2) - 0.05],
        site.palette.strata[index % 4])
      windows(box.centre.x, z, wide: platform.wide + 0.6, long: long * 2, top: under - 0.5, &site, &random)
    }
  }

  func surround(_ site: inout Site) {
    let kind = Self.kinds[Nature.of(site.track, among: Self.kinds.count)]
    for z in site.places(every: 13) {
      var random = site.random(z, 29)
      let top = site.top(z)
      for side in [-1.0, 1] {
        for (step, near) in [12.5, 24, 37, 53].enumerated() {
          let x = side * (near + .random(in: 0...2, using: &random))
          let wide = Double.random(in: 7.5...10, using: &random)
          let up = top - 7 + Double(step) * 2.6 + .random(in: -3.5...3, using: &random)
          // Another way can swing out from its middle.
          guard site.isEmpty(x, z, 7), site.isFree(x, z, 17) else { continue }
          if other(kind, x, z, step: step, wide: wide, top: up, &site) { continue }
          house(x, z, wide: wide, top: up, isNear: step < 2, &site, &random)
        }
      }
    }
    for z in site.places(from: 165, every: 210) {
      if let x = [28.0, -28, 40, -40].first(where: { site.isEmpty($0, z, 12) }) { church(x, z, &site) }
    }
  }

  private func house(
    _ x: Double, _ z: Double, wide: Double, top: Double, isNear: Bool, _ site: inout Site, _ random: inout SeededRandom
  ) {
    let (low, long) = (site.floor(x, z) - 1, 11.6)
    let wall = Self.walls.randomElement(using: &random)! * Float.random(in: 0.9...1.02, using: &random)
    let high = wide * .random(in: 0.4...0.62, using: &random)
    let roof = site.palette.strata.randomElement(using: &random)!
    let side = Bool.random(using: &random) ? 1.0 : -1
    site.put(0, [x, (low + top) / 2, z], [wide, top - low, long], wall)
    site.put(Scenery.gable.mesh, [x, top + high / 2, z], [wide + 0.9, high, long + 0.7], roof)
    if isNear || side > 0 { site.put(0, [x + wide * side * 0.25, top + high * 0.75, z + long * 0.2], [0.9, high * 0.9 + 1, 0.9], Self.brick) }
    if isNear { windows(x, z, wide: wide, long: long, top: top, &site, &random) }
  }

  /// On the end that is seen, and on the side towards the road. Two of five have somebody at home.
  func windows(
    _ x: Double, _ z: Double, wide: Double, long: Double, top: Double, _ site: inout Site, _ random: inout SeededRandom
  ) {
    for floor in 0..<2 {
      let up = top - 2 - Double(floor) * 3.2
      for along in [-0.28, 0.28] {
        let isLit = Double.random(in: 0...1, using: &random) < 0.4
        let (colour, glow) = isLit ? (Palette.light, Blocks.windowLight) : (Blocks.darkWindow, 0)
        // The same room on both sides of a corner.
        let key = [x + along * wide, up, z].reduce(7) { $0 &* 31 &+ Int(($1 * 8).rounded()) }
        site.put(Scenery.window.mesh, [x + along * wide, up, z - long / 2], [wide * 0.17, 1.5, 0.12], colour, glow: glow, casts: false, life: .window(key))
        guard abs(x) > 10 else { continue }
        let side = x < 0 ? 1.0 : -1
        site.put(Scenery.window.mesh, [x + side * wide / 2, up, z + along * long], [0.12, 1.5, long * 0.14], colour, glow: glow, casts: false, life: .window(key))
      }
    }
  }

  private func church(_ x: Double, _ z: Double, _ site: inout Site) {
    let low = site.floor(x, z)
    site.put(0, [x, low + 21, z], [8, 44, 8], SIMD3(hex: 0x9A646E))
    site.put(0, [x, low + 43.4, z], [9.2, 1.2, 9.2], Self.brick)
    site.put(Scenery.mountain.mesh, [x, low + 51.5, z], [11, 15, 11], site.palette.strata[1])
    // A clock, lit as the windows are. Its hands show the hour.
    site.put(0, [x, low + 37, z - 4.05], [4.4, 4.4, 0.2], Self.brick)
    site.put(0, [x, low + 37, z - 4.15], [3.8, 3.8, 0.2], SIMD3(hex: 0xC4B09C), glow: 0.35)
    site.put(0, [x, low + 37, z - 4.3], [0.24, 1.7, 0.1], Palette.tyre, life: .hand(hours: 1))
    site.put(0, [x, low + 37, z - 4.3], [0.38, 1.2, 0.1], Palette.tyre, life: .hand(hours: 12))
  }
}
