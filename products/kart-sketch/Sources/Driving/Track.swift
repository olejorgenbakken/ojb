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

  /// A piece of floor: how long it is, the gap before it, how much higher it is than the last one,
  /// how far it is from the middle, and how wide it is.
  private typealias Piece = (
    length: Double, gap: Double, rise: Double, x: Double, width: Double
  )

  /// Pieces of 40 metres or more are where the kart is put back after a fall.
  private static let pieces: [Piece] = [
    // Wide, to learn the jump.
    (80, 0, 0, 0, 8),
    (50, 7, 0, 0, 7),
    (24, 8, 0, 1, 6),
    (24, 8, 0, -1, 6),
    (50, 8, 1, 0, 7),
    // Shorter, and to the sides.
    (18, 9, 0, 2, 5),
    (18, 9, 0, -1, 5),
    (18, 9, 1, -3, 5),
    (50, 9, 0, 0, 6),
    (16, 10, -1, 2, 4.5),
    (16, 9, 1, 0, 4.5),
    (16, 9, 1, -2, 4.5),
    (50, 10, 0, 0, 6),
    // A staircase.
    (14, 8, 1.2, 1, 4),
    (14, 8, 1.2, 2, 4),
    (14, 8, 1.2, 1, 4),
    (14, 8, 1.2, 0, 4),
    (50, 10, -2, 0, 6),
    // Narrow.
    (30, 10, 0, 2, 2.5),
    (30, 10, 0, -1, 2.5),
    (50, 10, 0, 0, 5),
    // Short and narrow.
    (13, 10, 0, 1.5, 3.5),
    (13, 10, 0, -0.5, 3.5),
    (13, 10, 0.8, -2, 3.5),
    (13, 10, 0, 0, 3.5),
    (50, 11, 0, 0, 5),
    (12, 11, 0, 1.5, 3),
    (12, 11, 0, 0, 3),
    (12, 11, 0, -1.5, 3),
    (12, 11, 0, 0, 3),
    (90, 12, 0, 0, 7),
  ]

  public static let first: Track = {
    var floors: [Box] = []
    var z = 0.0
    var top = 0.0
    for piece in pieces {
      z += piece.gap
      top += piece.rise
      floors.append(
        Box(
          centre: [piece.x, top - 0.5, z + piece.length / 2],
          size: [piece.width, 1, piece.length]))
      z += piece.length
    }
    return Track(floors: floors, length: z - 40)
  }()
}
