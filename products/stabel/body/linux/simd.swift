// The part of Apple's simd that the body uses, for Linux.
@_exported import Foundation

@inlinable public func simd_dot(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
  a.x * b.x + a.y * b.y + a.z * b.z
}
@inlinable public func simd_cross(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> SIMD3<Float> {
  SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}
@inlinable public func simd_length_squared(_ a: SIMD3<Float>) -> Float { simd_dot(a, a) }
@inlinable public func simd_length(_ a: SIMD3<Float>) -> Float { simd_dot(a, a).squareRoot() }
@inlinable public func simd_length(_ a: SIMD2<Float>) -> Float {
  (a.x * a.x + a.y * a.y).squareRoot()
}
@inlinable public func simd_length(_ a: SIMD4<Float>) -> Float { (a * a).sum().squareRoot() }
@inlinable public func simd_distance(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
  simd_length(a - b)
}
@inlinable public func simd_normalize(_ a: SIMD3<Float>) -> SIMD3<Float> { a / simd_length(a) }
@inlinable public func simd_mix<V: SIMD>(_ a: V, _ b: V, _ t: V) -> V
where V.Scalar: FloatingPoint { a + (b - a) * t }
@inlinable public func simd_mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
@inlinable public func simd_clamp<V: SIMD>(_ a: V, _ low: V, _ high: V) -> V
where V.Scalar: Comparable { pointwiseMin(pointwiseMax(a, low), high) }
@inlinable public func simd_max<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: Comparable {
  pointwiseMax(a, b)
}
@inlinable public func simd_min<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: Comparable {
  pointwiseMin(a, b)
}
@inlinable public func simd_abs(_ a: SIMD3<Float>) -> SIMD3<Float> {
  SIMD3(abs(a.x), abs(a.y), abs(a.z))
}
@inlinable public func simd_smoothstep(_ from: Float, _ to: Float, _ x: Float) -> Float {
  let t = max(0, min(1, (x - from) / (to - from)))
  return t * t * (3 - 2 * t)
}

public struct simd_float3x3: Equatable, Sendable {
  public var columns: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)
  @inlinable public init(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>) {
    columns = (a, b, c)
  }
  @inlinable public static func == (a: Self, b: Self) -> Bool {
    a.columns.0 == b.columns.0 && a.columns.1 == b.columns.1 && a.columns.2 == b.columns.2
  }
  @inlinable public var transpose: Self {
    let (a, b, c) = columns
    return Self(SIMD3(a.x, b.x, c.x), SIMD3(a.y, b.y, c.y), SIMD3(a.z, b.z, c.z))
  }
  @inlinable public static func * (m: Self, v: SIMD3<Float>) -> SIMD3<Float> {
    m.columns.0 * v.x + m.columns.1 * v.y + m.columns.2 * v.z
  }
  @inlinable public static func * (a: Self, b: Self) -> Self {
    Self(a * b.columns.0, a * b.columns.1, a * b.columns.2)
  }
}

public struct simd_float4x4: Equatable, Sendable {
  public var columns: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)
  @inlinable public init(columns: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>, SIMD4<Float>)) {
    self.columns = columns
  }
  @inlinable public static func == (a: Self, b: Self) -> Bool {
    a.columns.0 == b.columns.0 && a.columns.1 == b.columns.1 && a.columns.2 == b.columns.2
      && a.columns.3 == b.columns.3
  }
  @inlinable public subscript(_ i: Int) -> SIMD4<Float> {
    get { i == 0 ? columns.0 : i == 1 ? columns.1 : i == 2 ? columns.2 : columns.3 }
    set {
      switch i {
      case 0: columns.0 = newValue
      case 1: columns.1 = newValue
      case 2: columns.2 = newValue
      default: columns.3 = newValue
      }
    }
  }
  @inlinable public static func * (m: Self, v: SIMD4<Float>) -> SIMD4<Float> {
    m.columns.0 * v.x + m.columns.1 * v.y + m.columns.2 * v.z + m.columns.3 * v.w
  }
  @inlinable public static func * (a: Self, b: Self) -> Self {
    Self(columns: (a * b.columns.0, a * b.columns.1, a * b.columns.2, a * b.columns.3))
  }
  /// Every matrix here moves, turns and scales, so its last row is 0 0 0 1.
  @inlinable public var inverse: Self {
    func short(_ v: SIMD4<Float>) -> SIMD3<Float> { SIMD3(v.x, v.y, v.z) }
    let (a, b, c, d) = (short(columns.0), short(columns.1), short(columns.2), short(columns.3))
    let (x, y, z) = (simd_cross(b, c), simd_cross(c, a), simd_cross(a, b))
    let size = 1 / simd_dot(a, x)
    let back = simd_float3x3(x * size, y * size, z * size).transpose
    return Self(
      columns: (
        SIMD4(back.columns.0, 0), SIMD4(back.columns.1, 0), SIMD4(back.columns.2, 0),
        SIMD4(-(back * d), 1)
      ))
  }
}
public let matrix_identity_float4x4 = simd_float4x4(
  columns: (SIMD4(1, 0, 0, 0), SIMD4(0, 1, 0, 0), SIMD4(0, 0, 1, 0), SIMD4(0, 0, 0, 1)))

