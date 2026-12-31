import Foundation

/// A box in metres. `z` is forward, `y` is up.
public struct Box: Equatable, Sendable {
  public var centre: SIMD3<Double>
  public var size: SIMD3<Double>

  public init(centre: SIMD3<Double>, size: SIMD3<Double>) {
    self.centre = centre
    self.size = size
  }

  public var top: Double { centre.y + size.y / 2 }
  public var start: Double { centre.z - size.z / 2 }
  public var end: Double { centre.z + size.z / 2 }
}

/// A bend is softest at its ends and sharpest in the middle.
public struct Bend: Equatable, Sendable {
  public var start: Double
  public var length: Double
  /// One divided by the radius in the middle. Above 0 is to the right.
  public var sharpest: Double

  public var end: Double { start + length }
  /// How far it turns in all, in radians.
  var turn: Double { sharpest * length * 2 / 3 }
}

/// Where a way leads, and what a whole track can be like.
public enum RoadType: String, Named, CaseIterable, Sendable {
  case road
  /// Wide platforms and short gaps.
  case easy
  /// Bend after bend.
  case bends
  /// Steps up and long drops.
  case bumps
  /// Into the rock, and out in another biome. Where is not told.
  case tunnel
  /// Over a part of the track. It is not shown before the car is near.
  case escape
}

/// What makes a way hard. Any of them can be together, and a way without one is easy. None has a sign: the first platforms of the way
/// show them.
public enum Kind: String, CaseIterable, Sendable {
  /// Bend after bend.
  case bends
  /// Steps up and long drops.
  case bumps
  /// Hardly wider than the car.
  case narrow
  /// Every other platform bends up at its end and throws the car far.
  case kicker
  /// The platforms slide slowly from side to side.
  case moving
  /// The platforms lean, and the car slides down that way.
  case tilted
}

/// How a platform slides from side to side.
public struct Sway: Equatable, Sendable {
  let middle: Double
  /// Metres to each side, seconds from side to side and back, and where in that it begins, from 0 to 1.
  public let far: Double
  let seconds: Double
  let from: Double

  /// Metres to the right of the middle.
  public func aside(at clock: Double) -> Double { far * sin((clock / seconds + from) * 2 * .pi) }
}

/// Where the land gets another slope, on a long platform. It has that until the next.
public struct Slope: Equatable, Sendable {
  public let range: ClosedRange<Double>
  /// Metres down for each metre ahead. Below 0 it goes up.
  public let steepness: Double

  /// All there are, from 10 % up to 25 % down.
  public static let all = stride(from: -10, through: 25, by: 5).map { Double($0) / 100 }
}

/// Something on the road that is taken by driving through it.
public struct Pickup: Equatable, Sendable {
  public enum Kind: Sendable {
    case nut
    /// Half a time more for all that the track pays.
    case times
    /// A place beside the line where a part lies when a fall further back on the track took it.
    case part
    /// A car that somebody left, with one part that still fits.
    case oldCar
  }
  public let kind: Kind
  public let place: SIMD3<Double>
  /// It is only there for a car with this level of `toll`.
  public internal(set) var toll = 0
}

public struct Way: Equatable, Sendable {
  public var roadType = RoadType.road
  public var kinds: Set<Kind> = []
  /// What it gives, if it does.
  public var item: Item?
  /// It raises something the car has instead, and this says which. A car with nothing to raise gets `item`.
  public var raise: Int?
  /// What it raises on this car, which only the car knows.
  public var change: Change?
  /// The weather there, if it is another.
  public var weather: Weather?
  /// The time of the day there, if it is another.
  public var daytime: Daytime?
  /// What the road is like is seen on it, and where a tunnel goes is not told.
  public var hasSign: Bool { item != nil || raise != nil || change != nil || weather != nil || daytime != nil }
}

public enum Side: Sendable {
  case left, right
  /// Only at a choice with an escape, which goes straight on.
  case middle
}

/// Two platforms beside each other, and now and then a secret one further on between them. The one that is taken decides where the rest of the track goes, and
/// the ways never meet again.
public struct Choice: Equatable, Sendable {
  public var left: Way
  public var right: Way
  /// The platform to choose from, and the two ways.
  public var approach: Int
  public var leftPlatform: Int
  public var rightPlatform: Int
  /// The escape, where there is one.
  public var middlePlatform: Int?
  public var isEscape: Bool { middlePlatform != nil }
  /// Where the choice is made.
  public var z: Double
  /// Where the two ways part.
  public var end: Double

  public var sides: [Side] { middlePlatform == nil ? [.left, .right] : [.left, .middle, .right] }
  public subscript(side: Side) -> Way {
    switch side {
    case .left: left
    case .right: right
    case .middle: Way(roadType: .escape)
    }
  }
  /// The right one when it is asked for an escape that is not there.
  public func platform(_ side: Side) -> Int {
    switch side {
    case .left: leftPlatform
    case .right: rightPlatform
    case .middle: middlePlatform ?? rightPlatform
    }
  }
}

/// Where every track begins and ends, in metres. It is the same for all, so that the car goes from one to the next in one
/// movement: it stands on a ledge, leaps down to the road, and comes to the next ledge at the end.
enum Ends {
  /// The front of the first ledge, and how far it is over the road.
  static let ledge = 26.0
  static let drop = 3.0
  /// Where the road begins and has its first edge.
  static let road = 32.0
  static let firstEdge = 80.0
  /// Where the car stands when nobody drives on after the leap.
  static let start = 40.0
  /// The last platform, how far before its end the finish is, and how far before it the car stops. All of it is straight.
  static let last = 90.0
  static let finish = 30.0
  static let stop = 3.0
}

/// A broad rock where a track begins or ends. The car stands on it between two tracks.
public struct Ledge: Equatable, Sendable {
  public static let wide = 26.0
  public static let deep = 7.0
  /// The ground goes on for so long behind it, over the road the car came on, so that no page shows where it ends.
  public static let behind = 2.4
  /// And so long ahead, from its edge to under the pictures of the tracks to choose from, while they hang there.
  public static let ahead = 4.8
  /// The middle of its front, at the top.
  public let edge: SIMD3<Double>
  /// How far along the track the finish before it is.
  public var finish: Double { edge.z - Ends.finish }
  /// Where the car stands on it.
  public var stand: SIMD3<Double> { edge - [0, 0, Ends.stop] }
  /// And where it is about to tip over the edge.
  public var tipping: SIMD3<Double> { edge + [0, -0.08, 0.5] }
}

