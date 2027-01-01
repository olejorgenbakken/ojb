import Driving
import Foundation
import Shapes

/// A track as far as it is drawn: metres along it.
struct Stretch {
  let track: Track
  let path: Path
  var from: Double
  var to: Double
  /// Where all of this is.
  let biome: Biome
  /// Where the road ends here. What stands beside it goes on, or it would be empty behind the mountain with the tunnel.
  var roadEnds = Double.infinity

  var last: Double { min(track.nextChoice?.end ?? track.length + 320, to) }

  /// From one choice to the next. Before a way is chosen it is a stretch of its own, and what stands beside it must stay where it is.
  private var pieces: [Range<Double>] {
    let first = max(-60, from)
    let ends = [first] + track.choices.prefix(track.ways.count).map(\.end).filter { $0 > first && $0 < last } + [max(first, last)]
    return zip(ends, ends.dropFirst()).map { $0..<$1 }
  }

  /// Where its middle goes, every fourth metre, and which piece that is.
  var middle: [(place: SIMD3<Float>, piece: Range<Double>)] {
    let last = min(to, track.nextChoice?.end ?? track.length + 60)
    return pieces.flatMap { piece in stride(from: piece.lowerBound, to: min(last, piece.upperBound), by: 4).map { (path.place([0, 0, $0]), piece) } }
  }

  /// Where its road is, every fourth metre, and how far it goes to each side. Right after a choice that is far from the middle.
  var road: [(place: SIMD3<Float>, side: Double, piece: Range<Double>)] {
    let pieces = pieces
    return (track.platforms + track.below).flatMap { platform in
      stride(from: platform.start, to: platform.end + 4, by: 4).map { min($0, platform.end) }.filter { $0 >= from && $0 <= last }
        .map { z in (path.place([platform.centre.x, 0, z]), platform.size.x / 2, pieces.last { $0.lowerBound <= z } ?? 0..<0) }
    }
  }
}

/// Where one way is built: what stands there already, and what can be put there.
struct Site {
  let track: Track
  let path: Path
  let palette: Palette
  /// Nothing stands where the ledges are, and the road to the first one.
  private let kept: [Box]
  let biome: Biome
  /// Metres along the track that are built here.
  let from: Double
  let last: Double
  private let ground: Ground
  /// Where the ways go, and which piece of this one it is.
  let taken: [(place: SIMD3<Float>, piece: Range<Double>?)]
  /// It has what is as near to another way as to this one, also when one of them is taken.
  let isFirst: Bool
  private let roads: [(place: SIMD3<Float>, side: Double, piece: Range<Double>?)]

  private(set) var solids: [Rock.Solid] = []
  private var looks: [(mesh: Int, casts: Bool, colour: SIMD3<Float>, turn: Double, isSecret: Bool)] = []
  /// What nothing stands on, and nothing is carried by.
  private var loose: [Rock.Still] = []

  init(_ stretch: Stretch, beside others: [Stretch], on ground: Ground, _ palette: Palette) {
    (track, path, from, last, biome) = (stretch.track, stretch.path, stretch.from, stretch.last, stretch.biome)
    (self.ground, self.palette) = (ground, palette)
    let (before, after) = (stretch.track.before.edge, stretch.track.after?.edge)
    kept = [Rock.approach(stretch.track)] + [before, after].compactMap { $0 }.map { edge in
      Box(centre: edge - [0, 0.5, Ledge.deep / 2], size: [Ledge.wide, 1, Ledge.deep])
    }
    taken = others.flatMap(\.middle).map { ($0.place, nil) } + stretch.middle.map { ($0.place, $0.piece) }
    roads = others.flatMap(\.road).map { ($0.place, $0.side, nil) } + stretch.road.map { ($0.place, $0.side, $0.piece) }
    func order(_ one: Stretch) -> [Int] { one.track.ways.map { [Side.left, .middle, .right].firstIndex(of: $0)! } }
    // The way that this one goes out from ends where it begins.
    isFirst = !others.contains { order($0).lexicographicallyPrecedes(order(stretch)) && !order(stretch).starts(with: order($0)) }
    // As high as the ground that is drawn, for what stands on it, and under all of a platform that goes on past what is built.
    let end = track.platforms.filter { $0.start < stretch.last }.map(\.end).max() ?? 0
    let wide = min(16, biome.setting.fine / 2)
    for z in stride(from: max(-96, (from / wide).rounded(.down) * wide), to: max(last, end), by: wide) {
      for x in stride(from: -80.0, to: 80, by: wide) {
        let top = [floor(x, z), floor(x + wide, z), floor(x, z + wide), floor(x + wide, z + wide)].max()!
        solids.append(Rock.Solid(low: [x, top - 40, z], high: [x + wide, top, z + wide], isGround: true))
      }
    }
  }

