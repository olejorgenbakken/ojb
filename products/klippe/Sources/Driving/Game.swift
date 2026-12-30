/// Everything that decides how driving feels. Metres and seconds.
enum Feel {
  static let topSpeed = 24.0
  static let acceleration = 12.0
  static let sideSpeed = 10.0
  /// How fast the sideways speed follows the thumb, the wind and a bend, on the road and in the air. The
  /// car slides on for `sideSpeed / grip` metres after the thumb is lifted.
  static let grip = 12.0
  static let gripInAir = 10.0
  /// What is left of the sideways speed when the wheels bite after a jump, so that it can land on a
  /// narrow platform.
  static let sideAfterLanding = 0.5
  /// How much of the sideways speed each lost part takes.
  static let sideLoss = 0.15
  /// The car always turns faster than the wind can push it.
  static let leastTurning = 0.6
  static let strongestWind = 5.0
  static let jump = 14.0
  /// Gravity is less on the way up and more on the way down, so the car hangs a little and lands
  /// heavily. A jump is as high as with `gravity` all the way, and on level ground it takes as long.
  static let risingGravity = 0.8
  static let fallingGravity = 1.286
  /// A jump still counts this long after the edge, and this long before landing.
  static let lateTouch = 0.12
  static let earlyTouch = 0.12
  /// A landing that misses the side of a platform by less than this is moved in on it.
  static let landingHelp = 0.3
  /// How much faster upwards the car jumps for each lost part.
  static let jumpGain = 1.0
  /// A jump in the air, and the same with `tripod`.
  static let airJump = 12.0
  static let tripodAirJump = 15.0
  static let gravity = 40.0

  // What each level of a change is, from the first to the third.
  static let tripodTurning = [0.75, 0.7, 0.65]
  static let tripodJump = [2.0, 2.7, 3.4]
  static let paperAcceleration = [2.0, 3, 4]
  static let paperWind = [2.0, 2.4, 2.8]
  static let turboSpeed = [1.5, 2.5, 3.5]
  static let steeringTurning = [1.2, 1.35, 1.5]
  static let springsJump = [1.2, 2, 2.8]
  /// What is left of `gravity` on the way down with `wings`, and how much of that with `paper`.
  static let glideGravity = [0.6, 0.5, 0.42]
  static let paperGlide = 2.0 / 3
  static let spoilerSpeed = [9.0, 10.5, 12]
  static let spoilerLoss = [2.5, 2, 1.5]
  static let rainSpeed = [0.0, 1, 2]
  /// What is left of the dust.
  static let lampsDust = [0.8, 0.6, 0.35]
  /// Metres a second ahead for each from the side.
  static let sailSpeed = [0.3, 0.45, 0.6]
  static let nomadSpeed = [1.5, 2.25, 3]

  // Boosts. All that is above top speed is lost again as after a bend.
  /// For each so many landings in a row. At the fourth level it never ends.
  static let pistonBoost = 5.0
  static let pistonLandings = [5, 3, 1, 1]
  static let rocketBoost = [3.0, 4.5, 6]
  static let mostBoost = 10.0
  /// How often a choice has a way that raises a modifier.
  static let raiseShare = 0.35
  /// How much bigger each lost part makes them, and each landing in a row up to `longestStreak`.
  static let scrapGain = [0.3, 0.45, 0.6]
  static let streakGain = [0.05, 0.075, 0.1]
  static let longestStreak = 10
  /// So many boosts put a part back.
  static let dynamoBoosts = [15, 11, 8]
  /// And no more than this on one track.
  static let mostMended = 2
  static let echoTimes = [2, 3, 4]
  /// For each fifth nut, up to 30 of them.
  static let hoarderSpeed = [0.25, 0.4, 0.55]
  static let mostHoarded = 30
  /// With one part left.
  static let brinkSpeed = [2.0, 3, 4]

  // The weather at its strongest.
  static let rainGrip = 5.0
  /// How much less the car is pulled down on its way down.
  static let heatLift = 0.4
  /// The same in a jump over warm air.
  static let warmLift = 0.55
  static let windyWind = 2.2
  /// How well the wheels hold on ice.
  static let iceGrip = 2.5
  /// How far down into the fog a way goes, and how much of the road it hides.
  static let fogDepth = 4.0
  static let fogHides = 0.9
  static let slopeSpeed = 4.0
  static let trailerTurning = 0.8
  static let crosswind = 1.6
  /// Seconds in a phenomenon before it counts as seen.
  static let timeToSee = 5.0
  /// The sideways speed there always is left against the wind.
  static let leastAcross = 3.5
  static let strongestWindy = 7.0
  /// How much longer a jump is, as a share of a normal one. The way down is a little shorter than the way up.
  static func airTime(lift: Double) -> Double { 0.56 + 0.44 / (1 - lift).squareRoot() }

  /// How far a jump at top speed goes with a new car, to a platform that is so much higher.
  static func jumpLength(rise: Double, faster: Double = 0) -> Double {
    (topSpeed + faster) * (jump + (jump * jump - 2 * gravity * rise).squareRoot()) / gravity
  }