/// A way through the rock that comes out in another biome.
public struct Tunnel: Equatable, Sendable {
  /// From mouth to mouth. All of it is on one platform.
  public let range: ClosedRange<Double>
  public let platform: Int
  public let to: Biome
  /// The weather on the way there. On the other side it has its own.
  let before: Weather
  /// Where everything is another place at once. The eye is inside, and the far mouth is still behind the bend.
  public var turn: Double { range.lowerBound + 10 }
}

/// Places on a track are along it: `z` is how far, and `x` how far to the right of its middle. A bend
/// changes where that is in the world, which is for the drawing to know.
public struct Track: Equatable, Sendable {
  /// In order, from the start and forward.
  public var platforms: [Box]
  public var bends: [Bend] = []
  /// In order. All items are given before one comes again.
  /// When there is one more of them than `ways`, the track ends there until a way is taken.
  public var choices: [Choice] = []
  /// For each platform, the wind in the jump from it: metres a second to the right.
  public var winds: [Double] = []
  public var length: Double
  /// Where the car stands before it is driven.
  public private(set) var start = 0.0
  /// What the car leaps from.
  public var before: Ledge { Ledge(edge: [platforms[0].centre.x, platforms[0].top + Ends.drop, Ends.ledge]) }
  /// What it comes to, when all choices are made.
  public var after: Ledge? {
    guard nextChoice == nil, let last = platforms.last else { return nil }
    return Ledge(edge: [last.centre.x, last.top, last.end])
  }
  public private(set) var weather = Weather.clear
  public internal(set) var biome = Biome.canyon
  public private(set) var daytime = Daytime.midday
  /// It has had a way into another time than the real one, or a sign for it.
  public private(set) var hasOwnDaytime = false
  /// What the weather has become, the place and the hour make together. There can be more than one.
  public private(set) var phenomena: Set<Phenomenon> = []
  /// What can be seen on it when all else fits. Each has a chance of its own.
  static func lucky(_ seed: UInt64) -> Set<Phenomenon> {
    var random = SeededRandom(state: seed ^ 0x10CC)
    return Set(Phenomenon.allCases.filter { random.happens($0.luck) })
  }
  /// The platforms where warm air lifts the car in the jump from them.
  public private(set) var warm: Set<Int> = []
  /// What each platform is part of, and those beside the road that can be left alone.
  public private(set) var phrases: [Int: Phrase] = [:]
  public private(set) var aside: Set<Int> = []
  /// Something very large lies in the sea, on one of twelve tracks there. It is not told about anywhere.
  public var hasBigOne: Bool {
    var random = SeededRandom(state: seed ^ 0xB160)
    return biome == .sea && goal == nil && random.happens(1.0 / 12)
  }
  /// The places the next tracks go through, which can be seen far behind the finish.
  public var horizon: [Biome] = []
  /// Pieces of another road, deep down beside the one that is driven, on some tracks. The last ends in a ramp up again.
  public internal(set) var below: [Box] = []
  /// Tyres have left marks where somebody went down there.
  public private(set) var hasMarks = false
  /// Where the road is down in the sea of fog.
  public private(set) var fog: [ClosedRange<Double>] = []
  /// In order. The land is level before the first, and at the finish.
  public private(set) var slopes: [Slope] = []

  /// Metres down for each metre ahead. The rules count height from the land, so there it is only a little faster downwards.
  public func steepness(at z: Double) -> Double {
    guard let index = slopes.lastIndex(where: { $0.range.lowerBound <= z }) else { return 0 }
    let (slope, before) = (slopes[index], index == 0 ? 0 : slopes[index - 1].steepness)
    let share = min(1, (z - slope.range.lowerBound) / (slope.range.upperBound - slope.range.lowerBound))
    return before + (slope.steepness - before) * share * share * (3 - 2 * share)
  }

  /// The platforms that slide.
  public private(set) var sways: [Int: Sway] = [:]
  /// Those that lean, in radians. Above 0 the right side is lower.
  public private(set) var tilts: [Int: Double] = [:]
  /// Those that bend up at the end, and how wide the part that does is.
  public private(set) var kickers: [Int: Double] = [:]

  /// Puts the platforms that slide where they are at that time.
  mutating func slide(to clock: Double) {
    for (index, sway) in sways { platforms[index].centre.x = sway.middle + sway.aside(at: clock) }
  }

  /// With each platform in the middle of where it slides, which is how a track is made and how the world is built.
  public var atRest: Track {
    var track = self
    for (index, sway) in sways { track.platforms[index].centre.x = sway.middle }
    return track
  }

  /// How high over the top of a platform its stone is at a place on it. The rules count the platform as flat.
  public func lift(on index: Int, x: Double, z: Double) -> Double {
    let platform = platforms[index]
    let lean = tilts[index].map { -tan($0) * (x - platform.centre.x) } ?? 0
    guard let wide = kickers[index], abs(x - platform.centre.x) < wide / 2 else { return lean }
    return lean + Self.bend(z - platform.end)
  }
  public static let kickerLong = Feel.kickerLong
  /// How far up the end of a kicker is bent, so many metres before its edge, which is below 0.
  public static func bend(_ z: Double) -> Double {
    let share = max(0, min(1, 1 + z / Feel.kickerLong))
    return Feel.kickerHigh * share * share
  }
  /// Where each hazard is done, and the nuts it gives.
  public private(set) var hazards: [Hazard] = []
  /// In order, and in the same place when more of the track is made.
  public internal(set) var pickups: [Pickup] = []
  /// How many choices there are in all, also those that are not made yet.
  public private(set) var allChoices = 0
  /// The ways that are taken so far.
  public private(set) var ways: [Side] = []
  public private(set) var seed: UInt64 = 0
  private var firstWeather: Weather?
  /// The weather it begins in.
  private(set) var began = Weather.clear
  private var firstDaytime = Daytime.midday
  /// What sets this track apart from the others, if anything does.
  public private(set) var trait: Trait?
  private var room = 0.0
  private var reach = Reach()
  /// All ways have these, for the tests and for pictures.
  private var forced: Set<Kind>?
  /// How the car drives after each way that made it faster.
  private(set) var rides: [Int: Ride] = [:]
  public private(set) var difficulty = 0.0
  /// What the player has put up at it.
  public private(set) var notices: Set<Item> = []
  /// An island beside the road with room for something to find. It is there whether something is or not, so that a seed
  /// gives the same road to every car.
  public struct Spot: Equatable, Sendable {
    public let platform: Int
    /// -1 when it is to the left of the road beside it.
    public let side: Double
  }
  public private(set) var spot: Spot?
  /// An old car stands on it, which only the run knows.
  private var hasOldCar = false
  var hasFind: Bool { spot != nil && hasOldCar }

