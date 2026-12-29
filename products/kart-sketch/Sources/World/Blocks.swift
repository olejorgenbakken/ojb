import Driving
import Foundation
import Shapes

/// The whole world as grey blocks, to find out whether the driving is fun. Real models come later.
struct Blocks: Part {
  private static let signs = Signs()
  let meshes = [
    Mesh.roundedBox(radius: 0, steps: 1),
    // A wheel, one metre across and wide, with its axle up.
    Mesh.turned([[0, -0.5], [0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [0.5, 0.5], [0, 0.5]], sides: 16),
  ] + signs.meshes
  let rocks: [Rock]
  private let path: Path
  private let grains: [SIMD4<Double>]
  private let drops: [SIMD3<Double>]

  init(track: Track, path: Path) {
    self.path = path
    // The way that is driven, and as much as can be seen of the others: those that were not taken, and
    // both of the next ones.
    var stretches = [Stretch(track: track, path: path, from: -.infinity, to: .infinity)]
    func addWay(_ track: Track, from end: Double) {
      stretches.append(Stretch(track: track, path: Path(track), from: end, to: end + Track.seen))
    }
    for (index, side) in track.ways.enumerated() {
      let other = Track.before(track, choice: index).taking(side == .left ? .right : .left)
      addWay(other, from: track.choices[index].end)
    }
    if let choice = track.nextChoice {
      addWay(track.taking(.left), from: choice.end)
      addWay(track.taking(.right), from: choice.end)
    }
    rocks = stretches.indices.map { index in
      Rock(stretches[index], beside: stretches.indices.filter { $0 != index }.map { stretches[$0] })
    }
    var random = SeededRandom(state: 1)
    grains = (0..<240).map { _ in
      [
        .random(in: -16...16, using: &random), .random(in: 0...1, using: &random),
        .random(in: 0...26, using: &random), .random(in: 0...6, using: &random),
      ]
    }
    drops = (0..<260).map { _ in .random(in: 0...1, using: &random) }
  }

  mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    var boxes = rocks.flatMap { rock in
      rock.still.filter { moment.isNear($0.z, behind: 40, ahead: 400) }.map(\.block)
    }
    // A wet road is darker.
    let wet = 1 - 0.35 * Float(game.strength(of: .rain))
    if wet < 1 { for index in boxes.indices { boxes[index].look.x *= wet } }
    var wheels: [Instance] = []
    car(game, dark: moment.dark, boxes: &boxes, wheels: &wheels)
    boxes += storm(game, clock: moment.idle)
    boxes += weather(game, clock: moment.idle)
    // Straight below, to see where the car will land.
    let below = game.track.platforms.filter {
      $0.start <= game.car.z && $0.end >= game.car.z && abs(game.car.x - $0.centre.x) < $0.size.x / 2 + 0.5
    }.map(\.top).max()
    if let below, game.car.y >= below, !game.isOnPlatform {
      let place = path.transform(at: [game.car.x, below + 0.04, game.car.z], scale: [1.7, 0.04, 3])
      boxes.append(Instance(place, grey: 0.05, castsShadow: false))
    }
    let signs = Self.signs.drawn(game, path: path, isStill: moment.isStill)
    // Their meshes come after the box and the wheel.
    let plates = signs.signs.map { Batch(mesh: $0.mesh + 2, instances: $0.instances) }
    return [
      Batch(mesh: 0, instances: boxes), Batch(mesh: 1, instances: wheels + signs.cylinders),
    ] + plates
  }

