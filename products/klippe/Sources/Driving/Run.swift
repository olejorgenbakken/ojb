/// All tracks from the first until a fall cannot be paid, or until the last one is finished. It is plain data,
/// so that saving it is writing it down. A track that is not finished starts again from its start.
public struct Run: Codable, Equatable, Sendable {
  public static let tracks = 8
  /// What new offers cost the first time in a workshop.
  public static let newOffersPrice = 3
  /// For a hard way.
  public static let hardPay = 8
  /// How often a fourth level is among the offers, for a car that has the third.
  static let fourthLevelShare = 0.12
  /// How often a track has a burden.
  static let burdenShare = 0.4
  /// How many of 1000 offers are legendary after a burden, on top of the 5 that always are.
  static let burdenLegendary = 40
  private static let standing = Track(seed: 1)
  /// How often there is a car to rebuild to in a workshop.
  static let modelShare = 0.25
  /// How often there is a tool for sale in a workshop, and what it costs.
  static let toolShare = 0.5
  static let toolPrice = 14
  /// More than the same level would cost, since any upgrade on the car can be chosen.
  static let copyFee = 4
  /// How many upgrades there is room for, and how many notices can be held.
  public static let slots = 6
  public static let held = 2

  public enum Stage: String, Codable, Sendable {
    /// At the start of the track, until the player goes.
    case ready
    case driving
    /// What can be bought and taken off.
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
    case newOffers
    case remove(Change)
    /// To another car, with the upgrades it has room for.
    case rebuild(Model)
    /// Puts a notice up at one of the tracks, or moves it there. It is not used up before that track is chosen.
    case putUp(Item, at: Int)
    case takeBack(Item, at: Int)
    /// One that shows something new, and is used up by it.
    case use(Item, at: Int)
    /// Buys a tool and uses it. One is lost, and another rises two levels.
    case weld(Change, losing: Change)
    case swap(Change)
    case copy(Change)
    case newRun
    /// Goes on after the last track, until a fall cannot be paid.
    case endless
  }

  /// Nuts earned on the last track, one line for each reason.
  public struct Pay: Codable, Equatable, Sendable {
    public enum Reason: String, Codable, Sendable {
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
  public private(set) var changes: Set<Change> = []
  public private(set) var levels: [Change: Int] = [:]
  public private(set) var model = Model.rally
  /// The car there is to rebuild to in this workshop. It costs nothing after an escape.
  public private(set) var otherModel: Model?
  /// The tool for sale here. It is only offered when there is something to use it on.
  public private(set) var tool: Item?
  /// The notices the ways have given,  also those that are up at a track.
  public private(set) var items: [Item] = []
  public private(set) var plan: Plan
  /// The tracks to choose from.
  public private(set) var plans: [Plan] = []
  /// The places in the workshop. What is bought leaves its place empty, so that nothing else moves.
  public private(set) var shelf: [Change?] = []
  public var offers: [Change] { shelf.compactMap { $0 } }
  /// How many things are for sale, and never more. A car or a tool takes one of the places.
  static let places = 3
  public private(set) var pay: [Pay] = []
  private(set) var timesRenewed = 0
  /// One offer in this workshop is better, for a hard way that was driven to its end. It is never a common one.
  private var hasBetterOffer = false
  /// Legendary offers come more often in this workshop, for a track with a burden that was finished.
  public private(set) var isLuckier = false
  /// An escape was found. There is another car for it, and half of what would be common in this workshop is better.
  public private(set) var isEscaped = false
  /// One of the offers in this workshop is rare or better, for a notice on the track.
  private var hasMarket = false
  /// What the whole run is made from. Nothing for a run that was saved before there were codes.
  private var seed: UInt64?
  /// The places of the tracks so far, with the one it is on last.
  private var places: [Biome]?
  /// Nothing for a run that was saved before it was counted.
  private var counted: Record?
  public var record: Record { counted ?? Record() }
  /// Workshops in a row with nothing but common offers.
  private var commonWorkshops: Int?
  /// The one fall in the run that `towing` takes is used. Nothing for a run that was saved before there was such a rule.
  private var towed: Bool?
  public var hasTowed: Bool { towed ?? false }
  private(set) var story = Story()

