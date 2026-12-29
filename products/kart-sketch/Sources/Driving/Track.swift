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

/// How a way goes on, until the next choice.
public enum Route: String, CaseIterable, Sendable {
  case plain
  /// Wide floors and short gaps.
  case easy
  /// Bend after bend.
  case winding
  /// Steps up and long drops.
  case stairs
}

public struct Way: Equatable, Sendable {
  public var route = Route.plain
  /// What it gives or takes, if it does.
  public var change: Change?
}

public enum Side: Sendable {
  case left, right
}

/// Two floors beside each other. The one that is taken decides where the rest of the track goes, and
/// the two never meet again.
public struct Fork: Equatable, Sendable {
  public var left: Way
  public var right: Way
  /// The floor to choose from, and the two ways.
  public var approach: Int
  public var leftFloor: Int
  public var rightFloor: Int
  /// Where the choice is made.
  public var z: Double
  /// Where the two ways part.
  public var end: Double

  public subscript(side: Side) -> Way { side == .left ? left : right }
  public func floor(_ side: Side) -> Int { side == .left ? leftFloor : rightFloor }
}

/// Places on a track are along it: `z` is how far, and `x` how far to the right of its middle. A bend
/// changes where that is in the world, which is for the drawing to know.
public struct Track: Equatable, Sendable {
  /// In order, from the start and forward.
  public var floors: [Box]
  public var bends: [Bend] = []
  /// In order. Nothing is offered twice on a track. When there is one more of them than `ways`, the
  /// track ends there until a way is taken.
  public var forks: [Fork] = []
  /// For each floor, the wind in the jump from it: metres a second to the right.
  public var winds: [Double] = []
  public var length: Double
  /// The ways that are taken so far.
  public private(set) var ways: [Side] = []
  private var seed: UInt64 = 0
  private var taken: Set<Change> = []

  public init(floors: [Box], length: Double) {
    self.floors = floors
    self.length = length
  }

  /// How far a way that was not taken can be seen.
  public static let seen = 260.0

  /// How much the track turns at a place: one divided by the radius.
  public func curvature(at z: Double) -> Double {
    guard let bend = bends.first(where: { $0.start < z && z < $0.end }) else { return 0 }
    let share = (z - bend.start) / bend.length
    return bend.sharpest * 4 * share * (1 - share)
  }

  /// The choice that is not made yet, if there is one.
  public var nextFork: Fork? { forks.count > ways.count ? forks.last : nil }

  /// The same track, and what comes after that way.
  public func taking(_ side: Side) -> Track { Track(seed: seed, without: taken, ways: ways + [side]) }

  /// The same track before one of its choices was made.
  public static func before(_ track: Track, choice: Int) -> Track {
    Track(seed: track.seed, without: track.taken, ways: Array(track.ways.prefix(choice)))
  }

