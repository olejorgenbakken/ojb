import Foundation
import Shapes

/// The digits that are cut into metal, drawn for this game: of one width of line, with straight ends. Each is a tile that is flat
/// on top, with walls down to a floor, so that the light in it changes as it turns. It is one high from its foot, x to the right,
/// y up and z into the metal.
enum Digits {
  static let signs = Array("0123456789×.")
  static let line: Float = 0.17
  /// Between two signs, and above and below one.
  static let gap: Float = 0.17
  static let margin: Float = 0.1
  static let depth: Float = 0.075
  /// How far in the walls go on their way down.
  private static let slant: Float = 0.045

  static func width(_ sign: Character) -> Float {
    switch sign {
    case "1": 0.29
    case ".": 0.15
    case "×": 0.52
    case "4": 0.55
    case "7": 0.5
    default: 0.545
    }
  }

  /// The top, the walls and the floor of each of `signs`. They are made once, and a number is some of them beside each other.
  static let meshes = signs.flatMap(tile)

  static func tile(_ sign: Character) -> [Mesh] {
    let outlines = outlines(of: sign)
    let across = (-gap / 2, width(sign) + gap / 2)
    var (top, walls, floor) = (Mesh(), Mesh(), Mesh())
    let rows = 8
    let brushed = (0...rows).map { -margin + (1 + 2 * margin) * Float($0) / Float(rows) }
    for span in spans(of: outlines, at: brushed, within: across) { top.add(span, z: 0, normal: Self.brushed(span.row)) }
    var floors: [[SIMD2<Float>]] = []
    for outline in outlines {
      let count = outline.count
      // Into the line, which is to the left all the way around.
      let ways = outline.indices.map { index -> SIMD2<Float> in
        let along = (outline[(index + 1) % count] - outline[index]).normalized
        return [-along.y, along.x]
      }
      let inner = outline.indices.map { index -> SIMD2<Float> in
        let (one, two) = (ways[(index + count - 1) % count], ways[index])
        return outline[index] + (one + two) / max(0.15, 1 + one.dot(two)) * slant
      }
      floors.append(inner)
      for index in outline.indices {
        let next = (index + 1) % count
        // A bend is round, and a corner is sharp.
        func normal(_ other: Int) -> SIMD3<Float> {
          let way = ways[index].dot(ways[other]) > 0.86 ? (ways[index] + ways[other]).normalized : ways[index]
          return SIMD3(way.x * depth / slant, way.y * depth / slant, -1).normalized
        }
        let (from, to) = (normal((index + count - 1) % count), normal(next))
        walls.add(
          quad: [SIMD3(outline[index], 0), SIMD3(outline[next], 0), SIMD3(inner[next], depth), SIMD3(inner[index], depth)],
          normals: [from, to, to, from])
      }
    }
    for span in spans(of: floors, at: [], within: nil) { floor.add(span, z: depth, normal: [0, 0, -1]) }
    return [top, walls, floor]
  }

  /// Plain metal, one by one with its middle at 0.
  static let plain: Mesh = {
    var mesh = Mesh()
    let rows = 10
    for row in 0..<rows {
      let (low, high) = (Float(row) / Float(rows) - 0.5, Float(row + 1) / Float(rows) - 0.5)
      mesh.add(Span(row: row, low: low, high: high, below: (-0.5, 0.5), above: (-0.5, 0.5)), z: 0, normal: brushed(row, much: 0.4))
    }
    return mesh
  }()

  /// Each row leans a little up or down, where the metal was brushed.
  private static func brushed(_ row: Int, much: Float = 1) -> SIMD3<Float> {
    let noise = sin(Float(row) * 91.7) * 43758.5
    return SIMD3<Float>(0, (noise - noise.rounded(.down) - 0.5) * 0.05 * much, -1).normalized
  }

  // MARK: The shape of a sign

  private static func bar(_ at: SIMD2<Float>, _ from: SIMD2<Float>, _ to: SIMD2<Float>, longer: Float = 0) -> Float {
    let (along, off) = ((to - from).normalized, at - (from + to) / 2)
    let out = SIMD2(abs(off.dot(along)) - (to - from).length / 2 - longer, abs(off.x * along.y - off.y * along.x) - line / 2)
    return min(max(out.x, out.y), 0) + SIMD2(max(out.x, 0), max(out.y, 0)).length
  }

