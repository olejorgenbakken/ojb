import Foundation
import Testing

@testable import Sky

private let oslo = Place(latitude: 59.92, longitude: 10.75)

private func sun(_ time: String, _ place: Place = oslo) throws -> Sun {
  Sun(at: try Date(time, strategy: .iso8601), from: place)
}

@Test func highestAtNoonInSummer() throws {
  let sun = try sun("2026-06-21T11:19:00Z")
  #expect(abs(sun.altitude - 53.5) < 0.3)
  #expect(abs(sun.azimuth - 180) < 2)
}

@Test func lowAtNoonInWinter() throws {
  let sun = try sun("2026-12-21T11:15:00Z")
  #expect(abs(sun.altitude - 6.6) < 0.3)
}

@Test func morningIsEastAndEveningIsWest() throws {
  #expect(abs(try sun("2026-03-20T05:30:00Z").azimuth - 90) < 6)
  #expect(abs(try sun("2026-03-20T17:20:00Z").azimuth - 270) < 6)
}

@Test func belowTheHorizonAtNight() throws {
  #expect(try sun("2026-12-28T23:25:00Z").altitude < -40)
}

@Test func northAtNoonInTheSouth() throws {
  let sydney = Place(latitude: -33.87, longitude: 151.21)
  let sun = try sun("2026-06-21T01:57:00Z", sydney)
  #expect(min(sun.azimuth, 360 - sun.azimuth) < 2)
}

@Test func placeOfTheTimeZone() {
  let table = """
    # comment
    NO\t+5955+01045\tEurope/Oslo
    US\t+394606-0860929\tAmerica/Indiana/Indianapolis\tEastern - IN
    AU\t-3352+15113\tAustralia/Sydney
    """
  #expect(Place(timeZone: "Europe/Oslo", table: table) == Place(latitude: 59 + 55.0 / 60, longitude: 10.75))
  let sydney = Place(timeZone: "Australia/Sydney", table: table)
  #expect(abs((sydney?.latitude ?? 0) + 33.867) < 0.01)
  let indianapolis = Place(timeZone: "America/Indiana/Indianapolis", table: table)
  #expect(abs((indianapolis?.longitude ?? 0) + 86.158) < 0.01)
  #expect(Place(timeZone: "GMT", table: table) == nil)
}

@Test func lightFollowsTheSun() {
  let noon = Light(altitude: 50)
  let night = Light(altitude: -40)
  #expect(noon.sun.x > 0.5)
  #expect(night.sun == .zero)
  #expect(night.ambient.x > 0.05)
  #expect(night.isDark)
  #expect(!noon.isDark)
}

@Test func lightNeverChangesSuddenly() {
  for tenth in -300..<600 {
    let (one, two) = (Light(altitude: Double(tenth) / 10), Light(altitude: Double(tenth + 1) / 10))
    for change in [
      two.zenith - one.zenith, two.horizon - one.horizon, two.ambient - one.ambient, two.sun - one.sun,
    ] {
      #expect(max(abs(change.x), abs(change.y), abs(change.z)) < 0.03)
    }
  }
}

/// White snow in the sun may not be so bright that its shape is lost, and its other side has to differ.
@Test(arguments: [10.0, 20, 45, 60])
func snowKeepsItsShape(altitude: Double) {
  let light = Light(altitude: altitude)
  let lit = 0.9 * (light.ambient + light.sun)
  #expect(lit.max() < 1)
  #expect(lit.sum() / (0.9 * light.ambient.sum()) > 1.6)
}
