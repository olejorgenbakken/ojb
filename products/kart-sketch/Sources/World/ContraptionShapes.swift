import Foundation
import Shapes

/// What the contraption and its rider are built of. Each has one paint, and moves as one thing.
enum Piece: Int, CaseIterable {
  case tub, lining, repairs, timber, ski, sack, pipe, bucket, broom, chain
  case coat, head, hair, eyes, mouth, glasses, pot, sleeve, mitten, collar, scarf
  case feather, mast, roll, sheet, patches

  private var paint: (paint: Paint, material: Material, strokes: SIMD2<Float>) {
    switch self {
    case .tub: (.enamel, .enamel, [3, 1])
    case .lining: (.cream, .enamel, .one)
    case .repairs, .chain, .glasses: (.brass, .metal, .one)
    case .pipe, .bucket, .pot: (.copper, .metal, .one)
    case .timber, .broom, .mast: (.skiWood, .wood, .one)
    case .ski: (.skiWood, .wood, .one)
    case .sack: (.copper, .cloth, .one)
    case .coat, .sleeve: (.robe, .cloth, .one)
    case .head: (.skin, .plain, .one)
    case .hair: (.hair, .cloth, .one)
    case .eyes: (.cream, .enamel, .one)
    case .mouth: (.indigo, .plain, .one)
    case .mitten: (.glove, .iron, .zero)
    case .collar, .scarf, .roll, .sheet, .feather: (.cream, .cloth, .one)
    case .patches: (.rollers, .cloth, .one)
    }
  }

  /// The mesh in its colours, with light painted into it.
  var painted: Mesh {
    let (paint, material, strokes) = paint
    var mesh = mesh.painted(paint, material, strokes: strokes).baked(reach: 0.25, depth: 0.7)
    mesh.name = "\(self)"
    return mesh
  }

  /// In metres, from the point it moves about.
  private var mesh: Mesh {
    switch self {
    case .tub: Self.tub()
    case .lining: Self.lining()
    case .repairs: Self.repairs()
    case .timber: Self.timber()
    case .ski: Self.ski()
    case .sack: Self.sack()
    case .pipe: Self.pipe()
    case .bucket: Self.bucket()
    case .broom: Self.broom()
    case .chain: Self.chain()
    case .coat: Self.coat()
    case .head: Self.head()
    case .hair: Self.hair()
    case .eyes: Self.pair(.ball(sides: 12), apart: 0.1, at: [0, 0.02, 0.19], size: [0.15, 0.17, 0.1])
    case .mouth: .ball(sides: 10)
    case .glasses: Self.glasses()
    case .pot: Self.pot()
    case .sleeve: .rod(length: ContraptionSize.arm, radius: 0.095)
    case .mitten: Self.mitten()
    case .collar: .loop(across: 0.23, along: 0.21, thick: 0.095)
    case .scarf: .roundedBox(size: [0.18, ContraptionSize.scarf + 0.07, 0.07], radius: 0.035, steps: 2)
    case .feather: Self.feather()
    case .mast: .turned([[0, 0], [0.045, 0], [0.045, 0], [0.035, 1], [0.035, 1], [0, 1]], sides: 8)
    case .roll: Self.roll()
    case .sheet: Self.sheet(across: -1...1, down: 0...1, off: 0)
    case .patches: Self.patches()
    }
  }
}

enum ContraptionSize {
  /// Half an arm, and one length of scarf.
  static let arm: Float = 0.3
  static let scarf: Float = 0.21
  /// How high above the floor the tub's foot is.
  static let foot: Float = 0.34
}

// MARK: The tub

extension Piece {
  /// A place on the tub: `around` from 0, ahead, and to the right. `rise` is from 0 at the foot to 1 at
  /// the rim, which is higher in front, so that the rider is seen over the back.
  static func onTub(_ around: Float, rise: Float, inwards: Float = 0) -> SIMD3<Float> {
    func round(_ value: Float) -> Float { (value < 0 ? -1 : 1) * pow(abs(value), 0.72) }
    let (across, along) = (round(sin(around)), round(cos(around)))
    let belly = pow(rise, 0.45)
    let ahead = (along + 1) / 2
    return [
      across * (0.38 + 0.22 * belly - inwards),
      ContraptionSize.foot + rise * (0.5 + 0.2 * ahead * ahead),
      along * (0.62 + 0.28 * belly - inwards) + 0.08 * rise * ahead,
    ]
  }

