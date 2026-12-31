/// What is screwed on the car, each a thing that belongs to one. They are sold in the workshop and last for the rest of the run. None
/// has a drawback: those belong to the cars.
public enum Upgrade: String, Named, CaseIterable, Codable, Sendable {
  // Speed.
  /// Each rev gives more of it.
  case turbo
  /// Gains it faster.
  case nitro
  /// Loses less of it uphill.
  case gearbox
  /// Each spark plug gives more revs.
  case tuneUp
  /// A bad landing costs less of them.
  case hydraulics
  /// The revs can go higher.
  case noLimit

  // Air.
  /// Jumps higher.
  case jets
  /// The first hold in a jump glides.
  case wings
  /// A hold brings the car down fast. With wings on it is the hold after they were used.
  case airBrake

  // Safety.
  /// Turns better in rain, snow and dust.
  case chains
  /// Shows more of the road in dust and fog, and what is hard to see.
  case headlights
  /// The wind pushes less.
  case spoiler
  /// Always three tracks to choose from, and from the second level more nuts for them.
  case gps
  /// One fall in a run costs nothing.
  case spareWheel

  // Nuts.
  /// Nuts and spark plugs come to the car from further away.
  case magnet
  /// A nut for each stretch that is driven.
  case taximeter
  /// The places that are not common come more often.
  case satnav

  /// What it is for, which its sign tells by its shape.
  public enum Kind: String, Named, CaseIterable, Sendable { case speed, air, safety, nuts }

  public var kind: Kind {
    switch self {
    case .turbo, .nitro, .gearbox, .tuneUp, .hydraulics, .noLimit: .speed
    case .jets, .wings, .airBrake: .air
    case .chains, .headlights, .spoiler, .gps, .spareWheel: .safety
    case .magnet, .taximeter, .satnav: .nuts
    }
  }

  public var rarity: Rarity {
    switch self {
    case .turbo, .tuneUp, .jets, .chains, .headlights, .magnet: .common
    case .nitro, .hydraulics, .wings, .airBrake, .spoiler, .gps, .taximeter: .uncommon
    case .gearbox, .noLimit, .satnav: .rare
    case .spareWheel: .legendary
    }
  }

  public var title: String {
    switch self {
    case .tuneUp: "Tune-up"
    case .noLimit: "No limit"
    case .airBrake: "Air brake"
    case .gps: "GPS"
    case .spareWheel: "Spare wheel"
    default: rawValue.asName
    }
  }

  /// Taking the same one again raises it by one, up to here. There is nothing more to get of one that works once.
  public static let highestLevel = 3
  public var highestLevel: Int { self == .spareWheel ? 1 : Self.highestLevel }

  /// In nuts, for each level.
  public var price: Int { rarity.price }

  /// Draws a rarity first and then one of it. When that rarity has nothing left, one from the nearest
  /// more common one, and only then from a rarer. With `luck`, what would be common is uncommon.
  static func draw(from pool: [Upgrade], better: Int = 1, luck: Bool = false, using random: inout SeededRandom) -> Upgrade? {
    var left = Int.random(in: 0..<1000, using: &random)
    var wanted = Rarity.common
    // All that is not common comes so many times as often, and there is still something common to find.
    let times = min(3, better)
    for rarity in Rarity.allCases {
      wanted = rarity
      let share = rarity == .common ? 1000 - times * (1000 - rarity.share) : times * rarity.share
      if left < share { break }
      left -= share
    }
    if luck { wanted = max(wanted, .uncommon) }
    let order = Rarity.allCases.filter { $0 <= wanted }.reversed() + Rarity.allCases.filter { $0 > wanted }
    for rarity in order {
      if let upgrade = pool.filter({ $0.rarity == rarity }).randomElement(using: &random) { return upgrade }
    }
    return nil
  }
}

/// From what is seen all the time to what a run is remembered for.
public enum Rarity: Int, CaseIterable, Comparable, Sendable {
  case common = 1, uncommon, rare, legendary

  public static func < (one: Self, two: Self) -> Bool { one.rawValue < two.rawValue }

  public var title: String {
    switch self {
    case .common: "Common"
    case .uncommon: "Uncommon"
    case .rare: "Rare"
    case .legendary: "Legendary"
    }
  }

  /// How many of 1000 offers.
  var share: Int {
    switch self {
    case .common: 700
    case .uncommon: 240
    case .rare: 55
    case .legendary: 5
    }
  }

  /// What an upgrade that is so rare costs.
  var price: Int {
    switch self {
    case .common: 8
    case .uncommon: 14
    case .rare: 22
    case .legendary: 32
    }
  }
}
