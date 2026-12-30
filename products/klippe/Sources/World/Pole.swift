import Foundation
import Shapes

/// The windsock in the workshop, on a pole beside the car, with a band for each part that is left. It stands still when the car is
/// turned, and is of the same cloth as `Sock`, which hangs at the top while driving.
enum Pole {
  /// How long the sock is.
  private static let long: Float = 1.5

  /// `rods` are of cylinders one metre high.
  static func drawn(at base: Transform, _ moment: Moment) -> (rods: [Instance], cloth: [Batch]) {
    // In metres from the car as seen from ahead of it. A wide page is low.
    let top: SIMD3<Float> = [-2.3, moment.camera.half.x > moment.camera.half.y ? 2.9 : 3.5, 3.2]
    func rod(high: Float, wide: Float, _ colour: SIMD3<Float>) -> Instance {
      let place = base * Transform(at: [top.x, high / 2, top.z], scale: [wide, high, wide])
      return Instance(place, grey: 1, glow: 0.1 + 0.2 * moment.dark, colour: colour)
    }
    let (left, all, perBand) = (moment.game.parts, max(moment.game.model.parts, moment.game.parts), 2)
    let step = long / Float(all * perBand)
    let place = base * Transform(at: top + [0.14, -0.1, 0])
    // A light wind, so that all the bands are seen beside each other.
    func way(_ index: Int) -> SIMD3<Float> {
      let along = Float(index) / Float(all * perBand)
      let angle = 0.2 + 0.5 * along + 0.05 * Float(sin(moment.idle * 3 - Double(along) * 4))
      return SIMD3(cos(angle) * 0.96, -sin(angle), -cos(angle) * 0.28).normalized
    }
    func turned(_ ahead: SIMD3<Float>, _ at: SIMD3<Float>, _ wide: Float, _ length: Float) -> Transform {
      let level = (SIMD3<Float>(0, 0, 1) - ahead * ahead.z).normalized
      return place * Transform(SIMD4(level * wide, 0), SIMD4(ahead.cross(level) * wide, 0), SIMD4(ahead * length, 0), SIMD4(at, 1))
    }
    var (at, wide) = (SIMD3<Float>.zero, long * 0.17)
    var whole = [Instance(turned(way(0), way(0) * -0.02, wide * 1.08, 0.07), grey: 1, glow: 0.1, colour: Palette.metal)]
    var torn: [Instance] = []
    for index in 0..<(left * perBand + (left < all ? 1 : 0)) {
      let ahead = way(index)
      let colour = (index / perBand).isMultiple(of: 2) ? Palette.rock : Palette.stone
      let one = Instance(turned(ahead, at, wide, step * 1.02), grey: 1, glow: 0.12 + 0.3 * moment.dark, colour: colour)
      if index < left * perBand { whole.append(one) } else { torn.append(one) }
      at += ahead * step
      wide *= Sock.taper
    }
    return (
      [rod(high: top.y + 0.12, wide: 0.09, Palette.stone), rod(high: 0.12, wide: 0.4, Palette.metal)],
      [Batch(mesh: Blocks.sock, instances: whole), Batch(mesh: Blocks.sock + 1, instances: torn)]
    )
  }
}