  var still: [Rock.Still] {
    loose + zip(solids.filter { !$0.isGround }, looks).map { solid, look in
      let (middle, size) = ((solid.low + solid.high) / 2, solid.high - solid.low)
      let place = path.transform(at: middle, turn: Float(look.turn), scale: SIMD3<Float>(size))
      return (middle.z, look.mesh, Instance(place, grey: 1, colour: look.colour, castsShadow: look.casts), nil, look.isSecret, nil)
    }
  }

  // MARK: What is there

  /// The same for the same place, also when more of the track is made later.
  func random(_ place: Double, _ kind: UInt64) -> SeededRandom {
    SeededRandom(state: place.bitPattern &* 31 &+ track.platforms[0].size.z.bitPattern &+ kind)
  }

  /// How high the ground is, as the rules count height.
  func floor(_ x: Double, _ z: Double) -> Double {
    ground.height(at: path.place([x, 0, z])) - Double(path.height(at: z))
  }

  /// The road that is nearest.
  func top(_ z: Double) -> Double { track.platforms.min { abs($0.centre.z - z) < abs($1.centre.z - z) }?.top ?? 0 }

  /// Whether no other way goes within so many metres, nor another piece of this one.
  func isFree(_ x: Double, _ z: Double, _ room: Double) -> Bool {
    let middle = path.place([x, 0, z])
    return !taken.contains { (($0.place - middle) * [1, 0, 1]).length < Float(room) && $0.piece?.contains(z) != true }
  }

  /// The same, and nor does this one.
  func isEmpty(_ x: Double, _ z: Double, _ room: Double) -> Bool {
    isFree(x, z, room + 5) && hasNoRoad(x, z, room)
  }

  /// Whether no road, on this way or another, is within so many metres.
  func hasNoRoad(_ x: Double, _ z: Double, _ room: Double) -> Bool {
    let place = path.place([x, 0, z])
    return !(track.platforms + kept + track.below).contains {
      $0.start < z + room && $0.end > z - room && abs($0.centre.x - x) < $0.size.x / 2 + room
    } && !roads.contains { (($0.place - place) * [1, 0, 1]).length < Float($0.side + room) && $0.piece?.contains(z) != true }
  }

  /// Where what stands beside the road ends.
  var end: Double {
    let opens = track.nextChoice == nil && !track.horizon.isEmpty && biome.setting.isClose
    return opens ? min(last, track.length + Horizon.opens) : last
  }

  /// Along the part that is built here, at the same places also when more is built later.
  func places(from first: Double = -60, every step: Double) -> [Double] {
    stride(from: first, to: end, by: step).filter { $0 >= from }
  }

  /// Whether what belongs at one place stands past a choice after it. Then it would not be there before a way is chosen.
  func isPastChoice(_ along: Double, from z: Double) -> Bool { track.choices.contains { z < $0.end && along >= $0.end } }

  // MARK: What is put there

  private static let plants: Set = Set([Scenery.trunk, .crown, .spruce, .bush, .fir, .pine, .birch, .marks, .beech, .aspen].map(\.mesh))

  /// What carries something. A test sees to it that all of it is held by the ground.
  mutating func add(
    _ low: SIMD3<Double>, _ high: SIMD3<Double>, _ colour: SIMD3<Float>, mesh: Int = 0, turn: Double = 0, casts: Bool = true, isSecret: Bool = false
  ) {
    solids.append(Rock.Solid(low: low, high: high))
    looks.append((mesh, casts, colour, turn, isSecret))
  }

  /// What only stands or lies there. `at` is its middle. What has a light of its own is dark by day. What grows bends in the wind, as if none were
  /// over 20 metres high, and `life` is what else moves by itself.
  mutating func put(
    _ mesh: Int, _ at: SIMD3<Double>, _ size: SIMD3<Double>, _ colour: SIMD3<Float>, turn: Double = 0, roll: Double = 0,
    glow: Float = 0, casts: Bool = true, pitch: Double = 0, isLit: Bool = false, isSecret: Bool = false, life: Life? = nil
  ) {
    let place = path.transform(at: at, turn: Float(turn), pitch: Float(pitch), roll: Float(roll), scale: SIMD3<Float>(size))
    let life = life ?? (Self.plants.contains(mesh) && biome == .forest ? .bends(Float(min(20, at.y - floor(at.x, at.z)))) : nil)
    loose.append((at.z, mesh, Instance(place, grey: isLit ? 0 : 1, glow: isLit ? 1 : glow, colour: colour, castsShadow: casts), life, isSecret, nil))
  }

