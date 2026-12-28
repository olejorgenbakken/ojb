import SceneKit
import SwiftUI
import simd

/// The room of a place: one surface in one colour that has no corners, and nothing in it but the
/// exercise. The colour tells which place it is, and the light what time of day.
/// Lengths are decimetres.
final class Space {
  static let ground: Float = -8.22
  let root = SCNNode()
  private let kind: Spot.Kind
  private let paint = SCNMaterial()

  init(_ kind: Spot.Kind) {
    self.kind = kind
    paint.lightingModel = .physicallyBased
    paint.roughness.contents = 1
    paint.metalness.contents = 0
    root.simdPosition.y = Self.ground
    root.addChildNode(SCNNode(geometry: bowl()))
    root.enumerateHierarchy { one, _ in one.castsShadow = false }
  }

  /// From night to day. Sun is how many degrees it stands above the horizon.
  static func day(_ sun: Float) -> Float { simd_smoothstep(-7, 10, sun) }
  /// Low sun is warm.
  static func warmth(_ sun: Float) -> Ink {
    ink(simd_mix(V3(1, 0.84, 0.68), V3(1, 0.96, 0.89), V3(repeating: simd_smoothstep(2, 28, sun))))
  }
  func paint(dark: Bool) {
    paint.diffuse.contents = Self.ink(Self.tone(kind) * (dark ? 0.2 : 1))
  }
  /// A little cold, since the light is warm: together they are grey, and the yellow stands alone.
  private static func tone(_ kind: Spot.Kind) -> V3 {
    switch kind {
    case .home: V3(0.72, 0.76, 0.81)
    case .hotel: V3(0.63, 0.7, 0.77)
    case .gym: V3(0.68, 0.72, 0.765)
    }
  }
  /// What the floor looks like when the light has fallen on it, for the page around the scene.
  /// Measured in pictures of all three rooms by day, at dusk and at night, and right within 0.02.
  static func seen(_ kind: Spot.Kind, _ sun: Float, dark: Bool) -> Color {
    let high = (simd_smoothstep(2, 28, max(sun, 14)) - 0.44) / 0.56
    let light = V3(1.07, 1.01, 0.95) + day(sun) * V3(0.09, 0.085, 0.075) + high * V3(0, 0.04, 0.07)
    return Color(ink(tone(kind) * light * (dark ? 0.35 : 1)))
  }
  private static func ink(_ c: V3) -> Ink {
    Ink(red: CGFloat(c.x), green: CGFloat(c.y), blue: CGFloat(c.z), alpha: 1)
  }

  /// The floor goes over into the wall in a wide bend, all the way round.
  private func bowl() -> SCNGeometry {
    let (flat, bend, high): (Float, Float, Float) = (110, 48, 130)
    let around = 72
    // How far out, how high up, and which way it faces.
    var line = [(V3(0, 0, 0), V3(0, 1, 0)), (V3(flat, 0, 0), V3(0, 1, 0))]
    for i in 1...16 {
      let a = Float(i) / 16 * .pi / 2
      line.append((V3(flat + bend * sin(a), bend * (1 - cos(a)), 0), V3(-sin(a), cos(a), 0)))
    }
    line.append((V3(flat + bend, high, 0), V3(-1, 0, 0)))
    var points: [SCNVector3] = []
    var faces: [SCNVector3] = []
    var corners: [Int32] = []
    for i in 0...around {
      let turn = about(V3(0, 1, 0), Float(i) / Float(around) * 360)
      points += line.map { SCNVector3(turn.act($0.0)) }
      faces += line.map { SCNVector3(turn.act($0.1)) }
      guard i < around else { break }
      for j in 0..<(line.count - 1) {
        let (a, b) = (Int32(i * line.count + j), Int32((i + 1) * line.count + j))
        corners += [a, a + 1, b + 1, a, b + 1, b]
      }
    }
    let shape = SCNGeometry(
      sources: [SCNGeometrySource(vertices: points), SCNGeometrySource(normals: faces)],
      elements: [SCNGeometryElement(indices: corners, primitiveType: .triangles)])
    shape.materials = [paint]
    return shape
  }
}