  public init(platforms: [Box], length: Double) {
    self.platforms = platforms
    self.length = length
  }

  /// How far the sea is below the lowest platform near it.
  public static let sea = 7.0
  public private(set) var tunnel: Tunnel?
  /// Where its tunnel goes, also before it is taken.
  private var goal: Biome?
  /// The biome so far along it.
  public func place(at z: Double) -> Biome { tunnel.map { z < $0.turn ? biome : $0.to } ?? biome }
  public func weather(at z: Double) -> Weather { tunnel.map { z < $0.turn ? $0.before : weather } ?? weather }
  /// The lowest platform near a place. What comes after a choice is not known before it.
  public func lowest(near z: Double) -> Double {
    let end = choices.first { $0.end > z }?.end ?? .infinity
    let known = platforms.filter { $0.start < end }
    let near = (known + below).filter { $0.start < z + 48 && $0.end > z - 32 }
    return near.map(\.top).min() ?? (z < 0 ? known[0].top : known[known.count - 1].top)
  }

  /// How far a way that was not taken can be seen.
  public static let seen = 260.0
  /// How far two ways go on turning away from each other. That is as much of the other as is built, so that nothing on it has to give way.
  static let apart = 500.0
  /// How far it is at the least from one choice to the ways of the next, which are made when this one is, and must be behind the haze then.
  static let ahead = 360.0

  /// How much the track turns at a place: one divided by the radius.
  public func curvature(at z: Double) -> Double {
    guard let bend = bends.first(where: { $0.start < z && z < $0.end }) else { return 0 }
    let share = (z - bend.start) / bend.length
    return bend.sharpest * 4 * share * (1 - share)
  }

  /// Whether its left side is icy. That is where the walls stand between the road and the morning sun.
  public func isIcy(_ platform: Box) -> Bool { phenomena.contains(.ice) && platform.size.x >= 5 }

  /// The choice that is not made yet, if there is one.
  public var nextChoice: Choice? { choices.count > ways.count ? choices.last : nil }

  /// The same track, and what comes after that way.
  public func taking(_ side: Side) -> Track {
    var next = Track(seed: seed, ways: ways + [side], weather: firstWeather, daytime: firstDaytime, trait: trait, biome: biome, tunnel: goal, room: room,
      reach: reach, rides: rides, difficulty: difficulty, notices: notices, hasOldCar: hasOldCar, kinds: forced)
    next.horizon = horizon
    return next
  }

  /// The same track, with room for a car that got faster on the last way. Nothing it has reached moves.
  func fitting(_ ride: Ride) -> Track {
    guard !ways.isEmpty, ride.isMore(than: rides[ways.count - 1] ?? rides.max { $0.key < $1.key }?.value ?? reach.ride) else { return self }
    var next = Track(seed: seed, ways: ways, weather: firstWeather, daytime: firstDaytime, trait: trait, biome: biome, tunnel: goal, room: room,
      reach: reach, rides: rides.merging([ways.count - 1: ride]) { $1 }, difficulty: difficulty, notices: notices, hasOldCar: hasOldCar, kinds: forced)
    next.horizon = horizon
    return next
  }

  /// The same track before one of its choices was made.
  public static func before(_ track: Track, choice: Int) -> Track {
    Track(
      seed: track.seed, ways: Array(track.ways.prefix(choice)),
      weather: track.firstWeather, daytime: track.firstDaytime, trait: track.trait, biome: track.biome, tunnel: track.goal, room: track.room,
      reach: track.reach, rides: track.rides.filter { $0.key < choice }, difficulty: track.difficulty, notices: track.notices, hasOldCar: track.hasOldCar, kinds: track.forced)
  }

