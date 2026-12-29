/// All tracks from the first until no parts are left, or until the last one is finished. It is plain data,
/// so that saving it is writing it down. A track that is not finished starts again from its start.
public struct Run: Codable, Equatable, Sendable {
  public static let tracks = 8
  /// What each part costs to put back, and what new offers cost the first time in a workshop.
  public static let repairPrice = 6
  public static let newOffersPrice = 2
  /// For a hard way.
  public static let hardPay = 8
  /// How often a fourth level is among the offers, for a car that has the third.
  static let fourthLevelShare = 0.12
  /// How often a track has a burden.
  static let burdenShare = 0.4
  /// How many of 1000 offers are legendary after a burden, on top of the 5 that always are.
  static let burdenLegendary = 40
  private static let standing = Track(seed: 1)
  /// How many modifiers there is room for.
  public static let slots = 6

  public enum Stage: String, Codable, Sendable {
    /// At the start of the track, until the player goes.
    case ready
    case driving
    /// What can be bought, repaired and sold.
    case workshop
    /// The tracks to choose from, some of them with a burden. It goes back and forth with the workshop.
    case tracks
    case over
    case won
  }

  /// Everything the player can do when not driving.
  public enum Option: Hashable, Sendable {
    case go
    /// To the tracks, and back to the workshop.
    case tracks
    case workshop
    case track(Int)
    case buy(Change)
    case repair
    case newOffers
    case sell(Change)
    case newRun
    /// Goes on after the last track, for as long as there are parts left.
    case endless
  }

  /// Nuts earned on the last track, one line for each reason.
  public struct Pay: Codable, Equatable, Sendable {
    public enum Reason: String, Codable, Sendable {
      case finish, nuts, hard, hazards, boosts, rows, times, castle, circuit
    }
    public let reason: Reason
    public let nuts: Int
  }