  static let highwayBoost = [6.0, 8, 10]
  /// How high up a hard way begins, or how far away. Both are more than a new car can do.
  static let hardRise = 5.0
  static let hardGap = 24.0
  /// What a car has to do for them, in metres. It can climb the last two of the front of a platform.
  static let reachUp = 3.2
  static let reachAcross = 20.5
  /// How far from the side of a platform the thumb aims at least, right after a landing.
  static let landedAside = 1.0
  static let unlimitedSpeed = [2.0, 3, 4]
  static let rampJump = [1.2, 2, 2.8]
  /// How far to the side of a platform a landing can miss.
  static let shoulderHelp = [0.8, 1.2, 1.6]
  /// An escape begins this far after the edge, and this far below it. A new car gets there only when it jumps at the
  /// last moment.
  static let escapeGap = 21.0
  static let escapeDrop = 4.0
  /// What nuts from the way are multiplied by at first, what each pickup adds, and the most.
  static let firstTimes = 0.5
  static let moreTimes = 0.5
  static let mostTimes = 5.0
  /// How many of the platforms have one, and how many more for each level of `toll`.
  static let timesShare = 0.06
  static let tollShare = 0.05
  static let speedAfterEdge = 8.0
  /// The car is put back on the last platform that is at least this long, so it can get up to speed.
  static let checkpointLength = 40.0
  /// How fast a bend pulls the car outwards, for each metre a second and for how sharp it is.
  static let pull = 5.0
  /// The most speed the inside of a bend gives, how fast it comes, and how fast it goes again.
  static let bendSpeed = 7.0
  static let bendGain = 7.0
  static let bendLoss = 4.5
  /// What the speed falls to on the outside of a bend, and how fast.
  static let outsideSpeed = 18.0
  static let outsideLoss = 10.0
  /// How stiffly the lean follows, and how soon it comes to rest. It swings a little past.
  static let leanSpring = 120.0
  static let leanRest = 13.0
  /// How much a bend leans the car, for how sharp it is.
  static let leanInBend = 14.0
  static let fallDepth = 10.0
  /// This near the middle the car is not over the left or the right way of a choice.
  static let betweenWays = 3.7
  /// How often there is a road below, where there is room for it, and how far down. A car that drives off the edge is there after half a second.
  static let belowShare = 0.5
  static let belowDepth = 6.5
  /// The last metres of it, which are a ramp, and how far into the next platform it throws the car.
  static let ramp = 4.0
  static let rampLanding = 12.0
  /// So long that a fast car is up before it is there.
  static let rampGap = 14.0
  static let parts = 4
  /// How long everything stands still when a part is torn off.
  static let tearPause = 0.08
  /// The car stops this far before the road ends.
  static let roomAtEnd = 8.0
  /// Jumps between two rests that the car makes by itself.
  static let hops = [1, 2, Int.max]
  /// How hard it steers by itself in the air. 1 is as hard as the player can.
  static let homingSteer = [0.65, 0.8, 1]
  /// A car that flies over a whole platform this fast skips on, as a flat stone does on water: so many times,
  /// and with a boost each time.
  static let skipSpeed = 30.0
  static let skips = 5
  /// The same for a car with `waterski`, which skips at nearly any speed.
  static let waterskiSpeed = 22.0
  static let waterskiSkips = [5, 7, 9]
  /// For each place it has been to.
  static let camperSpeed = [0.3, 0.5, 0.7]
  /// How much further away pickups can be, in metres, and from how far ahead they start to come.
  static let magnetReach = [1.0, 2, 3]
  static let magnetAhead = 14.0
  static let priorityTimes = [1.0, 1.5, 2]
  static let skipBoost = 3.0
  /// The most the thumb can be ahead of the car to a side, in metres. It is as far as the next way.
  static let mostAhead = 7.0
  /// How far a thumb goes in a jump before it steers instead of `homing`, in metres. A flick trembles.
  static let leastAim = 0.4
  /// How much of its own steering it has left meanwhile, with keys. A thumb has none.
  static let skipSteer = 0.35
}

public struct Input: Equatable, Sendable {
  /// From -1, left, to 1, right.
  public var steer: Double
  public var jump: Bool
  /// Held without a jump, for a car that can glide. A key that is held does both.
  public var glide: Bool
  /// How far a thumb went to the right since the last time, in metres. The car goes as far and stays there. Nothing with
  /// keys, which use `steer`.
  public var moved: Double?

  public init(steer: Double = 0, jump: Bool = false, glide: Bool = false, moved: Double? = nil) {
    self.steer = steer
    self.jump = jump
    self.glide = glide
    self.moved = moved
  }
}

/// What the driving is paid for when the track is finished.
public struct Tally: Equatable, Sendable {
  public var falls = 0
  /// Nuts that were picked up.
  public var nuts = 0
  /// What all nuts from the way are multiplied by at the finish. A fall takes it back to the first.
  public var times = Feel.firstTimes
  /// The most that was, also when a fall took it back.
  public var mostTimes = Feel.firstTimes
  /// The longest jump that was landed, in metres.
  public var jump = 0.0
  public var boosts = 0
  /// Parts that were put back on the way.
  public var mended = 0
  /// It got onto an escape.
  public var isEscaped = false
  /// A hard way was driven to its end.
  public var isHardDone = false
  /// Nuts from hazards that were driven to their end.
  public var hazards = 0
  /// How many times it skipped as a stone does.
  public var skips = 0
  /// How many times it bounced on the sea.
  public var bounces = 0
}

/// Something that makes the car faster or slower.
public enum SpeedEffect: Hashable, Sendable {
  case change(Change)
  /// It has more speed than its top speed, and loses it little by little.
  case boost
  case inside
  case slope
  /// The only one that makes it slower.
  case outside
}

public enum Status: Sendable {
  case driving, finished, over
}

public struct Game: Equatable, Sendable {
  /// How long after the edge a jump still counts as one from the road.
  public static let lateTouch = Feel.lateTouch
  private static let step = 1.0 / 120

  public internal(set) var track: Track
  /// The middle of the car's underside.
  public private(set) var car: SIMD3<Double> = [0, 0, 0]
  public private(set) var speed = 0.0
  public private(set) var parts: Int
  public private(set) var status = Status.driving
  public private(set) var tally = Tally()

  /// What it has now, both for the run and for this track.
  public internal(set) var changes: Set<Change>
  /// How many times each has been taken in the run, up to the highest level. Also what is used up.
  public private(set) var levels: [Change: Int]

