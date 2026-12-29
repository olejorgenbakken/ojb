import Driving
import Foundation
import Shapes

/// Snow in the air, clouds, the night sky, birds, and how thick the haze is.
public struct Weather: Part {
  public private(set) var meshes: [Mesh]
  private static let flake = 0
  private static let cloud = 1
  private static let moon = 2
  private static let wing = 3

  /// How far the wind has moved the air, in the world, and how it blows now.
  private var drift = SIMD3<Float>.zero
  private var wind = SIMD3<Float>.zero
  /// Where the moon stands: over the end of the track, as seen from its start.
  private let moonTurn: Float

  public init(track: Track, path: Path) {
    let goal = path.place([0, 0, track.length])
    moonTurn = atan2(goal.x, goal.z)
    let dome =
      [SIMD2<Float>(0, 0), [0.5, 0]]
      + (0...4).map { step in
        let angle = Float(step) / 4 * .pi / 2
        return [max(0, cos(angle)) / 2, sin(angle) / 2]
      }
    var cloud = Mesh()
    for (x, size) in [(Float(-0.42), Float(0.5)), (-0.1, 0.85), (0.26, 0.62), (0.55, 0.34)] {
      cloud.add(.turned(dome), at: Transform(at: [x, 0, 0], scale: [size, size * 0.8, size * 0.7]))
    }
    // From the body and out, bent back like the wing of a gull.
    var wing = Mesh()
    wing.add(triangle: [0, 0, 0.3], [0.7, 0.12, 0.12], [0, 0, -0.35], normal: [0, 1, 0])
    wing.add(triangle: [0.7, 0.12, 0.12], [0.6, 0.1, -0.2], [0, 0, -0.35], normal: [0, 1, 0])
    wing.add(triangle: [0.7, 0.12, 0.12], [1.4, 0, -0.3], [0.6, 0.1, -0.2], normal: [0, 1, 0])
    // Clouds are lit as snow is, with a flat side below that is all in shade.
    cloud = cloud.painted(.snow, .snow, strokes: .zero).shaded { $0.normal.y < -0.5 ? -1 : 0.4 * $0.position.y }
    meshes = [
      Mesh.ball(sides: 4).painted(.snow), cloud, Mesh.ball(sides: 20).painted(.cream, glow: 1),
      wing.painted(.indigo),
    ]
    for (index, name) in ["flake", "cloud", "moon", "wing"].enumerated() { meshes[index].name = name }
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    let heading = moment.path.heading(at: moment.game.sled.z)
    let blows = SIMD3(cos(heading), 0, -sin(heading)) * Float(moment.game.wind) * 1.5
    // Over a second, since the wind may differ from one jump to the next.
    wind += (blows - wind) * Float(min(1, moment.step))
    drift += (wind - [0, 1.6, 0]) * Float(moment.step)
    return [
      Batch(mesh: Self.flake, instances: flakes(moment) + stars(moment)),
      Batch(mesh: Self.cloud, instances: clouds(moment)),
      Batch(mesh: Self.moon, instances: moon(moment)),
      Batch(mesh: Self.wing, instances: birds(moment)),
    ]
  }

  static func haze(at moment: Moment) -> Float { now(moment).haze }

  private enum Kind: CaseIterable {
    case clear, lightSnow, heavySnow, mist

    /// How much snow is in the air, and how thick the haze is.
    var air: SIMD2<Float> {
      switch self {
      case .clear: [0, 0.1]
      case .lightSnow: [0.35, 0.3]
      case .heavySnow: [1, 0.6]
      case .mist: [0.1, 1]
      }
    }
  }

  /// One weather at the start and one at the end, both given by the track. It changes over 24 seconds
  /// of the clock, so a sled that is put back does not change it.
  static func now(_ moment: Moment) -> (snow: Float, haze: Float) {
    let mark = Int(moment.game.track.length * 1000)
    let kinds = [1, 2].map { Kind.allCases[Int(scatter(mark, $0) * Double(Kind.allCases.count))] }
    let share = Float(max(0, min(1, (moment.clock - 10) / 24)))
    let air = kinds[0].air + (kinds[1].air - kinds[0].air) * share * share * (3 - 2 * share)
    return (air.x, air.y)
  }

  /// Each flake has its own place in the world, and comes again on the other side of the area.
  private func flakes(_ moment: Moment) -> [Instance] {
    let area = SIMD3<Float>(16, 12, 26)
    let camera = moment.camera
    let middle = camera.eye + camera.forward * 13
    let count = Int(800 * Self.now(moment).snow)
    return (0..<count).compactMap { index -> Instance? in
      let own = SIMD3(
        Float(Self.scatter(index, 3)), Float(Self.scatter(index, 4)), Float(Self.scatter(index, 5)))
      var from = own * area + drift - middle
      from -= area * (from / area).rounded(.toNearestOrAwayFromZero)
      let at = middle + from
      let seen = at - camera.eye
      let depth = seen.dot(camera.forward)
      guard depth > 1 else { return nil }
      let across = abs(seen.dot(camera.right)) / (depth * camera.half.x)
      // Not in front of the way ahead, and none that appears suddenly at the edge of the area.
      let part = from / (area / 2)
      let edge = 1 - max(abs(part.x), abs(part.y), abs(part.z))
      let size = 0.07 * min(1, (across - 0.33) * 4, edge * 6) * (0.7 + 0.6 * own.x)
      guard size > 0.01, across < 1.1 else { return nil }
      return Instance(
        Transform(at: at, scale: [size, size, size]), glow: 0.4 - 0.15 * moment.dark, castsShadow: false)
    }
  }

