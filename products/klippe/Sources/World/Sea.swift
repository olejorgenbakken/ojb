import Driving
import Foundation

/// A road on piles over open sea. Some of it lies on boats at anchor, and they are as still as the rest,
/// since the car drives on them. Only the buoys go up and down.
struct Sea: Setting {
  let depth = Track.sea
  let reach = 240.0
  let sight: Float = 345
  let isWater = true
  /// Spray.
  let carried = Carried(size: [0.4, 0.05, 0.05], colour: SIMD3(hex: 0xCFE2EA), high: 6, tumbles: false)

  private static let paints: [SIMD3<Float>] = [0xA8464A, 0x3E6C94, 0xA8703C, 0x3F7A6C].map { SIMD3(hex: $0) }
  private static let green = SIMD3<Float>(hex: 0x3F6E70)
  private static let rope = SIMD3<Float>(hex: 0xB5A596)
  private static let deck = SIMD3<Float>(hex: 0x8A5C48)
  private static let red = SIMD3<Float>(hex: 0xA8464A)

  private static let skin = SIMD3<Float>(hex: 0x33475C)

  func carry(_ platform: Platform, on site: inout Site) {
    var random = site.random(platform.box.start, 26)
    let isBoat = Double.random(in: 0...1, using: &random) < 0.3 && platform.index > 0
    if isBoat { boats(under: platform, &site, &random) } else { piles(under: platform, &site) }
  }

  private func piles(under platform: Platform, _ site: inout Site) {
    let (box, left, right, under, wood) = (platform.box, platform.left, platform.right, platform.under, site.palette.strata)
    for (index, z) in platform.posts(about: 7).enumerated() {
      site.add([left - 0.3, under - 0.45, z - 0.3], [right + 0.3, under, z + 0.3], wood[2])
      for x in [left + 0.3, right - 0.3] {
        site.pole((x - 0.38)...(x + 0.38), (z - 0.38)...(z + 0.38), top: under - 0.45, wood[2], mesh: Scenery.post.mesh)
        // Weed, where the water comes up.
        site.put(Scenery.post.mesh, [x, site.floor(x, z) + 0.4, z], [0.86, 1.2, 0.86], SIMD3(hex: 0x5E7A46))
      }
      let across = platform.wide - 0.6
      let turn = atan2(3, across) * (index.isMultiple(of: 2) ? 1 : -1)
      site.put(0, [box.centre.x, under - 2.6, z], [hypot(across, 3), 0.28, 0.2], wood[1], roll: turn)
    }
    for z in [box.start + 1, box.end - 1] { site.ring(left, z, 1.5) }
  }

  private func boats(under platform: Platform, _ site: inout Site, _ random: inout SeededRandom) {
    let (box, left, right, wood) = (platform.box, platform.left, platform.right, site.palette.strata)
    let (middles, length) = platform.pieces(about: 16)
    for z in middles {
      let (water, long) = (site.floor(box.centre.x, z), length / 2 - 0.25)
      let paint = Self.paints.randomElement(using: &random)!
      let hull = Scenery.hull.mesh
      site.add([left - 1.9, water - 1.2, z - long], [right + 1.9, water + 2.6, z + long], paint * 0.8, mesh: hull)
      site.add([left - 2.1, water + 2.1, z - long - 0.1], [right + 2.1, water + 2.7, z + long + 0.1], paint, mesh: hull)
      site.add([left - 1.5, water + 2.3, z - long + 0.5], [right + 1.5, water + 2.75, z + long - 0.6], Self.deck, mesh: hull)
      // As many beams as it takes to see that they hold the road.
      for along in [-0.36, -0.12, 0.12, 0.33] {
        let at = z + along * length
        site.add([left + 0.3, water + 2.4, at - 0.5], [right - 0.3, platform.under, at + 0.5], wood[2])
      }
      // What a driver sees of it first: the stern, with tyres and the rope of the anchor.
      for side in [-1.0, 1] {
        let (x, stern) = (box.centre.x + side * (platform.wide / 2 + 0.7), z - long)
        site.put(Scenery.post.mesh, [x, water + 1.5, stern - 0.15], [1.2, 0.5, 1.2], Palette.tyre, turn: .pi / 2, roll: .pi / 2)
      }
      site.put(0, [right + 0.4, water + 1.1, z - long - 1.6], [4.4, 0.14, 0.14], Self.rope, turn: .pi / 2, roll: 0.75)
      for side in [-1.0, 1] {
        for along in [-0.25, 0.1] {
          let x = box.centre.x + side * (platform.wide / 2 + 1.9)
          site.put(Scenery.post.mesh, [x, water + 1.6, z + along * length], [1.2, 0.5, 1.2], Palette.tyre, roll: .pi / 2)
        }
      }
    }
    for z in [box.start + 3, box.end - 3] { site.ring(box.centre.x, z, platform.wide * 0.9) }
  }