  /// Metres a second upwards.
  public private(set) var climb = 0.0
  public private(set) var isOnPlatform = true
  /// How far it leans into a turn: from -1, left, to 1, right.
  public private(set) var lean = 0.0
  /// How hard it landed, in metres a second, and falling to 0 in about half a second after.
  public private(set) var impact = 0.0
  /// Metres a second to the right.
  private(set) var slide = 0.0
  /// Where a thumb wants the car, in metres from the middle.
  private(set) var aim = 0.0
  /// Metres a second the wind has got the car to, in this jump.
  private var drift = 0.0
  /// How far the thumb has gone to the right since the car left the platform, in metres, and whether that was meant.
  private var strayed = 0.0
  private var hasAimed = false
  private var leanSpeed = 0.0
  /// Seconds since the car was on a platform, or endless after a jump from it.
  private var sincePlatform = 0.0
  /// Seconds since a touch that has not become a jump yet.
  private var sinceTouch = Double.infinity
  /// What is left of the stillness after a part was torn off.
  private var pause = 0.0
  private var airJumpsLeft = 0
  private var jumpWasHeld = false
  private var lastPlatform = 0
  private var checkpoint = 0
  /// The platform it was on last.
  public var platform: Box { piece.map { track.below[$0] } ?? track.platforms[lastPlatform] }
  /// The biome where the car is now. All that is about the place asks here, and not the track.
  public var place: Biome { track.place(at: car.z) }
  /// None in a tunnel.
  public var weather: Weather { isInTunnel ? .clear : track.weather(at: car.z) }
  public var isInTunnel: Bool { track.tunnel?.range.contains(car.z) ?? false }
  /// Which piece of the road below it is on or was on last, until it is up again.
  private var piece: Int?
  public var isBelow: Bool { piece != nil }
  /// What the car drives on and comes to.
  public var road: [Box] {
    guard isBelow, let end = track.below.last?.end else { return track.platforms }
    return track.below + track.platforms.filter { $0.start > end }
  }
  /// Where it was on the road last.
  private var leftAt = 0.0
  private var unspent = 0.0
  /// How far the thumb went since the last step.
  private var unspentMove = 0.0
  /// How many more falls take no part.
  private var shieldsLeft = 0
  private var fallsBeforeWager = 0
  private var hopsLeft = 0
  /// Which of the pickups are gone.
  public private(set) var taken: Set<Int> = []
  private var skipsLeft = 0
  /// When it was last on the road, and not since it bounced.
  private var wasFast = false
  /// The platform it skips to.
  private var skippingTo: Int?
  /// The car has done something for the player since the last landing.
  public private(set) var isHelped = false
  /// Landings without a fall.
  private(set) var row = 0
  private let nuts: Int
  /// How many places it has been to in the run, with this one.
  private let places: Int
  public let burden: Burden?
  /// What the car has driven through on this track.
  public private(set) var phenomena: Set<Phenomenon> = []
  /// How long it has been in each of them.
  private var seconds: [Phenomenon: Double] = [:]
  /// How far the track has come, from 0 to 1. A track is as many stretches as it has ways to choose, and one more.
  public var progress: Double {
    let stretches = track.ways.count
    let from = stretches == 0 ? 0 : track.choices[stretches - 1].end
    let to = track.nextChoice?.end ?? track.length
    let share = max(0, min(1, (car.z - from) / max(1, to - from)))
    return (Double(stretches) + share) / Double(max(track.allChoices, stretches) + 1)
  }
  /// Metres on the inside of the bend it is in.
  private var inside = 0.0
  /// How fast the speed falls after the finish.
  private var brake = 0.0

  /// What has no level yet is at the first. `parts` is what is left from the track before.
  public init(
    track: Track, changes: Set<Change> = [], levels: [Change: Int] = [:], parts: Int = 4,
    nuts: Int = 0, burden: Burden? = nil, places: Int = 1
  ) {
    self.places = places
    self.parts = parts
    self.nuts = nuts
    self.burden = burden
    self.track = track
    self.changes = changes
    self.levels = levels
    for change in changes where levels[change] == nil { self.levels[change] = 1 }
    airJumpsLeft = level(.airjump)
    hopsLeft = hops
    // A flying start.
    if changes.contains(.highway) { speed = topSpeed }
    for change in Change.allCases where changes.contains(change) { start(change) }
  }

  /// What is left for the next track.
  public var kept: Set<Change> { changes.filter { $0.kind == .modifier } }
  /// The level it works at now, and 0 without it.
  public func level(_ change: Change) -> Int { change.level(in: changes, levels: levels) }
  /// The level it gets when it is taken.
  public func nextLevel(_ change: Change) -> Int { min(Change.highestLevel, (levels[change] ?? 0) + 1) }

  /// Whether it has its fourth level, and the rule that comes with it.
  private func isBest(_ change: Change) -> Bool { level(change) > Change.highestLevel }

  /// Whether a pickup is there for this car, and not taken.
  public func isThere(_ index: Int) -> Bool { track.pickups[index].toll <= level(.toll) && !taken.contains(index) }

  /// What the last way raised, if it did.
  public private(set) var raised: Change?

  /// Which modifier a way or an escape raises. No loss, and none at the highest level that is not seldom.
  private func raisable(_ number: Int) -> Change? {
    let all = Change.allCases.filter {
      changes.contains($0) && $0.kind == .modifier && !$0.isLoss && levels[$0] ?? 1 < Change.highestLevel
    }
    return all.isEmpty ? nil : all[number % all.count]
  }

  /// The way with what it gives this car.
  public func given(by way: Way) -> Way {
    var way = way
    if let raise = way.raise.flatMap(raisable) { way.change = raise }
    way.raise = nil
    return way
  }

  /// The one of the three numbers for the level it has.
  private func value(_ change: Change, _ values: [Double], without: Double) -> Double {
    let level = level(change)
    // A fourth level has a rule of its own, on top of the third.
    return level == 0 ? without : values[min(level, values.count) - 1]
  }

  private var hops: Int { level(.hopper) == 0 ? 0 : Feel.hops[level(.hopper) - 1] }
  /// Choices that are not made yet, for a car with a scout.
  public var choicesLeft: Int? { level(.scout) == 0 ? nil : track.allChoices - track.ways.count }

  /// Metres to the next choice, for one that is better.
  public var toChoice: Double? {
    level(.scout) < 2 ? nil : track.nextChoice.map { max(0, track.platforms[$0.leftPlatform].start - car.z) }
  }

