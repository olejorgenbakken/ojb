import Foundation

// Methods and not free functions, so that they never collide with `simd` on Apple's platforms.
extension SIMD3 where Scalar == Float {
  public func dot(_ other: Self) -> Float { (self * other).sum() }
  public func cross(_ other: Self) -> Self {
    [y * other.z - z * other.y, z * other.x - x * other.z, x * other.y - y * other.x]
  }
  public var length: Float { dot(self).squareRoot() }
  public var normalized: Self { self / Swift.max(length, 1e-9) }
}

/// Four columns, laid out as `float4x4` in Metal.
public struct Transform: Equatable, Sendable {
  public var x: SIMD4<Float>
  public var y: SIMD4<Float>
  public var z: SIMD4<Float>
  public var w: SIMD4<Float>

  public init(_ x: SIMD4<Float>, _ y: SIMD4<Float>, _ z: SIMD4<Float>, _ w: SIMD4<Float>) {
    (self.x, self.y, self.z, self.w) = (x, y, z, w)
  }

  /// Scaled first, then rolled about z, pitched about x (nose down above 0), turned about y (to the
  /// right above 0), and moved last. Radians.
  public init(
    at place: SIMD3<Float> = .zero, turn: Float = 0, pitch: Float = 0, roll: Float = 0,
    scale: SIMD3<Float> = .one
  ) {
    let (ct, st, cp, sp, cr, sr) = (cos(turn), sin(turn), cos(pitch), sin(pitch), cos(roll), sin(roll))
    let turned = Transform([ct, 0, -st, 0], [0, 1, 0, 0], [st, 0, ct, 0], [0, 0, 0, 1])
    let pitched = Transform([1, 0, 0, 0], [0, cp, sp, 0], [0, -sp, cp, 0], [0, 0, 0, 1])
    let rolled = Transform([cr, sr, 0, 0], [-sr, cr, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1])
    self = turned * pitched * rolled
    x *= scale.x
    y *= scale.y
    z *= scale.z
    w = SIMD4(place, 1)
  }

  public static func * (one: Self, two: Self) -> Self {
    Transform(one * two.x, one * two.y, one * two.z, one * two.w)
  }

  public static func * (one: Self, two: SIMD4<Float>) -> SIMD4<Float> {
    let first = one.x * two.x + one.y * two.y
    return first + one.z * two.z + one.w * two.w
  }
}
