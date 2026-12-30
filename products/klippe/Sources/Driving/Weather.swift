/// What comes down or blows. Several kinds can be there at the same time. It is steady, and changes only
/// between tracks or with a way whose sign says so.
public struct Weather: OptionSet, Hashable, Codable, Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }

  /// The road is slippery.
  public static let rain = Weather(rawValue: 1)
  /// Only the nearest road is seen.
  public static let dust = Weather(rawValue: 2)
  /// The wind is much stronger.
  public static let windy = Weather(rawValue: 4)
  public static let clear: Weather = []

  /// One by one, as on a sign.
  public static let kinds: [Weather] = [.rain, .dust, .windy]
  /// Never more than two kinds at once.
  public static let allCases: [Weather] = [
    .clear, .rain, .dust, .windy, [.rain, .dust], [.rain, .windy], [.dust, .windy],
  ]

  /// Each kind it has, or clear, as they are on signs.
  public var parts: [Weather] { isEmpty ? [.clear] : Self.kinds.filter(contains) }

  var isPair: Bool { rawValue.nonzeroBitCount > 1 }

  /// What it is after a sign for `other`, which comes on top of what is there. Clear takes it all away.
  func adding(_ other: Weather) -> Weather { other.isEmpty ? .clear : union(other) }

  /// The word on a sign, and both words when there are two kinds. Rain is snow in the peaks.
  public func title(in biome: Biome) -> String {
    let words = (contains(.rain) ? [biome == .peaks ? "SNOW" : "RAIN"] : []) + (contains(.dust) ? ["DUST"] : [])
      + (contains(.windy) ? ["WINDY"] : [])
    return words.isEmpty ? "CLEAR" : words.joined(separator: " AND ")
  }
}

/// The time of the day. It is the real one when the track begins, and a way can lead into another.
public enum Daytime: String, CaseIterable, Codable, Sendable {
  case night, morning, midday, evening

  /// From where the sun is, in degrees: how high up, and clockwise from north. So it is never morning in the dark.
  public init(altitude: Double, azimuth: Double) {
    self = altitude < -4 ? .night : azimuth < 135 ? .morning : azimuth < 225 ? .midday : .evening
  }

  public var title: String { rawValue.uppercased() }
}

/// Where a track goes. It lasts all the way, and has a rule of its own that no change can take away.
public enum Biome: String, CaseIterable, Codable, Sendable {
  case canyon
  /// Hot air lifts the car, so jumps are longer.
  case desert
  /// The trees take half of the wind.
  case forest
  /// Nothing stands in the way of the wind.
  case peaks
  /// A very fast car bounces once on the water before it falls.
  case sea
  /// Rain never makes the road slippery.
  case roofs

  public var title: String { rawValue.uppercased() }

  /// How much of the wind there is.
  var wind: Double {
    switch self {
    case .canyon, .desert, .sea, .roofs: 1
    case .forest: 0.5
    case .peaks: 1.5
    }
  }

  /// What can come. There is no dust among trees, in snow, at sea or in a town.
  public var kinds: [Weather] {
    switch self {
    case .canyon, .desert: [.rain, .dust, .windy]
    case .forest, .peaks, .sea, .roofs: [.rain, .windy]
    }
  }

  /// What a track begins with, each as many times as it has tickets, and what a way can bring. Two kinds only come
  /// together on the way. The wind belongs to the canyon, the peaks and the sea, dust to the desert, and rain to the
  /// forest and the roofs.
  var weathers: [Weather] {
    switch self {
    case .canyon: [.clear, .clear, .clear, .windy, .windy, .dust, .rain]
    case .desert: [.clear, .clear, .clear, .dust, .dust, .dust, .windy, .rain]
    case .forest: [.clear, .clear, .clear, .rain, .rain, .rain, .windy]
    case .peaks: [.clear, .clear, .rain, .rain, .windy, .windy]
    case .sea: [.clear, .clear, .clear, .windy, .windy, .rain]
    case .roofs: [.clear, .clear, .rain, .rain, .rain, .windy]
    }
  }
}

/// What arises by itself when the place, the weather and the time of the day come together. No sign leads to
/// one. Driving through one for the first time is an achievement.
public enum Phenomenon: String, CaseIterable, Codable, Sendable {
  case mirage, dustdevil, duststorm, mudrain, thunder, rainbow, blizzard, fogsea, ice, seaglow, streetfog, aurora

  /// Thunder, and those that do not need two kinds of weather, are only there on a track that is lucky.
  public init?(_ weather: Weather, in biome: Biome, at daytime: Daytime, isLucky: Bool) {
    switch (weather, biome, daytime) {
    case ([.rain, .windy], .peaks, _): self = .blizzard
    case ([.rain, .dust], _, _): self = .mudrain
    case ([.dust, .windy], _, _): self = .duststorm
    case _ where !isLucky: return nil
    case ([.rain, .windy], _, _): self = .thunder
    case (.rain, .forest, .morning), (.rain, .forest, .evening): self = .rainbow
    case (.clear, .desert, .midday): self = .mirage
    case (.clear, .canyon, .midday): self = .dustdevil
    case (.clear, .peaks, .evening), (.clear, .peaks, .morning): self = .fogsea
    case (.clear, .peaks, .night): self = .aurora
    case (.clear, .sea, .night): self = .seaglow
    case (.clear, .roofs, .morning): self = .streetfog
    case (.clear, .canyon, .morning), (.clear, .forest, .morning): self = .ice
    default: return nil
    }
  }

  public var title: String { rawValue.uppercased() }
}

/// What is kept from run to run, the first time it happens.
public enum Achievement: Hashable, Sendable, CaseIterable {
  case seen(Phenomenon)
  /// The car was so fast that it skipped over the platforms, as a flat stone does on water.
  case skipstone

  public static var allCases: [Achievement] { Phenomenon.allCases.map { .seen($0) } + [.skipstone] }
  public init?(name: String) {
    guard let one = Self.allCases.first(where: { $0.name == name }) else { return nil }
    self = one
  }

  /// As it is saved.
  public var name: String { if case .seen(let phenomenon) = self { phenomenon.rawValue } else { "skipstone" } }
  public var title: String { name.uppercased() }
}

extension Game {
  public var achievements: Set<Achievement> {
    Set(phenomena.map { .seen($0) }).union(tally.skips > 0 ? [.skipstone] : [])
  }
}