  private var lost: Double { Double(max(0, Feel.parts - parts)) }
  /// Without what a bend or a boost gives.
  public var topSpeed: Double {
    Feel.topSpeed + (isOnSlope ? Feel.slopeSpeed : 0) + value(.turbo, Feel.turboSpeed, without: 0) + value(.unlimited, Feel.unlimitedSpeed, without: 0)
      + abs(wind) * value(.sail, Feel.sailSpeed, without: 0)
      + (weather.contains(.rain) ? value(.splash, Feel.rainSpeed, without: 0) : 0)
      + (weather.isEmpty ? 0 : value(.nomad, Feel.nomadSpeed, without: 0))
      + Double(min(nuts, Feel.mostHoarded) / 5) * value(.hoarder, Feel.hoarderSpeed, without: 0)
      + (parts == 1 ? value(.brink, Feel.brinkSpeed, without: 0) : 0)
      + Double(places) * value(.camper, Feel.camperSpeed, without: 0)
  }
  /// Where the speed settles. The best piston is a boost that never ends.
  private var steadySpeed: Double { topSpeed + (isBest(.piston) ? Feel.pistonBoost : 0) }
  /// Everything that works on the speed right now.
  public var speedEffects: [SpeedEffect] {
    var all: [SpeedEffect] = []
    switch sideInBend {
    case .inside: all.append(.inside)
    case .outside: all.append(.outside)
    case .middle, nil: break
    }
    if isOnSlope { all.append(.slope) }
    if speed > topSpeed + 0.5, sideInBend != .inside { all.append(.boost) }
    let working: [(Change, Bool)] = [
      (.turbo, true), (.unlimited, true), (.sail, abs(wind) > 0.5), (.splash, level(.splash) > 1 && weather.contains(.rain)),
      (.nomad, !weather.isEmpty), (.hoarder, nuts >= 5), (.brink, parts == 1), (.paper, speed < topSpeed),
      (.camper, true),
    ]
    return all + working.filter { $0.1 && level($0.0) > 0 }.map { .change($0.0) }
  }

  /// How much of the biggest boost the car has now, from 0 to 1.
  public var boosted: Double { max(0, min(1, (speed - topSpeed) / Feel.mostBoost)) }
  /// How much of what a bend must be driven on the inside for its boost is done, from 0 to 1.
  public var bendShare: Double {
    guard inside > 0, let bend = track.bends.last(where: { $0.start < car.z }) else { return 0 }
    return min(1, inside / (bend.length / 2))
  }

  private var bendSpeed: Double { value(.spoiler, Feel.spoilerSpeed, without: Feel.bendSpeed) }
  private var jumpSpeed: Double {
    Feel.jump + Feel.jumpGain * lost + value(.tripod, Feel.tripodJump, without: 0)
      + value(.springs, Feel.springsJump, without: 0) + value(.ramp, Feel.rampJump, without: 0)
  }
  private var acceleration: Double {
    Feel.acceleration * value(.paper, Feel.paperAcceleration, without: 1)
  }

  /// How strong the weather is, from 0 to 1.
  public func strength(of weather: Weather, on way: Track? = nil) -> Double {
    // Of another way it is what is there right after the choice.
    let there = way.map { $0.weather(at: $0.choices[$0.ways.count - 1].end) } ?? self.weather
    return there.contains(weather) ? 1 : 0
  }
  /// How much of the road is hidden, from 0 to 1.
  public var dust: Double { max(dust(on: nil), isInFog ? Feel.fogHides * value(.lamps, Feel.lampsDust, without: 1) : 0) }
  public var isInFog: Bool { track.fog.contains { $0.contains(car.z) } }
  public var isOnSlope: Bool { track.slopes.contains { $0.contains(car.z) } }
  /// The side in the morning shade is icy, on a platform with room to drive beside it.
  public var isOnIce: Bool {
    let platform = track.platforms[lastPlatform]
    return track.isIcy(platform) && car.x < platform.centre.x - 0.3
  }
  public func dust(on way: Track?) -> Double { strength(of: .dust, on: way) * value(.lamps, Feel.lampsDust, without: 1) }
  /// How well the wheels hold sideways.
  var grip: Double {
    if isOnIce, !changes.contains(.splash) { return Feel.iceGrip }
    return changes.contains(.splash) || place == .roofs ? Feel.grip : Feel.grip + (Feel.rainGrip - Feel.grip) * strength(of: .rain)
  }
  var lift: Double { place == .desert ? Feel.heatLift : track.warm.contains(lastPlatform) ? Feel.warmLift : 0 }

  /// How the wind pushes in the next jump, or in this one: metres a second to the right.
  public var wind: Double { wind(from: lastPlatform) }
  /// The hardest it blows on the part of the track that is known.
  public var strongestWind: Double {
    track.platforms.indices.map { wind(from: $0) }.max { abs($0) < abs($1) } ?? 0
  }

  /// The same in the jump from another platform.
  public func wind(from platform: Int) -> Double {
    guard track.winds.indices.contains(platform) else { return 0 }
    // It is still down in the fog.
    if track.platforms.indices.contains(platform), track.fog.contains(where: { $0.contains(track.platforms[platform].end) }) { return 0 }
    let isWindy = track.weather(at: track.platforms[platform].end).contains(.windy)
    let wind = track.winds[platform] * track.place(at: track.platforms[platform].end).wind * value(.paper, Feel.paperWind, without: 1)
      * (isWindy ? Feel.windyWind : 1) * (burden == .crosswind ? Feel.crosswind : 1)
    // The car can always steer against it, and still cross to the next platform.
    let most = min(isWindy || burden == .crosswind ? Feel.strongestWindy : Feel.strongestWind, Feel.sideSpeed * turning - Feel.leastAcross)
    return max(-most, min(most, wind))
  }

  /// How much of the wind that moves the car. Better steering holds against it.
  var push: Double { wind / value(.steering, Feel.steeringTurning, without: 1) }

  /// How well the car turns. 1 is a whole one without better tyres.
  public var turning: Double {
    max(
      Feel.leastTurning,
      (1 - Feel.sideLoss * lost) * value(.tripod, Feel.tripodTurning, without: 1)
        * value(.steering, Feel.steeringTurning, without: 1) * (burden == .trailer ? Feel.trailerTurning : 1))
  }
  /// How high one jump is, in metres.
  public var jumpHeight: Double { jumpSpeed * jumpSpeed / (2 * Feel.gravity) }

  private var times: Int { level(.echo) == 0 ? 1 : Feel.echoTimes[level(.echo) - 1] }
  /// How much speed a boost of this size gives in all.
  private func boost(_ size: Double, row: Int) -> Double {
    min(
      Feel.mostBoost,
      size * (1 + (isBest(.scrap) ? Double(Feel.parts - 1) : lost) * value(.scrap, Feel.scrapGain, without: 0))
        * (1 + Double(min(row, Feel.longestStreak)) * value(.streak, Feel.streakGain, without: 0))
        * Double(times))
  }

