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
  static let monsterHelp = 0.6
  /// How much faster upwards the car jumps for each lost part.
  static let jumpGain = 1.0
  /// A jump in the air, and the same with `tripod`.
  static let airJump = 12.0
  static let tripodAirJump = 15.0
  static let gravity = 40.0

  // What each level of a change is, from the first to the third.
  static let tripodTurning = [0.75, 0.7, 0.65]
  static let tripodJump = [2.0, 2.7, 3.4]
  static let turboSpeed = [1.5, 2.5, 3.5]
  static let steeringTurning = [1.2, 1.3, 1.4]
  static let springsJump = [1.2, 2, 2.8]
  /// What is left of `gravity` on the way down with `wings`.
  static let glideGravity = [0.6, 0.5, 0.42]
  static let spoilerSpeed = [9.0, 10.5, 12]
  static let spoilerLoss = [2.5, 2, 1.5]
  /// In all weather except clear. It also gives a nut for each kind on a track and for each level.
  static let splashSpeed = [1.0, 2, 3]
  /// What is left of the dust.
  static let lampsDust = [0.8, 0.6, 0.35]
  /// Metres that the light on the road reaches in the dark, and from how far away a thing glints.
  static let lampsReach = [48.0, 62, 80]
  static let lampsGlint = [120.0, 170, 220]
  /// Metres a second ahead for each from the side.
  static let sailSpeed = [0.3, 0.45, 0.6]
  /// And the most it pushes then.
  static let sailPush = [4.5, 3.0, 2.0]

  // Boosts. All that is above top speed is lost again as after a bend. What makes one bigger is added to it, and
  // the biggest is `mostBoost` with all of it, so that nothing on the car is there for nothing.
  /// For each so many landings in a row. At the fourth level it never ends.
  static let pistonBoost = 4.0
  static let pistonLandings = [5, 3, 1, 1]
  static let rocketBoost = [2.0, 3, 4]
  static let mostBoost = 10.0
  /// How often a choice has a way that raises an upgrade.
  static let raiseShare = 0.35
  /// How much less the wind pushes for each lost part.
  static let scrapPush = [0.12, 0.18, 0.25]
  /// So many landings in a row add `streakTimes`.
  static let streakLandings = [16, 12, 8]
  static let streakTimes = 0.25
  /// So many boosts put a part back.
  static let dynamoBoosts = [15, 11, 8]
  /// And no more than this on one track.
  static let mostMended = 2
  /// How many each boost counts as.
  static let echoTimes = [2, 3, 4]
  /// How much higher the multiplier starts for each tenth nut, up to 30 of them.
  static let hoarderTimes = [0.15, 0.25, 0.35]
  static let mostHoarded = 30
  /// Seconds before an edge that the first strip is, and where the three are in that time. Nothing comes after the edge.
  static let rumbleTime = [0.3, 0.45, 0.6]
  static let rumbleStrips = [1, 0.5, 0.2]
  /// So many boosts that take the car past `skipSpeed` give a nut.
  static let radarBoosts = [12, 10, 8]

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
  /// Metres a second for each metre down in one ahead, so that the steepest gives 4.
  static let slopeSpeed = 16.0
  /// How fast a kicker throws a car up, how long and high the part that bends is, and how far over it a car can be and still be thrown.
  static let kick = 24.0
  static let kickerLong = 4.0
  static let kickerHigh = 1.1
  static let kickerReach = 5.0
  /// How wide the one is that leads to a secret way, and how often one that could does. Of all kickers it is 3 in 10.
  static let secretKicker = 3.2
  static let secretShare = 0.47
  /// How far a platform slides to each side, also at a choice, and the seconds it takes there and back.
  static let swayFar = 1.7
  static let swayAtChoice = 0.65
  static let swayTime = 5.5...7.5
  /// How much one leans, in radians, and how fast the car slides down it for each metre it is wide, so that a narrow one gives as much time.
  static let tilt = 0.14
  static let tiltPush = 0.35
  static let narrow = 2.5
  /// How much less of the rest of what makes a track hard there is for each kind after the first.
  static let kindsHelp = 0.1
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
  static func jumpLength(rise: Double, faster: Double = 0, from jump: Double = jump) -> Double {
    (topSpeed + faster) * (jump + (jump * jump - 2 * gravity * rise).squareRoot()) / gravity
  }

  /// How far from the side of a platform the thumb aims at least, right after a landing.
  static let landedAside = 1.0
  /// How far below the choice an escape is.
  static let escapeDrop = 4.0
  /// What the pay for a track is multiplied by at first, what each pickup adds, the most, and the least that what
  /// keeps the car safe can take it down to.
  static let firstTimes = 1.0
  static let moreTimes = 0.5
  static let mostTimes = 5.0
  static let leastTimes = 0.5
  /// How much lower it starts with each of them. Together they take all there is, and never more.
  static let steeringCost = 0.25
  /// And the most there can be.
  static let steeringMost = 2.0
  static let homingCost = 0.25
  /// What a jump that the car makes by itself takes.
  static let hopperCost = [0.5, 0.5, 0.25]
  /// What there has to be for `towing` to take all of it, down to the least, and not a part.
  static let towingNeeds = [2.5, 2, 1.5]
  static let soapboxTimes = 0.5
  static let busTurning = 0.8
  static let paperAcceleration = 3.0
  static let paperWind = 1.2
  /// How much more there is for each lost part.
  static let brinkTimes = [0.2, 0.3, 0.4]
  /// How much higher it starts each time the car has been to so many more places.
  static let camperTimes = 0.25
  static let camperPlaces = [4, 3, 2]
  /// How many of the platforms have one, and how many more for each level of `toll`.
  static let timesShare = 0.06
  static let tollShare = 0.015
  /// How far after a fall the part it took lies, at the least: about two and a half seconds.
  static let lostAhead = 60.0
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
  // The leap from the ledge down to the road, which nobody steers: seconds to roll to the edge and to go down on the
  // springs, how fast it goes ahead and up, and what pulls it down. And how hard it brakes when there is nobody to drive.
  static let rollTime = 0.2
  static let crouchTime = 0.12
  static let leapSpeed = 14.3
  static let leapClimb = 4.6
  static let leapGravity = 32.0
  static let arrivalBrake = 20.0
  /// How long it falls down to a new track, and how fast it does when it is seen there.
  static let dropTime = 0.55
  static let dropClimb = 14.0
  /// How hard it steers by itself in the air. 1 is as hard as the player can.
  static let homingSteer = [0.65, 0.8, 1]
  /// A car that flies over a whole platform this fast skips on, as a flat stone does on water: so many times,
  /// and with a boost each time.
  static let skipSpeed = 30.0
  static let skips = 5
  /// How much further away pickups can be, in metres, and from how far ahead they start to come.
  static let magnetReach = [1.0, 2, 3]
  static let magnetAhead = 14.0
  /// How much of the way to the car a pickup can move in a second, so that it never leaps.
  static let magnetPull = 6.0
  /// How much of what is above the start is kept after a fall, to the nearest quarter.
  static let priorityShare = [0.35, 0.5, 0.7]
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
  /// What all that the track pays is multiplied by. A fall takes it back to where it started.
  public var times = Feel.firstTimes
  /// The most that was, also when a fall took it back.
  public var mostTimes = Feel.firstTimes
  /// The longest jump that was landed, in metres.
  public var jump = 0.0
  public var boosts = 0
  /// Those that took it past the speed of a radar.
  public var fastBoosts = 0
  /// Parts that were put back on the way.
  public var mended = 0
  /// Parts found on the road.
  public var found = 0
  /// It got onto an escape.
  public var isEscaped = false
  /// Nuts from hazards that were driven to their end.
  public var hazards = 0
  /// How many times it skipped as a stone does.
  public var skips = 0
  /// How many times it bounced on the sea.
  public var bounces = 0

  /// All that came on the way, before it is multiplied. It is the player's when the track is finished.
  public var earned: Int { nuts + hazards }

  /// What an upgrade gave on the way, where it can be told apart: nuts from Radar, and `×` from Streak and Toll. A fall takes the
  /// `×` back.
  public var given: [Change: Double] = [:]
}

