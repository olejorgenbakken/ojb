import Driving
import Shapes

/// Where the signs of what is on the car stand in the workshop: over it or under it, just outside its outline, each with a
/// line to its own part. In points from the top left.
public struct Around: Equatable, Sendable {
  public struct Sign: Equatable, Sendable {
    public let upgrade: Upgrade
    /// The middle of the sign.
    public var at: SIMD2<Float>
    /// Where the line ends.
    public let part: SIMD2<Float>
    /// Behind something the line ends at the outline of the car, without a dot.
    public let isSeen: Bool
    public let isUnder: Bool
  }

  /// A block of the car as it stands, and the upgrade it is there for.
  struct Block: Sendable {
    let upgrade: Upgrade?
    let transform: Transform
  }

  public struct Room: Equatable, Sendable {
    public var across: ClosedRange<Float>
    public var down: ClosedRange<Float>
    public var sign: Float
    /// From the car to the signs, and over it once more for what is on its way to the roof.
    public var gap: Float = 9
    public var roof: Float = 28
    /// From here to the lower right corner is the nut and its number.
    public var nut: SIMD2<Float> = [.infinity, .infinity]
    public init(across: ClosedRange<Float>, down: ClosedRange<Float>, sign: Float) { (self.across, self.down, self.sign) = (across, down, sign) }
    /// From the middle of one sign to the next.
    var step: Float { sign + 12 }
    var most: Int { Int((across.upperBound - across.lowerBound + 12) / step) }
  }

  public let signs: [Sign]
  /// How large each is.
  public let size: Float
  /// The car from left to right: how high up it is there, and how low.
  private let car: [SIMD2<Float>]
  /// The highest and the lowest of the car.
  public let outline: ClosedRange<Float>

  /// What belongs over the car, and what belongs under it.
  static let top: Set<Upgrade> = [.wings, .airBrake, .headlights]
  static let under: Set<Upgrade> = [.chains, .hydraulics, .jets]