  /// Counterclockwise, in degrees.
  private static func arc(_ at: SIMD2<Float>, _ middle: SIMD2<Float>, _ radius: Float, _ from: Float = 0, _ to: Float = 360) -> Float {
    let off = at - middle
    let ring = abs(off.length - radius) - line / 2
    guard to - from < 360 else { return ring }
    let (mid, half) = ((from + to) / 2 * .pi / 180, (to - from) / 2 * .pi / 180)
    let angle = atan2(off.y, off.x) - mid
    let past = abs(atan2(sin(angle), cos(angle))) - half
    return max(ring, past <= 0 ? past * radius : off.length * sin(min(past, .pi / 2)))
  }

  /// How far a place is from the line of a sign, and below 0 in it.
  private static func away(_ sign: Character, _ p: SIMD2<Float>) -> Float {
    let (low, high) = (line / 2, 1 - line / 2)
    switch sign {
    case "0":
      return min(
        arc(p, [0.285, high - 0.2], 0.2, 0, 180), arc(p, [0.285, low + 0.2], 0.2, 180, 360),
        min(bar(p, [low, low + 0.2], [low, high - 0.2]), bar(p, [0.485, low + 0.2], [0.485, high - 0.2])))
    case "1": return min(bar(p, [0.29 - low, 0], [0.29 - low, 1]), max(bar(p, [0.29 - low, 0.97], [0, 0.735]), p.y - 1, p.x - 0.29))
    case "2":
      return min(
        arc(p, [0.285, high - 0.2], 0.2, -42, 172), max(bar(p, [0.455, high - 0.306], [low * 1.25, low], longer: 0.05), -p.y),
        bar(p, [0, low], [0.54, low]))
    case "3":
      return min(arc(p, [0.265, 0.735], 0.1925, -90, 160), arc(p, [0.265, 0.3075], 0.235, -160, 90), bar(p, [0.17, 0.5425], [0.34, 0.5425]))
    case "4":
      return min(
        max(bar(p, [0.29, 1.02], [0.08, 0.29], longer: 0.2), p.y - 1, 0.29 - low - p.y), bar(p, [0.015, 0.29], [0.55, 0.29]),
        bar(p, [0.39, 0], [0.39, 0.55]))
    case "5":
      return min(
        bar(p, [0.05, high], [0.49, high]), bar(p, [0.05 + low, 1], [0.05 + low, 0.5]), arc(p, [0.27, 0.3075], 0.235, -155, 128))
    case "6": return min(max(bar(p, [0.4277, 1.03], [0.0937, 0.362]), p.y - 1), arc(p, [0.2725, 0.2725], 0.2))
    case "7": return min(bar(p, [0, high], [0.5, high]), max(bar(p, [0.43, high], [0.15, -0.03]), -p.y, p.x - 0.5))
    case "8": return min(arc(p, [0.2725, 0.735], 0.1925), arc(p, [0.2725, 0.2975], 0.225))
    case "9": return away("6", [0.545 - p.x, 1 - p.y])
    case "×": return min(bar(p, [0.05, 0.21], [0.47, 0.71]), bar(p, [0.05, 0.71], [0.47, 0.21]))
    default: return max(abs(p.x - low), abs(p.y - low)) - low
    }
  }

  /// Around each piece of its line and each hole in it, with the line to the left. A corner is one point, and a bend has as many
  /// as it needs.
  static func outlines(of sign: Character) -> [[SIMD2<Float>]] {
    let cells = 160, edge = 16
    let (wide, high) = (Int(width(sign) * Float(cells)) + 2 * edge, cells + 2 * edge)
    func at(_ corner: Int) -> SIMD2<Float> { SIMD2(Float(corner % (wide + 1) - edge), Float(corner / (wide + 1) - edge)) / Float(cells) }
    let far = (0..<(wide + 1) * (high + 1)).map { away(sign, at($0)) }
    struct Crossing: Hashable { let one: Int, two: Int }
    var next: [Crossing: Crossing] = [:]
    for row in 0..<high {
      for column in 0..<wide {
        let low = row * (wide + 1) + column
        let up = low + wide + 1
        for three in [[low, low + 1, up + 1], [low, up + 1, up]] {
          var (out, back): (Crossing?, Crossing?)
          for (index, one) in three.enumerated() {
            let two = three[(index + 1) % 3]
            guard (far[one] <= 0) != (far[two] <= 0) else { continue }
            let crossing = Crossing(one: min(one, two), two: max(one, two))
            if far[one] <= 0 { out = crossing } else { back = crossing }
          }
          if let out, let back { next[out] = back }
        }
      }
    }
    var outlines: [[SIMD2<Float>]] = []
    // In the same order each time.
    for start in next.keys.sorted(by: { ($0.one, $0.two) < ($1.one, $1.two) }) where next[start] != nil {
      var (points, now) = ([SIMD2<Float>](), start)
      while let after = next.removeValue(forKey: now) {
        let share = far[now.one] / (far[now.one] - far[now.two])
        points.append(at(now.one) + (at(now.two) - at(now.one)) * share)
        now = after
      }
      outlines.append(cornered(simple(points)))
    }
    return outlines
  }

