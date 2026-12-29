import Shapes
import Sky

/// What the mountain is painted with at a place along the track, before any light: see `STYLE.md`.
struct Palette {
  var rock: Paint
  var tree: Paint
  /// The mountains on the other side of the valley.
  var far: Paint
  /// The folds of rock under a floor, from the top.
  var blankets: [Paint]

  private static let rocks = [
    Paint(0xD9739F, light: 0xFFB3C0, shade: 0x8A3F8F), Paint(0x2F8FA8, light: 0x7FE0DC, shade: 0x1F4C8A),
    Paint(0xA8589E, light: 0xF09AAE, shade: 0x5A2F86),
  ]
  private static let trees = [
    Paint(0x2E9C93, light: 0x78D9B8, shade: 0x1F5A8A), Paint(0x1F7F9A, light: 0x6FD6D6, shade: 0x1C3F86),
    Paint(0x1F7A6E, light: 0x6CC79A, shade: 0x2A2F72),
  ]
  private static let mountains = [Paint(0xE583AE), Paint(0x4FC3D0), Paint(0xB566B0)]
  /// For each fold, in the three places.
  private static let folds = [
    [Paint(0xF48FB0), Paint(0x2BB5C4), Paint(0x7A4FB8)], [Paint(0xFFAE92), Paint(0xBFF5E6), Paint(0xEE8FAA)],
    [Paint(0x8E6BD1), Paint(0x3464B8), Paint(0x2F9A94)], [Paint(0x5BC7C0), Paint(0x7F8FE8), Paint(0xF2A65A)],
  ]

  init(at z: Double, of length: Double) {
    let shares = Region.shares(at: z, of: length)
    rock = .mix(Self.rocks, shares)
    tree = .mix(Self.trees, shares)
    far = .mix(Self.mountains, shares)
    blankets = Self.folds.map { .mix($0, shares) }
  }
}