public enum Status: Sendable {
  case driving, finished, over
}

public struct Game: Equatable, Sendable {
  /// How long after the edge a jump still counts as one from the road.
  public static let lateTouch = Feel.lateTouch
  static let step = 1.0 / 120

  public internal(set) var track: Track
  /// The middle of the car's underside.
  public private(set) var car: SIMD3<Double> = [0, 0, 0]
  public private(set) var speed = 0.0
  public internal(set) var parts: Int
  public private(set) var status = Status.driving
  public private(set) var tally = Tally()

  public internal(set) var changes: Set<Change>
  /// How many times each has been taken in the run, up to the highest level.
  public private(set) var levels: [Change: Int]

  /// Metres a second upwards.
  public private(set) var climb = 0.0
  public private(set) var isOnPlatform = true
  /// Seconds it has been driven on this track, which is where the platforms that slide are.
  public private(set) var clock = 0.0
  /// How far it leans into a turn: from -1, left, to 1, right.
  public private(set) var lean = 0.0
  /// How hard it landed, in metres a second, and falling to 0 in about half a second after.
  public private(set) var impact = 0.0
  /// Metres a second to the right.
  public private(set) var slide = 0.0
  /// Seconds of its way down from the ledge to the road, until somebody drives.
  public private(set) var arrival: Double?
  /// It is not on the road yet, so nothing can be steered.
  public var isArriving: Bool { arrival != nil && !hasBegun }
  /// It moves although nobody drives: it leaps down from the ledge, or brakes after it.
  public var isOnItsOwn: Bool { arrival != nil && (isArriving || speed > 0) }
  /// The car has been on the road of this track.
  public private(set) var hasBegun = false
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
  public private(set) var airJumpsLeft = 0
  /// The wings carry it now.
  public private(set) var isGliding = false
  private var jumpWasHeld = false
  /// The one the car is on, or left last.
  public private(set) var lastPlatform = 0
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
  /// How many times it has come down on a platform, and how far in over the edge it did last, in metres.
  public private(set) var landings = 0
  public private(set) var landedAfter = Double.infinity
  /// How far there was to the edge when it jumped last.
  public private(set) var leftBefore = Double.infinity
  private var unspent = 0.0
  /// How far the thumb went since the last step.
  private var unspentMove = 0.0
  /// What the ways have given, for the run to keep.
  public private(set) var items: [Item] = []
  /// How many more it can take. What there is no room for stays where it is.
  private let itemRoom: Int
  /// Which of the pickups are gone.
  public private(set) var taken: Set<Int> = []
  /// How much of the way to the car each pickup has come.
  private var pulled: [Int: Double] = [:]
  private var skipsLeft = 0
  /// When it was last on the road, and not since it bounced.
  private var wasFast = false
  /// The platform it skips to.
  private var skippingTo: Int?
  /// What it has seen and done on this track, for what is achieved.
  var deeds = Deeds()
  /// The car has done something for the player since the last landing.
  public private(set) var isHelped = false
  /// Landings without a fall.
  public private(set) var row = 0
  private let nuts: Int
  /// How many places it has been to in the run, with this one.
  private let places: Int
  public let burden: Burden?
  public let model: Model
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
  public private(set) var inside = 0.0
  /// Right now it is where the bend gives speed.
  public var isInside: Bool { sideInBend == .inside }
  /// How fast the speed falls after the finish.
  private var brake = 0.0