  init(_ owned: [Upgrade], on blocks: [Block], seen by: View, in room: Room) {
    let columns = 0...Int(room.across.upperBound) + 4
    var over = [Float](repeating: .infinity, count: columns.count), below = [Float](repeating: -.infinity, count: columns.count)
    for block in blocks {
      let corners = (0..<8).map { by.point(block.transform.corner($0)) }
      for a in corners.indices {
        for b in corners.indices where corners[a].x <= corners[b].x {
          let (from, to) = (max(columns.lowerBound, Int(corners[a].x)), min(columns.upperBound, Int(corners[b].x)))
          guard from <= to else { continue }
          for x in from...to {
            let share = max(0, min(1, (Float(x) - corners[a].x) / max(1, corners[b].x - corners[a].x)))
            let y = corners[a].y + (corners[b].y - corners[a].y) * share
            over[x] = min(over[x], y)
            below[x] = max(below[x], y)
          }
        }
      }
    }
    let half = room.sign / 2
    let highest = over.min()!, lowest = below.max()!
    outline = highest...max(highest, lowest)
    size = room.sign
    car = columns.map { [over[$0], below[$0]] }

    let ends = owned.map { upgrade -> End in
      let own = blocks.filter { $0.upgrade == upgrade }
      let places = own.flatMap { block in Self.grid.map { block.transform.point($0) } }
      let others = blocks.filter { $0.upgrade != upgrade }
      let inside = places.map { ($0, by.point($0)) }.filter { room.across.contains($0.1.x) && room.down.contains($0.1.y) }
      let open = inside.filter { place in !others.contains { $0.transform.blocks(from: by.eye, to: place.0) } }.map(\.1)
      // What is under the car is told by the gap, also when a wheel is before it.
      let isSeen = !open.isEmpty || Self.under.contains(upgrade)
      let all = open.isEmpty ? (inside.isEmpty ? places.map { by.point($0) } : inside.map(\.1)) : open
      guard !all.isEmpty else { return End(upgrade: upgrade, part: [0, highest], isSeen: false) }
      let middle = all.reduce(.zero, +) / Float(all.count)
      // A wing is wide, and is told at its end, away from the other signs. The nearest of the two is the easiest to see.
      if upgrade == .wings, isSeen {
        let (left, right) = (room.across.lowerBound + half, room.across.upperBound - half)
        for wing in own.sorted(by: { ($0.transform.w.xyz - by.eye).length < ($1.transform.w.xyz - by.eye).length }) {
          let reach = Self.grid.map { wing.transform.point($0) }.filter { place in !others.contains { $0.transform.blocks(from: by.eye, to: place) } }
            .map(by.point).filter { $0.x > left && $0.x < right && room.down.contains($0.y) }
          let far = reach.max { min($0.x - left, right - $0.x) > min($1.x - left, right - $1.x) }
          if let far { return End(upgrade: upgrade, part: far, isSeen: true) }
        }
      }
      return End(upgrade: upgrade, part: all.min { Self.away($0, middle) < Self.away($1, middle) }!, isSeen: isSeen)
    }

    /// The outline over and under a sign with its middle there.
    let edges = columns.map { x -> (over: Float, under: Float) in
      let near = max(0, x - Int(half) - 3)...min(columns.upperBound, x + Int(half) + 3)
      return (over[near].min()!, below[near].max()!)
    }
    func edge(_ x: Float, _ isUnder: Bool) -> Float {
      let edge = edges[max(0, min(columns.upperBound, Int(x.rounded())))]
      return isUnder ? edge.under + room.gap + half : edge.over - room.gap - half
    }
    let range = (room.across.lowerBound + half)...(room.across.upperBound - half)

    /// One row, in this order. With `isBeside` the first and the last come down beside the car, where it is low.
    func row(_ those: [End], isUnder: Bool, isBeside: Bool, isClear: Bool) -> [Sign] {
      // Not over the nut, which is at the right under the car.
      let range = isUnder && isClear ? range.lowerBound...max(range.lowerBound, min(range.upperBound, room.nut.x - half)) : range
      let limit = isUnder ? room.down.upperBound - half : room.down.lowerBound + half
      let wanted = those.map(\.part.x)
      var xs = Self.apart(wanted, step: room.step, in: range)
      // What reaches too far up or down has the signs at its two sides.
      func isTooFar(_ y: Float) -> Bool { isUnder ? y > limit : y < limit }
      if xs.contains(where: { isTooFar(edge($0, isUnder)) }) {
        let tall = over.indices.filter { isTooFar(isUnder ? below[$0] + room.gap + half : over[$0] - room.gap - half) }
        let (from, to) = (Float(tall.first!) - half - 4, Float(tall.last!) + half + 4)
        var best = Float.infinity
        for left in 0...those.count {
          let need = (Float(max(0, left - 1)) * room.step, Float(max(0, those.count - left - 1)) * room.step)
          guard left == 0 || from - range.lowerBound >= need.0, left == those.count || range.upperBound - to >= need.1 else { continue }
          var new = left == 0 ? [] : Self.apart(Array(wanted[..<left]), step: room.step, in: range.lowerBound...from)
          new += left == those.count ? [] : Self.apart(Array(wanted[left...]), step: room.step, in: to...range.upperBound)
          let cost = zip(new, wanted).reduce(Float(0)) { $0 + ($1.0 - $1.1) * ($1.0 - $1.1) }
          if cost < best { (best, xs) = (cost, new) }
        }
      }
      let own = xs.map { edge($0, isUnder) }
      let inner = isBeside && own.count > 2 ? Array(own.dropFirst().dropLast()) : own
      let nearest = isUnder ? min(limit, inner.max()!) : inner.min()!
      let line = isUnder ? nearest : max(min(limit, nearest), nearest - room.roof)
      return those.indices.map { i in
        var y = line
        if isBeside, i == 0 || i == those.count - 1 { y = isUnder ? own[i] : own[i] - line > room.step ? own[i] : min(own[i], line) }
        y = max(room.down.lowerBound + half, min(room.down.upperBound - half, y))
        var part = those[i].part
        if !those[i].isSeen {
          let outline = (isUnder ? below : over)[Int(xs[i])]
          part = [xs[i], outline.isFinite ? outline : part.y]
        }
        return Sign(upgrade: those[i].upgrade, at: [xs[i], y], part: part, isSeen: those[i].isSeen, isUnder: isUnder)
      }
    }
    func wrong(_ signs: [Sign]) -> Problems {
      let covering = signs.filter { sign in
        // A row that is kept clear of the nut ends just there, and rounding must not count it.
        sign.at.x + half > room.nut.x + 0.01 && sign.at.y + half > room.nut.y
          || (Int(sign.at.x - half)...Int(sign.at.x + half)).contains { sign.at.y + half > over[$0] && sign.at.y - half < below[$0] }
      }.count
      var close = 0, hidden = 0
      for a in signs {
        for b in signs where a.upgrade != b.upgrade {
          if max(abs(a.at.x - b.at.x), abs(a.at.y - b.at.y)) < room.sign + 4 { close += 1 }
          if Self.cuts(a.at, a.part, b.at, half) { hidden += 1 }
        }
      }
      return Problems(covering: covering, close: close / 2, crossings: Self.crossings(signs), hidden: hidden)
    }

    // There are six at the most, so each way to share them between over and under is tried, and the shortest lines win.
    let sorted = ends.sorted { $0.part.x < $1.part.x }
    var best: (signs: [Sign], problems: Problems, cost: Float) = ([], Problems(), .infinity)
    for share in 0..<(1 << sorted.count) {
      let those = [false, true].map { isUnder in sorted.indices.filter { (share >> $0 & 1 == 1) == isUnder }.map { sorted[$0] } }
      guard those.allSatisfy({ $0.count <= room.most }) else { continue }
      for way in 0..<4 {
        let signs = [0, 1].flatMap { those[$0].isEmpty ? [] : row(those[$0], isUnder: $0 == 1, isBeside: way & 1 == 1, isClear: way & 2 == 2) }
        let found = wrong(signs)
        // A wheel and what is under the car belong below, also when the way over is a little shorter.
        let above: Int = signs.filter { (sign: Sign) -> Bool in (sign.isUnder ? Self.top : Self.under).contains(sign.upgrade) }.count
        let cost = signs.reduce(Float(found.count) * 1000 + Float(above) * 200) { $0 + Self.away($1.at, $1.part).squareRoot() }
        if cost < best.cost { best = (signs, found, cost) }
      }
    }
    // Two of a row whose lines cross change places.
    for i in best.signs.indices where best.problems.crossings > 0 {
      for j in best.signs.indices where j > i && best.signs[i].isUnder == best.signs[j].isUnder {
        var other = best.signs
        (other[i].at, other[j].at) = (other[j].at, other[i].at)
        let found = wrong(other)
        if found.count < best.problems.count { (best.signs, best.problems) = (other, found) }
      }
    }
    (signs, problems) = (best.signs, best.problems)
  }

