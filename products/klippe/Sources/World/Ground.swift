import Driving
import Foundation
import Shapes

/// What lies below all the ways that can be seen, in one piece: water, sand, moss or clouds. It follows the road up and
/// down so slowly that nobody sees it, and is always well below the lowest of the ways near it.
struct Ground {
  /// Metres between two corners.
  private let size: Double
  /// A way says how high the ground is this far from it, and nothing further away.
  private static let near = 160.0

  /// How high the ground must be at one place on a way, and how far along the way that is.
  private struct Mark {
    var at: SIMD2<Double>
    var height: Double
    var z: Double
    /// Across the road there.
    var right: SIMD2<Double>
  }
  private var corners: [SIMD2<Int>: (height: Double, z: Double)] = [:]
  /// Two triangles for each square, since four corners are seldom in one plane.
  private(set) var still: [(z: Double, block: Instance)] = []

  init(_ stretches: [Stretch], in biome: Biome) {
    let (setting, track) = (biome.setting, stretches[0].track)
    let (size, colour) = (setting.fine, setting.ground(on: track) ?? Palette(biome).ground)
    self.size = size
    let marks = stretches.flatMap { Self.marks(on: $0, depth: setting.depth) }
    var cells: [SIMD2<Int>: [Mark]] = [:]
    for mark in marks { cells[Self.cell(mark.at, Self.near), default: []].append(mark) }
    let out = Int((setting.reach / size).rounded(.up))
    var wanted: Set<SIMD2<Int>> = []
    for cell in Set(marks.map { Self.cell($0.at, size) }) {
      for x in -out...out { for y in -out...out where x * x + y * y <= out * out { wanted.insert(cell &+ [x, y]) } }
    }
    for corner in wanted {
      let at = SIMD2(Double(corner.x), Double(corner.y)) * size
      let cell = Self.cell(at, Self.near)
      // The nearest is within three of these, or it is too far away to be looked for.
      let around = (-2...2).flatMap { x in (-2...2).flatMap { y in cells[cell &+ [x, y]] ?? [] } }
      var (sum, weights, most, nearest) = (0.0, 0.0, Double.infinity, (away: Double.infinity, mark: Mark?.none))
      var (rise, shares) = (0.0, 0.0)
      for mark in around {
        let to = mark.at - at
        let away = (to * to).sum().squareRoot()
        if away < nearest.away { nearest = (away, mark) }
        guard away < Self.near else { continue }
        let weight = (1 - away / Self.near) * (1 - away / Self.near) / (away * away + 1600)
        sum += weight * mark.height
        weights += weight
        // Never up into a way that is lower than the others.
        most = min(most, mark.height + 0.4 * max(0, away - 40))
        // The nearest way counts most, and halfway between two it is a mean of both.
        guard size < 40 else { continue }
        let side = -(to * mark.right).sum(), share = 1 / pow(away * away + 9, 3)
        rise += share * setting.rise(side < 0 ? min(side, 8 - away) : max(side, away - 8), at: at, on: track)
        shares += share
      }
      guard let mark = nearest.mark else { continue }
      let height = weights > 0 ? min(most, sum / weights) : mark.height, up = shares > 0 ? rise / shares : 0
      // Rounded, so that it is the same when it is made again with more of the track.
      corners[corner] = (((height + up) * 100).rounded() / 100, mark.z)
    }
    for (corner, one) in corners.sorted(by: { ($0.key.x, $0.key.y) < ($1.key.x, $1.key.y) }) {
      func place(_ x: Int, _ y: Int) -> SIMD3<Float>? {
        let there = corner &+ [x, y]
        return corners[there].map { [Float(Double(there.x) * size), Float($0.height), Float(Double(there.y) * size)] }
      }
      guard let a = place(0, 0), let b = place(1, 0), let c = place(1, 1), let d = place(0, 1) else { continue }
      for (from, one_, two) in [(a, b, d), (c, d, b)] {
        let (x, z) = (one_ - from, two - from)
        let up = z.cross(x).normalized
        let place = Transform(SIMD4(x, 0), SIMD4(up, 0), SIMD4(z, 0), SIMD4(from, 1))
        still.append((one.z, Instance(place, grey: 1, colour: colour, castsShadow: false)))
      }
    }
  }

  /// In the world, and the same as what is drawn there.
  func height(at place: SIMD3<Float>) -> Double {
    let at = SIMD2(Double(place.x), Double(place.z)) / size
    let low = at.rounded(.down)
    let (corner, share) = (SIMD2(Int(low.x), Int(low.y)), at - low)
    guard let a = corners[corner]?.height, let b = corners[corner &+ [1, 0]]?.height, let c = corners[corner &+ [1, 1]]?.height,
      let d = corners[corner &+ [0, 1]]?.height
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
    let known = max(stretch.last, track.platforms.last { $0.start < stretch.last }?.end ?? 0)
    // The land is thought to go on as it does at the end of a way that is not chosen, or the ground on this side of that would move when
    // more of the way is made. Nothing comes after a finish.
    let isMadeLater = stretch.from > 0 && (track.nextChoice != nil || stretch.last < track.length)
    let last = isMadeLater ? stretch.last + near : known
    return stride(from: from, to: last, by: 16).map { z in
      let place = path.place([0, track.lowest(near: z) - depth, z])
      let heading = Double(path.heading(at: z))
      return Mark(at: [Double(place.x), Double(place.z)], height: Double(place.y), z: z, right: [cos(heading), -sin(heading)])
    }
  }
}
