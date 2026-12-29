import Driving
import Foundation
import Shapes

/// The whole world as grey blocks, to find out whether the driving is fun. Real models come later.
struct Blocks: Part {
  let meshes = [
    Mesh.roundedBox(radius: 0, steps: 1),
    // A wheel, one metre across and wide, with its axle up.
    Mesh.turned([[0, -0.5], [0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [0.5, 0.5], [0, 0.5]], sides: 16),
  ]
  private let path: Path
  private var still: [(z: Double, block: Instance)] = []
  private let grains: [SIMD4<Double>]

  init(track: Track, path: Path) {
    self.path = path
    var random = SeededRandom(state: UInt64(track.length.bitPattern))

    for (index, floor) in track.floors.enumerated() {
      // Every fourth or so is a bridge. The others are the top of the rock, which goes in steps down and
      // out to the walls, so that a gap is a crack through all of it.
      let isBridge = index > 0 && Double.random(in: 0...1, using: &random) < 0.25
      let isBeside = track.floors.contains { $0 != floor && $0.start < floor.end && $0.end > floor.start }
      // In slices, so that it follows a bend.
      let count = max(1, Int((floor.size.z / 3).rounded()))
      let length = floor.size.z / Double(count)
      for slice in 0..<count {
        let z = floor.start + (Double(slice) + 0.5) * length
        let deck = isBridge ? 0.8 : 60
        still.append((z, box(
          [floor.centre.x, floor.top - deck / 2, z], [floor.size.x, deck, length + 0.15], grey: 0.68)))
        guard !isBridge else { continue }
        for (out, down, grey) in [(2.0, 3.0, Float(0.5)), (5, 7, 0.42), (24, 12, 0.34)] {
          // Each step is a little longer than the one above, so that their ends never lie in one plane.
          // Two floors beside each other stand close, so there only the lowest step is wide.
          let wide = isBeside && out < 24 ? 1 : out
          still.append((z, box(
            [floor.centre.x, floor.top - down - 30, z],
            [floor.size.x + 2 * wide, 60, length + 0.15 + down / 12], grey: grey)))
        }
      }
      // The last metre is dark: this is where to jump.
      if isBridge {
        for z in [floor.start + 1, floor.end - 1] {
          still.append((z, box([floor.centre.x, floor.top - 30.8, z], [1.2, 60, 1.2], grey: 0.42)))
        }
      }
      let edge = SIMD3(floor.centre.x, floor.top, floor.end - 0.5)
      still.append((floor.end, box(edge, [floor.size.x, 0.06, 1], grey: 0.06, casts: false)))
      for side in [-1.0, 1] {
        let post = floor.centre.x + side * floor.size.x / 2
        still.append((floor.start, box([post, floor.top + 0.5, floor.start + 0.2], [0.2, 1, 0.2], grey: 0.95)))
      }
      // The flag shows the wind of the jump that begins here.
      let wind = index < track.winds.count ? track.winds[index] : 0
      if abs(wind) > 0.5 {
        let way = wind > 0 ? 1.0 : -1
        let long = 0.6 + abs(wind) * 0.35
        let foot = floor.centre.x + way * (floor.size.x / 2 + 0.3)
        still.append((floor.end, box([foot, floor.top + 1.5, floor.end - 1], [0.12, 5, 0.12], grey: 0.06)))
        still.append(
          (floor.end, box([foot + way * long / 2, floor.top + 3.6, floor.end - 1], [long, 0.8, 0.1], grey: 0.95)))
      }
    }

    // The canyon: steps of rock on both sides, higher further out, and never near the way.
    for z in stride(from: -60, to: track.length + 300, by: 16) {
      let top = track.floors.min { abs($0.centre.z - z) < abs($1.centre.z - z) }?.top ?? 0
      for side in [-1.0, 1] {
        for step in 0..<3 {
          let high = top - 5 + Double(step) * 11 + .random(in: -3...3, using: &random)
          let away = side * (15 + Double(step) * 13 + .random(in: 0...4, using: &random))
          still.append((z, box(
            [away + side * 8, (high - 60) / 2, z], [16, high + 60, 17], grey: 0.3 + 0.08 * Float(step))))
        }
      }
    }
    grains = (0..<240).map { _ in
      [
        .random(in: -16...16, using: &random), .random(in: 0...1, using: &random),
        .random(in: 0...26, using: &random), .random(in: 0...6, using: &random),
      ]
    }

    func box(_ at: SIMD3<Double>, _ size: SIMD3<Double>, grey: Float, casts: Bool = true) -> Instance {
      Instance(path.transform(at: at, scale: SIMD3<Float>(size)), grey: grey, castsShadow: casts)
    }
  }

  mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    var boxes = still.filter { moment.isNear($0.z, behind: 40, ahead: 400) }.map(\.block)
    var wheels: [Instance] = []
    car(game, dark: moment.dark, boxes: &boxes, wheels: &wheels)
    boxes += storm(game, clock: moment.idle)
    // Straight below, to see where the car will land.
    let below = game.track.floors.filter {
      $0.start <= game.sled.z && $0.end >= game.sled.z && abs(game.sled.x - $0.centre.x) < $0.size.x / 2 + 0.5
    }.map(\.top).max()
    if let below, game.sled.y >= below, !game.isOnFloor {
      let place = path.transform(at: [game.sled.x, below + 0.04, game.sled.z], scale: [1.7, 0.04, 3])
      boxes.append(Instance(place, grey: 0.05, castsShadow: false))
    }
    return [Batch(mesh: 0, instances: boxes), Batch(mesh: 1, instances: wheels)]
  }

