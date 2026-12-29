import Driving
import Foundation
import Shapes

/// Snow that the sled throws up: behind the skis, in bends and when it lands. Also its tracks, and the
/// shadow that shows where it will land.
public struct Spray: Part {
  public private(set) var meshes: [Mesh]
  private static let lump = 0
  private static let disc = 1
  private static let strip = 2

  private static let most = 60
  /// How far each ski is from the middle, and how far behind the middle the snow leaves it.
  private static let ski = 0.55
  private static let tail = 1.1

  /// Places are along the track, as in `Path`.
  private struct Lump {
    var at: SIMD3<Double>
    var speed: SIMD3<Double>
    var size: Double
    var age = 0.0
    var life: Double
  }
  private var lumps: [Lump] = []
  private var made = 0
  private var unspent = 0.0
  private var lastImpact = 0.0
  /// Where the sled has touched the floor, and nothing where it was in the air.
  private var trail: [SIMD3<Double>?] = []

  public init(track: Track, path: Path) {
    var strip = Mesh()
    let corners: [SIMD3<Float>] = [[-0.5, 0, -0.5], [-0.5, 0, 0.5], [0.5, 0, 0.5], [0.5, 0, -0.5]]
    strip.add(triangle: corners[0], corners[1], corners[2], normal: [0, 1, 0])
    strip.add(triangle: corners[0], corners[2], corners[3], normal: [0, 1, 0])
    // Snow in shade with a third of indigo in it.
    let shadow = Paint(0xF6F6F6, shade: 0xCBCACF)
    meshes = [
      Mesh.ball(sides: 8).painted(.snow, .snow, strokes: .zero),
      Mesh.turned([[0.5, 0], [0, 0]], sides: 32).painted(shadow, .snow, strokes: .zero),
      strip.painted(.snow, .snow, strokes: .zero),
    ]
    for (index, name) in ["lump", "shadow", "strip"].enumerated() { meshes[index].name = name }
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    throwSnow(game, moment.step)
    follow(game)
    let glow = 0.1 * moment.dark
    return [
      Batch(
        mesh: Self.lump,
        instances: lumps.map { lump in
          let size = Float(lump.size * (1 - lump.age / lump.life).squareRoot())
          // Drawn out along the way it flies as seen from the sled, so that it reads as thrown.
          let way = lump.speed - [0, 0, game.speed]
          let flat = (way.x * way.x + way.z * way.z).squareRoot()
          let quick = Float((flat * flat + way.y * way.y).squareRoot())
          return Instance(
            moment.path.transform(
              at: lump.at, turn: Float(atan2(way.x, way.z)), pitch: Float(-atan2(way.y, flat)),
              scale: SIMD3(1, 1, 1 + min(1, quick * 0.12)) * size), glow: glow)
        }),
      Batch(mesh: Self.disc, instances: shadow(game, moment.path)),
      Batch(mesh: Self.strip, instances: tracks(game, moment.path)),
    ]
  }

  private mutating func throwSnow(_ game: Game, _ step: Double) {
    for index in lumps.indices {
      lumps[index].speed.y -= 9 * step
      lumps[index].at += lumps[index].speed * step
      lumps[index].age += step
    }
    lumps.removeAll { $0.age >= $0.life }

    // The impact rises only in the moment it lands.
    if game.impact > lastImpact + 1 { land(game) }
    lastImpact = game.impact

    guard game.isOnFloor, game.speed > 4 else { return }
    // A bend throws snow from the ski on the outside, and most of it when the sled is on the outside.
    let curvature = game.track.curvature(at: game.sled.z)
    let isSlow = curvature != 0 && game.speed < 23
    let hard = min(1, abs(game.lean) + abs(curvature) * 40)
    let outside = curvature == 0 ? -game.lean : -curvature
    unspent += step * (6 + 40 * hard) * game.speed / 24
    while unspent >= 1 {
      unspent -= 1
      let one = Weather.scatter(made, 1)
      let isOutside = one < 0.5 + hard / 2
      let side = (outside < 0) == isOutside ? -1.0 : 1.0
      let isAlone = game.changes.contains(.noSki)
      let up = 1.5 + (1 + 1.5 * hard) * Weather.scatter(made, 2)
      add(
        at: game.sled + [isAlone ? Self.ski : side * Self.ski, 0.08, -Self.tail + one],
        // Most of the sled's own speed, or it would be out of the picture before it is seen.
        speed: [side * (0.8 + 3.5 * hard * one), up, game.speed * (0.8 + 0.12 * one)],
        size: (0.1 + 0.14 * Weather.scatter(made, 3)) * (isSlow ? 1.4 : 1))
    }
  }

