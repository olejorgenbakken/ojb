import Driving
import Foundation
import Shapes

/// A SKETCH for #555: what the kinds of nature are built of. Each is about one metre across, with its middle at zero.
enum Wild: Int, CaseIterable {
  /// Rock that breaks straight down, two that differ, and the stones that have fallen from it.
  case cliff, buttress, talus
  /// Rock that water has worn smooth. The side to the right is the one that is seen, and it goes on into the next.
  case wave
  case boulder
  /// A bare hill of hard rock, and flat clay with the cracks in it.
  case dome, pan, cracks
  /// A dead tree, and the trunk of one that parts in many.
  case dead, fork
  /// A long crest with spurs, a hill worn round, and a tower. What has snow on it has that as another mesh, right outside.
  case ridge, ridgeSnow, hill, hillSnow, tower
  /// Where ice has opened across the way it goes.
  case crevasses
  /// Basalt, and what grows on top of it.
  case columns, columnTops
  /// A flat roof with an edge around it, a roof with teeth and its glass, and a chimney.
  case tray, teeth, glass, chimney

  /// How much further along a wave is at the top of its layer than at the bottom, where the whole is 1.
  static let slant = 0.11

  var mesh: Int { Blocks.wild + rawValue }

  static let meshes = allCases.map(\.made)
  private var made: Mesh {
    switch self {
    case .cliff: .prism(sides: 13, 0.97, rough: 0.1, seed: 4)
    case .buttress: .prism(sides: 16, 0.93, rough: 0.2, seed: 11)
    case .talus: .talus
    case .wave: .wave
    case .boulder: .boulder
    case .dome: .mound([[-0.5, 0.5], [-0.12, 0.47], [0.2, 0.37], [0.4, 0.2]], sides: 11, seed: 8)
    case .pan: .pan
    case .cracks: .cracks
    case .dead: .dead
    case .fork: .fork
    case .ridge: .ridge(isSnow: false)
    case .ridgeSnow: .ridge(isSnow: true)
    case .hill: .mound(Mesh.hillside, sides: 12, seed: 5)
    case .hillSnow: .patches(Mesh.hillside, sides: 12, seed: 5)
    case .tower: .tower
    case .crevasses: .crevasses
    case .columns: .columns(isTop: false)
    case .columnTops: .columns(isTop: true)
    case .tray: .tray
    case .teeth: .teeth(isGlass: false)
    case .glass: .teeth(isGlass: true)
    case .chimney: .chimney
    }
  }
}

extension Mesh {
  /// Flat, with its front towards `out`.
  mutating func face(_ corners: [SIMD3<Float>], out: SIMD3<Float>) {
    let across = (corners[1] - corners[0]).cross(corners[2] - corners[0])
    guard across.length > 0.000001 else { return }
    let normal = across.dot(out) < 0 ? -across.normalized : across.normalized
    for index in 2..<corners.count { add(triangle: corners[0], corners[index - 1], corners[index], normal: normal) }
  }

  /// Straight sides with clefts in them, and a flat top that is `top` as wide.
  fileprivate static func prism(sides: Int, _ top: Float, rough: Float, seed: UInt64) -> Mesh {
    var (mesh, random) = (Mesh(), SeededRandom(state: seed))
    let edge = (0..<sides).map { side -> SIMD2<Float> in
      let angle = (Float(side) + .random(in: -0.25...0.25, using: &random)) / Float(sides) * 2 * .pi
      // Nearer to a square than to a circle.
      let square = 0.5 / max(abs(cos(angle)), abs(sin(angle)))
      let out = (square * 0.5 + 0.25) * .random(in: (1 - rough)...1, using: &random) * (side % 3 == 1 ? 1 - rough : 1)
      return [cos(angle) * out, sin(angle) * out]
    }
    for (index, one) in edge.enumerated() {
      let two = edge[(index + 1) % sides]
      let (a, b) = (SIMD3(one.x, -0.5, one.y), SIMD3(two.x, -0.5, two.y))
      let (c, d) = (SIMD3(two.x * top, 0.5, two.y * top), SIMD3(one.x * top, 0.5, one.y * top))
      mesh.face([a, b, c, d], out: (a + b) * [1, 0, 1])
      mesh.face([d, c, [0, 0.5, 0]], out: [0, 1, 0])
    }
    return mesh
  }

