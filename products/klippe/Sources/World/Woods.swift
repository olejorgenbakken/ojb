import Driving
import Foundation

/// Trees that grow together in nature, and how. A type is only data: a new kind of tree is a case, a shape and a line in a type.
///
/// What grows with what is from the vegetation types of NIBIO and the articles on forests in Store norske leksikon. How close
/// they stand is a little thinner than in nature, since nobody sees far into it.
struct Woods: Equatable {
  enum Kind: CaseIterable {
    case spruce, pine, birch, beech, aspen, alder, rowan
  }

  /// One kind in a type. The shares of all of them are one in total.
  struct Tree: Equatable {
    var kind: Kind
    var share: Double
    /// Metres.
    var high: ClosedRange<Double>
    /// How thick the trunk is, in metres.
    var trunk: ClosedRange<Double>
  }

  /// What grows low between them.
  struct Low: Equatable {
    enum Kind: CaseIterable { case fern, heather, juniper, sapling, stone }
    var kind: Kind
    var share: Double
    /// How wide it is, in metres.
    var wide: ClosedRange<Double>
    var colour: UInt32
  }

  let trees: [Tree]
  let low: [Low]
  /// Two trunks are never closer than this, in metres.
  let apart: Double
  /// From 0, where they stand as even as planted, to 1, where each may stand anywhere there is room.
  let uneven: Double
  /// The share of the places for a tree that has one, where they stand closest and in a glade.
  let full: ClosedRange<Double>
  /// How often a tree is of the same kind as those around it.
  let gathered: Double
  let ground: UInt32
}

extension Woods {
  static let spruce = Woods(
    trees: [Tree(kind: .spruce, share: 0.88, high: 11...16, trunk: 0.24...0.42), Tree(kind: .birch, share: 0.12, high: 9...12, trunk: 0.16...0.26)],
    low: [Low(kind: .fern, share: 0.5, wide: 1.4...3, colour: 0x5E7A46), Low(kind: .sapling, share: 0.25, wide: 1...2, colour: 0x3F6A4C),
      Low(kind: .stone, share: 0.25, wide: 1...2.6, colour: 0x6E7A5C)],
    apart: 3, uneven: 0.8, full: 0.55...0.95, gathered: 0.6, ground: 0x3E5A3C)

  static let pine = Woods(
    trees: [Tree(kind: .pine, share: 0.9, high: 9...13, trunk: 0.24...0.45), Tree(kind: .birch, share: 0.1, high: 7...10, trunk: 0.14...0.2)],
    low: [Low(kind: .heather, share: 0.6, wide: 1.4...3.4, colour: 0x7A5E62), Low(kind: .juniper, share: 0.2, wide: 0.8...1.4, colour: 0x4E6A54),
      Low(kind: .stone, share: 0.2, wide: 1.2...3, colour: 0x8A8C82)],
    apart: 4, uneven: 0.9, full: 0.4...0.75, gathered: 0.3, ground: 0x77806A)

  static let mixed = Woods(
    trees: [
      Tree(kind: .spruce, share: 0.4, high: 9...15, trunk: 0.2...0.4), Tree(kind: .pine, share: 0.25, high: 11...15, trunk: 0.24...0.42),
      Tree(kind: .birch, share: 0.25, high: 9...12, trunk: 0.16...0.26), Tree(kind: .aspen, share: 0.1, high: 10...13, trunk: 0.2...0.32),
    ],
    low: [Low(kind: .fern, share: 0.55, wide: 1.4...3, colour: 0x6B8A48), Low(kind: .sapling, share: 0.3, wide: 1...2.4, colour: 0x3F6A4C),
      Low(kind: .stone, share: 0.15, wide: 1...2.6, colour: 0x6E7A5C)],
    apart: 3.2, uneven: 0.9, full: 0.5...0.9, gathered: 0.5, ground: 0x4C6440)

  static let beech = Woods(
    trees: [Tree(kind: .beech, share: 1, high: 13...16, trunk: 0.34...0.6)],
    low: [Low(kind: .fern, share: 0.3, wide: 1...2, colour: 0x7C8A4C), Low(kind: .stone, share: 0.7, wide: 1...2.2, colour: 0x7E7468)],
    apart: 5, uneven: 0.8, full: 0.7...0.95, gathered: 0, ground: 0x7E5638)