  /// All that works on boosts happens here. A bend has already given its speed, so its size is 0.
  private mutating func boost(by size: Double) {
    speed = max(speed, min(topSpeed + Feel.mostBoost, speed + boost(size, row: row)))
    let before = tally.boosts
    tally.boosts += times
    if level(.dynamo) > 0 {
      let each = Feel.dynamoBoosts[level(.dynamo) - 1]
      if tally.boosts / each > before / each, parts < Feel.parts, tally.mended < Feel.mostMended {
        parts += 1
        tally.mended += 1
      }
    }
  }

  /// What it can do for a hard way, with all its jumps and as it is now.
  var reach: Track.Reach {
    let again = Double(level(.airjump)) * (changes.contains(.tripod) ? Feel.tripodAirJump : Feel.airJump)
    let glide = value(.wings, Feel.glideGravity, without: 1) * (level(.wings) > 0 && changes.contains(.paper) ? Feel.paperGlide : 1)
    var ride = Ride()
    // Faster and higher than it is, for what it can get or lose on the way.
    (ride.top, ride.jump, ride.bend, ride.loss) = (steadySpeed + 2, jumpSpeed + 1.2, bendSpeed, value(.spoiler, Feel.spoilerLoss, without: Feel.bendLoss))
    ride.glide = Feel.airTime(lift: 1 - glide)
    if level(.piston) > 0, !isBest(.piston) { (ride.landing, ride.isEach) = (boost(Feel.pistonBoost, row: Feel.longestStreak), Feel.pistonLandings[level(.piston) - 1] == 1) }
    if level(.rocket) > 0 { ride.landing = max(ride.landing, boost(value(.rocket, Feel.rocketBoost, without: 0), row: Feel.longestStreak) / 2) }
    var reach = Track.Reach(
      up: jumpHeight + again * again / (2 * Feel.gravity) / max(1, Double(level(.airjump))),
      across: topSpeed * (jumpSpeed + again) * 2 / Feel.gravity * Feel.airTime(lift: 1 - glide))
    reach.ride = ride
    return reach
  }

  /// How much further one jump goes than with a new car, on level ground and at top speed.
  var extraReach: Double {
    // What is left of a boost at the next edge, or what it gives for half of a jump.
    let landing = max(steadySpeed - topSpeed, boost(level(.piston) > 0 ? Feel.pistonBoost : 0, row: Feel.longestStreak) - 2)
    let air = boost(value(.rocket, Feel.rocketBoost, without: 0), row: Feel.longestStreak) / 2
    let speed = topSpeed + min(Feel.mostBoost, landing + air) + (parts > 1 ? value(.brink, Feel.brinkSpeed, without: 0) : 0)
    return max(0, (speed * jumpSpeed - Feel.topSpeed * Feel.jump) * 2 / Feel.gravity)
  }

  /// Runs whole steps, and keeps what is left of the time for the next call.
  public mutating func advance(by seconds: Double, input: Input) {
    guard status != .over else { return }
    unspent += seconds
    unspentMove += input.moved ?? 0
    var input = input
    // The margin is for rounding, so that 0.5 seconds is 60 steps.
    while unspent > Self.step - 1e-9, status != .over {
      unspent -= Self.step
      if input.moved != nil { (input.moved, unspentMove) = (unspentMove, 0) }
      if status == .finished { rollOut() } else { step(input) }
    }
  }

  /// Past the finish the car lands, brakes and stops.
  public var isStopped: Bool { status == .over || (status == .finished && speed == 0) }

  private mutating func rollOut() {
    let time = Self.step
    speed = max(0, speed - brake * time)
    car.z += speed * time
    impact = max(0, impact - 30 * time)
    lean -= lean * 6 * time
    guard !isOnPlatform, let last = track.platforms.last else { return }
    climb -= Feel.gravity * time
    car.y += climb * time
    guard climb < 0, car.y <= last.top else { return }
    impact = -climb
    rest(on: last)
  }

  /// Where the car steers by itself when it would land too near a side, and whether it would have missed.
  private var homing: (steer: Double, isRescue: Bool)? {
    let ahead = road.filter { $0.start > platform.start && $0.end > car.z }
    // Beside each other at a choice: the nearest to the side, also when the hard one begins further away.
    let nearest = ahead.map(\.start).min()
    let hard = track.nextChoice?.middlePlatform.map { track.platforms[$0] }
    let isAtChoice = track.nextChoice.map { track.platforms[$0.leftPlatform].start == nearest } ?? false
    guard !isOnPlatform, changes.contains(.homing),
      let next = ahead.filter({ $0.start == nearest || (isAtChoice && $0 == hard) }).min(by: { abs($0.centre.x - car.x) < abs($1.centre.x - car.x) })
    else { return nil }
    let room = next.size.x / 2 - 0.5
    let slidesTo = car.x + slide / Feel.gripInAir
    let wanted = max(next.centre.x - room, min(next.centre.x + room, slidesTo))
    guard wanted != slidesTo else { return nil }
    let most = value(.homing, Feel.homingSteer, without: 0)
    let steer = max(-most, min(most, ((wanted - slidesTo) * 5 - push / 10) / turning))
    return (steer, abs(slidesTo - next.centre.x) > next.size.x / 2)
  }

  /// Moves the aim with the thumb, and with the wind in the air. False when there is no thumb.
  private mutating func follow(_ moved: Double?, for time: Double) -> Bool {
    guard let moved else {
      aim = car.x
      return false
    }
    if isOnPlatform { (drift, strayed, hasAimed) = (0, 0, false) } else { drift += (push - drift) * Feel.gripInAir * time }
    strayed += moved
    if abs(strayed) > Feel.leastAim { hasAimed = true }
    aim = max(car.x - Feel.mostAhead, min(car.x + Feel.mostAhead, aim + moved + drift * time))
    return true
  }

  private var steerToAim: Double {
    (aim - car.x - slide / (isOnPlatform ? grip : Feel.gripInAir)) * 5 / turning
  }