  /// A track of its own for each seed and the ways taken, and always the same one for the same. It gets harder
  /// towards the end, and can always be finished without what a way can give.
  /// Nothing on it changes the car for longer than the track. How long it is, what the road is like and how
  /// much it gives are random too. `weather` is what it starts with, or else that is random as well. `room`
  /// is how many metres longer the platforms are, for a car that jumps further than a new one. `tunnel` is where one of its first ways comes out. `reach` is what the car can do. `difficulty`
  /// is 0 on the first track of a run and 1 on the last.
  public init(
    seed: UInt64, ways: [Side] = [], weather firstWeather: Weather? = nil, daytime firstDaytime: Daytime = .midday,
    trait: Trait? = nil, biome: Biome = .canyon, tunnel goal: Biome? = nil, room: Double = 0, reach: Reach = Reach(), rides: [Int: Ride] = [:],
    difficulty: Double = 0, notices: Set<Item> = [], hasOldCar: Bool = false, kinds forced: Set<Kind>? = nil
  ) {
    var random = SeededRandom(state: seed)
    // One direction all the way down, and a strength that rises or falls slowly.
    let direction = Bool.random(using: &random) ? 1.0 : -1.0
    let from = Double.random(in: 1...3.5, using: &random)
    let to = max(1, min(3.5, from + Double.random(in: -1.5...1.5, using: &random)))

    let drawn = biome.weathers.randomElement(using: &random)!
    var weather = firstWeather ?? drawn
    var daytime = firstDaytime
    // What the place and the weather make together would end in the middle of the rock.
    let lucky = goal == nil ? Self.lucky(seed) : []
    var (place, tunnel): (Biome, Tunnel?) = (biome, nil)
    var inside = SeededRandom(state: seed ^ 0x7077)

    var maker = Maker(isHot: biome == .desert, room: room, random: SeededRandom(state: seed ^ 0x51A7))
    maker.ride = reach.ride
    maker.add(length: Ends.firstEdge - Ends.road, gap: Ends.road, width: 8)
    // An escape needs something to go past.
    var count = max(notices.contains(.shortcut) ? 2 : 1, Trait.choices(trait).randomElement(using: &random)!)
    let character = Character(using: &random)
    // The sign for one puts it at the first choice.
    let hasShortcut = notices.contains(.shortcut)
    var pool: [Item] = []
    let hasRoadwork = notices.contains(.roadwork)
    var raises = SeededRandom(state: seed ^ 0x7A15)
    let own = Set([trait?.roadType].compactMap { $0.flatMap { Kind(rawValue: $0.rawValue) } })
    // One at a time on the first two tracks of a run, two on the next three, and then three.
    let mostKinds = trait == .easy ? 1 : difficulty < 0.2 ? 1 : difficulty < 0.6 ? 2 : 3
    var kinds = own
    var isEasy = trait == .easy
    var isInFog = false
    var isWindyWay = false
    var writer = Writer(seed: seed, biome: biome)
    // Not on the first track, where there is enough to look at.
    var deep = SeededRandom(state: seed ^ 0xBE10)
    var hidden = SeededRandom(state: seed ^ 0x5B07)
    let hasSpot = difficulty > 0
    let firstSpot = max(1, count + (hidden.happens(0.5) ? 0 : 1))
    let hasBelow = difficulty > 0 && deep.happens(Feel.belowShare)
    let (firstBelow, hasMarks) = (Int.random(in: 1...2, using: &deep), deep.happens(0.5))
    // One stretch before each choice and one after the last.
    var stretches = 0
    while stretches <= count {
      if stretches > maker.choices.count {
        let index = maker.choices.count
        var offers = Self.offers(from: &pool, in: weather, at: daytime, biome: place, trait: trait, hasRoadwork: hasRoadwork, using: &random)
        offers = Self.withRaise(offers, always: trait == .lucky, using: &raises)
        if goal != nil, index == 0 {
          let way = Way(roadType: .tunnel)
          // A gift is not taken away for it, unless there is one on both.
          func isGift(_ way: Way) -> Bool { way.item != nil || way.raise != nil }
          let isLeft = isGift(offers.0) == isGift(offers.1) ? inside.happens(0.5) : !isGift(offers.0)
          offers = isLeft ? (way, offers.1) : (offers.0, way)
        }
        if let forced { (offers.0.kinds, offers.1.kinds) = (forced, forced) } else {
          offers.0.kinds = Self.kinds(with: own.union(offers.0.kinds), most: mostKinds, using: &random)
          let least = own.union(offers.1.kinds)
          repeat { offers.1.kinds = Self.kinds(with: least, most: mostKinds, using: &random) } while offers.1.kinds == offers.0.kinds && mostKinds > least.count
        }
        // The rock has room for nothing else.
        if offers.0.roadType == .tunnel { offers.0.kinds = [] }
        if offers.1.roadType == .tunnel { offers.1.kinds = [] }
        // It goes past the next stretch, which can be the last one. A kicker leads there, and now and then only for this.
        let isSecret = (hasShortcut ? index == 0 : kinds.contains(.kicker) && maker.random.happens(Feel.secretShare))
        maker.addChoice(left: offers.0, right: offers.1, isSecret: isSecret)
        guard index < ways.count else { break }
        // Each way is random on its own from here.
        let side = ways[index]
        random = SeededRandom(state: random.next() ^ (side == .left ? 0x5EED : side == .right ? 0xF00D : 0xBEEF))
        let way = maker.choices[index][side]
        let next = way.roadType
        // An escape goes past one whole stretch and the choice after it. Past the last stretch there is only the finish.
        let isPastAll = next == .escape && index == count - 1
        if next == .escape, !isPastAll { count -= 1 }
        kinds = next == .escape ? own : way.kinds
        isEasy = trait == .easy || kinds.isEmpty
        isWindyWay = way.weather?.contains(.windy) == true
        weather = way.weather.map(weather.adding) ?? weather
        daytime = way.daytime ?? daytime
        // One of the two ways goes down into the fog, and there is no telling which before it is seen.
        var sides = SeededRandom(state: seed ^ UInt64(0xF06 + index))
        let low: Side = Bool.random(using: &sides) ? .left : .right
        isInFog = side == low && lucky.contains(.fogsea) && Phenomenon.fogsea.fits(weather, in: place, at: daytime)
        writer.turn(side)
        if let ride = rides[index] { maker.ride = ride }
        maker.part(side, as: way, down: isInFog ? Feel.fogDepth : 0, using: &random)
        if isPastAll {
          maker.lean(to: 0)
          break
        }
        if next == .tunnel, let goal, let rock = maker.platforms.last {
          tunnel = Tunnel(range: (rock.end - 66)...(rock.end - 10), platform: maker.platforms.count - 1, to: goal, before: weather)
          (place, maker.isHot, weather) = (goal, goal == .desert, goal.weathers.randomElement(using: &inside)!)
          writer = Writer(seed: inside.next(), biome: goal)
        }
      }
      stretches += 1
      // Each track begins easier than the one before it ended. How far it is does not matter, or a short track
      // would always be easy.
      let progress = Double(stretches - 1) / Double(count)
      let usual = 0.7 * difficulty + 0.3 * progress
      // Each kind is easier when there are more of them, or three at once could not be driven.
      let hard = isEasy ? usual * (kinds.isEmpty && trait != .easy ? 0.7 : 0.3) : min(1, usual * (1.25 - Feel.kindsHelp * Double(kinds.count - 1)))
      let easier = isEasy ? 1.5 : 0
      maker.isWarm = lucky.contains(.dustdevil) && Phenomenon.dustdevil.fits(weather, in: place, at: daytime)
      maker.kinds = kinds
      // Metres from where a jump can first reach the next platform, to the edge.
      let slack = 9 + easier - 7.1 * hard
      let stretchStart = maker.z
      // A track begins level, or a fast car would be at the first edge before the thumbs are on the screen. So is a tunnel, and the road from it.
      let isLevel = stretches == 1 || goal != nil && stretches == 2
      maker.lean(to: isLevel ? 0 : Slope.all.randomElement(using: &random)!)
      // Fewer rests, and a longer way back after a fall.
      let jumps = Int.random(in: kinds.contains(.bends) ? 1...2 : character.jumps, using: &random) + Int(5 * hard)
      let first = maker.platforms.count
      // The rest and the wide platform before the next choice take 110 metres at the least.
      let least = maker.parted.map { $0.z + Track.ahead - 110 - maker.z } ?? 0
      writer.write(jumps, on: &maker, hard: hard, easier: easier, least: least, isFirst: stretches == 1, hasSpot: hasSpot && stretches >= firstSpot && maker.spot == nil)
      // Long and in the middle: a rest, and where the car is put back after a fall.
      // Most of them bend, with a straight part before the next jump.
      // Between two ways that turn off there is only room straight ahead, for as long as they can be seen.
      let isBetween = maker.parted.map { $0.side == .middle && maker.z < $0.z + Track.seen } ?? false
      let bends = !isBetween && (maker.bends.isEmpty || kinds.contains(.bends) || random.happens(character.bends))
      let bend = bends ? Double.random(in: 32...62, using: &random) : 0
      let gap = Feel.jumpLength(rise: 0, faster: maker.faster) - slack
      // It makes up for what is left to the next ways, which begin 78 metres after it.
      let left = stretches > count ? 0 : maker.parted.map { $0.z + Track.ahead - 78 - gap - maker.z } ?? 0
      maker.add(length: max(left, bends ? bend + 32 : Double.random(in: 45...80, using: &random)), gap: gap, width: 7)
      let rest = maker.platforms.last?.start ?? maker.z
      // Level again where the track ends.
      if stretches > count { maker.lean(to: 0) }
      // Where all of it can be seen, and the wind and the road are as usual.
      let isHidden = isInFog || !lucky.isDisjoint(with: [.fogsea, .streetfog])
      if hasBelow, maker.below.isEmpty, stretches >= firstBelow, !isHidden, !maker.isWarm, kinds.isSubset(of: [.bends, .bumps]) {
        maker.addBelow(from: first, using: &deep)
      }
      if isInFog { maker.fog.append((stretchStart - 80)...maker.z) }
      let isNarrow = kinds.contains(.narrow)
      if isNarrow || isWindyWay { maker.hazards.append(Hazard(end: rest, nuts: ((isNarrow ? 4 : 0) + (isWindyWay ? 3 : 0)) * (hasRoadwork ? 2 : 1), isNarrow: isNarrow)) }
      if bends {
        let isRight = maker.turnsRight(using: &random)
        let sharpest = 1 / Double.random(in: 45...80, using: &random)
        maker.add(
          Bend(start: maker.z - bend - 16, length: bend, sharpest: isRight ? sharpest : -sharpest))
      }
    }
    let isWhole = maker.choices.count == ways.count
    if isWhole { maker.add(length: Ends.last, gap: 11, width: 7) }
    self.init(platforms: maker.platforms, length: isWhole ? maker.z - Ends.finish : maker.z)
    start = Ends.start
    (self.seed, self.ways) = (seed, ways)
    allChoices = count
    (self.daytime, self.firstDaytime) = (daytime, firstDaytime)
    phenomena = lucky.filter { $0.fits(weather, in: place, at: daytime) }
    hasOwnDaytime = notices.contains(.nightfall) || zip(maker.choices, ways).contains { $0[$1].daytime != nil }
    (warm, fog, slopes, hazards) = (maker.warm, maker.fog, maker.slopes, maker.hazards)
    (self.weather, self.firstWeather, self.trait, began) = (weather, firstWeather, trait, firstWeather ?? drawn)
    (self.biome, self.goal, self.tunnel, self.room, self.difficulty, self.notices) = (biome, goal, tunnel, room, difficulty, notices)
    bends = maker.bends
    choices = maker.choices
    (sways, tilts, kickers, self.forced) = (maker.sways, maker.tilts, maker.kickers, forced)
    (self.reach, self.rides) = (reach, rides)
    (phrases, aside, spot, self.hasOldCar) = (maker.phrases, maker.aside, maker.spot, hasOldCar)
    (self.below, self.hasMarks) = (maker.below, hasMarks && !maker.below.isEmpty)
    let island = spot.map { platforms[$0.platform] }
    let finds = hasOldCar ? island.map { [Pickup(kind: .oldCar, place: [$0.centre.x, $0.top, $0.centre.z])] } ?? [] : []
    let unsteady = Set(sways.keys).union(tilts.keys).union(kickers.keys)
    pickups = (Self.pickups(on: platforms, choices: choices, seed: seed, aside: aside, unsteady: unsteady, spot: hasOldCar ? spot?.platform : nil) + Self.nuts(on: maker.below) + finds)
      .enumerated().sorted { ($0.element.place.z, $0.offset) < ($1.element.place.z, $1.offset) }.map(\.element)
    winds = platforms.map { direction * (from + (to - from) * min(1, $0.end / 1400)) }
  }

