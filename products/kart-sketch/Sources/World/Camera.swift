import Driving
import Foundation
import Shapes

/// Follows the sled from behind and above, and turns into a bend ahead of it. Calm: it answers to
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
  private var lift = 0.0
  private var lastZ = Double.infinity
  private var lastParts = 0

  mutating func follow(_ game: Game, on path: Path, step: Double, shape: Float) {
    let sled = game.sled
    let curvature = game.track.curvature(at: sled.z)
    // It is there at once when the sled is put back after a fall.
    let isPutBack = sled.z < lastZ
    func share(_ rate: Double) -> Double { isPutBack ? 1 : 1 - exp(-rate * step) }

    // The floors and not the jump, so that a jump looks high and the landing stays still. It is
    // already on its way up or down to the next floor before the sled is.
    let above = sled.y - ground(at: sled.z, on: game.track)
    let aim = ground(at: sled.z + 3, on: game.track) + (above > 0 ? 0.45 * above : above)
    // Faster in a fall, to keep the sled in view.
    onTrack.y += (aim + 5 - onTrack.y) * share(above < -0.5 ? 20 : 8)
    // Outwards in a bend, where the view turns away from the sled.
    let middle = -40 * curvature
    onTrack.x += (sled.x * 0.8 + middle - onTrack.x) * share(10)
    // Never so far to the side that the sled leaves the view.
    onTrack.x = max(sled.x + middle - 0.9, min(sled.x + middle + 0.9, onTrack.x))

    let hit = game.parts < lastParts ? 0.3 : game.impact / 14 * 0.12
    jolt += ((isLively ? hit : 0) - jolt) * share(hit > jolt ? 40 : 14)
    tilt += ((isLively ? 2.4 * curvature : 0) - tilt) * share(4)
    // Only above 24 m/s, the most without the inside of a bend. It widens 6 degrees at the most.
    widening += ((isLively ? max(0, game.speed - 24) * 0.02 : 0) - widening) * share(4)
    // Higher when the avalanche is near, to see over it.
    let nearness = max(0, min(1, (14 - (sled.z - game.avalanche)) / 10))
    lift += (0.7 * nearness - lift) * share(4)
    lastZ = sled.z
    lastParts = game.parts

    let y = onTrack.y - jolt
    eye = path.place([onTrack.x, y + lift, sled.z - 7])
    let target = path.place([onTrack.x, y - 4.7 - lift, sled.z + 12])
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

  /// The top of the floor there, and an even slope across a gap.
  private func ground(at z: Double, on track: Track) -> Double {
    let floors = track.floors
    let before = floors.last { $0.start <= z } ?? floors[0]
    guard z > before.end, let after = floors.first(where: { $0.start > z }) else { return before.top }
    let share = (z - before.end) / (after.start - before.end)
    return before.top + (after.top - before.top) * share
  }
}