  private mutating func step(_ input: Input) {
    let time = Self.step

    if input.jump, !jumpWasHeld { sinceTouch = 0 }
    jumpWasHeld = input.jump
    if pause > 0 {
      pause -= time
      return
    }
    if sinceTouch <= Feel.earlyTouch, skippingTo == nil {
      if sincePlatform <= Feel.lateTouch {
        jump(at: jumpSpeed)
      } else if airJumpsLeft > 0 {
        jump(at: changes.contains(.tripod) ? Feel.tripodAirJump : Feel.airJump)
        airJumpsLeft -= 1
        if changes.contains(.rocket) { boost(by: value(.rocket, Feel.rocketBoost, without: 0)) }
      }
    }
    // The last moment a touch would have counted, after the end of a platform and not beside it.
    if hopsLeft > 0, !isOnPlatform, sincePlatform <= Feel.lateTouch, sincePlatform + time > Feel.lateTouch,
      car.z > platform.end, road.contains(where: { $0.start > car.z })
    {
      jump(at: jumpSpeed)
      hopsLeft -= 1
      isHelped = true
    }
    sinceTouch += time
    sincePlatform += time

    let side = sideInBend
    switch side {
    case .inside where speed >= topSpeed && speed <= topSpeed + bendSpeed:
      speed = min(topSpeed + bendSpeed, speed + Feel.bendGain * time)
    case .outside where speed > Feel.outsideSpeed:
      speed = max(Feel.outsideSpeed, speed - Feel.outsideLoss * time)
    case .outside:
      speed = min(Feel.outsideSpeed, speed + acceleration * time)
    default:
      speed =
        speed > steadySpeed
        ? max(steadySpeed, speed - value(.spoiler, Feel.spoilerLoss, without: Feel.bendLoss) * time)
        : min(steadySpeed, speed + acceleration * time)
    }
    var gravity = Feel.gravity * (climb > 0 ? Feel.risingGravity : Feel.fallingGravity)
    if input.jump || input.glide, climb < 0, !isOnPlatform, skippingTo == nil, changes.contains(.wings) {
      gravity =
        Feel.gravity
        * value(.wings, Feel.glideGravity, without: 1)
        * (changes.contains(.paper) ? Feel.paperGlide : 1)
    }
    if climb < 0 { gravity *= 1 - lift }
    climb -= gravity * time
    let before = car.y
    car.y += climb * time
    impact = max(0, impact - 30 * time)

    let isAiming = follow(input.moved, for: time)
    var steer = max(-1, min(1, isAiming ? steerToAim : input.steer))
    if let skippingTo {
      if isAiming { (aim, steer) = (car.x, 0) }
      let slidesTo = car.x + slide / Feel.gripInAir
      let help = ((track.platforms[skippingTo].centre.x - slidesTo) * 5 - push / 10) / turning
      steer = max(-1, min(1, help + steer * Feel.skipSteer))
    } else if isAiming ? !hasAimed : abs(steer) < 0.1, let homing {
      steer = homing.steer
      if isAiming { aim = car.x + slide / Feel.gripInAir }
      if homing.isRescue { isHelped = true }
    }
    let curvature = track.curvature(at: car.z)
    let leanTo = max(-1, min(1, steer + Feel.leanInBend * curvature))
    leanSpeed += ((leanTo - lean) * Feel.leanSpring - leanSpeed * Feel.leanRest) * time
    lean = max(-1, min(1, lean + leanSpeed * time))

    // Outwards in a bend, and with the wind in the air.
    let pushed = isOnPlatform ? -Feel.pull * curvature * speed : push
    slide +=
      (steer * Feel.sideSpeed * turning + pushed - slide)
      * (isOnPlatform ? grip : Feel.gripInAir) * time
    car.x += slide * time
    if side != nil || isOnPlatform && isInTunnel {
      // A bend has no edge to fall off, and a tunnel has walls.
      let platform = track.platforms[lastPlatform]
      let edge = platform.size.x / 2 - 0.3
      let inside = max(platform.centre.x - edge, min(platform.centre.x + edge, car.x))
      if inside != car.x { slide = 0 }
      car.x = inside
    }
    let start = car.z
    car.z += speed * time
    count(side, metres: speed * time)

    land(from: before)
    skip(from: before)
    pickUp(from: start)
    ramp(from: start)
    bounce()
    // It is not a fall while the sea throws it up again, which can be from further down when the road ahead is lower.
    // Nor right above the road below, which can be further down than that from a high platform.
    if car.y < platform.top - Feel.fallDepth, !canBounce, skippingTo == nil || climb <= 0,
      !track.below.contains(where: { isOver($0, margin: 0.5) && car.y > $0.top - 0.5 })
    {
      fall()
    }

    for phenomenon in track.phenomena {
      seconds[phenomenon, default: 0] += time
      if seconds[phenomenon]! > Feel.timeToSee { phenomena.insert(phenomenon) }
    }

    if isOnPlatform { tally.hazards = max(tally.hazards, track.hazards.reduce(0) { $0 + (car.z >= $1.end ? $1.nuts : 0) }) }
    if let end = track.hardEnd, isOnPlatform, car.z >= end { tally.isHardDone = true }
    if let choice = track.nextChoice, let side = sideTaken(at: choice) {
      track = track.taking(side)
      // The other way is gone, so a fall must not lead back to the choice.
      checkpoint = choice.platform(side)
      let way = choice[side]
      raised = way.roadType == .escape ? raisable(track.escapeRaise) : way.raise.flatMap(raisable)
      if way.roadType == .escape {
        tally.isEscaped = true
        if let raised { levels[raised] = Change.highestLevel }
      } else if let change = given(by: way).change {
        take(change)
      }
      // A way that makes the car faster also makes room for it further on.
      if Phrase.isOn { track = track.fitting(reach.ride) }
    }
    if status == .driving, track.nextChoice == nil, car.z >= track.length {
      status = .finished
      let room = (track.platforms.last?.end ?? car.z) - Feel.roomAtEnd - car.z
      brake = speed * speed / (2 * max(1, room))
    }
  }