  /// Whether a finger there is on the car itself.
  public func isOnCar(_ x: Double, _ y: Double) -> Bool {
    car.indices.contains(Int(x)) && Float(y) > car[Int(x)].x - 8 && Float(y) < car[Int(x)].y + 8
  }

  /// What is wrong: signs that cover the car or the nut, signs too close to each other, lines that cross, and lines behind another sign.
  public struct Problems: Equatable, Sendable {
    public var covering = 0, close = 0, crossings = 0, hidden = 0
    public var count: Int { covering + close + crossings + hidden }
  }
  public let problems: Problems

  private struct End { let upgrade: Upgrade; let part: SIMD2<Float>; let isSeen: Bool }

  private static func cuts(_ from: SIMD2<Float>, _ to: SIMD2<Float>, _ sign: SIMD2<Float>, _ half: Float) -> Bool {
    (0...24).contains { step in
      let at: SIMD2<Float> = from + (to - from) * (Float(step) / 24)
      return abs(at.x - sign.x) < half && abs(at.y - sign.y) < half
    }
  }

  /// As near to where they want to be as they can, in the same order.
  static func apart(_ wanted: [Float], step: Float, in range: ClosedRange<Float>) -> [Float] {
    var blocks: [(sum: Float, count: Int)] = []
    for (i, x) in wanted.enumerated() {
      blocks.append((x - Float(i) * step, 1))
      while blocks.count > 1, blocks[blocks.count - 2].sum / Float(blocks[blocks.count - 2].count) > blocks.last!.sum / Float(blocks.last!.count) {
        let last = blocks.removeLast()
        blocks[blocks.count - 1].sum += last.sum
        blocks[blocks.count - 1].count += last.count
      }
    }
    let highest = max(range.lowerBound, range.upperBound - Float(wanted.count - 1) * step)
    return blocks.flatMap { block in Array(repeating: max(range.lowerBound, min(highest, block.sum / Float(block.count))), count: block.count) }
      .enumerated().map { $1 + Float($0) * step }
  }

