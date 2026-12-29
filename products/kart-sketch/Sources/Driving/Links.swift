/// What changes have to do with each other, for `insight`, which shows what works together. The
/// rules themselves are in `Game`.
private enum Topic {
  case boost, airJump, wind, lightness, rain, nuts, nearStorm
}

extension Change {
  /// What it makes more of.
  private var gives: Set<Topic> {
    switch self {
    case .piston, .spoiler, .echo, .rocket, .nitro: [.boost]
    case .airjump: [.airJump]
    case .paper: [.wind, .lightness]
    case .monsoon: [.rain, .nuts]
    case .toll, .streak: [.nuts]
    case .shield, .catapult: [.nearStorm]
    default: []
    }
  }

  /// What it gets better from.
  private var uses: Set<Topic> {
    switch self {
    case .dynamo, .toll, .echo, .streak, .scrap: [.boost]
    case .rocket, .tripod: [.airJump]
    case .sail: [.wind]
    case .wings: [.lightness]
    case .splash, .nomad: [.rain]
    case .hoarder: [.nuts]
    case .surfer: [.nearStorm]
    default: []
    }
  }

  /// Whether one of them makes the other better.
  public func isLinked(to other: Change) -> Bool {
    guard self != other else { return false }
    func isRaised(_ change: Change, by twin: Change) -> Bool {
      twin == .twin && change.kind == .modifier && change.rarity < .legendary
    }
    return !gives.isDisjoint(with: other.uses) || !uses.isDisjoint(with: other.gives)
      || isRaised(self, by: other) || isRaised(other, by: self)
  }

  /// Whether it is worth more than usual on such a track.
  public func fits(_ trait: Trait?, in weather: Weather) -> Bool {
    switch self {
    case .splash: weather == .rain
    case .lamps: weather == .dust
    case .sail: weather == .windy
    case .nomad, .calm: weather != .clear
    case .spoiler: trait == .bends
    case .springs, .airjump: trait == .steps
    case .escape, .anchor, .shield, .surfer: trait == .rush
    default: false
    }
  }
}