  /// With some changes from the start, to try them.
  public init(seed: UInt64, trying changes: Set<Change>) {
    self.init(seed: seed)
    self.changes = changes
    story = .unknown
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
    story.isCoded = true
  }

  /// What is random in one part of the run, so that what is bought or renewed does not change the tracks.
  private enum Part: UInt64 { case tracks = 0x7AC5, offers = 0x0FFE, newRun = 0x4E57, swap = 0x5A4B, model = 0xCA25, tool = 0x7001 }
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
        seed: plan.seed, weather: weather(of: plan), daytime: plan.notices.contains(.nightfall) ? .night : daytime, trait: plan.trait, biome: plan.biome, tunnel: tunnel, room: room,
        reach: reach, difficulty: difficulty, notices: plan.notices)
      track.horizon = horizon
      return Game(
        track: track,
        changes: changes, levels: levels, nuts: nuts, hasTowed: hasTowed, burden: plan.burden, model: model, room: Self.held - items.count)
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

  private var highest: Set<Change> { changes.filter { level($0) >= $0.highestLevel } }

  /// What is on the car, in the same order each time. A loss takes a slot too.
  public var owned: [Change] { Change.allCases.filter(changes.contains) }

  public func level(_ change: Change) -> Int { changes.contains(change) ? levels[change] ?? 1 : 0 }

  /// What comes off the car for this one, since there is only room for one in its place.
  public func replaced(by change: Change) -> Change? {
    guard !changes.contains(change), let place = change.place, model.places(place) > 0 else { return nil }
    let there = owned.filter { $0.place == place }
    return there.count < model.places(place) ? nil : there.min { level($0) < level($1) }
  }

  /// What comes off when the car is rebuilt, since there is less room for it. The highest levels stay.
  public func lost(in model: Model) -> [Change] {
    let all = owned.sorted { level($0) > level($1) }
    let lost = Change.Place.allCases.flatMap { place in all.filter { $0.place == place }.dropFirst(model.places(place)) }
    return lost + all.filter { !lost.contains($0) }.dropFirst(model.slots)
  }

  /// Whether this car has such a place at all.
  private func fits(_ change: Change) -> Bool { change.place.map { model.places($0) > 0 } ?? true }

  /// Whether it can do anything on this car. The one fall that `towing` takes is once in a run.
  private func isUseful(_ change: Change) -> Bool { fits(change) && !(change == .towing && hasTowed) }

  /// Nothing more is needed for one it has, or for one that takes the place of another.
  public func hasRoom(for change: Change) -> Bool {
    changes.contains(change) || replaced(by: change) != nil || fits(change) && changes.count < model.slots
  }

  /// What a track is like for this car.
  public func weather(of plan: Plan) -> Weather {
    changes.contains(.monsoon) ? [.rain, .windy] : plan.weather
  }
  public func pay(for plan: Plan) -> Int {
    plan.pay(in: weather(of: plan)) + (changes.contains(.monsoon) ? 1 + level(.monsoon) : 0)
      + 2 * max(0, level(.junction) - 1) + level(.splash) * weather(of: plan).rawValue.nonzeroBitCount
  }

  /// The level it gets when it is bought.
  public func nextLevel(_ change: Change) -> Int {
    min(change.levels, level(change) + 1)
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
      sale + owned.map { .remove($0) } + (tool.map(uses) ?? []) + [.tracks]
    case .tracks:
      plans.indices.map { .track($0) }
        // Monsoon decides the weather, so another would be for nothing.
        + Item.notices.filter { items.contains($0) && !($0 == .forecast && changes.contains(.monsoon)) }.flatMap { item in
          plans.indices.map { index in
            item.isUsedAtOnce ? .use(item, at: index) : plans[index].notices.contains(item) ? .takeBack(item, at: index) : .putUp(item, at: index)
          }
        }
    case .over: [.newRun]
    case .won: [.newRun, .endless]
    }
  }

  /// What can be had for nuts.
  private var sale: [Option] {
    var all = offers.map { Option.buy($0) } + [.newOffers]
    if let otherModel { all.append(.rebuild(otherModel)) }
    return all
  }

