import Driving
import Foundation
import Shapes

/// A SKETCH for #572: what the five next places are built of besides what the others have. Each is about one metre across.
enum Coast: Int, CaseIterable {
  /// A container, longest ahead. Its long sides are folded, and its doors are set in.
  case crate
  /// The side of a fjord, with the water to the left. It goes on into the next. What grows, what is bare, and water that falls down it.
  case slope, scar, falls
  /// Every other piece of a parasol.
  case shade
  /// Sand that goes down into water to the right, and goes on into the next.
  case strand
  /// A trunk that stands in water and is widest there.
  case flare
  case palm
  /// What hangs, and is thinner at its end.
  case wisp
  /// As the palm, with fewer leaves, for what grows low.
  case fern

  var mesh: Int { Blocks.coast + rawValue }
  static let meshes = allCases.map(\.made)
  private var made: Mesh {
    switch self {
    case .crate: .crate
    case .slope: .slope(isBare: false)
    case .scar: .slope(isBare: true)
    case .falls: .falls
    case .shade: .shade
    case .strand: .strand
    case .flare: .flare
    case .palm: .palm(leaves: 9)
    case .fern: .palm(leaves: 6)
    case .wisp: .wisp
    }
  }

  private static let rows: [(out: Float, up: Float)] = [
    (0, 0), (0.04, 0.06), (0.09, 0.15), (0.15, 0.24), (0.21, 0.34), (0.27, 0.42), (0.38, 0.48), (0.45, 0.57), (0.51, 0.68), (0.6, 0.78), (0.7, 0.87), (0.84, 0.95), (1, 1),
  ]
  static let columns = 14
  private static let uneven: [[Float]] = {
    var random = SeededRandom(state: 71)
    return rows.indices.map { _ in (0..<columns).map { _ in Float.random(in: -1...1, using: &random) } }
  }()

  /// A place on the side of the fjord: which row from the water, and which column along it.
  static func side(_ row: Int, _ column: Int) -> SIMD3<Float> {
    let at = Float(column) / Float(columns), turn = at * 2 * .pi - 2.35, off = uneven[row][(column + columns) % columns]
    let share = min(1, Float(row) / 3) * (row > 9 ? 0.4 : 1)
    // Two clefts where water has run, the deepest in the middle, and spurs between them.
    let cleft = 0.055 * sin(turn) + 0.045 * sin(2 * turn + 1) + 0.022 * off
    return [rows[row].out + (0.3 + 0.7 * share) * cleft - 0.5, rows[row].up + share * (0.03 * off - 0.3 * cleft) - 0.5, at - 0.5]
  }
  /// The column that lies furthest in, where the water comes down.
  static let cleft = (0..<columns).max { side(6, $0).x < side(6, $1).x }!
}

extension Mesh {
  fileprivate static let crate: Mesh = {
    var mesh = Mesh()
    let folds = 16
    for side in [Float(-1), 1] {
      func at(_ fold: Int, _ up: Float) -> SIMD3<Float> { [side * (fold.isMultiple(of: 2) ? 0.5 : 0.47), up, Float(fold) / Float(folds) - 0.5] }
      for fold in 0..<folds { mesh.face([at(fold, -0.5), at(fold + 1, -0.5), at(fold + 1, 0.5), at(fold, 0.5)], out: [side, 0, 0]) }
      let (out, half): (Float, Float) = (side * 0.5, 0.5), inner = side * 0.494
      let edge: [SIMD3<Float>] = [[-half, -half, out], [half, -half, out], [half, half, out], [-half, half, out]]
      let door = edge.map { SIMD3<Float>($0.x * 0.88, $0.y * 0.88, inner) }
      for index in 0..<4 { mesh.face([edge[index], edge[(index + 1) % 4], door[(index + 1) % 4], door[index]], out: [-edge[index].x - edge[(index + 1) % 4].x, -edge[index].y - edge[(index + 1) % 4].y, side * 0.6]) }
      mesh.face(door, out: [0, 0, side])
    }
    mesh.face([[-0.5, 0.5, -0.5], [0.5, 0.5, -0.5], [0.5, 0.5, 0.5], [-0.5, 0.5, 0.5]], out: [0, 1, 0])
    return mesh
  }()

  fileprivate static func slope(isBare: Bool) -> Mesh {
    var (mesh, random) = (Mesh(), SeededRandom(state: 73))
    // Bare rock lies in patches, higher than they are wide, and not here and there.
    let patches = (0..<5).map { _ in (0..<Coast.columns / 2).map { _ in Double.random(in: 0...1, using: &random) } }
    for row in 0..<12 { for column in 0..<Coast.columns {
      let (a, b, c, d) = (Coast.side(row, column), Coast.side(row, column + 1), Coast.side(row + 1, column + 1), Coast.side(row + 1, column))
      // The higher and the steeper, the less grows there. By the water it is always bare.
      let chance = [1, 0.2, 0.14, 0.24, 0.36, 0, 0.2, 0.42, 0.56, 0.72, 0.86, 0.5][row]
      for corners in [[a, b, c], [a, c, d]] where (patches[row / 3][column / 2] * 0.76 + .random(in: 0...0.24, using: &random) < chance) == isBare {
        mesh.face(corners, out: [-0.5, 1, 0])
      }
    } }
    return mesh
  }