  /// Nuts over the gaps, and now and then one more time for them: at the very end of a platform, for a car that
  /// jumps late, or at the side that is furthest from the next one.
  private static func pickups(on platforms: [Box], choices: [Choice], seed: UInt64, aside: Set<Int>, unsteady: Set<Int>, spot: Int?) -> [Pickup] {
    // Nothing between a choice and its ways.
    let skipped = Set(choices.flatMap { $0.approach...($0.middlePlatform ?? $0.rightPlatform) })
    var all: [Pickup] = []
    for index in platforms.indices.dropFirst().dropLast() where !skipped.contains(index) {
      // Over the hole between two islands there is always one.
      if aside.contains(index) {
        let (here, next) = (platforms[index], platforms[index + 1])
        if aside.contains(index + 1), next.start > here.end {
          // Nothing in front of what there is to find.
          if index + 1 == spot { continue }
          all.append(Pickup(kind: .nut, place: [here.centre.x, here.top + 1.6, (here.end + next.start) / 2]))
          all.append(Pickup(kind: index.isMultiple(of: 2) ? .times : .nut, place: [next.centre.x, next.top + (index.isMultiple(of: 2) ? 0 : 1), next.end - 1]))
        }
        continue
      }
      guard let after = platforms.indices.first(where: { $0 > index && !aside.contains($0) }) else { continue }
      let (here, next) = (platforms[index], platforms[after])
      var random = SeededRandom(state: seed ^ (UInt64(index) &* 0x9E37_79B9))
      let share = Double.random(in: 0..<1, using: &random)
      // Nothing to drive over where there is only time to jump again.
      if share < Feel.timesShare + 3 * Feel.tollShare, here.size.z > 13, !unsteady.contains(index) {
        let isAtEdge = here.size.x < 4 || random.happens(0.5)
        // A late jump would go past a short one.
        if isAtEdge, next.size.z < 13 { continue }
        let aside = (next.centre.x > here.centre.x ? -1 : 1) * (here.size.x / 2 - 0.7)
        all.append(
          Pickup(
            kind: .times,
            place: isAtEdge
              ? [here.centre.x, here.top, here.end - 0.5]
              : [here.centre.x + aside, here.top, here.centre.z + here.size.z * 0.1],
            toll: max(0, Int(((share - Feel.timesShare) / Feel.tollShare).rounded(.up)))))
      }
      // With a random of its own, so that the rest is the same without it.
      var other = SeededRandom(state: seed ^ 0xFA57 ^ (UInt64(index) &* 0x9E37_79B9))
      if here.size.x >= 4, here.size.z > 16, !unsteady.contains(index) {
        // Out at one side, so that it has to be driven to.
        let aside = (other.happens(0.5) ? -1 : 1) * (here.size.x / 2 - 0.9)
        all.append(Pickup(kind: .part, place: [here.centre.x + aside, here.top, here.centre.z + here.size.z * 0.2]))
      }
      if random.happens(0.2) {
        all.append(
          Pickup(
            kind: .nut,
            place: [(here.centre.x + next.centre.x) / 2, max(here.top, next.top) + 1.6, (here.end + next.start) / 2]))
      }
    }
    return all
  }

