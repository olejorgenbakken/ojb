import Driving
import Foundation
import Shapes

/// What the biomes are built of besides boxes and stones. Each is about one metre across, with its middle at zero.
enum Scenery: Int, CaseIterable {
  case post, trunk, crown, bush, spruce, dune, mountain, snow, hull, gable, window
  case gore, kite, crystal, panes, hoop, crater, ball, puff
  /// Trees, each with the shape of its kind, and the marks on a birch.
  case fir, pine, birch, beech, aspen, bole, marks
  /// Some simple trees in one, for where nobody sees one of them by itself, and the trunks of all but the first.
  case firs, pines, birches, beeches, aspens, boles

  /// Where it is among the meshes of `Blocks`.
  var mesh: Int { Blocks.scenery + rawValue }

  static let meshes = allCases.map(\.made)
  private var made: Mesh {
    switch self {
    case .post: .turned([[0.5, -0.5], [0.5, 0.5], [0.5, 0.5], [0, 0.5]], sides: 8)
    case .trunk: .turned([[0.55, -0.5], [0.42, -0.4], [0.36, 0.5]], sides: 7)
    case .crown: .crown(3)
    case .bush: .crown(8)
    case .spruce: .turned([[0.7, 0], [1, 0.02], [0.45, 0.4], [0.78, 0.4], [0.32, 0.7], [0.55, 0.7], [0.01, 1]].map { $0 * 0.5 + [0, -0.25] }, sides: 7)
    case .dune: .dune
    case .mountain: .mountain(isSnow: false)
    case .snow: .mountain(isSnow: true)
    case .hull: .hull
    case .gable: .gable
    case .window: .roundedBox(radius: 0, steps: 1)
    case .gore: .gore
    case .kite: .kite
    case .crystal: .turned([[0.3, -0.5], [0.5, 0.12], [0.5, 0.12], [0, 0.5]], sides: 6).faceted
    case .panes: .panes
    case .hoop: .hoop
    case .crater: .turned([[0.5, -0.5], [0.4, 0.42], [0.36, 0.5], [0.31, 0.3], [0.24, -0.34], [0, -0.42]], sides: 14).faceted
    case .ball: .ball(sides: 20)
    // Soft, as nothing that is made of stone.
    case .puff: .ball(sides: 10)
    case .fir: .fir
    case .pine: .leaves([([0.02, 0.26, 0], [0.34, 0.24, 0.33]), ([-0.24, 0.02, 0.1], [0.26, 0.17, 0.24]), ([0.24, -0.16, -0.1], [0.25, 0.18, 0.27])], 5)
    case .birch: .leaves(
      [([0, 0.3, 0], [0.2, 0.2, 0.2]), ([0.14, 0.05, 0.08], [0.28, 0.22, 0.28]), ([-0.18, -0.08, -0.06], [0.27, 0.22, 0.28]), ([0.06, -0.28, 0.02], [0.3, 0.2, 0.3])], 9)
    case .beech: .leaves(
      [([0, 0.26, 0], [0.34, 0.24, 0.34]), ([0.26, 0.02, 0.1], [0.27, 0.2, 0.3]), ([-0.26, 0.04, -0.04], [0.27, 0.22, 0.32]), ([-0.08, -0.22, 0.2], [0.3, 0.18, 0.28]),
        ([0.1, -0.24, -0.2], [0.3, 0.18, 0.26])], 14)
    case .aspen: .leaves([([0, 0.27, 0], [0.3, 0.23, 0.3]), ([0.1, -0.02, -0.08], [0.36, 0.23, 0.36]), ([-0.08, -0.28, 0.08], [0.34, 0.2, 0.34])], 21)
    case .bole: .turned([[0.62, -0.5], [0.44, -0.4], [0.3, 0.5]], sides: 6)
    case .marks: .marks
    case .firs: .grove(of: .spruce)
    case .pines: .grove(of: .pine)
    case .birches: .grove(of: .birch)
    case .beeches: .grove(of: .beech)
    case .aspens: .grove(of: .aspen)
    case .boles: .boles
    }
  }
}