  private static func tub() -> Mesh {
    let rises: [Float] = [0, 0.03, 0.1, 0.25, 0.45, 0.7, 1]
    var mesh = Mesh.grid(rows: rises.count + 1, columns: 32, closed: true) { row, column in
      let around = Float(column) / 32 * 2 * .pi
      return row == 0 ? [0, ContraptionSize.foot, 0] : onTub(around, rise: rises[row - 1])
    }
    mesh.add(.sweep(rim(rise: 1), side: [0, 1, 0], sizes: [[0.055, 0.07]], closed: true))
    // Feet like a lion's, that somebody thought were fine.
    for (x, z) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] as [(Float, Float)] {
      mesh.add(
        .ball(sides: 8), at: Transform(at: [x * 0.4, 0.3, z * 0.56], scale: [0.2, 0.26, 0.24]))
    }
    return mesh
  }

  private static func rim(rise: Float, out: Float = 0) -> [SIMD3<Float>] {
    (0..<32).map { onTub(Float($0) / 32 * 2 * .pi, rise: rise, inwards: -out) }
  }

  private static func lining() -> Mesh {
    let rises: [Float] = [1, 0.7, 0.45, 0.25, 0.12]
    return .grid(rows: rises.count + 1, columns: 32, closed: true) { row, column in
      row == rises.count
        ? [0, ContraptionSize.foot + 0.05, 0]
        : onTub(Float(column) / 32 * 2 * .pi, rise: rises[row], inwards: 0.05)
    }
  }

  /// A plate with rivets over a hole in the back, one more on each side, and the ring of the plughole.
  private static func repairs() -> Mesh {
    var plate = Mesh.roundedBox(size: [0.36, 0.26, 0.05], radius: 0.025, steps: 1)
    for (x, y) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] as [(Float, Float)] {
      plate.add(.ball(sides: 6), at: Transform(at: [x * 0.13, y * 0.08, -0.03], scale: [0.06, 0.06, 0.05]))
    }
    var mesh = Mesh()
    mesh.add(plate, at: Transform(at: [-0.2, 0.66, -0.875], pitch: 0.12, roll: 0.16))
    mesh.add(plate, at: Transform(at: [0.6, 0.68, 0.2], turn: -.pi / 2, roll: -0.12, scale: [1.2, 0.9, 1]))
    mesh.add(plate, at: Transform(at: [-0.6, 0.7, 0.1], turn: .pi / 2, roll: 0.14))
    mesh.add(
      .loop(across: 0.06, along: 0.06, thick: 0.02),
      at: Transform(at: [0.16, 0.62, -0.87], pitch: .pi / 2))
    return mesh
  }

  /// Planks across the skis, and the rope that holds the tub on them.
  private static func timber() -> Mesh {
    var mesh = Mesh()
    for (z, turn) in [(-0.5, 0.04), (0.5, -0.05)] as [(Float, Float)] {
      mesh.add(
        .roundedBox(size: [1.36, 0.1, 0.24], radius: 0.03, steps: 1),
        at: Transform(at: [0, 0.2, z], turn: turn, roll: turn / 2))
    }
    // The peg that the bucket hangs on.
    mesh.add(.rod(length: 0.36, radius: 0.03), at: Transform(at: [0.84, 0.86, -0.5], roll: .pi / 2 - 0.12))
    let rope = rim(rise: 0.55, out: 0.012)
    for up in [Float(-0.022), 0.022] {
      mesh.add(
        .sweep(
          rope.map { $0 + [0, up, 0] }, side: [0, 1, 0], sizes: [[0.024, 0.03]], closed: true, sides: 5))
    }
    return mesh
  }

  /// The tip curls up past the rim and outwards. Without that the tub hides it from the player, and
  /// what is left looks like the legs of a chair.
  private static func ski() -> Mesh {
    let points: [SIMD3<Float>] = [
      [0, 0.17, -1.3], [0, 0.16, -1.28], [0, 0.08, -1.12], [0, 0.05, -0.9], [0, 0.05, 0.4], [0, 0.07, 0.85],
      [0.02, 0.17, 1.16], [0.05, 0.37, 1.36], [0.09, 0.6, 1.4], [0.13, 0.78, 1.29], [0.15, 0.83, 1.13],
      [0.15, 0.76, 1.03], [0.15, 0.75, 1.02],
    ]
    let sizes: [SIMD2<Float>] = [
      [0, 0], [0.08, 0.035], [0.12, 0.045], [0.125, 0.045], [0.125, 0.045], [0.14, 0.045], [0.145, 0.045],
      [0.14, 0.045], [0.13, 0.045], [0.11, 0.045], [0.09, 0.045], [0.06, 0.04], [0, 0],
    ]
    return .sweep(points, side: [1, 0, 0], sizes: sizes)
  }

  private static func sack() -> Mesh {
    var mesh = Mesh.turned(
      [
        [0, -0.52], [0.12, -0.52], [0.2, -0.44], [0.215, -0.3], [0.19, -0.16], [0.11, -0.06], [0.06, -0.02],
        [0.06, 0.01], [0.13, 0.08], [0.1, 0.1], [0, 0.06],
      ], sides: 14)
    mesh.add(.loop(across: 0.07, along: 0.07, thick: 0.025), at: Transform(at: [0, -0.01, 0]))
    return mesh
  }
}

