import Driving
import Foundation

/// A SKETCH for #572. A road along the side of a fjord, on ledges in the rock and on hanging bridges. The water is deep and still
/// far below, with the other side across it.
struct Fjord: Setting {
  let depth = 25.0
  let reach = 240.0
  let isWater = true
  let haze: Float = 0.16
  let sight: Float = 345
  let carried = Carried(size: [0.35, 0.05, 0.1], colour: SIMD3(hex: 0x93A08A), high: 6, tumbles: true)

  private static let rock = SIMD3<Float>(hex: 0x5E6670)
  private static let falls = SIMD3<Float>(hex: 0x9DB2BC)
  private static let trees = [0x3E5A3E, 0x4C6A42, 0x5A7246].map { SIMD3<Float>(hex: $0) }
  private static let steel = SIMD3<Float>(hex: 0x6A5650)

  /// The side that the road is close to.
  private func wall(_ site: Site) -> Double { site.track.seed.isMultiple(of: 2) ? 1 : -1 }

  func carry(_ platform: Platform, on site: inout Site) {
    var random = site.random(platform.box.start, 821)
    // Where another way is close by, there is only room for a narrow one.
    let hasRoom = [platform.box.start, platform.box.centre.z, platform.box.end].allSatisfy { site.isFree(platform.box.centre.x, $0, 48) }
    if hasRoom, platform.box.size.z > 22, platform.index > 0, !platform.isAside, Double.random(in: 0...1, using: &random) < 0.55 {
      bridge(under: platform, &site)
    } else {
      ledge(under: platform, &site, &random)
    }
  }

  /// Rock that stands out from the wall, wider further down.
  private func ledge(under platform: Platform, _ site: inout Site, _ random: inout SeededRandom) {
    let (box, side) = (platform.box, wall(site)), (middles, length) = platform.pieces(about: 8)
    for z in middles {
      let bottom = site.floor(box.centre.x, z) - 1.5, isNarrow = platform.isAside || !site.isFree(box.centre.x, z, 48)
      var (top, step) = (platform.under, 0.0)
      while top > bottom {
        let low = step >= 4 ? min(bottom, top - 5) : top - [2, 3.6, 4.6, 6][Int(step)] * .random(in: 0.8...1.2, using: &random)
        let (inside, outside) = isNarrow ? (0.1, -0.2) : ([0.8, 4, 7.5, 11, 14, 14][min(5, Int(step))] + .random(in: 0...1.8, using: &random), -0.2 + step * 0.7 + .random(in: 0...1.1, using: &random))
        let (left, right) = side < 0 ? (platform.left - inside, platform.right + outside) : (platform.left - outside, platform.right + inside)
        site.add([left, low, max(box.start + 0.1, z - length / 2 - 0.3)], [right, top, min(box.end - 0.1, z + length / 2 + 0.3)], site.palette.strata[1 + Int(step) % 2] * Float.random(in: 0.88...1.06, using: &random), mesh: Blocks.stone)
        // Something grows where it is flat.
        if step > 0, !isNarrow {
          let wide = inside * (step > 1 ? 0.45 : 0.7), x = side < 0 ? left + wide / 2 : right - wide / 2
          site.put(Blocks.stone, [x, top + 0.05, z], [wide, 0.5, length * 0.9], site.palette.cap * Float.random(in: 0.84...1.02, using: &random), casts: false)
        }
        top = low
        step += 1
      }
    }
  }

  /// Two towers, two cables between them, and what the road hangs in.
  private func bridge(under platform: Platform, _ site: inout Site) {
    let (box, under) = (platform.box, platform.under), ends = [box.start + 1.4, box.end - 1.4], (out, peak) = (platform.wide / 2 + 0.75, box.top + 9.5)
    for z in ends {
      site.add([platform.left - 1.2, under - 1.1, z - 0.6], [platform.right + 1.2, under, z + 0.6], Self.rock * 0.9)
      for side in [-1.0, 1] {
        let x = box.centre.x + side * out
        site.pole((x - 0.45)...(x + 0.45), (z - 0.6)...(z + 0.6), top: peak, Self.rock * 1.06)
        let low = site.floor(x, z)
        site.put(Blocks.stone, [x, low + 0.6, z], [3.4, 3.4, 3.8], Self.rock * 0.8)
      }
      site.put(0, [box.centre.x, peak - 0.6, z], [out * 2, 0.8, 0.8], Self.rock * 1.06)
      site.ring(box.centre.x, z, 7)
    }
    for z in platform.posts(about: 5, in: 3) { site.put(0, [box.centre.x, under - 0.25, z], [platform.wide + 1.4, 0.5, 0.35], Self.steel) }
    let count = max(6, Int((ends[1] - ends[0]) / 4.5))
    for side in [-1.0, 1] {
      let x = box.centre.x + side * out
      func at(_ index: Int) -> SIMD3<Double> {
        let share = Double(index) / Double(count), off = 2 * share - 1
        return [x, box.top + 1.1 + (peak - box.top - 1.1) * off * off, ends[0] + (ends[1] - ends[0]) * share]
      }
      for index in 0..<count {
        site.rod(at(index), at(index + 1), 0.22, Self.steel)
        if index > 0 { site.rod([x, under - 0.3, at(index).z], at(index), 0.09, Self.steel) }
      }
    }
  }

