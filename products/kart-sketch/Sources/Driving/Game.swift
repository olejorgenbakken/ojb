/// Everything that decides how driving feels. Metres and seconds.
enum Feel {
  static let topSpeed = 24.0
  static let acceleration = 12.0
  static let sideSpeed = 10.0
  /// How fast the sideways speed follows the thumb, the wind and a bend, on snow and in the air. The
  /// sled slides on for `sideSpeed / grip` metres after the thumb is lifted.
  static let grip = 12.0
  static let gripInAir = 10.0
  /// What is left of the sideways speed when the skis bite after a jump, so that it can land on a
  /// narrow floor.
  static let sideAfterLanding = 0.5
  /// How much of the sideways speed each lost part takes.
  static let sideLoss = 0.15
  /// The sled always turns faster than the wind can push it.
  static let leastSteering = 0.6
  static let strongestWind = 5.0
  static let jump = 14.0
  /// Gravity is less on the way up and more on the way down, so the sled hangs a little and lands
  /// heavily. A jump is as high as with `gravity` all the way, and on level ground it takes as long.
  static let risingGravity = 0.8
  static let fallingGravity = 1.286
  /// A jump still counts this long after the edge, and this long before landing.
  static let lateTouch = 0.08
  static let earlyTouch = 0.12
  /// A landing that misses the side of a floor by less than this is moved in on it.
  static let landingHelp = 0.3
  /// How much faster upwards the sled jumps for each lost part.
  static let jumpGain = 1.0
  /// The second jump, in the air, and the same without a ski.
  static let secondJump = 12.0
  static let secondJumpWithoutSki = 15.0
  static let steeringWithoutSki = 0.75
  static let jumpWithoutSki = 2.0
  static let engineSpeed = 1.5
  static let tyreSteering = 1.2
  static let springJump = 1.2
  static let spoilerSpeed = 7.0
  static let spoilerLoss = 2.5
  /// Metres the storm falls back at once.
  static let headStart = 30.0
  /// What is left of `gravity` on the way down with a sail, and the same without ballast.
  static let sailGravity = 0.6
  static let sailGravityWithoutBallast = 0.4
  static let gravity = 40.0
  static let speedAfterEdge = 8.0
  /// The sled is put back on the last floor that is at least this long, so it can get up to speed.
  static let checkpointLength = 40.0
  /// How fast a bend pulls the sled outwards, for each metre a second and for how sharp it is.
  static let pull = 5.0
  /// The most speed the inside of a bend gives, how fast it comes, and how fast it goes again.
  static let extraSpeed = 5.0
  static let extraGain = 5.0
  static let extraLoss = 4.5
  /// What the speed falls to on the outside of a bend, and how fast.
  static let outsideSpeed = 18.0
  static let outsideLoss = 10.0
  /// How stiffly the lean follows, and how soon it comes to rest. It swings a little past.
  static let leanSpring = 120.0
  static let leanRest = 13.0
  /// How much a bend leans the sled, for how sharp it is.
  static let leanInBend = 14.0
  static let fallDepth = 10.0
  static let avalancheSpeed = 23.0
  static let lead = 30.0
  static let parts = 4
  /// How long everything stands still when a part is torn off.
  static let tearPause = 0.08
}

public struct Input: Equatable, Sendable {
  /// From -1, left, to 1, right.
  public var steer: Double
  public var jump: Bool

  public init(steer: Double = 0, jump: Bool = false) {
    self.steer = steer
    self.jump = jump
  }
}

public enum Status: Sendable {
  case driving, finished, over
}

public struct Game: Equatable, Sendable {
  private static let step = 1.0 / 120

  public private(set) var track: Track
  /// The middle of the sled's underside.
  public private(set) var sled: SIMD3<Double> = [0, 0, 0]
  public private(set) var speed = 0.0
  public private(set) var parts = Feel.parts
  /// How far along the track the avalanche is. It can be moved, to see it up close in a picture.
  public var avalanche = -Feel.lead
  public private(set) var status = Status.driving

  /// What it has now, both for the run and for this track.
  public internal(set) var changes: Set<Change>

  /// Metres a second upwards.
  public private(set) var climb = 0.0
  public private(set) var isOnFloor = true
  /// How far it leans into a turn: from -1, left, to 1, right.
  public private(set) var lean = 0.0
  /// How hard it landed, in metres a second, and falling to 0 in about half a second after.
  public private(set) var impact = 0.0
  /// Metres a second to the right.
  private(set) var drift = 0.0
  private var leanSpeed = 0.0
  /// Seconds since the sled was on a floor, or endless after a jump from it.
  private var sinceFloor = 0.0
  /// Seconds since a touch that has not become a jump yet.
  private var sinceTouch = Double.infinity
  /// What is left of the stillness after a part was torn off.
  private var pause = 0.0
  private var secondJumpIsLeft = false
  private var jumpWasHeld = false
  private var lastFloor = 0
  private var checkpoint = 0
  private var unspent = 0.0
  private var hasRiddenStorm = false

