import Foundation
import Shapes

/// Rows of points that are joined into a surface with soft normals. The normals are found before it is
/// cut into pieces, so no seam shows between them.
struct Surface {
  private let points: [SIMD3<Float>]
  private let normals: [SIMD3<Float>]
  private let across: Int
  private let isClosed: Bool

  /// Every row has as many points. In a closed surface, the last point of a row meets the first.
  init(_ rows: [[SIMD3<Float>]], isClosed: Bool = false) {
    let across = rows.first?.count ?? 0
    var normals: [SIMD3<Float>] = []
    for row in rows.indices {
      for column in 0..<across {
        let before = isClosed ? (column + across - 1) % across : max(0, column - 1)
        let after = isClosed ? (column + 1) % across : min(across - 1, column + 1)
        let side = rows[row][after] - rows[row][before]
        let along = rows[min(rows.count - 1, row + 1)][column] - rows[max(0, row - 1)][column]
        let normal = along.cross(side)
        normals.append(normal.length > 1e-6 ? normal.normalized : [0, 1, 0])
      }
    }
    points = rows.flatMap { $0 }
    self.normals = normals
    self.across = across
    self.isClosed = isClosed
  }

  /// The part between two rows, without the squares that `isHidden` for all four corners. `paint` gives
  /// each point its paint and its place in the painting, from its row and its column.
  func mesh(
    rows: Range<Int>, isHidden: (Int) -> Bool = { _ in false },
    paint: (Int, Int, inout Vertex) -> Void
  ) -> Mesh {
    var mesh = Mesh()
    var used: [Int: UInt32] = [:]
    func corner(_ index: Int) -> UInt32 {
      if let known = used[index] { return known }
      let new = UInt32(mesh.vertices.count)
      var vertex = Vertex(points[index], normals[index])
      paint(index / across, index % across, &vertex)
      mesh.vertices.append(vertex)
      used[index] = new
      return new
    }
    for row in rows {
      for column in 0..<(isClosed ? across : across - 1) {
        let (a, b) = (row * across + column, row * across + (column + 1) % across)
        let (c, d) = (a + across, b + across)
        if [a, b, c, d].allSatisfy(isHidden) { continue }
        for index in [a, b, c, b, d, c] { mesh.indices.append(corner(index)) }
      }
    }
    return mesh
  }
}

/// Soft hills from 0 to 1, about one metre apart, and always the same at the same place.
func hills(_ place: SIMD2<Float>) -> Float {
  func height(_ x: Float, _ y: Float) -> Float {
    var mixed = UInt32(bitPattern: Int32(x)) &* 0x9E37_79B1 ^ UInt32(bitPattern: Int32(y)) &* 0x85EB_CA77
    mixed = (mixed ^ (mixed >> 15)) &* 0x2C1B_3C6D
    mixed = (mixed ^ (mixed >> 12)) &* 0x297A_2D39
    return Float((mixed ^ (mixed >> 15)) >> 8) / Float(1 << 24)
  }
  let (x, y) = (place.x.rounded(.down), place.y.rounded(.down))
  let (u, v) = (smooth(place.x - x), smooth(place.y - y))
  let near = height(x, y) + (height(x + 1, y) - height(x, y)) * u
  let far = height(x, y + 1) + (height(x + 1, y + 1) - height(x, y + 1)) * u
  return near + (far - near) * v
}

/// From 0 to 1 with a soft start and end.
func smooth(_ share: Float) -> Float {
  let share = max(0, min(1, share))
  return share * share * (3 - 2 * share)
}

/// The height at a place on a line through points that are in order: (where, how high).
func level(at place: Float, on line: [SIMD2<Float>]) -> Float {
  guard let next = line.firstIndex(where: { $0.x > place }) else { return line.last?.y ?? 0 }
  guard next > 0 else { return line[next].y }
  let (from, to) = (line[next - 1], line[next])
  return from.y + (to.y - from.y) * (place - from.x) / (to.x - from.x)
}