  /// One on each piece, and one in each jump between them, but none on the ramp.
  private static func nuts(on below: [Box]) -> [Pickup] {
    var places: [SIMD3<Double>] = []
    for (here, next) in zip(below, below.dropFirst()) {
      places.append([here.centre.x, here.top + 1, here.start + here.size.z * 0.7])
      places.append([(here.centre.x + next.centre.x) / 2, here.top + 1.6, (here.end + next.start) / 2])
    }
    if let last = below.last { places.append([last.centre.x, last.top + 1, last.start + 8]) }
    return places.map { Pickup(kind: .nut, place: $0) }
  }

  /// How the car drives, so that a short platform is long enough for it.
  public struct Reach: Equatable, Sendable {
    var ride = Ride()

    public init() {}
  }

  /// What a track has more or less of than others, so that one is not like the next.
  private struct Character {
    /// How often a stretch ends in a bend.
    let bends: Double
    /// Jumps between two rests.
    let jumps: ClosedRange<Int>

    init(using random: inout SeededRandom) {
      bends = .random(in: 0.4...1, using: &random)
      jumps = [1...2, 1...4, 2...3, 2...5, 3...5].randomElement(using: &random)!
    }
  }

  /// As many as there is room for, or fewer.
  private static func kinds(with own: Set<Kind>, most: Int, using random: inout SeededRandom) -> Set<Kind> {
    let count = max(own.count, Int.random(in: 0...most, using: &random))
    return own.union(Kind.allCases.filter { !own.contains($0) }.shuffled(using: &random).prefix(count - own.count))
  }

  /// Now and then one of the ways that gives something raises an upgrade instead, and never both.
  private static func withRaise(_ offers: (Way, Way), always: Bool, using random: inout SeededRandom) -> (Way, Way) {
    var offers = offers
    let isRaise = random.happens(always ? 1 : Feel.raiseShare)
    let isFirst = random.happens(0.5)
    // Divisible by all numbers a car can have, so that each is as likely.
    let raise = Int.random(in: 0..<5040, using: &random)
    guard isRaise else { return offers }
    if offers.0.item != nil, isFirst || offers.1.item == nil {
      offers.0.raise = raise
    } else if offers.1.item != nil {
      offers.1.raise = raise
    }
    return offers
  }

  /// Items on both ways, on one or on none. A way without one is only another weather or hour, or nothing but the road.
  private static func offers(
    from pool: inout [Item], in weather: Weather, at daytime: Daytime, biome: Biome, trait: Trait?, hasRoadwork: Bool, using random: inout SeededRandom
  ) -> (Way, Way) {
    var one: Way?
    func draw() -> Way {
      if pool.isEmpty { pool = Item.notices.filter { $0 != one?.item } }
      return Way(item: pool.remove(at: .random(in: pool.indices, using: &random)))
    }
    func road() -> Way {
      if hasRoadwork {
        let isCalm = !weather.contains(.windy) && !weather.isPair
        return isCalm && random.happens(0.5) ? Way(weather: .windy) : Way(kinds: [.narrow])
      }
      switch Int.random(in: 0..<10, using: &random) {
      case 0..<4:
        // It comes on top of what is there, and two kinds are the most.
        let more = weather.isPair ? [] : biome.weathers.filter { !weather.contains($0) }
        return Way(weather: (more + (weather.isEmpty ? [] : [.clear])).randomElement(using: &random)!)
      case 4..<6: return Way(daytime: Daytime.allCases.filter { $0 != daytime }.randomElement(using: &random)!)
      default: return Way()
      }
    }
    let most = hasRoadwork ? 1 : 2
    let gifts = min(most, trait == .loaded ? 2 : max(trait == .lucky ? 1 : 0, [0, 1, 1, 1, 2, 2].randomElement(using: &random)!))
    let first = gifts > 0 ? draw() : road()
    one = first
    var other = gifts == 2 ? draw() : road()
    while other == first, !hasRoadwork, other != Way() { other = road() }
    return Bool.random(using: &random) ? (first, other) : (other, first)
  }

  struct Maker {
    var phrases: [Int: Phrase] = [:]
    var spot: Spot?
    var aside: Set<Int> = []
    var ride = Ride()
    /// Metres a second over its top speed the car can have at the end of the last platform.
    var fast = 0.0
    var isHot: Bool
    let room: Double
    /// For what the kinds do, so that the rest of the track is the same without them.
    var random: SeededRandom
    var kinds: Set<Kind> = []
    var isWarm = false
    /// How many metres a second faster the car is where the land goes down, and slower where it goes up.
    var faster = 0.0
    private var steps = 0
    var sways: [Int: Sway] = [:]
    var tilts: [Int: Double] = [:]
    var kickers: [Int: Double] = [:]
    var platforms: [Box] = []
    var bends: [Bend] = []
    var choices: [Choice] = []
    var below: [Box] = []
    var warm: Set<Int> = []
    var fog: [ClosedRange<Double>] = []
    var slopes: [Slope] = []
    var hazards: [Hazard] = []
    /// How far the track has turned from where it started, in radians.
    var heading = 0.0
    var z = 0.0
    var top = 0.0

