import Driving
import Foundation
import Shapes

/// The windsock. It is of cloth, in the light of the place, and shows the wind by its way and how far it is lifted. It has a band
/// for each part the car has: a fall tears one off its end, and one comes back with a part that is found. `Hanging` holds it
/// while driving. Wherever else it is, `Sock(parts:of:).hung` draws the same one.
struct Sock: Sendable {
  /// Seconds a band that was torn off is seen, and what one that comes back takes.
  static let tearing = 1.1
  static let mending = 0.35

  private(set) var parts = 0
  private(set) var before = 0
  private var most = 4
  /// Since the number of parts changed.
  private(set) var since = Double.infinity
  private var hasBegun = false

  init() {}
  init(parts: Int, of most: Int) { (self.parts, before, self.most, hasBegun) = (parts, parts, max(most, parts), true) }

  mutating func follow(_ game: Game, step: Double, isStill: Bool) {
    since += step
    if game.parts != parts {
      // With Reduce Motion a band is only there or not.
      (before, parts, since) = (parts, game.parts, hasBegun && !isStill ? 0 : .infinity)
    }
    most = max(4, game.model.parts, parts)
    hasBegun = true
  }

  // MARK: What is drawn

  /// Lengths of the sleeve in each band, so that it bends softly.
  private static let pieces = 3
  /// How narrow it is at its end.
  private static let end: Float = 0.52

  /// One length of the sleeve along z from 0 to 1, with a radius of 1 that narrows. It is seen on both sides, and has few and
  /// flat ones, as the car.
  static let taper: Float = 0.947
  private static func sleeve(ends: [Float]) -> Mesh {
    let sides = 10
    var mesh = Mesh()
    for side in 0..<sides {
      let (from, to) = (Float(side) / Float(sides) * 2 * .pi, Float(side + 1) / Float(sides) * 2 * .pi)
      func at(_ angle: Float, _ along: Float, _ wide: Float) -> SIMD3<Float> {
        let radius = (1 + (taper - 1) * along) * wide
        return [cos(angle) * radius, sin(angle) * radius, along]
      }
      let out = SIMD3<Float>(cos((from + to) / 2), sin((from + to) / 2), 0)
      let (one, two) = (ends[side % ends.count], ends[(side + 1) % ends.count])
      for (wide, normal) in [(Float(1), out), (0.97, -out)] {
        mesh.add(triangle: at(from, 0, wide), at(to, 0, wide), at(to, two, wide), normal: normal)
        mesh.add(triangle: at(from, 0, wide), at(to, two, wide), at(from, one, wide), normal: normal)
      }
    }
    return mesh
  }
  /// A whole length, and a rag.
  static let meshes = [sleeve(ends: [1]), sleeve(ends: [0.15, 0.6, 0.1, 0.5, 0.35])]

  /// From its mouth. The paler and the darker differ without colour too.
  private static func colour(_ band: Int) -> SIMD3<Float> { band.isMultiple(of: 2) ? Palette.rock : Palette.stone }

  /// The ring it hangs from has its middle in `ring`, and the wind goes towards `ahead`, which is level. `wind` is in metres a
  /// second, and `clock` moves it: the same clock gives the same picture. All of it is in what `place` says, or in the world.
  func hung(
    from ring: SIMD3<Float>, ahead: SIMD3<Float>, radius: Float, long: Float, wind: Double, clock: Double, dark: Float,
    in place: Transform = Transform()
  ) -> [Batch] {
    let share = Float(min(1, abs(wind) / 7))
    func way(_ along: Float) -> SIMD3<Float> {
      let lifted = max(0, min(1, share.squareRoot() * 1.08 - 0.14 * along * (1.4 - share)))
      func wave(_ speed: Double, _ length: Float) -> Float { Float(sin(clock * speed - Double(along * length))) }
      // In dead calm it hangs still.
      let loose = min(1, share * 8) * (0.25 + share) * along
      let angle = (1 - lifted) * Float.pi / 2 * 0.96 + 0.13 * loose * wave(7.5, 5)
      let turn = 0.16 * loose * wave(6, 4)
      let level = SIMD3<Float>(ahead.x * cos(turn) - ahead.z * sin(turn), 0, ahead.x * sin(turn) + ahead.z * cos(turn))
      return (level * cos(angle) - [0, sin(angle), 0]).normalized
    }
    let across = SIMD3<Float>(-ahead.z, 0, ahead.x)
    func sleeve(_ along: SIMD3<Float>, _ at: SIMD3<Float>, _ wide: Float, _ length: Float) -> Transform {
      let over = along.cross(across).normalized
      return place * Transform(SIMD4(across * wide, 0), SIMD4(over * wide, 0), SIMD4(along * length, 0), SIMD4(at, 1))
    }
    func cloth(_ place: Transform, _ band: Int) -> Instance {
      Instance(place, grey: 1, glow: 0.16 + 0.3 * dark, colour: Self.colour(band), castsShadow: false)
    }
    let mouth = sleeve(ahead, ring - ahead * long * 0.02, radius * 1.09, long * 0.045)
    var (whole, rags) = ([Instance(mouth, grey: 1, glow: 0.16, colour: Palette.metal, castsShadow: false)], [Instance]())
    let count = most * Self.pieces
    let taper = pow(Self.end, 1 / Float(count))
    var (at, wide) = (ring, radius)
    func add(_ piece: Int, isRag: Bool, _ length: Float = 1) {
      let (along, reach) = (way(Float(piece) / Float(count)), long / Float(count) * length)
      let one = cloth(sleeve(along, at, wide, reach * (isRag ? 1.5 : 1.03)), piece / Self.pieces)
      if isRag { rags.append(one) } else { whole.append(one) }
      at += along * reach
      wide *= taper
    }
    // One that comes back grows out of the end.
    let grown = since < Self.mending && parts > before ? Float(since / Self.mending) : 1
    for piece in 0..<parts * Self.pieces { add(piece, isRag: false, piece >= before * Self.pieces ? grown : 1) }
    let end = at
    // What is left where the next one was.
    if parts < most { add(parts * Self.pieces, isRag: true) }
    if since < Self.tearing, parts < before {
      let time = Float(since)
      for band in parts..<before {
        // With the wind, up at first, and pulled down.
        let late = Float(band - parts)
        let gone = (ahead * 1.6 * time * (1 + 0.4 * late) + [0, 0.5 * time - 3.2 * time * time, 0]) * long
        rags.append(
          cloth(
            place
              * Transform(
                at: end + gone, turn: 4 * time, pitch: 5 * time, roll: 1 + late, scale: [radius * 0.6, radius * 0.6, long / Float(most)]),
            band))
      }
    }
    return [Batch(mesh: Blocks.sock, instances: whole), Batch(mesh: Blocks.sock + 1, instances: rags)]
  }
}
