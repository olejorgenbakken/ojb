/// What sets one track apart from the others that can be chosen.
public enum Trait: String, CaseIterable, Codable, Sendable {
  case easy
  case bends
  case steps
  /// More choices than most, and fewer.
  case long
  case short
  /// The storm is faster.
  case rush
  /// Both ways of a choice give something.
  case loaded
  /// Nothing common is offered.
  case lucky

  public var title: String { rawValue.uppercased() }

  /// How the road is when no way says anything else.
  public var roadType: RoadType {
    switch self {
    case .easy: .easy
    case .bends: .bends
    case .steps: .steps
    case .long, .short, .rush, .loaded, .lucky: .road
    }
  }

  /// How many choices there can be. Nothing tells the player how many, so the finish is a surprise.
  static func choices(_ trait: Trait?) -> [Int] {
    switch trait {
    case .long: [4, 5, 5, 6]
    case .short: [1, 1, 2]
    case nil, .easy, .bends, .steps, .rush, .loaded, .lucky: [1, 2, 2, 3, 3, 3, 4, 4, 5]
    }
  }

  /// How many tickets it has when tracks are drawn. The best two are seldom there.
  var tickets: Int { self == .loaded || self == .lucky ? 1 : 3 }
}

/// A track to choose, before it is made.
public struct Plan: Codable, Equatable, Sendable {
  public let seed: UInt64
  public let trait: Trait?
  public let weather: Weather

  /// Nuts for finishing it. What is harder gives more.
  func pay(in weather: Weather) -> Int {
    let road =
      switch trait {
      case nil: 5
      case .easy, .short, .loaded, .lucky: 3
      case .bends: 5
      case .steps: 6
      case .long: 7
      case .rush: 9
      }
    return road + (weather == .clear ? 0 : 1)
  }
}