extension Mesh {
  /// The same with every side flat.
  fileprivate var faceted: Mesh {
    var mesh = Mesh()
    for first in stride(from: 0, to: indices.count, by: 3) {
      let corners = (0..<3).map { vertices[Int(indices[first + $0])] }
      let out = corners.reduce(SIMD3<Float>.zero) { $0 + $1.normal }
      guard (corners[1].position - corners[0].position).cross(corners[2].position - corners[0].position).length > 0.0001 else { continue }
      mesh.add(corners.map(\.position), out: out)
    }
    return mesh
  }

  /// One of the eight pieces that a balloon is sewn from. It is only as large as its part of the balloon.
  fileprivate static let gore: Mesh = {
    let outline: [SIMD2<Float>] = [[0.07, -0.5], [0.24, -0.3], [0.42, -0.05], [0.5, 0.15], [0.44, 0.34], [0.26, 0.46], [0, 0.5]]
    func at(_ point: SIMD2<Float>, _ side: Float) -> SIMD3<Float> { [sin(side * .pi / 8) * point.x, point.y, -cos(side * .pi / 8) * point.x] }
    var mesh = Mesh()
    for (low, high) in zip(outline, outline.dropFirst()) {
      let corners = [at(low, -1), at(low, 1), at(high, 1), at(high, -1)]
      mesh.add(high.x > 0 ? corners : Array(corners.dropLast()), out: at(low, 0) + at(high, 0))
    }
    return mesh
  }()

  /// Two sticks and a cloth, with its front the way that is driven from.
  fileprivate static let kite: Mesh = {
    let (top, bottom, middle): (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>) = ([0, 0.5, 0], [0, -0.5, 0], [0, 0.18, -0.5])
    var mesh = Mesh()
    for side in [Float(-0.4), 0.4] {
      for end in [top, bottom] {
        for out in [Float(-1), 1] { mesh.add([end, [side, 0.18, 0], middle], out: [side, 0, out * 2]) }
      }
    }
    return mesh
  }()

  /// The windows of a high house where somebody is home. The front is the way that is driven from.
  fileprivate static let panes: Mesh = {
    var (mesh, random) = (Mesh(), SeededRandom(state: 5))
    for row in 0..<9 {
      for column in 0..<5 where Double.random(in: 0...1, using: &random) < 0.42 {
        let (x, y) = (Float(column) / 5 - 0.4, Float(row) / 9 - 0.444)
        mesh.add([[x - 0.065, y - 0.034, 0], [x + 0.065, y - 0.034, 0], [x + 0.065, y + 0.034, 0], [x - 0.065, y + 0.034, 0]], out: [0, 0, -1])
      }
    }
    return mesh
  }()

  /// A flat ring, with its front the way that is driven from.
  fileprivate static let hoop: Mesh = {
    var mesh = Mesh()
    for side in 0..<16 {
      let (from, to) = (Float(side) / 8 * .pi, Float(side + 1) / 8 * .pi)
      let (one, two): (SIMD3<Float>, SIMD3<Float>) = ([cos(from) / 2, sin(from) / 2, 0], [cos(to) / 2, sin(to) / 2, 0])
      mesh.add([one, two, two * 0.8, one * 0.8], out: [0, 0, -1])
    }
    return mesh
  }()

  /// Branches that hang in tiers with uneven ends.
  fileprivate static let fir: Mesh = {
    var (mesh, random) = (Mesh(), SeededRandom(state: 77))
    let (tiers, sides) = (5, 7)
    for tier in 0..<tiers {
      let share = Float(tier) / Float(tiers), low = share * 0.93 - 0.5, start = Float.random(in: 0...1, using: &random)
      let top: Float = tier == tiers - 1 ? 0.5 : low + 1.75 / Float(tiers)
      let edge = (0..<sides).map { side -> SIMD3<Float> in
        let angle = (Float(side) + start) / Float(sides) * 2 * .pi, isLong = side.isMultiple(of: 2)
        let out = 0.5 * pow(1 - share, 0.85) * Float.random(in: isLong ? 0.9...1 : 0.66...0.8, using: &random)
        return [cos(angle) * out, low + (isLong ? 0 : 0.03), sin(angle) * out]
      }
      for side in 0..<sides {
        let (a, b) = (edge[side], edge[(side + 1) % sides])
        mesh.add([a, b, [0, top, 0]], out: (a + b) * [1, 0, 1] + [0, 0.3, 0])
        if tier == 0 { mesh.add([a, b, [0, low + 0.05, 0]], out: [0, -1, 0]) }
      }
    }
    return mesh
  }()