  fileprivate static let falls: Mesh = {
    var mesh = Mesh()
    for row in 0..<11 {
      func at(_ row: Int, _ side: Float) -> SIMD3<Float> {
        let wide = [Float(0.026), 0.018, 0.012, 0.015, 0.01, 0.013, 0.02, 0.011, 0.008, 0.011, 0.007, 0.005][row]
        return Coast.side(row, Coast.cleft) + [-0.008, 0.012, side * wide]
      }
      mesh.face([at(row, -1), at(row, 1), at(row + 1, 1), at(row + 1, -1)], out: [-1, 0.6, 0])
    }
    return mesh
  }()

  fileprivate static let shade: Mesh = {
    var mesh = Mesh()
    func at(_ side: Int) -> SIMD3<Float> { [cos(Float(side) / 4 * .pi) * 0.5, -0.5, sin(Float(side) / 4 * .pi) * 0.5] }
    for side in stride(from: 0, to: 8, by: 2) {
      mesh.face([at(side), at(side + 1), [0, 0.5, 0]], out: at(side) * [1, 0, 1] + [0, 0.4, 0])
    }
    return mesh
  }()

  fileprivate static let strand: Mesh = {
    var mesh = Mesh()
    let along = 16, rows: [(out: Float, up: Float)] = [(0, 0.5), (0.35, 0.42), (0.68, 0.12), (1, -0.5)]
    func at(_ i: Int, _ row: Int) -> SIMD3<Float> {
      let v = Float(i) / Float(along), turn = v * 2 * .pi, edge = 0.5 - 0.06 * (1 + sin(turn)) - 0.025 * (1 + sin(3 * turn + 1))
      return [-0.5 + (edge + 0.5) * rows[row].out, rows[row].up, v - 0.5]
    }
    for i in 0..<along { for row in 0..<3 { mesh.face([at(i, row), at(i + 1, row), at(i + 1, row + 1), at(i, row + 1)], out: [0.1, 1, 0]) } }
    return mesh
  }()

  fileprivate static let flare: Mesh = {
    var mesh = Mesh()
    let rows: [(up: Float, out: Float, fold: Float)] = [(-0.5, 0.5, 0.56), (-0.4, 0.33, 0.68), (-0.24, 0.2, 0.84), (0.5, 0.12, 1)], sides = 10
    func at(_ side: Int, _ row: Int) -> SIMD3<Float> {
      let angle = Float(side) / Float(sides) * 2 * .pi, out = rows[row].out * (side.isMultiple(of: 2) ? 1 : rows[row].fold)
      return [cos(angle) * out, rows[row].up, sin(angle) * out]
    }
    for side in 0..<sides { for row in 0..<3 { mesh.face([at(side, row), at(side + 1, row), at(side + 1, row + 1), at(side, row + 1)], out: (at(side, row) + at(side + 1, row)) * [1, 0, 1]) } }
    return mesh
  }()

  fileprivate static let wisp: Mesh = {
    var mesh = Mesh()
    let rows: [(up: Float, out: Float)] = [(-0.5, 0.06), (0.16, 0.5), (0.5, 0.26)], sides = 5
    func at(_ side: Int, _ row: Int) -> SIMD3<Float> {
      let angle = Float(side) / Float(sides) * 2 * .pi
      return [cos(angle) * rows[row].out, rows[row].up, sin(angle) * rows[row].out]
    }
    for side in 0..<sides { for row in 0..<2 { mesh.face([at(side, row), at(side + 1, row), at(side + 1, row + 1), at(side, row + 1)], out: (at(side, row) + at(side + 1, row)) * [1, 0, 1]) } }
    return mesh
  }()

  /// Leaves that bow over, each with a fold along its middle.
  fileprivate static func palm(leaves: Int) -> Mesh {
    var (mesh, random) = (Mesh(), SeededRandom(state: 83))
    for leaf in 0..<leaves {
      let angle = (Float(leaf) + .random(in: -0.2...0.2, using: &random)) / Float(leaves) * 2 * .pi, droop = Float.random(in: 0.75...1.15, using: &random)
      let (ahead, aside): (SIMD3<Float>, SIMD3<Float>) = ([cos(angle), 0, sin(angle)], [-sin(angle), 0, cos(angle)])
      let line: [(Float, Float, Float)] = leaves > 6
        ? [(0.02, 0.2, 0.015), (0.2, 0.36, 0.075), (0.38, 0.2 * droop, 0.07), (0.5, -0.3 * droop, 0.005)]
        : [(0.02, 0.1, 0.02), (0.26, 0.36, 0.11), (0.5, -0.2 * droop, 0.005)]
      for (one, two) in zip(line, line.dropFirst()) {
        for side in [Float(-1), 1] {
          func at(_ place: (Float, Float, Float), _ out: Float) -> SIMD3<Float> { ahead * place.0 + [0, place.1 - out * place.2 * 0.7, 0] + aside * (side * out * place.2) }
          mesh.face([at(one, 0), at(one, 1), at(two, 1), at(two, 0)], out: ahead * 0.3 + [0, 1, 0])
        }
      }
    }
    return mesh
  }
}

extension Site {
  /// Whether nothing is driven on within so many metres to the sides, all along it.
  func hasRoom(_ x: Double, _ z: Double, wide: Double, long: Double) -> Bool {
    stride(from: z - long / 2, through: z + long / 2, by: max(4, wide / 2)).allSatisfy { isEmpty(x, $0, wide / 2) }
  }
}
