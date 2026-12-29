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

  init(track: Track, path: Path) {
    self.path = path
    // The way that is driven, and as much as can be seen of the others: those that were not taken, and
    // both of the next ones.
    var routes = [Route(track: track, path: path, from: -.infinity, to: .infinity)]
    func addWay(_ track: Track, from end: Double) {
      routes.append(Route(track: track, path: Path(track), from: end, to: end + Track.seen))
    }
    for (index, side) in track.ways.enumerated() {
      let other = Track.before(track, choice: index).taking(side == .left ? .right : .left)
      addWay(other, from: track.forks[index].end)
    }
    if let fork = track.nextFork {
      addWay(track.taking(.left), from: fork.end)
      addWay(track.taking(.right), from: fork.end)
    }
    rocks = routes.indices.map { index in
      Rock(routes[index], beside: routes.indices.filter { $0 != index }.map { routes[$0] })
    }
    var random = SeededRandom(state: 1)
    grains = (0..<240).map { _ in
      [
        .random(in: -16...16, using: &random), .random(in: 0...1, using: &random),
        .random(in: 0...26, using: &random), .random(in: 0...6, using: &random),
      ]
    }
  }

  mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    var boxes = rocks.flatMap { rock in
      rock.still.filter { moment.isNear($0.z, behind: 40, ahead: 400) }.map(\.block)
    }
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
    let signs = Self.signs.drawn(game, path: path, isCalm: moment.isCalm)
    // Their pictures come after the box and the wheel.
    let pictures = signs.pictures.map { Batch(mesh: $0.mesh + 2, instances: $0.instances) }
    return [
      Batch(mesh: 0, instances: boxes + signs.boxes), Batch(mesh: 1, instances: wheels + signs.cylinders),
    ] + pictures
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
    let up: Float = game.changes.contains(.springs) ? 0.2 : 0
    box([0, 0.38 + up + high / 2, 0], [1.5, high, 3], 0.85)
    if game.changes.contains(.engine) { box([0, 0.5 + up + high, 1.1], [0.7, 0.3, 0.6], 0.3) }
    if game.changes.contains(.spoiler) { box([0, 0.75 + high, -1.4], [1.7, 0.08, 0.4], 0.12) }
    if game.changes.contains(.stormRider) { box([0, 0.12, 0], [2.3, 0.08, 4], 0.95) }
    let width: Float = game.changes.contains(.tyres) ? 0.55 : 0.34
    for side in [Float(-1), 1] {
      for end in [Float(-1), 1] where !(game.changes.contains(.noSki) && side < 0 && end < 0) {
        let at = place * Transform(at: [side * 0.75, 0.36, end * 1.05], roll: .pi / 2, scale: [0.74, width, 0.74])
        wheels.append(Instance(at, grey: 0.06, glow: 0.25 * dark))
      }
      if game.changes.contains(.feather) { box([side * 0.95, 0.75, -1.1], [0.3, 0.3, 1.2], 0.95) }
      if game.changes.contains(.sail) { box([side * 1.5, 1.1, 0], [1.6, 0.06, 0.9], 0.95) }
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
    let floor = game.track.floors.last { $0.start <= game.sled.z }?.top ?? 0
    // Around the car, which may be on a floor far to one side.
    let middle = game.sled.x * 0.8
    return grains.map { grain in
      let turn = clock * 2.5 + grain.w
      let isAside = abs(grain.x) > 6
      let high = floor + (isAside ? 9 : 0.9) * grain.y + 0.4 * sin(turn)
      // At the sides it reaches ahead of the car, or it would only be seen when it is too late.
      let ahead = isAside ? 30.0 : 0
      let size = Float(isAside ? 1.6 + grain.y * 1.6 : 0.8)
      return Instance(
        path.transform(
          at: [middle + grain.x + sin(turn * 0.7), high, game.avalanche + ahead - grain.z * (isAside ? 2 : 1)], turn: Float(turn),
          pitch: Float(turn * 0.8), scale: SIMD3(repeating: size)),
        grey: 0.2 + 0.25 * Float(grain.y), castsShadow: false)
    }
  }

  /// Thicker as the storm comes near, so that it is felt before it is seen.
  static func haze(_ game: Game) -> Float {
    0.12 + 0.6 * Float(max(0, min(1, (30 - (game.sled.z - game.avalanche)) / 26)))
  }
}
