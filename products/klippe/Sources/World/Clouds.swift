import Driving
import Foundation

/// A road through the sky, on clouds that are piled high, and between balloons and kites that hold it. There is no ground to be seen.
struct Clouds: Setting {
  let depth = 46.0
  let reach = 240.0
  let isWater = false
  /// The clouds far away go into the sky.
  let haze: Float = 0.2
  /// Wisps.
  let carried = Carried(size: [0.9, 0.06, 0.14], colour: SIMD3(hex: 0xE6D4E0), high: 9, tumbles: false)

  /// The two colours of each balloon and kite.
  private static let cloths: [(SIMD3<Float>, SIMD3<Float>)] = [
    (0xC8483E, 0xE0B48A), (0x2F7F8C, 0xD8C08E), (0xD08A2E, 0x8A3E5C), (0x4A5AA0, 0xD69A84),
  ].map { (SIMD3(hex: $0.0), SIMD3(hex: $0.1)) }
  private static let rope = SIMD3<Float>(hex: 0x6A5260)
  private static let basket = SIMD3<Float>(hex: 0x7A5038)

  func carry(_ platform: Platform, on site: inout Site) {
    var random = site.random(platform.box.start, 30)
    let kind = Double.random(in: 0...1, using: &random)
    let posts = platform.posts(about: 17, in: 4), out = platform.wide / 2 + 6
    let hasRoom = posts.allSatisfy { z in [-out, out].allSatisfy { site.isEmpty(platform.box.centre.x + $0, z, 4.5) } }
    // Another road beside it, lower down, must be open.
    let (box, under) = (platform.box, platform.under)
    let isTight = platform.isAside || site.track.below.contains { $0.start < box.end + 12 && $0.end > box.start - 12 }
    guard kind < 0.5, !isTight, platform.index > 0, hasRoom else { return cloud(under: platform, isTight: isTight, &site, &random) }
    // Boards under the road, and what lifts it on each side. A thin line goes down to where it was tied.
    let (middles, length) = platform.pieces(about: 6)
    for z in middles { site.add([platform.left + 0.5, under - 0.5, z - length / 2 + 0.004], [platform.right - 0.5, under, z + length / 2 - 0.004], site.palette.strata[1]) }
    let cloth = Self.cloths.randomElement(using: &random)!
    for z in posts {
      site.add([platform.left - 0.7, under - 0.8, z - 0.3], [platform.right + 0.7, under - 0.3, z + 0.3], Self.basket)
      for side in [-1.0, 1] {
        let (edge, x) = (box.centre.x + side * (platform.wide / 2 + 0.5), box.centre.x + side * out)
        site.pole((edge - 0.06)...(edge + 0.06), (z - 0.06)...(z + 0.06), top: under - 0.4, Self.rope)
        let up = platform.under + .random(in: 9...11, using: &random)
        if kind < 0.3 {
          balloon([x, up + 5, z], 9, cloth, &site)
          for along in [-1.0, 1] { site.rod([edge, under - 0.3, z + along * 0.2], [x - side * 0.6, up + 0.3, z + along * 0.6], 0.12, Self.rope) }
        } else {
          kite([x, up, z + 2], 8.5, cloth, lean: side * 0.12, &site)
          site.rod([edge, under - 0.3, z], [x, up + 0.5, z - 0.6], 0.12, Self.rope)
        }
      }
    }
  }

  /// Lumps on lumps, wider further down, until they are lost in the blue.
  private func cloud(under platform: Platform, isTight: Bool, _ site: inout Site, _ random: inout SeededRandom) {
    let (middles, length) = platform.pieces(about: 16)
    let wide = platform.wide
    for z in middles {
      let bottom = site.floor(platform.box.centre.x, z) - 3
      var (top, step) = (platform.under + 0.35, 0.0)
      while top > bottom {
        let high = 6 + step * 5
        let across = isTight ? wide * 0.98 : (wide + 5 + step * 3.5) * .random(in: 0.94...1.1, using: &random)
        let long = (length + 2 + step * 2.5) * (step == 0 ? 1 : 1.15)
        let x = platform.box.centre.x + (step == 0 || isTight ? 0 : .random(in: -1.6...1.6, using: &random))
        // Only the lower ones go a little into the gap ahead and behind.
        let past = isTight ? 0 : step * 1.2
        let (from, to) = (max(platform.box.start - past, z - long / 2), min(platform.box.end + past, z + long / 2))
        let colour = Self.shade(step / 2.5, site) * Float.random(in: 0.95...1.04, using: &random)
        site.add([x - across / 2, top - high, from], [x + across / 2, top, to], colour, mesh: (step < 2 ? Scenery.puff : .post).mesh, casts: false)
        top -= high * 0.55
        step += 1
      }
    }
  }

  /// Light above, and as the air far below.
  private static func shade(_ down: Double, _ site: Site) -> SIMD3<Float> {
    site.palette.cap + (site.palette.ground - site.palette.cap) * Float(max(0, min(1, down)))
  }

