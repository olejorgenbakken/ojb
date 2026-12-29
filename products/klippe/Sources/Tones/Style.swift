/// The character of the sound. What is heard, and when, is the same in all of them.
public enum Style: String, CaseIterable, Sendable {
  /// A worn rally car, with dry drums and struck metal.
  case gravel
  /// A small car of wood, warm and round.
  case toybox
  /// A lean machine, where the engine is the bass.
  case pulse
}

/// What a style is made of. It is made once, before anything is played.
struct Kit {
  /// Five notes in an octave, in semitones. Everything with a pitch uses them, so nothing is out of tune.
  let scale: [Float]
  /// The note each bar rests on.
  let chords: [Float]
  /// How much later every other sixteenth is, as a share of one.
  var swing: Float = 0

  let engine: Engine
  /// How loud the wheels are, and how much the road crunches.
  let wheels: Float
  let crunch: Float

  /// The landing, and the note that rises with the row.
  let thud: Material
  let ring: Material
  var ringLevel: Float = 1
  let jump: Material
  /// What is torn off and falls.
  let scrap: Material

  let deep: Material
  let knock: Material
  let shaker: Material
  let bass: Material
  let lead: Material
  var leadLevel: Float = 1
  var drumLevel: Float = 1
  /// So that the three are as loud as each other.
  let volume: Float

  /// How hard each is played in each sixteenth.
  let deepBeats: [Float]
  let knockBeats: [Float]
  let shakerBeats: [Float]
  /// Steps in the scale above the note of the bar.
  let bassLine: [Int?]
  /// Two bars for each phrase, and long rests, so that it can be heard for an hour.
  let phrases: [[Int?]]
  /// Joins when the row is long.
  let answer: [Int?]

  struct Engine {
    /// Turns a second at the highest speed on level road.
    let hertz: Float
    /// How strong each half turn is.
    let orders: SIMD4<Float>
    /// How hard it is driven, and how much of it is noise.
    let drive: Float
    let rough: Float
    /// How much it stutters, as a small one does.
    let putt: Float
    let level: Float
    /// Around where it is heard. The speaker of a phone has little below 200.
    let tone: Float
    /// Whether it plays notes of the music in time with it, and not whatever the speed gives.
    var isInTune = false
  }
}

extension Kit {
  private static func beats(_ text: String) -> [Float] {
    text.filter { $0 != " " }.map { Float($0.wholeNumberValue ?? 0) / 9 }
  }
  private static func line(_ text: String) -> [Int?] {
    text.filter { $0 != " " }.map(\.wholeNumberValue)
  }
  private static var rest: String { String(repeating: ".", count: 32) }

  init(_ style: Style) {
    switch style {
    case .gravel: self = Self.gravel
    case .toybox: self = Self.toybox
    case .pulse: self = Self.pulse
    }
  }

