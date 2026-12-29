import Driving
import Foundation
import Shapes

/// Follows the car from behind and above, and turns into a bend ahead of it. Calm: it answers to
/// everything a little, and to nothing at once.
public struct Camera: Equatable, Sendable {
  public private(set) var eye = SIMD3<Float>(0, 5, -7)
  public private(set) var right = SIMD3<Float>(1, 0, 0)
  public private(set) var up = SIMD3<Float>(0, 1, 0)
  public private(set) var forward = SIMD3<Float>(0, 0, 1)
  /// Half the width and height of the view, one metre away.
  public private(set) var half = SIMD2<Float>(0.3, 0.58)
  /// From the world to the screen: left-handed, z forward, depth from 0 to 1.
  public private(set) var matrix = Transform()

  public static let near: Float = 0.1
  public static let far: Float = 900

  /// Off with Reduce Motion: the tilt, the wider view and the jolts. What must be seen is the same.
  public var isLively = true

  /// Where it is on the track: across and up.
  private var onTrack = SIMD2<Double>(0, 5)
  /// Metres it is pushed down by a landing or a lost part, and radians it tilts and widens.
  private var jolt = 0.0
  private var tilt = 0.0
  private var widening = 0.0
  private var lastZ = Double.infinity
  private var lastParts = 0

  mutating func follow(_ game: Game, on path: Path, step: Double, shape: Float) {
    let car = game.car
    let curvature = game.track.curvature(at: car.z)
    // It is there at once when the car is put back after a fall.
    let isPutBack = car.z < lastZ
    func share(_ rate: Double) -> Double { isPutBack ? 1 : 1 - exp(-rate * step) }

    // The platforms and not the jump, so that a jump looks high and the landing stays still. It is
    // already on its way up or down to the next platform before the car is.
    let above = car.y - ground(at: car.z, on: game.track)
    let aim = ground(at: car.z + 3, on: game.track) + (above > 0 ? 0.45 * above : above)
    // Faster in a fall, to keep the car in view.
    onTrack.y += (aim + 5 - onTrack.y) * share(above < -0.5 ? 20 : 8)
    // Outwards in a bend, where the view turns away from the car.
    let middle = -40 * curvature
    onTrack.x += (car.x * 0.8 + middle - onTrack.x) * share(10)
    // Never so far to the side that the car leaves the view.
    onTrack.x = max(car.x + middle - 0.9, min(car.x + middle + 0.9, onTrack.x))

    let hit = game.parts < lastParts ? 0.3 : game.impact / 14 * 0.12
    jolt += ((isLively ? hit : 0) - jolt) * share(hit > jolt ? 40 : 14)
    tilt += ((isLively ? 2.4 * curvature : 0) - tilt) * share(4)
    // At once with a boost, and slowly back. It widens 14 degrees at the most.
    let wider = isLively ? 0.08 * min(1, max(0, game.speed - 24) / 5) + 0.17 * game.boosted : 0
    widening += (wider - widening) * share(wider > widening ? 9 : 3)
    lastZ = car.z
    lastParts = game.parts

    let y = onTrack.y - jolt
    // Higher up in a slope, to see further down the road.
    let slope = game.track.steepness(at: car.z) * 10
    look(
      from: path.place([onTrack.x, y + 3 * slope, car.z - 7 - 2.5 * slope]),
      at: path.place([onTrack.x, y - 4.7, car.z + 12]), shape: shape)
  }

  /// In the workshop the car is seen from the front and above. It is in the upper part of the view, where the
  /// workshop leaves room for it.
  mutating func show(_ car: SIMD3<Double>, on path: Path, shape: Float) {
    (tilt, widening, lastZ) = (0, 0, .infinity)
    let height = tan(Float.pi / 6)
    half = [height * shape, height]
    // Further away in a narrow view, so that all of the car and what sticks out of it is there.
    let away = max(1, 0.6 / Double(shape)) * 1.4
    look(
      from: path.place(car + [2.8 * away, 5 * away, 5.4 * away]), at: path.place(car + [1.05 * away, 0.2, 2 * away]),
      shape: shape)
  }

  /// Over the start of a track, high enough to see how it goes on.
  mutating func overlook(_ track: Track, on path: Path, shape: Float) {
    let edge = SIMD3(0, track.platforms[0].top, track.platforms[0].end)
    (tilt, widening, lastZ) = (0, 0, .infinity)
    let height = tan(Float.pi / 6)
    half = [height * shape, height]
    look(from: path.place(edge + [0, 21, -22]), at: path.place(edge + [0, 0, 34]), shape: shape)
  }

  private mutating func look(from eye: SIMD3<Float>, at target: SIMD3<Float>, shape: Float) {
    self.eye = eye
    forward = (target - eye).normalized
    let level = SIMD3(0, 1, 0).cross(forward).normalized
    right = level * Float(cos(tilt)) - forward.cross(level) * Float(sin(tilt))
    up = forward.cross(right)
    let height = tan((Float.pi / 3 + Float(widening)) / 2)
    half = [height * shape, height]

    let depth = Self.far / (Self.far - Self.near)
    let look = Transform(
      [right.x, up.x, forward.x, 0], [right.y, up.y, forward.y, 0], [right.z, up.z, forward.z, 0],
      [-right.dot(eye), -up.dot(eye), -forward.dot(eye), 1])
    matrix =
      Transform(
        [1 / half.x, 0, 0, 0], [0, 1 / half.y, 0, 0], [0, 0, depth, 1],
        [0, 0, -Self.near * depth, 0]) * look
  }

  /// The top of the platform there, and an even slope across a gap.
  private func ground(at z: Double, on track: Track) -> Double {
    let platforms = track.platforms
    let before = platforms.last { $0.start <= z } ?? platforms[0]
    guard z > before.end, let after = platforms.first(where: { $0.start > z }) else { return before.top }
    let share = (z - before.end) / (after.start - before.end)
    return before.top + (after.top - before.top) * share
  }
}