  /// The way the car is on, once it cannot get to another.
  private func sideTaken(at choice: Choice) -> Side? {
    guard car.z >= choice.z else { return nil }
    if let middle = choice.middlePlatform {
      let platform = track.platforms[middle]
      if isOnPlatform ? lastPlatform == middle : car.y >= platform.top && isOver(platform) { return .middle }
      // In the air between them it can still land on any of them, or on none.
      if !isOnPlatform, abs(car.x) < Feel.betweenWays { return nil }
    }
    guard car.y > track.platforms[choice.leftPlatform].top - 1 else { return nil }
    return car.x < 0 ? .left : .right
  }

  /// Counts what the driving is paid for.
  private mutating func count(_ side: Third?, metres: Double) {
    if side == .inside { inside += metres }
    if side == nil, inside > 0 {
      // The bend that just ended, or the one it jumped from.
      if let bend = track.bends.last(where: { $0.start < car.z }), inside >= bend.length / 2 {
        boost(by: 0)
      }
      inside = 0
    }
  }

  private mutating func jump(at speed: Double) {
    climb = speed * Feel.risingGravity.squareRoot()
    isOnPlatform = false
    sincePlatform = .infinity
    sinceTouch = .infinity
  }

  private mutating func take(_ change: Change) {
    levels[change] = nextLevel(change)
    changes.insert(change)
    start(change)
  }

  /// What a consumable does at once, on the way or at the start of a track.
  private mutating func start(_ change: Change) {
    let level = level(change)
    switch change {
    case .garage: parts += level
    case .towing: shieldsLeft = level
    case .highway: boost(by: Feel.highwayBoost[level - 1])
    case .circuit: fallsBeforeWager = tally.falls
    default: break
    }
  }

  /// Whether the car has `circuit` and has not fallen since.
  public var isWagerKept: Bool { changes.contains(.circuit) && tally.falls == fallsBeforeWager }

  /// Where a pickup is seen. One that will be taken from further away comes to the car.
  public func place(of index: Int) -> SIMD3<Double> {
    let place = track.pickups[index].place
    let (reach, ahead) = (value(.magnet, Feel.magnetReach, without: 0), place.z - car.z)
    guard reach > 0, ahead >= 0, ahead < Feel.magnetAhead, abs(car.x - place.x) < 1.1 + reach, abs(car.y - place.y) < 2.5 + reach
    else { return place }
    let share = (1 - ahead / Feel.magnetAhead) * (1 - ahead / Feel.magnetAhead)
    return [place.x + (car.x - place.x) * share, place.y + (car.y - place.y) * share, place.z]
  }

  /// What the car goes through is taken. Those at an edge have to be driven over, and the others can be a jump.
  private mutating func pickUp(from start: Double) {
    for (index, pickup) in track.pickups.enumerated()
    where pickup.place.z > start && pickup.place.z <= car.z && isThere(index) {
      let (aside, up) = (abs(car.x - pickup.place.x), car.y - pickup.place.y)
      let more = value(.magnet, Feel.magnetReach, without: 0)
      switch pickup.kind {
      case .nut:
        guard aside < 1.4 + more, up > -2.5 - more, up < 4 + more else { continue }
        tally.nuts += 1
      case .times:
        guard aside < 1.1 + more, up > -0.3, up < 0.5 + more else { continue }
        tally.times = min(Feel.mostTimes, tally.times + Feel.moreTimes * (isBest(.toll) ? 2 : 1))
        tally.mostTimes = max(tally.mostTimes, tally.times)
      }
      taken.insert(index)
    }
  }

  /// Takes a part, unless something else on the car takes the fall.
  private mutating func fall() {
    tally.falls += 1
    if !isBest(.streak) { row = 0 }
    (skippingTo, skipsLeft) = (nil, 0)
    if shieldsLeft > 0 {
      shieldsLeft -= 1
      if shieldsLeft == 0 { changes.remove(.towing) }
      putBack()
    } else {
      tally.times = min(tally.times, value(.priority, Feel.priorityTimes, without: Feel.firstTimes))
      parts = max(0, parts - (burden == .fragile ? 2 : 1))
      guard parts > 0 else {
        status = .over
        return
      }
      putBack()
      pause = Feel.tearPause
    }
  }

  private enum Third {
    case inside, middle, outside
  }

  /// Which third of the platform the car is on in a bend, and nothing when it is not in one.
  private var sideInBend: Third? {
    let curvature = track.curvature(at: car.z)
    guard isOnPlatform, curvature != 0 else { return nil }
    let platform = track.platforms[lastPlatform]
    let inwards = (car.x - platform.centre.x) * (curvature > 0 ? 1 : -1)
    if inwards > platform.size.x / 6 || isBest(.spoiler) { return .inside }
    return inwards < -platform.size.x / 6 ? .outside : .middle
  }

  /// Puts the car at the start of a platform, for a picture of it there and for the tests.
  public mutating func place(on platform: Int) {
    checkpoint = platform
    putBack()
  }

  private mutating func land(from before: Double) {
    let wasInAir = !isOnPlatform
    isOnPlatform = false
    let count = track.platforms.count
    for (index, platform) in (track.below.isEmpty ? track.platforms : track.platforms + track.below).enumerated() where car.y <= platform.top {
      let help = wasInAir && before >= platform.top ? value(.shoulder, Feel.shoulderHelp, without: Feel.landingHelp) : 0
      guard isOver(platform, margin: help) else { continue }
      if before >= platform.top {
        guard climb <= 0 else { continue }
      } else if car.y > platform.top - platform.size.y - 1, !(isBelow && index < count && platform.start < track.below.last!.end) {
        // The front of a platform: the car gets up, but loses speed. From below it can come up beside one, which is no front.
        speed = min(speed, Feel.speedAfterEdge)
      } else {
        continue
      }
      if wasInAir {
        impact = max(impact, -climb)
        slide *= Feel.sideAfterLanding
        if !isHelped {
          row += 1
          if level(.piston) > 0, row.isMultiple(of: Feel.pistonLandings[level(.piston) - 1]) { boost(by: Feel.pistonBoost) }
        }
        if !isOver(platform) {
          car.x = platform.centre.x + (car.x > platform.centre.x ? 0.5 : -0.5) * platform.size.x
          slide = 0
        }
      }
      rest(on: platform)
      if wasInAir, sideInBend == nil {
        // The thumb was where the car had to go against the wind, and that can be beside the road now.
        let edge = max(0, platform.size.x / 2 - Feel.landedAside)
        aim = max(platform.centre.x - edge, min(platform.centre.x + edge, aim))
      }
      guard index < count else {
        piece = index - count
        continue
      }
      (lastPlatform, piece) = (index, nil)
      if platform.size.z >= Feel.checkpointLength, track.phrases[index] != .islands {
        checkpoint = index
        hopsLeft = hops
      }
    }
  }

