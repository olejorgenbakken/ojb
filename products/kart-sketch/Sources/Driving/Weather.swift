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

  /// Never more than two kinds at once.
  public static let allCases: [Weather] = [
    .clear, .rain, .dust, .windy, [.rain, .dust], [.rain, .windy], [.dust, .windy],
  ]

  /// The word on a sign. Where the weather is a phenomenon, that is its name.
  public func title(in biome: Biome) -> String {
    if let phenomenon = Phenomenon(self, in: biome) { return phenomenon.title }
    return contains(.rain) ? "RAIN" : contains(.dust) ? "DUST" : contains(.windy) ? "WINDY" : "CLEAR"
  }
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

  public var title: String { rawValue.uppercased() }

  /// How much of the wind there is.
  var wind: Double {
    switch self {
    case .canyon, .desert: 1
    case .forest: 0.5
    case .peaks: 1.5
    }
  }

  /// What the weather can be, each as many times as it has tickets. There is no dust among trees or in snow.
  var weathers: [Weather] {
    switch self {
    case .canyon:
      [.clear, .clear, .clear, .rain, .dust, .windy, [.rain, .dust], [.rain, .windy], [.dust, .windy]]
    case .desert:
      [.clear, .clear, .clear, .dust, .dust, .windy, [.dust, .windy], [.rain, .dust], [.rain, .windy]]
    case .forest: [.clear, .clear, .rain, .rain, .windy, [.rain, .windy]]
    case .peaks: [.clear, .clear, .rain, .rain, .windy, [.rain, .windy]]
    }
  }
}

/// What some weather is called in some places. Driving through one for the first time is an achievement.
public enum Phenomenon: String, CaseIterable, Codable, Sendable {
  case mirage, dustdevil, mudrain, thunder, rainbow, snow, blizzard

  public init?(_ weather: Weather, in biome: Biome) {
    switch (weather, biome) {
    case (.clear, .desert): self = .mirage
    case (.rain, .forest): self = .rainbow
    case (.rain, .peaks): self = .snow
    case ([.rain, .windy], .peaks): self = .blizzard
    case ([.rain, .windy], _): self = .thunder
    case ([.rain, .dust], _): self = .mudrain
    case ([.dust, .windy], _): self = .dustdevil
    default: return nil
    }
  }

  public var title: String { rawValue.uppercased() }
}
