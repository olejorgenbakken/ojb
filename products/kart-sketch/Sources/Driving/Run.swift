/// All tracks from the first until no parts are left, or until the last one is finished. It is plain data,
/// so that saving it is writing it down. A track that is not finished starts again from its start.
public struct Run: Codable, Equatable, Sendable {
  public static let tracks = 8
  /// What each part costs to put back, and what new offers cost the first time in a workshop.
  public static let repairPrice = 6
  public static let newOffersPrice = 2

  public enum Stage: String, Codable, Sendable {
    /// At the start of the track, until the player goes.
    case ready
    case driving
    /// Choosing the next track, and then what to buy for it.
    case tracks
    case workshop
    case over
    case won
  }

  /// Everything the player can do when not driving.
  public enum Option: Hashable, Sendable {
    case go
    case track(Int)
    case buy(Change)
    case repair
    case newOffers
    case leave
    case newRun
  }

  /// Nuts earned on the last track, one line for each reason.
  public struct Pay: Codable, Equatable, Sendable {
    public enum Reason: String, Codable, Sendable {
      case finish, noFall, bends, escapes
    }
    public let reason: Reason
    public let nuts: Int
  }

  public private(set) var stage = Stage.ready
  /// The track it is on or has just finished, from 1.
  public private(set) var number = 1
  public private(set) var nuts = 0
  public private(set) var parts = Feel.parts
  /// Modifiers, and consumables that wait for the next track.
  public private(set) var changes: Set<Change> = []
  public private(set) var levels: [Change: Int] = [:]
  public private(set) var plan: Plan
  /// The tracks to choose from.
  public private(set) var plans: [Plan] = []
  public private(set) var offers: [Change] = []
  public private(set) var pay: [Pay] = []
  private var timesRenewed = 0
  private var random: SeededRandom

  public init(seed: UInt64) {
    random = SeededRandom(state: seed)
    // The first one is plain, so that nothing has to be read before driving.
    plan = Plan(seed: random.next(), trait: nil, weather: .clear)
  }

  /// The track, with the car as it is now.
  public func game() -> Game {
    func game(room: Double) -> Game {
      Game(
        track: Track(
          seed: plan.seed, without: highest, weather: plan.weather, trait: plan.trait, room: room),
        changes: changes, levels: levels, parts: parts, stormGain: stormGain)
    }
    // Platforms fit the car, or a car that jumps far would jump past them.
    return game(room: game(room: 0).extraReach)
  }

  /// The storm is a little faster on each track, but never faster than a car without changes.
  var stormGain: Double {
    min(0.9, 0.08 * Double(number - 1) + (plan.trait == .rush ? 0.5 : 0))
  }

  private var highest: Set<Change> {
    changes.filter { $0.kind == .modifier && level($0) >= Change.highestLevel }
  }

  public func level(_ change: Change) -> Int { changes.contains(change) ? levels[change] ?? 1 : 0 }
  /// The level it gets when it is bought.
  public func nextLevel(_ change: Change) -> Int { min(Change.highestLevel, (levels[change] ?? 0) + 1) }

  public var options: [Option] {
    switch stage {
    case .ready: [.go]
    case .driving: []
    case .tracks: plans.indices.map { .track($0) }
    case .workshop:
      offers.map { .buy($0) } + (parts < Feel.parts ? [.repair] : []) + [.newOffers, .leave]
    case .over, .won: [.newRun]
    }
  }

  /// In nuts, and nothing for what is free.
  public func price(_ option: Option) -> Int {
    switch option {
    case .buy(let change): change.price
    case .repair: Self.repairPrice
    case .newOffers: Self.newOffersPrice + timesRenewed
    case .go, .track, .leave, .newRun: 0
    }
  }

  public func canChoose(_ option: Option) -> Bool {
    options.contains(option) && price(option) <= nuts
  }

  /// Does nothing when it cannot be chosen.
  public mutating func choose(_ option: Option) {
    guard canChoose(option) else { return }
    nuts -= price(option)
    switch option {
    case .go: stage = .driving
    case .track(let index):
      plan = plans[index]
      plans = []
      number += 1
      timesRenewed = 0
      renewOffers()
      stage = .workshop
    case .buy(let change):
      levels[change] = nextLevel(change)
      changes.insert(change)
      offers.removeAll { $0 == change }
    case .repair: parts += 1
    case .newOffers:
      timesRenewed += 1
      renewOffers()
    case .leave:
      offers = []
      stage = .ready
    case .newRun: self = Run(seed: random.next())
    }
  }

  /// Takes over what the car has when the track is finished or the run is over.
  public mutating func end(_ game: Game) {
    guard stage == .driving, game.status != .driving else { return }
    changes = game.kept
    levels = game.levels
    // An extra part is a consumable, and is gone with the track.
    parts = min(Feel.parts, game.parts)
    pay = []
    guard game.status == .finished else {
      stage = .over
      return
    }
    let lines = [
      Pay(reason: .finish, nuts: plan.pay),
      Pay(reason: .noFall, nuts: game.tally.falls == 0 ? 3 : 0),
      Pay(reason: .bends, nuts: min(4, game.tally.bends)),
      Pay(reason: .escapes, nuts: min(4, 2 * game.tally.escapes)),
    ]
    pay = lines.filter { $0.nuts > 0 }
    nuts += pay.reduce(0) { $0 + $1.nuts }
    guard number < Self.tracks else {
      stage = .won
      return
    }
    drawPlans()
    stage = .tracks
  }

  /// Two tracks, and three about every third time. No two have the same trait.
  private mutating func drawPlans() {
    // A track without a trait is there as often as one of the common ones.
    var tickets: [Trait?] = [nil, nil, nil] + Trait.allCases.flatMap { [Trait?](repeating: $0, count: $0.tickets) }
    plans = []
    for _ in 0..<(Int.random(in: 0..<3, using: &random) == 0 ? 3 : 2) {
      let trait = tickets.randomElement(using: &random)!
      tickets.removeAll { $0 == trait }
      plans.append(Plan(seed: random.next(), trait: trait, weather: .draw(using: &random)))
    }
  }

  /// Three that can still get better, and not what is already bought for the next track.
  private mutating func renewOffers() {
    var pool = Change.allCases.filter { change in
      change.kind == .modifier ? !highest.contains(change) : !changes.contains(change)
    }
    offers = []
    while offers.count < 3, let change = Change.draw(from: pool, using: &random) {
      offers.append(change)
      pool.removeAll { $0 == change }
    }
  }
}

extension Change {
  /// In nuts. A loss is free, since it takes something too.
  var price: Int {
    if isLoss { return 0 }
    return switch rarity {
    case .common: 6
    case .uncommon: 10
    case .rare: 16
    case .legendary: 24
    }
  }
}
