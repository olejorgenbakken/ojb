import Foundation
import Shapes

/// The sign of an upgrade of metal, as a thing: a plate with a rim, one metre across. Its rim also tells the metals apart
/// without colour: bronze has round corners, silver has cut ones, and gold has cut ones and a groove.
public struct AlloyBoard: Sendable {
  let metal: Alloy
  /// The pieces of the rim, and of the field inside it. `z` is away from the eye.
  private let sides: [[Vertex]]
  /// What is inside the rim.
  public let field: [SIMD2<Float>]
  /// How much smaller a picture is than on a painted sign, since the rim is wider.
  public let share: Float

  public init(_ metal: Alloy) {
    self.metal = metal
    // How far in, and how far towards the eye.
    let steps: [SIMD2<Float>] =
      switch metal {
      case .bronze: [[0, 0], [0.025, 0.03], [0.06, 0.032], [0.085, 0.012]]
      case .silver: [[0, 0], [0.025, 0.035], [0.058, 0.042], [0.085, 0.012]]
      case .gold: [[0, 0], [0.022, 0.035], [0.045, 0.038], [0.055, 0.022], [0.068, 0.044], [0.088, 0.046], [0.105, 0.012]]
      }
    sides = zip(steps, steps.dropFirst()).flatMap { from, to -> [[Vertex]] in
      let (outer, inner) = (Self.outline(metal, from.x), Self.outline(metal, to.x))
      return outer.indices.map { index in
        let next = (index + 1) % outer.count
        let corners = [
          SIMD3(outer[index], -from.y), SIMD3(outer[next], -from.y), SIMD3(inner[next], -to.y), SIMD3(inner[index], -to.y),
        ]
        var normal = (corners[2] - corners[0]).cross(corners[3] - corners[1]).normalized
        // Out from the middle, or towards the eye.
        if normal.z > 0 || (normal.z == 0 && normal.dot(corners[0]) < 0) { normal = -normal }
        // Bent a little along its length, so that a light runs along it.
        return corners.map { Vertex($0, (normal + SIMD3($0.x, $0.y, 0) * 0.5).normalized) }
      }
    }
    field = Self.outline(metal, steps.last!.x)
    share = (0.5 - steps.last!.x) / 0.443
  }

  public var outline: [SIMD2<Float>] { Self.outline(metal, 0) }

  private static func outline(_ metal: Alloy, _ into: Float) -> [SIMD2<Float>] {
    let half = 0.5 - into
    let corners: [SIMD2<Float>] = [[1, 1], [-1, 1], [-1, -1], [1, -1]]
    if metal == .bronze {
      // Three flat sides around each corner, so that they catch the light one by one.
      let round = max(0.02, 0.13 - into * 0.75)
      return corners.enumerated().flatMap { corner, out in
        (0...2).map { step in
          let angle = (Float(corner) + Float(step) / 2) * .pi / 2
          return out * (half - round) + SIMD2(cos(angle), sin(angle)) * round
        }
      }
    }
    let cut = max(0.03, 0.17 - into * 0.6)
    return corners.flatMap { out -> [SIMD2<Float>] in
      let (one, two): (SIMD2<Float>, SIMD2<Float>) = ([out.x * half, out.y * (half - cut)], [out.x * (half - cut), out.y * half])
      return out.x * out.y > 0 ? [one, two] : [two, one]
    }
  }

  /// Bent a little, so that it is lighter above.
  private static func bend(_ at: SIMD2<Float>) -> SIMD3<Float> { SIMD3(at.x * 0.22, at.y * 0.24 + 0.26, -1).normalized }

  /// For the road, lying down with its front up as all of a sign.
  var mesh: Mesh {
    var mesh = Mesh()
    func add(_ corners: [Vertex]) {
      let first = UInt32(mesh.vertices.count)
      mesh.vertices += corners.map { Vertex([$0.position.x, -$0.position.z, $0.position.y], [$0.normal.x, -$0.normal.z, $0.normal.y]) }
      for index in 2..<UInt32(corners.count) { mesh.indices += [first, first + index - 1, first + index] }
    }
    sides.forEach(add)
    add(field.map { Vertex(SIMD3($0, -0.012), Self.bend($0)) })
    return mesh
  }

  /// For the menus, seen from ahead, in red, green and blue without the curve of a screen. The field goes from its upper edge
  /// to its lower one in `steps` tones.
  public func shaded(in shine: Alloy.Shine, glow: Float, steps: Int = 12) -> (rim: [Windsock.Face], field: [SIMD3<Float>]) {
    func tone(_ normal: SIMD3<Float>) -> SIMD3<Float> {
      // The sun is behind the one who looks, wherever it is, so that a sign is never in the shade.
      let sun = SIMD3(-0.35 * abs(shine.sun.x) - 0.2, max(0.25, shine.sun.y), -0.7).normalized
      var shine = shine
      shine.sun = sun
      var seen = Alloy.reflected(normal, [0, 0, 1], rough: metal.rough, colour: metal.colour, glow: glow, open: 1, in: shine)
      // Bright light is pressed together, as in the world.
      for index in 0..<3 where seen[index] > 0.5 { seen[index] = 1 - 0.5 * exp((0.5 - seen[index]) / 0.5) }
      return seen
    }
    // Each side in pieces along its length, or a light on it would end at a corner.
    let pieces = 10
    let rim = sides.flatMap { side in
      (0..<pieces).map { piece in
        func on(_ share: Float) -> (SIMD2<Float>, SIMD2<Float>) {
          func between(_ a: Vertex, _ b: Vertex) -> SIMD2<Float> {
            let at = a.position + (b.position - a.position) * share
            return [at.x, at.y]
          }
          return (between(side[0], side[1]), between(side[3], side[2]))
        }
        let (from, to, middle) = (on(Float(piece) / Float(pieces)), on(Float(piece + 1) / Float(pieces)), (Float(piece) + 0.5) / Float(pieces))
        let normal = (side[0].normal + (side[1].normal - side[0].normal) * middle).normalized
        return Windsock.Face(points: [from.0, to.0, to.1, from.1], colour: tone(normal))
      }
    }
    let high = field.map(\.y).max()!
    return (rim, (0..<steps).map { tone(Self.bend([0, high - 2 * high * Float($0) / Float(steps - 1)])) })
  }
}
