import Driving
import Foundation

/// A SKETCH for #555. Along one coast there are low skerries furthest out, green islands where there is some shelter and soil, and
/// columns with six sides where lava once cooled slowly and the sea has taken what was around it.
extension Sea {
  static let kinds = ["skerries", "columns", "islands"]

  /// Stacks of basalt, tall and alone, with low ones around that the sea has worn down.
  func columns(_ x: Double, _ z: Double, _ site: inout Site) {
    var random = site.wild(z, x < 0 ? 501 : 502)
    let water = site.floor(x, z), turn = Double.random(in: 0...1, using: &random), shade = Float.random(in: 0.88...1.06, using: &random)
    let isTall = Double.random(in: 0...1, using: &random) < 0.55
    let wide = Double.random(in: 15...21, using: &random), high = Double.random(in: isTall ? 15...29 : 5...8, using: &random)
    func stack(_ x: Double, _ z: Double, _ wide: Double, _ high: Double, _ turn: Double) {
      guard site.isEmpty(x, z, wide / 2) else { return }
      site.put(Wild.columns.mesh, [x, water - 1 + high / 2, z], [wide, high, wide], Self.basalt * shade, turn: turn)
      if high > 9 { site.put(Wild.columnTops.mesh, [x, water - 1 + high / 2, z], [wide, high, wide], Self.grass, turn: turn, casts: false) }
    }
    stack(x, z, wide, high, turn)
    let away = x < 0 ? -1.0 : 1
    stack(x + away * wide * 0.5, z + wide * 0.62, wide * 0.8, high * 0.5, turn + 0.5)
    stack(x - away * wide * 0.1, z - wide * 0.72, wide * 0.6, 3.6, turn + 0.2)
    site.ring(x, z, 10)
  }
  private static let basalt = SIMD3<Float>(hex: 0x5C5666)
  private static let grass = SIMD3<Float>(hex: 0x5E6E48)

  /// Bare rock by the water, grass over it, and pines that lean away from the wind.
  func island(_ x: Double, _ z: Double, _ site: inout Site) {
    var random = site.wild(z, x < 0 ? 511 : 512)
    let wide = Double.random(in: 20...34, using: &random), high = wide * .random(in: 0.2...0.3, using: &random), turn = Double.random(in: 0...6, using: &random)
    // Further out, since it is larger.
    let x = x + (x < 0 ? -1 : 1) * wide * 0.4, water = site.floor(x, z)
    guard site.isEmpty(x, z, wide * 0.62) else { return }
    site.put(Wild.hill.mesh, [x, water + high * 0.1, z], [wide * 1.22, high * 0.9, wide * 1.36], site.palette.strata[3] * 0.84, turn: turn)
    site.put(Wild.hill.mesh, [x, water + high * 0.34, z], [wide * 0.98, high * 1.05, wide * 1.1], Self.grass * Float.random(in: 0.92...1.06, using: &random), turn: turn + 0.4)
    for _ in 0..<Int(wide / 4) {
      let (angle, out) = (Double.random(in: 0...6.28, using: &random), wide * .random(in: 0.02...0.3, using: &random)), tall = Double.random(in: 5...9, using: &random)
      let (at, to) = (x + cos(angle) * out, z + sin(angle) * out), low = water + high * (0.84 - 1.5 * out / wide), lean = -0.09
      site.put(Scenery.bole.mesh, [at, low + tall * 0.36, to], [tall * 0.07, tall * 0.8, tall * 0.07], SIMD3(hex: 0x7C5244), roll: lean)
      site.put(Scenery.pine.mesh, [at - lean * tall * 0.5, low + tall * 0.76, to], [tall * 0.66, tall * 0.56, tall * 0.62], Self.needles * Float.random(in: 0.88...1.06, using: &random), turn: angle)
    }
    site.ring(x, z, 11)
  }
  private static let needles = SIMD3<Float>(hex: 0x40583E)
}
