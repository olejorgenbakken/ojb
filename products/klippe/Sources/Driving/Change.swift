/// An upgrade for the car, which lasts for the rest of the run. They are sold in the workshop, and what is on the way
/// can only raise one that the car has.
public enum Change: String, Named, CaseIterable, Codable, Sendable {
  /// A little more top speed.
  case turbo
  /// Turns better, and the wind pushes less. What multiplies the pay starts lower and stops early.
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
  /// The multiplier starts higher for the places it has been to in the run.
  case camper

  // Those that work on what others do. A boost is a short burst of speed.
  /// Landings are boosts: each fifth, each third, and then all.
  case piston
  /// Each jump in the air is a boost.
  case rocket
  /// The wind pushes less for each part that is lost.
  case scrap
  /// Landings in a row without a fall raise the multiplier.
  case streak
  /// So many boosts put a part back.
  case dynamo
  /// Each boost counts as more than one.
  case echo
  /// So many boosts past the speed of a radar give a nut.
  case radar
  /// More of what multiplies the pay lies on the way.
  case toll
  /// Nuts and what multiplies them come to the car from further away.
  case magnet
  /// Keeps some of what multiplies the pay after a fall.
  case priority
  /// Always three tracks to choose from, and from the second level more nuts for them.
  case junction
  /// The multiplier starts higher for nuts that are not spent.
  case hoarder
  /// The multiplier is higher for each part that is lost.
  case brink
  /// Rain and wind on every track, and more nuts for it.
  case monsoon

  // Those that keep the car safe. What the car does for the player earns nothing: such a jump or landing is no boost,
  // and does not count in the row. Most of them take from what multiplies the pay, and do nothing when there is
  // nothing left to take.
  /// Jumps by itself when the player has not, and ends the row.
  case hopper
  /// Steers towards the next platform in the air, while the player does not steer.
  case homing
  /// A fall takes the multiplier and not a part.
  case towing
  /// Puts parts back after a track: one after each second track, one after each, and then two.
  case garage

  /// The name on its sign. What is saved keeps the first one it had.
  public var title: String {
    switch self {
    case .tripod: "Lowrider"
    case .rocket: "Jets"
    case .scrap: "Weights"
    case .priority: "Airbag"
    case .brink: "Beacon"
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
    case .wings, .sail, .camper: .roof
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
    case .turbo, .steering, .springs, .splash, .lamps, .rumble, .piston, .magnet, .hoarder: .common
    case .airjump, .wings, .tripod, .garage, .sail, .rocket, .scrap, .radar, .toll, .monsoon, .camper, .junction: .uncommon
    case .spoiler, .priority, .streak, .dynamo, .brink, .echo: .rare
    case .towing, .hopper, .homing: .legendary
    }
  }

  /// The level that only some have is legendary, whatever they were.
  public func rarity(at level: Int) -> Rarity { level > Self.highestLevel ? .legendary : rarity }

  /// Taking the same one again raises it by one, up to here.
  public static let highestLevel = 3
  /// Some have one more level, which is seldom offered and is legendary.
  public var hasFourthLevel: Bool { [.piston, .streak, .spoiler, .scrap, .toll].contains(self) }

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