    /// The side the last way went to, and where it did.
    var parted: (side: Side, z: Double)?

    init(isHot: Bool, room: Double, random: SeededRandom) { (self.isHot, self.room, self.random) = (isHot, room, random) }

    /// Gives the land another slope, on the long platform that was put there last. Where the car lands and jumps it is even.
    mutating func lean(to steepness: Double) {
      guard steepness != slopes.last?.steepness ?? 0, let last = platforms.last else { return }
      slopes.append(Slope(range: (last.start + 8)...(last.end - 6), steepness: steepness))
      faster = Feel.slopeSpeed * steepness
    }

    private var heat: Double { isHot ? Feel.airTime(lift: Feel.heatLift) : 1 }

    /// One platform of a way, as its kinds make it. `slack` is as in `Track.init`, and `length` is nothing for the shortest that can
    /// be landed on and left again. Gives how many metres it took for a new car.
    mutating func step(_ length: Double?, slack: Double, rise: Double, x: Double, width: Double) -> Double {
      steps += 1
      let before = platforms.count - 1
      // Every other jump, so that the car meets both.
      let isLifted = isWarm && !steps.isMultiple(of: 2)
      if isLifted { warm.insert(before) }
      // Not beside islands, since who comes over them has nothing that throws.
      let isKicked = kinds.contains(.kicker) && !isLifted && steps.isMultiple(of: 2) && !aside.contains(before - 1)
      if isKicked { kickers[before] = platforms[before].size.x }
      let isNarrow = kinds.contains(.narrow)
      let rise = kinds.contains(.bumps) ? (steps.isMultiple(of: 3) ? -3.2 : 1.2) : rise
      // Shorter than this, a car that does not jump gets up by the front of the next one.
      let least = 7.6 + (Feel.topSpeed + faster) * (max(0, -rise) / 20).squareRoot()
      let far = Feel.jumpLength(rise: rise, faster: faster, from: isKicked ? Feel.kick : Feel.jump) * (isLifted ? Feel.airTime(lift: Feel.warmLift) : 1)
      let gap = max(least, far - slack)
      let long = isNarrow ? max(30, length ?? 0) : length ?? slack + 2.5
      // Where they slide they are nearly in line, or one that slides away against the wind could not be reached.
      let last = platforms[before].centre.x
      let most = !kinds.contains(.moving) ? 3.5 : isNarrow ? 0 : 1
      add(
        length: long, gap: gap, rise: rise, x: max(last - most, min(last + most, x)), width: isNarrow ? Feel.narrow : width, isLifted: isLifted,
        isShort: length == nil && !isNarrow, isKicked: isKicked)
      unsettle(platforms.count - 1, far: Feel.swayFar)
      return gap + long
    }

    /// Lets a platform slide and lean, on a way where they do.
    private mutating func unsettle(_ index: Int, far: Double, as kinds: Set<Kind>? = nil) {
      let kinds = kinds ?? self.kinds
      if kinds.contains(.moving) {
        sways[index] = Sway(
          middle: platforms[index].centre.x, far: far, seconds: .random(in: Feel.swayTime, using: &random), from: .random(in: 0...1, using: &random))
      }
      if kinds.contains(.tilted) { tilts[index] = random.happens(0.5) ? Feel.tilt : -Feel.tilt }
    }

    /// A wide platform to choose from, and the two ways, with room between them for the signs. The first platform of each shows what
    /// kinds it has. Before a secret way the middle of the wide one throws the car there, over what is between the two.
    mutating func addChoice(left: Way, right: Way, isSecret: Bool) {
      add(length: 60, gap: Feel.jumpLength(rise: 0, faster: faster) - 7.8, width: 8)
      let approach = platforms.count - 1
      let start = z + 9
      let far = Feel.jumpLength(rise: -Feel.escapeDrop, faster: faster, from: Feel.kick) * heat - 7
      let on = z + far
      let long = isSecret ? max(30, on - start + ride.reach(rise: -Feel.escapeDrop, fast: fast, from: Feel.kick) * heat - far + 1) : 30
      for (way, side) in [(left, -1.0), (right, 1)] {
        let isMoving = way.kinds.contains(.moving)
        let up = way.kinds.contains(.bumps) ? 1.2 : 0
        let wide = way.kinds.contains(.narrow) ? Feel.narrow : 5
        // Its inner side is 4 metres from the middle, so that a car gets there against the strongest wind. One that slides is from 3.7 to
        // 5 metres away, beside the signs.
        let x = 4 + wide / 2 + (isMoving ? 0.35 : 0)
        platforms.append(Box(centre: [side * x, top + up - 0.5, start + long / 2], size: [wide, 1, long]))
        unsettle(platforms.count - 1, far: Feel.swayAtChoice, as: way.kinds)
        if way.kinds.contains(.kicker) { kickers[platforms.count - 1] = platforms[platforms.count - 1].size.x }
      }
      z = start + long
      if isSecret {
        kickers[approach] = Feel.secretKicker
        platforms.append(Box(centre: [0, top - Feel.escapeDrop - 0.5, (on + z) / 2], size: [4, 1, z - on]))
      }
      choices.append(
        Choice(
          left: left, right: right, approach: approach, leftPlatform: approach + 1,
          rightPlatform: approach + 2, middlePlatform: isSecret ? approach + 3 : nil, z: start + 15, end: z))
    }

