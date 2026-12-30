import Foundation
import Shapes

/// The world as the sun sees it, around what is ahead of the camera. `Preview` has the
/// same shadows as the app.
public struct ShadowView {
  /// How many points the map is across.
  public static let size = 2048
  /// Half of the width it covers, and how far it sees each way along the light, in metres.
  private static let reach: Float = 56
  private static let deep: Float = 250
  private static let ahead: Float = 46

  /// From the world to the map: x and y from -1 to 1, and depth from 0 to 1 away from the sun.
  public private(set) var matrix = Transform()

  public init(_ frame: Frame) {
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
  public func reaches(_ bounds: (middle: SIMD3<Float>, radius: Float), at place: Transform) -> Bool {
    let at = matrix * (place * SIMD4(bounds.middle, 1))
    let size = max(place.x.xyz.length, place.y.xyz.length, place.z.xyz.length)
    return max(abs(at.x), abs(at.y)) < 1 + bounds.radius * size / Self.reach
  }
}

extension Frame {
  public var hasSun: Bool { light.sun.x > 0 && sun.y > 0 }

  /// Some of a batch: first those that only cast a shadow into the picture, then those that also are in it, and then the rest of
  /// what is in it.
  public struct Drawn: Sendable {
    public let mesh: Int
    public let instances: [Instance]
    /// How many of the first ones have a shadow in the map, and where those that are in the picture begin.
    public let casting: Int
    public let seen: Int
  }

  /// What is drawn. What is outside the picture or all behind full haze is not, and leaving it out changes no pixel.
  /// `isWhole` is for an eye that is somewhere else than the camera.
  public func drawn(_ shadow: ShadowView, isWhole: Bool = false) -> [Drawn] {
    let matrix = camera.matrix
    func row(_ index: Int) -> SIMD4<Float> { [matrix.x[index], matrix.y[index], matrix.z[index], matrix.w[index]] }
    // Left, right, below, above and behind, with how far inside each a place is.
    let edges = [row(3) + row(0), row(3) - row(0), row(3) + row(1), row(3) - row(1), row(3)].map { $0 / $0.xyz.length }
    return batches.compactMap { batch in
      let bounds = World.bounds[batch.mesh]
      var (aside, both, others) = ([Instance](), [Instance](), [Instance]())
      for one in batch.instances {
        let place = one.transform
        let middle = place * SIMD4(bounds.middle, 1)
        let radius = bounds.radius * max(place.x.xyz.length, place.y.xyz.length, place.z.xyz.length)
        let isSeen = isWhole || edges.allSatisfy { ($0 * middle).sum() > -radius } && (middle.xyz - camera.eye).length - radius < sight
        let casts = hasSun && one.look.w > 0 && shadow.reaches(bounds, at: place)
        if casts { if isSeen { both.append(one) } else { aside.append(one) } } else if isSeen { others.append(one) }
      }
      let all = aside + both + others
      return all.isEmpty ? nil : Drawn(mesh: batch.mesh, instances: all, casting: aside.count + both.count, seen: aside.count)
    }
  }
}