  /// Lumps of leaves, each an uneven ball with twenty flat sides.
  fileprivate static func leaves(_ lumps: [(at: SIMD3<Float>, size: SIMD3<Float>)], _ seed: UInt64) -> Mesh {
    var mesh = Mesh()
    mesh.addLeaves(lumps, seed)
    return mesh
  }

  fileprivate mutating func addLeaves(_ lumps: [(at: SIMD3<Float>, size: SIMD3<Float>)], _ seed: UInt64) {
    let t: Float = 1.618
    let corners: [SIMD3<Float>] = [
      [-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t], [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1],
    ]
    let faces = [
      [0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2],
      [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
    ]
    var random = SeededRandom(state: seed)
    for lump in lumps {
      let points = corners.map { corner -> SIMD3<Float> in
        let point = lump.at + corner.normalized * lump.size * Float.random(in: 0.8...1.12, using: &random)
        return [max(-0.5, min(0.5, point.x)), max(-0.5, min(0.5, point.y)), max(-0.5, min(0.5, point.z))]
      }
      for face in faces { add(face.map { points[$0] }, out: points[face[0]] + points[face[1]] + points[face[2]] - lump.at * 3) }
    }
  }

  /// Where the trees of a grove stand, and how high each is.
  fileprivate static func places(_ across: Int, _ along: Int, _ seed: UInt64) -> [(at: SIMD2<Float>, high: Float)] {
    var random = SeededRandom(state: seed)
    return (0..<across * along).map { index in
      let middle = SIMD2((Float(index % across) + 0.5) / Float(across), (Float(index / across) + 0.5) / Float(along)) - 0.5
      let off = SIMD2(Float.random(in: -0.09...0.09, using: &random), Float.random(in: -0.09...0.09, using: &random))
      return (middle + off, .random(in: 0.76...1, using: &random))
    }
  }

  /// As high as its highest tree, with the ground at the bottom.
  fileprivate static func grove(of kind: Woods.Kind) -> Mesh {
    var mesh = Mesh()
    let (from, wide) = (Float(kind.crown.from), Float(kind.crown.wide / Woods.Grove.wide))
    var random = SeededRandom(state: 31)
    /// Five corners around a tree, up to so much nearer to it or further out than `out`.
    func ring(_ at: SIMD2<Float>, _ high: Float, _ out: Float, uneven: Float = 0) -> [SIMD3<Float>] {
      let start = Float.random(in: 0...1, using: &random)
      return (0..<5).map { side in
        let (angle, out) = ((Float(side) + start) / 5 * 2 * .pi, out * .random(in: 1 - uneven...1 + uneven, using: &random))
        return [at.x + cos(angle) * out, high - 0.5, at.y + sin(angle) * out]
      }
    }
    func close(_ ring: [SIMD3<Float>], _ at: SIMD2<Float>, _ high: Float, up: Float) {
      let end: SIMD3<Float> = [at.x, high - 0.5, at.y]
      for side in 0..<5 { mesh.add([ring[side], ring[(side + 1) % 5], end], out: (ring[side] + ring[(side + 1) % 5]) / 2 - [at.x, ring[side].y - up, at.y]) }
    }
    guard kind == .spruce else {
      for (index, tree) in places(2, 2, 6).enumerated() {
        let (high, low) = (tree.high * (1 - from), from * tree.high), turn = Float(index) * 1.9
        let top = tree.at + SIMD2(cos(turn), sin(turn)) * wide * 0.1
        let wider = ring(tree.at, low + 0.32 * high, wide * 0.47, uneven: 0.12)
        // Turned half a side, so that the corners of one are between those of the other.
        let narrower = wider.indices.map { side -> SIMD3<Float> in
          let middle = (wider[side] + wider[(side + 1) % 5]) / 2 - [tree.at.x, 0, tree.at.y]
          return [top.x + middle.x * 0.92, low + 0.76 * high - 0.5, top.y + middle.z * 0.92]
        }
        close(wider, tree.at, low, up: -1)
        close(narrower, top, low + high, up: 1)
        for side in 0..<5 {
          let (a, b, c, d) = (wider[side], wider[(side + 1) % 5], narrower[side], narrower[(side + 1) % 5]), middle: SIMD3<Float> = [tree.at.x, low + 0.5 * high - 0.5, tree.at.y]
          mesh.add([a, b, c], out: (a + b + c) / 3 - middle)
          mesh.add([c, b, d], out: (b + c + d) / 3 - middle)
        }
      }
      return mesh
    }
    for tree in places(3, 3, 4) {
      close(ring(tree.at, from * tree.high, wide / 2), tree.at, 0.66 * tree.high, up: 1)
      close(ring(tree.at, 0.44 * tree.high, wide * 0.32), tree.at, tree.high, up: 1)
    }
    return mesh
  }

  /// Under every grove with four trees. They go some way down, since the ground can slope.
  fileprivate static let boles: Mesh = {
    var mesh = Mesh()
    for tree in places(2, 2, 6) {
      let edge = (0..<3).map { side -> SIMD3<Float> in [tree.at.x + cos(Float(side) * 2.1) * 0.014, 0, tree.at.y + sin(Float(side) * 2.1) * 0.014] }
      for side in 0..<3 {
        let (a, b) = (edge[side], edge[(side + 1) % 3])
        mesh.add([a - [0, 0.7, 0], b - [0, 0.7, 0], b + [0, tree.high * 0.66 - 0.5, 0], a + [0, tree.high * 0.66 - 0.5, 0]], out: a + b - [tree.at.x, 0, tree.at.y] * 2)
      }
    }
    return mesh
  }()

  /// The dark marks on the bark of a birch, right outside `bole`.
  fileprivate static let marks: Mesh = {
    var mesh = Mesh()
    for index in 0..<9 {
      let (angle, up) = (Float(index) * 2.4, Float(index) / 9 * 0.86 - 0.36), radius: Float = 0.47 - (up + 0.4) * 0.155
      func point(_ turn: Float, _ y: Float) -> SIMD3<Float> { [cos(angle + turn) * radius, y, sin(angle + turn) * radius] }
      let high: Float = index.isMultiple(of: 3) ? 0.03 : 0.014
      mesh.add([point(-0.5, up), point(0.5, up), point(0.5, up + high), point(-0.5, up + high)], out: [cos(angle), 0, sin(angle)])
    }
    return mesh
  }()

  /// Flat, with its front towards `out`.
  fileprivate mutating func add(_ corners: [SIMD3<Float>], out: SIMD3<Float>) {
    var normal = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized
    if normal.dot(out) < 0 { normal = -normal }
    for index in 2..<corners.count { add(triangle: corners[0], corners[index - 1], corners[index], normal: normal) }
  }

  /// A hill of sand with one long crest that winds, and steep on one side.
  fileprivate static let dune: Mesh = {
    var mesh = Mesh()
    let (across, along) = (7, 9)
    func point(_ i: Int, _ j: Int) -> SIMD3<Float> {
      let (u, v) = (Float(i) / Float(across), Float(j) / Float(along))
      let crest = 0.62 + 0.13 * sin(v * 7)
      let up = u < crest ? pow(u / crest, 1.5) : pow(max(0, (1 - u) / (1 - crest)), 1.15)
      let end = pow(max(0, sin(v * .pi)), 0.7) * (0.85 + 0.15 * sin(v * 9))
      return [u - 0.5, up * end - 0.5, v - 0.5]
    }
    for i in 0..<across {
      // Smooth along the crest, and sharp over it.
      func normal(_ j: Int, _ k: Int) -> SIMD3<Float> {
        let normal = (point(k, min(along, j + 1)) - point(k, max(0, j - 1))).cross(point(i + 1, j) - point(i, j)).normalized
        return normal.y < 0 ? -normal : normal
      }
      for j in 0..<along {
        let first = UInt32(mesh.vertices.count)
        for (k, l) in [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)] { mesh.vertices.append(Vertex(point(k, l), normal(l, k))) }
        mesh.indices += [0, 1, 2, 0, 2, 3].map { first + $0 }
      }
    }
    return mesh
  }()

