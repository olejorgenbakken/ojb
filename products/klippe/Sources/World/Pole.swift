import Foundation
import Shapes

/// The windsock in the workshop, on a pole beside the car, with a band for each part that is left. It stands still when the car is
/// turned. The one that hangs at the top while driving is the same, so `meshes` and the colours are to be that one's.
enum Pole {
  private static let mesh = Blocks.scenery + Scenery.allCases.count
  static let meshes = [sleeve(ends: [1]), sleeve(ends: [0.55, 0.9, 0.3, 0.75, 1])]
  private static let taper: Float = 0.915
  private static let rock = SIMD3<Float>(hex: 0xA9637A)
  /// Its top, in metres from the car, and how long the sock is.
  private static let top: SIMD3<Float> = [-2.3, 3.5, 3.2]
  private static let long: Float = 1.5

  /// One length of the sleeve along z from 0 to 1, open at both ends and seen on both sides. A torn one ends unevenly.
  private static func sleeve(ends: [Float]) -> Mesh {
    let sides = 10
    var mesh = Mesh()
    for side in 0..<sides {
      let (from, to) = (Float(side) / Float(sides) * 2 * .pi, Float(side + 1) / Float(sides) * 2 * .pi)
      func at(_ angle: Float, _ along: Float, _ wide: Float) -> SIMD3<Float> {
        let radius = (1 + (taper - 1) * along) * wide
        return [cos(angle) * radius, sin(angle) * radius, along]
      }
      let out = SIMD3<Float>(cos((from + to) / 2), sin((from + to) / 2), 0)
      let (one, two) = (ends[side % ends.count], ends[(side + 1) % ends.count])
      for (wide, normal) in [(Float(1), out), (0.97, -out)] {
        mesh.add(triangle: at(from, 0, wide), at(to, 0, wide), at(to, two, wide), normal: normal)
        mesh.add(triangle: at(from, 0, wide), at(to, two, wide), at(from, one, wide), normal: normal)
      }
    }
    return mesh
  }

  /// `rods` are of cylinders one metre high.
  static func drawn(at base: SIMD3<Float>, _ moment: Moment) -> (rods: [Instance], cloth: [Batch]) {
    func rod(high: Float, wide: Float, _ colour: SIMD3<Float>) -> Instance {
      let place = Transform(at: base + [top.x, high / 2, top.z], scale: [wide, high, wide])
      return Instance(place, grey: 1, glow: 0.1 + 0.2 * moment.dark, colour: colour)
    }
    let (left, all, perBand) = (moment.game.parts, max(moment.game.model.parts, moment.game.parts), 2)
    let step = long / Float(all * perBand)
    let place = Transform(at: base + top + [0.14, -0.1, 0])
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
      let colour = (index / perBand).isMultiple(of: 2) ? rock : Palette.stone
      let one = Instance(turned(ahead, at, wide, step * 1.02), grey: 1, glow: 0.12 + 0.3 * moment.dark, colour: colour)
      if index < left * perBand { whole.append(one) } else { torn.append(one) }
      at += ahead * step
      wide *= taper
    }
    return (
      [rod(high: top.y + 0.12, wide: 0.09, Palette.stone), rod(high: 0.12, wide: 0.4, Palette.metal)],
      [Batch(mesh: mesh, instances: whole), Batch(mesh: mesh + 1, instances: torn)]
    )
  }
}