  func surround(_ site: inout Site) {
    let near = wall(site), long = 62.0
    for z in site.places(from: -122, every: long) {
      for side in [-1.0, 1] {
        var random = site.wild(z, side < 0 ? 823 : 824)
        let isNear = side == near, from = isNear ? 15.0 : 74.0
        guard site.isFree(side * (from + 12), z, isNear ? 24 : 40) else { continue }
        let (wide, high) = (isNear ? 70.0 : 84, (isNear ? 86.0 : 104) * .random(in: 0.9...1.14, using: &random))
        let shade = Float.random(in: 0.94...1.04, using: &random), water = site.floor(side * (from + 10), z)
        func at(_ place: SIMD3<Float>) -> SIMD3<Double> {
          [side * (from + (Double(place.x) + 0.5) * wide), water - 1 + (Double(place.y) + 0.5) * high, z + side * Double(place.z) * (long + 24)]
        }
        let middle = at(.zero), size = SIMD3(wide, high, long + 24), turn = side < 0 ? Double.pi : 0
        site.put(Coast.slope.mesh, middle, size, site.palette.cap * shade, turn: turn, casts: isNear)
        site.put(Coast.scar.mesh, middle, size, Self.rock * shade, turn: turn, casts: isNear)
        // A mountain behind it, so that the top is not a line.
        let back = Double.random(in: 50...90, using: &random)
        site.put(Wild.ridge.mesh, [side * (from + wide * 1.05), water + high + back * 0.02, z + .random(in: -12...12, using: &random)], [back * 1.1, back, long * 1.7], Self.rock * 0.92 * shade, casts: false)
        if Double.random(in: 0...1, using: &random) < 0.55 { site.put(Coast.falls.mesh, middle, size, Self.falls, turn: turn, casts: false) }
        // Trees on the shelf and below it.
        for _ in 0..<(isNear ? 16 : 20) {
          let (row, column) = ([1, 2, 3, 5, 5, 6, 6, 7].randomElement(using: &random)!, Int.random(in: 0..<Coast.columns, using: &random))
          guard column != Coast.cleft else { continue }
          let share = Float.random(in: 0...0.9, using: &random), low = at(Coast.side(row, column) + (Coast.side(row, column + 1) - Coast.side(row, column)) * share)
          let tall = Double.random(in: 5...9.5, using: &random), mesh = [Scenery.spruce, .spruce, .birch].randomElement(using: &random)!
          guard site.isEmpty(low.x, low.z, tall * 0.5) else { continue }
          site.put(mesh.mesh, low + [0, tall * 0.4, 0], [tall * (mesh == .spruce ? 0.46 : 0.6), tall * (mesh == .spruce ? 1.25 : 0.9), tall * (mesh == .spruce ? 0.46 : 0.6)], Self.trees.randomElement(using: &random)!, turn: tall, casts: isNear)
        }
        // A farm where it is nearly flat.
        let low = at(Coast.side(6, (Coast.cleft + 3) % Coast.columns)) - [side * 2, 0.8, 0]
        if Double.random(in: 0...1, using: &random) < 0.4, site.isEmpty(low.x, low.z + 7, 16) { farm(low, &site) }
      }
    }
    for z in site.places(from: 210, every: 250) {
      if site.hasRoom(-near * 40, z, wide: 16, long: 40) { ferry(-near * 40, z, &site) }
    }
  }

  private func farm(_ low: SIMD3<Double>, _ site: inout Site) {
    let red = SIMD3<Float>(hex: 0x8C4A42), roof = SIMD3<Float>(hex: 0x4E4A54)
    for (off, size) in [(SIMD3(0.0, 0, 0), SIMD3(6.0, 4, 11)), ([1, 0, 15], [5, 3.4, 7])] {
      site.put(0, low + off + [0, size.y / 2 - 0.6, 0], [size.x, size.y + 1.4, size.z], red)
      site.put(Scenery.gable.mesh, low + off + [0, size.y + 1.5, 0], [size.x + 1, 3, size.z + 1], roof)
    }
  }

  private func ferry(_ x: Double, _ z: Double, _ site: inout Site) {
    let (water, hull) = (site.floor(x, z), Scenery.hull.mesh), pale = SIMD3<Float>(hex: 0xA6A4A2)
    site.put(hull, [x, water + 1.4, z], [9.6, 3.6, 36], SIMD3(hex: 0x3A4E62))
    site.put(hull, [x, water + 3.7, z], [9.8, 1.2, 36.4], pale)
    site.put(0, [x, water + 5.8, z - 2], [8, 3.2, 24], pale * 0.94)
    for side in [-1.0, 1] { site.put(0, [x + side * 4.02, water + 6.1, z - 2], [0.1, 0.9, 21], Palette.tyre, casts: false) }
    site.put(0, [x, water + 8.5, z + 3], [6.8, 2.4, 9], pale)
    site.put(0, [x, water + 8.8, z + 7.5], [6.2, 1, 0.2], Palette.tyre, casts: false)
    site.put(Scenery.post.mesh, [x, water + 9.6, z - 7], [2.2, 4, 2.6], SIMD3(hex: 0x9C5044))
    for along in [-17.0, 0, 15] { site.ring(x, z + along, 8) }
  }
}