  /// A piece of a platform that leans or slides. `low` and `high` are as if it lay flat, and `up` is how much higher it is where it is
  /// further ahead, for each metre.
  mutating func lay(_ low: SIMD3<Double>, _ high: SIMD3<Double>, _ colour: SIMD3<Float>, on index: Int, up: Double = 0, casts: Bool) {
    let (platform, tilt, middle) = (track.platforms[index], track.tilts[index] ?? 0, (low + high) / 2)
    let off = middle - [platform.centre.x, platform.top, middle.z]
    let at = SIMD3(platform.centre.x + off.x * cos(tilt) + off.y * sin(tilt), platform.top - off.x * sin(tilt) + off.y * cos(tilt), middle.z)
    let place = path.transform(at: at, pitch: Float(-atan(up)), roll: Float(-tilt), scale: SIMD3<Float>(high - low))
    let slide = track.sways[index].map { Rock.Slide(sway: $0, side: SIMD4(path.transform(at: at).x.xyz, 0)) }
    loose.append((at.z, 0, Instance(place, grey: 1, colour: colour, castsShadow: casts), nil, false, slide))
  }

  /// One thin thing from one place to another.
  mutating func rod(_ from: SIMD3<Double>, _ to: SIMD3<Double>, _ thick: Double, _ colour: SIMD3<Float>, glow: Float = 0, mesh: Int = 0) {
    let along = to - from
    let across = hypot(along.x, along.z)
    put(
      mesh, (from + to) / 2, [thick, thick, hypot(across, along.y)], colour, turn: atan2(along.x, along.z), glow: glow, pitch: -atan2(along.y, across))
  }

  /// Three thin rings on the water around what stands in it.
  mutating func ring(_ x: Double, _ z: Double, _ radius: Double) {
    put(Blocks.ring, [x, floor(x, z) + 0.1, z], [radius, 1, radius], palette.ring, casts: false)
  }

  /// One thin thing from the ground and up.
  mutating func pole(_ x: ClosedRange<Double>, _ z: ClosedRange<Double>, top: Double, _ colour: SIMD3<Float>, mesh: Int = 0) {
    let bottom = floor((x.lowerBound + x.upperBound) / 2, (z.lowerBound + z.upperBound) / 2) - 3
    add([x.lowerBound, bottom, z.lowerBound], [x.upperBound, top, z.upperBound], colour, mesh: mesh)
  }

  /// One layer of a stack, and how much further out than the top it is.
  struct Band {
    var high: Double
    var out: Double
    var colour: SIMD3<Float>
  }

  /// `growth` makes them thicker further down, where they are seen from above. There are enough to reach any ground.
  func bands(
    _ random: inout SeededRandom, _ high: ClosedRange<Double>, out: ClosedRange<Double>, growth: Double = 0.09
  ) -> [Band] {
    let start = Int.random(in: 0..<4, using: &random)
    var (bands, down): ([Band], Double) = ([], 0)
    while down < 120 {
      let high = Double.random(in: high, using: &random) * (1 + down * growth)
      let colour = palette.strata[(start + bands.count * 3) % 4] * Float.random(in: 0.88...1.06, using: &random)
      bands.append(Band(high: high, out: .random(in: out, using: &random), colour: colour))
      down += high
    }
    return bands
  }

  /// Flat stones on each other, down into the ground. Each layer goes a little further in or out than its place, except for
  /// the uppermost. `ends` is whether it may do so ahead and behind too.
  mutating func stack(
    _ x: ClosedRange<Double>, _ z: ClosedRange<Double>, top: Double, _ bands: [Band], mesh: Int = 0, uneven: Double,
    ends: Bool = true, _ random: inout SeededRandom
  ) {
    let middle = (x.lowerBound + x.upperBound) / 2
    let bottom = min(floor(middle, z.lowerBound), floor(middle, z.upperBound)) - 3
    var high = top
    for (index, band) in bands.enumerated() where high > bottom {
      // What is left goes into the last one.
      let low = high - band.high < bottom + 2 ? bottom : high - band.high
      func out() -> Double { index == 0 ? 0 : band.out + .random(in: -uneven...uneven, using: &random) }
      let (left, right, back, front) = (out(), out(), ends ? out() : 0, ends ? out() : 0)
      add([x.lowerBound - left, low, z.lowerBound - back], [x.upperBound + right, high, z.upperBound + front], band.colour, mesh: mesh)
      high = low
    }
  }
}