  private func car(_ game: Game, dark: Float, boxes: inout [Instance], wheels: inout [Instance]) {
    // The nose follows the jump.
    let nose = game.isOnFloor ? 0 : Float(-atan2(game.climb, max(game.speed, 1))) * 0.6
    let place = path.transform(at: game.sled, pitch: nose, roll: Float(game.lean) * 0.12)
    func box(_ at: SIMD3<Float>, _ size: SIMD3<Float>, _ grey: Float, glow: Float = 0) {
      boxes.append(Instance(place * Transform(at: at, scale: size), grey: grey, glow: max(glow, 0.35 * dark)))
    }
    box([0, 0.66, 0], [1.5, 0.56, 3.2], 0.85)
    box([0, 1.2, -0.3], [1.3, 0.56, 1.6], 0.14)
    for side in [Float(-1), 1] {
      for end in [Float(-1), 1] where !(game.changes.contains(.noSki) && side < 0 && end < 0) {
        let at = place * Transform(at: [side * 0.75, 0.36, end * 1.05], roll: .pi / 2, scale: [0.74, 0.34, 0.74])
        wheels.append(Instance(at, grey: 0.06, glow: 0.25 * dark))
      }
      if game.changes.contains(.feather) { box([side * 0.95, 0.75, -1.1], [0.3, 0.3, 1.2], 0.95) }
      if game.changes.contains(.sail) { box([side * 1.5, 1.1, 0], [1.6, 0.06, 0.9], 0.95) }
    }
    if !game.changes.contains(.noBallast) { box([0, 1.05, -1.35], [0.8, 0.26, 0.4], 0.4) }
    // The luggage on the roof is what is left for the storm to take.
    for part in 0..<game.parts { box([Float(part) * 0.32 - 0.48, 1.6, -0.3], [0.26, 0.26, 0.9], 0.95) }
  }

  /// Tumbling blocks from wall to wall. In the middle they stay low, or they would hide the car.
  private func storm(_ game: Game, clock: Double) -> [Instance] {
    let floor = game.track.floors.last { $0.start <= game.sled.z }?.top ?? 0
    return grains.map { grain in
      let turn = clock * 2.5 + grain.w
      let isAside = abs(grain.x) > 6
      let high = floor + (isAside ? 9 : 0.9) * grain.y + 0.4 * sin(turn)
      // At the sides it reaches ahead of the car, or it would only be seen when it is too late.
      let ahead = isAside ? 30.0 : 0
      let size = Float(isAside ? 1.6 + grain.y * 1.6 : 0.8)
      return Instance(
        path.transform(
          at: [grain.x + sin(turn * 0.7), high, game.avalanche + ahead - grain.z * (isAside ? 2 : 1)], turn: Float(turn),
          pitch: Float(turn * 0.8), scale: SIMD3(repeating: size)),
        grey: 0.2 + 0.25 * Float(grain.y), castsShadow: false)
    }
  }

  /// Thicker as the storm comes near, so that it is felt before it is seen.
  static func haze(_ game: Game) -> Float {
    0.12 + 0.6 * Float(max(0, min(1, (30 - (game.sled.z - game.avalanche)) / 26)))
  }
}
