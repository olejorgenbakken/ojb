import SceneKit
import SwiftUI
import simd

/// Light or dark mode, and the time of day outside. The room takes its colour and light from both.
nonisolated struct Daylight: Equatable {
  /// How many degrees the sun stands above the horizon.
  var sun: Double
  var isRising: Bool, isDark: Bool

  /// How a room looks: its paint, its lamp, and how strong the lamp and the light around are.
  struct Look {
    var paint: V3, lamp: V3, key: Float, around: Float
    /// What the floor looks like when the light has fallen on it, for the page around the scene.
    /// Measured in pictures. `paint` is chosen so that it comes out like this.
    var seen: V3
    func mixed(with other: Look, _ t: Float) -> Look {
      Look(
        paint: simd_mix(paint, other.paint, V3(repeating: t)),
        lamp: simd_mix(lamp, other.lamp, V3(repeating: t)),
        key: simd_mix(key, other.key, t), around: simd_mix(around, other.around, t),
        seen: simd_mix(seen, other.seen, V3(repeating: t)))
    }
  }
  /// Near grey by day, rose in the morning, violet in the evening and blue at night.
  var look: Look {
    let all = isDark ? Self.dark : Self.light
    let low = isRising ? all.morning : all.evening
    let sun = Float(sun)
    return sun < 0
      ? all.night.mixed(with: low, simd_smoothstep(-8, -1, sun))
      : low.mixed(with: all.day, simd_smoothstep(1, 7, sun))
  }
  private typealias Looks = (night: Look, morning: Look, day: Look, evening: Look)
  private static let light: Looks = (
    Look(
      paint: V3(0.675, 0.706, 0.76), lamp: V3(0.84, 0.9, 1), key: 640, around: 0.85,
      seen: V3(0.66, 0.708, 0.788)),
    Look(
      paint: V3(0.817, 0.795, 0.833), lamp: V3(1, 0.93, 0.88), key: 800, around: 1.05,
      seen: V3(0.891, 0.842, 0.85)),
    Look(
      paint: V3(0.781, 0.793, 0.808), lamp: V3(1, 0.98, 0.95), key: 950, around: 1.2,
      seen: V3(0.899, 0.899, 0.899)),
    Look(
      paint: V3(0.694, 0.693, 0.821), lamp: V3(1, 0.87, 0.82), key: 760, around: 0.95,
      seen: V3(0.769, 0.72, 0.801))
  )
  private static let dark: Looks = (
    Look(
      paint: V3(0, 0, 0.077), lamp: V3(0.84, 0.9, 1), key: 400, around: 0.4,
      seen: V3(0.162, 0.169, 0.203)),
    Look(
      paint: V3(0.109, 0.068, 0.122), lamp: V3(1, 0.93, 0.88), key: 640, around: 0.8,
      seen: V3(0.252, 0.219, 0.242)),
    Look(
      paint: V3(0.069, 0.074, 0.082), lamp: V3(1, 0.98, 0.95), key: 750, around: 0.95,
      seen: V3(0.242, 0.242, 0.237)),
    Look(
      paint: V3(0.049, 0, 0.16), lamp: V3(1, 0.87, 0.82), key: 600, around: 0.7,
      seen: V3(0.219, 0.186, 0.251))
  )
}

extension Color {
  /// A muscle that helps. Paler than the one that is trained and not darker, so it never looks brown.
  static let helping = brand.mix(with: .white, by: 0.45)
}

/// The room: one surface in one colour that has no corners, and nothing in it but the exercise.
/// Lengths are decimetres.
final class Space {
  static let ground: Float = -8.22
  let root = SCNNode()
  private let paint = SCNMaterial()

  init() {
    paint.lightingModel = .physicallyBased
    paint.roughness.contents = 1
    paint.metalness.contents = 0
    root.simdPosition.y = Self.ground
    root.addChildNode(SCNNode(geometry: bowl()))
    root.enumerateHierarchy { one, _ in one.castsShadow = false }
  }

  func paint(_ look: Daylight.Look) { paint.diffuse.contents = Self.ink(look.paint) }
  static func ink(_ c: V3) -> Ink {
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
