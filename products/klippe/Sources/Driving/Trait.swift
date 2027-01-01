/// What sets one track apart from the others that can be chosen.
public enum Trait: String, Named, CaseIterable, Codable, Sendable {
  case easy
  case bends
  case bumps
  /// More choices than most, and fewer.
  case long
  case short

  /// How the road is when no way says anything else.
  public var roadType: RoadType {
    switch self {
    case .easy: .easy
    case .bends: .bends
    case .bumps: .bumps
    case .long, .short: .road
    }
  }

  /// How many choices there can be. Nothing tells the player how many, so the finish is a surprise.
  static func choices(_ trait: Trait?) -> [Int] {
    switch trait {
    case .long: [4, 4, 5, 5]
    case .short: [1, 1, 2]
    case nil, .easy, .bends, .bumps: [1, 2, 2, 2, 3, 3, 3, 4, 5]
    }
  }

}

/// A track to choose, before it is made.
public struct Plan: Codable, Equatable, Sendable {
  public let seed: UInt64
  public let trait: Trait?
  public let biome: Biome
  public internal(set) var weather: Weather

  /// Nuts for finishing it. What is harder gives more.
  var pay: Int {
    let road =
      switch trait {
      case nil: 5
      case .easy, .short: 3
      case .bends: 5
      case .bumps: 6
      case .long: 7
      }
    // Wind counts twice, since it is behind about twice as many falls. Rain and dust are behind few.
    return road + [Weather.rain, .dust, .windy, .windy].count(where: weather.contains)
  }
}

extension Plan {
  /// One that was saved with a trait that is gone is as a track without any.
  public init(from decoder: any Decoder) throws {
    let saved = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      seed: try saved.decode(UInt64.self, forKey: .seed), trait: try saved.decodeIfPresent(String.self, forKey: .trait).flatMap(Trait.init),
      biome: try saved.decode(Biome.self, forKey: .biome), weather: try saved.decode(Weather.self, forKey: .weather))
  }
}
