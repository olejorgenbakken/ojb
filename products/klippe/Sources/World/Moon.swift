import Driving
import Foundation
import Shapes
import Sky

/// A road over grey dust and craters, on rock and on what was left there. The sky is black, and the Earth is in it.
struct Moon: Setting {
  let depth = 9.5
  let reach = 240.0
  let isWater = false
  /// There is no air.
  let haze: Float = 0
  /// The sun is always as low, behind the car, and what it does not reach is nearly black.
  let hour: (altitude: Double, azimuth: Double)? = (13, 38)
  let light: Light? = {
    var light = Light(altitude: -16)
    (light.zenith, light.horizon) = (SIMD3(0.004, 0.004, 0.01), SIMD3(0.006, 0.006, 0.014))
    (light.ambient, light.sun) = ([0.4, 0.4, 0.47], [0.78, 0.74, 0.68])
    return light
  }()
  let carried = Carried(size: [0.3, 0.05, 0.1], colour: SIMD3(hex: 0x9A98A0), high: 3, tumbles: false)

  private static let white = SIMD3<Float>(hex: 0xA8A6AE)
  private static let foil = SIMD3<Float>(hex: 0x9A5A34)
  private static let panel = SIMD3<Float>(hex: 0x2C4470)

  func carry(_ platform: Platform, on site: inout Site) {
    var random = site.random(platform.box.start, 38)
    if Double.random(in: 0...1, using: &random) < 0.45, platform.index > 0, !platform.isAside {
      landers(under: platform, &site)
    } else {
      rock(under: platform, &site, &random)
    }
  }

  private func rock(under platform: Platform, _ site: inout Site, _ random: inout SeededRandom) {
    let (middles, length) = platform.pieces(about: 7)
    for z in middles {
      let bottom = site.floor(platform.box.centre.x, z) - 2
      var (top, step) = (platform.under, 0.0)
      while top > bottom {
        let low = step >= 2 ? min(bottom, top - 6) : top - 3.4
        let out = platform.isAside ? -0.2 : -0.3 + step * 1.1 + .random(in: 0...0.6, using: &random)
        let (from, to) = (max(platform.box.start + 0.1, z - length / 2 - 0.4), min(platform.box.end - 0.1, z + length / 2 + 0.4))
        site.add(
          [platform.left - out, low, from], [platform.right + out, top, to], site.palette.strata[Int(step) % 3] * Float.random(in: 0.92...1.06, using: &random),
          mesh: Blocks.stone)
        top = low
        step += 1
      }
    }
  }

  /// What stands under the road came down on its own legs.
  private func landers(under platform: Platform, _ site: inout Site) {
    let (box, under) = (platform.box, platform.under), post = Scenery.post.mesh
    let (middles, length) = platform.pieces(about: 6)
    for z in middles { site.add([platform.left + 0.4, under - 0.5, z - length / 2 + 0.004], [platform.right - 0.4, under, z + length / 2 - 0.004], Palette.metal) }
    for z in platform.posts(about: 14, in: 4) {
      let (x, low, wide) = (box.centre.x, site.floor(box.centre.x, z), platform.wide)
      let belly = low + 2.4
      site.add([x - wide * 0.42, belly, z - wide * 0.42], [x + wide * 0.42, under - 1.6, z + wide * 0.42], Self.foil, mesh: post)
      site.add([x - wide * 0.3, under - 1.6, z - wide * 0.3], [x + wide * 0.3, under - 0.5, z + wide * 0.3], Self.white, mesh: post)
      site.add([x - 0.9, low - 1, z - 0.9], [x + 0.9, belly, z + 0.9], Palette.tyre, mesh: post)
      for side in [-1.0, 1] { for along in [-1.0, 1] {
        let foot = SIMD3(x + side * (wide / 2 + 1.6), low + 0.2, z + along * (wide / 2 + 0.6))
        site.rod([x + side * wide * 0.36, under - 2, z + along * wide * 0.3], foot, 0.32, Self.white)
        site.rod([x + side * wide * 0.3, belly + 0.5, z + along * wide * 0.25], foot + [0, 0.5, 0], 0.2, Self.white)
        site.put(post, foot, [1.8, 0.3, 1.8], Self.white)
      } }
    }
  }

  func surround(_ site: inout Site) {
    for z in site.places(every: 24) {
      var random = site.random(z, 39)
      for side in [-1.0, 1] {
        for (step, (near, wide)) in [(17.0, 13.0), (42, 30), (80, 44)].enumerated() {
          let x = side * (near + .random(in: 0...12, using: &random)), size = wide * .random(in: 0.7...1.25, using: &random)
          let along = z + .random(in: -8...8, using: &random)
          guard step < 2 || Int(z / 24).isMultiple(of: 3), !site.isPastChoice(along, from: z), site.isEmpty(x, along, size * 0.52) else { continue }
          let high = size * 0.15 + 0.8
          site.put(
            Scenery.crater.mesh, [x, site.floor(x, along) + high * 0.36, along], [size, high, size],
            site.palette.cap * Float.random(in: 0.86...1.05, using: &random), turn: .random(in: 0...6, using: &random))
        }
        // Round hills far away, and stones.
        let (far, high) = (side * .random(in: 84...104, using: &random), Double.random(in: 14...24, using: &random))
        if Int(z / 24).isMultiple(of: 2), site.isEmpty(far, z, high * 1.3) {
          site.put(
            Scenery.crown.mesh, [far, site.floor(far, z) + high * 0.1, z], [high * 2.6, high * 2, high * 2.4],
            site.palette.strata[1] * Float.random(in: 0.9...1.1, using: &random), turn: .random(in: 0...6, using: &random))
        }
        for _ in 0..<3 {
          let (x, along, wide) = (
            side * Double.random(in: 9...40, using: &random), z + .random(in: 0...24, using: &random), Double.random(in: 0.8...3.2, using: &random)
          )
          guard !site.isPastChoice(along, from: z), site.isEmpty(x, along, wide) else { continue }
          site.put(
            Scenery.bush.mesh, [x, site.floor(x, along) + wide * 0.2, along], [wide, wide * 0.8, wide], site.palette.strata[0] * 0.9,
            turn: .random(in: 0...6, using: &random))
        }
      }
    }
    for z in site.places(from: 70, every: 120) {
      if let x = [15.0, -15, 22, -22].first(where: { site.isEmpty($0, z, 7) }) { rover(x, z, &site) }
      if let x = [-26.0, 26, 34, -34].first(where: { site.isEmpty($0, z + 55, 9) }) { dish(x, z + 55, &site) }
    }
  }