  /// A place on the sky: how far to the right of where the track started, how far above what is really
  /// level, and how far away it is drawn.
  private func onSky(_ camera: Camera, turn: Float, height: Float, away: Float) -> Transform {
    Transform(at: camera.eye, pitch: -World.slope)
      * Transform(at: [sin(turn) * cos(height), sin(height), cos(turn) * cos(height)] * away, turn: turn)
  }

  private func isSeen(_ place: Transform, _ camera: Camera) -> Bool {
    (place.w.xyz - camera.eye).normalized.dot(camera.forward) > 0.7
  }

  private func clouds(_ moment: Moment) -> [Instance] {
    (0..<16).compactMap { index -> Instance? in
      let turn = (Float(index) + Float(Self.scatter(index, 7))) / 16 * 2 * .pi + drift.x / 600
      let height = 0.045 + 0.1 * Float(Self.scatter(index, 8))
      let place = onSky(moment.camera, turn: turn, height: height, away: 480)
      guard isSeen(place, moment.camera) else { return nil }
      let size = 45 + 45 * Float(Self.scatter(index, 9))
      let mirror: Float = index % 2 == 0 ? 1 : -1
      return Instance(
        place * Transform(scale: [size * mirror, size * 0.6, size]), castsShadow: false)
    }
  }

  private func moon(_ moment: Moment) -> [Instance] {
    // It grows at dusk, slower than anyone sees. Fading would make it a dark disc on a light sky.
    let size = 15 * max(0, moment.dark * 2 - 1)
    guard size > 0 else { return [] }
    let place = onSky(moment.camera, turn: moonTurn, height: 0.05, away: 300)
    return [
      Instance(place * Transform(scale: [size, size, size]), castsShadow: false)
    ]
  }

  private func stars(_ moment: Moment) -> [Instance] {
    guard moment.dark > 0 else { return [] }
    // Behind the thickest haze there are none.
    let clear = max(0, 1 - Self.haze(at: moment))
    return (0..<150).compactMap { index -> Instance? in
      let place = onSky(
        moment.camera, turn: Float(Self.scatter(index, 10)) * 2 * .pi,
        height: 0.02 + 0.35 * Float(Self.scatter(index, 11)), away: 300)
      guard isSeen(place, moment.camera) else { return nil }
      let size = (0.8 + 0.9 * Float(Self.scatter(index, 12))) * moment.dark * clear
      return Instance(
        place * Transform(scale: [size, size, size]), glow: 0.9, castsShadow: false)
    }
  }

  /// A flock that circles over a place beside the track, a new one for each 260 metres. They sleep at
  /// night.
  private func birds(_ moment: Moment) -> [Instance] {
    let first = Int(max(0, moment.game.sled.z) / 260)
    return (first...first + 1).flatMap { flock -> [Instance] in
      let side = flock % 2 == 0 ? -1.0 : 1.0
      let z = Double(flock) * 260 + 220
      guard moment.isNear(z) else { return [] }
      let middle = moment.path.place([side * 22, moment.game.sled.y + 26, z])
      return (0..<7).flatMap { index -> [Instance] in
        let own = Self.scatter(index, 13 + flock)
        let angle = Float(moment.idle * 0.35 + Double(index) * 0.32 + own * 0.2) * Float(-side)
        let out = Float(14 + 5 * own)
        let at = middle + [sin(angle) * out, Float(4 * own + sin(moment.idle + own * 6)), cos(angle) * out]
        // Some strokes, and then they glide.
        let beat = moment.idle * 7 + own * 9
        let flap = Float(sin(beat) * max(0, min(1, sin(beat / 9) * 2 + 0.6))) * 0.6 + 0.15
        let body = Transform(at: at, turn: angle + .pi / 2 * Float(-side), roll: 0.25 * Float(side))
        let size = 1.6 * (1 - moment.dark)
        return [Float(1), -1].map { wing in
          Instance(
            body * Transform(roll: flap * wing, scale: [size * wing, size, size]), castsShadow: false)
        }
      }
    }
  }

  /// A number from 0 to 1 that is always the same for the same two numbers.
  static func scatter(_ index: Int, _ salt: Int) -> Double {
    wrap(sin(Double(index % 100_000) * 12.9898 + Double(salt) * 78.233) * 43758.5453, 1)
  }

  /// Like the remainder, but never below 0.
  static func wrap(_ value: Double, _ size: Double) -> Double {
    value - (value / size).rounded(.down) * size
  }
}
