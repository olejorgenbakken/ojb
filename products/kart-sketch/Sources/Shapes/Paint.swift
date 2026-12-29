import Foundation

/// What a surface is painted with. Light and shade are colours of their own and not the first one made
/// lighter or darker, so nothing turns grey. How they are used is in `STYLE.md`. 16 bytes: four times
/// red, green and blue in sRGB, laid out as `uint4` in Metal.
public struct Paint: Equatable, Sendable {
  public var base: SIMD4<UInt8>
  public var light: SIMD4<UInt8>
  public var shade: SIMD4<UInt8>
  /// What is under it or sewn on it, where the painting of the material says so: a chip, rust, a stitch.
  public var spot: SIMD4<UInt8>

  /// Colours as `0xRRGGBB`. Without its own light and shade it gets them by the rules in `STYLE.md`:
  /// light goes towards yellow, and shade towards violet.
  public init(_ base: UInt32, light: UInt32? = nil, shade: UInt32? = nil, spot: UInt32 = 0x241A5E) {
    let own = linear(base)
    self.base = Self.bytes(base)
    self.light = light.map(Self.bytes) ?? Self.bytes(own + (SIMD3(1, 0.92, 0.72) - own) * 0.45)
    // The power makes it more saturated, or a pale one would be grey in shade.
    let deep = SIMD3(pow(own.x, 1.6), pow(own.y, 1.6), pow(own.z, 1.6))
    self.shade = shade.map(Self.bytes) ?? Self.bytes(deep * [0.5, 0.42, 0.85] + [0.02, 0, 0.03])
    self.spot = Self.bytes(spot)
  }

  private init(_ base: SIMD4<UInt8>, _ light: SIMD4<UInt8>, _ shade: SIMD4<UInt8>, _ spot: SIMD4<UInt8>) {
    (self.base, self.light, self.shade, self.spot) = (base, light, shade, spot)
  }

  /// Takes the paint of each copy, from `Instance.paint`.
  public static let copy = Paint(.zero, .zero, .zero, .zero)

  /// Some of each, for places that go over into each other. The shares are one together.
  public static func mix(_ paints: [Paint], _ shares: SIMD3<Float>) -> Paint {
    func sum(_ colour: KeyPath<Paint, SIMD4<UInt8>>) -> SIMD4<UInt8> {
      var all = SIMD4<Float>.zero
      for (index, paint) in paints.prefix(3).enumerated() {
        all += SIMD4<Float>(paint[keyPath: colour]) * shares[index]
      }
      return SIMD4<UInt8>(all, rounding: .toNearestOrAwayFromZero)
    }
    return Paint(sum(\.base), sum(\.light), sum(\.shade), sum(\.spot))
  }

  private static func bytes(_ hex: UInt32) -> SIMD4<UInt8> {
    [UInt8(hex >> 16 & 255), UInt8(hex >> 8 & 255), UInt8(hex & 255), 255]
  }

  private static func bytes(_ linear: SIMD3<Float>) -> SIMD4<UInt8> {
    func byte(_ value: Float) -> UInt8 { UInt8(shown(value) * 255 + 0.5) }
    return [byte(linear.x), byte(linear.y), byte(linear.z), 255]
  }
}

/// The colours in `STYLE.md` that are reserved for one thing each.
extension Paint {
  public static let enamel = Paint(0xE8402A, light: 0xFF7F52, shade: 0x9C1B4B)
  public static let cream = Paint(0xFFF3D6, light: 0xFFFFFF, shade: 0xE3A9A6)
  public static let brass = Paint(0xF5B53A, light: 0xFFF0A0, shade: 0xA8551F, spot: 0x5BC7A0)
  public static let copper = Paint(0xD9743A, light: 0xFFB37A, shade: 0x8A2F4C, spot: 0x5BC7A0)
  public static let robe = Paint(0x12796B, light: 0x3DBE94, shade: 0x0C3F5E)
  public static let rollers = Paint(0xFF7FA8, light: 0xFFD0D8, shade: 0xB83E8C)
  public static let hair = Paint(0xD9C8F2, light: 0xFFFFFF, shade: 0x8E78C8)
  public static let skin = Paint(0xF2B08C, light: 0xFFD9B8, shade: 0xC4647A)
  public static let skiWood = Paint(0xC98142, light: 0xF2B66A, shade: 0x7A3B4E)
  public static let glove = Paint(0xFFC928, light: 0xFFF7C8, shade: 0xE0791A)
  public static let lamp = Paint(0xFFD23F, light: 0xFFF7C8, shade: 0xE0791A)
  public static let indigo = Paint(0x241A5E, light: 0x3B2F8C, shade: 0x120C3A, spot: 0xFFF3D6)
  /// The edge of a floor at night, with the colours of the hem the other way round.
  public static let nightHem = Paint(0xFFF3D6, light: 0xFFFFFF, shade: 0xE3A9A6, spot: 0x241A5E)
  public static let iron = Paint(0x4B3F86, light: 0x8E86D8, shade: 0x241A5E, spot: 0xD9743A)
  public static let ice = Paint(0x35D0D6, light: 0xC9FFF4, shade: 0x0E6FA8)
  /// Its shade is mostly the light that does not reach it, so its own is only a little towards violet.
  public static let snow = Paint(0xF6F6F6, light: 0xFFFFFF, shade: 0xD9D6F6)
}

/// From `0xRRGGBB` to the red, green and blue that light is counted in.
public func linear(_ hex: UInt32) -> SIMD3<Float> {
  func part(_ shift: UInt32) -> Float {
    let value = Float(hex >> shift & 255) / 255
    return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
  }
  return [part(16), part(8), part(0)]
}

/// And back, to what is written in a picture, from 0 to 1.
public func shown(_ linear: Float) -> Float {
  let value = max(0, min(1, linear))
  return value < 0.0031308 ? value * 12.92 : 1.055 * pow(value, 1 / 2.4) - 0.055
}