  private static func away(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float { let to: SIMD2<Float> = a - b; return (to * to).sum() }

  static func crossings(_ signs: [Sign]) -> Int {
    func side(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>) -> Bool { (b.x - a.x) * (c.y - a.y) > (b.y - a.y) * (c.x - a.x) }
    var count = 0
    for i in signs.indices {
      for j in signs.indices where j > i {
        let (a, b, c, d) = (signs[i].at, signs[i].part, signs[j].at, signs[j].part)
        if side(a, c, d) != side(b, c, d), side(a, b, c) != side(a, b, d) { count += 1 }
      }
    }
    return count
  }

  /// Over all of a block, from the middle.
  private static let grid: [SIMD3<Float>] = {
    let steps: [Float] = [-0.48, -0.24, 0, 0.24, 0.48]
    return steps.flatMap { x in steps.flatMap { y in steps.map { SIMD3(x, y, $0) } } }.filter { max(abs($0.x), abs($0.y), abs($0.z)) > 0.4 }
  }()
}

extension Around {
  /// The eye, and the size of the screen in points.
  struct View: Sendable {
    let eye: SIMD3<Float>, forward: SIMD3<Float>, right: SIMD3<Float>, up: SIMD3<Float>, half: SIMD2<Float>, size: SIMD2<Float>
    init(_ camera: Camera, size: SIMD2<Float>) {
      (eye, forward, right, up, half, self.size) = (camera.eye, camera.forward, camera.right, camera.up, camera.half, size)
    }
    func point(_ at: SIMD3<Float>) -> SIMD2<Float> {
      let away = at - eye
      let far = max(0.1, away.dot(forward))
      return [(away.dot(right) / far / half.x + 1) / 2 * size.x, (1 - away.dot(up) / far / half.y) / 2 * size.y]
    }
  }
}

extension Transform {
  func point(_ at: SIMD3<Float>) -> SIMD3<Float> {
    var to: SIMD3<Float> = w.xyz + x.xyz * at.x
    to += y.xyz * at.y
    to += z.xyz * at.z
    return to
  }
  func corner(_ i: Int) -> SIMD3<Float> { point([i & 1 == 0 ? -0.5 : 0.5, i & 2 == 0 ? -0.5 : 0.5, i & 4 == 0 ? -0.5 : 0.5]) }

  /// Whether the block is between the two.
  func blocks(from eye: SIMD3<Float>, to place: SIMD3<Float>) -> Bool {
    func own(_ v: SIMD3<Float>) -> SIMD3<Float> { [v.dot(x.xyz) / x.xyz.dot(x.xyz), v.dot(y.xyz) / y.xyz.dot(y.xyz), v.dot(z.xyz) / z.xyz.dot(z.xyz)] }
    let from = own(eye - w.xyz), way = own(place - eye)
    var (first, last): (Float, Float) = (0, 0.985)
    for axis in 0..<3 {
      if abs(way[axis]) < 1e-6 {
        if abs(from[axis]) > 0.5 { return false }
        continue
      }
      let (a, b) = ((-0.5 - from[axis]) / way[axis], (0.5 - from[axis]) / way[axis])
      first = max(first, min(a, b))
      last = min(last, max(a, b))
    }
    return first < last
  }
}
