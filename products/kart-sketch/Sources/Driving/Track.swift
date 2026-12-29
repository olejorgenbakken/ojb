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

/// What a way down can give or take. It lasts for the rest of the run.
public enum Change: CaseIterable, Sendable {
  /// One more jump in the air. A stronger one without a ski.
  case feather
  /// Floats on the way down while jump is held. Slower without ballast.
  case sail
  /// Turns worse and jumps higher.
  case noSki
  /// The wind pushes twice as hard, and the speed comes back twice as fast.
  case noBallast

  public var isLoss: Bool { self == .noSki || self == .noBallast }
}

/// Two floors beside each other. The one that is taken decides what changes.
public struct Fork: Equatable, Sendable {
  public var left: Change
  public var right: Change
  public var leftFloor: Int
  public var rightFloor: Int
  /// Where the change happens.
  public var z: Double
}

/// Places on a track are along it: `z` is how far, and `x` how far to the right of its middle. A bend
/// changes where that is in the world, which is for the drawing to know.
public struct Track: Equatable, Sendable {
  /// In order, from the start and forward.
  public var floors: [Box]
  public var bends: [Bend] = []
  public var fork: Fork?
  /// For each floor, the wind in the jump from it: metres a second to the right.
  public var winds: [Double] = []
  public var length: Double

  public init(floors: [Box], length: Double) {
    self.floors = floors
    self.length = length
  }

  /// How much the track turns at a place: one divided by the radius.
  public func curvature(at z: Double) -> Double {
    guard let bend = bends.first(where: { $0.start < z && z < $0.end }) else { return 0 }
    let share = (z - bend.start) / bend.length
    return bend.sharpest * 4 * share * (1 - share)
  }

  /// A track of its own for each seed, and always the same one for the same seed. It gets harder
  /// towards the end, and can always be finished without what a way down can give. `taken` is not
  /// offered again.
  public init(seed: UInt64, without taken: Set<Change> = []) {
    var random = SeededRandom(state: seed)
    var maker = Maker()
    maker.add(length: 80, gap: 0, width: 8)

    let offers = Change.allCases.filter { !taken.contains($0) }.shuffled(using: &random)
    while maker.z < 1050 {
      if maker.fork == nil, maker.z > 350, offers.count > 1 {
        maker.addFork(left: offers[0], right: offers[1])
      }
      let hard = maker.z / 1050
      let isNarrow = hard > 0.4 && Int.random(in: 0..<4, using: &random) == 0
      let isStaircase = !isNarrow && Int.random(in: 0..<4, using: &random) == 0
      for _ in 0..<Int.random(in: 2...4, using: &random) {
        let gap = 7.5 + 3.5 * hard + Double.random(in: -0.5...0.5, using: &random)
        let x = Double.random(in: -3...3, using: &random)
        if isNarrow {
          maker.add(length: 30, gap: gap, x: x, width: 2.5)
        } else {
          maker.add(
            length: 24 - 11 * hard + Double.random(in: -2...2, using: &random), gap: gap,
            rise: isStaircase ? 1.2 : Double.random(in: -1...0.8, using: &random), x: x,
            width: 6 - 3 * hard)
        }
      }
      // Long and in the middle: a rest, and where the sled is put back after a fall.
      // Most of them bend, with a straight part before the next jump.
      let bends = maker.bends.isEmpty || Int.random(in: 0..<4, using: &random) > 0
      let bend = bends ? Double.random(in: 35...50, using: &random) : 0
      maker.add(
        length: bends ? bend + 32 : 50, gap: 8 + 3 * hard, rise: isStaircase ? -2 : 0, width: 7)
      if bends {
        // Not back towards the start.
        var isRight = Bool.random(using: &random)
        if abs(maker.heading) > 0.6 { isRight = maker.heading < 0 }
        let sharpest = 1 / Double.random(in: 45...80, using: &random)
        maker.add(
          Bend(start: maker.z - bend - 16, length: bend, sharpest: isRight ? sharpest : -sharpest))
      }
    }
    maker.add(length: 90, gap: 11, width: 7)
    self.init(floors: maker.floors, length: maker.z - 40)
    bends = maker.bends
    fork = maker.fork
    // One direction all the way down, and a strength that rises or falls slowly.
    let direction = Bool.random(using: &random) ? 1.0 : -1.0
    let from = Double.random(in: 1...3.5, using: &random)
    let to = max(1, min(3.5, from + Double.random(in: -1.5...1.5, using: &random)))
    winds = floors.map { direction * (from + (to - from) * $0.end / maker.z) }
  }

  private struct Maker {
    var floors: [Box] = []
    var bends: [Bend] = []
    var fork: Fork?
    /// How far the track has turned from where it started, in radians.
    var heading = 0.0
    var z = 0.0
    var top = 0.0

    /// A wide floor to choose from, the two ways, and a wide floor where they meet.
    mutating func addFork(left: Change, right: Change) {
      add(length: 55, gap: 9, width: 8)
      let start = z + 9
      for x in [-3.5, 3.5] {
        floors.append(Box(centre: [x, top - 0.5, start + 15], size: [5, 1, 30]))
      }
      z = start + 30
      fork = Fork(
        left: left, right: right, leftFloor: floors.count - 2, rightFloor: floors.count - 1,
        z: start + 15)
      floors.append(Box(centre: [0, top - 0.5, z + 9 + 25], size: [9, 1, 50]))
      z += 59
    }

    mutating func add(_ bend: Bend) {
      bends.append(bend)
      heading += bend.turn
    }

    /// `rise` is how much higher the floor is than the last one, and `x` how far from the middle.
    mutating func add(
      length: Double, gap: Double, rise: Double = 0, x: Double = 0, width: Double
    ) {
      // How far a jump at top speed goes before it is down on the new floor.
      let isAfterBend = bends.last.map { $0.end > z - 20 } ?? false
      let reach =
        (Feel.topSpeed + (isAfterBend ? Feel.extraSpeed : 0))
        * (Feel.jump + (Feel.jump * Feel.jump - 2 * Feel.gravity * rise).squareRoot())
        / Feel.gravity
      // Long enough to land on after a jump from the very edge, and to jump again.
      let length = max(length, reach - gap + 1)
      // Not more to the side than the sled can turn in the air.
      let last = floors.last?.centre.x ?? 0
      let x = max(last - 3.5, min(last + 3.5, x))
      z += gap
      top += rise
      floors.append(
        Box(centre: [x, top - 0.5, z + length / 2], size: [width, 1, length]))
      z += length
    }
  }
}

/// SplitMix64. The system's own generator cannot be given a seed.
public struct SeededRandom: RandomNumberGenerator, Sendable {
  private var state: UInt64

  public init(state: UInt64) { self.state = state }

  public mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }
}