  static let mountain = Woods(
    trees: [Tree(kind: .birch, share: 0.92, high: 5...9, trunk: 0.12...0.24), Tree(kind: .rowan, share: 0.08, high: 5...8, trunk: 0.1...0.18)],
    low: [Low(kind: .heather, share: 0.5, wide: 1.4...3.6, colour: 0x76704A), Low(kind: .juniper, share: 0.25, wide: 1.2...2.2, colour: 0x56705A),
      Low(kind: .stone, share: 0.25, wide: 1.4...3.6, colour: 0x8C8E8A)],
    apart: 3, uneven: 1, full: 0.25...0.8, gathered: 0.4, ground: 0x6C7448)

  static let wet = Woods(
    trees: [
      Tree(kind: .alder, share: 0.5, high: 9...12, trunk: 0.16...0.28), Tree(kind: .birch, share: 0.25, high: 9...12, trunk: 0.15...0.24),
      Tree(kind: .spruce, share: 0.25, high: 9...14, trunk: 0.2...0.34),
    ],
    low: [Low(kind: .fern, share: 0.9, wide: 1.4...3.2, colour: 0x7A9450), Low(kind: .sapling, share: 0.1, wide: 1...2, colour: 0x3F6A4C)],
    apart: 2.4, uneven: 1, full: 0.2...0.9, gathered: 0.7, ground: 0x44583A)

  static let all = [spruce, pine, mixed, beech, mountain, wet]

  /// The one a track has, from a draw of its own, so that nothing else on the track is changed by it.
  static func of(_ track: Track) -> Woods {
    var random = SeededRandom(state: track.seed ^ 0xF0E5)
    return all.randomElement(using: &random)!
  }
}

extension Woods.Kind {
  /// Where on its height the crown begins, and how wide it is at its widest, for each metre of height.
  var crown: (from: Double, wide: Double) {
    switch self {
    case .spruce: (0.08, 0.32)
    case .pine: (0.58, 0.42)
    case .birch: (0.3, 0.4)
    case .beech: (0.38, 0.52)
    case .aspen: (0.42, 0.32)
    case .alder: (0.24, 0.4)
    case .rowan: (0.3, 0.5)
    }
  }

  var colours: (bark: UInt32, leaves: UInt32) {
    switch self {
    case .spruce: (0x6A5648, 0x35583F)
    case .pine: (0x8A6A50, 0x4F7254)
    case .birch: (0xA59D88, 0x7F9A4A)
    case .beech: (0x8E918C, 0x6E9A46)
    case .aspen: (0x99A088, 0x86A45C)
    case .alder: (0x5A5048, 0x4C7040)
    case .rowan: (0x8C8478, 0x7C8E48)
    }
  }

  /// How far out from its middle it reaches, at the most, between two heights over the ground.
  func reach(_ high: Double, _ trunk: Double, between low: Double, and top: Double) -> Double {
    let (from, wide) = (crown.from * high, crown.wide * high)
    guard top > from, low < high else { return trunk / 2 }
    guard self == .spruce else { return wide / 2 }
    // A spruce gets narrower all the way up.
    return max(trunk / 2, wide / 2 * (high - max(low, from)) / (high - from))
  }
}

extension Woods.Low.Kind {
  /// How high it is for each metre it is wide.
  var high: Double {
    switch self {
    case .fern: 0.42
    case .heather: 0.24
    case .juniper: 1.3
    case .sapling: 2
    case .stone: 0.55
    }
  }
}

extension Woods {
  /// One tree where it stands: metres right of the middle of the road, and along it.
  struct Planted: Equatable {
    var kind: Kind
    var x: Double
    var z: Double
    var high: Double
    var trunk: Double
    /// Numbers of its own, for how it is turned and how light it is.
    var random: SeededRandom
  }

  /// How far out from the road trees are.
  static let out = 30.0
  /// From the edge of the road and out to the nearest branch or trunk.
  static let beside = 1.2
  /// So far ahead of the car the road is never behind a tree: to the landing after the next jump.
  static let sight = 60.0
  /// Metres without trees to each side of where a way is chosen.
  static let choice = 9.0
  /// Over the road, in what heights the eye can be.
  private static let eye = -1.0...9.0
  /// The places for trees are in rows that never follow the road, or the rows would be seen.
  private static let turn = SIMD2(cos(0.47), sin(0.47))

  /// The numbers of one place, which are the same whichever way it is seen from, and also when more of the track is made.
  private static func random(_ cell: SIMD2<Int>, _ kind: UInt64, _ seed: UInt64) -> SeededRandom {
    let (x, y) = (UInt64(bitPattern: Int64(cell.x)), UInt64(bitPattern: Int64(cell.y)))
    var random = SeededRandom(state: seed ^ (x &* 0x9E37_79B9_7F4A_7C15) ^ (y &* 0xC2B2_AE3D_27D4_EB4F) ^ (kind << 56))
    _ = random.next()
    return random
  }

