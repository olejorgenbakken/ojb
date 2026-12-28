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
  public var blocks: [Box]
  public var length: Double

  /// A piece of floor: how long it is, the gap before it, how much higher it is than the last one,
  /// and its blocks, each as (metres from the start of the piece, metres from the middle).
  private typealias Piece = (
    length: Double, gap: Double, rise: Double, blocks: [(z: Double, x: Double)]
  )

  private static let pieces: [Piece] = [
    (90, 0, 0, []),
    (60, 8, 0, [(30, 0)]),
    (60, 8, 0, [(25, -2.5), (40, 2.5)]),
    (50, 0, 1.5, [(28, 0)]),
    (60, 8, 0, [(25, -2), (40, 2)]),
    (55, 9, 0, [(25, 2.5), (38, -1)]),
    (50, 0, 1.5, [(25, 0)]),
    (60, 9, 0, [(25, -2.5), (40, 0)]),
    (55, 10, 0, [(25, 2), (38, -2.5)]),
    (50, 0, 1.5, [(28, 0)]),
    (60, 10, 0, [(25, -2), (42, 2)]),
    (50, 10, 0, [(25, 1)]),
    (50, 0, 1.5, [(25, -2.5), (25, 2.5)]),
    (60, 11, 0, [(25, 0), (42, -2.5)]),
    (50, 11, 0, [(25, 2)]),
    (50, 0, 1.5, [(25, -1)]),
    (55, 12, 0, [(28, 0)]),
    (50, 12, 0, [(25, -2)]),
    (107, 0, 1.5, []),
  ]

  public static let first: Track = {
    var track = Track(floors: [], blocks: [], length: 1200)
    var z = 0.0
    var top = 0.0
    for piece in pieces {
      z += piece.gap
      top += piece.rise
      track.floors.append(
        Box(centre: [0, top - 0.5, z + piece.length / 2], size: [8, 1, piece.length]))
      for block in piece.blocks {
        track.blocks.append(Box(centre: [block.x, top + 0.5, z + block.z], size: [2, 1, 1]))
      }
      z += piece.length
    }
    return track
  }()
}
