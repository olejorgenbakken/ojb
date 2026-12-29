import Foundation

public struct Place: Equatable, Sendable {
  public var latitude: Double
  public var longitude: Double

  public init(latitude: Double, longitude: Double) {
    self.latitude = latitude
    self.longitude = longitude
  }

  /// The main city of a time zone, from the system's `zone.tab`. No permission is needed for it.
  public init?(timeZone: String, table: String) {
    for line in table.split(separator: "\n") {
      let columns = line.split(separator: "\t")
      guard columns.count >= 3, columns[2] == timeZone else { continue }
      let position = columns[1]
      guard let split = position.dropFirst().firstIndex(where: { "+-".contains($0) }),
        let latitude = Self.degrees(position[..<split], digits: 2),
        let longitude = Self.degrees(position[split...], digits: 3)
      else { return nil }
      self.init(latitude: latitude, longitude: longitude)
      return
    }
    return nil
  }

  /// Reads `+5955` or `+0104500`: a sign, degrees, minutes and perhaps seconds.
  private static func degrees(_ text: Substring, digits: Int) -> Double? {
    let numbers = text.dropFirst()
    let small = numbers.dropFirst(digits)
    guard let whole = Double(numbers.prefix(digits)), let minutes = Double(small.prefix(2))
    else { return nil }
    let seconds = Double(small.dropFirst(2)) ?? 0
    return (whole + minutes / 60 + seconds / 3600) * (text.first == "-" ? -1 : 1)
  }
}

/// Where the sun is, to about a tenth of a degree. The formulas are the low-precision ones in the
/// Astronomical Almanac.
public struct Sun: Equatable, Sendable {
  /// Degrees above the horizon.
  public var altitude: Double
  /// Degrees from north, through east.
  public var azimuth: Double

  public init(at date: Date, from place: Place) {
    let radians = Double.pi / 180
    let days = date.timeIntervalSince1970 / 86400 - 10957.5
    let mean = (280.460 + 0.9856474 * days) * radians
    let anomaly = (357.528 + 0.9856003 * days) * radians
    let along = mean + (1.915 * sin(anomaly) + 0.020 * sin(2 * anomaly)) * radians
    let tilt = 23.439 * radians
    let ascension = atan2(cos(tilt) * sin(along), cos(along))
    let declination = asin(sin(tilt) * sin(along))
    let sidereal = (18.697374558 + 24.06570982441908 * days) * 15
    let hour = (sidereal + place.longitude) * radians - ascension
    let latitude = place.latitude * radians

    let height = sin(latitude) * sin(declination) + cos(latitude) * cos(declination) * cos(hour)
    altitude = asin(height) / radians
    let east = -cos(declination) * sin(hour)
    let north = sin(declination) * cos(latitude) - cos(declination) * cos(hour) * sin(latitude)
    azimuth = (atan2(east, north) / radians + 360).truncatingRemainder(dividingBy: 360)
  }
}

/// The colours of the light, as linear red, green and blue.
public struct Light: Equatable, Sendable {
  public var zenith: SIMD3<Float>
  public var horizon: SIMD3<Float>
  /// What reaches a surface that the sun does not.
  public var ambient: SIMD3<Float>
  public var sun: SIMD3<Float>

  /// For each height of the sun, from night to midday. Snow in full light stays a little under white, so
  /// that its shape is seen and a glitter can be brighter. At night the light is the moon on the snow.
  private static let steps: [(altitude: Double, light: Light)] = [
    (-14, Light([0.007, 0.014, 0.045], [0.04, 0.065, 0.14], [0.13, 0.175, 0.29], .zero)),
    (-9, Light([0.012, 0.03, 0.11], [0.11, 0.12, 0.25], [0.15, 0.18, 0.31], .zero)),
    (-5, Light([0.03, 0.06, 0.18], [0.33, 0.19, 0.26], [0.2, 0.2, 0.32], .zero)),
    (-0.5, Light([0.09, 0.14, 0.34], [0.78, 0.38, 0.26], [0.29, 0.26, 0.34], .zero)),
    (3, Light([0.16, 0.26, 0.52], [0.95, 0.55, 0.3], [0.32, 0.3, 0.38], [0.8, 0.43, 0.21])),
    (14, Light([0.18, 0.38, 0.75], [0.78, 0.81, 0.87], [0.32, 0.35, 0.43], [0.75, 0.62, 0.46])),
    (45, Light([0.12, 0.34, 0.8], [0.64, 0.8, 0.95], [0.28, 0.33, 0.42], [0.68, 0.62, 0.53])),
  ]

  public init(altitude: Double) {
    let steps = Self.steps
    guard let next = steps.firstIndex(where: { $0.altitude > altitude }) else {
      self = steps[steps.count - 1].light
      return
    }
    guard next > 0 else {
      self = steps[0].light
      return
    }
    let (from, to) = (steps[next - 1], steps[next])
    let share = Float((altitude - from.altitude) / (to.altitude - from.altitude))
    self.init(
      from.light.zenith + (to.light.zenith - from.light.zenith) * share,
      from.light.horizon + (to.light.horizon - from.light.horizon) * share,
      from.light.ambient + (to.light.ambient - from.light.ambient) * share,
      from.light.sun + (to.light.sun - from.light.sun) * share)
  }

  private init(
    _ zenith: SIMD3<Float>, _ horizon: SIMD3<Float>, _ ambient: SIMD3<Float>, _ sun: SIMD3<Float>
  ) {
    self.zenith = zenith
    self.horizon = horizon
    self.ambient = ambient
    self.sun = sun
  }

  /// Whether text on the sky has to be light. The text is about where the sky meets the mountain.
  public var isDark: Bool {
    (horizon * [0.2126, 0.7152, 0.0722]).sum() < 0.2
  }
}
