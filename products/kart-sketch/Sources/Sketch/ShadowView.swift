import Foundation
import Shapes
import World

/// The world as the sun sees it, around what is ahead of the camera. `Preview` links to this file, so
/// that both have the same shadows.
struct ShadowView {
  /// How many points the map is across.
  static let size = 2048
  /// Half of the width it covers, and how far it sees each way along the light, in metres.
  private static let reach: Float = 56
  private static let deep: Float = 250
  private static let ahead: Float = 46

  /// From the world to the map: x and y from -1 to 1, and depth from 0 to 1 away from the sun.
  var matrix = Transform()

  init(_ frame: Frame) {
    guard frame.hasSun else { return }
    let sun = frame.sun
    let right = SIMD3(0, 0, 1).cross(sun).normalized
    let up = sun.cross(right)
    // It only moves by whole points, or the edges of the shadows would crawl. They are counted from a
    // place nearby, because the sun turns a little all the time, and far away that is many points.
    let point = Self.reach * 2 / Float(Self.size)
    let middle = frame.camera.eye + frame.camera.forward * Self.ahead
    let near = (middle / 64).rounded(.toNearestOrAwayFromZero) * 64
    let x = right.dot(near) + ((middle - near).dot(right) / point).rounded() * point
    let y = up.dot(near) + ((middle - near).dot(up) / point).rounded() * point
    let (a, b, c) = (right / Self.reach, up / Self.reach, -sun / (2 * Self.deep))
    matrix = Transform(
      [a.x, b.x, c.x, 0], [a.y, b.y, c.y, 0], [a.z, b.z, c.z, 0],
      [-x / Self.reach, -y / Self.reach, 0.5 - c.dot(middle), 1])
  }

  /// Whether the shadow of something can fall inside the map. Most of the mountain is outside it.
  func reaches(_ bounds: (middle: SIMD3<Float>, radius: Float), at place: Transform) -> Bool {
    let at = matrix * (place * SIMD4(bounds.middle, 1))
    let size = max(place.x.xyz.length, place.y.xyz.length, place.z.xyz.length)
    return max(abs(at.x), abs(at.y)) < 1 + bounds.radius * size / Self.reach
  }
}

extension Frame {
  var hasSun: Bool { light.sun.x > 0 && sun.y > 0 }
}
