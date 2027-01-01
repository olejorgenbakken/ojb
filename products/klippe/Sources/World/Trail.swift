import Driving
import Foundation
import Shapes

/// What is on the road because of the car: the painted stones of a bend that shine, those that come loose at an edge, and a chain. It reads the game
/// and never changes it.
struct Trail: Sendable {
  /// The wheels at an edge. The nearer it was, the more comes loose.
  struct Hit: Sendable {
    let at: SIMD3<Double>
    /// How near it was, from 0 to 1.
    let near: Double
    let isLanding: Bool
    var since = 0.0
  }

  /// So many metres after an edge a landing is far enough in, and so many before it a jump is early.
  private static let (landed, left) = (5.5, 2.0)
  /// Seconds that the stones are there.
  static let falls = 1.6

  private(set) var hits: [Hit] = []
  private var last: (landings: Int, leftBefore: Double, isOnPlatform: Bool)?
  /// How much the stones ahead shine, from 0 to 1.
  private(set) var light: Float = 0
  private var boosts: Int?
  /// The boost at the end of the bend puts them out, until the car has been away from the inside.
  private var isSpent = false

  /// With Reduce Motion no stones come loose, and how near it was is only heard and felt.
  mutating func follow(_ game: Game, step: Double, isStill: Bool) {
    for index in hits.indices { hits[index].since += step }
    hits.removeAll { $0.since > Self.falls }
    if let last, !isStill, game.status == .driving {
      if game.landings > last.landings { loosen(1 - game.landedAfter / Self.landed, at: game.car, isLanding: true) }
      if game.leftBefore != last.leftBefore || last.isOnPlatform && !game.isOnPlatform && game.climb > 0, let edge = edge(behind: game) {
        loosen(1 - game.leftBefore / Self.left, at: edge, isLanding: false)
      }
    }
    last = (game.landings, game.leftBefore, game.isOnPlatform)
    let isInside = game.isInside
    if let boosts, game.tally.boosts > boosts { (light, isSpent) = (0, true) }
    if !isInside { isSpent = false }
    boosts = game.tally.boosts
    // On at once, and off a little slower, so that a wheel over the line does not make it flicker.
    let isLit = isInside && !isSpent
    light = max(0, min(1, light + Float(step) / (isLit ? 0.05 : -0.14)))
  }

  private mutating func loosen(_ near: Double, at place: SIMD3<Double>, isLanding: Bool) {
    if near > 0 { hits.append(Hit(at: place, near: min(1, near), isLanding: isLanding)) }
  }

  /// The end of the road that the car was on, where it left it.
  private func edge(behind game: Game) -> SIMD3<Double>? {
    let road = game.road.filter { $0.start < game.car.z && $0.end < game.car.z + Self.left }.max { $0.end < $1.end }
    return road.map { [game.car.x, $0.top, $0.end] }
  }
}

extension Blocks {
  /// One painted stone, and where it is.
  typealias Kerb = (z: Double, biome: Biome, block: Instance)

  /// Painted stones along the inside of each bend, pale and dark by turns. They lie where the car goes faster.
  static func kerbs(_ stretch: Stretch) -> [Kerb] {
    let track = stretch.track
    return track.bends.flatMap { bend in
      stride(from: bend.start + 1.5, to: bend.end - 1, by: 3).enumerated().compactMap { index, z in
        guard z >= stretch.from, z < min(stretch.to, stretch.roadEnds) else { return nil }
        guard let road = track.platforms.first(where: { $0.start < z - 1.4 && $0.end > z + 1.4 }) else { return nil }
        let x = road.centre.x + (bend.sharpest > 0 ? 1 : -1) * (road.size.x / 2 - 0.24)
        let place = stretch.path.transform(at: [x, road.top + 0.07, z], scale: [0.42, 0.16, 2.9])
        return (z, stretch.biome, Instance(place, grey: 1, colour: index.isMultiple(of: 2) ? Palette.stone : Palette(stretch.biome).edge, castsShadow: false))
      }
    }
  }