  /// What has no level yet is at the first. `parts` is what is left from the track before.
  public init(
    track: Track, changes: Set<Change> = [], levels: [Change: Int] = [:], parts: Int = 4,
    nuts: Int = 0, burden: Burden? = nil, places: Int = 1, model: Model = .rally, room: Int = Run.held
  ) {
    itemRoom = room
    self.model = model
    self.places = places
    self.parts = parts
    self.nuts = nuts
    self.burden = burden
    self.track = track
    self.changes = changes
    self.levels = levels
    for change in changes where levels[change] == nil { self.levels[change] = 1 }
    airJumpsLeft = airJumps
    tally.times = startTimes
    for (change, times) in [(Change.hoarder, hoarded), (.brink, braved), (.camper, camped)] where times > 0 { tally.given[change] = times }
    car = [0, 0, track.start]
    // It has not jumped there, also when it does not leap down from the ledge.
    leftAt = car.z
    self.track.slide(to: 0)
  }

  /// Puts it on a ledge, at rest.
  public mutating func stand(on ledge: Ledge) {
    (car, speed, isOnPlatform) = (ledge.stand, 0, true)
    (lean, impact, climb) = (0, 0, 0)
  }

  /// Puts it where another one is, and as fast.
  public mutating func follow(_ other: Game) {
    (car, speed, isOnPlatform, status) = (other.car, other.speed, other.isOnPlatform, other.status)
    (lean, impact, climb, lastPlatform) = (other.lean, other.impact, other.climb, other.lastPlatform)
  }

  /// As if so many were picked up, for the tests.
  mutating func give(_ nuts: Int) { tally.nuts += nuts }

  /// The same car on another track, for what is seen far ahead on a way that is not chosen yet.
  public func on(_ track: Track) -> Game {
    var game = self
    game.track = track
    return game
  }

  /// Moves it there, for a picture. Nothing else about it changes.
  public mutating func put(at place: SIMD3<Double>) { car = place }

  /// Puts it in the air, in the middle of a fall.
  public mutating func drop(at place: SIMD3<Double>) { (car, speed, climb, isOnPlatform) = (place, Feel.topSpeed, -10, false) }

  /// Begins on the ledge. It tips over the edge on the front page, and else it stands and has to roll there first.
  public mutating func arrive(rolling: Bool) {
    arrival = rolling ? 0 : Feel.rollTime
    stand(on: track.before)
    if !rolling { car = track.before.tipping }
  }

  /// Begins high over the road and falls down to it, and comes to a stop where a track always begins.
  public mutating func arriveFromAbove() {
    let (time, road) = (Feel.dropTime, track.platforms[0])
    arrival = Feel.rollTime + Feel.crouchTime
    (speed, climb, isOnPlatform) = (Feel.leapSpeed, -Feel.dropClimb, false)
    (lean, impact) = (0, 0)
    car = [
      road.centre.x, road.top + Feel.dropClimb * time + Feel.leapGravity * time * time / 2,
      track.start - speed * speed / (2 * Feel.arrivalBrake) - speed * time,
    ]
  }

  /// From 0 to 1 and back, while the car goes down on its springs to leap.
  public var crouch: Double {
    guard let arrival, isArriving else { return 0 }
    let share = max(0, min(1, (arrival - Feel.rollTime) / Feel.crouchTime))
    return 4 * share * (1 - share)
  }

  /// The same as `advance` as long as nobody drives. It leaps, brakes and stands.
  public mutating func wait(by seconds: Double) {
    guard arrival != nil else { return }
    unspent += seconds
    while unspent > Self.step - 1e-9 {
      unspent -= Self.step
      arrive()
    }
  }

  private mutating func arrive() {
    guard let before = arrival else { return }
    let time = Self.step
    arrival = before + time
    if hasBegun {
      impact = max(0, impact - 30 * time)
      speed = max(0, speed - Feel.arrivalBrake * time)
      car.z += speed * time
    } else if before < Feel.rollTime {
      let share = min(1, (before + time) / Feel.rollTime)
      car = track.before.stand + (track.before.tipping - track.before.stand) * share * share
    } else if before >= Feel.rollTime + Feel.crouchTime {
      if isOnPlatform { (speed, climb, isOnPlatform) = (Feel.leapSpeed, Feel.leapClimb, false) }
      climb -= Feel.leapGravity * time
      car.z += speed * time
      car.y += climb * time
      guard climb < 0, car.y <= track.platforms[0].top else { return }
      (impact, lastPlatform, checkpoint, hasBegun, leftAt) = (-climb, 0, 0, true, car.z)
      (aim, slide) = (car.x, 0)
      rest(on: track.platforms[0])
    }
  }

  /// The level it works at now, and 0 without it.
  public func level(_ change: Change) -> Int { changes.contains(change) ? levels[change] ?? 1 : 0 }
  /// How many times it can jump in the air.
  public var airJumps: Int { level(.airjump) + (model == .buggy ? 1 : 0) }
  public var canGlide: Bool { changes.contains(.wings) || model == .paper }
  /// What is left of `gravity` while it glides.
  private var glide: Double { value(.wings, Feel.glideGravity, without: Feel.glideGravity[0]) }
  /// The level it gets when it is taken.
  public func nextLevel(_ change: Change) -> Int { min(Change.highestLevel, (levels[change] ?? 0) + 1) }

  /// Whether it has its fourth level, and the rule that comes with it.
  private func isBest(_ change: Change) -> Bool { level(change) > Change.highestLevel }

  /// Whether a pickup is there for this car, and not taken.
  public func isThere(_ index: Int) -> Bool {
    let one = track.pickups[index]
    guard one.toll <= level(.toll), !taken.contains(index) else { return false }
    switch one.kind {
    case .nut, .times, .oldCar: return true
    case .part: return parts < model.parts && index == lostPart
    }
  }
  /// Where the last fall that took a part was, on this track.
  private var lostAt: Double?
  /// The first place for what it took, further on.
  private var lostPart: Int? {
    lostAt.flatMap { at in track.pickups.firstIndex { $0.kind == .part && $0.place.z > at + Feel.lostAhead } }
  }

  /// What the last way raised, if it did.
  public private(set) var raised: Change?

