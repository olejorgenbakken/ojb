/// What a way down can give or take. A modifier lasts for the rest of the run, and a consumable for the
/// rest of the track it was taken on. Both are drawn from the same rarities.
public enum Change: String, CaseIterable, Codable, Sendable {
  // Modifiers.
  /// A little more top speed.
  case turbo
  /// Turns better.
  case steering
  /// Jumps higher.
  case springs
  /// The wind pushes twice as hard, and the speed comes back twice as fast.
  case paper
  /// More jumps in the air, one for each level. A stronger one with a wheel lost.
  case airjump
  /// Glides on the way down while jump is held. Slower without the weight.
  case wings
  /// Turns worse and jumps higher.
  case tripod
  /// The inside of a bend gives more, and it lasts longer.
  case spoiler
  /// Once on each track for each level, the storm throws the car ahead and takes nothing.
  case catapult
  /// No sliding in rain, and from the second level faster in it.
  case splash
  /// Shows more of the road in dust.
  case lamps
  /// Turns the wind from the side into speed.
  case sail
  /// More speed in all weather except clear.
  case nomad

  // Consumables.
  /// Weaker weather and wind, and none at the highest level.
  case calm
  /// The storm falls back at once.
  case escape
  /// The next times the storm is there, it takes this and not a part.
  case shield
  /// More parts for the storm to take, one for each level.
  case parts
  /// Back with some of the speed after a fall, and all of it at the highest level.
  case crane
  /// The storm is slower, and stands still at the highest level.
  case anchor

  public enum Kind: Sendable {
    case modifier, consumable
  }

  /// From what is seen all the time to what a run is remembered for.
  public enum Rarity: Int, CaseIterable, Comparable, Sendable {
    case common = 1, uncommon, rare, legendary

    public static func < (one: Self, two: Self) -> Bool { one.rawValue < two.rawValue }

    /// How many of 1000 offers.
    var share: Int {
      switch self {
      case .common: 700
      case .uncommon: 240
      case .rare: 55
      case .legendary: 5
      }
    }
  }

  public var kind: Kind {
    switch self {
    case .turbo, .steering, .springs, .paper, .airjump, .wings, .tripod, .spoiler, .catapult,
      .splash, .lamps, .sail, .nomad: .modifier
    case .calm, .escape, .shield, .parts, .crane, .anchor: .consumable
    }
  }

  public var rarity: Rarity {
    switch self {
    case .turbo, .steering, .springs, .paper, .calm, .escape, .splash, .lamps: .common
    case .airjump, .wings, .tripod, .shield, .parts, .sail: .uncommon
    case .spoiler, .crane, .nomad: .rare
    case .catapult, .anchor: .legendary
    }
  }

  /// Taking the same one again raises it by one, up to here. A consumable keeps its level through the run.
  public static let highestLevel = 3

  public var title: String { rawValue.uppercased() }

  public var isLoss: Bool { self == .tripod || self == .paper }

  /// Draws a rarity first and then one of it. When that rarity has nothing left, one from the nearest
  /// more common one, and only then from a rarer. With `luck`, what would be common is uncommon.
  static func draw(
    from pool: [Change], luck: Bool = false, using random: inout SeededRandom
  ) -> Change? {
    var left = Int.random(in: 0..<1000, using: &random)
    var wanted = Rarity.common
    for rarity in Rarity.allCases {
      wanted = rarity
      if left < rarity.share { break }
      left -= rarity.share
    }
    if luck { wanted = max(wanted, .uncommon) }
    let order = Rarity.allCases.filter { $0 <= wanted }.reversed() + Rarity.allCases.filter { $0 > wanted }
    for rarity in order {
      if let change = pool.filter({ $0.rarity == rarity }).randomElement(using: &random) { return change }
    }
    return nil
  }
}