  /// Those right ahead shine as long as the car is where they lie.
  func lit(_ kerb: Kerb, _ moment: Moment) -> Instance {
    let away = kerb.z - moment.game.car.z
    let near = moment.trail.light * Float(max(0, min(1, (away + 4) / 3)) * max(0, min(1, (24 - away) / 14)))
    var block = kerb.block
    block.look.y = 0.7 * near + 0.15 * moment.dark
    block.colour += SIMD4((Self.fire - block.colour.xyz) * near, 0)
    return block
  }

  /// What comes loose at an edge. Landing it is thrown out from under the wheels, along with the car and over the sides, and leaving
  /// it falls from the edge. None of it is ahead of the car.
  func stones(_ moment: Moment) -> [Instance] {
    let loose = Loose(moment.game.place)
    return moment.trail.hits.flatMap { hit -> [Instance] in
      let count = Int((3 + 9 * hit.near).rounded())
      return (0..<count).map { index -> Instance in
        var random = SeededRandom(state: UInt64(abs(hit.at.z) * 7) &+ UInt64(index) &* 977 &+ 5)
        func r(_ range: ClosedRange<Double>) -> Double { .random(in: range, using: &random) }
        let side = index.isMultiple(of: 2) ? -1.0 : 1
        let from, speed: SIMD3<Double>
        if hit.isLanding {
          from = SIMD3(side * r(0.8...1.3), 0.1, r(0.6...2.2))
          speed = SIMD3(side * r(2.4...6), r(2.2...4.6), r(15...22))
        } else {
          from = SIMD3(side * r(0.5...1.25), -r(0.05...0.5), 0.12)
          speed = SIMD3(side * r(-0.4...1.6), r(0.2...2.6), r(1...3.2))
        }
        let time = max(0, hit.since - r(0...0.07))
        let size = Float(r(0.12...0.2) + (index.isMultiple(of: 4) ? 0.16 : 0.05))
        let at = hit.at + from + speed * time + SIMD3<Double>(0, -9 * time * time, 0)
        let (turn, pitch, roll) = (r(0...6), time * r(4...11), time * r(3...9))
        let place = path.transform(at: at, turn: Float(turn), pitch: Float(pitch), roll: Float(roll), scale: loose.shape * size)
        return Instance(place, grey: 1, glow: 0.2 * moment.dark, colour: loose.colours[index % loose.colours.count])
      }
    }
  }

  /// The one that Towing let the car down in, from the hook of the car and up out of the picture. Every other link is turned a quarter,
  /// and all of them an eighth, so that each is seen as a ring.
  static func chain(from hook: SIMD3<Float>) -> [Instance] {
    (0..<22).map { link in
      let place = Transform(
        at: hook + [0, 0.14 + 0.31 * Float(link), 0], turn: link.isMultiple(of: 2) ? .pi / 4 : -.pi / 4, scale: [0.26, 0.42, 0.09])
      return Instance(place, metal: .gold, glow: 0.2)
    }
  }

  /// What lies at the edge of a road: stones, bark in the forest, snow in the mountains and tiles on the roofs.
  private struct Loose {
    var shape: SIMD3<Float> = [1, 0.7, 1.1]
    var colours: [SIMD3<Float>]

    init(_ biome: Biome) {
      colours = Palette(biome).strata.map { $0 * 0.92 }
      switch biome {
      case .forest: (shape, colours) = ([0.6, 0.25, 1.9], [colours[1], colours[3]])
      case .peaks: (shape, colours) = ([1, 0.8, 1], [[0.86, 0.92, 1]])
      case .roofs: (shape, colours) = ([1.1, 0.25, 1.5], [colours[0]])
      case .canyon, .desert, .sea, .sky, .mine, .nightCity, .moon, .harbour, .beach, .fjord, .swamp, .ruins: break
      }
    }
  }

  private static let fire: SIMD3<Float> = [1, 0.5, 0.06]
}