  private mutating func land(_ game: Game) {
    let count = Int(min(20, max(0, game.impact)))
    for index in 0..<count {
      let angle = (Double(index) + Weather.scatter(made, 4)) / Double(count) * 2 * .pi
      let quick = 1.5 + 0.12 * game.impact + Weather.scatter(made, 5)
      add(
        at: game.sled + [cos(angle) * 0.9, 0.1, sin(angle) * 1.1],
        speed: [cos(angle) * quick, 1.2 + 1.8 * Weather.scatter(made, 6), game.speed * 0.9 + sin(angle) * quick],
        size: 0.16 + 0.19 * Weather.scatter(made, 7))
    }
  }

  private mutating func add(at: SIMD3<Double>, speed: SIMD3<Double>, size: Double) {
    made += 1
    if lumps.count >= Self.most { lumps.removeFirst() }
    lumps.append(
      Lump(at: at, speed: speed, size: size, life: 0.35 + 0.25 * Weather.scatter(made, 8)))
  }

  private mutating func follow(_ game: Game) {
    let isTouching = game.isOnFloor
    if let last = trail.last, let last {
      if isTouching, abs(game.sled.z - last.z) < 0.6 { return }
      // Put back after a fall, or drawn seldom: no line across from there.
      if !isTouching || abs(game.sled.z - last.z) > 6 { trail.append(nil) }
    }
    if isTouching { trail.append(game.sled) }
    if trail.count > 50 { trail.removeFirst(trail.count - 50) }
  }

  private func tracks(_ game: Game, _ path: Path) -> [Instance] {
    let skis = game.changes.contains(.noSki) ? [Self.ski] : [-Self.ski, Self.ski]
    return zip(trail, trail.dropFirst() + [game.isOnFloor ? game.sled : nil]).flatMap { from, to -> [Instance] in
      guard let from, let to, to.z > from.z else { return [] }
      let along = to - from
      return skis.map { ski in
        let middle = (from + to) / 2 + [ski, 0.02, 0]
        return Instance(
          path.transform(
            at: middle, turn: Float(atan2(along.x, along.z)),
            scale: [0.22, 1, Float((along.x * along.x + along.z * along.z).squareRoot()) + 0.04]),
          value: -0.6, castsShadow: false)
      }
    }
  }

  /// Straight below whatever the sun does, so that it always says where the sled will land. Smaller and
  /// darker the higher the sled is, and cut where the floor ends.
  private func shadow(_ game: Game, _ path: Path) -> [Instance] {
    let sled = game.sled
    let below = game.track.floors.last {
      $0.start <= sled.z && $0.end >= sled.z && $0.top <= sled.y + 0.01
        && abs($0.centre.x - sled.x) <= $0.size.x / 2
    }
    guard let below else { return [] }
    let high = min(1, (sled.y - below.top) / 2.5)
    let size = 1 - 0.4 * high
    // Almost hidden by the sled on the floor, where the sun gives it a shadow too, and clear in the air.
    // The light rim shows it on the dark band at an edge.
    return [(1.08 + 0.12 * high, 0.3 * high, 0.03), (1, -0.7 - 0.3 * high, 0.045)].map { wide, value, up in
      let reach = SIMD2(0.85, 1.3) * size * wide
      let left = max(sled.x - reach.x, below.centre.x - below.size.x / 2)
      let right = min(sled.x + reach.x, below.centre.x + below.size.x / 2)
      let back = max(sled.z - reach.y, below.start)
      let front = min(sled.z + reach.y, below.end)
      return Instance(
        path.transform(
          at: [(left + right) / 2, below.top + up, (back + front) / 2],
          scale: [Float(right - left), 1, Float(front - back)]),
        value: Float(value), castsShadow: false)
    }
  }
}
