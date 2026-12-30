/// Where the car stands on the page of the workshop, and where there is room for the signs around it. In points from the top
/// left.
public struct Stand: Equatable, Sendable {
  /// How large the screen is.
  public let size: SIMD2<Float>
  /// The front edge of the stone the car stands on. What can be bought is on the side of it, below.
  public let edge: Float
  public let room: Around.Room
  /// Where the middle of the car is.
  let car: SIMD2<Float>
  /// How many points a metre is, one metre away.
  let focus: Float

  /// `across` and `down` are what nothing else is in.
  public init(size: SIMD2<Float>, across: ClosedRange<Float>, down: ClosedRange<Float>, edge: Float) {
    let (wide, high) = (across.upperBound - across.lowerBound, down.upperBound - down.lowerBound)
    let isWide = size.x > size.y
    let scale = Self.scale(size)
    let sign: Float = scale > 1 ? min(64, 48 * scale) : isWide || high < 300 ? 44 : 48
    (self.size, self.edge) = (size, edge)
    room = Around.Room(across: across, down: down, sign: sign)
    // Upright it is as wide as the screen, and what is wide on it goes out of the picture. There must be room for a sign
    // over it and one under it.
    focus = max(200, min(wide / (isWide ? 0.65 : 0.43), (high - 2 * sign) / 0.3))
    car = [(across.lowerBound + across.upperBound) / 2, down.lowerBound + high * (isWide || high < 300 ? 0.5 : 0.575)]
  }

  /// About what the workshop leaves for the car, until it has told how much it is. In the smallest windows that is nothing, and
  /// then it is as much as the page gives the car at the least.
  public init(size: SIMD2<Float>) {
    let scale = Self.scale(size)
    if size.x > size.y {
      let left: Float = scale > 1 ? 8 : 64
      self.init(size: size, across: left...max(left + Self.least, size.x * 0.58), down: 12...max(12 + Self.least, size.y - 28), edge: size.y * 0.73)
    } else {
      let top: Float = size.y > 700 ? 104 : 64
      let edge = max(top + Self.least - 8, size.y - 370 * scale)
      self.init(size: size, across: 8...max(8 + Self.least, size.x - 8), down: top...(edge + 8), edge: edge)
    }
  }

  private static let least: Float = 60
  private static func scale(_ size: SIMD2<Float>) -> Float { Float(Fit(width: Double(size.x), height: Double(size.y)).scale) }

  /// About where the page has its nut, until it has told: from the middle of the screen, in halves of it, and how large the nut is
  /// in half heights.
  public var purse: SIMD3<Float> {
    let scale = Self.scale(size)
    guard size.x > size.y else { return purse(at: [size.x - 61 * scale, edge + 36 * scale]) }
    // An iPhone on its side has its island and its line outside the page.
    let (side, below): (Float, Float) = size.x > 1.9 * size.y ? (62, 21) : (0, 0)
    // What is over and under the words is as high.
    let free = max(0, size.y - below - 32 - 254 * scale) / 2
    return purse(at: [size.x - side - 91 * scale, 16 + free + 17 * scale])
  }

  /// The same for a nut that is there, in points.
  public func purse(at nut: SIMD2<Float>) -> SIMD3<Float> {
    [nut.x / size.x * 2 - 1, 1 - nut.y / size.y * 2, 50 * Self.scale(size) / size.y]
  }

  /// An iPhone upright.
  public static let phone = Stand(size: [402, 874])
}