  /// Which one a way raises. No loss, and none at the highest level that is not seldom.
  private func raisable(_ number: Int) -> Change? {
    let all = Change.allCases.filter {
      changes.contains($0) && !$0.isLoss && levels[$0] ?? 1 < Change.highestLevel
    }
    return all.isEmpty ? nil : all[number % all.count]
  }

  /// The way with what it gives this car.
  public func given(by way: Way) -> Way {
    var way = way
    if let raise = way.raise.flatMap(raisable) { (way.change, way.item) = (raise, nil) }
    way.raise = nil
    return way
  }

  /// The one of the three numbers for the level it has.
  private func value(_ change: Change, _ values: [Double], without: Double) -> Double {
    let level = level(change)
    // A fourth level has a rule of its own, on top of the third.
    return level == 0 ? without : values[min(level, values.count) - 1]
  }

  /// How far the light of the car reaches in the dark, in metres.
  public var lampReach: Double { value(.lamps, Feel.lampsReach, without: 0) }

  /// How much the lamps make a thing at this place along the track glint, from 0 to 1. What is found beside the road does it
  /// with all lamps, and the way in to a secret from the second level.
  public func glint(at z: Double, from needed: Int = 1) -> Double {
    let ahead = z - car.z
    guard level(.lamps) >= needed else { return 0 }
    return max(0, min(1, (value(.lamps, Feel.lampsGlint, without: 0) - ahead) / 40, (ahead + 10) / 10))
  }

  /// How much larger the signs at a choice are when they are far away, so that they are read earlier. They have their own size
  /// before the car is there.
  public func signSize(at z: Double) -> Double {
    level(.lamps) < Change.highestLevel ? 1 : 1 + 0.4 * max(0, min(1, (z - car.z - 25) / 45))
  }

  /// Where on a platform the strips are, the first one first. None where there is nothing to jump over. They are as far from
  /// the edge as the car goes at its own speed, so that a boost or a slope does not move them.
  public func strips(on platform: Box) -> [Double] {
    // One that throws the car is not jumped from.
    guard level(.rumble) > 0, track.platforms.contains(where: { $0.start > platform.end }), !track.kickers.contains(where: { track.platforms[$0.key] == platform && $0.value == platform.size.x })
    else { return [] }
    return Feel.rumbleStrips.map { platform.end - $0 * value(.rumble, Feel.rumbleTime, without: 0) * ownSpeed }
  }

  /// How many of them the car has reached, from 0 to 3, and 0 again in the air. Each one more is to be felt.
  public var rumble: Int {
    isOnPlatform ? strips(on: track.platforms[lastPlatform]).count { $0 <= car.z } : 0
  }

  /// Whether a fall now would take the multiplier and not a part.
  public var isTowed: Bool { level(.towing) > 0 && tally.times > value(.towing, Feel.towingNeeds, without: 0) - 1e-9 }
  /// How much there is of what is needed for the next that comes after so many: a boost of `piston`, a `×` of `streak` and a part
  /// of `dynamo`. From 0 to 1.
  public func share(of change: Change) -> Double {
    func of(_ levels: [Int]) -> Int { levels[max(0, min(levels.count, level(change)) - 1)] }
    let (now, each): (Int, Int)
    switch change {
    case .piston: (now, each) = (row, of(Feel.pistonLandings))
    case .streak: (now, each) = (row, of(Feel.streakLandings))
    case .dynamo: (now, each) = (tally.boosts, of(Feel.dynamoBoosts))
    default: return 0
    }
    return Double(now % each) / Double(each)
  }

  private var lost: Double { Double(max(0, model.parts - parts)) }
  /// Without what a bend or a boost gives.
  public var topSpeed: Double {
    ownSpeed + Feel.slopeSpeed * track.steepness(at: car.z) + abs(wind) * value(.sail, Feel.sailSpeed, without: 0)
      + (weather.isEmpty ? 0 : value(.splash, Feel.splashSpeed, without: 0))
  }
  /// The part of it that is the same all the way, in all weather.
  private var ownSpeed: Double {
    Feel.topSpeed + value(.turbo, Feel.turboSpeed, without: 0)
  }
  /// Where the speed settles. The best piston is a boost that never ends.
  private var steadySpeed: Double { topSpeed + (isBest(.piston) ? Feel.pistonBoost : 0) }

  /// How much of the biggest boost the car has now, from 0 to 1.
  public var boosted: Double { max(0, min(1, (speed - topSpeed) / Feel.mostBoost)) }

  private var acceleration: Double { Feel.acceleration * (model == .paper ? Feel.paperAcceleration : 1) }
  private var bendSpeed: Double { value(.spoiler, Feel.spoilerSpeed, without: Feel.bendSpeed) }
  private var jumpSpeed: Double {
    Feel.jump + Feel.jumpGain * lost + value(.tripod, Feel.tripodJump, without: 0)
      + value(.springs, Feel.springsJump, without: 0)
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
  /// How fast the platform it is on pushes it to the right.
  var tilting: Double {
    guard isOnPlatform, !isBelow, let tilt = track.tilts[lastPlatform] else { return 0 }
    return (tilt > 0 ? 1 : -1) * Feel.tiltPush * track.platforms[lastPlatform].size.x
  }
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
    let wind = track.winds[platform] * track.place(at: track.platforms[platform].end).wind * (model == .paper ? Feel.paperWind : 1)
      * (isWindy ? Feel.windyWind : 1) * (burden == .crosswind ? Feel.crosswind : 1)
    // The car can always steer against it, and still cross to the next platform.
    let most = min(isWindy || burden == .crosswind ? Feel.strongestWindy : Feel.strongestWind, Feel.sideSpeed * turning - Feel.leastAcross)
    return max(-most, min(most, wind))
  }

  /// How much of the wind that moves the car. Better steering holds against it, a sail takes what is strongest, and a wreck has less to catch it with.
  var push: Double {
    let most = value(.sail, Feel.sailPush, without: .infinity)
    return max(-most, min(most, wind / value(.steering, Feel.steeringTurning, without: 1) * (1 - value(.scrap, Feel.scrapPush, without: 0) * scrapped)))
  }

