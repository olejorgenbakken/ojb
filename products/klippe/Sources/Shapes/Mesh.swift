import Foundation

/// 32 bytes, laid out as two `float3` in Metal.
public struct Vertex: Equatable, Sendable {
  public var position: SIMD3<Float>
  public var normal: SIMD3<Float>

  public init(_ position: SIMD3<Float>, _ normal: SIMD3<Float>) {
    self.position = position
    self.normal = normal
  }
}

/// Triangles, three indices each, counterclockwise or clockwise: nothing is culled.
public struct Mesh: Equatable, Sendable {
  public var vertices: [Vertex] = []
  public var indices: [UInt32] = []

  public init() {}

  public var triangles: Int { indices.count / 3 }

  /// A ball that holds all of it.
  public var bounds: (middle: SIMD3<Float>, radius: Float) {
    guard var low = vertices.first?.position else { return (.zero, 0) }
    var high = low
    for vertex in vertices {
      low = pointwiseMin(low, vertex.position)
      high = pointwiseMax(high, vertex.position)
    }
    return ((low + high) / 2, (high - low).length / 2)
  }

  public mutating func add(_ other: Mesh, at place: Transform = Transform()) {
    let first = UInt32(vertices.count)
    // For a scale that differs between the axes, a normal is divided by it twice.
    let (x, y, z) = (place.x.xyz, place.y.xyz, place.z.xyz)
    let (nx, ny, nz) = (x / max(x.dot(x), 1e-12), y / max(y.dot(y), 1e-12), z / max(z.dot(z), 1e-12))
    for vertex in other.vertices {
      let position = place * SIMD4(vertex.position, 1)
      let normal = nx * vertex.normal.x + ny * vertex.normal.y + nz * vertex.normal.z
      vertices.append(Vertex(position.xyz, normal.normalized))
    }
    indices += other.indices.map { $0 + first }
  }

  public mutating func add(triangle a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, normal: SIMD3<Float>) {
    let first = UInt32(vertices.count)
    vertices += [Vertex(a, normal), Vertex(b, normal), Vertex(c, normal)]
    indices += [first, first + 1, first + 2]
  }

  /// A box of one metre with its middle at 0 and rounded edges. `round` is how much of the half is
  /// rounded, from 0 to 1, and 1 is a ball. Scaling it to a long shape also stretches the rounding, so
  /// give `size` instead when that would show.
  public static func roundedBox(
    size: SIMD3<Float> = .one, radius: Float = 0.1, steps: Int = 3
  ) -> Mesh {
    let half = size / 2
    let radius = min(radius, min(half.x, min(half.y, half.z)))
    let inner = half - radius
    let count = max(1, steps) * 2 + 1
    var mesh = Mesh()
    // Each side is a grid that is bent over the edges.
    func along(_ index: Int) -> (corner: Float, angle: Float) {
      let halfway = count / 2
      return index <= halfway
        ? (-1, (Float(index) / Float(halfway) - 1) * .pi / 4)
        : (1, Float(index - halfway - 1) / Float(halfway) * .pi / 4)
    }
    for axis in 0..<3 {
      for side in [Float(-1), 1] {
        let first = UInt32(mesh.vertices.count)
        for i in 0...count {
          for j in 0...count {
            let (cu, u) = along(i)
            let (cv, v) = along(j)
            var normal = SIMD3<Float>.zero
            normal[axis] = side
            normal[(axis + 1) % 3] = tan(u)
            normal[(axis + 2) % 3] = tan(v)
            normal = normal.normalized
            var corner = SIMD3<Float>.zero
            corner[axis] = side * inner[axis]
            corner[(axis + 1) % 3] = cu * inner[(axis + 1) % 3]
            corner[(axis + 2) % 3] = cv * inner[(axis + 2) % 3]
            mesh.vertices.append(Vertex(corner + normal * radius, normal))
          }
        }
        let width = UInt32(count + 1)
        for i in 0..<UInt32(count) {
          // With sharp edges, the squares that are bent over them have no size.
          for j in 0..<UInt32(count) where radius > 0 || (i == count / 2 && j == count / 2) {
            let a = first + i * width + j
            mesh.indices += [a, a + 1, a + width, a + 1, a + width + 1, a + width]
          }
        }
      }
    }
    return mesh
  }

