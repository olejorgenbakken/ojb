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

public struct Track: Equatable, Sendable {
  /// In order, from the start and forward.
  public var floors: [Box]
  public var length: Double

  public init(floors: [Box], length: Double) {
    self.floors = floors
    self.length = length
  }

  /// A track of its own for each seed, and always the same one for the same seed. It gets harder
  /// towards the end, and can always be finished without a double jump.
  public init(seed: UInt64) {
    var random = SeededRandom(state: seed)
    var maker = Maker()
    maker.add(length: 80, gap: 0, width: 8)

    while maker.z < 1050 {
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
      // Long and in the middle: a rest, and where the kart is put back after a fall.
      maker.add(
        length: Double.random(in: 45...55, using: &random), gap: 8 + 3 * hard,
        rise: isStaircase ? -2 : 0, width: 6)
    }
    maker.add(length: 90, gap: 11, width: 7)
    self.init(floors: maker.floors, length: maker.z - 40)
  }

  private struct Maker {
    var floors: [Box] = []
    var z = 0.0
    var top = 0.0

    /// `rise` is how much higher the floor is than the last one, and `x` how far from the middle.
    mutating func add(
      length: Double, gap: Double, rise: Double = 0, x: Double = 0, width: Double
    ) {
      // How far a jump at top speed goes before it is down on the new floor.
      let reach =
        Feel.topSpeed
        * (Feel.jump + (Feel.jump * Feel.jump - 2 * Feel.gravity * rise).squareRoot())
        / Feel.gravity
      // Long enough to land on after a jump from the very edge, and to jump again.
      let length = max(length, reach - gap + 1)
      // Not more to the side than the kart can turn in the air.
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
private struct SeededRandom: RandomNumberGenerator {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }
}
