/// All tracks from the first until a fall cannot be paid, or until the last one is finished. It is plain data,
/// so that saving it is writing it down. A track that is not finished starts again from its start.
public struct Run: Codable, Equatable, Sendable {
  public static let tracks = 8
  /// What new offers cost the first time in a workshop.
  public static let newOffersPrice = 3
  /// How often the car from a place is for sale after a track there.
  static let modelShare = 0.5
  /// How many upgrades every car has room for, of any kind.
  public static let slots = 6

  public enum Stage: String, Codable, Sendable {
    /// At the start of the track, until the player goes.
    case ready
    case driving
    /// What can be bought and taken off.
    case workshop
    /// The tracks to choose from. There is no way back to the workshop.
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
    case buy(Upgrade)
    case newOffers
    case remove(Upgrade)
    /// To another car, with the upgrades it has room for.
    case rebuild(Model)
    case newRun
    /// Goes on after the last track, until a fall cannot be paid.
    case endless
  }

  /// Nuts earned on the last track, one line for each reason.
  public struct Pay: Codable, Equatable, Sendable {
    public enum Reason: String, Codable, Sendable {
      /// `times` is only in a run that was saved when the revs multiplied the pay, and is left out.
      case finish, nuts, hard, hazards, times
    }
    public let reason: Reason
    public let nuts: Int
  }

  /// The best of the run so far, for the page at its end.
  public struct Record: Codable, Equatable, Sendable {
    /// The longest jump, in metres.
    public var jump = 0.0
    /// The highest revs.
    public var times = Feel.firstTimes
    /// All nuts that were earned, also those that are spent.
    public var nuts = 0
  }

  public private(set) var stage = Stage.ready
  /// It went on after the last track. Then it only ends with a fall that cannot be paid.
  public private(set) var isEndless = false
  /// The track it is on or has just finished, from 1.
  public private(set) var number = 1
  public private(set) var nuts = 0
  /// What is on the car, and the level of each.
  public private(set) var upgrades: [Upgrade: Int] = [:]
  public private(set) var model = Model.commuter
  /// The car there is to rebuild to in this workshop.
  public private(set) var otherModel: Model?
  public private(set) var plan: Plan
  /// The tracks to choose from.
  public private(set) var plans: [Plan] = []
  /// The places in the workshop. What is bought leaves its place empty, so that nothing else moves.
  public private(set) var shelf: [Upgrade?] = []
  public var offers: [Upgrade] { shelf.compactMap { $0 } }
  /// How many things are for sale, and never more. A car takes one of the places.
  static let places = 3
  public private(set) var pay: [Pay] = []
  private(set) var timesRenewed = 0
  /// A secret way was found. Half of what would be common in this workshop is better.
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
  /// The one fall in the run that `spareWheel` takes is used. Nothing for a run that was saved before there was such a rule.
  private var towed: Bool?
  public var hasUsedSpare: Bool { towed ?? false }
  /// The level of `satnav` when the track began. The next places are seen behind the finish, so what is bought after it counts from
  /// the next track.
  private var searching: Int?
  /// Speed at the finish of the last track, which the next one starts with. Nothing for a run that was saved before it was kept.
  private var speed: Double?
  /// The revs at the finish of the last track, which the next one starts with. Nothing for a run that was saved before they were kept.
  private var revs: Double?
  /// How many seconds have been driven on the tracks before this one, which the time of the day has moved on by.
  private var driven: Double?
  /// So many seconds pass on the track's clock for each second that is driven: a minute.
  public static let pace = 60.0
  /// How far the time of the day has moved on from the real one, in seconds.
  public func later(_ game: Game? = nil) -> Double { ((driven ?? 0) + (game?.clock ?? 0)) * Self.pace }
  private(set) var story = Story()

  /// With some changes from the start, to try them.
  public init(seed: UInt64, trying upgrades: Set<Upgrade>) {
    self.init(seed: seed)
    story = .unknown
    for upgrade in upgrades { self.upgrades[upgrade] = 1 }
  }

