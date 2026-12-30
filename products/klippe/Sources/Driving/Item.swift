/// A notice is given on the way and kept until it is used at one of the tracks to choose from, and changes what that track
/// is. A tool is bought in the workshop and used at once, and is never kept.
public enum Item: String, CaseIterable, Codable, Sendable {
  /// Each choice has a hazard, and they pay twice as much.
  case roadwork
  /// Each nut on the way counts twice.
  case quarry
  /// Each multiplier on the way counts twice.
  case viewpoint
  /// One of the offers after the track is rare, or better.
  case market
  /// Another track, in another place.
  case detour
  /// There is surely an escape.
  case shortcut
  /// Other weather, of what there can be.
  case forecast
  /// Night, which pays more.
  case nightfall

  /// One upgrade is lost, and another rises two levels.
  case weld
  /// An upgrade for one that is more seldom, at the same level.
  case swap
  /// The same upgrade once more, which is one level.
  case copy

  public enum Kind: Sendable { case notice, tool }

  public var kind: Kind {
    switch self {
    case .roadwork, .quarry, .viewpoint, .market, .detour, .shortcut, .forecast, .nightfall: .notice
    case .weld, .swap, .copy: .tool
    }
  }

  static let notices = allCases.filter { $0.kind == .notice }
  static let tools = allCases.filter { $0.kind == .tool }

  /// It shows something new, so it is used at once and cannot be taken back.
  public var isUsedAtOnce: Bool { self == .detour || self == .forecast }

  public var title: String { rawValue.uppercased() }
}