// MARK: What can be torn off

extension Piece {
  /// The pipe from a stove, with a bend in it and a hat on.
  private static func pipe() -> Mesh {
    let points: [SIMD3<Float>] = [
      [0, 0, 0], [0, 0, 0], [0, 0.3, 0], [-0.03, 0.42, 0], [-0.1, 0.55, 0], [-0.12, 0.68, 0],
      [-0.12, 0.92, 0],
      [-0.12, 0.92, 0],
    ]
    var sizes = [SIMD2<Float>](repeating: [0.095, 0.095], count: points.count)
    sizes[0] = .zero
    sizes[points.count - 1] = .zero
    var mesh = Mesh.sweep(points, side: [0, 0, 1], sizes: sizes, sides: 12)
    for (x, y) in [(0, 0.28), (-0.12, 0.7)] as [(Float, Float)] {
      mesh.add(.loop(across: 0.1, along: 0.1, thick: 0.025), at: Transform(at: [x, y, 0]))
    }
    mesh.add(
      .turned([[0, 0], [0.18, 0], [0.18, 0], [0.18, 0.03], [0.03, 0.13], [0, 0.13]], sides: 12),
      at: Transform(at: [-0.12, 0.96, 0], roll: 0.12))
    return mesh
  }

  /// Hangs from its handle.
  private static func bucket() -> Mesh {
    var mesh = Mesh.turned(
      [
        [0, -0.5], [0.125, -0.5], [0.125, -0.5], [0.18, -0.18], [0.205, -0.17], [0.2, -0.14], [0.165, -0.15],
        [0.115, -0.46], [0, -0.46],
      ], sides: 16)
    let handle = (0...8).map { step -> SIMD3<Float> in
      let angle = Float(step) / 8 * .pi
      return [cos(angle) * 0.18, -0.17 + sin(angle) * 0.17, 0]
    }
    mesh.add(.sweep(handle, side: [0, 0, 1], sizes: [[0.018, 0.018]], sides: 5))
    return mesh
  }

  /// Along z, from the hand and backwards.
  private static func broom() -> Mesh {
    var mesh = Mesh()
    mesh.add(.rod(length: 1, radius: 0.035), at: Transform(pitch: -.pi / 2))
    mesh.add(
      .sweep(
        [
          [0, 0, -0.84], [0, 0, -0.84], [0, 0, -0.95], [0, 0, -1.13], [0, -0.02, -1.35], [0, -0.02, -1.35],
        ],
        side: [1, 0, 0], sizes: [.zero, [0.07, 0.06], [0.1, 0.08], [0.19, 0.09], [0.25, 0.08], .zero],
        sides: 10))
    return mesh
  }

