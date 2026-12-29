/// What the car can get. A modifier lasts for the rest of the run, and is only sold in the workshop. A
/// consumable lasts for one track, and is also given on the way. Both are drawn from the same rarities.
public enum Change: String, CaseIterable, Codable, Sendable {
  // Modifiers.
  /// A little more top speed.
  case turbo
  /// Turns better, and the wind pushes less.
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
  /// No sliding in rain, and from the second level faster in it.
  case splash
  /// Shows more of the road in dust.
  case lamps
  /// Turns the wind from the side into speed.
  case sail
  /// More speed in all weather except clear.
  case nomad
  /// More top speed for each place it has been to in the run.
  case camper
  /// Skips on from every platform it flies over, also when it is slow, and more of them with each level.
  case waterski

  // Modifiers that work on what others do. A boost is a short burst of speed.
  /// Landings are boosts: each fifth, each third, and then all.
  case piston
  /// Each jump in the air is a boost.
  case rocket
  /// Boosts are bigger for each part that is lost.
  case scrap
  /// Boosts are bigger for each landing in a row without a fall.
  case streak
  /// So many boosts put a part back.
  case dynamo
  /// Each boost counts as more than one.
  case echo
  /// More of what multiplies nuts lies on the way.
  case toll
  /// Nuts and what multiplies them come to the car from further away.
  case magnet
  /// Keeps some of what multiplies nuts after a fall.
  case priority
  /// Always three tracks to choose from, and from the second level more nuts for them.
  case junction
  /// More top speed for nuts that are not spent.
  case hoarder
  /// More top speed with one part left.
  case brink
  /// Raises other modifiers one level: first the common ones, and then the more seldom.
  case twin
  /// Rain on every track, and more nuts for it.
  case monsoon

  // Modifiers that change how the game is played. What the car does for the player earns nothing: such a
  // jump or landing is no boost, and does not count in the row.
  /// Jumps by itself when the player has not, for some of what multiplies the pay.
  case hopper
  /// Steers towards the next platform in the air, while the player does not steer.
  case homing
  /// Shows how many choices are left, and then how far it is to the next.
  case scout

  // Consumables.
  /// The next falls take this and not a part.
  case towing
  /// More parts to lose, one for each level.
  case garage
  /// One big boost at once.
  case highway
  /// More top speed.
  case unlimited
  /// Lands also when it just misses the side of a platform.
  case shoulder
  /// Jumps higher.
  case ramp
  /// More nuts at the finish.
  case castle
  /// Nuts at the finish, unless the car falls after it was taken.
  case circuit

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
    case .turbo, .steering, .springs, .paper, .airjump, .wings, .tripod, .spoiler,
      .splash, .lamps, .sail, .nomad, .camper, .waterski, .magnet, .priority, .junction, .piston, .rocket, .scrap, .streak, .dynamo, .echo, .toll,
      .hoarder, .brink, .twin, .monsoon, .hopper, .homing, .scout: .modifier
    case .towing, .garage, .highway, .unlimited, .shoulder, .ramp,
      .castle, .circuit: .consumable
    }
  }

  public var rarity: Rarity {
    switch self {
    case .turbo, .steering, .springs, .paper, .splash, .lamps, .piston, .magnet,
      .hoarder, .highway, .unlimited, .shoulder: .common
    case .airjump, .wings, .tripod, .garage, .sail, .rocket, .scrap, .toll, .monsoon, .camper, .junction,
      .ramp, .castle, .scout: .uncommon
    case .spoiler, .nomad, .waterski, .priority, .streak, .dynamo, .brink, .echo, .circuit: .rare
    case .towing, .twin, .hopper, .homing: .legendary
    }
  }

  /// Taking the same one again raises it by one, up to here. A consumable keeps its level through the run.
  public static let highestLevel = 3
  /// Some have one more level, which is seldom offered and is legendary.
  var hasFourthLevel: Bool { [.piston, .streak, .spoiler, .scrap, .toll].contains(self) }

  public var title: String { rawValue.uppercased() }

  /// The level it works at, which `twin` can raise.
  func level(in changes: Set<Change>, levels: [Change: Int]) -> Int {
    guard changes.contains(self) else { return 0 }
    let own = levels[self] ?? 1
    guard self != .twin, kind == .modifier, changes.contains(.twin), rarity.rawValue <= levels[.twin] ?? 1
    else { return own }
    return max(own, min(Self.highestLevel, own + 1))
  }

  public var isLoss: Bool { self == .tripod || self == .paper }

  /// Draws a rarity first and then one of it. When that rarity has nothing left, one from the nearest
  /// more common one, and only then from a rarer. With `luck`, what would be common is uncommon. `legendary`
  /// is how many in 1000 are that instead of what they would be.
  static func draw(
    from pool: [Change], better: Int = 1, luck: Bool = false, legendary: Int = 0, using random: inout SeededRandom
  ) -> Change? {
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
    if legendary > 0, Int.random(in: 0..<1000, using: &random) < legendary { wanted = .legendary }
    let order = Rarity.allCases.filter { $0 <= wanted }.reversed() + Rarity.allCases.filter { $0 > wanted }
    for rarity in order {
      if let change = pool.filter({ $0.rarity == rarity }).randomElement(using: &random) { return change }
    }
    return nil
  }
}