  func surround(_ site: inout Site) {
    let kind = Self.kinds[Nature.of(site.track, among: Self.kinds.count)]
    for z in site.places(from: -48, every: 38) {
      var random = site.random(z, 27)
      for side in [-1.0, 1] {
        // Low skerries, with much open water between them.
        let x = side * .random(in: 22...62, using: &random)
        let turn = Double.random(in: 0...0.6, using: &random)
        if Double.random(in: 0...1, using: &random) < 0.8, site.isEmpty(x, z, 15) {
          if kind == "columns" { columns(x, z, &site) } else if kind == "islands" { island(x, z, &site) }
          for (index, wide) in [17.0, 12, 7].enumerated() where kind == "skerries" {
            let colour = site.palette.strata[[3, 1, 0][index]] * (index == 2 ? 0.95 : 0.8)
            let up = site.floor(x, z) + 0.4 + Double(index) * 1.3
            site.put(Blocks.stone, [x + Double(index), up, z], [wide, 1.6, wide * 0.7], colour, turn: turn)
          }
          if kind == "skerries" { site.ring(x, z, 11) }
        }
        // Red on the left and green on the right, now and then.
        let (buoy, along) = (side * .random(in: 9...15, using: &random), z + 9)
        if Double.random(in: 0...1, using: &random) < 0.55, site.isEmpty(buoy, along, 4) {
          let (water, colour) = (site.floor(buoy, along), side < 0 ? Self.red : Self.green)
          let post = Scenery.post.mesh, phase = z * 0.7 + side
          site.put(post, [buoy, water + 0.5, along], [2.2, 1.3, 2.2], colour, life: .floats(0.5, phase: phase))
          site.put(post, [buoy, water + 2.4, along], [0.7, 3, 0.7], colour, life: .floats(2.4, phase: phase))
          site.put(Scenery.bush.mesh, [buoy, water + 4.3, along], [1.1, 1.1, 1.1], side < 0 ? Palette.lamp : Palette.light, glow: 0.9,
            life: .floats(4.3, phase: phase))
          site.ring(buoy, along, 2.2)
        }
      }
    }
    for z in site.places(from: 236, every: 230) {
      if let x = [-36.0, 30, -44, 44].first(where: { site.isEmpty($0, z, 17) }) { lighthouse(x, z, &site) }
    }
    if site.from < 0, site.track.hasBigOne, let (x, z) = Self.placeOfBack(on: site) { back(x, z, &site) }
  }

  /// Where the road points at it for a while, before the first choice. After that nobody knows where the road goes.
  static func placeOfBack(on site: Site) -> (x: Double, z: Double)? {
    let end = site.track.choices.first?.end ?? site.track.length
    for z in stride(from: 130, to: end + 140, by: 20) {
      for x in [-58.0, 58, -76, 76, -94, 94] where site.isEmpty(x, z, 32) {
        let place = site.path.place([x, 0, z])
        let seen = stride(from: 20, to: end, by: 10).filter { from in
          let to = place - site.path.place([0, 0, from])
          let turn = atan2(to.x, to.z) - site.path.heading(at: from)
          return (60...210).contains((to * [1, 0, 1]).length) && abs(atan2(sin(turn), cos(turn))) < 0.2
        }
        if seen.count > 5 { return (x, z) }
      }
    }
    return nil
  }

  /// As large as what lies in the sand of the desert. It is only there.
  private func back(_ x: Double, _ z: Double, _ site: inout Site) {
    let (water, away) = (site.floor(x, z), x < 0 ? -1.0 : 1)
    // It lies across, so that the whole length is seen from the road: one long back, and a part of the tail behind it.
    func at(_ along: Double, _ up: Double) -> SIMD3<Double> { [x + away * along, water + up, z + along * 0.35] }
    for (along, high, long) in [(-17.0, 6.0, 20.0), (-6, 9.5, 26), (6, 8, 22), (27, 3.6, 13)] {
      site.put(Scenery.crown.mesh, at(along, 0), [long, high * 2, 13], Self.skin, turn: away * -0.33)
    }
    // All lean the same way, the tallest in the middle.
    for (along, up, high) in [(-23.0, 3.2, 3.4), (-17, 5.4, 4.6), (-11, 7.6, 6), (-4.5, 8.8, 7), (2, 8, 6), (8, 6.8, 4.6), (13, 4.4, 3.4), (27, 3.2, 3)] {
      site.put(
        Scenery.mountain.mesh, at(along, up + high * 0.3), [high * 0.95, high, 1.8], Self.skin * 0.7, turn: away * -0.33, roll: away * -0.4)
    }
    for (along, radius) in [(-20.0, 11.0), (-2, 15), (27, 9)] { site.ring(x + away * along, z + along * 0.35, radius) }
  }

  /// On the largest skerry, where the road can be seen to go.
  private func lighthouse(_ x: Double, _ z: Double, _ site: inout Site) {
    let (water, post) = (site.floor(x, z), Scenery.post.mesh)
    for index in 0..<4 {
      let (wide, colour) = (24 - Double(index) * 4.5, site.palette.strata[index.isMultiple(of: 2) ? 0 : 3] * 0.9)
      site.put(Blocks.stone, [x, water + 0.6 + Double(index) * 1.8, z], [wide, 2, wide * 0.8], colour)
    }
    for index in 0..<5 {
      let wide = 5.4 - Double(index) * 0.5
      let colour = index.isMultiple(of: 2) ? Self.rope : Self.red
      site.put(post, [x, water + 9 + Double(index) * 4, z], [wide, 4, wide], colour)
    }
    site.put(post, [x, water + 27.6, z], [4.4, 0.6, 4.4], Palette.tyre)
    site.put(post, [x, water + 29.2, z], [2.4, 2.8, 2.4], Palette.light, glow: 1)
    site.put(Scenery.bush.mesh, [x, water + 31.2, z], [3.4, 2.2, 3.4], Self.red)
    site.ring(x, z, 16)
  }
}