  /// Steeper further up, with low ridges, and open at the top, where the rock stands in it.
  fileprivate static let talus: Mesh = {
    var (mesh, random) = (Mesh(), SeededRandom(state: 21))
    let sides = 14
    let out = (0..<sides).map { Float.random(in: 0.84...1, using: &random) * ($0.isMultiple(of: 2) ? 1 : 0.88) }
    func at(_ side: Int, _ row: Int) -> SIMD3<Float> {
      let (side, angle) = (side % sides, Float(side) / Float(sides) * 2 * .pi)
      let radius = [0.5 * out[side], 0.37 * (out[side] + 1) / 2, 0.27][row]
      return [cos(angle) * radius, [-0.5, -0.08, 0.5][row], sin(angle) * radius]
    }
    for side in 0..<sides { for row in 0..<2 {
      let (a, b, c, d) = (at(side, row), at(side + 1, row), at(side + 1, row + 1), at(side, row + 1))
      mesh.face([a, b, c], out: a * [1, 0, 1] + [0, 0.3, 0])
      mesh.face([a, c, d], out: a * [1, 0, 1] + [0, 0.3, 0])
    } }
    return mesh
  }()

  /// One layer of a wall. It goes in and out along it, the same at both ends, and a little further along at the top, where the next goes on.
  fileprivate static let wave: Mesh = {
    var mesh = Mesh()
    let along = 12
    func at(_ i: Int, _ up: Float) -> SIMD3<Float> {
      let v = Float(i) / Float(along), turn = (v + up * Float(Wild.slant)) * 2 * .pi
      return [0.5 - 0.085 * (1 + sin(turn)) - 0.03 * (1 + sin(2 * turn + 1)), up - 0.5, v - 0.5]
    }
    // No line is seen between two, since the ends are as if it went on.
    func normal(_ i: Int, _ up: Float) -> SIMD3<Float> {
      let normal = (at(i + 1, up) - at(i - 1, up)).cross(at(i, 1) - at(i, 0)).normalized
      return normal.x < 0 ? -normal : normal
    }
    for i in 0..<along {
      let first = UInt32(mesh.vertices.count)
      for (k, up) in [(i, Float(0)), (i + 1, 0), (i + 1, 1), (i, 1)] { mesh.vertices.append(Vertex(at(k, up), normal(k, up))) }
      mesh.indices += [0, 1, 2, 0, 2, 3].map { first + $0 }
      for up in [Float(0), 1] {
        mesh.face([at(i, up), at(i + 1, up), [-0.5, up - 0.5, at(i + 1, 0).z], [-0.5, up - 0.5, at(i, 0).z]], out: [0, up - 0.5, 0])
      }
    }
    return mesh
  }()

  fileprivate static let boulder: Mesh = {
    var random = SeededRandom(state: 31)
    let (sides, rows) = (8, [[-0.5, 0.42], [-0.1, 0.5], [0.3, 0.36]] as [SIMD2<Float>])
    let points = rows.map { row in (0..<sides).map { side -> SIMD3<Float> in
      let angle = (Float(side) + .random(in: -0.25...0.25, using: &random)) / Float(sides) * 2 * .pi, radius = row.y * .random(in: 0.82...1.04, using: &random)
      return [cos(angle) * radius, row.x + .random(in: -0.06...0.06, using: &random), sin(angle) * radius]
    } }
    var mesh = Mesh()
    for side in 0..<sides {
      let next = (side + 1) % sides
      for (low, high) in zip(points, points.dropFirst()) {
        mesh.face([low[side], low[next], high[next]], out: low[side] + high[next])
        mesh.face([low[side], high[next], high[side]], out: low[side] + high[next])
      }
      mesh.face([points[2][side], points[2][next], [0.04, 0.44, 0.02]], out: [0, 1, 0])
    }
    return mesh
  }()

