/// What sets one track apart from the others that can be chosen.
public enum Trait: String, CaseIterable, Codable, Sendable {
  case easy
  case bends
  case steps
  /// One choice more, and one fewer.
  case long
  case short
  /// The storm is faster.
  case rush
  /// Both ways of a choice give or take something.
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

  var choices: Int {
    switch self {
    case .long: 4
    case .short: 2
    case .easy, .bends, .steps, .rush, .loaded, .lucky: 3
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
