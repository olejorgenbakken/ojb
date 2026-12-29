import Driving
import Foundation
import Shapes

/// Follows the sled from behind and above, and turns into a bend ahead of it.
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

  /// Where it is on the track: across and up.
  private var onTrack = SIMD2<Double>(0, 5)

  mutating func follow(_ game: Game, on path: Path, step: Double, shape: Float) {
    let sled = game.sled
    let share = 1 - exp(-8 * step)
    onTrack.x += (sled.x * 0.7 - onTrack.x) * share
    onTrack.y += (sled.y + 5 - onTrack.y) * share
    eye = path.place([onTrack.x, onTrack.y, sled.z - 7])
    let target = path.place([onTrack.x, onTrack.y - 4, sled.z + 12])
    forward = (target - eye).normalized
    right = SIMD3(0, 1, 0).cross(forward).normalized
    up = forward.cross(right)
    let height = tan(Float.pi / 6)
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
}