  /// Each row is how high it is and how wide, and the rocks are not quite round.
  private static func rows(_ rows: [SIMD2<Float>], sides: Int, seed: UInt64) -> [[SIMD3<Float>]] {
    var random = SeededRandom(state: seed)
    let out = (0..<sides).map { _ in Float.random(in: 0.8...1, using: &random) }
    return rows.map { row in (0..<sides).map { side in
      let angle = (Float(side) + .random(in: -0.2...0.2, using: &random)) / Float(sides) * 2 * .pi, radius = row.y * out[side] * .random(in: 0.93...1, using: &random)
      return [cos(angle) * radius, row.x + (row.x > -0.5 ? .random(in: -0.03...0.03, using: &random) : 0), sin(angle) * radius]
    } }
  }

  fileprivate static let hillside: [SIMD2<Float>] = [[-0.5, 0.5], [-0.36, 0.4], [-0.02, 0.27], [0.28, 0.16], [0.44, 0.07]]

  fileprivate static func mound(_ shape: [SIMD2<Float>], sides: Int, seed: UInt64) -> Mesh {
    let points = rows(shape, sides: sides, seed: seed)
    var mesh = Mesh()
    for side in 0..<sides {
      let next = (side + 1) % sides
      for (low, high) in zip(points, points.dropFirst()) {
        mesh.face([low[side], low[next], high[next]], out: low[side] + high[next] + [0, 1, 0])
        mesh.face([low[side], high[next], high[side]], out: low[side] + high[next] + [0, 1, 0])
      }
      mesh.face([points.last![side], points.last![next], [0, 0.5, 0]], out: [0, 1, 0])
    }
    return mesh
  }

  /// Snow on the upper part of `mound`. It goes far down in some places and not at all in others.
  fileprivate static func patches(_ shape: [SIMD2<Float>], sides: Int, seed: UInt64) -> Mesh {
    let points = rows(shape, sides: sides, seed: seed).map { row in row.map { $0 * [1.012, 1, 1.012] + [0, 0.008, 0] } }
    var mesh = Mesh()
    // How many rows from the top, for each corner.
    let down: [Float] = [1.4, 0.5, 1.9, 2.3, 1.2, 0.3, 0.9, 2.1, 1.5, 0.4, 1.7, 0.8]
    func at(_ side: Int, _ row: Float) -> SIMD3<Float> {
      let from = Float(points.count - 1) - row, low = min(points.count - 2, max(0, Int(from)))
      return points[low][side] + (points[low + 1][side] - points[low][side]) * (from - Float(low))
    }
    for side in 0..<sides {
      let next = (side + 1) % sides
      mesh.face([at(side, 0), at(next, 0), [0, 0.508, 0]], out: [0, 1, 0])
      // The same triangles as the hill is made of, each as far down as the snow goes.
      for row in 0..<3 {
        let (from, a, b) = (Float(row), min(Float(row + 1), down[side]), min(Float(row + 1), down[next]))
        guard a > from || b > from else { break }
        let (one, two) = (at(side, max(from, a)), at(next, max(from, b)))
        mesh.face([one, two, at(next, from)], out: [0, 1, 0])
        mesh.face([one, at(next, from), at(side, from)], out: [0, 1, 0])
      }
    }
    return mesh
  }

  /// Flat, with an uneven edge.
  fileprivate static let pan: Mesh = {
    var (mesh, random) = (Mesh(), SeededRandom(state: 41))
    let edge = (0..<18).map { side -> SIMD3<Float> in
      let angle = Float(side) / 18 * 2 * .pi, out = Float.random(in: 0.4...0.5, using: &random)
      return [cos(angle) * out, 0, sin(angle) * out]
    }
    for (index, one) in edge.enumerated() { mesh.face([one, edge[(index + 1) % 18], .zero], out: [0, 1, 0]) }
    return mesh
  }()

