import Driving
import Foundation

/// A SKETCH for #572. A road on stacks of containers, on quays and on barges between them. The water is still, with oil on it, and
/// the cranes are seen from far away.
struct Harbour: Setting {
  let depth = 13.0
  let reach = 240.0
  let isWater = true
  let sight: Float = 345
  let carried = Carried(size: [0.5, 0.05, 0.35], colour: SIMD3(hex: 0xA8A29A), high: 5, tumbles: true)

  static let paints = [0x9C5044, 0x44627A, 0x55705C, 0xA47848, 0x6C6874, 0x7C4A54, 0x3E5668].map { SIMD3<Float>(hex: $0) }
  private static let quay = SIMD3<Float>(hex: 0x6E6A70)
  private static let steel = SIMD3<Float>(hex: 0x4A5058)
  private static let cranes = [0x4E7088, 0x9C6644].map { SIMD3<Float>(hex: $0) }
  private static let cabin = SIMD3<Float>(hex: 0x9E9A98)
  private static let oil = SIMD3<Float>(hex: 0x3A4658)
  /// As containers are everywhere, in metres.
  private static let (high, broad, long) = (2.6, 2.44, 12.2)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, under) = (platform.box, platform.under)
    var random = site.random(box.start, 801)
    let isBarge = Double.random(in: 0...1, using: &random) < 0.3 && platform.index > 0 && !platform.isAside
    let (middles, length) = platform.pieces(about: Self.long)
    let lanes = max(1, Int((platform.wide / Self.broad).rounded())), wide = platform.wide / Double(lanes)
    let water = middles.map { site.floor(box.centre.x, $0) }.max()!
    let rows = max(1, Int((under - water - 1.3) / Self.high)), foot = under - Double(rows) * Self.high
    if isBarge {
      site.add([platform.left - 1.8, water - 1.4, box.start - 1.2], [platform.right + 1.8, foot - 0.3, box.end + 0.6], Self.steel * 0.8)
      site.add([platform.left - 2.1, foot - 0.7, box.start - 1.5], [platform.right + 2.1, foot, box.end + 0.9], Self.paints[5] * 0.9)
      site.ring(box.centre.x, box.start + 2, 9)
    } else {
      site.add([platform.left - 2, water - 1.4, box.start - 0.9], [platform.right + 2, foot, box.end + 0.9], Self.quay)
      for z in platform.posts(about: 9, in: 2) { for side in [-1.0, 1] {
        site.put(Scenery.post.mesh, [box.centre.x + side * (platform.wide / 2 + 2.2), water + 0.9, z], [1.3, 0.5, 1.3], Palette.tyre, roll: .pi / 2)
      } }
    }
    for z in middles { for lane in 0..<lanes { for row in 0..<rows {
      let (x, top) = (platform.left + Double(lane) * wide, under - Double(row) * Self.high)
      let paint = Self.paints.randomElement(using: &random)! * Float.random(in: 0.84...1.02, using: &random)
      // The folds are only seen on the outside of the stack.
      site.add(
        [x + 0.03, top - Self.high + 0.05, z - length / 2 + 0.1], [x + wide - 0.03, top, z + length / 2 - 0.1], paint,
        mesh: lane == 0 || lane == lanes - 1 ? Coast.crate.mesh : 0)
      site.add([x + 0.2, top - Self.high - 0.01, z - length / 2 + 0.25], [x + wide - 0.2, top - Self.high + 0.06, z + length / 2 - 0.25], Palette.tyre, casts: false)
    } } }
  }

  func surround(_ site: inout Site) {
    for z in site.places(every: 52) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 803 : 804)
        let draw = Double.random(in: 0...1, using: &random)
        if site.hasRoom(side * 66, z, wide: 56, long: 52) {
          yard(side, z, &site, &random)
          if draw < 0.62 { crane(side, z + .random(in: -6...6, using: &random), isOut: Bool.random(using: &random), Self.cranes[Int(site.track.seed % 2)], &site) }
        }
        if draw > 0.5, site.hasRoom(side * 27, z, wide: 17, long: 62) { ship(side * 27, z, isLong: draw > 0.72, &site, &random) }
        // Oil that has spread out.
        for _ in 0..<2 {
          let (x, along, wide) = (side * Double.random(in: 9...34, using: &random), z + .random(in: -24...24, using: &random), Double.random(in: 7...15, using: &random))
          site.put(Wild.pan.mesh, [x, site.floor(x, along) + 0.06, along], [wide, 1, wide * 1.7], Self.oil, turn: wide, casts: false)
          site.put(Wild.pan.mesh, [x + 0.6, site.floor(x, along) + 0.1, along + 1], [wide * 0.6, 1, wide], SIMD3(hex: 0x51506A), turn: wide + 1, casts: false)
        }
      }
    }
  }

  /// Rows of containers on a quay, a mast with lamps, and a shed behind them.
  private func yard(_ side: Double, _ z: Double, _ site: inout Site, _ random: inout SeededRandom) {
    let water = site.floor(side * 66, z), top = water + 2.8
    site.put(0, [side * 66, water + 0.4, z], [56, 4.8, 52.4], Self.quay * 0.92)
    for along in [-18.0, 0, 18] { site.put(Scenery.post.mesh, [side * 37.7, water + 1, z + along], [1.8, 0.7, 1.8], Palette.tyre, roll: .pi / 2) }
    for row in 0..<3 { for along in [-19.0, -6.2, 6.6, 19.4] {
      let x = side * (62 + Double(row) * 5.4), stacks = Int.random(in: 0...(row + 2), using: &random)
      for up in 0..<stacks {
        for lane in [-1.28, 1.28] {
          let paint = Self.paints.randomElement(using: &random)! * Float.random(in: 0.84...1.02, using: &random)
          let isSeen = row == 0 && lane * side < 0
          site.put(isSeen ? Coast.crate.mesh : 0, [x + lane, top + (Double(up) + 0.5) * Self.high, z + along], [Self.broad, Self.high - 0.06, Self.long], paint)
        }
      }
    } }
    if Bool.random(using: &random) {
      let (high, paint) = (Double.random(in: 9...13, using: &random), Self.paints.randomElement(using: &random)! * 0.84)
      site.put(0, [side * 87, top + high / 2, z], [15, high, 44], paint)
      site.put(Scenery.gable.mesh, [side * 87, top + high + 2, z], [17, 4, 46], Self.steel * 1.1)
    }
    let mast = SIMD3(side * 55, top, z + 25)
    site.put(Scenery.post.mesh, mast + [0, 11, 0], [0.5, 22, 0.5], Self.steel)
    for lamp in [-1.2, 0, 1.2] { site.put(0, mast + [lamp, 22.2, 0], [0.9, 0.6, 0.7], Palette.light, glow: 1) }
  }

  /// A crane on rails that lifts from a ship. Its arm is out over the water, or up.
  private func crane(_ side: Double, _ z: Double, isOut: Bool, _ paint: SIMD3<Float>, _ site: inout Site) {
    let low = site.floor(side * 46, z) + 2.8, (near, far, deck) = (40.5, 54.0, low + 27)
    func at(_ out: Double, _ up: Double, _ along: Double = 0) -> SIMD3<Double> { [side * out, up, z + along] }
    for along in [-7.0, 7] {
      for out in [near, far] {
        site.rod(at(out, low, along), at(out, deck, along), 1.3, paint)
        site.put(0, at(out, low + 0.6, along), [1.7, 1.2, 4.4], Palette.tyre)
      }
      site.rod(at(near, low + 11, along), at(far, low + 11, along), 1.1, paint)
      site.rod(at(far, low + 11, along), at(near, deck, along), 0.7, paint)
    }
    for out in [near, far] { for up in [low + 11, deck] { site.rod(at(out, up, -7), at(out, up, 7), 1.1, paint) } }
    // What the arm hangs from.
    let peak = deck + 15
    for along in [-5.0, 5] {
      site.rod(at(near, deck, along), at(near + 2, peak, along * 0.3), 0.9, paint)
      site.rod(at(near + 2, peak, along * 0.3), at(far + 10, deck + 1.6, along * 0.5), 0.4, paint)
    }
    for along in [-2.2, 2.2] {
      site.rod(at(near, deck + 1, along), at(far + 16, deck + 1, along), 1.3, paint)
      let end = isOut ? at(17, deck + 1, along) : at(near - 7, deck + 26, along)
      site.rod(at(near, deck + 1, along), end, 1.2, paint)
      site.rod(at(near + 2, peak, along * 0.5), isOut ? at(23, deck + 1.6, along) : at(near - 5, deck + 20, along), 0.35, paint)
    }
    site.put(0, at(far + 8, deck + 4, 0), [7, 4.6, 6], Self.cabin * 0.9)
    site.put(Scenery.bush.mesh, at(near + 2, peak + 0.8), [1.2, 1.2, 1.2], Palette.lamp, glow: 1)
    guard isOut else { return }
    // One on its way up.
    let (out, up) = (27.0, low + 13)
    site.put(0, at(out, deck - 0.6), [3.4, 2, 5], Self.cabin)
    for along in [-3.0, 3] { site.rod(at(out, deck - 1, along * 0.6), at(out, up + 2.6, along), 0.14, Palette.tyre) }
    site.put(Coast.crate.mesh, at(out, up + 1.3), [Self.broad, Self.high, Self.long], Self.paints[3])
  }

  private func ship(_ x: Double, _ z: Double, isLong: Bool, _ site: inout Site, _ random: inout SeededRandom) {
    let (water, long) = (site.floor(x, z), isLong ? 58.0 : 40), paint = Self.paints.randomElement(using: &random)!, hull = Scenery.hull.mesh
    site.put(hull, [x, water + 0.3, z], [9.3, 2.4, (long + 1) * 0.8], Self.paints[0] * 0.7)
    site.put(hull, [x, water + 3.4, z], [11.6, 4.2, long + 1], paint * 0.62)
    site.put(hull, [x, water + 5.7, z], [11.8, 0.5, long + 1.4], paint * 0.9)
    let deck = water + 5.9, stern = z - long * 0.36
    site.put(0, [x, deck + 3.4, stern], [9, 6.8, 5.4], Self.cabin * 0.94)
    site.put(0, [x, deck + 7.8, stern], [11, 2.2, 4.4], Self.cabin)
    site.put(0, [x, deck + 7.9, stern + 2.1], [10, 1, 0.5], Palette.tyre)
    site.put(Scenery.post.mesh, [x, deck + 10.4, stern - 1.2], [1.8, 3.2, 1.8], Self.paints[0] * 0.9)
    for along in stride(from: stern + 10, to: z + long * 0.3, by: 12.8) {
      for lane in -1...1 { for up in 0..<Int.random(in: 1...3, using: &random) {
        let paint = Self.paints.randomElement(using: &random)! * Float.random(in: 0.84...1.02, using: &random)
        site.put(lane == 0 ? 0 : Coast.crate.mesh, [x + Double(lane) * 2.6, deck + (Double(up) + 0.5) * Self.high, along], [Self.broad, Self.high - 0.06, Self.long], paint)
      } }
    }
    site.ring(x, z - long / 2, 8)
    site.ring(x, z + long / 2 - 3, 7)
  }
}