  /// What a tool can be used on. None of them gives a fourth level.
  private func uses(of tool: Item) -> [Option] {
    let raisable = owned.filter { level($0) < $0.highestLevel }
    return switch tool {
    case .weld: raisable.flatMap { one in owned.filter { $0 != one }.map { .weld(one, losing: $0) } }
    case .swap: owned.filter { !swaps(for: $0).isEmpty }.map { .swap($0) }
    case .copy: raisable.map { .copy($0) }
    default: []
    }
  }

  /// What it can become: one that is a rarity higher, and not on the car, and with room in its place.
  private func swaps(for change: Change) -> [Change] {
    Change.allCases.filter {
      $0.rarity.rawValue == change.rarity.rawValue + 1 && !changes.contains($0) && isUseful($0) && [nil, change].contains(replaced(by: $0))
    }
  }

  /// Whether it makes anything harder for the car as it is now. Or else it would be luck for nothing.
  private func isFelt(_ burden: Burden) -> Bool {
    func turning(_ burden: Burden?) -> Double {
      Game(track: Self.standing, changes: changes, levels: levels, burden: burden, model: model).turning
    }
    return switch burden {
    case .trailer: turning(.trailer) < turning(nil)
    // It took one more part in a fall, and there are no parts now.
    case .fragile: false
    case .crosswind: true
    }
  }

  /// In nuts, and nothing for what is free.
  public func price(_ option: Option) -> Int {
    switch option {
    case .buy(let change): change.price(as: rarity(of: change))
    case .rebuild: isEscaped ? 0 : Model.price
    case .newOffers: Self.newOffersPrice + timesRenewed
    case .weld, .swap: Self.toolPrice
    case .copy(let change): change.price(as: change.rarity) + Self.copyFee
    case .go, .tracks, .track, .remove, .putUp, .takeBack, .use, .newRun, .endless: 0
    }
  }