  /// The plug still hangs from its chain.
  private static func chain() -> Mesh {
    var mesh = Mesh()
    for link in 0..<6 {
      mesh.add(
        .ball(sides: 6), at: Transform(at: [0, -0.03 - Float(link) * 0.055, 0], scale: [0.05, 0.05, 0.05]))
    }
    mesh.add(
      .turned(
        [[0, -0.05], [0.055, -0.05], [0.055, -0.05], [0.075, 0.03], [0.075, 0.03], [0, 0.05]], sides: 10),
      at: Transform(at: [0, -0.4, 0]))
    return mesh
  }

  /// A saucepan, upside down.
  private static func pot() -> Mesh {
    var mesh = Mesh.turned(
      [
        [0.24, 0], [0.285, -0.015], [0.295, 0.015], [0.27, 0.03], [0.265, 0.2], [0.24, 0.25], [0.2, 0.27],
        [0, 0.28],
      ], sides: 20)
    mesh.add(
      .sweep(
        [
          [0.24, 0.1, 0], [0.24, 0.1, 0], [0.36, 0.13, 0], [0.5, 0.17, 0], [0.62, 0.19, 0], [0.68, 0.19, 0],
          [0.68, 0.19, 0],
        ], side: [0, 0, 1],
        sizes: [.zero, [0.03, 0.03], [0.03, 0.03], [0.05, 0.035], [0.06, 0.04], [0.045, 0.035], .zero]))
    return mesh
  }
}

// MARK: The rider

extension Piece {
  /// A round old lady in a padded coat. Sits with y = 0 on the bottom of the tub.
  private static func coat() -> Mesh {
    var mesh = Mesh()
    // Three rolls of padding, wider and wider downwards.
    mesh.add(
      .turned(
        [
          [0, 0], [0.26, 0], [0.33, 0.08], [0.34, 0.18], [0.3, 0.25], [0.315, 0.31], [0.31, 0.4],
          [0.265, 0.45],
          [0.265, 0.5], [0.23, 0.57], [0.12, 0.63], [0, 0.64],
        ], sides: 18), at: Transform(scale: [1, 1, 0.82]))
    return mesh
  }

  private static func head() -> Mesh {
    var mesh = Mesh()
    mesh.add(.ball(sides: 16), at: Transform(scale: [0.46, 0.44, 0.44]))
    mesh.add(.ball(sides: 10), at: Transform(at: [0, -0.05, 0.25], scale: [0.14, 0.13, 0.15]))
    // Ears and a chin.
    mesh.add(pair(.ball(sides: 8), apart: 0.23, at: [0, -0.03, 0], size: [0.07, 0.13, 0.1]))
    mesh.add(.ball(sides: 10), at: Transform(at: [0, -0.18, 0.11], scale: [0.2, 0.13, 0.18]))
    return mesh
  }

  /// A bun in the neck, and what sticks out under the pot.
  private static func hair() -> Mesh {
    var mesh = Mesh()
    mesh.add(.ball(sides: 14), at: Transform(at: [0, 0.0, -0.29], scale: [0.29, 0.27, 0.24]))
    mesh.add(.ball(sides: 14), at: Transform(at: [0, 0.03, -0.06], scale: [0.5, 0.36, 0.42]))
    mesh.add(pair(.ball(sides: 8), apart: 0.21, at: [0, 0.05, 0.1], size: [0.13, 0.15, 0.17]))
    return mesh
  }

  private static func glasses() -> Mesh {
    let ring = Mesh.loop(across: 0.09, along: 0.095, thick: 0.017)
    var mesh = Mesh()
    for side in [Float(-1), 1] {
      mesh.add(ring, at: Transform(at: [side * 0.1, 0.02, 0.235], pitch: .pi / 2))
      mesh.add(.ball(sides: 8), at: Transform(at: [side * 0.09, 0.01, 0.235], scale: [0.06, 0.07, 0.04]))
    }
    return mesh
  }

