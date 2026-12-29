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
  /// The most degrees above the horizon it gets that day.
  public var highest: Double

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
    highest = 90 - abs(latitude - declination) / radians
    let east = -cos(declination) * sin(hour)
    let north = sin(declination) * cos(latitude) - cos(declination) * cos(hour) * sin(latitude)
    azimuth = (atan2(east, north) / radians + 360).truncatingRemainder(dividingBy: 360)
  }
}
