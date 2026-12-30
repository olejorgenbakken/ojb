import Driving
import Foundation
import Shapes

/// The windsock that hangs from the top of the screen while driving. It is of cloth, in the light of the place, and
/// shows the wind of the next jump by its way and how far it is lifted. It has a band for each part the car has: a fall tears one
/// off its end, and one comes back with a part that is found.
struct Sock: Sendable {
  /// Seconds a band that was torn off is seen, and what one that comes back takes.
  static let tearing = 1.1
  static let mending = 0.35
  /// How a torn one goes, in heights of half the screen a second: with the wind, up at first, and pulled down.
  static let thrown = (aside: Float(0.5), up: Float(0.15), pull: Float(1.1))

  /// How long it is when it hangs free, in shares of half the height of the view, and how far down its mouth is. A wide
  /// screen is low, so there it has more of the height.
  static let long: Float = 0.31
  private static let wider: Float = 1.75
  /// To the right of the middle, so that the nuts have room at the left whichever way it blows. A wide screen has the signs of
  /// a choice where that is, so there it is a share of the width.
  static let right: (high: Float, wide: Float) = (0.17, 0.6)
  /// Smaller and further up while the signs of a choice are read.
  static let small: Float = 0.62
  /// Metres to the signs where it begins to make room, and where it has done so.
  static let room = (from: 150.0, to: 95.0)
  private static let pace = 2.5

  private(set) var parts = 0
  private(set) var before = 0
  private var most = 4
  /// Since the number of parts changed.
  private(set) var since = Double.infinity
  /// How much it makes room for the signs, and how far it is drawn up out of the picture, from 0 to 1.
  private(set) var isAside: Float = 0
  private(set) var isGone: Float = 0
  private var hasBegun = false

  mutating func follow(_ game: Game, step: Double, isStill: Bool) {
    since += step
    if game.parts != parts {
      // With Reduce Motion a band is only there or not.
      (before, parts, since) = (parts, game.parts, hasBegun && !isStill ? 0 : .infinity)
    }
    most = max(4, game.model.parts, parts)
    let signs = game.track.nextChoice.map { game.track.platforms[$0.leftPlatform].start - game.car.z } ?? .infinity
    let near = max(0, min(1, (Self.room.from - signs) / (Self.room.from - Self.room.to)))
    // Past the last jump there is no wind to know of.
    let isOver = !game.track.platforms.contains { $0.start > game.car.z }
    let share = hasBegun ? Float(1 - exp(-Self.pace * step)) : 1
    // With Reduce Motion it is never larger, so that it stays where it is.
    isAside += ((isStill ? 1 : Float(near * near * (3 - 2 * near))) - isAside) * (isStill ? 1 : share)
    isGone += ((isOver ? 1 : 0) - isGone) * (isStill ? 1 : share)
    hasBegun = true
  }

  // MARK: What is drawn

  /// One length of the sleeve along z from 0 to 1, with a radius of 1 that narrows. It is seen on both sides, and has few and
  /// flat ones, as the car.
  private static let taper: Float = 0.915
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

  private static let pieces = 2
  /// From its mouth. The paler and the darker differ without colour too.
  private static func colour(_ band: Int) -> SIMD3<Float> { band.isMultiple(of: 2) ? Palette.rock : Palette.stone }

  struct Drawn {
    /// For each of `meshes`.
    var whole: [Instance] = []
    var rags: [Instance] = []
    /// What holds it, of cylinders one metre high.
    var rods: [Instance] = []
  }

