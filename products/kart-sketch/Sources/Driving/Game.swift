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
  static let gravity = 40.0
  static let speedAfterHit = 8.0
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

  private var climb = 0.0
  private var isOnFloor = true
  private var jumpWasHeld = false
  private var lastFloor = 0
  private var unspent = 0.0

  public init(track: Track) {
    self.track = track
  }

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
    let lost = Double(Feel.parts - parts)

    if input.jump, !jumpWasHeld, isOnFloor {
      climb = Feel.jump + Feel.jumpGain * lost
      isOnFloor = false
    }
    jumpWasHeld = input.jump

    speed = min(Feel.topSpeed, speed + Feel.acceleration * time)
    climb -= Feel.gravity * time
    let before = kart.y
    let steer = max(-1, min(1, input.steer))
    kart.x += steer * Feel.sideSpeed * (1 - Feel.sideLoss * lost) * time
    kart.y += climb * time
    kart.z += speed * time

    land(from: before)
    hitBlocks()
    if kart.y < track.floors[lastFloor].top - Feel.fallDepth { putBack() }

    chaser += Feel.chaserSpeed * time
    // Not while falling, so that a fall costs one part at the most.
    if chaser >= kart.z, kart.y >= track.floors[lastFloor].top { tearOffPart() }
    if status == .driving, kart.z >= track.length { status = .finished }
  }

  private mutating func land(from before: Double) {
    isOnFloor = false
    for (index, floor) in track.floors.enumerated() where isOver(floor) && kart.y <= floor.top {
      if before >= floor.top {
        guard climb <= 0 else { continue }
      } else if kart.y > floor.top - floor.size.y - 1 {
        // The front of a floor: the kart gets up, but loses speed.
        speed = min(speed, Feel.speedAfterHit)
      } else {
        continue
      }
      rest(on: floor)
      lastFloor = index
    }
    for block in track.blocks where isOver(block, reach: Self.kartSize / 2) && before >= block.top && kart.y <= block.top {
      rest(on: block)
    }
  }

  private mutating func rest(on box: Box) {
    kart.y = box.top
    climb = 0
    isOnFloor = true
  }

  private mutating func hitBlocks() {
    let reach = Self.kartSize / 2
    let hit = track.blocks.firstIndex { block in
      abs(block.centre.x - kart.x) < block.size.x / 2 + reach.x
        && abs(block.centre.z - kart.z) < block.size.z / 2 + reach.z
        && kart.y < block.top && kart.y + Self.kartSize.y > block.top - block.size.y
    }
    guard let hit else { return }
    track.blocks.remove(at: hit)
    speed = min(speed, Feel.speedAfterHit)
  }

  private mutating func putBack() {
    let floor = track.floors[lastFloor]
    kart = [floor.centre.x, floor.top, max(floor.start + 1, 0)]
    speed = 0
    climb = 0
    isOnFloor = true
  }

  private mutating func tearOffPart() {
    parts -= 1
    if parts == 0 {
      status = .over
    } else {
      chaser = kart.z - Feel.lead
    }
  }

  /// The middle of the kart counts, or with `reach` any part of it.
  private func isOver(_ box: Box, reach: SIMD3<Double> = .zero) -> Bool {
    abs(box.centre.x - kart.x) <= box.size.x / 2 + reach.x
      && abs(box.centre.z - kart.z) <= box.size.z / 2 + reach.z
  }
}