  /// Steep, with nine uneven ridges. The snow is another mesh, a little outside the rock.
  fileprivate static func mountain(isSnow: Bool) -> Mesh {
    let out: [Float] = [0.5, 0.36, 0.47, 0.34, 0.5, 0.38, 0.46, 0.33, 0.44]
    let edge: [Float] = [0.4, 0.62, 0.45, 0.7, 0.38, 0.6, 0.48, 0.66, 0.5]
    func at(_ side: Int, _ high: Float) -> SIMD3<Float> {
      let side = side % out.count
      let angle = Float(side) / Float(out.count) * 2 * .pi
      let inwards = side.isMultiple(of: 2) ? 1 : 1 - 0.25 * sin(high * .pi)
      let radius: Float = pow(1 - high, 1.35) * out[side] * inwards + (isSnow ? 0.012 : 0)
      return [cos(angle) * radius + 0.05 * high, high - 0.5, sin(angle) * radius]
    }
    var mesh = Mesh()
    for side in out.indices {
      let next = side + 1
      var (left, right) = (at(side, isSnow ? edge[side] : 0), at(next, isSnow ? edge[next % out.count] : 0))
      let away = left * [1, 0, 1] + right * [1, 0, 1] + [0, 0.4, 0]
      for high in isSnow ? [Float(0.8)] : [0.3, 0.65] {
        mesh.add([left, right, at(next, high), at(side, high)], out: away)
        (left, right) = (at(side, high), at(next, high))
      }
      mesh.add([left, right, [0.05, isSnow ? 0.506 : 0.5, 0]], out: away)
    }
    return mesh
  }

