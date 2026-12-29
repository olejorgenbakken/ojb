import Foundation

/// 64 bytes, laid out as `Vertex` in the shader of the app.
public struct Vertex: Equatable, Sendable {
  public var position: SIMD3<Float>
  public var normal: SIMD3<Float>
  public var paint = Paint.copy
  /// Where it is in the painting of its material. That repeats for each whole number, and up is up.
  public var uv: SIMD2<Float>
  /// From -1, which is all the way to the shade of its paint, to 1, which is all light.
  public var value: Float = 0
  public var material = Material.plain
  /// How much it shines by itself, from 0 to 255.
  public var glow: UInt8 = 0
  private var unused: UInt16 = 0

  public init(_ position: SIMD3<Float>, _ normal: SIMD3<Float>, uv: SIMD2<Float> = .zero) {
    self.position = position
    self.normal = normal
    self.uv = uv
  }
}

/// Triangles, three indices each, counterclockwise or clockwise: nothing is culled.
public struct Mesh: Equatable, Sendable {
  public var vertices: [Vertex] = []
  public var indices: [UInt32] = []
  /// What it is, to ask `Preview` for a picture of it. `World` puts the name of its part in front.
  public var name = ""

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
      var moved = vertex
      (moved.position, moved.normal) = (position.xyz, normal.normalized)
      vertices.append(moved)
    }
    indices += other.indices.map { $0 + first }
  }

  /// The painting lies on it as seen from above, one for each metre.
  public mutating func add(triangle a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, normal: SIMD3<Float>) {
    let first = UInt32(vertices.count)
    vertices += [a, b, c].map { Vertex($0, normal, uv: [$0.x, $0.z]) }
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
            // The whole painting on each side, and never stretched. On the sides, up is up.
            let place = corner + normal * radius
            let (across, high) = axis == 0 ? (2, 1) : axis == 1 ? (0, 2) : (0, 1)
            let uv = SIMD2(place[across], place[high]) / max(size[across], size[high]) + 0.5
            mesh.vertices.append(Vertex(place, normal, uv: uv))
          }
        }
        let width = UInt32(count + 1)
        for i in 0..<UInt32(count) {
          for j in 0..<UInt32(count) {
            let a = first + i * width + j
            mesh.indices += [a, a + 1, a + width, a + 1, a + width + 1, a + width]
          }
        }
      }
    }
    return mesh
  }

  /// A shape turned about the y axis. Each point is (how far out, how high), from the bottom and up. A
  /// point given twice makes a sharp edge there. The painting goes once around it
  /// and once from its foot to its top.
  public static func turned(_ outline: [SIMD2<Float>], sides: Int = 12) -> Mesh {
    var mesh = Mesh()
    let ups = shares(outline.map { [$0.x, $0.y, 0] })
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
        mesh.vertices.append(
          Vertex(
            [point.x * cos(angle), point.y, point.x * sin(angle)], normal,
            uv: [Float(side) / Float(sides), ups[index]]))
      }
    }
    let height = UInt32(outline.count)
    for side in 0..<UInt32(sides) {
      for index in 0..<(height - 1) {
        let a = side * height + index
        mesh.indices += [a, a + 1, a + height, a + 1, a + height + 1, a + height]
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

/// How far along a line each of its points is, from 0 to 1.
public func shares(_ line: [SIMD3<Float>]) -> [Float] {
  var along: [Float] = [0]
  for (from, to) in zip(line, line.dropFirst()) { along.append(along[along.count - 1] + (to - from).length) }
  return along.map { $0 / max(along[along.count - 1], 1e-9) }
}

// MARK: Painting it

extension Mesh {
  /// All of it in one paint and one material. `strokes` is how many times the painting repeats, across
  /// and up. With `glow` it shines by itself, from 0 to 1.
  ///
  ///     var lamp = Mesh.ball().painted(.lamp, .lamp, glow: 1)
  ///     lamp.add(.turned(post).painted(.indigo, .iron, strokes: [1, 0.5]))
  ///     meshes = [lamp.baked()]
  public func painted(
    _ paint: Paint, _ material: Material = .plain, glow: Float = 0, strokes: SIMD2<Float> = .one
  ) -> Mesh {
    var mesh = self
    for index in vertices.indices {
      mesh.vertices[index].paint = paint
      mesh.vertices[index].material = material
      mesh.vertices[index].glow = UInt8(max(0, min(1, glow)) * 255)
      mesh.vertices[index].uv *= strokes
    }
    return mesh
  }

  /// Lighter above 0 and towards the shade below it, by where each point is and which way it turns.
  public func shaded(_ value: (Vertex) -> Float) -> Mesh {
    var mesh = self
    for index in vertices.indices { mesh.vertices[index].value += value(vertices[index]) }
    return mesh
  }

  /// Paints light into it: lighter on top, darker below, and towards the shade where something is
  /// closer than `reach`, such as in a corner or under a roof. Slow, so only for what is made once and has
  /// some hundred triangles. The shade is only as fine as the points are close.
  public func baked(reach: Float = 0.6, depth: Float = 0.8) -> Mesh {
    let corners = indices.map { vertices[Int($0)].position }
    typealias Face = (corner: SIMD3<Float>, one: SIMD3<Float>, two: SIMD3<Float>, size: Float)
    let faces = stride(from: 0, to: corners.count, by: 3).map { index -> Face in
      let (corner, one) = (corners[index], corners[index + 1] - corners[index])
      let two = corners[index + 2] - corner
      return (corner, one, two, max(one.length, two.length))
    }
    /// How near the first thing in that direction is: 1 when it touches, and 0 when nothing is in reach.
    func closeness(_ from: SIMD3<Float>, _ way: SIMD3<Float>, _ faces: [Face]) -> Float {
      var nearest = reach
      for (corner, one, two, _) in faces {
        let across = way.cross(two)
        let size = one.dot(across)
        guard abs(size) > 1e-9 else { continue }
        let away = from - corner
        let u = away.dot(across) / size
        guard u >= 0, u <= 1 else { continue }
        let up = away.cross(one)
        let v = way.dot(up) / size
        guard v >= 0, u + v <= 1 else { continue }
        let distance = two.dot(up) / size
        if distance > 0, distance < nearest { nearest = distance }
      }
      return 1 - nearest / reach
    }
    let ways = 12
    return shaded { vertex in
      let normal = vertex.normal
      let side = normal.cross(abs(normal.y) < 0.9 ? [0, 1, 0] : [1, 0, 0]).normalized
      let up = side.cross(normal)
      let near = faces.filter { ($0.corner - vertex.position).length < reach + $0.size }
      var shut: Float = 0
      for index in 0..<ways {
        // Spread evenly over the half of a ball by the golden angle, most of them straight out.
        let out = ((Float(index) + 0.5) / Float(ways)).squareRoot()
        let angle = Float(index) * 2.4
        let aside = side * (cos(angle) * out) + up * (sin(angle) * out)
        let way = aside + normal * (1 - out * out).squareRoot()
        shut += closeness(vertex.position + normal * 0.01, way, near)
      }
      return 0.12 * normal.y - depth * min(1, 1.6 * shut / Float(ways))
    }
  }
}

extension SIMD4 where Scalar == Float {
  public var xyz: SIMD3<Float> { [x, y, z] }
}