  private static var gravel: Kit {
    Kit(
      scale: [0, 3, 5, 7, 10], chords: [0, 0, 0, 0, 3, 3, -2, -2],
      engine: Engine(
        hertz: 112, orders: [0.55, 1, 0.35, 0.3], drive: 2.6, rough: 0.5, putt: 0.4, level: 0.17, tone: 620),
      wheels: 0.6, crunch: 14,
      thud: Material(
        ratios: [1, 1.8, 2.9, 4.6], levels: [1, 0.7, 0.45, 0.25], seconds: [0.3, 0.24, 0.16, 0.09],
        puff: 0.9, puffSeconds: 0.13, dullness: 0.75),
      // A pipe that hangs free.
      ring: Material(
        ratios: [1, 2.76, 5.4, 8.9], levels: [0.9, 0.4, 0.16, 0.06], seconds: [0.5, 0.26, 0.12, 0.05],
        puff: 0.2, puffSeconds: 0.015, dullness: 0.4),
      jump: Material(
        ratios: [1, 1.5, 2.6, 3.9], levels: [0.8, 0.45, 0.25, 0.1], seconds: [0.24, 0.16, 0.1, 0.06],
        puff: 0.5, puffSeconds: 0.06, dullness: 0.6),
      scrap: .bucket,
      deep: Material(
        ratios: [1, 1.59, 2.14, 3.2], levels: [1, 0.5, 0.35, 0.2], seconds: [0.4, 0.22, 0.16, 0.08],
        puff: 0.35, puffSeconds: 0.03, dullness: 0.8),
      knock: Material(
        ratios: [1, 1.7, 2.6, 4.1], levels: [0.8, 0.6, 0.3, 0.2], seconds: [0.07, 0.06, 0.04, 0.03],
        puff: 0.35, puffSeconds: 0.02, dullness: 0.4),
      shaker: Material(puff: 1, puffSeconds: 0.05, dullness: 0.7, isBright: true, attack: 0.008),
      bass: Material(
        ratios: [1, 2, 3.01, 4.03], levels: [0.8, 0.7, 0.5, 0.25], seconds: [0.55, 0.45, 0.28, 0.14],
        puff: 0.2, puffSeconds: 0.02, dullness: 0.6),
      lead: Material(
        ratios: [1, 2, 3.01, 4.02], levels: [0.8, 0.6, 0.4, 0.25], seconds: [0.7, 0.45, 0.3, 0.2],
        puff: 0.15, puffSeconds: 0.015, dullness: 0.5),
      leadLevel: 0.9, drumLevel: 1.3, volume: 1.08,
      deepBeats: beats("9.....5...7..... 9.....5...7..4.."),
      knockBeats: beats("....7.......7..3 ....7..2....7.4."),
      shakerBeats: beats("4.7.4.7.4.7.4.7. 4.7.4.7.4.7.4577"),
      bassLine: line("0.....0...3.4... 0.....0.....2.1."),
      phrases: [
        line("....5...4..3.... ..........3.4..."), line(rest), line("....7...5..4.... 3..............."),
        line(rest), line("....5..7..5.4... ....3...4......."), line(rest), line(rest), line(rest),
      ],
      answer: line("5..7..5.8..7..5. 5..7..5.9..8..7."))
  }

  private static var toybox: Kit {
    Kit(
      scale: [0, 2, 4, 7, 9], chords: [0, 0, -3, -3, 5, 5, 7, 7], swing: 0.3,
      engine: Engine(
        hertz: 120, orders: [0.35, 1, 0.12, 0.1], drive: 0.4, rough: 0.02, putt: 0.06, level: 0.14, tone: 330),
      wheels: 0.16, crunch: 0.8,
      thud: Material(
        ratios: [1, 2.1, 3.4, 5], levels: [1, 0.6, 0.25, 0.08], seconds: [0.26, 0.18, 0.09, 0.05],
        puff: 0.35, puffSeconds: 0.05, dullness: 0.9),
      // A small bar with a comb under it.
      ring: Material(
        ratios: [1, 2, 4.02, 6.8], levels: [1, 0.22, 0.2, 0.06], seconds: [0.8, 0.4, 0.2, 0.08],
        puff: 0.06, puffSeconds: 0.01, dullness: 0.6),
      jump: Material(
        ratios: [1, 2, 3, 4], levels: [1, 0.3, 0.12, 0.04], seconds: [0.22, 0.14, 0.08, 0.05],
        puff: 0.1, puffSeconds: 0.03, dullness: 0.9),
      scrap: Material(
        ratios: [1, 2.6, 4.3, 6.2], levels: [1, 0.4, 0.2, 0.08], seconds: [0.12, 0.08, 0.05, 0.03],
        puff: 0.15, puffSeconds: 0.015, dullness: 0.6),
      deep: Material(
        ratios: [1, 2, 3.1, 4.4], levels: [1, 0.5, 0.12, 0.05], seconds: [0.3, 0.2, 0.1, 0.05],
        puff: 0.12, puffSeconds: 0.03, dullness: 0.92),
      knock: Material(
        ratios: [1, 2.4, 4, 5.8], levels: [1, 0.35, 0.12, 0.05], seconds: [0.08, 0.05, 0.03, 0.02],
        puff: 0.1, puffSeconds: 0.01, dullness: 0.7),
      shaker: Material(puff: 1, puffSeconds: 0.08, dullness: 0.5, isBright: true, attack: 0.015),
      bass: Material(
        ratios: [1, 2, 3, 4], levels: [1, 0.55, 0.2, 0.06], seconds: [0.7, 0.45, 0.2, 0.1],
        puff: 0.08, puffSeconds: 0.02, dullness: 0.85),
      lead: Material(
        ratios: [1, 3.93, 9.2, 12], levels: [1, 0.22, 0.05, 0], seconds: [0.55, 0.16, 0.06, 0.05],
        puff: 0.08, puffSeconds: 0.012, dullness: 0.8),
      leadLevel: 1.6, drumLevel: 0.7, volume: 1.1,
      deepBeats: beats("8.......6.....3. 8.......6..3...."),
      knockBeats: beats("....5.......5... ....5.....2.5..3"),
      shakerBeats: beats("3.6.3.6.3.6.3.6. 3.6.3.6.3.6.3664"),
      bassLine: line("0.....3.0...3... 0.....3.4...3.1."),
      phrases: [
        line("5..7..8...7.5... ....4..5........"), line(rest), line("7..8..9...8.7... ....5..7........"),
        line(rest), line("5.4.5..7........ 8.7.5..4........"), line(rest),
        line("....5...7...9... 8..............."), line(rest),
      ],
      answer: line("5.8.7.8.5.8.7.8. 5.8.7.8.9.8.7.5."))
  }

