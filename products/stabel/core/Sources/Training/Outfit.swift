import Foundation

nonisolated enum Season: Sendable {
  case winter, spring, summer, autumn

  /// Without a latitude the time zone tells which half of the earth it is, where the clock changes.
  init(at date: Date, latitude: Double?, zone: TimeZone = .current) {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    let parts = calendar.dateComponents([.year, .month], from: date)
    let january = calendar.date(from: DateComponents(year: parts.year, month: 1, day: 15))!
    let isSouth = latitude.map { $0 < 0 } ?? zone.isDaylightSavingTime(for: january)
    if let latitude, abs(latitude) < 23.5 {
      self = .summer
      return
    }
    let all: [Season] = [.winter, .spring, .summer, .autumn]
    self = all[(parts.month! / 3 + (isSouth ? 2 : 0)) % 4]
  }
}

/// The weather as it is felt.
nonisolated struct Climate: Equatable, Sendable {
  /// Degrees Celsius.
  var felt: Double
  var rains = false
}

/// What to dress for.
nonisolated enum Outfit: String, CaseIterable, Sendable {
  case bed, morning, office, gym, pool, rain, cold, mild, hot

  /// Without the weather it is the season that counts.
  init(
    hour: Int, isAtOffice: Bool = false, near kind: Spot.Kind? = nil, _ climate: Climate?,
    _ season: Season
  ) {
    let felt =
      climate?.felt
      ?? {
        switch season {
        case .winter: 0
        case .spring, .autumn: 15
        case .summer: 25
        }
      }()
    self =
      if hour >= 22 || hour < 7 { .bed } else if isAtOffice { .office } else if kind == .gym {
        .gym
      } else if hour < 9 { .morning } else if climate?.rains == true { .rain } else if felt < 10 {
        .cold
      } else if felt <= 20 { .mild } else { kind == .hotel ? .pool : .hot }
  }
}
