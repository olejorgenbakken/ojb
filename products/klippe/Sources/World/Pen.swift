import Foundation
import Shapes

/// Draws flat, smooth shapes for a sign: lines with round ends, circles and filled corners. Up is away
/// along z, so that a shape lies on its back until it is raised.
struct Pen {
  /// Every shape so far, each bulging outwards and counterclockwise, so that they can also be filled as one path.
  private(set) var shapes: [[SIMD2<Float>]] = []
  private let width: Float

  init(width: Float) { self.width = width }

  /// Filled, for a shape that bulges outwards all the way around.
  mutating func fill(_ corners: [SIMD2<Float>]) {
    let area = zip(corners, corners.dropFirst() + corners.prefix(1)).reduce(Float(0)) { sum, side in
      sum + side.0.x * side.1.y - side.1.x * side.0.y
    }
    shapes.append(area < 0 ? corners.reversed() : corners)
  }

  var mesh: Mesh {
    var mesh = Mesh()
    for corners in shapes {
      for index in corners.indices.dropFirst(2) {
        mesh.add(
          triangle: Self.flat(corners[0]), Self.flat(corners[index - 1]), Self.flat(corners[index]),
          normal: [0, 1, 0])
      }
    }
    return mesh
  }

  /// A sheet of metal with this outline. The back is never seen, so it is not there.
  static func sheet(_ outline: [SIMD2<Float>], thick: Float) -> Mesh {
    var pen = Pen(width: 0)
    pen.fill(outline)
    var mesh = pen.mesh
    for (from, to) in zip(outline, outline.dropFirst() + outline.prefix(1)) where from != to {
      let normal = SIMD3(to.y - from.y, 0, from.x - to.x).normalized
      let (a, b, down) = (flat(from), flat(to), SIMD3<Float>(0, thick, 0))
      mesh.add(triangle: a, b, b - down, normal: normal)
      mesh.add(triangle: a, b - down, a - down, normal: normal)
    }
    return mesh
  }

  mutating func disc(_ middle: SIMD2<Float>, _ radius: Float) {
    fill(Self.arc(middle, [radius, radius], 0, 360))
  }

  mutating func line(_ points: [SIMD2<Float>], width: Float? = nil, isClosed: Bool = false) {
    let half = (width ?? self.width) / 2
    for point in points { disc(point, half) }
    for (from, to) in zip(points, points.dropFirst() + (isClosed ? points.prefix(1) : [])) {
      let along = to - from
      let length = (along * along).sum().squareRoot()
      guard length > 0 else { continue }
      let side = SIMD2(-along.y, along.x) / length * half
      fill([from + side, to + side, to - side, from - side])
    }
  }

  /// Points on a part of an ellipse, in degrees from the right and up.
  static func arc(
    _ middle: SIMD2<Float>, _ radius: SIMD2<Float>, _ from: Float, _ to: Float
  ) -> [SIMD2<Float>] {
    let steps = max(2, Int(abs(to - from) / 15))
    return (0...steps).map { (step: Int) -> SIMD2<Float> in
      let degrees: Float = from + (to - from) * Float(step) / Float(steps)
      let angle: Float = degrees * .pi / 180
      return middle + radius * SIMD2(cos(angle), sin(angle))
    }
  }

  static func hexagon(_ middle: SIMD2<Float>, _ radius: Float) -> [SIMD2<Float>] {
    (0..<6).map { corner in
      let angle = Float(corner) * .pi / 3
      return middle + SIMD2<Float>(cos(angle), sin(angle)) * radius
    }
  }

  static func rounded(_ size: SIMD2<Float>, radius: Float) -> [SIMD2<Float>] {
    let inner: SIMD2<Float> = size / 2 - radius
    let corners: [SIMD2<Float>] = [[1, 1], [-1, 1], [-1, -1], [1, -1]]
    var outline: [SIMD2<Float>] = []
    for (index, corner) in corners.enumerated() {
      let from = Float(index) * 90
      outline += arc(inner * corner, [radius, radius], from, from + 90)
    }
    return outline
  }

  private static func flat(_ point: SIMD2<Float>) -> SIMD3<Float> { [point.x, 0, point.y] }
}
