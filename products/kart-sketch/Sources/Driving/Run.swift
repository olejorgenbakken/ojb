/// All tracks from the first until no parts are left, or until the last one is finished. It is plain data,
/// so that saving it is writing it down. A track that is not finished starts again from its start.
public struct Run: Codable, Equatable, Sendable {
  public static let tracks = 8
  /// What each part costs to put back, and what new offers cost the first time in a workshop.
  public static let repairPrice = 6
  public static let newOffersPrice = 2
  /// How many modifiers there is room for.
  public static let slots = 6

  public enum Stage: String, Codable, Sendable {
    /// At the start of the track, until the player goes.
    case ready
    case driving
    /// The next tracks and what can be bought, seen at the same time. Choosing a track ends it.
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
    case sell(Change)
    case newRun
  }

  /// Nuts earned on the last track, one line for each reason.
  public struct Pay: Codable, Equatable, Sendable {
    public enum Reason: String, Codable, Sendable {
      case finish, noFall, bends, escapes, boosts, rows, treasure, wager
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

  /// With some changes from the start, to try them.
  public init(seed: UInt64, trying changes: Set<Change>) {
    self.init(seed: seed)
    self.changes = changes
    for change in changes { levels[change] = 1 }
  }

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
          seed: plan.seed, weather: weather(of: plan), trait: plan.trait, room: room, difficulty: difficulty),
        changes: changes, levels: levels, parts: parts, nuts: nuts, stormGain: stormGain)
    }
    // Platforms fit the car, or a car that jumps far would jump past them.
    return game(room: game(room: 0).extraReach)
  }

  /// How hard the track is, from 0 on the first to 1 on the last. The road and the storm follow it.
  var difficulty: Double { Double(number - 1) / Double(Self.tracks - 1) }

  /// The storm is a little faster on each track, but never faster than a car without changes.
  var stormGain: Double { 0.5 * difficulty + (plan.trait == .rush ? 0.4 : 0) }

  private var highest: Set<Change> {
    changes.filter { $0.kind == .modifier && levels[$0] ?? 1 >= Change.highestLevel }
  }

  /// The level it works at.
  public func level(_ change: Change) -> Int { change.level(in: changes, levels: levels) }

  /// The modifiers on the car, in the same order each time. A loss takes a slot too.
  public var modifiers: [Change] { Change.allCases.filter { $0.kind == .modifier && changes.contains($0) } }
  /// Nothing more is needed for one it has, or for a consumable.
  public func hasRoom(for change: Change) -> Bool {
    change.kind == .consumable || changes.contains(change) || modifiers.count < Self.slots
  }

  /// What a track is like for this car.
  public func weather(of plan: Plan) -> Weather { changes.contains(.monsoon) ? .rain : plan.weather }
  public func pay(for plan: Plan) -> Int {
    plan.pay(in: weather(of: plan)) + (changes.contains(.monsoon) ? 1 + level(.monsoon) : 0)
  }

  /// Whether the car can see that they work together. From the second level also for the tracks.
  public func isLinked(_ option: Option, to change: Change) -> Bool {
    guard level(.insight) > 0 else { return false }
    return switch option {
    case .buy(let other), .sell(let other): other.isLinked(to: change)
    case .track(let index):
      level(.insight) > 1 && change.fits(plans[index].trait, in: weather(of: plans[index]))
    case .go, .repair, .newOffers, .newRun: false
    }
  }

  /// The same for two options.
  public func isLinked(_ one: Option, with other: Option) -> Bool {
    switch (one, other) {
    case (_, .buy(let change)), (_, .sell(let change)): isLinked(one, to: change)
    case (.buy(let change), _), (.sell(let change), _): isLinked(other, to: change)
    default: false
    }
  }

  /// How many choices there are on a track, for a scout at the highest level.
  public func choices(on plan: Plan) -> Int? {
    level(.scout) < Change.highestLevel ? nil : Track(seed: plan.seed, trait: plan.trait).allChoices
  }

  /// The level it gets when it is bought.
  public func nextLevel(_ change: Change) -> Int { min(Change.highestLevel, (levels[change] ?? 0) + 1) }

  public var options: [Option] {
    switch stage {
    case .ready: [.go]
    case .driving: []
    case .workshop:
      plans.indices.map { .track($0) } + offers.map { .buy($0) } + (parts < Feel.parts ? [.repair] : []) + [.newOffers]
        + modifiers.map { .sell($0) }
    case .over, .won: [.newRun]
    }
  }

  /// In nuts, and nothing for what is free.
  public func price(_ option: Option) -> Int {
    switch option {
    case .buy(let change): change.price
    case .repair: Self.repairPrice
    case .newOffers: Self.newOffersPrice + timesRenewed
    case .go, .track, .sell, .newRun: 0
    }
  }

  /// Nuts for selling it: half of what its levels cost.
  public func value(of change: Change) -> Int { change.price * (levels[change] ?? 1) / 2 }

  public func canChoose(_ option: Option) -> Bool {
    guard options.contains(option), price(option) <= nuts else { return false }
    return switch option {
    case .buy(let change): hasRoom(for: change)
    case .go, .track, .repair, .newOffers, .sell, .newRun: true
    }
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
      offers = []
      number += 1
      stage = .ready
    case .buy(let change):
      levels[change] = nextLevel(change)
      changes.insert(change)
      offers.removeAll { $0 == change }
    case .repair: parts += 1
    case .newOffers:
      timesRenewed += 1
      renewOffers()
    case .sell(let change):
      nuts += value(of: change)
      changes.remove(change)
      levels[change] = nil
    case .newRun: self = Run(seed: random.next())
    }
  }

  /// Takes over what the car has when the track is finished or the run is over.
  public mutating func end(_ game: Game) {
    guard stage == .driving, game.status != .driving else { return }
    let finish = pay(for: plan)
    changes = game.kept
    levels = game.levels
    // An extra part is a consumable, and is gone with the track.
    parts = min(Feel.parts, game.parts)
    pay = []
    guard game.status == .finished else {
      stage = .over
      return
    }
    let atTheFinish = [
      Pay(reason: .finish, nuts: finish),
      Pay(reason: .noFall, nuts: game.tally.falls == 0 ? 3 : 0),
      Pay(reason: .wager, nuts: game.isWagerKept ? [0, 6, 9, 13][game.level(.wager)] : 0),
    ]
    pay = (atTheFinish + onTheWay(game)).filter { $0.nuts > 0 }
    nuts += pay.reduce(0) { $0 + $1.nuts }
    guard number < Self.tracks else {
      stage = .won
      return
    }
    drawPlans()
    timesRenewed = 0
    renewOffers()
    stage = .workshop
  }

  /// What cannot be lost again before the finish.
  private func onTheWay(_ game: Game) -> [Pay] {
    [
      Pay(reason: .bends, nuts: min(4, game.tally.bends)),
      Pay(reason: .escapes, nuts: min(4, 2 * game.tally.escapes)),
      Pay(reason: .boosts, nuts: tolled(game)),
      Pay(reason: .rows, nuts: game.level(.streak) >= Change.highestLevel ? min(8, game.tally.rows) : 0),
      Pay(reason: .treasure, nuts: [0, 4, 6, 9][game.level(.treasure)]),
    ]
  }

  /// Nuts collected so far on the track. They are the player's when the track is finished.
  public func collected(in game: Game) -> Int { onTheWay(game).reduce(0) { $0 + $1.nuts } }

  /// One nut for so many boosts, and 8 at the most.
  private func tolled(_ game: Game) -> Int {
    let level = game.level(.toll)
    return level == 0 ? 0 : min(8, game.tally.boosts / [12, 9, 6][level - 1])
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

  /// Three that can still get better, or four with the best insight, and not what is already bought for the next track.
  private mutating func renewOffers() {
    var pool = Change.allCases.filter { change in
      change.kind == .modifier ? !highest.contains(change) : !changes.contains(change)
    }
    offers = []
    while offers.count < (level(.insight) == Change.highestLevel ? 4 : 3), let change = Change.draw(from: pool, using: &random) {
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