  public init(track: Track, changes: Set<Change> = []) {
    self.track = track
    self.changes = changes
  }

  /// What is left for the next track.
  public var kept: Set<Change> { changes.filter { $0.kind == .modifier } }

  private var lost: Double { Double(max(0, Feel.parts - parts)) }
  /// Without what a bend gives.
  var topSpeed: Double { Feel.topSpeed + (changes.contains(.engine) ? Feel.engineSpeed : 0) }
  private var extraSpeed: Double { changes.contains(.spoiler) ? Feel.spoilerSpeed : Feel.extraSpeed }
  private var jumpSpeed: Double {
    Feel.jump + Feel.jumpGain * lost + (changes.contains(.noSki) ? Feel.jumpWithoutSki : 0)
      + (changes.contains(.springs) ? Feel.springJump : 0)
  }
  private var acceleration: Double {
    Feel.acceleration * (changes.contains(.noBallast) ? 2 : 1)
  }

  /// How the wind pushes in the next jump, or in this one: metres a second to the right.
  public var wind: Double {
    guard track.winds.indices.contains(lastFloor), !changes.contains(.calm) else { return 0 }
    let wind = track.winds[lastFloor] * (changes.contains(.noBallast) ? 2 : 1)
    return max(-Feel.strongestWind, min(Feel.strongestWind, wind))
  }

  /// How well the sled turns. 1 is a whole one without better tyres.
  public var steering: Double {
    max(
      Feel.leastSteering,
      (1 - Feel.sideLoss * lost) * (changes.contains(.noSki) ? Feel.steeringWithoutSki : 1)
        * (changes.contains(.tyres) ? Feel.tyreSteering : 1))
  }
  /// How high one jump is, in metres.
  public var jumpHeight: Double { jumpSpeed * jumpSpeed / (2 * Feel.gravity) }

  /// Runs whole steps, and keeps what is left of the time for the next call.
  public mutating func advance(by seconds: Double, input: Input) {
    guard status == .driving else { return }
    unspent += seconds
    // The margin is for rounding, so that 0.5 seconds is 60 steps.
    while unspent > Self.step - 1e-9, status == .driving {
      unspent -= Self.step
      step(input)
    }
  }

  private mutating func step(_ input: Input) {
    let time = Self.step

    if input.jump, !jumpWasHeld { sinceTouch = 0 }
    jumpWasHeld = input.jump
    if pause > 0 {
      pause -= time
      return
    }
    if sinceTouch <= Feel.earlyTouch {
      if sinceFloor <= Feel.lateTouch {
        jump(at: jumpSpeed)
      } else if changes.contains(.feather), secondJumpIsLeft {
        jump(at: changes.contains(.noSki) ? Feel.secondJumpWithoutSki : Feel.secondJump)
        secondJumpIsLeft = false
      }
    }
    sinceTouch += time
    sinceFloor += time

    let side = sideInBend
    switch side {
    case .inside where speed >= topSpeed:
      speed = min(topSpeed + extraSpeed, speed + Feel.extraGain * time)
    case .outside where speed > Feel.outsideSpeed:
      speed = max(Feel.outsideSpeed, speed - Feel.outsideLoss * time)
    case .outside:
      speed = min(Feel.outsideSpeed, speed + acceleration * time)
    default:
      speed =
        speed > topSpeed
        ? max(topSpeed, speed - (changes.contains(.spoiler) ? Feel.spoilerLoss : Feel.extraLoss) * time)
        : min(topSpeed, speed + acceleration * time)
    }
    var gravity = Feel.gravity * (climb > 0 ? Feel.risingGravity : Feel.fallingGravity)
    if input.jump, climb < 0, !isOnFloor, changes.contains(.sail) {
      gravity =
        Feel.gravity
        * (changes.contains(.noBallast) ? Feel.sailGravityWithoutBallast : Feel.sailGravity)
    }
    climb -= gravity * time
    let before = sled.y
    sled.y += climb * time
    impact = max(0, impact - 30 * time)

    let steer = max(-1, min(1, input.steer))
    let curvature = track.curvature(at: sled.z)
    let leanTo = max(-1, min(1, steer + Feel.leanInBend * curvature))
    leanSpeed += ((leanTo - lean) * Feel.leanSpring - leanSpeed * Feel.leanRest) * time
    lean = max(-1, min(1, lean + leanSpeed * time))

    // Outwards in a bend, and with the wind in the air.
    let pushed = isOnFloor ? -Feel.pull * curvature * speed : wind
    drift +=
      (steer * Feel.sideSpeed * steering + pushed - drift)
      * (isOnFloor ? Feel.grip : Feel.gripInAir) * time
    sled.x += drift * time
    if side != nil {
      // A bend has no edge to fall off.
      let floor = track.floors[lastFloor]
      let edge = floor.size.x / 2 - 0.3
      let inside = max(floor.centre.x - edge, min(floor.centre.x + edge, sled.x))
      if inside != sled.x { drift = 0 }
      sled.x = inside
    }
    sled.z += speed * time

    land(from: before)
    if sled.y < track.floors[lastFloor].top - Feel.fallDepth { putBack() }

    if !changes.contains(.stillStorm) { avalanche += Feel.avalancheSpeed * time }
    // Not while falling, so that a fall costs one part at the most.
    if avalanche >= sled.z, sled.y >= track.floors[lastFloor].top { meetStorm() }
    if let fork = track.nextFork, sled.z >= fork.z, sled.y > track.floors[fork.leftFloor].top - 1 {
      let side = sled.x < 0 ? Side.left : .right
      track = track.taking(side)
      // The other way is gone, so a fall must not lead back to the choice.
      checkpoint = fork.floor(side)
      if let change = fork[side].change { take(change) }
    }
    if status == .driving, track.nextFork == nil, sled.z >= track.length { status = .finished }
  }

