/// An upgrade for the car, which lasts for the rest of the run. They are sold in the workshop, and what is on the way
/// can only raise one that the car has.
public enum Change: String, Named, CaseIterable, Codable, Sendable {
  /// A little more top speed.
  case turbo
  /// Turns better, and the wind pushes less.
  case steering
  /// Jumps higher.
  case springs
  /// More jumps in the air, one for each level. A stronger one with a wheel lost.
  case airjump
  /// Glides on the way down while jump is held.
  case wings
  /// Turns worse and jumps higher.
  case tripod
  /// The inside of a bend gives more, and it lasts longer.
  case spoiler
  /// No sliding in rain and on ice, and more speed and nuts in all weather except clear.
  case splash
  /// Shows more of the road in dust and fog, and how many choices are left, and then how far it is to the next.
  case lamps
  /// Turns the wind from the side into speed, and a strong one pushes less.
  case sail
  /// The edge coming near is felt, in strips on the road before it.
  case rumble

  // Those that work on what others do. A boost is a short burst of speed.
  /// Landings are boosts: each fifth, each third, and then all.
  case piston
  /// Each jump in the air is a boost.
  case rocket
  /// Landings in a row without a fall raise the revs.
  case streak
  /// Each boost counts as more than one.
  case echo
  /// So many boosts past the speed of a radar give a nut.
  case radar
  /// More spark plugs lie on the way.
  case toll
  /// Nuts and spark plugs come to the car from further away.
  case magnet
  /// Always three tracks to choose from, and from the second level more nuts for them.
  case junction
  /// Rain and wind on every track, and more nuts for it.
  case monsoon

  // Those that keep the car safe. What the car does for the player earns nothing: such a jump or landing is no boost,
  // and does not count in the row.
  /// Jumps by itself when the player has not. It takes from the revs, and ends the row.
  case hopper
  /// Steers towards the next platform in the air, while the player does not steer.
  case homing
  /// One fall in a run costs nothing.
  case towing

  /// The name on its sign. What is saved keeps the first one it had.
  public var title: String {
    switch self {
    case .tripod: "Lowrider"
    case .rocket: "Jets"
    case .monsoon: "Chaser"
    case .hopper: "Autopilot"
    case .homing: "Satnav"
    default: rawValue.asName
    }
  }

  /// Where on the car there is only room for one.
  public enum Place: CaseIterable, Sendable { case wheels, roof }

  public var place: Place? {
    switch self {
    case .steering, .splash, .tripod: .wheels
    case .wings, .sail: .roof
    default: nil
    }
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

  public var rarity: Rarity {
    switch self {
    case .turbo, .steering, .springs, .splash, .lamps, .rumble, .piston, .magnet: .common
    case .airjump, .wings, .tripod, .sail, .rocket, .radar, .toll, .monsoon, .junction: .uncommon
    case .spoiler, .streak, .echo: .rare
    case .towing, .hopper, .homing: .legendary
    }
  }

  /// The level that only some have is legendary, whatever they were.
  public func rarity(at level: Int) -> Rarity { level > Self.highestLevel ? .legendary : rarity }

  /// Taking the same one again raises it by one, up to here.
  public static let highestLevel = 3
  /// There is nothing more to get of one that works once.
  public var highestLevel: Int { self == .towing ? 1 : Self.highestLevel }
  /// Some have one more level, which is seldom offered and is legendary.
  public var hasFourthLevel: Bool { [.piston, .streak, .spoiler, .toll].contains(self) }

  public var isLoss: Bool { self == .tripod }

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