  /// Lines between plates of dried clay.
  fileprivate static let cracks: Mesh = {
    var (mesh, random) = (Mesh(), SeededRandom(state: 43))
    let count = 12
    let points = (0...count).map { row in (0...count).map { column -> SIMD3<Float> in
      func off() -> Float { .random(in: -0.3...0.3, using: &random) }
      return [(Float(column) + off()) / Float(count) - 0.5, 0, (Float(row) + off()) / Float(count) - 0.5]
    } }
    func line(_ a: SIMD3<Float>, _ b: SIMD3<Float>) {
      guard max(a.length, b.length) < 0.47 else { return }
      let side = (b - a).cross([0, 1, 0]).normalized * 0.0024
      mesh.face([a - side, a + side, b + side, b - side], out: [0, 1, 0])
    }
    for row in 0..<count { for column in 0..<count {
      // As bricks lie, so that three meet and not four.
      if (row + column).isMultiple(of: 2) { line(points[row][column], points[row + 1][column]) }
      line(points[row][column], points[row][column + 1])
    } }
    return mesh
  }()

  /// A branch with four sides, thinner at its end.
  private mutating func limb(_ from: SIMD3<Float>, _ to: SIMD3<Float>, _ thick: Float, _ thin: Float) {
    let along = (to - from).normalized, across = along.cross(abs(along.x) > 0.8 ? [0, 0, 1] : [1, 0, 0]).normalized, other = along.cross(across)
    func at(_ end: SIMD3<Float>, _ side: Int, _ radius: Float) -> SIMD3<Float> {
      let angle = Float(side) / 4 * 2 * .pi
      return end + (across * cos(angle) + other * sin(angle)) * radius
    }
    for side in 0..<4 {
      let corners = [at(from, side, thick), at(from, side + 1, thick), at(to, side + 1, thin), at(to, side, thin)]
      face(corners, out: corners.reduce(.zero, +) / 4 - (from + to) / 2)
    }
  }

  fileprivate static let dead: Mesh = {
    var mesh = Mesh()
    let limbs: [(SIMD3<Float>, SIMD3<Float>, Float, Float)] = [
      ([0, -0.5, 0], [0.05, -0.18, 0.02], 0.06, 0.042), ([0.05, -0.18, 0.02], [-0.16, 0.12, 0.1], 0.036, 0.022), ([0.05, -0.18, 0.02], [0.2, 0.08, -0.08], 0.034, 0.02),
      ([-0.16, 0.12, 0.1], [-0.14, 0.4, 0.06], 0.02, 0.005), ([-0.16, 0.12, 0.1], [-0.42, 0.22, 0.2], 0.017, 0.005), ([0.2, 0.08, -0.08], [0.22, 0.5, -0.02], 0.02, 0.004),
      ([0.2, 0.08, -0.08], [0.46, 0.2, -0.22], 0.017, 0.004), ([0.1, -0.05, -0.03], [0.02, 0.2, -0.3], 0.018, 0.004), ([0.21, 0.28, -0.05], [0.36, 0.42, 0.08], 0.01, 0.003),
    ]
    for (from, to, thick, thin) in limbs { mesh.limb(from, to, thick, thin) }
    return mesh
  }()

  fileprivate static let fork: Mesh = {
    var mesh = Mesh()
    mesh.limb([0, -0.5, 0], [0.03, -0.1, 0], 0.055, 0.045)
    for (x, z) in [(-0.34, 0.1), (0.36, 0.16), (-0.06, -0.34), (0.16, 0.3)] as [(Float, Float)] { mesh.limb([0.03, -0.12, 0], [x, 0.5, z], 0.034, 0.014) }
    return mesh
  }()

