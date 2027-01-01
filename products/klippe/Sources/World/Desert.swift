import Driving
import Foundation

/// A road on old timber through sand that moves, and the ribs of something very large.
struct Desert: Setting {
  let depth = 7.0
  let reach = 240.0
  let isWater = false
  /// Sand.
  let carried = Carried(size: [0.7, 0.05, 0.12], colour: SIMD3(hex: 0xE8BE84), high: 4, tumbles: false)

  func carry(_ platform: Platform, on site: inout Site) {
    let (box, left, right, under) = (platform.box, platform.left, platform.right, platform.under)
    let timber = site.palette.strata
    var random = site.random(box.start, 20)
    for z in platform.posts(about: 6) {
      site.add([left - 0.2, under - 0.5, z - 0.25], [right + 0.2, under, z + 0.25], timber[1])
      for x in [left + 0.5, box.centre.x, right - 0.5] {
        site.pole((x - 0.22)...(x + 0.22), (z - 0.22)...(z + 0.22), top: under - 0.5, timber[2])
      }
      let across = platform.wide - 1
      site.put(0, [box.centre.x, under - 2.6, z + 0.3], [hypot(across, 4), 0.25, 0.15], timber[3], roll: atan2(4, across))
    }
    // The sand has come up around it.
    for z in platform.posts(about: 14, in: 3) {
      let (x, high) = (box.centre.x + .random(in: -3...3, using: &random), 4.4)
      site.put(
        Scenery.dune.mesh, [x, site.floor(x, z) + high / 2 - 0.4, z], [30, high, 26], site.palette.cap,
        turn: .random(in: -0.6...0.6, using: &random))
    }
  }

  func surround(_ site: inout Site) {
    let kind = Self.kinds[Nature.of(site.track, among: Self.kinds.count)]
    switch kind {
    case "stones": stones(&site)
    case "clay": clay(&site)
    case "river": river(&site)
    default: break
    }
    for z in site.places(every: 27) where kind == "dunes" {
      var random = site.random(z, 21)
      for side in [-1.0, 1] {
        for (step, (near, wide, high)) in [(24.0, 34.0, 6.0), (48, 52, 12), (92, 80, 26)].enumerated() {
          let x = side * (near + .random(in: 0...6, using: &random))
          let up = high * .random(in: 0.75...1.3, using: &random)
          let shade = Float.random(in: 0.93...1.05, using: &random) * (step == 2 ? 0.8 : 1)
          let turn = Double.random(in: -0.3...0.5, using: &random)
          // The steep side is towards the road.
          guard site.isFree(x, z, wide / 2 + 5), step < 2 || Int(z / 27).isMultiple(of: 2) else { continue }
          site.put(
            Scenery.dune.mesh, [x, site.floor(x, z) + up / 2 - 0.6, z], [wide, up, wide * 0.95], site.palette.cap * shade,
            turn: side > 0 ? turn : .pi - turn, casts: step < 2)
        }
      }
    }
    // Only where the road goes between them, with room for the car to miss it.
    for z in site.places(from: 98, every: 170) where site.isFree(0, z + 20, 24) {
      let near = site.track.platforms.filter { $0.start < z + 45 && $0.end > z - 10 }
      if near.allSatisfy({ abs($0.centre.x) + $0.size.x / 2 < 7 }) { ribs(from: z, &site) }
    }
  }

  /// Six pairs over the road, each of nine bones that turn in towards the other.
  private func ribs(from start: Double, _ site: inout Site) {
    for pair in 0..<6 {
      let (z, less) = (start + Double(pair) * 6.5, abs(Double(pair) - 2))
      let (wide, high) = (11.5 - less * 0.9, 22 - less * 1.4)
      let low = site.top(z) - depth
      func point(_ bone: Int) -> SIMD2<Double> {
        let angle = Double(bone) / 9 * 1.36 - 0.12
        return [wide * cos(angle * 1.05), high * sin(angle)]
      }
      for bone in 0..<9 {
        let (from, to) = (point(bone), point(bone + 1))
        let (middle, along, thick) = ((from + to) / 2, to - from, 1.25 - Double(bone) * 0.09)
        for side in [-1.0, 1] {
          site.put(
            Blocks.stone, [side * middle.x, low + middle.y, z], [thick, hypot(along.x, along.y) + 0.75, thick], Self.bone,
            roll: side * -atan2(along.x, along.y))
        }
      }
    }
  }
  private static let bone = SIMD3<Float>(hex: 0xBFA888)
}