  private mutating func jump(at speed: Double) {
    climb = speed * Feel.risingGravity.squareRoot()
    isOnFloor = false
    sinceFloor = .infinity
    sinceTouch = .infinity
  }

  private mutating func take(_ change: Change) {
    changes.insert(change)
    if change == .sparePart { parts += 1 }
    if change == .headStart { avalanche -= Feel.headStart }
  }

  private mutating func meetStorm() {
    if changes.contains(.stormRider), !hasRiddenStorm {
      hasRiddenStorm = true
      avalanche = sled.z - Feel.lead
      speed = topSpeed + extraSpeed
    } else if changes.remove(.shield) != nil {
      avalanche = sled.z - Feel.lead
    } else {
      tearOffPart()
    }
  }

  private enum Third {
    case inside, middle, outside
  }

  /// Which third of the floor the sled is on in a bend, and nothing when it is not in one.
  private var sideInBend: Third? {
    let curvature = track.curvature(at: sled.z)
    guard isOnFloor, curvature != 0 else { return nil }
    let floor = track.floors[lastFloor]
    let inwards = (sled.x - floor.centre.x) * (curvature > 0 ? 1 : -1)
    if inwards > floor.size.x / 6 { return .inside }
    return inwards < -floor.size.x / 6 ? .outside : .middle
  }

  /// Puts the sled at the start of a floor, for the tests.
  mutating func place(on floor: Int) {
    checkpoint = floor
    putBack()
    avalanche = sled.z - 1000
  }

  private mutating func land(from before: Double) {
    let wasInAir = !isOnFloor
    isOnFloor = false
    for (index, floor) in track.floors.enumerated() where sled.y <= floor.top {
      let help = wasInAir && before >= floor.top ? Feel.landingHelp : 0
      guard isOver(floor, margin: help) else { continue }
      if before >= floor.top {
        guard climb <= 0 else { continue }
      } else if sled.y > floor.top - floor.size.y - 1 {
        // The front of a floor: the sled gets up, but loses speed.
        speed = min(speed, Feel.speedAfterEdge)
      } else {
        continue
      }
      if wasInAir {
        impact = max(impact, -climb)
        drift *= Feel.sideAfterLanding
        if !isOver(floor) {
          sled.x = floor.centre.x + (sled.x > floor.centre.x ? 0.5 : -0.5) * floor.size.x
          drift = 0
        }
      }
      rest(on: floor)
      lastFloor = index
      if floor.size.z >= Feel.checkpointLength { checkpoint = index }
    }
  }

  private mutating func rest(on box: Box) {
    sled.y = box.top
    climb = 0
    isOnFloor = true
    sinceFloor = 0
    secondJumpIsLeft = true
  }

  private mutating func putBack() {
    lastFloor = checkpoint
    let floor = track.floors[checkpoint]
    sled = [floor.centre.x, floor.top, max(floor.start + 1, 0)]
    speed = changes.contains(.softFall) ? topSpeed : 0
    drift = 0
    rest(on: floor)
  }

  private mutating func tearOffPart() {
    parts -= 1
    if parts == 0 {
      status = .over
    } else {
      avalanche = sled.z - Feel.lead
      pause = Feel.tearPause
    }
  }

  private func isOver(_ box: Box, margin: Double = 0) -> Bool {
    abs(box.centre.x - sled.x) <= box.size.x / 2 + margin && sled.z >= box.start && sled.z <= box.end
  }
}