  public init(seed: UInt64) {
    self.seed = seed
    var random = SeededRandom(state: seed)
    // The first one is plain, so that nothing has to be read before driving.
    // What needs luck comes later.
    var first = random.next()
    while Track.lucky(first).contains(where: { $0.luck < 1 }) { first = random.next() }
    plan = Plan(seed: first, trait: nil, biome: .canyon, weather: .clear)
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
    story.isCoded = true
  }

  /// What is random in one part of the run, so that what is bought or renewed does not change the tracks.
  private enum Part: UInt64 { case tracks = 0x7AC5, offers = 0x0FFE, newRun = 0x4E57, model = 0xCA25 }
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
        seed: plan.seed, weather: plan.weather, daytime: daytime, trait: plan.trait, biome: plan.biome, tunnel: tunnel, room: room, reach: reach,
        difficulty: difficulty)
      track.horizon = horizon
      return Game(
        track: track, upgrades: upgrades, nuts: nuts, hasUsedSpare: hasUsedSpare, model: model, speed: speed ?? 0, revs: revs ?? Feel.firstTimes)
    }
    // Platforms fit the car, or a car that jumps far would jump past them.
    let car = game(room: 0)
    return game(room: car.extraReach, reach: car.reach)
  }

  /// Where a tunnel on this track comes out. One run in three has one, on the same track whatever is chosen, and it goes to
  /// a place that is not among the next ones either, so nobody has seen it.
  private var tunnel: Biome? {
    guard let seed else { return nil }
    var random = SeededRandom(state: seed ^ 0x7C4A)
    guard random.happens(1 / 3), number == Int.random(in: 3...7, using: &random) else { return nil }
    return Biome.allCases.filter { $0 != plan.biome && !horizon.contains($0) }.randomElement(using: &random)
  }

  /// One of the tracks to choose from, as it will be when it is chosen.
  public func preview(of index: Int, at daytime: Daytime = .midday) -> Game {
    var next = self
    next.choose(.track(index))
    return next.game(at: daytime)
  }

  /// How hard the track is, from 0 on the first to 1 on the last, and no harder after it.
  var difficulty: Double { min(1, Double(number - 1) / Double(Self.tracks - 1)) }

  /// What is on the car, in the same order each time.
  public var owned: [Upgrade] { Upgrade.allCases.filter { upgrades[$0] != nil } }

  public func level(_ upgrade: Upgrade) -> Int { upgrades[upgrade] ?? 0 }

  /// What comes off when the car is rebuilt, since there is less room for it. The highest levels stay.
  public func lost(in model: Model) -> [Upgrade] {
    var kept: [Upgrade] = []
    for upgrade in owned.sorted(by: { level($0) > level($1) }) where model.holds(kept + [upgrade]) { kept.append(upgrade) }
    return owned.filter { !kept.contains($0) }
  }

  /// Whether it can do anything on this car. The one fall that `spareWheel` takes is once in a run.
  private func isUseful(_ upgrade: Upgrade) -> Bool { upgrade.kind != model.barred && !(upgrade == .spareWheel && hasUsedSpare) }

  /// Nothing more is needed for one it has.
  public func hasRoom(for upgrade: Upgrade) -> Bool { upgrades[upgrade] != nil || model.holds(owned + [upgrade]) }

  public func pay(for plan: Plan) -> Int { plan.pay }

  /// The level it gets when it is bought.
  public func nextLevel(_ upgrade: Upgrade) -> Int { min(upgrade.highestLevel, level(upgrade) + 1) }

  public var hasLegendaryOffer: Bool { offers.contains { $0.rarity == .legendary } }

  public var options: [Option] {
    switch stage {
    case .ready: [.go]
    case .driving: []
    case .workshop:
      offers.map { .buy($0) } + [.newOffers] + (otherModel.map { [.rebuild($0)] } ?? []) + owned.map { .remove($0) } + [.tracks]
    case .tracks: plans.indices.map { .track($0) }
    case .over: [.newRun]
    case .won: [.newRun, .endless]
    }
  }

  /// In nuts, and nothing for what is free.
  public func price(_ option: Option) -> Int {
    switch option {
    case .buy(let upgrade): upgrade.price
    case .rebuild(let model): model.price
    case .newOffers: Self.newOffersPrice + timesRenewed
    case .go, .tracks, .track, .remove, .newRun, .endless: 0
    }
  }

  public func canChoose(_ option: Option) -> Bool {
    guard options.contains(option), price(option) <= nuts else { return false }
    return if case .buy(let upgrade) = option { hasRoom(for: upgrade) } else { true }
  }

  /// Does nothing when it cannot be chosen.
  public mutating func choose(_ option: Option) {
    guard canChoose(option) else { return }
    nuts -= price(option)
    if price(option) > 0 { story.hasTaken = true }
    switch option {
    case .go: stage = .driving
    case .tracks: stage = .tracks
    case .track(let index):
      places = (places ?? [plan.biome]) + [plans[index].biome]
      plan = plans[index]
      plans = []
      shelf = []
      number += 1
      searching = level(.satnav)
      stage = .ready
    case .buy(let upgrade):
      put(upgrade, at: nextLevel(upgrade))
      if let place = shelf.firstIndex(of: upgrade) { shelf[place] = nil }
    case .newOffers:
      timesRenewed += 1
      renewOffers()
    case .remove(let upgrade):
      remove(upgrade)
      story.removed.insert(upgrade.rawValue)
    case .rebuild(let other):
      lost(in: other).forEach { remove($0) }
      (model, otherModel) = (other, nil)
      shelf = shelf.map { $0.map(isUseful) == false ? nil : $0 }
    case .newRun:
      var random = random(for: .newRun)
      self = Run(seed: random.next() % Self.seeds.upperBound)
    case .endless:
      isEndless = true
      openWorkshop()
    }
  }

  private mutating func put(_ upgrade: Upgrade, at level: Int) {
    upgrades[upgrade] = level
    story.hasHadUpgrade = true
    if upgrade.rarity > .common { story.hasHadBetter = true }
  }

  private mutating func remove(_ upgrade: Upgrade) {
    upgrades[upgrade] = nil
  }

  /// Takes over what the car has when the track is finished or the run is over.
  public mutating func end(_ game: Game) {
    guard stage == .driving, game.status != .driving else { return }
    towed = game.hasUsedSpare
    if game.status == .finished { (speed, revs) = (game.finishSpeed, game.tally.times) }
    if game.tally.isBroke { nuts = 0 }
    pay = []
    var best = record
    best.jump = max(best.jump, game.tally.jump)
    best.times = max(best.times, game.tally.mostTimes)
    counted = best
    guard game.status == .finished else {
      stage = .over
      return
    }
    story.follow(game)
    driven = (driven ?? 0) + game.clock
    // It has been there too.
    if let tunnel = game.track.tunnel, let count = places?.count { places!.insert(tunnel.to, at: count - 1) }
    pay = pay(for: game)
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
    story.hasTaken = false
    timesRenewed = 0
    var random = random(for: .model)
    let there = Model.allCases.first { $0.home == plan.biome && $0 != model }
    otherModel = random.happens(Self.modelShare) ? there : nil
    renewOffers()
    stage = .workshop
  }

  /// One line for each reason there is.
  public func pay(for game: Game) -> [Pay] {
    ([Pay(reason: .finish, nuts: pay(for: plan))] + onTheWay(game)).filter { $0.nuts != 0 }
  }

  /// What is paid besides the finish.
  private func onTheWay(_ game: Game) -> [Pay] {
    [
      Pay(reason: .nuts, nuts: game.tally.nuts),
      Pay(reason: .hazards, nuts: game.tally.hazards),
    ]
  }

  /// What is on the nut at the top while the track is driven: what there is, with what has been picked up, or paid at its finish.
  public func nuts(in game: Game) -> Int {
    guard stage == .driving else { return nuts }
    return game.nuts + (game.status == .finished ? pay(for: game).reduce(0) { $0 + $1.nuts } : game.tally.earned)
  }

  /// Nuts collected so far on the track. They are the player's when it is finished.
  public func collected(in game: Game) -> Int { game.tally.earned }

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
    return Array(all.prefix(hasThree ? 3 : 2))
  }

  /// All other places than the one it is in. The common ones and those it has not been to for long come mostly first. With
  /// `satnav` the others come up to two and a half times as often (provisional).
  private func allPlaces(using random: inout SeededRandom) -> [Biome] {
    let places = places ?? [plan.biome]
    let more = searching ?? 0
    var tickets = Biome.allCases.filter { $0 != plan.biome }.flatMap { biome in
      let (since, often) = (places.reversed().firstIndex(of: biome) ?? Biome.allCases.count, biome.rarity == .common || more == 0 ? 2 : 2 + more)
      return [Biome](repeating: biome, count: since * biome.tickets * often)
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
    // A track without a trait is there as often as one with a certain one.
    var tickets: [Trait?] = [nil] + Trait.allCases
    var random = random(for: .tracks)
    let biomes = nextPlaces(using: &random)
    plans = []
    for biome in biomes {
      let trait = tickets.randomElement(using: &random)!
      tickets.removeAll { $0 == trait }
      let weather = biome.weathers.randomElement(using: &random)!
      let seed = random.next()
      plans.append(Plan(seed: seed, trait: trait, biome: biome, weather: weather))
    }
  }

  /// Three that can still get better.
  private mutating func renewOffers() {
    var pool = Upgrade.allCases.filter { level($0) < $0.highestLevel && isUseful($0) }
    var random = random(for: .offers, time: timesRenewed)
    let better = 1 + (commonWorkshops ?? 0)
    shelf = []
    let places = Self.places - (otherModel == nil ? 0 : 1)
    while shelf.count < places, let upgrade = Upgrade.draw(from: pool, better: better, luck: isEscaped && random.happens(0.5), using: &random) {
      shelf.append(upgrade)
      pool.removeAll { $0 == upgrade }
    }
    commonWorkshops = offers.allSatisfy { $0.rarity == .common } ? better : 0
  }
}

