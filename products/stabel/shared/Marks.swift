import SceneKit
import simd

/// Where the icon of a muscle goes beside the body, and the point on the muscle that it is about.
struct MuscleMark: Equatable {
  var group: Int, at: CGPoint, on: CGPoint
}

/// Finds a place for each icon just outside the outline of the body, near its muscle. None of them
/// is on the body or on another icon.
struct Marks {
  /// A piece of the skin that faces the camera: where it is in the picture, how large it is there,
  /// how far away, and which group it belongs to.
  struct Piece {
    var at: SIMD2<Float>, size: Float, deep: Float, group: Int?
  }
  /// The width of a square in the net that finds what is in front.
  private static let net: Float = 5
  private var left: [Float], right: [Float]
  private var seen: [Int: [Piece]] = [:], whole: Float = 0
  private let size: SIMD2<Float>

  init(_ pieces: [Piece], in size: CGSize) {
    self.size = SIMD2(Float(size.width), Float(size.height))
    let (wide, high) = (Int(self.size.x / Self.net) + 1, Int(self.size.y / Self.net) + 1)
    var front = [Float](repeating: .infinity, count: wide * high)
    left = [Float](repeating: .infinity, count: high)
    right = [Float](repeating: -.infinity, count: high)
    let square = { (at: SIMD2<Float>) -> (Int, Int)? in
      let (x, y) = (Int(at.x / Self.net), Int(at.y / Self.net))
      return at.x >= 0 && at.y >= 0 && x < wide && y < high ? (x, y) : nil
    }
    for piece in pieces {
      guard let (x, y) = square(piece.at) else { continue }
      front[y * wide + x] = min(front[y * wide + x], piece.deep)
      left[y] = min(left[y], piece.at.x)
      right[y] = max(right[y], piece.at.x)
    }
    for piece in pieces {
      guard let (x, y) = square(piece.at), piece.deep < front[y * wide + x] + 0.5 else { continue }
      whole += piece.size
      if let group = piece.group { seen[group, default: []].append(piece) }
    }
  }

  /// Icons with this radius, and this much between the middles of two of them.
  func placed(radius: Float, apart: Float) -> [MuscleMark] {
    let middle = size.x / 2
    // What can be seen of each muscle, on each side of the body, and the middle of that.
    var choices: [(group: Int, sides: [(on: SIMD2<Float>, isRight: Bool)])] = []
    for (group, all) in seen.sorted(by: { $0.key < $1.key }) {
      let much = { (some: [Piece]) in some.reduce(Float(0)) { $0 + $1.size } }
      // Only an edge of it is seen.
      guard much(all) > whole * 0.012 else { continue }
      let sides = [false, true].compactMap { isRight -> (on: SIMD2<Float>, isRight: Bool)? in
        let mine = all.filter { ($0.at.x > middle) == isRight }
        guard much(mine) > much(all) * 0.3 else { return nil }
        let mean = mine.reduce(SIMD2<Float>.zero) { $0 + $1.at * $1.size } / much(mine)
        return (
          mine.min { simd_distance($0.at, mean) < simd_distance($1.at, mean) }!.at, isRight
        )
      }
      choices.append((group, sides))
    }
    let fits = max(1, Int((size.y - 2 * radius) / apart) + 1)
    var best: (cost: Float, marks: [MuscleMark]) = (.infinity, [])
    // Few enough to try every way of sharing the sides.
    var pick = [Int](repeating: 0, count: choices.count)
    while true {
      let marks = [false, true].flatMap { isRight in
        column(
          zip(choices, pick).compactMap { choice, i in
            choice.sides[i].isRight == isRight ? (choice.group, choice.sides[i].on) : nil
          }, isRight: isRight, radius: radius, apart: apart)
      }
      let cost = marks.reduce(Float(0)) { sum, mark in
        let way = SIMD2(Float(mark.at.x - mark.on.x), Float(mark.at.y - mark.on.y))
        return sum + simd_length_squared(way)
      }
      // One side is never crowded while there is room on the other.
      let right = zip(choices, pick).count { $0.sides[$1].isRight }
      let crowd = max(0, max(right, choices.count - right) - fits)
      if cost + Float(crowd) * 1e6 < best.cost { best = (cost + Float(crowd) * 1e6, marks) }
      guard let next = pick.indices.first(where: { pick[$0] + 1 < choices[$0].sides.count }) else {
        break
      }
      for i in 0..<next { pick[i] = 0 }
      pick[next] += 1
    }
    return best.marks.sorted { $0.group < $1.group }
  }
  /// Icons on one side, each as near its muscle as the others let it.
  private func column(
    _ all: [(group: Int, on: SIMD2<Float>)], isRight: Bool, radius: Float, apart: Float
  ) -> [MuscleMark] {
    let all = all.sorted { $0.on.y < $1.on.y }
    var heights = all.map(\.on.y)
    // Pushes two that are too near each other apart, until none are.
    for _ in 0..<60 {
      for i in heights.indices.dropLast() where heights[i + 1] - heights[i] < apart {
        let more = (apart - heights[i + 1] + heights[i]) / 2
        heights[i] -= more
        heights[i + 1] += more
      }
      if let first = heights.first { heights[0] = max(first, radius) }
      if let last = heights.last { heights[heights.count - 1] = min(last, size.y - radius) }
    }
    // What is left of that, or all of them evenly when there is not room for so much between them.
    let gap = min(apart, (size.y - 2 * radius) / Float(max(1, all.count - 1)))
    var low = radius
    for i in heights.indices {
      heights[i] = max(heights[i], low)
      low = heights[i] + gap
    }
    var high = size.y - radius
    for i in heights.indices.reversed() {
      heights[i] = min(heights[i], high)
      high = heights[i] - gap
    }
    return zip(all, heights).map { one, y in
      let rows = max(0, Int((y - radius) / Self.net))...max(0, Int((y + radius) / Self.net))
      let edge = rows.filter(left.indices.contains).map { isRight ? right[$0] : left[$0] }
      let out = (isRight ? edge.max() : edge.min()).flatMap { $0.isFinite ? $0 : nil }
      let gap = radius + 5
      let x = isRight ? max(out ?? one.on.x, one.on.x) + gap : min(out ?? one.on.x, one.on.x) - gap
      return MuscleMark(
        group: one.group,
        at: CGPoint(x: CGFloat(min(size.x - radius, max(radius, x))), y: CGFloat(y)),
        on: CGPoint(x: CGFloat(one.on.x), y: CGFloat(one.on.y)))
    }
  }
}