  public func canChoose(_ option: Option) -> Bool {
    guard options.contains(option), price(option) <= nuts else { return false }
    return switch option {
    case .buy(let change): hasRoom(for: change)
    case .go, .tracks, .track, .newOffers, .remove, .rebuild, .putUp, .takeBack, .use, .weld, .swap, .copy, .newRun, .endless: true
    }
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
      // Those at another track were not used, and are kept.
      for item in plan.putUp ?? [] { use(item) }
      plans = []
      shelf = []
      number += 1
      stage = .ready
    case .buy(let change):
      story.hasTaken = true
      let level = nextLevel(change)
      if let old = replaced(by: change) { remove(old) }
      put(change, at: level)
      if let place = shelf.firstIndex(of: change) { shelf[place] = nil }
    case .newOffers:
      timesRenewed += 1
      drawTool()
      renewOffers()
    case .remove(let change):
      remove(change)
      story.removed.insert(change.rawValue)
    case .rebuild(let other):
      story.hasTaken = true
      lost(in: other).forEach { remove($0) }
      (model, otherModel) = (other, nil)
      shelf = shelf.map { $0.map(fits) == false ? nil : $0 }
    case .putUp(let item, let index):
      // One that is up somewhere else is moved, when there is not another one.
      let there = plans.indices.filter { plans[$0].notices.contains(item) }
      if there.count == items.count(where: { $0 == item }), let old = there.first { plans[old].putUp?.removeAll { $0 == item } }
      plans[index].putUp = (plans[index].putUp ?? []) + [item]
    case .takeBack(let item, let index): plans[index].putUp?.removeAll { $0 == item }
    case .use(let item, let index):
      use(item)
      show(item, at: index)
    case .weld(let change, let lost):
      tool = nil
      remove(lost)
      put(change, at: min(change.highestLevel, level(change) + 2))
    case .swap(let change):
      tool = nil
      var random = random(for: .swap, time: Int(change.rarity.rawValue))
      let (new, level) = (swaps(for: change).randomElement(using: &random)!, level(change))
      remove(change)
      put(new, at: min(new.highestLevel, level))
    case .copy(let change):
      tool = nil
      put(change, at: nextLevel(change))
    case .newRun:
      var random = random(for: .newRun)
      self = Run(seed: random.next() % Self.seeds.upperBound)
    case .endless:
      isEndless = true
      openWorkshop()
    }
  }

  private mutating func put(_ change: Change, at level: Int) {
    levels[change] = level
    changes.insert(change)
    story.hasHadUpgrade = true
    if change.rarity(at: level) > .common { story.hasHadBetter = true }
    // The same tracks, and one more.
    if change == .junction { drawPlans() }
    // It is on the car, and not for sale twice.
    if level >= change.highestLevel { shelf = shelf.map { $0 == change ? nil : $0 } }
  }

  private mutating func remove(_ change: Change) {
    changes.remove(change)
    levels[change] = nil
    if change == .junction { drawPlans() }
  }

  private mutating func use(_ item: Item) { items.remove(at: items.firstIndex(of: item)!) }

  /// Another track, or other weather. What is up there stays.
  private mutating func show(_ item: Item, at index: Int) {
    // Its own, so that nothing else in the run changes, and another one the next time.
    var random = SeededRandom(state: plans[index].seed ^ UInt64(plans[index].weather.rawValue) ^ 0x51C4)
    if item == .detour {
      let taken = plans.map(\.biome) + [plan.biome]
      let biome = Biome.allCases.filter { !taken.contains($0) }.randomElement(using: &random)!
      let trait = Trait.allCases.filter { trait in !plans.contains { $0.trait == trait } }.randomElement(using: &random)
      plans[index] = Plan(seed: random.next(), trait: trait, biome: biome, weather: biome.weathers.randomElement(using: &random)!, burden: nil, putUp: plans[index].putUp)
    } else {
      let now = plans[index].weather
      plans[index].weather = plans[index].biome.weathers.filter { $0 != now }.randomElement(using: &random)!
    }
  }

  /// Takes over what the car has when the track is finished or the run is over.
  public mutating func end(_ game: Game) {
    guard stage == .driving, game.status != .driving else { return }
    levels = game.levels
    towed = game.hasTowed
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
    items += game.items
    story.follow(game)
    // It has been there too.
    if let tunnel = game.track.tunnel, let count = places?.count { places!.insert(tunnel.to, at: count - 1) }
    pay = pay(for: game)
    hasBetterOffer = game.tally.isHardDone
    isLuckier = plan.burden != nil
    isEscaped = game.tally.isEscaped
    hasMarket = plan.notices.contains(.market)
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
    otherModel = isEscaped || random.happens(Self.modelShare) ? Model.forSale.filter { $0 != model }.randomElement(using: &random) : nil
    drawTool()
    renewOffers()
    stage = .workshop
  }

  /// Only one there is something to use on, and none beside a car.
  private mutating func drawTool() {
    var random = random(for: .tool, time: timesRenewed)
    let isThere = otherModel == nil && random.happens(Self.toolShare)
    tool = isThere ? Item.tools.filter { !uses(of: $0).isEmpty }.randomElement(using: &random) : nil
  }

  /// One line for each reason there is.
  public func pay(for game: Game) -> [Pay] {
    let all = [Pay(reason: .finish, nuts: pay(for: plan))] + onTheWay(game)
    let sum = all.reduce(0) { $0 + $1.nuts }
    return (all + [Pay(reason: .times, nuts: Self.multiplied(sum, by: game.tally.times) - sum)]).filter { $0.nuts != 0 }
  }

  /// What is paid besides the finish.
  private func onTheWay(_ game: Game) -> [Pay] {
    [
      Pay(reason: .nuts, nuts: game.tally.nuts),
      Pay(reason: .hard, nuts: game.tally.hard),
      Pay(reason: .hazards, nuts: game.tally.hazards),
    ]
  }

  /// Nuts collected so far on the track, before all of its pay is multiplied. They are the player's when it is finished.
  public func collected(in game: Game) -> Int { game.tally.earned }

  /// Rounded once, to the nearest whole nut, and half a nut is a whole one.
  static func multiplied(_ nuts: Int, by times: Double) -> Int { Int((Double(nuts) * times + 1e-9).rounded()) }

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

  /// Three that can still get better.
  private mutating func renewOffers() {
    var pool = Change.allCases.filter { !highest.contains($0) && isUseful($0) }
    var random = random(for: .offers, time: timesRenewed)
    let better = 1 + (commonWorkshops ?? 0)
    shelf = []
    let places = Self.places - (otherModel == nil && tool == nil ? 0 : 1)
    while shelf.count < places, let change = Change.draw(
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
    pool.removeAll { $0.rarity < .rare }
    if hasMarket, !offers.contains(where: { rarity(of: $0) >= .rare }), let change = pool.randomElement(using: &random) { shelf[0] = change }
    commonWorkshops = offers.allSatisfy { rarity(of: $0) == .common } ? better : 0
  }
}

