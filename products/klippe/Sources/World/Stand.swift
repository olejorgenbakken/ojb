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
    let scale = Float(Fit(width: Double(size.x), height: Double(size.y)).scale)
    let sign: Float = scale > 1 ? min(64, 48 * scale) : isWide || high < 300 ? 44 : 48
    (self.size, self.edge) = (size, edge)
    room = Around.Room(across: across, down: down, sign: sign)
    // Upright it is as wide as the screen, and what is wide on it goes out of the picture. There must be room for a sign
    // over it and one under it.
    focus = max(200, min(wide / (isWide ? 0.65 : 0.43), (high - 2 * sign) / 0.3))
    car = [(across.lowerBound + across.upperBound) / 2, down.lowerBound + high * (isWide || high < 300 ? 0.5 : 0.575)]
  }

  /// About what the workshop leaves for the car, until it has told how much it is.
  public init(size: SIMD2<Float>) {
    let scale = Float(Fit(width: Double(size.x), height: Double(size.y)).scale)
    if size.x > size.y {
      self.init(size: size, across: (scale > 1 ? 8 : 64)...(size.x * 0.58), down: 12...(size.y - 28), edge: size.y * 0.73)
    } else {
      let edge = size.y - 370 * scale
      self.init(size: size, across: 8...(size.x - 8), down: (size.y > 700 ? 104 : 64)...(edge + 8), edge: edge)
    }
  }

  /// An iPhone upright.
  public static let phone = Stand(size: [402, 874])
}