  func surround(_ site: inout Site) {
    for z in site.places(every: 34) {
      var random = site.random(z, 31)
      for side in [-1.0, 1] {
        // Those close by are low, and the ones far away go high up.
        for (step, (near, wide)) in [(20.0, 15.0), (44, 30), (84, 52)].enumerated() {
          let x = side * (near + .random(in: 0...14, using: &random)), along = z + .random(in: -10...10, using: &random)
          let up = site.top(z) + [-13.0, -10, -4][step] + .random(in: -5...[7.0, 16, 34][step], using: &random)
          let size = wide * .random(in: 0.8...1.25, using: &random)
          guard step < 2 || Int(z / 34).isMultiple(of: 2), site.isEmpty(x, along, size * 0.6) else { continue }
          heap([x, up, along], size, &site, &random)
        }
        // Thin ones high above.
        let (x, high) = (side * .random(in: 10...60, using: &random), site.top(z) + .random(in: 34...52, using: &random))
        site.put(Scenery.puff.mesh, [x, high, z], [17, 2.6, 8], site.palette.cap, casts: false)
        site.put(Scenery.puff.mesh, [x + side * 4, high + 1, z + 2], [8, 3, 6], site.palette.cap, casts: false)
      }
    }
    for z in site.places(from: 44, every: 62) {
      var random = site.random(z, 32)
      let x = (Bool.random(using: &random) ? 1.0 : -1) * .random(in: 16...30, using: &random)
      let up = site.top(z) + .random(in: 5...17, using: &random)
      guard site.isEmpty(x, z, 8) else { continue }
      let cloth = Self.cloths.randomElement(using: &random)!
      balloon([x, up, z], .random(in: 9...13, using: &random), cloth, hasBasket: true, &site)
    }
    for z in site.places(from: 150, every: 250) {
      if let x = [-34.0, 34, -48, 48].first(where: { site.isEmpty($0, z, 16) }) { airship([x, site.top(z) + 19, z], &site) }
    }
  }

  /// Flat below and round above, the highest near the middle. `at` is where it is flat.
  private func heap(_ at: SIMD3<Double>, _ wide: Double, _ site: inout Site, _ random: inout SeededRandom) {
    site.put(Scenery.puff.mesh, at + [0, wide * 0.05, 0], [wide * 1.15, wide * 0.2, wide * 0.7], site.palette.strata[3], casts: false)
    for (part, size) in [(-0.38, 0.32), (-0.14, 0.5), (0.15, 0.42), (0.4, 0.28)] {
      let one = wide * size * .random(in: 0.85...1.15, using: &random)
      let ahead = wide * .random(in: -0.1...0.1, using: &random)
      site.put(Scenery.puff.mesh, at + [part * wide, one * 0.36, ahead], [one * 1.15, one, one * 1.1], site.palette.cap, casts: false)
    }
  }

  /// `at` is the middle of the cloth.
  private func balloon(
    _ at: SIMD3<Double>, _ wide: Double, _ cloth: (SIMD3<Float>, SIMD3<Float>), hasBasket: Bool = false, _ site: inout Site
  ) {
    let life: Life? = hasBasket ? .floats(0, phase: at.z) : nil
    for index in 0..<8 {
      site.put(
        Scenery.gore.mesh, at, [wide, wide * 1.12, wide], index.isMultiple(of: 2) ? cloth.0 : cloth.1, turn: Double(index) * .pi / 4, life: life)
    }
    let low = at - [0, wide * 0.56, 0]
    // The flame in it is seen when it gets dark.
    site.put(Scenery.post.mesh, low + [0, 0.1, 0], [wide * 0.13, 0.5, wide * 0.13], Palette.light, glow: 0.9, life: life)
    guard hasBasket else { return }
    for x in [-0.6, 0.6] { for z in [-0.6, 0.6] { site.put(0, low + [x, -1, z], [0.08, 2, 0.08], Self.rope, life: life) } }
    site.put(0, low - [0, 2.6, 0], [1.6, 1.3, 1.6], Self.basket, life: life)
  }

  private func kite(_ at: SIMD3<Double>, _ high: Double, _ cloth: (SIMD3<Float>, SIMD3<Float>), lean: Double, _ site: inout Site) {
    site.put(Scenery.kite.mesh, at, [high * 0.95, high, high * 0.22], cloth.0, roll: lean, pitch: 0.2)
    site.put(Scenery.kite.mesh, at + [0, high * 0.05, -high * 0.06], [high * 0.5, high * 0.53, high * 0.13], cloth.1, roll: lean, pitch: 0.2)
    // The tail, with a bow on every second metre.
    for index in 0..<5 {
      let (down, aside) = (high * 0.5 + Double(index) * 1.3, 0.5 * (index.isMultiple(of: 2) ? 1.0 : -1))
      site.put(Scenery.kite.mesh, at + [aside, -down, 0.8], [1.3, 0.9, 0.3], index.isMultiple(of: 2) ? cloth.1 : cloth.0, roll: 1.2 * aside)
    }
  }

  private func airship(_ at: SIMD3<Double>, _ site: inout Site) {
    let (skin, band) = Self.cloths[0]
    let life = Life.floats(0, phase: at.z)
    // It lies along the road, and a little across it so that its length is seen.
    site.put(Scenery.ball.mesh, at, [11, 11, 36], skin, turn: 0.5, life: life)
    site.put(Scenery.ball.mesh, at, [11.5, 11.5, 14], band, turn: 0.5, life: life)
    let tail = at - [15 * sin(0.5), 0, 15 * cos(0.5)]
    for roll in [0, Double.pi / 2] { site.put(0, tail, [0.4, 11, 5], band, turn: 0.5, roll: roll, life: life) }
    site.put(0, at + [0, -6.4, 0], [2.4, 2, 9], Self.basket, turn: 0.5, life: life)
    for along in [-3.0, -1, 1, 3] {
      let at = at + [along * 0.48 + 1.1 * 0.88 * (at.x > 0 ? -1 : 1), -6.2, along * 0.88]
      site.put(Scenery.window.mesh, at, [0.5, 0.8, 1.1], Palette.light, turn: 0.5, glow: 0.8, life: life)
    }
  }
}