  public private(set) var stage = Stage.ready
  /// It went on after the last track. Then it only ends when no parts are left.
  public private(set) var isEndless = false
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
  /// One more offer in this workshop, for a hard way that was driven to its end. It is never a common one.
  private var hasExtraOffer = false
  /// Legendary offers come more often in this workshop, for a track with a burden that was finished.
  public private(set) var isLuckier = false
  /// Half of what would be common in this workshop is better, for an escape that was found.
  public private(set) var isEscaped = false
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
    // What needs luck comes later.
    var first = random.next()
    while Track.hasLuck(first) { first = random.next() }
    plan = Plan(seed: first, trait: nil, biome: .canyon, weather: .clear, burden: nil)
  }

  /// The track, with the car as it is now.
  public func game(at daytime: Daytime = .midday) -> Game {
    func game(room: Double) -> Game {
      Game(
        track: Track(
          seed: plan.seed, weather: weather(of: plan), daytime: daytime, trait: plan.trait, biome: plan.biome, room: room,
          difficulty: difficulty),
        changes: changes, levels: levels, parts: parts, nuts: nuts, burden: plan.burden)
    }
    // Platforms fit the car, or a car that jumps far would jump past them.
    return game(room: game(room: 0).extraReach)
  }

  /// One of the tracks to choose from, as it will be when it is chosen.
  public func preview(of index: Int, at daytime: Daytime = .midday) -> Game {
    var next = self
    next.choose(.track(index))
    return next.game(at: daytime)
  }

  /// How hard the track is, from 0 on the first to 1 on the last, and no harder after it.
  var difficulty: Double { min(1, Double(number - 1) / Double(Self.tracks - 1)) }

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
  public func weather(of plan: Plan) -> Weather {
    guard changes.contains(.monsoon) else { return plan.weather }
    // Never more than two kinds at once.
    return plan.weather.contains(.windy) ? [.rain, .windy] : plan.weather.union(.rain)
  }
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
    case .go, .tracks, .workshop, .repair, .newOffers, .newRun, .endless: false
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
    level(.scout) < Change.highestLevel ? nil : Track(seed: plan.seed, trait: plan.trait, biome: plan.biome).allChoices
  }

  /// The level it gets when it is bought.
  public func nextLevel(_ change: Change) -> Int {
    min(Change.highestLevel + (change.hasFourthLevel ? 1 : 0), (levels[change] ?? 0) + 1)
  }

  /// How seldom it is at the level it gets. A fourth level is legendary, whatever the change is.
  public func rarity(of change: Change) -> Change.Rarity {
    nextLevel(change) > Change.highestLevel ? .legendary : change.rarity
  }

  public var options: [Option] {
    switch stage {
    case .ready: [.go]
    case .driving: []
    case .workshop:
      offers.map { .buy($0) } + [.newOffers] + (parts < Feel.parts ? [.repair] : []) + modifiers.map { .sell($0) }
        + [.tracks]
    case .tracks: plans.indices.map { .track($0) } + [.workshop]
    case .over: [.newRun]
    case .won: [.endless, .newRun]
    }
  }

  /// Whether it makes anything harder for the car as it is now. Or else it would be luck for nothing.
  private func isFelt(_ burden: Burden) -> Bool {
    func turning(_ burden: Burden?) -> Double {
      Game(track: Self.standing, changes: changes, levels: levels, parts: parts, burden: burden).turning
    }
    return switch burden {
    case .trailer: turning(.trailer) < turning(nil)
    case .fragile: parts > 1
    case .crosswind: true
    }
  }

  /// In nuts, and nothing for what is free.
  public func price(_ option: Option) -> Int {
    switch option {
    case .buy(let change): change.price(as: rarity(of: change))
    // Dearer for each track after the last one, so that nobody goes on forever.
    case .repair: Self.repairPrice + 2 * max(0, number - Self.tracks)
    case .newOffers: Self.newOffersPrice + timesRenewed
    case .go, .tracks, .workshop, .track, .sell, .newRun, .endless: 0
    }
  }

  /// Nuts for selling it: half of what its levels cost.
  public func value(of change: Change) -> Int {
    let level = levels[change] ?? 1
    let last = level > Change.highestLevel ? change.price(as: .legendary) : 0
    return (change.price(as: change.rarity) * min(Change.highestLevel, level) + last) / 2
  }

  public func canChoose(_ option: Option) -> Bool {
    guard options.contains(option), price(option) <= nuts else { return false }
    return switch option {
    case .buy(let change): hasRoom(for: change)
    case .go, .tracks, .workshop, .track, .repair, .newOffers, .sell, .newRun, .endless: true
    }
  }

  /// Does nothing when it cannot be chosen.
  public mutating func choose(_ option: Option) {
    guard canChoose(option) else { return }
    nuts -= price(option)
    switch option {
    case .go: stage = .driving
    case .tracks: stage = .tracks
    case .workshop: stage = .workshop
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
    case .endless:
      isEndless = true
      openWorkshop()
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
      Pay(reason: .castle, nuts: [0, 4, 6, 9][game.level(.castle)]),
      Pay(reason: .circuit, nuts: game.isWagerKept ? [0, 6, 9, 13][game.level(.circuit)] : 0),
    ]
    let times = Pay(reason: .times, nuts: collected(in: game) * (game.tally.times - 1))
    pay = (atTheFinish + onTheWay(game) + [times]).filter { $0.nuts > 0 }
    hasExtraOffer = game.tally.isHardDone
    isLuckier = plan.burden != nil
    isEscaped = game.tally.isEscaped
    nuts += pay.reduce(0) { $0 + $1.nuts }
    guard number < Self.tracks || isEndless else {
      stage = .won
      return
    }
    openWorkshop()
  }

  private mutating func openWorkshop() {
    drawPlans()
    timesRenewed = 0
    renewOffers()
    stage = .workshop
  }

  /// What is multiplied at the finish.
  private func onTheWay(_ game: Game) -> [Pay] {
    [
      Pay(reason: .nuts, nuts: game.tally.nuts),
      Pay(reason: .hard, nuts: game.tally.isHardDone ? Self.hardPay : 0),
      Pay(reason: .hazards, nuts: game.tally.hazards),
      Pay(reason: .boosts, nuts: tolled(game)),
      Pay(reason: .rows, nuts: game.level(.streak) >= Change.highestLevel ? min(8, game.tally.rows) : 0),
    ]
  }

  /// Nuts collected so far on the track, before they are multiplied. They are the player's when it is finished.
  public func collected(in game: Game) -> Int { onTheWay(game).reduce(0) { $0 + $1.nuts } }

  /// One nut for so many boosts, and 8 at the most.
  private func tolled(_ game: Game) -> Int {
    let level = game.level(.toll)
    return level == 0 ? 0 : min(8, game.tally.boosts / [12, 9, 6][level - 1])
  }

  /// Two tracks, and three about every third time. No two have the same trait, or go through the same biome.
  private mutating func drawPlans() {
    // A track without a trait is there as often as one of the common ones.
    var tickets: [Trait?] = [nil, nil, nil] + Trait.allCases.flatMap { [Trait?](repeating: $0, count: $0.tickets) }
    var biomes = Biome.allCases.shuffled(using: &random)
    plans = []
    for _ in 0..<(Int.random(in: 0..<3, using: &random) == 0 ? 3 : 2) {
      let trait = tickets.randomElement(using: &random)!
      tickets.removeAll { $0 == trait }
      let biome = biomes.removeLast()
      let weather = biome.weathers.randomElement(using: &random)!
      let burden = random.happens(Self.burdenShare) ? Burden.allCases.filter(isFelt).randomElement(using: &random) : nil
      plans.append(Plan(seed: random.next(), trait: trait, biome: biome, weather: weather, burden: burden))
    }
    // There is always one without, or it would not be a choice.
    if plans.allSatisfy({ $0.burden != nil }) { plans[Int.random(in: plans.indices, using: &random)].burden = nil }
  }

  /// Three that can still get better, or four with the best insight, and not what is already bought for the next track.
  private mutating func renewOffers() {
    var pool = Change.allCases.filter { change in
      change.kind == .modifier ? !highest.contains(change) : !changes.contains(change)
    }
    offers = []
    while offers.count < (level(.insight) == Change.highestLevel ? 4 : 3), let change = Change.draw(
      from: pool, luck: isEscaped && random.happens(0.5), legendary: isLuckier ? Self.burdenLegendary : 0, using: &random)
    {
      offers.append(change)
      pool.removeAll { $0 == change }
    }
    // In place of another, so that there are never more than usual.
    let fourth = highest.filter { $0.hasFourthLevel && levels[$0] == Change.highestLevel }.sorted { $0.rawValue < $1.rawValue }
    if let change = fourth.randomElement(using: &random), random.happens(Self.fourthLevelShare), !offers.isEmpty {
      offers[offers.count - 1] = change
    }
    pool.removeAll { $0.rarity == .common }
    if hasExtraOffer, let change = Change.draw(from: pool, luck: true, using: &random) { offers.append(change) }
  }
}

extension Change {
  /// In nuts. A loss is free, since it takes something too.
  func price(as rarity: Rarity) -> Int {
    if isLoss { return 0 }
    return switch rarity {
    case .common: 6
    case .uncommon: 10
    case .rare: 16
    case .legendary: 24
    }
  }
}