  private static var pulse: Kit {
    Kit(
      scale: [0, 2, 3, 7, 10], chords: [0, 0, 0, 0, -4, -4, -2, -2],
      engine: Engine(
        hertz: 146.83, orders: [0.7, 1, 0.5, 0.35], drive: 1.5, rough: 0.05, putt: 0, level: 0.24, tone: 700,
        isInTune: true),
      wheels: 0.45, crunch: 4,
      thud: Material(
        ratios: [1, 2, 3, 5], levels: [1, 0.6, 0.4, 0.2], seconds: [0.24, 0.14, 0.08, 0.04],
        puff: 0.4, puffSeconds: 0.03, dullness: 0.5),
      // Nearly the same pitch twice, which makes it shimmer.
      ring: Material(
        ratios: [1, 2.005, 3, 5.01], levels: [0.8, 0.5, 0.3, 0.2], seconds: [0.4, 0.3, 0.2, 0.12],
        puff: 0.04, puffSeconds: 0.005, dullness: 0.3),
      ringLevel: 1.35,
      jump: Material(
        ratios: [1, 2, 3, 4], levels: [0.8, 0.4, 0.3, 0.2], seconds: [0.2, 0.15, 0.12, 0.08],
        puff: 0.12, puffSeconds: 0.02, dullness: 0.3),
      scrap: Material(
        ratios: [1, 1.41, 2.83, 4.2], levels: [0.7, 0.7, 0.4, 0.2], seconds: [0.16, 0.14, 0.08, 0.05],
        puff: 0.5, puffSeconds: 0.02, dullness: 0.2),
      deep: Material(
        ratios: [1, 2, 3, 4], levels: [1, 0.45, 0.2, 0.1], seconds: [0.28, 0.13, 0.07, 0.04],
        puff: 0.25, puffSeconds: 0.006, dullness: 0.4),
      knock: Material(
        ratios: [1, 1.5, 2.3, 3.1], levels: [0.3, 0.2, 0.1, 0.1], seconds: [0.08, 0.06, 0.04, 0.03],
        puff: 0.9, puffSeconds: 0.07, dullness: 0.4),
      shaker: Material(puff: 1, puffSeconds: 0.025, dullness: 0.25, isBright: true),
      bass: Material(
        ratios: [1, 2, 3, 4], levels: [0.7, 0.6, 0.45, 0.3], seconds: [0.3, 0.2, 0.13, 0.08],
        puff: 0.05, puffSeconds: 0.005, dullness: 0.4),
      lead: Material(
        ratios: [1, 2, 3, 4], levels: [0.7, 0.35, 0.3, 0.12], seconds: [0.35, 0.22, 0.14, 0.08]),
      volume: 1.15,
      deepBeats: beats("9.....7...8..... 9.....7...8....5"),
      knockBeats: beats("........8....... ........8......3"),
      shakerBeats: beats("..6...6...6...6. ..6...6...6.3.63"),
      bassLine: line("0..0..5.0..0..3. 0..0..5.0.4.3.1."),
      phrases: [
        line("5...7.8.....7... 5..............."), line("5...7.8.....9... 8..............."), line(rest),
        line(rest), line("9..8..7..5...... 7..............."), line(rest), line(rest), line(rest),
      ],
      answer: line("5.7.8.5.7.9.7.8. 5.7.8.5.7.9.8.7."))
  }
}