  /// Begins when the car comes down behind a platform that it flew over, and goes on from platform to platform.
  private mutating func skip(from before: Double) {
    if skippingTo != nil {
      guard isOnPlatform else { return }
      skippingTo = nil
    } else {
      guard !isOnPlatform, climb < 0, speed >= (changes.contains(.waterski) ? Feel.waterskiSpeed : Feel.skipSpeed),
        track.platforms.contains(where: {
          $0.start >= platform.end && $0.end < car.z && before >= $0.top && car.y < $0.top
            && abs(car.x - $0.centre.x) < $0.size.x / 2 + 1
        })
      else { return }
      skipsLeft = level(.waterski) == 0 ? Feel.skips : Feel.waterskiSkips[level(.waterski) - 1]
    }
    // It has to be driven to a choice.
    let isAtChoice = isOnPlatform && track.nextChoice?.approach == lastPlatform
    guard skipsLeft > 0, !isAtChoice, let next = nextPlatform else {
      skipsLeft = 0
      return
    }
    skipsLeft -= 1
    tally.skips += 1
    boost(by: Feel.skipBoost)
    throwCar(to: next)
  }

  /// The nearest that begins further ahead.
  private var nextPlatform: Int? {
    func away(_ index: Int) -> (Double, Double) { (track.platforms[index].start, abs(track.platforms[index].centre.x - car.x)) }
    return track.platforms.indices.filter { track.platforms[$0].start > car.z }.min { away($0) < away($1) }
  }

  /// The road below ends with one that sends every car up again, also one that is in the air there.
  private mutating func ramp(from before: Double) {
    guard isBelow, skippingTo == nil, let last = track.below.last, let next = nextPlatform else { return }
    let edge = last.end - Feel.ramp
    guard before < edge, car.z >= edge, car.y > last.top - 1, abs(car.x - last.centre.x) < last.size.x / 2 + 1 else { return }
    throwCar(to: next, at: min(track.platforms[next].centre.z, track.platforms[next].start + Feel.rampLanding))
    let up = track.platforms[next]
    // Over the front of it, also for a car that is there at once.
    let time = max(0.1, (up.start - car.z) / speed)
    climb = max(climb, (up.top + 0.5 - car.y) / time + Feel.gravity * Feel.risingGravity * time / 2)
    // And long enough to get over it from the side, for a car that turns slowly in the air, also against the wind.
    let far = (abs(up.centre.x - car.x) - up.size.x / 2 + 1) / max(3, Feel.sideSpeed * turning - abs(wind)) + 0.15
    while climb < 45, airTime(climbing: climb, rise: up.top - car.y) < far { climb += 0.5 }
  }

  /// Seconds until it is down on something so much higher.
  private func airTime(climbing: Double, rise: Double) -> Double {
    let height = climbing * climbing / (2 * Feel.gravity * Feel.risingGravity)
    return climbing / (Feel.gravity * Feel.risingGravity)
      + (2 * max(0, height - rise) / (Feel.gravity * Feel.fallingGravity * (1 - lift))).squareRoot()
  }

  /// At sea a car that left the road as fast as one that skips gets one more chance.
  private var canBounce: Bool { place == .sea && !isOnPlatform && wasFast && nextPlatform != nil }

  private mutating func bounce() {
    if isOnPlatform { wasFast = speed >= Feel.skipSpeed }
    guard canBounce, climb < 0, car.y <= track.lowest(near: car.z) - Track.sea, let next = nextPlatform else { return }
    tally.bounces += 1
    wasFast = false
    throwCar(to: next)
  }

  private mutating func throwCar(to next: Int, at z: Double? = nil) {
    skippingTo = next
    impact = max(impact, 7)
    climb = climbing(to: track.platforms[next], at: z ?? track.platforms[next].centre.z)
    isOnPlatform = false
    (sincePlatform, sinceTouch) = (.infinity, .infinity)
    isHelped = true
  }

  /// How fast it has to go upwards to come down on a platform, that far along the track.
  private func climbing(to platform: Box, at z: Double) -> Double {
    var (left, speed, time) = (z - car.z, speed, 0.0)
    while left > 0 {
      left -= speed * Self.step
      time += Self.step
      speed = max(topSpeed, speed - value(.spoiler, Feel.spoilerLoss, without: Feel.bendLoss) * Self.step)
    }
    let rise = platform.top - car.y
    var (low, high) = (max(0, rise), 200.0)
    for _ in 0..<30 {
      let height = (low + high) / 2
      let up = (2 * height / (Feel.gravity * Feel.risingGravity)).squareRoot()
      let down = (2 * (height - rise) / (Feel.gravity * Feel.fallingGravity * (1 - lift))).squareRoot()
      if up + down < time { low = height } else { high = height }
    }
    return (2 * low * Feel.gravity * Feel.risingGravity).squareRoot()
  }

  private mutating func rest(on box: Box) {
    tally.jump = max(tally.jump, car.z - leftAt)
    leftAt = car.z
    car.y = box.top
    climb = 0
    isOnPlatform = true
    sincePlatform = 0
    isHelped = false
    airJumpsLeft = level(.airjump)
  }

  private mutating func putBack() {
    piece = nil
    lastPlatform = checkpoint
    let platform = track.platforms[checkpoint]
    car = [platform.centre.x, platform.top, max(platform.start + 1, 0)]
    speed = 0
    slide = 0
    aim = car.x
    hopsLeft = hops
    // To be put back is not a jump.
    leftAt = car.z
    rest(on: platform)
  }

  private func isOver(_ box: Box, margin: Double = 0) -> Bool {
    abs(box.centre.x - car.x) <= box.size.x / 2 + margin && car.z >= box.start && car.z <= box.end
  }
}