  private func car(_ game: Game, dark: Float, boxes: inout [Instance], wheels: inout [Instance]) {
    // The nose follows the jump.
    let nose = game.isOnPlatform ? 0 : Float(-atan2(game.climb, max(game.speed, 1))) * 0.6
    let place = path.transform(at: game.car, pitch: nose, roll: Float(game.lean) * 0.12)
    func box(_ at: SIMD3<Float>, _ size: SIMD3<Float>, _ grey: Float, glow: Float = 0) {
      boxes.append(Instance(place * Transform(at: at, scale: size), grey: grey, glow: max(glow, 0.35 * dark)))
    }
    // Thinner without its weight.
    let high: Float = game.changes.contains(.paper) ? 0.4 : 0.85
    let up = 0.18 * Float(game.level(.springs))
    box([0, 0.38 + up + high / 2, 0], [1.5, high, 3], 0.85)
    if game.changes.contains(.turbo) { box([0, 0.5 + up + high, 1.1], [0.7, 0.15 + 0.15 * Float(game.level(.turbo)), 0.6], 0.3) }
    if game.changes.contains(.spoiler) { box([0, 0.75 + high, -1.4], [1.7, 0.08, 0.4], 0.12) }
    if game.changes.contains(.catapult) { box([0, 0.12, 0], [2.3, 0.08, 4], 0.95) }
    // Mudguards, lamps ahead, a sail across the wind, and a blanket at the back.
    if game.changes.contains(.splash) { for side in [Float(-1), 1] { box([side * 0.8, 0.82, 0], [0.4, 0.06, 3.1], 0.12) } }
    for lamp in 0..<(game.level(.lamps) * 2) {
      box([(Float(lamp) - Float(game.level(.lamps)) + 0.5) * 0.26, 0.5 + up + high, 0.75], [0.2, 0.2, 0.12], 0.95, glow: 0.7)
    }
    if game.changes.contains(.sail) { box([0, 1.4 + up + high, -0.6], [0.06, 1 + 0.35 * Float(game.level(.sail)), 1], 0.95) }
    if game.changes.contains(.nomad) { box([0, 0.55 + up + high, -0.95], [1.2, 0.35, 0.35], 0.4) }
    // One small machine on the bonnet for each that works on what the others do.
    let machines = [Change.piston, .rocket, .scrap, .streak, .dynamo, .echo, .toll, .hoarder, .surfer, .twin, .monsoon, .hopper, .homing, .focus, .scout, .insight]
      .filter(game.changes.contains)
    for index in machines.indices {
      let across = (Float(index) - Float(machines.count - 1) / 2) * min(0.3, 1.4 / Float(machines.count))
      box([across, 0.45 + up + high * 0.6, 1.55], [0.2, 0.3, 0.2], index.isMultiple(of: 2) ? 0.95 : 0.4)
    }
    let width = 0.34 + 0.16 * Float(game.level(.steering))
    // One for each level, and always one left in front.
    func isLost(_ side: Float, _ end: Float) -> Bool {
      let order: [SIMD2<Float>] = [[-1, -1], [1, 1], [1, -1]]
      return order.prefix(game.level(.tripod)).contains([side, end])
    }
    for side in [Float(-1), 1] {
      for end in [Float(-1), 1] where !isLost(side, end) {
        let at = place * Transform(at: [side * 0.75, 0.36, end * 1.05], roll: .pi / 2, scale: [0.74, width, 0.74])
        wheels.append(Instance(at, grey: 0.06, glow: 0.25 * dark))
      }
      if game.changes.contains(.airjump) { box([side * 0.95, 0.75, -1.1], [0.3, 0.3, 1.2], 0.95) }
      if game.changes.contains(.wings) { box([side * (1.2 + 0.3 * Float(game.level(.wings))), 1.1, 0], [1 + 0.6 * Float(game.level(.wings)), 0.06, 0.9], 0.95) }
    }
    // The luggage on the roof is what is left for the storm to take.
    for part in 0..<game.parts {
      let across = (Float(part) - Float(game.parts - 1) / 2) * min(0.32, 1.3 / Float(game.parts))
      box([across, 0.5 + up + high, 0], [0.24, 0.24, 0.9], 0.12)
    }
    // A barrel at the back for each thing that lasts for this track only.
    let barrels = game.changes.count { $0.kind == .consumable }
    for index in 0..<barrels {
      let across = (Float(index) - Float(barrels - 1) / 2) * 0.5
      let at = place * Transform(at: [across, 0.8 + up, -1.7], scale: [0.4, 0.6, 0.4])
      wheels.append(Instance(at, grey: 0.4, glow: 0.35 * dark))
    }
  }

  /// Tumbling blocks from wall to wall. In the middle they stay low, or they would hide the car.
  private func storm(_ game: Game, clock: Double) -> [Instance] {
    let platform = game.track.platforms.last { $0.start <= game.car.z }?.top ?? 0
    // Around the car, which may be on a platform far to one side.
    let middle = game.car.x * 0.8
    return grains.map { grain in
      let turn = clock * 2.5 + grain.w
      let isAside = abs(grain.x) > 6
      let high = platform + (isAside ? 9 : 0.9) * grain.y + 0.4 * sin(turn)
      // At the sides it reaches ahead of the car, or it would only be seen when it is too late.
      let ahead = isAside ? 30.0 : 0
      let size = Float(isAside ? 1.6 + grain.y * 1.6 : 0.8)
      return Instance(
        path.transform(
          at: [middle + grain.x + sin(turn * 0.7), high, game.storm + ahead - grain.z * (isAside ? 2 : 1)], turn: Float(turn),
          pitch: Float(turn * 0.8), scale: SIMD3(repeating: size)),
        grey: 0.2 + 0.25 * Float(grain.y), castsShadow: false)
    }
  }

  /// What the weather is made of, blowing or falling through the air around the car.
  private func weather(_ game: Game, clock: Double) -> [Instance] {
    let kind = game.track.weather
    // How many, how fast each way, how large, how high up they reach, and how far down they begin.
    let (count, speed, size, high, low): (Double, SIMD3<Double>, SIMD3<Float>, Double, Double)
    switch kind {
    case .clear: return []
    case .rain: (count, speed, size, high, low) = (260, [game.wind, -26, 0], [0.03, 1, 0.03], 16, 4)
    case .dust: (count, speed, size, high, low) = (150, [5, 0.4, -4], [0.16, 0.16, 0.16], 9, 2)
    case .heat: (count, speed, size, high, low) = (90, [0, 2.4, 0], [0.05, 1.5, 0.05], 16, 10)
    case .windy: (count, speed, size, high, low) = (110, [game.wind * 5, 0, -2], [2.4, 0.03, 0.03], 10, 2)
    }
    let platform = game.track.platforms.last { $0.start <= game.car.z }?.top ?? 0
    /// The same place in the world again and again, `width` metres apart.
    func around(_ place: Double, _ width: Double) -> Double { place - (place / width).rounded(.down) * width }
    return drops.prefix(Int(count * game.strength(of: kind))).map { drop in
      let place: SIMD3<Double> = [
        game.car.x * 0.8 - 15 + around(drop.x * 30 + speed.x * clock, 30),
        platform - low + around(drop.y * high + speed.y * clock, high),
        game.car.z - 4 + around(drop.z * 60 + speed.z * clock - game.car.z, 60),
      ]
      return Instance(path.transform(at: place, scale: size), grey: 0.4, glow: 0.25, castsShadow: false)
    }
  }

  /// How thick the haze is, and how much of the sun is left. The haze is thicker as the storm comes near,
  /// so that it is felt before it is seen.
  static func air(_ game: Game) -> SIMD2<Float> {
    let storm = 0.12 + 0.6 * Float(max(0, min(1, (30 - (game.car.z - game.storm)) / 26)))
    let (dust, rain) = (Float(game.dust), Float(game.strength(of: .rain)))
    return [max(storm, 0.12 + 1.03 * dust), 1 - 0.6 * rain - 0.3 * dust]
  }
}
