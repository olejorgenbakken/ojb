/// What sets one track apart from the others that can be chosen.
public enum Trait: String, CaseIterable, Codable, Sendable {
  case easy
  case bends
  case bumps
  /// More choices than most, and fewer.
  case long
  case short
  /// Both ways of a choice give something.
  case loaded
  /// Each choice can raise an upgrade.
  case lucky

  public var title: String { rawValue.uppercased() }

  /// How the road is when no way says anything else.
  public var roadType: RoadType {
    switch self {
    case .easy: .easy
    case .bends: .bends
    case .bumps: .bumps
    case .long, .short, .loaded, .lucky: .road
    }
  }

  /// How many choices there can be. Nothing tells the player how many, so the finish is a surprise.
  static func choices(_ trait: Trait?) -> [Int] {
    switch trait {
    case .long: [4, 5, 5, 6]
    case .short: [1, 1, 2]
    case nil, .easy, .bends, .bumps, .loaded, .lucky: [1, 2, 2, 3, 3, 3, 4, 4, 5]
    }
  }

  /// How many tickets it has when tracks are drawn. The best two are seldom there.
  var tickets: Int { self == .loaded || self == .lucky ? 1 : 3 }
}

/// What the player can take along on a track to make it harder, for better offers in the next workshop.
public enum Burden: String, CaseIterable, Codable, Sendable {
  /// Turns slower.
  case trailer
  /// Two parts are lost in a fall.
  case fragile
  /// The wind pushes harder, which a sail likes.
  case crosswind

  public var title: String { rawValue.uppercased() }
}

/// A track to choose, before it is made.
public struct Plan: Codable, Equatable, Sendable {
  public let seed: UInt64
  public let trait: Trait?
  public let biome: Biome
  public internal(set) var weather: Weather
  /// Some tracks have one, and it comes with the track.
  public internal(set) var burden: Burden?
  /// What the player has put up at it. A saved run can be from before there were any.
  public internal(set) var putUp: [Item]?
  public var notices: Set<Item> { Set(putUp ?? []) }

  static let nightPay = 3

  /// Nuts for finishing it. What is harder gives more.
  func pay(in weather: Weather) -> Int {
    let road =
      switch trait {
      case nil: 5
      case .easy, .short, .loaded, .lucky: 3
      case .bends: 5
      case .bumps: 6
      case .long: 7
      }
    // Wind counts twice, since it is behind about twice as many falls. Rain and dust are behind few.
    return road + [Weather.rain, .dust, .windy, .windy].count(where: weather.contains) + (notices.contains(.nightfall) ? Self.nightPay : 0)
  }
}
