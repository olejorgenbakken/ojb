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
  /// One block that stands still, on the track: how far right, how high and how far along.
  struct Solid {
    var low: SIMD3<Double>
    var high: SIMD3<Double>
    var isGround = false
  }
  let solids: [Solid]
  private let path: Path
  private var still: [(z: Double, block: Instance)] = []
  private let grains: [SIMD4<Double>]

  init(track: Track, path: Path) {
    self.path = path
    var random = SeededRandom(state: UInt64(track.length.bitPattern))
    var solids: [Solid] = []
    var looks: [(grey: Float, casts: Bool)] = []

    func add(_ low: SIMD3<Double>, _ high: SIMD3<Double>, grey: Float, casts: Bool = true, isGround: Bool = false) {
      solids.append(Solid(low: low, high: high, isGround: isGround))
      looks.append((grey, casts))
    }
    /// The bottom of the canyon, in pieces of 16 metres, always well below the floors near it.
    let first = -96.0
    let grounds = stride(from: first, to: track.length + 320, by: 16).map { z in
      let near = track.floors.filter { $0.start < z + 48 && $0.end > z - 32 }
      let floor = near.map(\.top).min() ?? (z < 0 ? track.floors[0].top : track.floors[track.floors.count - 1].top)
      return floor - 24
    }
    for (index, top) in grounds.enumerated() {
      let z = first + Double(index) * 16
      add([-70, top - 40, z], [70, top, z + 16], grey: 0.24, isGround: true)
    }
    /// All that carries something is made here, and it always goes down into the ground.
    func stand(_ x: ClosedRange<Double>, _ z: ClosedRange<Double>, top: Double, grey: Float) {
      func index(_ z: Double) -> Int { max(0, min(grounds.count - 1, Int((z - first) / 16))) }
      let bottom = grounds[index(z.lowerBound)...index(z.upperBound)].min()! - 1
      add([x.lowerBound, bottom, z.lowerBound], [x.upperBound, top, z.upperBound], grey: grey)
    }

    for (index, floor) in track.floors.enumerated() {
      // Every fourth or so is a bridge. The others are the top of the rock, which goes in steps down and
      // out to the walls, so that a gap is a crack through all of it.
      let isBridge = index > 0 && Double.random(in: 0...1, using: &random) < 0.25
      let isBeside = track.floors.contains { $0 != floor && $0.start < floor.end && $0.end > floor.start }
      let (left, right) = (floor.centre.x - floor.size.x / 2, floor.centre.x + floor.size.x / 2)
      // In slices, so that it follows a bend.
      let count = max(1, Int((floor.size.z / 3).rounded()))
      let length = floor.size.z / Double(count)
      for slice in 0..<count {
        let z = floor.start + Double(slice) * length
        if isBridge {
          add([left, floor.top - 0.8, z], [right, floor.top, z + length + 0.1], grey: 0.68)
          continue
        }
        stand(left...right, z...(z + length + 0.1), top: floor.top, grey: 0.68)
        for (out, down, grey) in [(2.0, 3.0, Float(0.5)), (5, 7, 0.42), (24, 12, 0.34)] {
          // Two floors beside each other stand close, so there only the lowest step is wide.
          let wide = isBeside && out < 24 ? 1 : out
          // Each is a little longer than the one above, so that their ends never lie in one plane.
          stand(
            (left - wide)...(right + wide), (z - down / 24)...(z + length + 0.1 + down / 24),
            top: floor.top - down, grey: grey)
        }
      }
      if isBridge {
        // As wide as the deck, or it looks like it floats from where the car is.
        let spans = max(1, Int((floor.size.z / 14).rounded()))
        for index in 0...spans {
          let z = floor.start + 0.2 + (floor.size.z - 1.6) * Double(index) / Double(spans)
          stand((left + 0.3)...(right - 0.3), z...(z + 1.2), top: floor.top - 0.8, grey: 0.5)
        }
      }
      // The last metre is dark: this is where to jump.
      add([left, floor.top - 0.1, floor.end - 1], [right, floor.top + 0.03, floor.end + 0.02], grey: 0.06, casts: false)
      for x in [left, right] {
        add([x - 0.1, floor.top - 0.1, floor.start + 0.1], [x + 0.1, floor.top + 1, floor.start + 0.3], grey: 0.95)
      }
      // The flag shows the wind of the jump that begins here.
      let wind = index < track.winds.count ? track.winds[index] : 0
      if abs(wind) > 0.5 {
        let foot = wind > 0 ? right : left
        let tip = foot + wind * 0.35 + (wind > 0 ? 0.6 : -0.6)
        let z = floor.end - 1.2
        add([foot - 0.06, floor.top - 0.5, z - 0.06], [foot + 0.06, floor.top + 4, z + 0.06], grey: 0.06)
        add([min(foot, tip), floor.top + 3.2, z - 0.05], [max(foot, tip), floor.top + 4, z + 0.05], grey: 0.95)
      }
    }

    // The canyon: steps of rock on both sides, higher further out, and never near the way.
    for z in stride(from: -60, to: track.length + 300, by: 16) {
      let top = track.floors.min { abs($0.centre.z - z) < abs($1.centre.z - z) }?.top ?? 0
      for side in [-1.0, 1] {
        for step in 0..<3 {
          let high = top - 5 + Double(step) * 11 + .random(in: -3...3, using: &random)
          let near = 15 + Double(step) * 13 + .random(in: 0...4, using: &random)
          let x = side < 0 ? (-near - 16)...(-near) : near...(near + 16)
          stand(x, (z - 8.5)...(z + 8.5), top: high, grey: 0.3 + 0.08 * Float(step))
        }
      }
    }
    self.solids = solids
    still = zip(solids, looks).map { solid, look in
      let (middle, size) = ((solid.low + solid.high) / 2, solid.high - solid.low)
      let place = path.transform(at: middle, scale: SIMD3<Float>(size))
      return (middle.z, Instance(place, grey: look.grey, castsShadow: look.casts))
    }
    grains = (0..<240).map { _ in
      [
        .random(in: -16...16, using: &random), .random(in: 0...1, using: &random),
        .random(in: 0...26, using: &random), .random(in: 0...6, using: &random),
      ]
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
    // Thinner without its weight.
    let high: Float = game.changes.contains(.noBallast) ? 0.4 : 0.85
    box([0, 0.38 + high / 2, 0], [1.5, high, 3], 0.85)
    for side in [Float(-1), 1] {
      for end in [Float(-1), 1] where !(game.changes.contains(.noSki) && side < 0 && end < 0) {
        let at = place * Transform(at: [side * 0.75, 0.36, end * 1.05], roll: .pi / 2, scale: [0.74, 0.34, 0.74])
        wheels.append(Instance(at, grey: 0.06, glow: 0.25 * dark))
      }
      if game.changes.contains(.feather) { box([side * 0.95, 0.75, -1.1], [0.3, 0.3, 1.2], 0.95) }
      if game.changes.contains(.sail) { box([side * 1.5, 1.1, 0], [1.6, 0.06, 0.9], 0.95) }
    }
    // The luggage on the roof is what is left for the storm to take.
    for part in 0..<game.parts { box([Float(part) * 0.32 - 0.48, 0.5 + high, 0], [0.24, 0.24, 0.9], 0.12) }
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