  /// From the wrist, along y.
  private static func mitten() -> Mesh {
    var mesh = Mesh.turned(
      [
        [0, -0.08], [0.12, -0.08], [0.135, -0.05], [0.13, 0.01], [0.105, 0.03], [0.125, 0.09], [0.12, 0.16],
        [0.07, 0.22], [0, 0.24],
      ],
      sides: 12)
    mesh.add(.ball(sides: 8), at: Transform(at: [0.1, 0.07, 0], roll: -0.5, scale: [0.09, 0.15, 0.09]))
    return mesh
  }

  private static func pair(
    _ mesh: Mesh, apart: Float, at place: SIMD3<Float>, size: SIMD3<Float>
  ) -> Mesh {
    var both = Mesh()
    for side in [Float(-1), 1] {
      both.add(mesh, at: Transform(at: place + [side * apart, 0, 0], scale: size))
    }
    return both
  }
}

// MARK: What can be gained

extension Piece {
  /// Stands along y, and bends backwards. A notch shows that it is a feather and not a leaf.
  private static func feather() -> Mesh {
    func at(_ up: Float, _ off: Float = 0) -> SIMD3<Float> { [off, up, -0.32 * up * up] }
    var mesh = Mesh.sweep(
      [at(0), at(0.01), at(0.6), at(1.02)], side: [1, 0, 0],
      sizes: [.zero, [0.03, 0.03], [0.022, 0.03], .zero],
      sides: 6)
    for (from, to, wide) in [(0.1, 0.66, 0.16), (0.42, 0.92, 0.17), (0.7, 1.14, 0.13)]
      as [(Float, Float, Float)]
    {
      let points = (0...6).map { at(from + (to - from) * Float($0) / 6) }
      let sizes = (0...6).map { step -> SIMD2<Float> in
        let share = Float(step) / 6
        return [wide * pow(sin(.pi * pow(share, 1.4)), 0.7), 0.03 * sin(.pi * share)]
      }
      mesh.add(.sweep(points, side: [1, 0, 0], sizes: sizes.map { [max(0, $0.x), max(0, $0.y)] }))
    }
    return mesh
  }

  /// The bedsheet rolled up on its pole, along x.
  private static func roll() -> Mesh {
    var mesh = Mesh()
    mesh.add(.rod(length: 2.3, radius: 0.045), at: Transform(at: [1.15, 0, 0], roll: .pi / 2))
    for index in -2...2 {
      mesh.add(
        .ball(sides: 10), at: Transform(at: [Float(index) * 0.4, -0.05, 0], scale: [0.5, 0.22, 0.22]))
    }
    return mesh
  }

  /// A bedsheet that hangs from its pole, one metre down and full of wind forwards. Two layers, since a
  /// surface has light on one side only.
  private static func sheet(
    across: ClosedRange<Float>, down: ClosedRange<Float>, off: Float
  ) -> Mesh {
    var mesh = Mesh()
    for side in [Float(-1), 1] {
      mesh.add(
        .grid(rows: 9, columns: 12, closed: false) { row, column in
          let share = Float(side > 0 ? column : 12 - column) / 12
          let x = across.lowerBound + (across.upperBound - across.lowerBound) * share
          let y = down.lowerBound + (down.upperBound - down.lowerBound) * Float(row) / 8
          let full = sin(.pi * min(1, y * 0.86 + 0.02)) * (1 - 0.75 * x * x)
          return [x * (0.86 + 0.1 * y), -y * (0.9 + 0.1 * x * x), full - side * (0.035 + off)]
        })
    }
    return mesh
  }

  private static func patches() -> Mesh {
    var mesh = sheet(across: -0.72 ... -0.2, down: 0.45...0.8, off: 0.05)
    mesh.add(sheet(across: 0.25...0.62, down: 0.15...0.42, off: 0.05))
    return mesh
  }
}

// MARK: Ways to make a mesh

