import Foundation
import Shapes

/// The one nut there is: on the road it is a mesh, and at the top and in the menus it is drawn as flat faces. It is one
/// metre across its corners, with flat sides at the top and the bottom, and the hole towards the eye.
public enum Nut {
  private struct Side {
    var corners: [SIMD3<Float>]
    var normal: SIMD3<Float>
    var isInHole: Bool
  }

  /// How far out and how far along the hole each ring is, and whether it has six corners. From the back of the hole around
  /// the outside, and back through it.
  private static let rings: [(out: Float, along: Float, isHexagon: Bool)] = [
    (0.25, -0.16, false), (0.29, -0.2, false), (0.44, -0.2, true), (0.5, -0.15, true), (0.5, 0.15, true), (0.44, 0.2, true),
    (0.29, 0.2, false), (0.25, 0.16, false), (0.25, -0.16, false),
  ]

  private static let sides: [Side] = {
    let steps = 24
    func point(_ ring: Int, _ step: Int) -> SIMD3<Float> {
      let angle = Float(step) / Float(steps) * 2 * .pi
      let (out, along, isHexagon) = rings[ring]
      let toFlat = Float(step % 4) / 4 * .pi / 3 - .pi / 6
      let far = isHexagon ? out * cos(.pi / 6) / cos(toFlat) : out
      return [cos(angle) * far, sin(angle) * far, along]
    }
    return (0..<(rings.count - 1)).flatMap { ring in
      (0..<steps).map { step in
        let corners = [point(ring, step), point(ring + 1, step), point(ring + 1, step + 1), point(ring, step + 1)]
        // Flat, so that its six sides are seen. Out is to the right of the way the rings go.
        let normal = (corners[2] - corners[0]).cross(corners[3] - corners[1]).normalized
        let angle = (Float(step) + 0.5) / Float(steps) * 2 * .pi
        let on = SIMD2(rings[ring + 1].out - rings[ring].out, rings[ring + 1].along - rings[ring].along)
        let away = SIMD3(on.y * cos(angle), on.y * sin(angle), -on.x)
        return Side(corners: corners, normal: normal.dot(away) < 0 ? -normal : normal, isInHole: ring == rings.count - 2)
      }
    }
  }()

  static let mesh: Mesh = {
    var mesh = Mesh()
    for side in sides {
      mesh.add(triangle: side.corners[0], side.corners[1], side.corners[2], normal: side.normal)
      mesh.add(triangle: side.corners[0], side.corners[2], side.corners[3], normal: side.normal)
    }
    return mesh
  }()

  /// Red, green and blue without the curve of a screen.
  static let brass = SIMD3<Float>(0.9, 0.5, 0.06)
  /// How far it is turned to one side, here and on the road.
  static let turned: Float = 0.35

  /// What is seen of it from a little above, with the furthest first. `turn` is more to the side, in radians. The colours
  /// are without the curve of a screen, and it is 1 across with its middle in 0 and up as up. `roll` is around its hole.
  public static func faces(turn: Float = 0, roll: Float = 0) -> [Windsock.Face] {
    let (side, over) = (turned + turn, Float(28) * .pi / 180)
    func seen(_ at: SIMD3<Float>) -> SIMD3<Float> {
      let at = SIMD3(at.x * cos(roll) + at.y * sin(roll), at.y * cos(roll) - at.x * sin(roll), at.z)
      let level = SIMD3(at.x * cos(side) + at.z * sin(side), at.y, at.z * cos(side) - at.x * sin(side))
      return [level.x, level.y * cos(over) + level.z * sin(over), level.z * cos(over) - level.y * sin(over)]
    }
    let light = SIMD3<Float>(-0.35, 0.8, -0.6).normalized
    return sides.compactMap { one -> (depth: Float, face: Windsock.Face)? in
      let normal = seen(one.normal)
      guard normal.z < 0 else { return nil }
      let corners = one.corners.map(seen)
      let shade = one.isInHole ? 0.22 : 0.3 + 0.95 * max(0, normal.dot(light))
      return (corners.reduce(0) { $0 + $1.z }, Windsock.Face(points: corners.map { [$0.x, $0.y] }, colour: brass * shade))
    }.sorted { $0.depth > $1.depth }.map(\.face)
  }
}