extension Change {
  /// In nuts. A loss is free, since it takes something too.
  func price(as rarity: Rarity) -> Int {
    if isLoss { return 0 }
    return switch rarity {
    case .common: 8
    case .uncommon: 14
    case .rare: 22
    case .legendary: 32
    }
  }
}

/// An upgrade in a saved run. What it was called before is what it became, and nothing when it is gone.
private struct SavedChange: Decodable, Hashable {
  let name: String
  var change: Change? { Change(rawValue: ["nomad": "splash", "scout": "lamps"][name] ?? name) }
  /// What each level of those that did nothing more without parts cost.
  var paidBack: Int { ["garage": 14, "scrap": 14, "camper": 14, "hoarder": 8, "priority": 22, "brink": 22, "dynamo": 22][name] ?? 0 }

  init(from decoder: any Decoder) throws { name = try decoder.singleValueContainer().decode(String.self) }
}

extension Run {
  /// A run that was saved by an older version goes on with what there still is, and what is gone is paid back.
  public init(from decoder: any Decoder) throws {
    let saved = try decoder.container(keyedBy: CodingKeys.self)
    stage = try saved.decode(Stage.self, forKey: .stage)
    isEndless = try saved.decode(Bool.self, forKey: .isEndless)
    number = try saved.decode(Int.self, forKey: .number)
    nuts = try saved.decode(Int.self, forKey: .nuts)
    let had = Set(try saved.decode([SavedChange].self, forKey: .changes))
    changes = Set(had.compactMap(\.change))
    for (one, level) in try saved.decode([SavedChange: Int].self, forKey: .levels) {
      if let change = one.change, changes.contains(change) {
        levels[change] = min(change.levels, max(level, levels[change] ?? 1))
        // `towing` had three levels, and has one.
        nuts += max(0, level - change.levels) * change.price(as: change.rarity)
      }
      if had.contains(one) { nuts += level * one.paidBack }
    }
    plan = try saved.decode(Plan.self, forKey: .plan)
    plans = try saved.decode([Plan].self, forKey: .plans)
    shelf = try saved.decode([SavedChange?].self, forKey: .shelf).map { $0?.change }
    tool = try saved.decodeIfPresent(Item.self, forKey: .tool)
    items = try saved.decodeIfPresent([Item].self, forKey: .items) ?? []
    model = try saved.decodeIfPresent(Model.self, forKey: .model) ?? .rally
    otherModel = try saved.decodeIfPresent(Model.self, forKey: .otherModel)
    // It is only read, so what cannot be is left out.
    pay = (try? saved.decode([Pay].self, forKey: .pay)) ?? []
    timesRenewed = try saved.decode(Int.self, forKey: .timesRenewed)
    hasBetterOffer = try saved.decode(Bool.self, forKey: .hasBetterOffer)
    isLuckier = try saved.decode(Bool.self, forKey: .isLuckier)
    isEscaped = try saved.decode(Bool.self, forKey: .isEscaped)
    hasMarket = try saved.decodeIfPresent(Bool.self, forKey: .hasMarket) ?? false
    seed = try saved.decodeIfPresent(UInt64.self, forKey: .seed)
    places = try saved.decodeIfPresent([Biome].self, forKey: .places)
    counted = try saved.decodeIfPresent(Record.self, forKey: .counted)
    commonWorkshops = try saved.decodeIfPresent(Int.self, forKey: .commonWorkshops)
    towed = try saved.decodeIfPresent(Bool.self, forKey: .towed)
    story = (try? saved.decodeIfPresent(Story.self, forKey: .story)) ?? .unknown
    // There is only room for one in each place now.
    lost(in: model).forEach { remove($0) }
    // Two that were for sale can be the same now, or one the car has at its highest level.
    for (index, change) in shelf.enumerated() {
      if let change, nextLevel(change) <= level(change) || shelf[..<index].contains(change) { shelf[index] = nil }
    }
  }
}
