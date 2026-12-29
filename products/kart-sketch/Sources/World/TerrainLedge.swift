import Driving
import Foundation
import Shapes

/// A floor: snow on top of a pillar of rock. The snow is flat right out to the edges, since that is
/// where the rules say it holds. All that is round is outside of them.
struct Ledge {
  private(set) var snow = Mesh()
  /// What says where to jump: the last metre of the floor, and two poles where it begins.
  private(set) var signs = Mesh()
  /// The fast side of a bend.
  private(set) var polished = Mesh()
  private(set) var rock = Mesh()
  /// The middle of the lamps on the poles.
  private(set) var knobs: [SIMD3<Float>] = []

  /// The radius of a lamp.
  static let knob: Float = 0.3
  /// How far it is from one seam in the quilt to the next.
  private static let quilt = 5.0
  private static let band = 1.0
  /// A place on the edge, and which way is out from it.
  private struct Point {
    var x: Double
    var z: Double
    var out: SIMD2<Double>
  }
  /// How far out and up each line around the snow is, and how much a bank on the outside of a bend adds.
  private static let lip: [(place: SIMD2<Float>, bank: SIMD2<Float>)] = [
    ([0, 0], [0, 0]), ([0.1, -0.03], [0.45, 0.3]), ([0.18, -0.12], [0.85, 0.85]),
    ([0.2, -0.3], [1.3, 1.05]), ([0.17, -0.55], [1.6, 0.6]), ([0, -0.75], [1.6, 0.1]),
    ([-0.5, -0.7], [1.2, 0]),
  ]
  /// The same for the rock, from the top and down.
  private static let sides: [SIMD2<Float>] = [
    [-0.25, -0.4], [-0.1, -0.9], [-0.1, -3.1], [-0.3, -3.6], [-0.95, -3.8], [-0.8, -4.3], [-0.75, -7.6],
    [-1, -8.2], [-1.5, -8.4], [-1.3, -9], [-0.6, -14], [2, -19], [4, -25],
  ]

  /// Which rows of `sides` each fold of rock goes between.
  private static let folds = [0..<4, 4..<8, 8..<10, 10..<12]

