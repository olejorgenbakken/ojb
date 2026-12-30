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
    /// The tracks to choose from, some of them with a burden. There is no way back to the workshop.
    case tracks
    case over
    case won
  }

  /// Everything the player can do when not driving.
  public enum Option: Hashable, Sendable {
    case go
    /// To the tracks, which ends the visit.
    case tracks
    case track(Int)
    case buy(Change)
    case repair
    case newOffers
    case remove(Change)
    case newRun
    /// Goes on after the last track, for as long as there are parts left.
    case endless
  }

  /// Nuts earned on the last track, one line for each reason.
  public struct Pay: Codable, Equatable, Sendable {
    public enum Reason: String, Codable, Sendable {
      case finish, nuts, hard, hazards, times, castle, circuit
    }
    public let reason: Reason
    public let nuts: Int
  }

  /// The best of the run so far, for the page at its end.
  public struct Record: Codable, Equatable, Sendable {
    /// The longest jump, in metres.
    public var jump = 0.0
    /// The highest ×.
    public var times = Feel.firstTimes
    /// All nuts that were earned, also those that are spent.
    public var nuts = 0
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
  /// The places in the workshop. What is bought leaves its place empty, so that nothing else moves.
  public private(set) var shelf: [Change?] = []
  public var offers: [Change] { shelf.compactMap { $0 } }
  /// How many things are for sale, and never more.
  static let places = 3
  public private(set) var pay: [Pay] = []
  private(set) var timesRenewed = 0
  /// One offer in this workshop is better, for a hard way that was driven to its end. It is never a common one.
  private var hasBetterOffer = false
  /// Legendary offers come more often in this workshop, for a track with a burden that was finished.
  public private(set) var isLuckier = false
  /// Half of what would be common in this workshop is better, for an escape that was found.
  public private(set) var isEscaped = false
  /// What the whole run is made from. Nothing for a run that was saved before there were codes.
  private var seed: UInt64?
  /// The places of the tracks so far, with the one it is on last.
  private var places: [Biome]?
  /// Nothing for a run that was saved before it was counted.
  private var counted: Record?
  public var record: Record { counted ?? Record() }
  /// Workshops in a row with nothing but common offers.
  private var commonWorkshops: Int?

  /// With some changes from the start, to try them.
  public init(seed: UInt64, trying changes: Set<Change>) {
    self.init(seed: seed)
    self.changes = changes
    for change in changes { levels[change] = 1 }
  }

  public init(seed: UInt64) {
    self.seed = seed
    var random = SeededRandom(state: seed)
    // The first one is plain, so that nothing has to be read before driving.
    // What needs luck comes later.
    var first = random.next()
    while Track.lucky(first).contains(where: { $0.luck < 1 }) { first = random.next() }
    plan = Plan(seed: first, trait: nil, biome: .canyon, weather: .clear, burden: nil)
  }

  /// Letters and digits that are not mistaken for each other.
  private static let codeSigns = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
  public static let codeLength = 6
  /// As many runs as there are codes, which is about a billion.
  public static let seeds: Range<UInt64> = 0..<(1 << 30)

  /// Makes the same run again. The tracks and offers are the same for as long as the same is chosen.
  public var code: String? {
    guard let seed, Self.seeds.contains(seed) else { return nil }
    return String((0..<Self.codeLength).reversed().map { Self.codeSigns[Int(seed >> (5 * UInt64($0)) & 31)] })
  }

  /// What was written as it is in a code. One that no code has stays as it is.
  public static func signs(in text: String) -> [Character] {
    let alike: [Character: Character] = ["O": "0", "I": "1", "L": "1"]
    return text.uppercased().filter { !$0.isWhitespace && $0 != "-" }.map { alike[$0] ?? $0 }
  }

  public static func isInCodes(_ sign: Character) -> Bool { codeSigns.contains(sign) }

  /// Nothing when it is not a code. Small letters are fine, and so are the letters that look like 0 and 1.
  public init?(code: String) {
    let signs = Self.signs(in: code)
    let values = signs.compactMap { Self.codeSigns.firstIndex(of: $0) }
    guard signs.count == Self.codeLength, values.count == signs.count else { return nil }
    self.init(seed: values.reduce(0) { $0 << 5 | UInt64($1) })
  }

  /// What is random in one part of the run, so that what is bought or renewed does not change the tracks.
  private enum Part: UInt64 { case tracks = 0x7AC5, offers = 0x0FFE, newRun = 0x4E57 }
  private func random(for part: Part, time: Int = 0) -> SeededRandom {
    var mixer = SeededRandom(state: (seed ?? plan.seed) ^ part.rawValue)
    mixer = SeededRandom(state: mixer.next() ^ UInt64(number))
    return SeededRandom(state: mixer.next() ^ UInt64(time))
  }

  /// The track, with the car as it is now.
  public func game(at daytime: Daytime = .midday) -> Game {
    let horizon = horizon
    func game(room: Double, reach: Track.Reach = Track.Reach()) -> Game {
      var track = Track(
        seed: plan.seed, weather: weather(of: plan), daytime: daytime, trait: plan.trait, biome: plan.biome, room: room,
        reach: reach, difficulty: difficulty)
      track.horizon = horizon
      return Game(
        track: track,
        changes: changes, levels: levels, parts: parts, nuts: nuts, burden: plan.burden,
        places: Set(places ?? [plan.biome]).count)
    }
    // Platforms fit the car, or a car that jumps far would jump past them. With skis it is meant to.
    let car = game(room: 0)
    return game(room: changes.contains(.waterski) ? 0 : car.extraReach, reach: car.reach)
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

  /// The modifiers first, and then what waits for the next track.
  public var owned: [Change] { modifiers + Change.allCases.filter { $0.kind == .consumable && changes.contains($0) } }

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
      + 2 * max(0, level(.junction) - 1)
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

  public var hasLegendaryOffer: Bool { offers.contains { rarity(of: $0) == .legendary } }

  public var options: [Option] {
    switch stage {
    case .ready: [.go]
    case .driving: []
    case .workshop:
      offers.map { .buy($0) } + [.newOffers] + (parts < Feel.parts ? [.repair] : []) + owned.map { .remove($0) }
        + [.tracks]
    case .tracks: plans.indices.map { .track($0) }
    case .over: [.newRun]
    case .won: [.newRun, .endless]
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
    case .go, .tracks, .track, .remove, .newRun, .endless: 0
    }
  }

  public func canChoose(_ option: Option) -> Bool {
    guard options.contains(option), price(option) <= nuts else { return false }
    return switch option {
    case .buy(let change): hasRoom(for: change)
    case .go, .tracks, .track, .repair, .newOffers, .remove, .newRun, .endless: true
    }
  }

  /// Does nothing when it cannot be chosen.
  public mutating func choose(_ option: Option) {
    guard canChoose(option) else { return }
    nuts -= price(option)
    switch option {
    case .go: stage = .driving
    case .tracks: stage = .tracks
    case .track(let index):
      places = (places ?? [plan.biome]) + [plans[index].biome]
      plan = plans[index]
      plans = []
      shelf = []
      number += 1
      stage = .ready
    case .buy(let change):
      levels[change] = nextLevel(change)
      changes.insert(change)
      if let place = shelf.firstIndex(of: change) { shelf[place] = nil }
      // The same tracks, and one more.
      if change == .junction { drawPlans() }
    case .repair: parts += 1
    case .newOffers:
      timesRenewed += 1
      renewOffers()
    case .remove(let change):
      changes.remove(change)
      levels[change] = nil
      if change == .junction { drawPlans() }
    case .newRun:
      var random = random(for: .newRun)
      self = Run(seed: random.next() % Self.seeds.upperBound)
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
    var best = record
    best.jump = max(best.jump, game.tally.jump)
    best.times = max(best.times, game.tally.mostTimes)
    counted = best
    guard game.status == .finished else {
      stage = .over
      return
    }
    let atTheFinish = [
      Pay(reason: .finish, nuts: finish),
      Pay(reason: .castle, nuts: [0, 4, 6, 9][game.level(.castle)]),
      Pay(reason: .circuit, nuts: game.isWagerKept ? [0, 6, 9, 13][game.level(.circuit)] : 0),
    ]
    let times = Pay(reason: .times, nuts: multiplied(in: game) - collected(in: game))
    pay = (atTheFinish + onTheWay(game) + [times]).filter { $0.nuts != 0 }
    hasBetterOffer = game.tally.isHardDone
    isLuckier = plan.burden != nil
    isEscaped = game.tally.isEscaped
    let earned = pay.reduce(0) { $0 + $1.nuts }
    nuts += earned
    counted?.nuts += earned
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
    ]
  }

  /// Nuts collected so far on the track, before they are multiplied. They are the player's when it is finished.
  public func collected(in game: Game) -> Int { onTheWay(game).reduce(0) { $0 + $1.nuts } }

  /// What they are worth at the finish. Half a nut is a whole one.
  public func multiplied(in game: Game) -> Int { Int((Double(collected(in: game)) * game.tally.times).rounded(.up)) }

  /// The places of the next tracks, before they are drawn. The last track has nothing behind it.
  var horizon: [Biome] {
    guard number < Self.tracks || isEndless else { return [] }
    var random = random(for: .tracks)
    return nextPlaces(using: &random)
  }

  /// Two places, and three about every third time.
  private func nextPlaces(using random: inout SeededRandom) -> [Biome] {
    let all = allPlaces(using: &random)
    let hasThree = Int.random(in: 0..<3, using: &random) == 0
    return Array(all.prefix(hasThree || changes.contains(.junction) ? 3 : 2))
  }

  /// All other places than the one it is in, those it has not been to for long mostly first.
  private func allPlaces(using random: inout SeededRandom) -> [Biome] {
    let places = places ?? [plan.biome]
    var tickets = Biome.allCases.filter { $0 != plan.biome }.flatMap { biome in
      [Biome](repeating: biome, count: places.reversed().firstIndex(of: biome) ?? Biome.allCases.count)
    }
    var next: [Biome] = []
    while let biome = tickets.randomElement(using: &random) {
      next.append(biome)
      tickets.removeAll { $0 == biome }
    }
    return next
  }

  /// No two have the same trait, or go through the same biome.
  private mutating func drawPlans() {
    // A track without a trait is there as often as one of the common ones.
    var tickets: [Trait?] = [nil, nil, nil] + Trait.allCases.flatMap { [Trait?](repeating: $0, count: $0.tickets) }
    var random = random(for: .tracks)
    let biomes = nextPlaces(using: &random)
    plans = []
    for biome in biomes {
      let trait = tickets.randomElement(using: &random)!
      tickets.removeAll { $0 == trait }
      let weather = biome.weathers.randomElement(using: &random)!
      let seed = random.next()
      // What the car has decides which there are, so they do not take part in what comes after.
      var burdens = SeededRandom(state: seed ^ 0xB04D)
      let burden = burdens.happens(Self.burdenShare) ? Burden.allCases.filter(isFelt).randomElement(using: &burdens) : nil
      plans.append(Plan(seed: seed, trait: trait, biome: biome, weather: weather, burden: burden))
    }
    // There is always one without, or it would not be a choice.
    if plans.allSatisfy({ $0.burden != nil }) { plans[Int.random(in: plans.indices, using: &random)].burden = nil }
  }

  /// Three that can still get better, and not what is already bought for the next track.
  private mutating func renewOffers() {
    var pool = Change.allCases.filter { change in
      Phrase.gone.contains(change) ? false : change.kind == .modifier ? !highest.contains(change) : !changes.contains(change)
    }
    var random = random(for: .offers, time: timesRenewed)
    let better = 1 + (commonWorkshops ?? 0)
    shelf = []
    while shelf.count < Self.places, let change = Change.draw(
      from: pool, better: better, luck: isEscaped && random.happens(0.5), legendary: isLuckier ? Self.burdenLegendary : 0, using: &random)
    {
      shelf.append(change)
      pool.removeAll { $0 == change }
    }
    // In place of another, so that there are never more than usual.
    let fourth = highest.filter { $0.hasFourthLevel && levels[$0] == Change.highestLevel }.sorted { $0.rawValue < $1.rawValue }
    if let change = fourth.randomElement(using: &random), random.happens(Self.fourthLevelShare), !shelf.isEmpty {
      shelf[shelf.count - 1] = change
    }
    pool.removeAll { $0.rarity == .common }
    if hasBetterOffer, let worst = offers.map(rarity).min(), let place = offers.firstIndex(where: { rarity(of: $0) == worst }),
      let change = Change.draw(from: pool, luck: true, using: &random)
    {
      shelf[place] = change
    }
    commonWorkshops = offers.allSatisfy { rarity(of: $0) == .common } ? better : 0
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