  /// How well the car turns. 1 is a whole one without better tyres.
  public var turning: Double {
    max(
      Feel.leastTurning,
      (1 - Feel.sideLoss * lost) * value(.tripod, Feel.tripodTurning, without: 1)
        * value(.steering, Feel.steeringTurning, without: 1) * (burden == .trailer ? Feel.trailerTurning : 1)
        * (model == .bus ? Feel.busTurning : 1))
  }
  /// How high one jump is, in metres.
  public var jumpHeight: Double { jumpSpeed * jumpSpeed / (2 * Feel.gravity) }

  /// The most there can be. A car that is easy to steer never gets far.
  private var mostTimes: Double { level(.steering) > 0 ? Feel.steeringMost : Feel.mostTimes }
  /// Where `tally.times` starts on this track.
  public var startTimes: Double {
    min(
      mostTimes,
      Feel.firstTimes + (model == .soapbox ? Feel.soapboxTimes : 0) - (level(.steering) > 0 ? Feel.steeringCost : 0) - (level(.homing) > 0 ? Feel.homingCost : 0)
        + hoarded + braved + camped)
  }
  /// What each of three upgrades gives before the track begins.
  private var hoarded: Double { Double(min(nuts, Feel.mostHoarded) / 10) * value(.hoarder, Feel.hoarderTimes, without: 0) }
  private var braved: Double { lost * value(.brink, Feel.brinkTimes, without: 0) }
  private var camped: Double {
    level(.camper) == 0 ? 0 : Double(places / Feel.camperPlaces[level(.camper) - 1]) * Feel.camperTimes
  }

  /// One upgrade that is a part of what the track pays.
  public struct Share: Equatable, Sendable {
    public enum Gift: Equatable, Sendable {
      case nuts(Int)
      case times(Double)
    }
    public let change: Change
    public let gift: Gift
  }

  /// Who paid for how much, with nuts first and then the most `×`. What only made something else pay more is not here, since nobody can
  /// say how much that was.
  public var shares: [Share] {
    let times = tally.given.filter { $0.key != .radar }.map { ($0.key, $0.value) }
    let nuts = Int(tally.given[.radar] ?? 0)
    return (nuts > 0 ? [Share(change: .radar, gift: .nuts(nuts))] : [])
      + times.filter { $0.1 > 0.004 }.sorted { ($0.1, $1.0.rawValue) > ($1.1, $0.0.rawValue) }.map { Share(change: $0.0, gift: .times($0.1)) }
  }

  private var times: Int { level(.echo) == 0 ? 1 : Feel.echoTimes[level(.echo) - 1] }
  /// The best scrap is as if all but one were lost.
  private var scrapped: Double { isBest(.scrap) ? Double(Feel.parts - 1) : lost }

  /// All that works on boosts happens here. A bend has already given its own speed, so its size is 0.
  private mutating func boost(by size: Double) {
    speed = max(speed, min(topSpeed + Feel.mostBoost, speed + size))
    if speed > Feel.skipSpeed {
      let before = tally.fastBoosts
      tally.fastBoosts += times
      if level(.radar) > 0 {
        let each = Feel.radarBoosts[level(.radar) - 1]
        let more = tally.fastBoosts / each - before / each
        tally.nuts += more
        if more > 0 { tally.given[.radar, default: 0] += Double(more) }
      }
    }
    let before = tally.boosts
    tally.boosts += times
    if level(.dynamo) > 0 {
      let each = Feel.dynamoBoosts[level(.dynamo) - 1]
      if tally.boosts / each > before / each, parts < model.parts, tally.mended < Feel.mostMended {
        parts += 1
        tally.mended += 1
      }
    }
  }

  /// What the platforms have to be long enough for. Weather can change before it gets there.
  var reach: Track.Reach {
    let glide = canGlide ? glide : 1
    var ride = Ride()
    // Faster and higher than it is, for what it can get or lose on the way.
    ride.top = ownSpeed + value(.splash, Feel.splashSpeed, without: 0) + value(.sail, Feel.sailSpeed, without: 0) * Feel.strongestWindy + (isBest(.piston) ? Feel.pistonBoost : 0) + 2
    (ride.jump, ride.bend, ride.loss) = (jumpSpeed + 1.2, bendSpeed, value(.spoiler, Feel.spoilerLoss, without: Feel.bendLoss))
    ride.glide = Feel.airTime(lift: 1 - glide)
    if level(.piston) > 0, !isBest(.piston) { (ride.landing, ride.isEach) = (Feel.pistonBoost, Feel.pistonLandings[level(.piston) - 1] == 1) }
    if level(.rocket) > 0 { ride.landing = max(ride.landing, value(.rocket, Feel.rocketBoost, without: 0) / 2) }
    var reach = Track.Reach()
    reach.ride = ride
    return reach
  }

  /// How much further one jump goes than with a new car, on level ground and at top speed.
  var extraReach: Double {
    // What is left of a boost at the next edge, or what it gives for half of a jump.
    let landing = max(steadySpeed - topSpeed, (level(.piston) > 0 ? Feel.pistonBoost : 0) - 2)
    let air = value(.rocket, Feel.rocketBoost, without: 0) / 2
    // What a spoiler still has of a bend when it comes to the second jump after it, about two seconds later.
    let bend = level(.spoiler) == 0 ? 0 : bendSpeed - 2 * value(.spoiler, Feel.spoilerLoss, without: 0)
    let speed = topSpeed + min(Feel.mostBoost, bend + landing + air)
    return max(0, (speed * jumpSpeed - Feel.topSpeed * Feel.jump) * 2 / Feel.gravity)
  }