extension Mesh {
  /// A bent sheet. Seen from the front, columns go to the right and rows go down, or the light falls on
  /// the wrong side.
  fileprivate static func grid(
    rows: Int, columns: Int, closed: Bool, _ place: (Int, Int) -> SIMD3<Float>
  ) -> Mesh {
    // Where a closed one meets itself there are two columns, one for each side of the painting.
    let width = columns + 1
    var places: [SIMD3<Float>] = []
    for row in 0..<rows {
      for column in 0..<width { places.append(place(row, closed ? column % columns : column)) }
    }
    var normals = [SIMD3<Float>](repeating: .zero, count: places.count)
    var mesh = Mesh()
    for row in 0..<(rows - 1) {
      for column in 0..<columns {
        let (a, b) = (row * width + column, row * width + column + 1)
        let (c, d) = (a + width, b + width)
        for (one, two, three) in [(a, b, c), (b, d, c)] {
          let normal = (places[two] - places[one]).cross(places[three] - places[one])
          guard normal.length > 1e-9 else { continue }
          mesh.indices += [UInt32(one), UInt32(two), UInt32(three)]
          for corner in [one, two, three] { normals[corner] += normal }
        }
      }
    }
    // A row that is drawn together to a point is one place with many normals: they share theirs.
    for row in 0..<rows {
      let all = row * width..<(row + 1) * width
      if closed {
        let both = normals[all.lowerBound] + normals[all.upperBound - 1]
        (normals[all.lowerBound], normals[all.upperBound - 1]) = (both, both)
      }
      if all.allSatisfy({ (places[$0] - places[all.lowerBound]).length < 1e-5 }) {
        let sum = all.reduce(SIMD3<Float>.zero) { $0 + normals[$1] }
        for index in all { normals[index] = sum }
      }
    }
    // The painting goes once across and once up.
    let down = shares((0..<rows).map { places[$0 * width] })
    let isDown = places[0].y > places[places.count - 1].y
    mesh.vertices = places.indices.map { index in
      let (row, column) = (index / width, index % width)
      return Vertex(
        places[index], normals[index].length > 1e-9 ? normals[index].normalized : [0, 1, 0],
        uv: [Float(column) / Float(columns), isDown ? 1 - down[row] : down[row]])
    }
    return mesh
  }

  /// An oval pulled along a line. `side` is the way its first size goes, and the line lies across it. One
  /// size is for the whole line.
  fileprivate static func sweep(
    _ points: [SIMD3<Float>], side: SIMD3<Float>, sizes: [SIMD2<Float>], closed: Bool = false,
    sides: Int = 10
  ) -> Mesh {
    let count = points.count
    return grid(rows: closed ? count + 1 : count, columns: sides, closed: true) { row, column in
      let index = row % count
      func neighbour(_ step: Int) -> SIMD3<Float> {
        // Past points that are given twice, to close an end.
        var other = index + step
        while !closed, points.indices.contains(other), points[other] == points[index] { other += step }
        return closed ? points[(other + count) % count] : points[max(0, min(count - 1, other))]
      }
      let up = (neighbour(1) - neighbour(-1)).cross(side).normalized
      let size = sizes[min(index, sizes.count - 1)]
      let angle = Float(column) / Float(sides) * 2 * .pi
      return points[index] + side * cos(angle) * size.x + up * sin(angle) * size.y
    }
  }

  /// A lying ring.
  fileprivate static func loop(across: Float, along: Float, thick: Float) -> Mesh {
    let points = (0..<16).map { step -> SIMD3<Float> in
      let angle = Float(step) / 16 * 2 * .pi
      return [sin(angle) * across, 0, cos(angle) * along]
    }
    return sweep(points, side: [0, 1, 0], sizes: [[thick, thick]], closed: true)
  }

  /// Along y from 0, with round ends outside its length.
  fileprivate static func rod(length: Float, radius: Float) -> Mesh {
    turned(
      [
        [0, -radius], [radius * 0.7, -radius * 0.7], [radius, 0], [radius, length],
        [radius * 0.7, length + radius * 0.7], [0, length + radius],
      ], sides: 10)
  }
}