  /// Uneven along the crest, with spurs and gullies down both sides. In the gullies the snow goes furthest down.
  fileprivate static func ridge(isSnow: Bool) -> Mesh {
    let crest: [Float] = [0.22, 0.44, 0.62, 0.66, 0.78, 0.86, 1, 0.8, 0.72, 0.6, 0.63, 0.42, 0.2]
    let bend: [Float] = [0, 0.03, 0.06, 0.03, 0.05, 0, -0.03, -0.04, -0.02, 0.02, 0.05, 0.03, 0]
    func at(_ i: Int, _ down: Float, _ side: Float) -> SIMD3<Float> {
      let isSpur: Float = i.isMultiple(of: 2) ? 1 : 0
      // Hollow, and steeper further up.
      let out = pow(down, 1.3) * (0.36 + 0.14 * isSpur) * (0.55 + 0.45 * crest[i])
      let away: Float = isSnow ? 0.012 : 0
      return [bend[i] + side * (out + away), (1 - down) * crest[i] - 0.5 + away, Float(i) / 12 - 0.5]
    }
    var mesh = Mesh()
    for side in [Float(-1), 1] {
      for i in 0..<12 {
        func low(_ i: Int) -> Float { i.isMultiple(of: 2) ? 0.24 : [0.62, 0.5, 0.74, 0.44, 0.58, 0.66][i / 2] }
        let steps: [(Float, Float)] = isSnow ? [(0, 0)] : [(0, 0.45), (0.45, 1)]
        for (from, to) in steps {
          let corners = [at(i, from, side), at(i + 1, from, side), at(i + 1, isSnow ? low(i + 1) : to, side), at(i, isSnow ? low(i) : to, side)]
          mesh.face([corners[0], corners[1], corners[2]], out: [side, 0.6, 0])
          mesh.face([corners[0], corners[2], corners[3]], out: [side, 0.6, 0])
        }
      }
    }
    return mesh
  }

  /// Straight up, with clefts in it, and a broken top.
  fileprivate static let tower: Mesh = {
    var (mesh, random) = (Mesh(), SeededRandom(state: 61))
    let sides = 9
    let out = (0..<sides).map { Float.random(in: 0.86...1, using: &random) * ($0 % 3 == 1 ? 0.72 : 1) }
    let tops = (0..<sides).map { _ in Float.random(in: 0.2...0.46, using: &random) }
    func at(_ side: Int, _ row: Int) -> SIMD3<Float> {
      let side = side % sides, angle = Float(side) / Float(sides) * 2 * .pi, radius = [0.5, 0.44, 0.34][row] * out[side]
      return [cos(angle) * radius, [-0.5, -0.06, tops[side]][row], sin(angle) * radius]
    }
    for side in 0..<sides {
      for row in 0..<2 {
        let corners = [at(side, row), at(side + 1, row), at(side + 1, row + 1), at(side, row + 1)]
        mesh.face([corners[0], corners[1], corners[2]], out: corners[0] * [1, 0, 1])
        mesh.face([corners[0], corners[2], corners[3]], out: corners[0] * [1, 0, 1])
      }
      mesh.face([at(side, 2), at(side + 1, 2), [0.1, 0.5, -0.06]], out: at(side, 2) * [1, 0, 1] + [0, 0.4, 0])
    }
    return mesh
  }()

  fileprivate static let crevasses: Mesh = {
    var mesh = Mesh()
    for (index, (z, from, to)) in ([(-0.42, -0.36, 0.2), (-0.2, -0.16, 0.44), (0.02, -0.44, 0.3), (0.2, -0.05, 0.47), (0.42, -0.3, 0.26)] as [(Float, Float, Float)]).enumerated() {
      let count = 5
      func at(_ i: Int, _ side: Float) -> SIMD3<Float> {
        let u = Float(i) / Float(count), x = from + (to - from) * u
        // They bend with the ice, which goes fastest in the middle.
        return [x, 0, z - 0.34 * x * x + side * 0.016 * sin(u * .pi) + 0.012 * sin(Float(i * 3 + index))]
      }
      for i in 0..<count { mesh.face([at(i, -1), at(i + 1, -1), at(i + 1, 1), at(i, 1)], out: [0, 1, 0]) }
    }
    return mesh
  }()