  /// Runs whole steps, and keeps what is left of the time for the next call.
  public mutating func advance(by seconds: Double, input: Input) {
    guard status != .over else { return }
    unspent += seconds
    // What a thumb did before the car was on the road is not steering.
    unspentMove += isArriving ? 0 : input.moved ?? 0
    var input = input
    // The margin is for rounding, so that 0.5 seconds is 60 steps.
    while unspent > Self.step - 1e-9, status != .over {
      unspent -= Self.step
      if input.moved != nil { (input.moved, unspentMove) = (unspentMove, 0) }
      if isArriving {
        arrive()
      } else if status == .finished {
        rollOut()
      } else {
        (hasBegun, arrival) = (true, nil)
        step(input)
      }
    }
  }

  /// Between two tracks, where nobody drives. After the finish it rolls out. One that has not been driven, as when the app is opened
  /// there, stays where it is.
  public mutating func roll(by seconds: Double) { if status == .finished { advance(by: seconds, input: Input()) } }

  /// Past the finish the car lands, brakes and stops.
  public var isStopped: Bool { status == .over || (status == .finished && speed == 0) }
  /// Nothing more can happen on this track, although the car still rolls.
  public var isDone: Bool { status == .over || (status == .finished && isOnPlatform) }

  /// Stops it at once where it would have stopped.
  public mutating func stop() { while !isStopped, status == .finished { rollOut() } }

  private mutating func rollOut() {
    let time = Self.step
    speed = max(0, speed - brake * time)
    car.z += speed * time
    impact = max(0, impact - 30 * time)
    lean -= lean * 6 * time
    guard let last = track.platforms.last else { return }
    // To the middle, where it stands on the ledge.
    car.x += (last.centre.x - car.x) * 3 * time
    guard !isOnPlatform else { return }
    climb -= Feel.gravity * time
    car.y += climb * time
    guard climb < 0, car.y <= last.top else { return }
    impact = -climb
    rest(on: last)
  }

  /// Where the car steers by itself when it would land too near a side, and whether it would have missed.
  private var homing: (steer: Double, isRescue: Bool)? {
    let ahead = road.filter { $0.start > platform.start && $0.end > car.z }
    // Beside each other at a choice: the nearest to the side, also when the secret one begins further away.
    let nearest = ahead.map(\.start).min()
    let secret = track.nextChoice?.middlePlatform.map { track.platforms[$0] }
    let isAtChoice = track.nextChoice.map { track.platforms[$0.leftPlatform].start == nearest } ?? false
    guard !isOnPlatform, changes.contains(.homing),
      let next = ahead.filter({ $0.start == nearest || (isAtChoice && $0 == secret) }).min(by: { abs($0.centre.x - car.x) < abs($1.centre.x - car.x) })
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
    aim = max(car.x - Feel.mostAhead, min(car.x + Feel.mostAhead, aim + moved + (isOnPlatform ? tilting : drift) * time))
    return true
  }

  private var steerToAim: Double {
    (aim - car.x - slide / (isOnPlatform ? grip : Feel.gripInAir)) * 5 / turning
  }