public struct simd_quatf: Equatable, Sendable {
  public var vector: SIMD4<Float>
  @inlinable public init(vector: SIMD4<Float>) { self.vector = vector }
  @inlinable public init(ix: Float, iy: Float, iz: Float, r: Float) {
    vector = SIMD4(ix, iy, iz, r)
  }
  @inlinable public init(angle: Float, axis: SIMD3<Float>) {
    vector = SIMD4(axis * sin(angle / 2), cos(angle / 2))
  }
  /// The shortest turn from one direction to another, both of length one.
  @inlinable public init(from: SIMD3<Float>, to: SIMD3<Float>) {
    let near = simd_dot(from, to)
    if near < -0.99999 {
      let aside: SIMD3<Float> = abs(from.x) < 0.9 ? SIMD3(1, 0, 0) : SIMD3(0, 1, 0)
      vector = SIMD4(simd_normalize(simd_cross(from, aside)), 0)
      return
    }
    let long = (2 * (1 + near)).squareRoot()
    vector = SIMD4(simd_cross(from, to) / long, long / 2)
  }
  @inlinable public init(_ m: simd_float3x3) {
    let (a, b, c) = m.columns
    let sum = a.x + b.y + c.z
    if sum > 0 {
      let s = (sum + 1).squareRoot() * 2
      vector = SIMD4((b.z - c.y) / s, (c.x - a.z) / s, (a.y - b.x) / s, s / 4)
    } else if a.x > b.y, a.x > c.z {
      let s = (1 + a.x - b.y - c.z).squareRoot() * 2
      vector = SIMD4(s / 4, (b.x + a.y) / s, (c.x + a.z) / s, (b.z - c.y) / s)
    } else if b.y > c.z {
      let s = (1 + b.y - a.x - c.z).squareRoot() * 2
      vector = SIMD4((b.x + a.y) / s, s / 4, (c.y + b.z) / s, (c.x - a.z) / s)
    } else {
      let s = (1 + c.z - a.x - b.y).squareRoot() * 2
      vector = SIMD4((c.x + a.z) / s, (c.y + b.z) / s, s / 4, (a.y - b.x) / s)
    }
  }
  @inlinable public var imag: SIMD3<Float> { SIMD3(vector.x, vector.y, vector.z) }
  @inlinable public var real: Float { vector.w }
  @inlinable public var inverse: Self {
    Self(vector: SIMD4(-imag, real) / (vector * vector).sum())
  }
  @inlinable public func act(_ v: SIMD3<Float>) -> SIMD3<Float> {
    let t = 2 * simd_cross(imag, v)
    return v + real * t + simd_cross(imag, t)
  }
  @inlinable public static func * (a: Self, b: Self) -> Self {
    Self(
      vector: SIMD4(
        a.real * b.imag + b.real * a.imag + simd_cross(a.imag, b.imag),
        a.real * b.real - simd_dot(a.imag, b.imag)))
  }
  @inlinable public static func *= (a: inout Self, b: Self) { a = a * b }
}
/// The shortest way round, as Apple's takes.
@inlinable public func simd_slerp(_ a: simd_quatf, _ b: simd_quatf, _ t: Float) -> simd_quatf {
  var (to, near) = (b.vector, (a.vector * b.vector).sum())
  if near < 0 { (to, near) = (-to, -near) }
  var (from, share) = (1 - t, t)
  if near < 0.9995 {
    let angle = acos(near)
    (from, share) = (sin((1 - t) * angle) / sin(angle), sin(t * angle) / sin(angle))
  }
  let sum = a.vector * from + to * share
  return simd_quatf(vector: sum / simd_length(sum))
}

// Apple's simd has these for each type as well, which is what lets long sums compile.
extension SIMD3<Float> {
  @inlinable public static func + (a: Self, b: Self) -> Self {
    Self(a.x + b.x, a.y + b.y, a.z + b.z)
  }
  @inlinable public static func - (a: Self, b: Self) -> Self {
    Self(a.x - b.x, a.y - b.y, a.z - b.z)
  }
  @inlinable public static func * (a: Self, k: Float) -> Self { Self(a.x * k, a.y * k, a.z * k) }
  @inlinable public static func * (k: Float, a: Self) -> Self { a * k }
}

public func simd_distance(_ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float {
  simd_length_squared(a - b).squareRoot()
}
public func simd_length_squared(_ a: SIMD2<Float>) -> Float { (a * a).sum() }