  /// A track of its own for each seed and the ways taken, and always the same one for the same. It gets harder
  /// towards the end, and can always be finished without what a way down can give. `taken` is not
  /// offered.
  public init(seed: UInt64, without taken: Set<Change> = [], ways: [Side] = []) {
    var random = SeededRandom(state: seed)
    // One direction all the way down, and a strength that rises or falls slowly.
    let direction = Bool.random(using: &random) ? 1.0 : -1.0
    let from = Double.random(in: 1...3.5, using: &random)
    let to = max(1, min(3.5, from + Double.random(in: -1.5...1.5, using: &random)))

    var maker = Maker()
    maker.add(length: 80, gap: 0, width: 8)
    var pool = Change.allCases.filter { !taken.contains($0) }
    var route = Route.plain
    // One stretch before each choice and one after the last.
    var stretches = 0
    while pool.isEmpty && maker.forks.isEmpty ? maker.z < 1050 : stretches < 4 {
      if stretches > maker.forks.count, !pool.isEmpty {
        let index = maker.forks.count
        let offers = Self.offers(from: &pool, using: &random)
        maker.addFork(left: offers.0, right: offers.1)
        guard index < ways.count else { break }
        // Each way is random on its own from here.
        let side = ways[index]
        random = SeededRandom(state: random.next() ^ (side == .left ? 0x5EED : 0xF00D))
        route = maker.forks[index][side].route
        maker.part(side, using: &random)
      }
      stretches += 1
      let hard = min(1, maker.z / 1150) * (route == .easy ? 0.3 : 1)
      let easier = route == .easy ? 1.5 : 0
      let isNarrow = route == .plain && hard > 0.4 && Int.random(in: 0..<4, using: &random) == 0
      let isStaircase =
        route == .stairs || (route == .plain && !isNarrow && Int.random(in: 0..<4, using: &random) == 0)
      for _ in 0..<(route == .winding ? 1 : Int.random(in: 2...3, using: &random)) {
        let gap = 7.5 - easier + 3.5 * hard + Double.random(in: -0.5...0.5, using: &random)
        let x = Double.random(in: -3...3, using: &random)
        if isNarrow {
          maker.add(length: 30, gap: gap, x: x, width: 2.5)
        } else {
          maker.add(
            length: 24 - 11 * hard + Double.random(in: -2...2, using: &random), gap: gap,
            rise: isStaircase ? 1.2 : Double.random(in: -1...0.8, using: &random), x: x,
            width: 6 + easier - 3 * hard)
        }
      }
      // Long and in the middle: a rest, and where the sled is put back after a fall.
      // Most of them bend, with a straight part before the next jump.
      let bends = maker.bends.isEmpty || route == .winding || Int.random(in: 0..<4, using: &random) > 0
      let bend = bends ? Double.random(in: 35...50, using: &random) : 0
      maker.add(
        length: bends ? bend + 32 : 50, gap: 8 - easier + 3 * hard,
        rise: route == .stairs ? -4 : isStaircase ? -2 : 0, width: 7)
      if bends {
        let isRight = maker.turnsRight(using: &random)
        let sharpest = 1 / Double.random(in: 45...80, using: &random)
        maker.add(
          Bend(start: maker.z - bend - 16, length: bend, sharpest: isRight ? sharpest : -sharpest))
      }
    }
    let isWhole = maker.forks.count == ways.count
    if isWhole { maker.add(length: 90, gap: 11, width: 7) }
    self.init(floors: maker.floors, length: isWhole ? maker.z - 40 : maker.z)
    (self.seed, self.taken, self.ways) = (seed, taken, ways)
    bends = maker.bends
    forks = maker.forks
    winds = floors.map { direction * (from + (to - from) * min(1, $0.end / 1400)) }
  }

  /// One way always gives or takes something. The other does too, or is only another kind of track.
  private static func offers(from pool: inout [Change], using random: inout SeededRandom) -> (Way, Way) {
    func draw() -> Way? {
      guard let change = Change.draw(from: pool, using: &random) else { return nil }
      pool.removeAll { $0 == change }
      return Way(change: change)
    }
    let one = draw() ?? Way()
    let routes: [Route] = [.easy, .easy, .winding, .stairs]
    let isRoute = Bool.random(using: &random)
    let other = (isRoute ? nil : draw()) ?? Way(route: routes.randomElement(using: &random)!)
    return Bool.random(using: &random) ? (one, other) : (other, one)
  }

  private struct Maker {
    var floors: [Box] = []
    var bends: [Bend] = []
    var forks: [Fork] = []
    /// How far the track has turned from where it started, in radians.
    var heading = 0.0
    var z = 0.0
    var top = 0.0

    /// The side the last way went to, and where it did.
    var parted: (side: Side, z: Double)?

    /// A wide floor to choose from, and the two ways, with room between them for the signs.
    mutating func addFork(left: Way, right: Way) {
      add(length: 60, gap: 9, width: 8)
      let approach = floors.count - 1
      let start = z + 9
      for x in [-6.5, 6.5] {
        floors.append(Box(centre: [x, top - 0.5, start + 15], size: [5, 1, 30]))
      }
      z = start + 30
      forks.append(
        Fork(
          left: left, right: right, approach: approach, leftFloor: floors.count - 2,
          rightFloor: floors.count - 1, z: start + 15, end: z))
    }

    /// Bends away from the other way at once, so that there are soon walls between them.
    mutating func part(_ side: Side, using random: inout SeededRandom) {
      let way = side == .left ? -1.0 : 1.0
      parted = (side, z)
      let from = Box(centre: [way * 6.5, top - 0.5, z - 15], size: [5, 1, 30])
      floors.append(from)
      add(length: 84, gap: 9, x: way * 8.5, width: 6)
      floors.remove(at: floors.count - 2)
      add(Bend(start: z - 80, length: 60, sharpest: way / .random(in: 45...55, using: &random)))
    }

    /// Not back towards the start, and not towards the way that was not taken while it can be seen.
    mutating func turnsRight(using random: inout SeededRandom) -> Bool {
      let isRight = Bool.random(using: &random)
      if let parted, z - 70 < parted.z + Track.seen { return parted.side == .right }
      return abs(heading) > 0.6 ? heading < 0 : isRight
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