  private mutating func step(_ input: Input) {
    let time = Self.step

    if let sway = track.sways[lastPlatform], isOnPlatform, !isBelow {
      // It takes the car along.
      let moved = sway.aside(at: clock + time) - sway.aside(at: clock)
      car.x += moved
      aim += moved
    }
    clock += time
    track.slide(to: clock)
    if input.jump, !jumpWasHeld { sinceTouch = 0 }
    jumpWasHeld = input.jump
    if pause > 0 {
      pause -= time
      return
    }
    if sinceTouch <= Feel.earlyTouch, skippingTo == nil {
      if sincePlatform <= Feel.lateTouch {
        leftBefore = max(0, platform.end - car.z)
        jump(at: jumpSpeed)
      } else if airJumpsLeft > 0 {
        jump(at: changes.contains(.tripod) ? Feel.tripodAirJump : Feel.airJump)
        airJumpsLeft -= 1
        if changes.contains(.rocket) { boost(by: value(.rocket, Feel.rocketBoost, without: 0)) }
      }
    }
    // The last moment a touch would have counted, after the end of a platform and not beside it.
    if level(.hopper) > 0, canGive(value(.hopper, Feel.hopperCost, without: 0)), !isOnPlatform, sincePlatform <= Feel.lateTouch, sincePlatform + time > Feel.lateTouch,
      car.z > platform.end, road.contains(where: { $0.start > car.z })
    {
      jump(at: jumpSpeed)
      tally.times -= value(.hopper, Feel.hopperCost, without: 0)
      isHelped = true
      row = 0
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
    isGliding = (input.jump || input.glide) && climb < 0 && !isOnPlatform && skippingTo == nil && canGlide
    if isGliding { gravity = Feel.gravity * glide }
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
    let pushed = isOnPlatform ? tilting - Feel.pull * curvature * speed : push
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
    pull(for: time)
    pickUp(from: start)
    ramp(from: start)
    kick(from: start)
    bounce()
    // It is not a fall while the sea throws it up again, which can be from further down when the road ahead is lower.
    // Nor right above the road below, which can be further down than that from a high platform.
    let isDown = car.y < platform.top - Feel.fallDepth && !canBounce && (skippingTo == nil || climb <= 0)
      && !track.below.contains { isOver($0, margin: 0.5) && car.y > $0.top - 0.5 }
    if isDown || isLost {
      fall()
    }

    for phenomenon in track.phenomena {
      seconds[phenomenon, default: 0] += time
      if seconds[phenomenon]! > Feel.timeToSee { phenomena.insert(phenomenon) }
    }
    look()

    if isOnPlatform { tally.hazards = max(tally.hazards, track.hazards.reduce(0) { $0 + (car.z >= $1.end ? $1.nuts : 0) }) }
    if let choice = track.nextChoice, let side = sideTaken(at: choice) {
      // The other way is gone, so a fall must not lead back to the choice.
      checkpoint = choice.platform(side)
      take(side, at: choice)
    }
    if status == .driving, track.nextChoice == nil, car.z >= track.length {
      status = .finished
      let room = (track.platforms.last?.end ?? car.z) - Ends.stop - car.z
      brake = speed * speed / (2 * max(1, room))
      finish()
    }
  }

  /// Goes on with the track after that way, and with what the way gives.
  private mutating func take(_ side: Side, at choice: Choice) {
    track = track.taking(side)
    let way = given(by: choice[side])
    if way.roadType == .escape { tally.isEscaped = true }
    deeds.kinds.formUnion(way.kinds)
    raised = way.change
    if let raised { levels[raised] = nextLevel(raised) }
    if let item = way.item, items.count < itemRoom { items.append(item) }
    // A way that makes the car faster also makes room for it further on.
    track = track.fitting(reach.ride)
    track.slide(to: clock)
  }

  /// The most nuts this car can get on the way, whichever ways it takes: every nut on the road and beside it, each
  /// hazard that is done, and what Radar gives when every platform is a boost. A car that has lost parts gets other platforms after
  /// a choice, so it is tried with as many as it can lose. Nothing that happens on the track changes it.
  public var mostNuts: Int { (1...model.parts).map { mostNuts(with: $0) }.max() ?? 0 }

  private func mostNuts(with parts: Int) -> Int {
    guard let choice = track.nextChoice else {
      let onRoad = track.pickups.count { $0.kind == .nut } * (track.notices.contains(.quarry) ? 2 : 1)
      return onRoad + track.hazards.reduce(0) { $0 + $1.nuts } + mostFromRadar
    }
    return choice.sides.map { side in
      var next = self
      next.parts = parts
      next.take(side, at: choice)
      return next.mostNuts(with: parts)
    }.max() ?? 0
  }

  /// With one landing on each platform and all its jumps in the air after it, or a skip, and every bend.
  private var mostFromRadar: Int {
    guard level(.radar) > 0 else { return 0 }
    let landing = level(.piston) == 0 ? 0 : 1 / Double(Feel.pistonLandings[level(.piston) - 1])
    let air = max(1, level(.rocket) == 0 ? 0 : airJumps)
    let boosts = Double(track.platforms.count) * (landing + Double(air)) + Double(track.bends.count)
    return Int(boosts * Double(times)) / Feel.radarBoosts[level(.radar) - 1]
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
    // One of them can be a step higher than the other.
    let side: Side = car.x < 0 ? .left : .right
    return car.y > track.platforms[choice.platform(side)].top - 1 ? side : nil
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

  /// Whether that much can be taken from what the pay is multiplied by. The margin is for rounding.
  private func canGive(_ times: Double) -> Bool { tally.times - times > Feel.leastTimes - 1e-9 }

  private mutating func jump(at speed: Double) {
    climb = speed * Feel.risingGravity.squareRoot()
    isOnPlatform = false
    sincePlatform = .infinity
    sinceTouch = .infinity
  }

  /// Where a pickup is seen. One that will be taken from further away comes to the car.
  public func place(of index: Int) -> SIMD3<Double> {
    let (place, share) = (track.pickups[index].place, pulled[index] ?? 0)
    return [place.x + (car.x - place.x) * share, place.y + (car.y - place.y) * share, place.z]
  }

  /// Moves those near the car, and those that it has left behind back again.
  private mutating func pull(for time: Double) {
    let reach = value(.magnet, Feel.magnetReach, without: 0)
    guard reach > 0 else { return }
    for (index, pickup) in track.pickups.enumerated() where abs(pickup.place.z - car.z) < Feel.magnetAhead && [.nut, .times].contains(pickup.kind) && isThere(index) {
      let (place, was) = (pickup.place, pulled[index] ?? 0)
      let ahead = place.z - car.z
      let isInReach = ahead >= 0 && abs(car.x - place.x) < 1.1 + reach && abs(car.y - place.y) < 2.5 + reach
      let share = isInReach ? (1 - ahead / Feel.magnetAhead) * (1 - ahead / Feel.magnetAhead) : 0
      pulled[index] = max(was - Feel.magnetPull * time, min(was + Feel.magnetPull * time, share))
    }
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
        tally.nuts += track.notices.contains(.quarry) ? 2 : 1
      case .times:
        guard aside < 1.1 + more, up > -0.3, up < 0.5 + more else { continue }
        let more = multiply(by: Feel.moreTimes * (isBest(.toll) ? 2 : 1) * (track.notices.contains(.viewpoint) ? 2 : 1))
        // Those that are only there with Toll are all from it, and at its best it gives half of the others.
        if pickup.toll > 0 { tally.given[.toll, default: 0] += more } else if isBest(.toll) { tally.given[.toll, default: 0] += more / 2 }
      case .oldCar:
        // It has to be driven to, so a magnet does not help. A whole car has no use for it.
        guard aside < 2, up > -0.3, up < 1.5 else { continue }
        guard parts < model.parts else {
          deeds.done.insert(.polite)
          continue
        }
        parts += 1
        tally.found += 1
        deeds.found(.donor)
      case .part:
        guard aside < 1.1, up > -0.3, up < 0.5 else { continue }
        lostAt = nil
        parts += 1
        tally.found += 1
        deeds.found(.reunion)
        deeds.ownParts += 1
      }
      taken.insert(index)
    }
  }

  /// Adds to what the pay is multiplied by, and gives how much it was.
  @discardableResult private mutating func multiply(by more: Double) -> Double {
    let before = tally.times
    tally.times = min(mostTimes, tally.times + more)
    tally.mostTimes = max(tally.mostTimes, tally.times)
    return tally.times - before
  }

  /// What one fall takes.
  private var cost: Int { burden == .fragile ? 2 : 1 }