  /// The trees along one way. Each place in the world has at most one, whatever way it is seen from.
  func planted(on site: Site) -> [Planted] {
    let step = apart / (1 - 0.55 * uneven)
    let ends = (from: max(-60, site.from), to: site.end)
    guard ends.from < ends.to else { return [] }
    // At the same places as `Stretch.middle`, so that two ways are as far from what is between them.
    let starts = [ends.from] + site.track.choices.map(\.end).filter { $0 > ends.from && $0 < ends.to }
    let zs = zip(starts, starts.dropFirst() + [ends.to]).flatMap { Array(stride(from: $0, to: $1, by: 4)) }
    let own = zs.map { site.path.flat($0) }
    // Before a way is chosen nobody knows how the road goes on, so a tree right there would stand somewhere else after it.
    let choices = site.track.choices.map(\.end)
    let clear = Self.lines(of: site, from: ends.from, to: ends.to)
    var cells: Set<SIMD2<Int>> = []
    let around = Int((Self.out / step).rounded(.up))
    for middle in own {
      let cell = Self.cell(middle, step)
      for x in -around...around { for y in -around...around { cells.insert(cell &+ [x, y]) } }
    }
    // By squares as wide as trees reach, or each place for a tree would be held against all of every way.
    var (mineNear, theirsNear): ([SIMD2<Int>: [Int]], [SIMD2<Int>: [SIMD2<Double>]]) = ([:], [:])
    func bucket(_ at: SIMD2<Double>) -> SIMD2<Int> { Self.group(at, Self.out) }
    for index in own.indices { mineNear[bucket(own[index]), default: []].append(index) }
    // Only of other ways.
    for one in site.taken where one.piece == nil {
      let at = SIMD2(Double(one.place.x), Double(one.place.z))
      theirsNear[bucket(at), default: []].append(at)
    }
    let seed = site.track.seed
    return cells.sorted { ($0.x, $0.y) < ($1.x, $1.y) }.compactMap { cell in
      var random = Self.random(cell, 1, seed)
      let inside = SIMD2(Double.random(in: 0...1, using: &random), Double.random(in: 0...1, using: &random)) * (step - apart)
      let there = SIMD2(Double(cell.x), Double(cell.y)) * step + inside
      let at = SIMD2(there.x * Self.turn.x - there.y * Self.turn.y, there.x * Self.turn.y + there.y * Self.turn.x)
      // Those around it have a kind and a glade in common.
      var near = Self.random(Self.group(at, 13), 2, seed)
      let (theirs, open) = (Double.random(in: 0..<1, using: &near), Double.random(in: 0...1, using: &near))
      let mine = Double.random(in: 0..<1, using: &random)
      let isLike = Double.random(in: 0..<1, using: &random) < gathered
      let tree = tree(isLike ? theirs : mine)
      let (high, trunk) = (Double.random(in: tree.high, using: &random), Double.random(in: tree.trunk, using: &random))
      guard Double.random(in: 0..<1, using: &random) < full.lowerBound + (full.upperBound - full.lowerBound) * open else { return nil }
      // It belongs to the way that is nearest.
      let here = bucket(at)
      var (away, nearest) = (-1, Double.infinity)
      for x in -1...1 { for y in -1...1 { for index in mineNear[here &+ [x, y]] ?? [] {
        let far = Self.squared(own[index] - at)
        if far < nearest || far == nearest && index < away { (away, nearest) = (index, far) }
      } } }
      guard nearest < Self.out * Self.out else { return nil }
      for x in -1...1 { for y in -1...1 { for other in theirsNear[here &+ [x, y]] ?? [] {
        let there = Self.squared(other - at)
        if there < nearest || there == nearest && !site.isFirst { return nil }
      } } }
      var (x, z) = (0.0, zs[away])
      for _ in 0..<3 {
        let (heading, off) = (Double(site.path.heading(at: z)), at - site.path.flat(z))
        (x, z) = (off.x * cos(heading) - off.y * sin(heading), z + off.x * sin(heading) + off.y * cos(heading))
      }
      // Nor one that is nearest to the road on the other side of a choice.
      let isAtChoice = choices.contains { abs($0 - z) < Self.choice || ($0 > z) != ($0 > zs[away]) }
      guard z >= ends.from, z < ends.to, !isAtChoice else { return nil }
      let up = site.top(z) - site.floor(x, z)
      let reach = tree.kind.reach(high, trunk, between: up + Self.eye.lowerBound, and: up + Self.eye.upperBound)
      // In a jump too the car has the air between the two platforms to itself.
      let roads = [site.track.platforms.last { $0.start <= z }, site.track.platforms.first { $0.end >= z }].compactMap { $0 }
      guard !roads.contains(where: { abs($0.centre.x - x) < $0.size.x / 2 + reach + Self.beside }) else { return nil }
      guard site.hasNoRoad(x, z, reach + Self.beside), !clear.contains(where: { Self.squared($0 - at) < (reach + 1) * (reach + 1) }) else { return nil }
      return Planted(kind: tree.kind, x: x, z: z, high: high, trunk: trunk, random: random)
    }
  }