  /// It was left with its panels towards the sun, and its tracks behind it.
  private func rover(_ x: Double, _ z: Double, _ site: inout Site) {
    let (low, post) = (site.floor(x, z), Scenery.post.mesh)
    for wheel in [-1.7, 1.7] {
      for along in [-2.2, 0, 2.2] { site.put(post, [x + wheel, low + 0.8, z + along], [1.6, 0.6, 1.6], Palette.tyre, roll: .pi / 2) }
      for step in 0..<9 { site.put(0, [x + wheel, low + 0.12, z - 4 - Double(step) * 1.5], [0.7, 0.1, 0.7], site.palette.strata[2], casts: false) }
    }
    site.put(0, [x, low + 1.9, z], [2.6, 0.9, 4.6], Self.white)
    site.put(0, [x, low + 3, z - 0.4], [4.8, 0.16, 4], Self.panel, pitch: -0.25)
    site.put(0, [x + 0.8, low + 3.6, z + 1.9], [0.2, 3, 0.2], Self.white)
    site.put(0, [x + 0.8, low + 5.1, z + 1.8], [0.8, 0.5, 0.6], Palette.tyre)
  }

  private func dish(_ x: Double, _ z: Double, _ site: inout Site) {
    let low = site.floor(x, z)
    for side in 0..<3 {
      let angle = Double(side) * 2 / 3 * .pi
      site.rod([x + cos(angle) * 3.4, low, z + sin(angle) * 3.4], [x, low + 7, z], 0.35, Self.white)
    }
    // Hollow, and towards the Earth.
    site.put(Scenery.crater.mesh, [x, low + 9, z], [10, 3, 10], Self.white, pitch: -0.9)
    site.put(Scenery.bush.mesh, [x, low + 12, z - 0.5], [0.8, 0.8, 0.8], Palette.lamp, glow: 1)
  }

  /// The Earth, with the side towards the sun lit.
  func afar(_ camera: Camera) -> [(mesh: Int, block: Instance)] {
    let away: Float = 212
    // Always the same way, however the car turns, but never out of the picture.
    let ahead = (camera.forward * [1, 0, 1]).normalized
    let side = SIMD3<Float>(ahead.z, 0, -ahead.x)
    let middle = camera.eye + (ahead + side * 0.035 + [0, 0.165, 0]).normalized * away
    /// A lump that comes up through the ball, so that its edge follows it.
    func at(_ right: Float, _ up: Float, _ wide: Float, _ colour: SIMD3<Float>, _ size: SIMD3<Float> = .one, _ mesh: Scenery = .puff) -> (mesh: Int, block: Instance) {
      let near = max(0, 1 - right * right - up * up).squareRoot()
      let place = Transform(SIMD4(side, 0), [0, 1, 0, 0], SIMD4(ahead, 0), SIMD4(middle + (side * right + [0, up, 0] - ahead * near) * (1 - wide) * self.earth / 2, 1))
      return (mesh.mesh, Instance(place * Transform(scale: size * (wide + 0.13) * self.earth), grey: 1, glow: 0.3, colour: colour, castsShadow: false))
    }
    let (sea, land, cloud): (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>) = (SIMD3(hex: 0x2F6EB0), SIMD3(hex: 0x4E8A50), SIMD3(hex: 0xC4D2DC))
    return [
      at(0, 0, 0.87, sea, .one, .ball), at(-0.45, 0.5, 0.6, land), at(-0.62, 0.22, 0.45, land), at(-0.25, 0.68, 0.45, land), at(-0.3, -0.05, 0.3, land),
      at(-0.22, -0.34, 0.5, land), at(-0.14, -0.6, 0.35, land), at(0.45, 0.42, 0.5, land), at(0.7, 0.3, 0.55, land), at(0.52, 0.02, 0.4, land),
      at(0.62, -0.5, 0.4, land), at(0, 0.98, 0.5, cloud), at(0, -0.98, 0.5, cloud), at(0.3, 0.14, 0.4, cloud, [1.3, 0.3, 1.04]),
      at(-0.36, -0.3, 0.42, cloud, [1.1, 0.24, 1.04]), at(0.2, -0.62, 0.36, cloud, [1.2, 0.26, 1.04]),
    ]
  }
  private let earth: Float = 32
}