  /// A box of one metre with each edge and corner cut straight off. Every side is flat.
  public static func cut(_ edge: Float = 0.08) -> Mesh {
    let (half, inner) = (Float(0.5), 0.5 - edge)
    var mesh = Mesh()
    func square(_ corners: [SIMD3<Float>]) {
      let normal = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized
      let out = normal.dot(corners[0]) < 0 ? -normal : normal
      // Bent a little, so that a light runs over a side when the car is turned.
      func bent(_ at: SIMD3<Float>) -> SIMD3<Float> { (out + (at - out * at.dot(out)) * 0.55).normalized }
      for index in 2..<corners.count {
        let first = UInt32(mesh.vertices.count)
        mesh.vertices += [corners[0], corners[index - 1], corners[index]].map { Vertex($0, bent($0)) }
        mesh.indices += [first, first + 1, first + 2]
      }
    }
    func point(_ axis: Int, _ far: Float, _ one: Float, _ two: Float) -> SIMD3<Float> {
      var at = SIMD3<Float>.zero
      at[axis] = far
      at[(axis + 1) % 3] = one
      at[(axis + 2) % 3] = two
      return at
    }
    for axis in 0..<3 {
      for side in [Float(-1), 1] {
        square([(-1, -1), (1, -1), (1, 1), (-1, 1)].map { point(axis, side * half, $0.0 * inner, $0.1 * inner) })
        for other in [Float(-1), 1] {
          square([
            point(axis, side * half, other * inner, -inner), point(axis, side * half, other * inner, inner),
            point(axis, side * inner, other * half, inner), point(axis, side * inner, other * half, -inner),
          ])
          for last in [Float(-1), 1] where axis == 0 {
            square([
              [side * half, other * inner, last * inner], [side * inner, other * half, last * inner], [side * inner, other * inner, last * half],
            ])
          }
        }
      }
    }
    return mesh
  }

  /// A shape turned about the y axis. Each point is (how far out, how high), from the bottom and up. A
  /// point given twice makes a sharp edge there.
  public static func turned(_ outline: [SIMD2<Float>], sides: Int = 12) -> Mesh {
    var mesh = Mesh()
    for side in 0...sides {
      let angle = Float(side) / Float(sides) * 2 * .pi
      for index in outline.indices {
        // Across a sharp edge, only the line on this side counts.
        let before = index > 0 && outline[index - 1] != outline[index] ? outline[index - 1] : outline[index]
        let after =
          index + 1 < outline.count && outline[index + 1] != outline[index]
          ? outline[index + 1] : outline[index]
        let along = after - before
        let normal = SIMD3(along.y * cos(angle), -along.x, along.y * sin(angle)).normalized
        let point = outline[index]
        mesh.vertices.append(Vertex([point.x * cos(angle), point.y, point.x * sin(angle)], normal))
      }
    }
    let height = UInt32(outline.count)
    for side in 0..<UInt32(sides) {
      for index in 0..<(height - 1) {
        let a = side * height + index
        let (low, high) = (outline[Int(index)], outline[Int(index) + 1])
        // None without an area: along a sharp edge, and where the outline meets the middle.
        guard low != high else { continue }
        if low.x != 0 { mesh.indices += [a, a + 1, a + height] }
        if high.x != 0 { mesh.indices += [a + 1, a + height + 1, a + height] }
      }
    }
    return mesh
  }

  /// A ball with a radius of one half.
  public static func ball(sides: Int = 12) -> Mesh {
    turned(
      (0...max(3, sides / 2)).map { step in
        let angle = (Float(step) / Float(max(3, sides / 2)) - 0.5) * .pi
        return [max(0, cos(angle)) / 2, sin(angle) / 2]
      }, sides: sides)
  }
}

extension SIMD4 where Scalar == Float {
  public var xyz: SIMD3<Float> { [x, y, z] }
}