    /// Bends away from the other way at once, so that there are soon walls between them. How much is up to the seed.
    mutating func part(_ side: Side, as taken: Way, down: Double, using random: inout SeededRandom) {
      if side == .middle, let choice = choices.last, let index = choice.middlePlatform {
        parted = (side, z)
        top = platforms[index].top
        // Room to land for a car that came far.
        add(length: 44, gap: 9, width: 5)
        return
      }
      let way = side == .left ? -1.0 : 1.0
      let isTunnel = taken.roadType == .tunnel
      parted = (side, z)
      let from = platforms[choices.last!.platform(side)]
      platforms.append(from)
      let isKicked = taken.kinds.contains(.kicker)
      let gap = isKicked ? Feel.jumpLength(rise: 0, faster: faster, from: Feel.kick) - 7.8 : 9
      // Down again from the step up that a way with bumps begins with.
      top = from.top
      let rise = taken.kinds.contains(.bumps) ? -1.2 : 0
      add(length: isTunnel ? 70 : 84, gap: gap, rise: rise - down, x: way * 8.5, width: 6, isKicked: isKicked)
      platforms.remove(at: platforms.count - 2)
      if isTunnel {
        // Short and sharp, since only the bend hides the far mouth and there is no jump.
        add(Bend(start: z - 62, length: 48, sharpest: way / (.random(in: 45...55, using: &random) * 0.75)))
      } else {
        let isBends = taken.kinds.contains(.bends)
        let turn = Double.random(in: isBends ? 0.55...0.7 : 0.32...0.6, using: &random)
        // Never sharper than a radius of 45 metres, or what stands inside the bend would be on the road.
        let length = max(68 * turn, .random(in: isBends ? 40...48 : 40...62, using: &random))
        add(Bend(start: z - 80, length: length, sharpest: way * turn * 1.5 / length))
      }
    }

    /// Not back towards the start, and not towards the way that was not taken while it can be seen.
    mutating func turnsRight(using random: inout SeededRandom) -> Bool {
      let isRight = Bool.random(using: &random)
      if let parted, parted.side != .middle, z - 80 < parted.z + Track.apart { return parted.side == .right }
      return abs(heading) > 0.6 ? heading < 0 : isRight
    }

    /// From an edge among the last platforms and on to the long one they end with, where the ramp throws the car up.
    /// It is not as long for one car as for another, but it is there for all.
    mutating func addBelow(from first: Int, using random: inout SeededRandom) {
      let rest = platforms.count - 1
      guard first > 0, let edge = (first - 1..<rest).last(where: { platforms[rest].start - platforms[$0].end > 64 }),
        !aside.contains(where: { $0 > edge })
      else { return }
      let isRight = random.happens(0.5)
      // Away from the way that was not taken, while it can be seen.
      let isParting = parted.map { platforms[edge].end < $0.z + Track.seen } ?? false
      guard !(isParting && parted?.side == .middle) else { return }
      let side = (isParting ? parted?.side == .right : isRight) ? 1.0 : -1
      let (from, to) = (platforms[edge].end + 2, platforms[rest].start - Feel.rampGap)
      let count = max(2, Int(((to - from + 9) / 38).rounded()))
      let long = (to - from - 9 * Double(count - 1)) / Double(count)
      let top = platforms[edge...rest].map(\.top).min()! - Feel.belowDepth
      // Out from the middle of all that is above it, which stands on its other half there.
      var inner = (0..<count).map { index in
        let start = from + Double(index) * (long + 9)
        return platforms[edge..<rest].filter { $0.start < start + long + 1 && $0.end > start - 3 }.map { side * $0.centre.x }.max() ?? 0
      }
      // And never far to the side from one to the next.
      for index in 1..<count { inner[index] = max(inner[index], inner[index - 1] - 3) }
      for index in (1..<count).reversed() { inner[index - 1] = max(inner[index - 1], inner[index] - 3) }
      for index in 0..<count {
        let start = from + Double(index) * (long + 9)
        let wide = index == 0 ? 8.5 : 7
        below.append(
          Box(
            centre: [side * (inner[index] + 0.5 + wide / 2), top + .random(in: -0.4...0.3, using: &random) - 0.5, start + long / 2],
            size: [wide, 1, long]))
      }
    }

    mutating func add(_ bend: Bend) {
      fast = max(fast, ride.bend - ride.loss * max(0, z - bend.end) / ride.top)
      bends.append(bend)
      heading += bend.turn
    }

    /// `rise` is how much higher the platform is than the last one, and `x` how far from the middle.
    /// `isLifted` is whether warm air helps the car, and `isKicked` whether the last platform throws it.
    mutating func add(
      length: Double, gap: Double, rise: Double = 0, x: Double = 0, width: Double, isLifted: Bool = false, isShort: Bool = false,
      isKicked: Bool = false
    ) {
      let jump = isKicked ? Feel.kick : nil
      // How far a jump at top speed goes before it is down on the new platform.
      let isAfterBend = bends.last.map { $0.end > z - 20 } ?? false
      let reach =
        (Feel.topSpeed + faster + (isAfterBend ? Feel.bendSpeed : 0))
        / Feel.topSpeed * Feel.jumpLength(rise: rise, from: jump ?? Feel.jump)
        * (isHot ? Feel.airTime(lift: Feel.heatLift) : isLifted ? Feel.airTime(lift: Feel.warmLift) : 1)
      // Longer in the desert, where the higher jumps that a change can give grow the most.
      // Long enough to land on after a jump from the very edge, and to jump again.
      let length = max(length, reach - gap + 1) + (isHot || isLifted ? 5 : 0) + room
      // Not more to the side than the car can turn in the air.
      let last = platforms.last?.centre.x ?? 0
      let x = max(last - 3.5, min(last + 3.5, x))
      // As long as the fastest this car can come needs, when what it gains in one landing is not lost before the next.
      let need = ride.reach(rise: rise, fast: fast, from: jump) * (isHot ? Feel.airTime(lift: Feel.heatLift) : 1) - gap + (isKicked ? 2 : 1)
      let shortest = isShort ? max(length - room, need) : max(length, need)
      let time = shortest / (ride.top + fast)
      fast = ride.after(fast, seconds: time)
      fast = max(fast, faster)
      if let bend = bends.last, bend.end > z { fast = max(fast, ride.bend - ride.loss * max(0, z + gap + shortest - bend.end) / ride.top) }
      z += gap
      top += rise
      platforms.append(
        Box(centre: [x, top - 0.5, z + shortest / 2], size: [width, 1, shortest]))
      z += shortest
    }
  }
}

/// SplitMix64. The system's own generator cannot be given a seed.
public struct SeededRandom: RandomNumberGenerator, Codable, Equatable, Sendable {
  private var state: UInt64

  public init(state: UInt64) { self.state = state }

  mutating func happens(_ share: Double) -> Bool { Double.random(in: 0..<1, using: &self) < share }

  public mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }
}

/// A `Windy` way or a narrow one, once it is behind the car.
public struct Hazard: Equatable, Sendable {
  public let end: Double
  public let nuts: Int
  public let isNarrow: Bool
}