  /// Without the points that are on the way between two others.
  private static func simple(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
    func between(_ part: ArraySlice<SIMD2<Float>>) -> [SIMD2<Float>] {
      guard let first = part.first, let last = part.last, part.count > 2 else { return Array(part.prefix(1)) }
      let along = (last - first).normalized
      func off(_ one: SIMD2<Float>) -> Float { abs((one.x - first.x) * along.y - (one.y - first.y) * along.x) }
      let middle = part.indices.max { off(part[$0]) < off(part[$1]) }!
      guard off(part[middle]) > 0.0025 else { return [first] }
      return between(part[...middle]) + between(part[middle...])
    }
    let opposite = points.indices.max { (points[$0] - points[0]).length < (points[$1] - points[0]).length }!
    return between(points[...opposite]) + between((points + [points[0]])[opposite...])
  }

  /// The grid takes the tip off a corner. It is put back where the two sides meet.
  private static func cornered(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
    var (all, index) = (points, 0)
    while index < all.count {
      func one(_ step: Int) -> SIMD2<Float> { all[(index + step + all.count) % all.count] }
      let (before, after) = ((one(0) - one(-1)).normalized, (one(2) - one(1)).normalized)
      let turn = before.x * after.y - before.y * after.x
      if (one(1) - one(0)).length < 0.02, abs(turn) > 0.45 || before.dot(after) < 0 {
        let between = one(1) - one(0)
        let share = (between.x * after.y - between.y * after.x) / turn
        if abs(turn) > 0.1, abs(share) < 0.05 {
          all[index] += before * share
          all.remove(at: (index + 1) % all.count)
          continue
        }
      }
      index += 1
    }
    return all
  }

  /// Between two heights, from the left to the right along each.
  fileprivate struct Span { var row: Int, low: Float, high: Float, below: (Float, Float), above: (Float, Float) }

  /// What is inside the outlines, or what is around them `within` two sides, in rows that end at each of their points.
  private static func spans(of outlines: [[SIMD2<Float>]], at rows: [Float], within: (Float, Float)?) -> [Span] {
    let sides = outlines.flatMap { outline in outline.indices.map { (outline[$0], outline[($0 + 1) % outline.count]) } }
    let heights = Set(rows + outlines.joined().map(\.y)).sorted()
    var spans: [Span] = []
    for (low, high) in zip(heights, heights.dropFirst()) where high - low > 1e-6 {
      let middle = (low + high) / 2
      func across(_ side: (SIMD2<Float>, SIMD2<Float>), _ y: Float) -> Float {
        side.0.x + (side.1.x - side.0.x) * (y - side.0.y) / (side.1.y - side.0.y)
      }
      var ends = sides.filter { ($0.0.y > middle) != ($0.1.y > middle) }.sorted { across($0, middle) < across($1, middle) }
        .map { (across($0, low), across($0, high)) }
      if let within { ends = [(within.0, within.0)] + ends + [(within.1, within.1)] }
      let row = rows.lastIndex { $0 <= middle } ?? 0
      for index in stride(from: 0, to: ends.count - 1, by: 2) {
        spans.append(Span(row: row, low: low, high: high, below: (ends[index].0, ends[index + 1].0), above: (ends[index].1, ends[index + 1].1)))
      }
    }
    return spans
  }
}

extension Mesh {
  mutating func add(quad corners: [SIMD3<Float>], normals: [SIMD3<Float>]) {
    let first = UInt32(vertices.count)
    vertices += zip(corners, normals).map { Vertex($0, $1) }
    indices += [first, first + 1, first + 2, first, first + 2, first + 3]
  }

  fileprivate mutating func add(_ span: Digits.Span, z: Float, normal: SIMD3<Float>) {
    add(
      quad: [[span.below.0, span.low, z], [span.below.1, span.low, z], [span.above.1, span.high, z], [span.above.0, span.high, z]],
      normals: [normal, normal, normal, normal])
  }
}

extension SIMD2<Float> {
  func dot(_ other: Self) -> Float { x * other.x + y * other.y }
  var length: Float { dot(self).squareRoot() }
  var normalized: Self { self / max(length, 1e-9) }
}