  /// Whether nothing can save the last parts any more. It is under the road, and too low to get up on anything ahead with
  /// all the jumps and the wings it has.
  private var isLost: Bool {
    guard !isOnPlatform, climb < 0, parts <= cost, !isTowed, !canBounce, skippingTo == nil,
      car.y < platform.top - 1
    else { return false }
    let jump = changes.contains(.tripod) ? Feel.tripodAirJump : Feel.airJump
    let up = Double(airJumpsLeft) * jump * jump / (2 * Feel.gravity)
    let rises = Double(airJumpsLeft) * jump / (Feel.gravity * Feel.risingGravity.squareRoot())
    let pull = Feel.gravity * (canGlide ? glide : Feel.fallingGravity) * (1 - lift)
    // Faster than it can be, so that it is never lost too early.
    let fastest = max(speed, topSpeed) + 10
    return !(track.platforms + track.below).contains { platform in
      guard platform.end > car.z - 1 else { return false }
      let time = max(0, platform.start - car.z) / fastest
      let falls = max(0, time - rises)
      let highest = car.y + up + (airJumpsLeft > 0 ? 0 : climb * falls) - pull * falls * falls / 2
      return highest > platform.top - platform.size.y - 1
    }
  }

  /// So much of the `×` that was given on the way is left after a fall.
  private mutating func keepGiven(_ share: Double) {
    for change in [Change.streak, .toll] { tally.given[change] = tally.given[change].flatMap { share > 0 ? $0 * share : nil } }
  }

  /// Takes a part, unless something else on the car takes the fall.
  private mutating func fall() {
    tally.falls += 1
    fell()
    if !isBest(.streak) { row = 0 }
    (skippingTo, skipsLeft) = (nil, 0)
    if isTowed {
      // Nothing is left of what it started with either.
      tally.times = Feel.leastTimes
      tally.given = tally.given.filter { $0.key == .radar }
      putBack()
    } else {
      let before = lost
      parts = max(0, parts - cost)
      deeds.lost(Int(lost - before), in: place)
      // One that is still ahead stays where it is.
      if lostPart.map({ track.pickups[$0].place.z < car.z }) ?? true { lostAt = car.z }
      let brink = (lost - before) * value(.brink, Feel.brinkTimes, without: 0)
      let start = startTimes - brink
      let kept = (max(0, tally.times - start) * value(.priority, Feel.priorityShare, without: 0) * 4).rounded() / 4
      keepGiven(tally.times > start ? min(1, kept / (tally.times - start)) : 0)
      tally.times = min(mostTimes, min(tally.times, start + kept) + brink)
      if brink > 0 { tally.given[.brink, default: 0] += brink }
      guard parts > 0 else {
        end()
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
      let help = wasInAir && before >= platform.top ? (model == .monster ? Feel.monsterHelp : Feel.landingHelp) : 0
      guard isOver(platform, margin: help) else { continue }
      if before >= platform.top {
        guard climb <= 0 else { continue }
      } else if car.y > platform.top - platform.size.y - 1, !(isBelow && index < count && platform.start < track.below.last!.end) {
        // The front of a platform: the car gets up, but loses speed. From below it can come up beside one, which is no front.
        speed = min(speed, Feel.speedAfterEdge)
        if wasInAir { deeds.done.insert(.chinup) }
      } else {
        continue
      }
      if wasInAir {
        (landings, landedAfter) = (landings + 1, max(0, car.z - platform.start))
        impact = max(impact, -climb)
        slide *= Feel.sideAfterLanding
        if !isHelped {
          row += 1
          if level(.piston) > 0, row.isMultiple(of: Feel.pistonLandings[level(.piston) - 1]) { boost(by: Feel.pistonBoost) }
          if level(.streak) > 0, row.isMultiple(of: Int(value(.streak, Feel.streakLandings.map(Double.init), without: 1))) {
            tally.given[.streak, default: 0] += multiply(by: Feel.streakTimes)
          }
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
        // Down from the road above, and not from one piece to the next.
        if piece == nil { deeds.done.insert(.basement) }
        deeds.hasLandedElsewhere = true
        piece = index - count
        continue
      }
      arrive(at: index)
      (lastPlatform, piece) = (index, nil)
      if platform.size.z >= Feel.checkpointLength, track.phrases[index] != .islands {
        checkpoint = index
      }
    }
  }

  /// Begins when the car comes down behind a platform that it flew over, and goes on from platform to platform.
  private mutating func skip(from before: Double) {
    if skippingTo != nil {
      guard isOnPlatform else { return }
      skippingTo = nil
    } else {
      guard !isOnPlatform, climb < 0, speed >= Feel.skipSpeed,
        track.platforms.contains(where: {
          $0.start >= platform.end && $0.end < car.z && before >= $0.top && car.y < $0.top
            && abs(car.x - $0.centre.x) < $0.size.x / 2 + 1
        })
      else { return }
      skipsLeft = Feel.skips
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

  /// Where a platform bends up at its end it throws the car, also one that has jumped a little too early.
  private mutating func kick(from before: Double) {
    guard !isBelow, skippingTo == nil, let wide = track.kickers[lastPlatform] else { return }
    let (box, up) = (track.platforms[lastPlatform], car.y - track.platforms[lastPlatform].top)
    let edge = box.end - 0.3
    guard before < edge, car.z >= edge, up > -0.1, up < Feel.kickerReach, abs(car.x - box.centre.x) < wide / 2 + 0.3 else { return }
    leftBefore = 0
    jump(at: Feel.kick)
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
    if car.z - leftAt >= 30, place == .canyon { deeds.done.insert(.eagle) }
    leftAt = car.z
    car.y = box.top
    climb = 0
    isOnPlatform = true
    sincePlatform = 0
    isHelped = false
    airJumpsLeft = airJumps
  }

  private mutating func putBack() {
    piece = nil
    pulled = [:]
    lastPlatform = checkpoint
    let platform = track.platforms[checkpoint]
    car = [platform.centre.x, platform.top, max(platform.start + 1, 0)]
    speed = 0
    slide = 0
    aim = car.x
    // To be put back is not a jump.
    leftAt = car.z
    rest(on: platform)
  }

  private func isOver(_ box: Box, margin: Double = 0) -> Bool {
    abs(box.centre.x - car.x) <= box.size.x / 2 + margin && car.z >= box.start && car.z <= box.end
  }
}
