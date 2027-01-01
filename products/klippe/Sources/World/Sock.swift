import Driving
import Foundation
import Shapes

/// The windsock. It is of cloth, in the light of the place, and shows the wind by its way and how far it is lifted.
enum Sock {
  private static let bands = 4
  /// Lengths of the sleeve in each band, so that it bends softly.
  private static let pieces = 3
  /// How narrow it is at its end.
  private static let end: Float = 0.52

  /// One length of the sleeve along z from 0 to 1, with a radius of 1 that narrows. It is seen on both sides, and has few and
  /// flat ones, as the car.
  static let taper: Float = 0.947
  static let sleeve: Mesh = {
    let sides = 10
    var mesh = Mesh()
    for side in 0..<sides {
      let (from, to) = (Float(side) / Float(sides) * 2 * .pi, Float(side + 1) / Float(sides) * 2 * .pi)
      func at(_ angle: Float, _ along: Float, _ wide: Float) -> SIMD3<Float> {
        let radius = (1 + (taper - 1) * along) * wide
        return [cos(angle) * radius, sin(angle) * radius, along]
      }
      let out = SIMD3<Float>(cos((from + to) / 2), sin((from + to) / 2), 0)
      for (wide, normal) in [(Float(1), out), (0.97, -out)] {
        mesh.add(triangle: at(from, 0, wide), at(to, 0, wide), at(to, 1, wide), normal: normal)
        mesh.add(triangle: at(from, 0, wide), at(to, 1, wide), at(from, 1, wide), normal: normal)
      }
    }
    return mesh
  }()

  /// From its mouth. The paler and the darker differ without colour too.
  private static func colour(_ band: Int) -> SIMD3<Float> { band.isMultiple(of: 2) ? Palette.rock : Palette.stone }

  /// The ring it hangs from has its middle in `ring`, and the wind goes towards `ahead`, which is level. `wind` is in metres a
  /// second, and `clock` moves it: the same clock gives the same picture. All of it is in what `place` says, or in the world.
  static func hung(
    from ring: SIMD3<Float>, ahead: SIMD3<Float>, radius: Float, long: Float, wind: Double, clock: Double, dark: Float,
    in place: Transform = Transform()
  ) -> Batch {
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
      Instance(place, grey: 1, glow: 0.16 + 0.3 * dark, colour: colour(band), castsShadow: false)
    }
    let mouth = sleeve(ahead, ring - ahead * long * 0.02, radius * 1.09, long * 0.045)
    var all = [Instance(mouth, grey: 1, glow: 0.16, colour: Palette.metal, castsShadow: false)]
    let count = bands * pieces
    let taper = pow(end, 1 / Float(count))
    var (at, wide) = (ring, radius)
    for piece in 0..<count {
      let (along, reach) = (way(Float(piece) / Float(count)), long / Float(count))
      all.append(cloth(sleeve(along, at, wide, reach * 1.03), piece / pieces))
      at += along * reach
      wide *= taper
    }
    return Batch(mesh: Blocks.sock, instances: all)
  }

  // MARK: On a track

  /// The least wind that one stands in, in metres a second, and how many of those places have one.
  private static let (least, share) = (1.5, 1.0 / 3)

  /// Which platforms of a track have one: some of those with a jump after them that the wind is felt in. They are random, and the
  /// same each time. None is where a way is chosen, since the signs stand there.
  static func platforms(of game: Game) -> [Int] {
    let track = game.track
    let atChoices = track.choices.flatMap { Array($0.approach...($0.middlePlatform ?? $0.rightPlatform)) }
    return track.platforms.indices.dropFirst().dropLast().filter { index in
      let here = track.platforms[index]
      var random = SeededRandom(state: track.seed ^ 0x50C4 ^ (UInt64(index) &* 0x9E37_79B9))
      return Double.random(in: 0..<1, using: &random) < share && abs(game.wind(from: index)) >= least && here.size.x >= 4 && !track.aside.contains(index)
        && !atChoices.contains(index) && !(track.tunnel?.range.contains(here.end) ?? false)
    }
  }

  /// On a pole near the edge the car jumps from, on the side the wind blows to, so that it never hangs over the road.
  static func standing(on platform: Box, wind: Double, path: Path, clock: Double, dark: Float, speed: Double = 0) -> (pole: Instance, cloth: Batch) {
    let side = wind < 0 ? -1.0 : 1
    let foot = SIMD3(platform.centre.x + side * (platform.size.x / 2 - 0.2), platform.top, platform.end - 5)
    let pole = Instance(path.transform(at: foot + [0, 1.9, 0], scale: [0.14, 3.8, 0.14]), grey: 1, glow: 0.1 + 0.2 * dark, colour: Palette.stone)
    // The wind still tells the way. Speed fills the sock, so the place wakes as the car goes faster.
    let lift = max(abs(wind), min(7, speed * 0.3))
    return (pole, hung(
      from: [Float(side) * 0.15, -0.4, 0], ahead: [Float(side), 0, 0], radius: 0.4, long: 2.3, wind: wind < 0 ? -lift : lift, clock: clock, dark: dark,
      in: path.transform(at: foot + [0, 3.8, 0], scale: .one)))
  }
}