  init(_ floor: Box, track: Track, path: Path, hasPoles: Bool) {
    let half = floor.size.x / 2
    let (left, right) = (floor.centre.x - half, floor.centre.x + half)
    let count = max(2, Int(floor.size.z / 2))
    let rows = (0...count).map { floor.start + (floor.size.z - Self.band) * Double($0) / Double(count) }
    func place(_ x: Double, _ z: Double) -> SIMD3<Float> { path.place([x, floor.top, z]) }
    func add(_ from: Double, _ to: Double, _ near: Double, _ far: Double, to mesh: inout Mesh) {
      let corners = [place(from, near), place(to, near), place(to, far), place(from, far)]
      let first = UInt32(mesh.vertices.count)
      let around = [(from, near), (to, near), (to, far), (from, far)]
      mesh.vertices += zip(corners, around).map { corner, at in
        // One picture is as wide as the floor, so that each seam bows from side to side.
        let uv = SIMD2((at.0 - left) / floor.size.x, at.1 / Self.quilt)
        return Vertex(corner, [0, 1, 0], uv: SIMD2<Float>(uv))
      }
      mesh.indices += [first, first + 1, first + 2, first, first + 2, first + 3]
    }

    for (near, far) in zip(rows, rows.dropFirst()) {
      let curvature = track.curvature(at: (near + far) / 2)
      guard abs(curvature) > 0.004 else {
        add(left, right, near, far, to: &snow)
        continue
      }
      // Three stripes in the third of the floor where the sled gains speed.
      let inside = curvature > 0 ? 1.0 : -1.0
      let lines = [-1, 0.36, 0.48, 0.58, 0.7, 0.8, 0.92, 1].map { floor.centre.x + $0 * half * inside }
      for index in 0..<(lines.count - 1) {
        if index % 2 == 0 {
          add(lines[index], lines[index + 1], near, far, to: &snow)
        } else {
          add(lines[index], lines[index + 1], near, far, to: &polished)
        }
      }
    }
    snow = snow.painted(.snow, .snow)
    polished = polished.painted(.ice, .ice)
    add(left, right, floor.end - Self.band, floor.end, to: &signs)
    for index in signs.vertices.indices {
      // One stitch for each 0.88 across, and once along.
      signs.vertices[index].uv = [
        signs.vertices[index].uv.x * Float((floor.size.x / 0.88).rounded()), index < 2 ? 0 : 1,
      ]
    }
    signs = signs.painted(.copy, .hem)

    // Around the floor, with which way is out. The corners turn in three steps.
    var around: [Point] = []
    func turn(_ x: Double, _ z: Double, _ outs: [SIMD2<Double>]) {
      around += outs.map { Point(x: x, z: z, out: $0) }
    }
    let turned = 0.5.squareRoot()
    let across = (1..<6).map { left + floor.size.x * Double($0) / 6 }
    turn(left, floor.start, [[0, -1], [-turned, -turned], [-1, 0]])
    for z in rows.dropFirst() { turn(left, z, [[-1, 0]]) }
    turn(left, floor.end, [[-1, 0], [-turned, turned], [0, 1]])
    for x in across { turn(x, floor.end, [[0, 1]]) }
    turn(right, floor.end, [[0, 1], [turned, turned], [1, 0]])
    for z in rows.dropFirst().reversed() { turn(right, z, [[1, 0]]) }
    turn(right, floor.start, [[1, 0], [turned, -turned], [0, -1]])
    for x in across.reversed() { turn(x, floor.start, [[0, -1]]) }

    /// How much of a bank there is: only on the outside of a bend.
    func bank(_ point: Point) -> Float {
      max(0, min(1, Float(-track.curvature(at: point.z) * point.out.x) * 80))
    }
    func line(_ line: (place: SIMD2<Float>, bank: SIMD2<Float>), uneven: Float) -> [SIMD3<Float>] {
      around.map { point in
        let bank = bank(point)
        let world = path.place([point.x, 0, point.z])
        let hill = hills(SIMD2(world.x, world.z) / 5 + (line.place.y / 4.5).rounded()) - 0.5
        // The snow is thicker some places, and the rock stands in blocks that go in and out.
        let block = smooth(0.5 + hill * 2.6) - 0.5
        let isSnow = uneven == 0
        let out = Double(line.place.x + bank * line.bank.x + (isSnow ? 0 : block * uneven))
        let up = line.place.y + bank * line.bank.y + (isSnow && line.place.y < -0.4 ? hill * 0.7 : 0)
        // Nothing hangs out over an edge that is jumped from or to.
        let length = min(out, abs(point.out.y) > 0.9 ? 0.12 : out)
        return path.place(
          [point.x + point.out.x * out, floor.top + Double(up), point.z + point.out.y * length])
      }
    }
    let lip = Self.lip.map { line($0, uneven: 0) }
    snow.add(
      Surface(lip, isClosed: true).mesh(rows: 0..<(lip.count - 1)) { row, column, vertex in
        (vertex.paint, vertex.material) = (.snow, .snow)
        vertex.uv = [Float(around[column].x / floor.size.x), Float(around[column].z / Self.quilt)]
        // Darker in under itself.
        vertex.value = [0, 0, 0.1, 0, -0.3, -0.6, -0.8][row]
      })
    let sides = Self.sides.enumerated().map { index, side in
      line((side, [1.4, 0.1]), uneven: index < 2 ? 0.2 : 1.6)
    }
    let surface = Surface(sides, isClosed: true)
    let blankets = Palette(at: floor.centre.z, of: track.length).blankets
    for (fold, blanket) in zip(Self.folds, blankets) {
      let (top, foot) = (Self.sides[fold.lowerBound].y, Self.sides[fold.upperBound].y)
      rock.add(
        surface.mesh(rows: fold) { row, column, vertex in
          (vertex.paint, vertex.material) = (blanket, .blanket)
          let high = (Self.sides[row].y - foot) / (top - foot)
          vertex.uv = [Float(around[column].x + around[column].z) / 6, 0.02 + 0.96 * high]
        })
    }

    guard hasPoles else { return }
    for side in [-1.0, 1] {
      // Outside the floor, with the snow around it, so that the floor is flat right out to its corners.
      let foot = SIMD3(floor.centre.x + side * (half + 0.24), floor.top, floor.start + 0.15)
      let pole = path.transform(at: foot, roll: Float(-side) * 0.07)
      signs.add(
        .turned([[0.14, -0.6], [0.1, 0.9], [0.17, 1], [0.17, 1.1], [0, 1.12]], sides: 8)
          .painted(.indigo, .iron),
        at: pole)
      let lamp = Transform(at: [0, 1.3, 0], scale: .one * 2 * Self.knob)
      signs.add(.ball(sides: 16).painted(.lamp, .lamp, glow: 0.8), at: pole * lamp)
      knobs.append((pole * lamp).w.xyz)
      snow.add(
        .ball(sides: 8).painted(.snow, .snow), at: path.transform(at: foot, scale: [0.46, 0.35, 0.6]))
    }
  }
}
