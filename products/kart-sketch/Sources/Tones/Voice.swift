import Foundation

let rate = Float(Band.rate)
/// Pitches, filters and notes change once for each of this many samples.
let controlStep = 32

/// What something sounds like when it is hit: four tones that die away, and a puff of noise.
///
/// The kinds are computed and not stored, because the first use of a stored one takes a lock.
struct Material {
  var ratios: SIMD4<Float> = [1, 2, 3, 4]
  var levels: SIMD4<Float> = .zero
  /// How long until a tone is a thousandth of what it was.
  var seconds: SIMD4<Float> = .one
  var puff: Float = 0
  var puffSeconds: Float = 0.05
  /// How dull the noise is, from 0 to 1, and whether what is left above is heard instead.
  var dullness: Float = 0.9
  var isBright = false

  static var tub: Material {
    Material(
      ratios: [1, 2.3, 3.9, 5.6], levels: [1, 0.5, 0.3, 0.12], seconds: [0.45, 0.3, 0.2, 0.1],
      puff: 0.5, puffSeconds: 0.12)
  }
  static var string: Material {
    Material(
      ratios: [1, 2, 3.01, 4.03], levels: [1, 0.55, 0.3, 0.15], seconds: [0.8, 0.5, 0.3, 0.15],
      puff: 0.15, puffSeconds: 0.02, dullness: 0.7)
  }
  static var bottle: Material {
    Material(
      ratios: [1, 2.9, 5.2, 8.1], levels: [1, 0.2, 0.08, 0.03], seconds: [0.9, 0.25, 0.12, 0.05],
      puff: 0.08, puffSeconds: 0.02, dullness: 0.6)
  }
  static var bucket: Material {
    Material(
      ratios: [1, 1.52, 2.41, 3.37], levels: [0.8, 0.7, 0.5, 0.3], seconds: [0.5, 0.4, 0.25, 0.15],
      puff: 0.4, puffSeconds: 0.03, dullness: 0.5)
  }
  /// The tones of a metal bar that nothing holds.
  static var spoon: Material {
    Material(
      ratios: [1, 2.76, 5.4, 8.93], levels: [0.6, 0.5, 0.3, 0.2],
      seconds: [0.09, 0.07, 0.05, 0.04],
      puff: 0.3, puffSeconds: 0.02, isBright: true)
  }
  static var washboard: Material {
    Material(puff: 1, puffSeconds: 0.07, dullness: 0.75, isBright: true)
  }
}

/// One thing that was hit, for as long as it is heard.
struct Voice {
  /// Samples until it starts.
  private var wait = 0
  private(set) var isPlaying = false
  private(set) var isMusic = false
  /// Four points that turn, and move towards the middle as the tones die away.
  private var across = SIMD4<Float>.zero
  private var up = SIMD4<Float>.zero
  private var turnAcross = SIMD4<Float>.zero
  private var turnUp = SIMD4<Float>.zero
  private var hertz = SIMD4<Float>.zero
  private var fade = SIMD4<Float>.zero
  private var bend: Float = 1
  private var puff: Float = 0
  private var puffFade: Float = 0
  private var smoothing: Float = 0
  private var isBright = false
  private var dull: Float = 0
  /// Rises to 1 in a few milliseconds, so that nothing starts with a click.
  private var rise: Float = 0
  private var sides = SIMD2<Float>.zero

  init() {}

  /// `side` is from -1, left, to 1, right, and `octaves` how much the pitch rises in a second.
  init(
    _ material: Material, hertz: Float, level: Float, side: Float, wait seconds: Float,
    octaves: Float, isMusic: Bool
  ) {
    isPlaying = true
    self.isMusic = isMusic
    wait = Int(seconds * rate)
    self.hertz = hertz * material.ratios
    across = material.levels
    for index in 0..<4 { fade[index] = Self.fade(over: material.seconds[index]) }
    bend = exp2(octaves * Float(controlStep) / rate)
    puff = material.puff
    puffFade = Self.fade(over: material.puffSeconds)
    smoothing = 1 - material.dullness
    isBright = material.isBright
    let angle = (side + 1) * .pi / 4
    sides = level * SIMD2(cos(angle), sin(angle))
    tune()
  }

  private static func fade(over seconds: Float) -> Float { exp(-6.9 / (seconds * rate)) }

  private mutating func tune() {
    for index in 0..<4 {
      let angle = 2 * .pi * min(hertz[index], 20_000) / rate
      turnAcross[index] = cos(angle) * fade[index]
      turnUp[index] = sin(angle) * fade[index]
    }
  }

  mutating func control() {
    guard isPlaying, wait == 0 else { return }
    if bend != 1 {
      hertz *= bend
      tune()
    }
    if puff < 1e-4, (across * across + up * up).max() < 1e-8 { isPlaying = false }
  }

  mutating func next(_ noise: Float) -> SIMD2<Float> {
    guard wait == 0 else {
      wait -= 1
      return .zero
    }
    let before = across
    across = before * turnAcross - up * turnUp
    up = before * turnUp + up * turnAcross
    dull += (noise - dull) * smoothing
    puff *= puffFade
    rise += (1 - rise) * 0.015
    return sides * (rise * (up.sum() + puff * (isBright ? noise - dull : dull)))
  }
}

/// Lets through the noise around one pitch, or all of it below, for both sides at once.
struct Filter {
  private var first = SIMD2<Float>.zero
  private var second = SIMD2<Float>.zero
  private var pitch: Float = 0
  private var width: Float = 1
  private var share: Float = 1
  /// Around the pitch.
  private(set) var band = SIMD2<Float>.zero
  /// Below it.
  private(set) var low = SIMD2<Float>.zero

  mutating func tune(_ hertz: Float, width: Float) {
    pitch = tan(.pi * min(hertz, 18_000) / rate)
    self.width = width
    share = 1 / (1 + pitch * (pitch + width))
  }

  mutating func next(_ sound: SIMD2<Float>) {
    let high = (sound - first * (pitch + width) - second) * share
    band = first + high * pitch
    low = second + band * pitch
    first = band + high * pitch
    second = low + band * pitch
  }
}

/// Noise that is always the same, so that the same run gives the same samples.
struct Noise {
  private var state: UInt32 = 0x9E37_79B9

  /// From -1 to 1.
  mutating func next() -> Float {
    state ^= state << 13
    state ^= state >> 17
    state ^= state << 5
    return Float(Int32(bitPattern: state)) / 2_147_483_648
  }
}