  /// Some trees of one kind further out than `out`, where they are seen from above and through the haze.
  struct Grove: Equatable {
    var kind: Kind
    /// Its middle in the world, and how far along the road that is.
    var at: SIMD2<Double>
    var z: Double
    var high: Double
    var shade: Float
    var turn: Float
    /// Metres across for each metre of height.
    static let wide = 4.0 / 3
    /// How many trees are in it.
    static func count(_ kind: Kind) -> Double { kind == .spruce ? 9 : 4 }
  }

  /// As many trees as this type has beside the road. They are laid from all the ways that are known, or they would come and go where one
  /// is chosen.
  func groves(on ground: Ground, of track: Track) -> [Grove] {
    let step = apart / (1 - 0.55 * uneven)
    let size = trees.reduce(0) { $0 + $1.share * ($1.high.lowerBound + $1.high.upperBound) / 2 } * Grove.wide
    let last = track.nextChoice == nil && !track.horizon.isEmpty ? track.length + Horizon.opens : .infinity
    return ground.squares(of: size).compactMap { cell in
      var random = Self.random(cell, 3, track.seed)
      let off = SIMD2(Double.random(in: -2...2, using: &random), Double.random(in: -2...2, using: &random))
      let at = (SIMD2(Double(cell.x), Double(cell.y)) + 0.5) * size + off
      guard let way = ground.nearest(at), way.away > Self.out + size / 4, way.z < last else { return nil }
      let tree = tree(.random(in: 0..<1, using: &random))
      let (high, shade) = (Double.random(in: tree.high, using: &random), Float.random(in: 0.8...1.12, using: &random))
      let (turn, open) = (Float.random(in: 0...6, using: &random), Double.random(in: full, using: &random))
      guard Double.random(in: 0..<1, using: &random) * Grove.count(tree.kind) < size * size / (step * step) * open else { return nil }
      return Grove(kind: tree.kind, at: at, z: way.z, high: high, shade: shade, turn: turn)
    }
  }

  func tree(_ share: Double) -> Tree {
    var left = share
    return trees.first { left -= $0.share; return left < 0 } ?? trees[0]
  }

  func low(using random: inout SeededRandom) -> Low {
    var left = Double.random(in: 0..<1, using: &random)
    return low.first { left -= $0.share; return left < 0 } ?? low[0]
  }

  /// Where the eye looks: across the inside of a bend, and between two ways to their signs. One for each square metre is enough.
  private static func lines(of site: Site, from: Double, to: Double) -> [SIMD2<Double>] {
    var all: Set<SIMD2<Int>> = []
    for z in stride(from: (from / 5).rounded(.up) * 5, to: to, by: 5) {
      let eye = site.path.flat(z - 7)
      for ahead in stride(from: 20, through: sight, by: 10) where z + ahead < to && !site.track.choices.contains(where: { $0.end > z && $0.end < z + ahead }) {
        let way = site.path.flat(z + ahead) - eye
        for share in stride(from: 0, through: 1, by: 1 / ahead) { all.insert(group(eye + way * share, 1)) }
      }
    }
    return all.map { [Double($0.x) + 0.5, Double($0.y) + 0.5] }
  }

  private static func squared(_ one: SIMD2<Double>) -> Double { one.x * one.x + one.y * one.y }
  private static func group(_ at: SIMD2<Double>, _ size: Double) -> SIMD2<Int> { [Int((at.x / size).rounded(.down)), Int((at.y / size).rounded(.down))] }
  private static func cell(_ at: SIMD2<Double>, _ step: Double) -> SIMD2<Int> {
    group([at.x * turn.x + at.y * turn.y, at.y * turn.x - at.x * turn.y], step)
  }
}

extension Path {
  /// Where the middle of the road is, seen from above.
  fileprivate func flat(_ z: Double) -> SIMD2<Double> {
    let at = place([0, 0, z])
    return [Double(at.x), Double(at.z)]
  }
}
