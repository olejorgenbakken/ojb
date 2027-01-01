import Driving
import Foundation
import Shapes

/// The places the next tracks go through, far behind the finish: one great shape for each, in its own colours.
enum Horizon {
  /// Metres behind the finish. All else that is built ends before this.
  static let from = 340.0
  /// Where what is close to the road ends, so that they can be seen.
  static let opens = 30.0
  private static let away = 420.0

  static func build(on site: inout Site) {
    let places = site.track.horizon
    let low = site.floor(0, site.track.length + 280)
    for (index, biome) in places.enumerated() {
      // Close to the middle, where the road and the finish leave the view open.
      let x = (Double(index) - Double(places.count - 1) / 2) * (places.count > 2 ? 100 : 124)
      let at = SIMD3(x, low, site.track.length + away)
      switch biome {
      case .canyon: canyon(at, &site)
      case .desert: desert(at, &site)
      case .forest: forest(at, &site)
      case .peaks: peaks(at, &site)
      case .sea: sea(at, &site)
      case .roofs: roofs(at, &site)
      // No track goes there yet.
      case .sky, .mine, .nightCity, .moon, .harbour, .beach, .fjord, .swamp, .ruins: break
      }
    }
  }

  private static func canyon(_ at: SIMD3<Double>, _ site: inout Site) {
    let strata = Palette(.canyon).strata
    for (x, high, wide) in [(-30.0, 78.0, 34.0), (6, 108, 30), (38, 62, 32)] {
      for layer in 0..<6 {
        let share = (Double(layer) + 0.5) / 6
        site.put(
          Blocks.stone, at + [x, high * share, x * 0.3], [wide * (1.25 - 0.3 * share), high / 6, wide], strata[(layer * 3 + 1) % 4],
          turn: 0.2 * Double(layer % 3))
      }
    }
  }

  private static func desert(_ at: SIMD3<Double>, _ site: inout Site) {
    let palette = Palette(.desert)
    for (x, high, wide) in [(-26.0, 66.0, 110.0), (30, 46, 100), (0, 30, 130)] {
      let isNear = high < 40
      site.put(
        Scenery.dune.mesh, at + [x, high / 2 - 4, isNear ? -30 : 0], [wide, high, 70],
        isNear ? palette.strata[0] : palette.strata[0] * 0.5 + palette.cap * 0.5, turn: x * 0.01)
    }
  }

  private static func forest(_ at: SIMD3<Double>, _ site: inout Site) {
    let palette = Palette(.forest)
    site.put(Scenery.crown.mesh, at + [0, 6, 20], [140, 84, 60], palette.ground)
    for index in 0..<17 {
      let x = Double(index) * 7 - 56
      let up = 40 * (1 - (x / 66) * (x / 66)).squareRoot()
      let high = 34 + Double(index * 7 % 5) * 5
      site.put(Scenery.spruce.mesh, at + [x, up + high * 0.4, 0], [18, high, 18], index.isMultiple(of: 2) ? palette.cap : palette.ground)
    }
  }

  private static func peaks(_ at: SIMD3<Double>, _ site: inout Site) {
    let palette = Palette(.peaks)
    for (index, (x, high)) in [(-36.0, 84.0), (8, 124), (44, 92)].enumerated() {
      let place = at + [x, high / 2 - 6, Double(index) * 12]
      let size = SIMD3(high * 0.95, high, high * 0.95)
      site.put(Scenery.mountain.mesh, place, size, palette.strata[3], turn: Double(index))
      site.put(Scenery.snow.mesh, place, size, palette.road * 0.85, turn: Double(index))
    }
  }

  private static func sea(_ at: SIMD3<Double>, _ site: inout Site) {
    let (palette, post) = (Palette(.sea), Scenery.post.mesh)
    site.put(0, at + [0, 1, -10], [150, 3, 90], palette.ground)
    for (x, wide) in [(-38.0, 26.0), (0, 40), (46, 20)] {
      site.put(Blocks.stone, at + [x, wide * 0.14, 0], [wide, wide * 0.28, 24], palette.strata[1])
    }
    for index in 0..<5 {
      let wide = 17 - Double(index) * 1.6
      site.put(post, at + [0, 17 + Double(index) * 15, 0], [wide, 15, wide], index.isMultiple(of: 2) ? Palette.stone : palette.strata[0])
    }
    site.put(post, at + [0, 89, 0], [8, 9, 8], Palette.light, glow: 1)
    site.put(Scenery.crown.mesh, at + [0, 96, 0], [12, 8, 12], palette.strata[0])
  }

  private static func roofs(_ at: SIMD3<Double>, _ site: inout Site) {
    let palette = Palette(.roofs)
    for index in 0..<8 {
      let (x, high) = (Double(index) * 15 - 52, 34 + Double(index * 5 % 7) * 6)
      let z = Double(index % 3) * 9
      site.put(0, at + [x, high / 2, z], [15, high, 14], palette.cap)
      site.put(Scenery.gable.mesh, at + [x, high + 5, z], [17, 10, 15], palette.strata[index % 4])
      // Somebody is home.
      site.put(0, at + [x + 2, high * 0.75, z - 7.2], [3, 4, 0.4], Palette.light, glow: 0.8)
    }
    site.put(0, at + [6, 42, 30], [16, 84, 16], palette.cap * 0.9)
    site.put(Scenery.mountain.mesh, at + [6, 97, 30], [22, 28, 22], palette.strata[1])
    site.put(0, at + [6, 72, 21.6], [9, 9, 0.6], Palette.light, glow: 0.35)
  }
}
