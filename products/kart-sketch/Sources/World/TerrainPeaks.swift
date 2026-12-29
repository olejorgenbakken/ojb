import Foundation
import Shapes

/// The mountains on the other side of the valley. They are so far away that they follow the camera.
struct Peaks {
  /// For each shape its rock and then its snow, one metre high.
  let meshes: [Mesh]
  private static let shapes = 3

  init() {
    meshes = (0..<Self.shapes).flatMap(Self.massif)
  }

  /// `ahead` is the way to the finish, where the highest one stands.
  func instances(of mesh: Int, around camera: Camera, ahead: Float, paint: Paint, dark: Float) -> [Instance] {
    let count = 17
    let level = Transform(at: camera.eye, pitch: -World.slope)
    return (0..<count).compactMap { index -> Instance? in
      // The first shape is only for the highest one, so that it is known wherever it is seen.
      let isHighest = index == 0
      guard (isHighest ? 0 : 1 + index % (Self.shapes - 1)) == mesh / 2 else { return nil }
      let chance = hills([Float(index) * 3.7, 0.5])
      let angle = ahead + Float(index) / Float(count) * 2 * .pi
      let away: Float = isHighest ? 560 : 440 + 80 * Float((index * 5) % 4)
      let top: Float = isHighest ? 70 : -60 + 80 * chance
      let height: Float = 330
      let width = height * (isHighest ? 0.85 : 0.85 + 0.4 * chance)
      return Instance(
        level
          * Transform(
            at: [sin(angle) * away, top - height, cos(angle) * away],
            // The highest one always shows its good side.
            turn: isHighest ? angle : chance * 6, scale: [width, height, width]),
        // By day the rock keeps some of its own colour, or haze would make it grey.
        paint: paint, glow: mesh % 2 == 0 ? 0.35 * (1 - dark) : 0, castsShadow: false)
    }
  }

  /// A large peak with a middle and a small one leaning on it, so that the outline is big, medium, small.
  private static func massif(_ shape: Int) -> [Mesh] {
    let seed = Float(shape) * 7.3
    let parts: [(at: SIMD3<Float>, size: Float, turn: Float)] =
      shape == 0
      ? [([0, 0, 0], 1, 0), ([0.36, 0, -0.08], 0.68, 2), ([-0.36, 0, -0.1], 0.56, 4)]
      : [([0, 0, 0], 1, 0), ([-0.42, 0, 0.12], 0.8, 2.6), ([0.34, 0, 0.2], 0.62, 4.4)]
    var (rock, snow) = (Mesh(), Mesh())
    for (index, part) in parts.enumerated() {
      let peak = peak(seed + Float(index) * 3.1, lean: shape == 0 && index == 0 ? 0.3 : 0.07)
      let place = Transform(at: part.at, turn: part.turn, scale: SIMD3(repeating: part.size))
      rock.add(peak.rock, at: place)
      snow.add(peak.snow, at: place)
    }
    // So far away, one soft gradient says more than strokes.
    rock = rock.painted(.copy).shaded { 0.8 * $0.position.y - 0.1 }
    snow = snow.painted(.snow, .snow, strokes: .zero)
    (rock.name, snow.name) = ("peak", "peakSnow")
    return [rock, snow]
  }

  /// Ridges with flat sides between them, since a few large planes of light and shade are what is read
  /// from afar. The snow ends in a jagged line, lowest in the hollows.
  private static func peak(_ seed: Float, lean: Float) -> (rock: Mesh, snow: Mesh) {
    let ridges = 6
    let sides = ridges * 2
    func chance(_ a: Int, _ b: Int) -> Float { hills([Float(a) * 1.7 + seed, Float(b) * 2.3]) }
    /// Every other side is a ridge, and the ones between are hollows.
    func point(_ side: Int, _ row: Int, _ up: Float) -> SIMD3<Float> {
      let isRidge = side % 2 == 0
      let angle = (Float(side) + 0.9 * (chance(side, 0) - 0.5)) / Float(sides) * 2 * .pi
      let long = (isRidge ? 0.85 : 0.55) + 0.3 * (chance(side, 1) - 0.5)
      // Each ridge has its own shoulders on the way down, and the top is blunt like all snow here.
      let blunt: Float = up > 0.95 && up < 1 ? 0.03 : 0
      let out = long * (1 - up + blunt) * (1 + 0.5 * (chance(side, 2 + row) - 0.5))
      return [cos(angle) * out + lean * up * up * up, up, sin(angle) * out]
    }
    let ups: [Float] = [0, 0.3, 0.5, 0.66, 0.79, 0.9, 0.975, 1]
    let firstSnow = 3
    let rows = ups.enumerated().map { row, up in
      (0..<sides).map { side -> SIMD3<Float> in
        let isSnowLine = row == firstSnow
        let jagged = isSnowLine ? (side % 2 == 0 ? 0.07 : -0.08) * (0.5 + chance(side, 9)) : 0
        return point(side, row, up + jagged)
      }
    }
    var (rock, snow) = (Mesh(), Mesh())
    for row in 0..<(rows.count - 1) {
      for side in 0..<sides {
        let next = (side + 1) % sides
        let (a, b) = (rows[row][side], rows[row][next])
        let (c, d) = (rows[row + 1][side], rows[row + 1][next])
        for (one, two, three) in [(a, c, b), (b, c, d)] {
          let normal = (two - one).cross(three - one)
          guard normal.length > 1e-9 else { continue }
          if row < firstSnow {
            rock.add(triangle: one, two, three, normal: normal.normalized)
          } else {
            snow.add(triangle: one, two, three, normal: normal.normalized)
          }
        }
      }
    }
    return (rock, snow)
  }
}