  /// Six sides each, side by side and not equally high.
  fileprivate static func columns(isTop: Bool) -> Mesh {
    var (mesh, random) = (Mesh(), SeededRandom(state: 71))
    let wide: Float = 0.118
    for q in -2...2 { for r in max(-2, -q - 2)...min(2, 2 - q) {
      let (x, z) = (wide * 1.5 * Float(q), wide * 3.0.squareRoot().float * (Float(r) + Float(q) / 2))
      let ring = Float(max(abs(q), abs(r), abs(q + r)))
      let top = 0.5 - ring * ring * 0.06 - Float.random(in: 0...0.09, using: &random) * (ring + 0.4) - (q + r > 1 ? 0.16 : 0)
      func at(_ side: Int, _ y: Float) -> SIMD3<Float> {
        let angle = Float(side) / 6 * 2 * .pi
        return [x + cos(angle) * wide, y, z + sin(angle) * wide]
      }
      for side in 0..<6 {
        let middle = (at(side, 0) + at(side + 1, 0)) / 2 - [x, 0, z]
        if isTop { mesh.face([at(side, top + 0.006), at(side + 1, top + 0.006), [x, top + 0.006, z]], out: [0, 1, 0]) }
        else { mesh.face([at(side, -0.5), at(side + 1, -0.5), at(side + 1, top), at(side, top)], out: middle) }
      }
    } }
    return mesh
  }

  fileprivate static let tray: Mesh = {
    var mesh = Mesh()
    let corners: [SIMD3<Float>] = [[-0.5, 0, -0.5], [0.5, 0, -0.5], [0.5, 0, 0.5], [-0.5, 0, 0.5]]
    for (index, one) in corners.enumerated() {
      let two = corners[(index + 1) % 4], out = (one + two) / 2, (up, less): (SIMD3<Float>, Float) = ([0, 0.5, 0], 0.93)
      mesh.face([one - up, two - up, two + up, one + up], out: out)
      mesh.face([one + up, two + up, two * less + up, one * less + up], out: [0, 1, 0])
      mesh.face([one * less + up, two * less + up, two * less - up * 0.4, one * less - up * 0.4], out: -out)
    }
    mesh.face(corners.map { $0 * 0.93 + [0, -0.2, 0] }, out: [0, 1, 0])
    return mesh
  }()

  /// Three, with the glass the way that is driven from.
  fileprivate static func teeth(isGlass: Bool) -> Mesh {
    var mesh = Mesh()
    for tooth in 0..<3 {
      let (from, to) = (Float(tooth) / 3 - 0.5, Float(tooth + 1) / 3 - 0.5)
      if isGlass {
        for pane in 0..<2 {
          let (left, right) = (Float(pane) / 2 - 0.46, Float(pane + 1) / 2 - 0.54)
          mesh.face([[left, -0.3, from - 0.004], [right, -0.3, from - 0.004], [right, 0.34, from - 0.004], [left, 0.34, from - 0.004]], out: [0, 0, -1])
        }
      } else {
        mesh.face([[-0.5, -0.5, from], [0.5, -0.5, from], [0.5, 0.5, from], [-0.5, 0.5, from]], out: [0, 0, -1])
        mesh.face([[-0.5, 0.5, from], [0.5, 0.5, from], [0.5, -0.5, to], [-0.5, -0.5, to]], out: [0, 1, 0.3])
        for side in [Float(-0.5), 0.5] { mesh.face([[side, -0.5, from], [side, 0.5, from], [side, -0.5, to]], out: [side, 0, 0]) }
      }
    }
    return mesh
  }

  /// Narrower upwards, with a wider ring around the top.
  fileprivate static let chimney: Mesh = {
    var mesh = Mesh()
    let rows: [SIMD2<Float>] = [[-0.5, 0.5], [0.42, 0.31], [0.43, 0.36], [0.5, 0.36], [0.5, 0.24], [0.4, 0.24]]
    func at(_ side: Int, _ row: SIMD2<Float>) -> SIMD3<Float> { [cos(Float(side) / 5 * .pi) * row.y, row.x, sin(Float(side) / 5 * .pi) * row.y] }
    for side in 0..<10 {
      for (index, (low, high)) in zip(rows, rows.dropFirst()).enumerated() {
        let middle = (at(side, [0, 1]) + at(side + 1, [0, 1])) / 2
        mesh.face([at(side, low), at(side + 1, low), at(side + 1, high), at(side, high)], out: index == 3 ? [0, 1, 0] : index == 4 ? -middle : middle)
      }
    }
    return mesh
  }()
}

extension Double {
  fileprivate var float: Float { Float(self) }
}
