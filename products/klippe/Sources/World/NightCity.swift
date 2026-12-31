import Driving
import Foundation
import Shapes

/// A road over the roofs of high houses and large signs. It is always night.
struct NightCity: Setting {
  let depth = 62.0
  let reach = 160.0
  let isWater = false
  let isClose = true
  let hour: (altitude: Double, azimuth: Double)? = (-16, 330)
  /// Paper.
  let carried = Carried(size: [0.35, 0.03, 0.26], colour: SIMD3(hex: 0xC4B8CC), high: 9, tumbles: true)

  private static let neon = [0xF0408A, 0x28C8E0, 0xF07830, 0x9A5CF0, 0x38D48A].map { SIMD3<Float>(hex: $0) }
  private static let rooms = [0xF0C070, 0xF0C070, 0xE89A5A, 0x9AC4E8].map { SIMD3<Float>(hex: $0) }
  private static let dark = SIMD3<Float>(hex: 0x1C1A30)
  private static let steel = SIMD3<Float>(hex: 0x565270)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, left, right, under) = (platform.box, platform.left, platform.right, platform.under)
    var random = site.random(box.start, 36)
    let isSign = Double.random(in: 0...1, using: &random) < 0.4 && platform.index > 0 && !platform.isAside
    let (middles, length) = platform.pieces(about: 15)
    for (index, z) in middles.enumerated() {
      let (low, long) = (site.floor(box.centre.x, z) - 1, length / 2 - (middles.count > 1 ? 0.5 : 0.1))
      if isSign {
        // On the legs of the sign, and those on a lower house.
        let roof = under - 15
        site.add([left - 1.5, low, z - long], [right + 1.5, roof, z + long], site.palette.strata[2])
        for x in [left + 0.3, right - 0.3] { for along in [-long + 0.4, long - 0.4] {
          site.add([x - 0.22, roof, z + along - 0.22], [x + 0.22, under - 0.6, z + along + 0.22], Self.steel)
        } }
        site.add([left, under - 0.6, z - long], [right, under, z + long], Self.steel)
        for (x, other) in [(left, right), (right, left)] { site.rod([x, roof, z + long - 0.4], [other, under - 0.6, z + long - 0.4], 0.22, Self.steel) }
      } else {
        let wall = [site.palette.strata[1], site.palette.strata[2], site.palette.strata[3]].randomElement(using: &random)!
        site.add([left - 0.4, low, z - long], [right + 0.4, under - 0.7, z + long], wall)
        // The edge of the roof, all the way to the next one.
        site.add(
          [left - 0.65, under - 0.7, max(box.start, z - length / 2) + 0.05], [right + 0.65, under, min(box.end, z + length / 2) - 0.05],
          site.palette.strata[0])
        rooms([box.centre.x, under - 17, z], [platform.wide + 0.8, 28, long * 2], &site, &random)
      }
      // What the driver sees in the leap.
      if index == 0 {
        let wide = platform.wide * (isSign ? 1.15 : 0.92), high = isSign ? 8.0 : 5
        board([box.centre.x, under - (isSign ? 5.4 : 4), z - long - 0.25], [wide, high], &site, &random)
      }
    }
  }

  func surround(_ site: inout Site) {
    for z in site.places(every: 21) {
      var random = site.random(z, 37)
      let top = site.top(z)
      for side in [-1.0, 1] {
        for (step, near) in [19.0, 38, 62].enumerated() {
          let x = side * (near + .random(in: 0...3, using: &random))
          let (wide, long) = (Double.random(in: 11...15, using: &random), Double.random(in: 13...17, using: &random))
          let up = top + [-6.0, 9, 28][step] + .random(in: -7...16, using: &random)
          guard site.isEmpty(x, z, 9), site.isFree(x, z, 19) else { continue }
          house(x, z, [wide, long], top: up, step, &site, &random)
        }
      }
    }
  }

  private func house(_ x: Double, _ z: Double, _ size: SIMD2<Double>, top: Double, _ step: Int, _ site: inout Site, _ random: inout SeededRandom) {
    let (low, side) = (site.floor(x, z) - 1, x < 0 ? 1.0 : -1)
    let wall = site.palette.strata[1...3].randomElement(using: &random)! * Float.random(in: 0.85...1.1, using: &random)
    site.put(0, [x, (low + top) / 2, z], [size.x, top - low, size.y], wall)
    // Some are narrower at the top.
    var (up, wide) = (top, size)
    if Double.random(in: 0...1, using: &random) < 0.5 {
      (up, wide) = (top + .random(in: 5...12, using: &random), size * 0.66)
      site.put(0, [x, (top + up) / 2, z], [wide.x, up - top, wide.y], wall * 1.1)
    }
    site.put(0, [x, up + 0.3, z], [wide.x + 0.8, 0.7, wide.y + 0.8], site.palette.strata[0] * 0.9)
    let high = min(34, top - low)
    rooms([x, top - high / 2 - 1, z], [size.x, high, size.y], &site, &random)
    if step == 2 || Bool.random(using: &random) {
      site.put(0, [x, up + 4, z], [0.25, 8, 0.25], Self.steel)
      site.put(Scenery.bush.mesh, [x, up + 8.2, z], [0.9, 0.9, 0.9], Palette.lamp, glow: 1)
    }
    guard step < 2, Double.random(in: 0...1, using: &random) < 0.6 else { return }
    if step == 0, Bool.random(using: &random) {
      // A narrow one that stands out from the corner, over the street.
      board([x + side * (size.x / 2 + 1.7), top - 7, z - size.y / 2], [3, 11], &site, &random)
    } else {
      let high = 7.5
      for leg in [-0.35, 0.35] { site.put(0, [x + leg * size.x, up + high / 2, z + 0.4], [0.35, high, 0.35], Self.steel) }
      board([x, up + 1.6 + high / 2, z], [size.x * 0.95, high], &site, &random)
    }
  }

  /// Rooms where somebody is home, on the side the driver comes from and the one towards the road.
  private func rooms(_ at: SIMD3<Double>, _ size: SIMD3<Double>, _ site: inout Site, _ random: inout SeededRandom) {
    let colour = Self.rooms.randomElement(using: &random)!
    func turned() -> Double { Bool.random(using: &random) ? .pi : 0 }
    site.put(Scenery.panes.mesh, at - [0, 0, size.z / 2 + 0.06], [size.x, size.y, 1], colour, roll: turned(), glow: 0.85, casts: false)
    for side in abs(at.x) < 10 ? [-1.0, 1] : [at.x < 0 ? 1.0 : -1] {
      site.put(
        Scenery.panes.mesh, at + [side * (size.x / 2 + 0.06), 0, 0], [size.z, size.y, 1], colour, turn: side * -.pi / 2, roll: turned(), glow: 0.85,
        casts: false)
    }
  }

  /// A dark plate with a tube around it and one large simple thing on it. No words, since the signs belong to no country.
  private func board(_ at: SIMD3<Double>, _ size: SIMD2<Double>, _ site: inout Site, _ random: inout SeededRandom) {
    let first = Int.random(in: 0..<Self.neon.count, using: &random)
    let (frame, colour) = (Self.neon[first], Self.neon[(first + .random(in: 1...3, using: &random)) % Self.neon.count])
    site.put(0, at, [size.x, size.y, 0.4], Self.dark)
    let half = size / 2 - 0.35, front = at - [0, 0, 0.35]
    func tube(_ from: SIMD2<Double>, _ to: SIMD2<Double>, _ colour: SIMD3<Float>, _ thick: Double = 0.24) {
      site.rod(front + [from.x, from.y, 0], front + [to.x, to.y, 0], thick, colour, glow: 1.1)
    }
    for side in [-1.0, 1] {
      tube([side * half.x, -half.y], [side * half.x, half.y], frame)
      tube([-half.x, side * half.y], [half.x, side * half.y], frame)
    }
    func ring(_ middle: SIMD2<Double>, _ wide: Double) {
      site.put(Scenery.hoop.mesh, front + [middle.x, middle.y, 0], [wide, wide, 1], colour, glow: 1.1, casts: false)
    }
    let isTall = size.y > size.x * 1.8, most = min(half.x, half.y) - 0.5
    let places: [SIMD2<Double>] = isTall ? [-0.62, 0, 0.62].map { [0, $0 * half.y] } : [[0, 0]]
    let kind = Int.random(in: 0..<4, using: &random)
    for middle in places {
      switch kind {
      // The sun, a star, waves and squares in each other.
      case 0:
        ring(middle, most * 1.1)
        for ray in 0..<8 {
          let way = SIMD2(cos(Double(ray) * .pi / 4), sin(Double(ray) * .pi / 4))
          tube(middle + way * most * 0.72, middle + way * most, colour)
        }
      case 1:
        let points = (0..<5).map { index -> SIMD2<Double> in
          let angle = .pi / 2 + Double(index) * 0.8 * .pi
          return middle + SIMD2(cos(angle), sin(angle)) * most
        }
        for index in 0..<5 { tube(points[index], points[(index + 1) % 5], colour) }
      case 2:
        let wide = isTall ? most : half.x - 0.8, steps = isTall ? 4 : 6
        for row in [-0.45, 0.45] {
          for step in 0..<steps {
            func point(_ step: Int) -> SIMD2<Double> {
              middle + [(Double(step) / Double(steps) * 2 - 1) * wide, (row + (step.isMultiple(of: 2) ? -0.25 : 0.25)) * most]
            }
            tube(point(step), point(step + 1), colour)
          }
        }
      default:
        for share in [1.0, 0.55] {
          let corners: [SIMD2<Double>] = [[0, 1], [1, 0], [0, -1], [-1, 0]].map { middle + $0 * most * share }
          for index in 0..<4 { tube(corners[index], corners[(index + 1) % 4], share == 1 ? colour : frame) }
        }
      }
    }
  }
}
