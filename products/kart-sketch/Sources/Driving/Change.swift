/// What a way down can give or take. A modifier lasts for the rest of the run, and a consumable for the
/// rest of the track it was taken on. Both are drawn from the same rarities.
public enum Change: String, CaseIterable, Sendable {
  // Modifiers.
  /// A little more top speed.
  case engine
  /// Turns better.
  case tyres
  /// Jumps higher.
  case springs
  /// The wind pushes twice as hard, and the speed comes back twice as fast.
  case noBallast
  /// One more jump in the air. A stronger one with a wheel lost.
  case feather
  /// Glides on the way down while jump is held. Slower without the weight.
  case sail
  /// Turns worse and jumps higher.
  case noSki
  /// The inside of a bend gives more, and it lasts longer.
  case spoiler
  /// Once on each track the storm throws the car ahead and takes nothing.
  case stormRider

  // Consumables.
  /// No wind.
  case calm
  /// The storm falls back at once.
  case headStart
  /// The next time the storm is there, it takes this and not a part.
  case shield
  /// One more part for the storm to take.
  case sparePart
  /// Back at full speed after a fall.
  case softFall
  /// The storm stands still.
  case stillStorm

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
    case .engine, .tyres, .springs, .noBallast, .feather, .sail, .noSki, .spoiler, .stormRider: .modifier
    case .calm, .headStart, .shield, .sparePart, .softFall, .stillStorm: .consumable
    }
  }

  public var rarity: Rarity {
    switch self {
    case .engine, .tyres, .springs, .noBallast, .calm, .headStart: .common
    case .feather, .sail, .noSki, .shield, .sparePart: .uncommon
    case .spoiler, .softFall: .rare
    case .stormRider, .stillStorm: .legendary
    }
  }

  public var isLoss: Bool { self == .noSki || self == .noBallast }

  /// Draws a rarity first and then one of it. When that rarity has nothing left, one from the nearest
  /// more common one, and only then from a rarer.
  static func draw(from pool: [Change], using random: inout SeededRandom) -> Change? {
    var left = Int.random(in: 0..<1000, using: &random)
    var wanted = Rarity.common
    for rarity in Rarity.allCases {
      wanted = rarity
      if left < rarity.share { break }
      left -= rarity.share
    }
    let order = Rarity.allCases.filter { $0 <= wanted }.reversed() + Rarity.allCases.filter { $0 > wanted }
    for rarity in order {
      if let change = pool.filter({ $0.rarity == rarity }).randomElement(using: &random) { return change }
    }
    return nil
  }
}
