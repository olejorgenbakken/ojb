import Foundation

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
    var room = Around.Room(across: across, down: down, sign: sign)
    // The number beside it has up to three digits.
    let trailing = isWide ? max(0, size.x - across.upperBound - Self.gear) : 0
    room.nut = [size.x - Self.nut(in: size, trailing: trailing) - (Self.nut / 2 + 62) * scale, edge - (Self.nut + 4) * scale]
    self.room = room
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
      let edge = max(12 + Self.least - 8, size.y - (Self.isLow(size) ? 167 : 262 * scale))
      self.init(size: size, across: 8...max(8 + Self.least, size.x - Self.gear), down: 12...(edge + 8), edge: edge)
    } else {
      let top: Float = size.y > 700 ? 104 : 64
      let edge = max(top + Self.least - 8, size.y - 370 * scale)
      self.init(size: size, across: 8...max(8 + Self.least, size.x - 8), down: top...(edge + 8), edge: edge)
    }
  }

  private static let least: Float = 60
  private static func scale(_ size: SIMD2<Float>) -> Float { Float(Fit(width: Double(size.x), height: Double(size.y)).scale) }

  /// How wide the nut of the page is, and how far from its side the page begins, in points.
  public static let (nut, margin): (Float, Float) = (34, 16)

  /// How wide the button for the settings is, at the right of the car on a wide screen, in points.
  public static let gear: Float = 48

  /// Whether the words have no room over the signs in the workshop: an iPhone on its side.
  public static func isLow(_ size: SIMD2<Float>) -> Bool { size.x > size.y && size.y < 480 }

  /// How far from the right edge of the screen the middle of the nut is. The thread hangs right above it while driving, so it is as near to
  /// the edge as the page allows, and no nearer than the plate of the thread needs. `trailing` is what the phone has over that edge.
  public static func nut(in size: SIMD2<Float>, trailing: Float) -> Float {
    let scale = scale(size)
    // Upright, a page that is not as wide as the screen is in the middle of it.
    let beside = size.x > size.y ? 0 : max(0, size.x - 640 * scale) / 2
    return max(trailing + beside + margin + nut / 2 * scale, Hanging.reach(size / 2) * Hanging.Layout.size(size / 2))
  }

  /// The place of the nut: from the middle of the screen, in halves of it, and how large it is in half heights. It stands on the
  /// edge of the stone. The page tells how far down that is, and until then it is about there. How far to the side is never told, since the thread hangs there already. An iPhone on its side has its
  /// island and its line outside the page.
  public func purse(down: Float? = nil, trailing: Float? = nil) -> SIMD3<Float> {
    let scale = Self.scale(size)
    let isLong = size.x > 1.9 * size.y
    let about = edge - Self.nut / 2 * scale
    let x = size.x - Self.nut(in: size, trailing: trailing ?? (isLong ? 62 : 0))
    // As large as `NutView` draws it, which is across the corners.
    return [x / size.x * 2 - 1, 1 - (down ?? about) / size.y * 2, 2 * Self.nut * 0.94 * cos(.pi / 6) * scale / size.y]
  }

  /// An iPhone upright.
  public static let phone = Stand(size: [402, 874])
}
