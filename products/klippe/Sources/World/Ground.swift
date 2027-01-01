import Driving
import Foundation
import Shapes

/// What lies below all the ways that can be seen, in one piece: water, sand, moss or clouds. It follows the road up and
/// down so slowly that nobody sees it, and is always well below the lowest of the ways near it.
struct Ground {
  /// Metres between two corners.
  private let size: Double
  /// A way says how high the ground is this far from it, and nothing further away.
  static let near = 160.0

  /// How high the ground must be at one place on a way, and how far along the way that is.
  private struct Mark {
    var at: SIMD2<Double>
    var height: Double
    var z: Double
    /// Across the road there.
    var right: SIMD2<Double>
  }
  private var corners: [SIMD2<Int>: (height: Double, z: Double)] = [:]
  /// By squares as wide as `near`.
  private var marks: [SIMD2<Int>: [Mark]] = [:]
  private let reach: Double
  /// So many squares go together in one, both ways, further out than where the ground is steep.
  private static let wide = 4
  /// Those that are divided, by their own numbers.
  private var steep: Set<SIMD2<Int>>?
  /// Two triangles for each square, since four corners are seldom in one plane.
  private(set) var still: [(z: Double, block: Instance)] = []

  init(_ stretches: [Stretch], in biome: Biome) {
    let (setting, track) = (biome.setting, stretches[0].track)
    let (size, colour) = (setting.fine, setting.ground(on: track) ?? Palette(biome).ground)
    (self.size, reach) = (size, setting.reach)
    for mark in stretches.flatMap({ Self.marks(on: $0, depth: setting.depth) }) { marks[Self.cell(mark.at, Self.near), default: []].append(mark) }
    guard setting.steep < reach else {
      for corner in squares(of: size) { corners[corner] = made(corner, setting, track) }
      for corner in corners.keys.sorted(by: { ($0.x, $0.y) < ($1.x, $1.y) }) { lay(corner, 1, colour) }
      return
    }
    let wide = Self.wide, large = size * Double(wide)
    let steep = squares(of: large, within: setting.steep), all = squares(of: large)
    self.steep = steep
    for square in all.union(steep) {
      for (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)] {
        let corner = (square &+ [x, y]) &* wide
        if corners[corner] == nil { corners[corner] = made(corner, setting, track) }
      }
    }
    for square in steep {
      for x in 0...wide { for y in 0...wide {
        let corner = square &* wide &+ [x, y]
        guard corners[corner] == nil else { continue }
        // Where it meets a large one it follows the edge of that, or there would be a crack between them.
        func along(_ beside: SIMD2<Int>, _ way: SIMD2<Int>, _ step: Int) -> (height: Double, z: Double)? {
          guard !steep.contains(square &+ beside) else { return nil }
          let from = corner &- way &* step
          guard let one = corners[from], let two = corners[from &+ way &* wide] else { return nil }
          return (one.height + (two.height - one.height) * Double(step) / Double(wide), one.z)
        }
        let edge = x == 0 ? along([-1, 0], [0, 1], y) : x == wide ? along([1, 0], [0, 1], y) : nil
        let other = y == 0 ? along([0, -1], [1, 0], x) : y == wide ? along([0, 1], [1, 0], x) : nil
        corners[corner] = edge ?? other ?? made(corner, setting, track)
      } }
    }
    for square in all.union(steep).sorted(by: { ($0.x, $0.y) < ($1.x, $1.y) }) {
      guard steep.contains(square) else {
        lay(square &* wide, wide, colour)
        continue
      }
      for x in 0..<wide { for y in 0..<wide { lay(square &* wide &+ [x, y], 1, colour) } }
    }
  }

  /// The squares of that size that are near enough to a way, and a little more.
  func squares(of size: Double, within reach: Double? = nil) -> Set<SIMD2<Int>> {
    let out = Int(((reach ?? self.reach) / size).rounded(.up))
    var wanted: Set<SIMD2<Int>> = []
    for cell in Set(marks.values.joined().map { Self.cell($0.at, size) }) {
      for x in -out...out { for y in -out...out where x * x + y * y <= out * out { wanted.insert(cell &+ [x, y]) } }
    }
    return wanted
  }

  /// All that are less than two of their squares away. The nearest is among them, or it is too far away to be looked for.
  private func around(_ at: SIMD2<Double>) -> [Mark] {
    let cell = Self.cell(at, Self.near)
    return (-2...2).flatMap { x in (-2...2).flatMap { y in marks[cell &+ [x, y]] ?? [] } }
  }

  /// How far away the nearest way is, and how far along it.
  func nearest(_ at: SIMD2<Double>) -> (away: Double, z: Double)? {
    around(at).map { mark in
      let to = mark.at - at
      return (away: (to * to).sum().squareRoot(), z: mark.z)
    }.min { $0.away < $1.away }
  }

  private func made(_ corner: SIMD2<Int>, _ setting: any Setting, _ track: Track) -> (height: Double, z: Double)? {
    let at = SIMD2(Double(corner.x), Double(corner.y)) * size
    var (sum, weights, most, nearest) = (0.0, 0.0, Double.infinity, (away: Double.infinity, mark: Mark?.none))
    var (rise, shares) = (0.0, 0.0)
    for mark in around(at) {
      let to = mark.at - at
      let away = (to * to).sum().squareRoot()
      if away < nearest.away { nearest = (away, mark) }
      // The nearest way counts most, and halfway between two it is a mean of both.
      if size < 40 {
        let side = -(to * mark.right).sum(), part = away * away + 9, share = 1 / (part * part * part)
        rise += share * setting.rise(side < 0 ? min(side, 8 - away) : max(side, away - 8), at: at, on: track)
        shares += share
      }
      guard away < Self.near else { continue }
      let weight = (1 - away / Self.near) * (1 - away / Self.near) / (away * away + 1600)
      sum += weight * mark.height
      weights += weight
      // Never up into a way that is lower than the others.
      most = min(most, mark.height + 0.4 * max(0, away - 40))
    }
    guard let mark = nearest.mark else { return nil }
    let height = weights > 0 ? min(most, sum / weights) : mark.height, up = shares > 0 ? rise / shares : 0
    // Rounded, so that it is the same when it is made again with more of the track.
    return (((height + up) * 100).rounded() / 100, mark.z)
  }

  private mutating func lay(_ corner: SIMD2<Int>, _ wide: Int, _ colour: SIMD3<Float>) {
    func place(_ x: Int, _ y: Int) -> SIMD3<Float>? {
      let there = corner &+ SIMD2(x, y) &* wide
      return corners[there].map { [Float(Double(there.x) * size), Float($0.height), Float(Double(there.y) * size)] }
    }
    guard let z = corners[corner]?.z, let a = place(0, 0), let b = place(1, 0), let c = place(1, 1), let d = place(0, 1) else { return }
    for (from, one, two) in [(a, b, d), (c, d, b)] {
      let (x, across) = (one - from, two - from)
      let up = across.cross(x).normalized
      let place = Transform(SIMD4(x, 0), SIMD4(up, 0), SIMD4(across, 0), SIMD4(from, 1))
      still.append((z, Instance(place, grey: 1, colour: colour, castsShadow: false)))
    }
  }

  /// In the world, and the same as what is drawn there.
  func height(at place: SIMD3<Float>) -> Double {
    let at = SIMD2(Double(place.x), Double(place.z))
    let isLarge = steep.map { !$0.contains(Self.cell(at, size * Double(Self.wide))) } ?? false
    let wide = isLarge ? Self.wide : 1, part = at / (size * Double(wide))
    let low = part.rounded(.down)
    let (corner, share) = (SIMD2(Int(low.x), Int(low.y)) &* wide, part - low)
    guard let a = corners[corner]?.height, let b = corners[corner &+ [wide, 0]]?.height, let c = corners[corner &+ [wide, wide]]?.height,
      let d = corners[corner &+ [0, wide]]?.height
    else { return corners[corner]?.height ?? 0 }
    return share.x + share.y < 1
      ? a + (b - a) * share.x + (d - a) * share.y : c + (d - c) * (1 - share.x) + (b - c) * (1 - share.y)
  }

  private static func cell(_ at: SIMD2<Double>, _ size: Double) -> SIMD2<Int> {
    [Int((at.x / size).rounded(.down)), Int((at.y / size).rounded(.down))]
  }

  /// Every sixteenth metre, below the lowest platform near it.
  private static func marks(on stretch: Stretch, depth: Double) -> [Mark] {
    let (track, path) = (stretch.track, stretch.path)
    let from = max(-96, (stretch.from / 16).rounded(.up) * 16)
    // Also under all of the last platform, which can go on for long after it.
    let last = max(stretch.last, track.platforms.last { $0.start < stretch.last }?.end ?? 0)
    return stride(from: from, to: last, by: 16).map { z in
      let place = path.place([0, track.lowest(near: z) - depth, z])
      let heading = Double(path.heading(at: z))
      return Mark(at: [Double(place.x), Double(place.z)], height: Double(place.y), z: z, right: [cos(heading), -sin(heading)])
    }
  }
}