  /// A flat boat, pointed ahead and narrower at the bottom.
  fileprivate static let hull: Mesh = {
    let edge: [SIMD2<Float>] = [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.3], [0.25, 0.5], [-0.25, 0.5], [-0.5, 0.3]]
    var mesh = Mesh()
    for (index, one) in edge.enumerated() {
      let two = edge[(index + 1) % edge.count]
      let (left, right): (SIMD3<Float>, SIMD3<Float>) = ([one.x, 0.5, one.y], [two.x, 0.5, two.y])
      let down: SIMD3<Float> = [0.8, -1, 0.8]
      mesh.add([left, right, right * down, left * down], out: (left + right) * [1, 0, 1])
      mesh.add([left, right, [0, 0.5, 0]], out: [0, 1, 0])
    }
    return mesh
  }()

  /// A roof with its ridge along the road, and its two ends.
  fileprivate static let gable: Mesh = {
    var mesh = Mesh()
    for side in [Float(-0.5), 0.5] {
      mesh.add([[side, -0.5, -0.5], [0, 0.5, -0.5], [0, 0.5, 0.5], [side, -0.5, 0.5]], out: [side, 0.5, 0])
      mesh.add([[-0.46, -0.5, side * 0.96], [0.46, -0.5, side * 0.96], [0, 0.44, side * 0.96]], out: [0, 0, side])
    }
    return mesh
  }()

  /// Leaves, with flat sides. Each row is how high it is, and how wide.
  fileprivate static func crown(
    _ seed: UInt64, sides: Int = 7, rows: [SIMD2<Float>] = [[-0.42, 0.2], [-0.2, 0.46], [0.1, 0.5], [0.34, 0.34]]
  ) -> Mesh {
    var random = SeededRandom(state: seed)
    let points = rows.map { row in
      (0..<sides).map { side -> SIMD3<Float> in
        let angle = (Float(side) + .random(in: -0.2...0.2, using: &random)) / Float(sides) * 2 * .pi
        let radius = row.y * .random(in: 0.84...1.08, using: &random)
        return [cos(angle) * radius, row.x + .random(in: -0.05...0.05, using: &random), sin(angle) * radius]
      }
    }
    var mesh = Mesh()
    for side in 0..<sides {
      let next = (side + 1) % sides
      for (low, high) in zip(points, points.dropFirst()) {
        mesh.add([low[side], low[next], high[next]], out: low[side] + high[next])
        mesh.add([low[side], high[next], high[side]], out: low[side] + high[next])
      }
      mesh.add([points[0][side], points[0][next], [0, -0.5, 0]], out: [0, -1, 0])
      mesh.add([points[rows.count - 1][side], points[rows.count - 1][next], [0, 0.5, 0]], out: [0, 1, 0])
    }
    return mesh
  }
}
