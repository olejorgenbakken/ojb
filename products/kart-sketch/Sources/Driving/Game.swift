/// Everything that decides how driving feels. Metres and seconds.
enum Feel {
  static let topSpeed = 24.0
  static let acceleration = 12.0
  static let sideSpeed = 10.0
  /// How much of the sideways speed each lost part takes.
  static let sideLoss = 0.15
  static let jump = 14.0
  /// How much faster upwards the kart jumps for each lost part.
  static let jumpGain = 1.0
  /// The second jump, in the air.
  static let secondJump = 12.0
  static let gravity = 40.0
  static let speedAfterEdge = 8.0
  /// The kart is put back on the last floor that is at least this long, so it can get up to speed.
  static let checkpointLength = 40.0
  /// How fast a bend pulls the kart outwards, for each metre a second and for how sharp it is.
  static let pull = 5.0
  /// The most speed the inside of a bend gives, how fast it comes, and how fast it goes again.
  static let extraSpeed = 5.0
  static let extraGain = 5.0
  static let extraLoss = 4.5
  /// What the speed falls to on the outside of a bend, and how fast.
  static let outsideSpeed = 18.0
  static let outsideLoss = 10.0
  static let fallDepth = 10.0
  static let chaserSpeed = 23.0
  static let lead = 30.0
  static let parts = 4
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
  public static let kartSize: SIMD3<Double> = [1.6, 1, 2.4]
  private static let step = 1.0 / 120

  public private(set) var track: Track
  /// The middle of the kart's underside.
  public private(set) var kart: SIMD3<Double> = [0, 0, 0]
  public private(set) var speed = 0.0
  public private(set) var parts = Feel.parts
  /// How far along the track the chaser is.
  public private(set) var chaser = -Feel.lead
  public private(set) var status = Status.driving

  /// Bought in the workshop in the real game. Here it is turned on and off.
  public var hasDoubleJump = false

  private var climb = 0.0
  private var isOnFloor = true
  private var secondJumpIsLeft = false
  private var jumpWasHeld = false
  private var lastFloor = 0
  private var checkpoint = 0
  private var unspent = 0.0

  public init(track: Track) {
    self.track = track
  }

  private var lost: Double { Double(Feel.parts - parts) }
  private var jumpSpeed: Double { Feel.jump + Feel.jumpGain * lost }

  /// How well the kart turns, from 0 to 1.
  public var steering: Double { 1 - Feel.sideLoss * lost }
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

    if input.jump, !jumpWasHeld {
      if isOnFloor {
        climb = jumpSpeed
        isOnFloor = false
      } else if hasDoubleJump, secondJumpIsLeft {
        climb = Feel.secondJump
        secondJumpIsLeft = false
      }
    }
    jumpWasHeld = input.jump

    let side = sideInBend
    switch side {
    case .inside where speed >= Feel.topSpeed:
      speed = min(Feel.topSpeed + Feel.extraSpeed, speed + Feel.extraGain * time)
    case .outside where speed > Feel.outsideSpeed:
      speed = max(Feel.outsideSpeed, speed - Feel.outsideLoss * time)
    case .outside:
      speed = min(Feel.outsideSpeed, speed + Feel.acceleration * time)
    default:
      speed =
        speed > Feel.topSpeed
        ? max(Feel.topSpeed, speed - Feel.extraLoss * time)
        : min(Feel.topSpeed, speed + Feel.acceleration * time)
    }
    climb -= Feel.gravity * time
    let before = kart.y
    let steer = max(-1, min(1, input.steer))
    kart.x += steer * Feel.sideSpeed * steering * time
    kart.y += climb * time
    if side != nil {
      // A bend has no edge to fall off.
      let floor = track.floors[lastFloor]
      kart.x -= Feel.pull * track.curvature(at: kart.z) * speed * time
      let edge = floor.size.x / 2 - 0.3
      kart.x = max(floor.centre.x - edge, min(floor.centre.x + edge, kart.x))
    }
    kart.z += speed * time

    land(from: before)
    if kart.y < track.floors[lastFloor].top - Feel.fallDepth { putBack() }

    chaser += Feel.chaserSpeed * time
    // Not while falling, so that a fall costs one part at the most.
    if chaser >= kart.z, kart.y >= track.floors[lastFloor].top { tearOffPart() }
    if status == .driving, kart.z >= track.length { status = .finished }
  }

  private enum Side {
    case inside, middle, outside
  }

  /// Which third of the floor the kart is on in a bend, and nothing when it is not in one.
  private var sideInBend: Side? {
    let curvature = track.curvature(at: kart.z)
    guard isOnFloor, curvature != 0 else { return nil }
    let floor = track.floors[lastFloor]
    let inwards = (kart.x - floor.centre.x) * (curvature > 0 ? 1 : -1)
    if inwards > floor.size.x / 6 { return .inside }
    return inwards < -floor.size.x / 6 ? .outside : .middle
  }

  /// Puts the kart at the start of a floor, for the tests.
  mutating func place(on floor: Int) {
    checkpoint = floor
    putBack()
    chaser = kart.z - 1000
  }

  private mutating func land(from before: Double) {
    isOnFloor = false
    for (index, floor) in track.floors.enumerated() where isOver(floor) && kart.y <= floor.top {
      if before >= floor.top {
        guard climb <= 0 else { continue }
      } else if kart.y > floor.top - floor.size.y - 1 {
        // The front of a floor: the kart gets up, but loses speed.
        speed = min(speed, Feel.speedAfterEdge)
      } else {
        continue
      }
      rest(on: floor)
      lastFloor = index
      if floor.size.z >= Feel.checkpointLength { checkpoint = index }
    }
  }

  private mutating func rest(on box: Box) {
    kart.y = box.top
    climb = 0
    isOnFloor = true
    secondJumpIsLeft = true
  }

  private mutating func putBack() {
    lastFloor = checkpoint
    let floor = track.floors[checkpoint]
    kart = [floor.centre.x, floor.top, max(floor.start + 1, 0)]
    speed = 0
    rest(on: floor)
  }

  private mutating func tearOffPart() {
    parts -= 1
    if parts == 0 {
      status = .over
    } else {
      chaser = kart.z - Feel.lead
    }
  }

  private func isOver(_ box: Box) -> Bool {
    abs(box.centre.x - kart.x) <= box.size.x / 2 && kart.z >= box.start && kart.z <= box.end
  }
}
