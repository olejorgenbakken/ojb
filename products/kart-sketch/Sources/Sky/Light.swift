import Foundation
import Shapes

/// The three places on the way down, in order. `STYLE.md` says what each one is.
public enum Region: Int, CaseIterable, Sendable {
  case pillows, coldSide, lamps

  /// How much of each there is at a place along the track. One goes over in the next in 60 metres.
  public static func shares(at z: Double, of length: Double) -> SIMD3<Float> {
    func past(_ border: Double) -> Float {
      let share = Float(max(0, min(1, (z - border * length) / 60 + 0.5)))
      return share * share * (3 - 2 * share)
    }
    let (second, third) = (past(0.35), past(0.7))
    return [1 - second, second - third, third]
  }
}

/// The colours of the light, as linear red, green and blue.
public struct Light: Equatable, Sendable {
  public var zenith: SIMD3<Float>
  public var horizon: SIMD3<Float>
  public var haze: SIMD3<Float>
  /// What reaches a surface that the sun does not.
  public var ambient: SIMD3<Float>
  /// What the sun adds to it, and at night the moon. Together they give white snow its colour.
  public var sun: SIMD3<Float>
  /// How much of `sun` comes from one direction and gives shadows. In twilight it comes from all over.
  public var direct: Float
  /// From 0 in daylight to 1 at night.
  public var dark: Float

  /// A place at a time, as it must come out on the screen: the top of the sky, where it meets the
  /// mountain, snow in the light, snow in shade, and haze. The table is in `STYLE.md`.
  private struct Key {
    var colours: [SIMD3<Float>]
    init(_ colours: UInt32...) { self.colours = colours.map(linear) }
  }
  /// For each region: morning, midday, sunset and night.
  private static let keys: [[Key]] = [
    [
      Key(0x6CBDEB, 0xFFD9C2, 0xFFF1DC, 0xB79BE8, 0xF7C6D9),
      Key(0x1E7FE0, 0xA8E6F5, 0xFFFBEF, 0x8FA6F2, 0x9FD0FA),
      Key(0x5B3FA8, 0xFFB35C, 0xFFC9A3, 0x8E62C9, 0xF79A9A),
      Key(0x0D1650, 0x3F5FC0, 0x7C9FF0, 0x33479F, 0x3A56B0),
    ],
    [
      Key(0x3FA9D6, 0xD9F7E4, 0xF2FFF3, 0x5FB9D6, 0xA9E8E2),
      Key(0x0B6FC9, 0x7FEBEB, 0xF4FFFC, 0x4FB4E0, 0x6FDCE8),
      Key(0x2F4FA6, 0xFFC58A, 0xFFD6C2, 0x4F86C9, 0xA3A6E8),
      Key(0x061A45, 0x1F7F9E, 0x52A8CE, 0x1C5590, 0x1B6488),
    ],
    [
      Key(0x6FA8E0, 0xFFE3A8, 0xFFF0D0, 0xA08BE0, 0xFFC79A),
      Key(0x2A86D9, 0xC9EFE0, 0xFFF8E6, 0x8C9BEA, 0xA9CDF5),
      Key(0x45308F, 0xFF8F5C, 0xFFBE93, 0x7A4FB5, 0xD9739A),
      Key(0x150F45, 0x5A3FA6, 0x8F88E6, 0x3D348F, 0x46349A),
    ],
  ]

  /// `regions` is how much there is of each, from `Region.shares`.
  public init(_ sun: Sun, in regions: SIMD3<Float> = [1, 0, 0]) {
    func past(_ value: Double, _ from: Double, _ to: Double) -> Float {
      let share = Float(max(0, min(1, (value - from) / (to - from))))
      return share * share * (3 - 2 * share)
    }
    let altitude = sun.altitude
    let night = 1 - past(altitude, -8, 2)
    // A day in winter has a midday too.
    let midday = past(altitude, 2, max(3, min(30, 0.8 * sun.highest)))
    // The sun is in the east before noon, on both halves of the earth.
    let evening = past(-sin(sun.azimuth * .pi / 180), -0.15, 0.15)
    let low = 1 - night - midday
    let times = [low * (1 - evening), midday, low * evening, night]
    var mixed = [SIMD3<Float>](repeating: .zero, count: 5)
    for region in Region.allCases {
      for (time, share) in times.enumerated() {
        for (index, colour) in Self.keys[region.rawValue][time].colours.enumerated() {
          mixed[index] += colour * regions[region.rawValue] * share
        }
      }
    }
    (zenith, horizon, haze) = (mixed[0], mixed[1], mixed[4])
    // Divided by how much light the paint of snow gives back.
    ambient = mixed[3] / 0.92
    self.sun = mixed[2] / 0.92 - ambient
    // The moon takes over when the sun has gone, and between them there are no shadows.
    direct = max(past(altitude, -1, 2), 1 - past(altitude, -7, -4))
    dark = Float(max(0, min(1, -altitude / 5)))
  }

  /// Whether text on the sky has to be light.
  public var isDark: Bool {
    ((zenith + horizon) / 2 * [0.2126, 0.7152, 0.0722]).sum() < 0.2
  }
}