/// An upgrade in a saved run. What it was called before is what it became, and nothing when it is gone.
private struct SavedUpgrade: Decodable, Hashable {
  let name: String
  var upgrade: Upgrade? {
    Upgrade(rawValue: ["springs": "jets", "towing": "spareWheel"][name] ?? name)
  }
  /// What each level of one that is gone cost. Lowrider was free.
  var paidBack: Int {
    switch name {
    case "steering", "splash", "nomad", "rumble", "piston", "hoarder", "chains", "headlights", "lamps", "scout": 8
    case "airjump", "sail", "rocket", "radar", "toll", "monsoon", "garage", "scrap", "camper", "hydraulics", "nitro", "airBrake", "gps", "junction": 14
    case "streak", "echo", "priority", "brink", "dynamo", "gearbox": 22
    case "hopper", "homing": 32
    default: 0
    }
  }

  init(from decoder: any Decoder) throws { name = try decoder.singleValueContainer().decode(String.self) }
}

extension Run {
  /// What the upgrades were saved as before.
  private enum OldKeys: String, CodingKey { case changes, levels }

  /// A run that was saved by an older version goes on with what there still is, and what is gone is paid back (provisional). The road signs
  /// that were not used cost nothing, and a tool was never kept.
  public init(from decoder: any Decoder) throws {
    let saved = try decoder.container(keyedBy: CodingKeys.self)
    stage = try saved.decode(Stage.self, forKey: .stage)
    isEndless = try saved.decode(Bool.self, forKey: .isEndless)
    number = try saved.decode(Int.self, forKey: .number)
    nuts = try saved.decode(Int.self, forKey: .nuts)
    let had: [SavedUpgrade: Int]
    if let now = try saved.decodeIfPresent([SavedUpgrade: Int].self, forKey: .upgrades) { had = now } else {
      let old = try decoder.container(keyedBy: OldKeys.self)
      let levels = try old.decode([SavedUpgrade: Int].self, forKey: .levels)
      had = Dictionary(uniqueKeysWithValues: try Set(old.decode([SavedUpgrade].self, forKey: .changes)).map { ($0, levels[$0] ?? 1) })
      // It was rare before, and has cost less since.
      nuts += had.filter { $0.key.upgrade == .spoiler }.reduce(0) { $0 + min($1.value, Upgrade.highestLevel) * (Rarity.rare.price - Upgrade.spoiler.price) }
    }
    for (one, level) in had {
      guard let upgrade = one.upgrade else {
        nuts += min(level, Upgrade.highestLevel) * one.paidBack + max(0, level - Upgrade.highestLevel) * Rarity.legendary.price
        continue
      }
      upgrades[upgrade] = max(upgrades[upgrade] ?? 1, min(upgrade.highestLevel, level))
      // Some had a level more than they have now, and each such level was legendary.
      nuts += max(0, level - upgrade.highestLevel) * Rarity.legendary.price
    }
    plan = try saved.decode(Plan.self, forKey: .plan)
    plans = try saved.decode([Plan].self, forKey: .plans)
    shelf = try saved.decode([SavedUpgrade?].self, forKey: .shelf).map { $0?.upgrade }
    let car = try saved.decodeIfPresent(String.self, forKey: .model)
    model = car.flatMap(Model.init(saved:)) ?? .commuter
    // Both cars that are gone cost the same.
    if let car, Model(saved: car) == nil { nuts += 22 }
    otherModel = try saved.decodeIfPresent(String.self, forKey: .otherModel).flatMap(Model.init(saved:)).flatMap { $0.home == nil ? nil : $0 }
    // It is only read, so what cannot be is left out.
    pay = ((try? saved.decode([Pay].self, forKey: .pay)) ?? []).filter { $0.reason != .times }
    timesRenewed = try saved.decode(Int.self, forKey: .timesRenewed)
    isEscaped = try saved.decode(Bool.self, forKey: .isEscaped)
    seed = try saved.decodeIfPresent(UInt64.self, forKey: .seed)
    places = try saved.decodeIfPresent([Biome].self, forKey: .places)
    counted = try saved.decodeIfPresent(Record.self, forKey: .counted)
    commonWorkshops = try saved.decodeIfPresent(Int.self, forKey: .commonWorkshops)
    towed = try saved.decodeIfPresent(Bool.self, forKey: .towed)
    searching = try saved.decodeIfPresent(Int.self, forKey: .searching)
    speed = try saved.decodeIfPresent(Double.self, forKey: .speed)
    revs = try saved.decodeIfPresent(Double.self, forKey: .revs)
    driven = try saved.decodeIfPresent(Double.self, forKey: .driven)
    story = (try? saved.decodeIfPresent(Story.self, forKey: .story)) ?? .unknown
    // This car can have less room for them. They were paid for in a car that did, so they are paid back too.
    for upgrade in lost(in: model) {
      nuts += level(upgrade) * upgrade.price
      upgrades[upgrade] = nil
    }
    // Two that were for sale can be the same now, or one the car has at its highest level or cannot have.
    for (index, upgrade) in shelf.enumerated() {
      if let upgrade, nextLevel(upgrade) <= level(upgrade) || !isUseful(upgrade) || shelf[..<index].contains(upgrade) { shelf[index] = nil }
    }
  }
}
