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

private func light(_ altitude: Double, azimuth: Double = 150, _ region: Region = .pillows) throws -> Light {
  var sun = try sun("2026-06-21T11:19:00Z")
  (sun.altitude, sun.azimuth) = (altitude, azimuth)
  return Light(sun, in: Region.shares(at: [0, 500, 1000][region.rawValue], of: 1000))
}

@Test func lightFollowsTheSun() throws {
  let (noon, night) = (try light(50), try light(-40))
  #expect(night.isDark && night.dark == 1)
  #expect(!noon.isDark && noon.dark == 0)
  // Morning and evening have the sun as high up, and other colours.
  #expect(try light(2, azimuth: 90).horizon != light(2, azimuth: 270).horizon)
}

/// Also in winter, when the sun is never high.
@Test func everyDayHasAMidday() throws {
  let (winter, summer) = (try sun("2026-12-21T11:15:00Z"), try sun("2026-06-21T11:19:00Z"))
  #expect(abs(winter.highest - winter.altitude) < 0.1)
  #expect(Light(winter) == Light(summer))
}

@Test(arguments: [90.0, 270]) func lightNeverChangesSuddenly(azimuth: Double) throws {
  for tenth in -300..<600 {
    let one = try light(Double(tenth) / 10, azimuth: azimuth)
    let two = try light(Double(tenth + 1) / 10, azimuth: azimuth)
    for change in [
      two.zenith - one.zenith, two.horizon - one.horizon, two.ambient - one.ambient, two.sun - one.sun,
      two.haze - one.haze, SIMD3(two.direct - one.direct, 0, 0),
    ] {
      #expect(max(abs(change.x), abs(change.y), abs(change.z)) < 0.06)
    }
  }
}

/// White snow in the light may not be so bright that its shape is lost, and its other side has to differ.
@Test(arguments: Region.allCases, [-20.0, 2, 45])
func snowKeepsItsShape(region: Region, altitude: Double) throws {
  let light = try light(altitude, region)
  let lit = 0.92 * (light.ambient + light.sun)
  #expect(lit.max() < 1.001)
  #expect(lit.sum() / (0.92 * light.ambient.sum()) > (altitude < 2 ? 1.3 : 1.45))
}

@Test func regionsGoOverInEachOther() {
  for z in stride(from: -100.0, to: 1100, by: 1) {
    let shares = Region.shares(at: z, of: 1000)
    #expect(abs(shares.sum() - 1) < 1e-5 && shares.min() >= 0)
  }
  #expect(Region.shares(at: 0, of: 1000) == [1, 0, 0])
  #expect(Region.shares(at: 500, of: 1000) == [0, 1, 0])
  #expect(Region.shares(at: 1000, of: 1000) == [0, 0, 1])
}
