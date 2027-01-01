import Driving
import Foundation
import Shapes

extension Car {
  /// Its outline from the right, with the front to the right: what is painted, what is dark on it, and its wheels.
  func side() -> (body: [[SIMD2<Float>]], dark: [[SIMD2<Float>]], wheels: [(middle: SIMD2<Float>, radius: Float)]) {
    let ofWheels: [Form] = [.tyre, .slick, .hub, .nut]
    var (body, dark) = (Pen(width: 0), Pen(width: 0))
    for piece in pieces where !ofWheels.contains(piece.form) && piece.upgrade == nil {
      let mesh = Form.meshes[piece.form.rawValue]
      let corners = mesh.vertices.map { vertex -> SIMD2<Float> in
        let at = piece.at * SIMD4(vertex.position, 1)
        return [at.z, at.y]
      }
      // What is small would only be crumbs along the edge.
      let size = corners.reduce(corners[0], pointwiseMax) - corners.reduce(corners[0], pointwiseMin)
      guard size.max() > 0.12 else { continue }
      guard piece.colour == Self.glass || piece.colour == Self.mark else {
        // All that is painted is one outline, so nothing is seen where two pieces meet.
        body.fill(Self.hull(corners))
        continue
      }
      // Only what is on the side, so that each window is one.
      for first in stride(from: 0, to: mesh.indices.count, by: 3) {
        let (a, b, c) = (Int(mesh.indices[first]), Int(mesh.indices[first + 1]), Int(mesh.indices[first + 2]))
        let normal = (piece.at * SIMD4(mesh.vertices[a].normal, 0)).xyz.normalized
        if normal.x > 0.7 { dark.fill([corners[a], corners[b], corners[c]]) }
      }
    }
    return (body.shapes, dark.shapes, mounts.wheels.filter { $0.x >= 0 }.map { ([$0.z, $0.size / 2], $0.size / 2) })
  }

  /// The smallest shape that bulges outwards around some points.
  private static func hull(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
    let sorted = points.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
    func half(_ points: some Sequence<SIMD2<Float>>) -> [SIMD2<Float>] {
      var line: [SIMD2<Float>] = []
      for point in points {
        while let last = line.last, line.count > 1 {
          let (one, two) = (last - line[line.count - 2], point - last)
          if one.x * two.y - one.y * two.x > 0 { break }
          line.removeLast()
        }
        line.append(point)
      }
      return line.dropLast()
    }
    return half(sorted) + half(sorted.reversed())
  }
}