  /// It hangs right before the eye, so that nothing in the world is in front of it.
  func drawn(from camera: Camera, wind: Double, clock: Double, dark: Float) -> Drawn {
    var drawn = Drawn()
    guard isGone < 0.99 else { return drawn }
    let away: Float = 3
    let top = camera.half.y * away
    let isHigh = camera.half.x < camera.half.y
    let scale = (isHigh ? top : top * Self.wider) * (1 + (Self.small - 1) * isAside)
    let long = Self.long * scale
    // Never behind the island of an iPhone, which a wide screen has at its side.
    let down = isHigh ? top * (0.245 - 0.08 * isAside) : scale * 0.17
    let view = Transform(
      SIMD4(camera.right, 0), SIMD4(camera.up, 0), SIMD4(camera.forward, 0), SIMD4(camera.eye + camera.forward * away, 1))
    // From -1 to 1, and evenly through 0, so that it never turns over.
    let share = Float(min(1, abs(wind) / 7))
    let side: Float = wind < 0 ? -1 : 1
    let aside = side * min(1, share * 8)
    // On the side the wind comes from, so that the sock is in the middle.
    let hang = SIMD3<Float>(-aside * long * 0.34 + (isHigh ? Self.right.high * scale : Self.right.wide * camera.half.x * away), top - down + isGone * (down + long * 1.3), 0)

    func way(_ along: Float) -> SIMD3<Float> {
      let lifted = max(0, min(1, share.squareRoot() * 1.08 - 0.14 * along * (1.4 - share)))
      func wave(_ speed: Double, _ length: Float) -> Float { Float(sin(clock * speed - Double(along * length))) }
      // In dead calm it hangs still.
      let loose = min(1, share * 8) * (0.25 + share) * along
      let angle = (1 - lifted) * Float.pi / 2 + 0.13 * loose * wave(7.5, 5)
      let turn = 0.42 + 0.16 * loose * wave(6, 4)
      return SIMD3(side * cos(angle) * cos(turn), -sin(angle), -cos(angle) * sin(turn)).normalized
    }
    func sleeve(_ ahead: SIMD3<Float>, _ at: SIMD3<Float>, _ wide: Float, _ length: Float) -> Transform {
      let across = SIMD3<Float>(aside * 0.42, 0, 1).normalized
      let level = (across - ahead * across.dot(ahead)).normalized
      let over = ahead.cross(level).normalized
      return view * Transform(SIMD4(level * wide, 0), SIMD4(over * wide, 0), SIMD4(ahead * length, 0), SIMD4(at, 1))
    }
    func cloth(_ place: Transform, _ colour: SIMD3<Float>) -> Instance {
      Instance(place, grey: 1, glow: 0.16 + 0.3 * dark, colour: colour, castsShadow: false)
    }

    func rod(_ from: Float, _ to: Float, wide: Float, _ colour: SIMD3<Float>) {
      let place = Transform(at: [hang.x, (from + to) / 2, 0], scale: [wide, from - to, wide])
      drawn.rods.append(Instance(view * place, grey: 1, glow: 0.12 + 0.15 * dark, colour: colour, castsShadow: false))
    }
    rod(max(top * 1.1, hang.y + long), hang.y - long * 0.02, wide: long * 0.045, Palette.stone)
    rod(hang.y + long * 0.23, hang.y + long * 0.16, wide: long * 0.085, Palette.metal)
    var wide = long * 0.17
    drawn.whole.append(
      Instance(
        sleeve(way(0), hang - way(0) * (long * 0.012), wide * 1.09, long * 0.035), grey: 1, glow: 0.16, colour: Palette.metal,
        castsShadow: false))

    let count = most * Self.pieces
    var at = hang
    func add(_ piece: Int, isRag: Bool, _ length: Float = 1) {
      let (ahead, reach) = (way(Float(piece) / Float(count)), long / Float(count) * length)
      let one = cloth(sleeve(ahead, at, wide, reach * 1.02), Self.colour(piece / Self.pieces))
      if isRag { drawn.rags.append(one) } else { drawn.whole.append(one) }
      at += ahead * reach
      wide *= Self.taper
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
        let late = Float(band - parts)
        let fly = SIMD3<Float>(
          side * Self.thrown.aside * time * (1 + 0.4 * late), Self.thrown.up * time - Self.thrown.pull * time * time, 0) * top
        let place = Transform(
          at: end + fly + way(1) * (late * long / Float(most)) - [0, 0, 0.1], turn: 4 * time, pitch: 5 * time, roll: 1 + late,
          scale: [long * 0.12, long * 0.12, long * 2.2 / Float(most)])
        drawn.rags.append(cloth(view * place, Self.colour(band)))
      }
    }
    return drawn
  }
}
