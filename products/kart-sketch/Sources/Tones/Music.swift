import Driving

/// Where the music is. A beat is as long as a jump on level ground, 86 in a minute.
struct Music {
  /// Samples in a sixteenth.
  static let step = 60 * Int(rate) / 86 / 4

  /// It goes on from track to track, or each of them would begin with the same bars.
  var sixteenth = 0
  var untilNote: Float = 0
}

extension Mixer {
  /// What is heard in this sixteenth. The drums drive, more joins as the row gets longer, and the storm
  /// has a heart that beats faster the nearer it is.
  mutating func play(_ cue: Cue) {
    let now = music.sixteenth
    music.sixteenth += 1
    let isCalm = cue.stage == .waiting || cue.stage == .workshop
    let bar = now / 16
    if now % 16 == 0 { root = kit.chords[bar % 8] + Self.shift(in: cue.weather) }
    if cue.stage == .driving { beat(cue, at: now % 16) }
    guard cue.hasMusic, isCalm || cue.stage == .driving else { return }
    let at = now % 32
    let late = now % 2 == 1 ? kit.swing * Float(Music.step) / rate : 0
    let touch = 1 + 0.12 * chance()

    if let step = kit.bassLine[at] {
      strike(kit.bass, step, 0.3 * touch, octave: -1, side: -0.1, wait: late, isMusic: true)
    }
    if let step = kit.phrases[bar / 2 % 8][at], cue.behind > 12 {
      strike(kit.lead, step, (isCalm ? 0.12 : 0.17) * kit.leadLevel * touch, octave: 1, side: 0.3, wait: late, isMusic: true)
    }
    guard !isCalm else { return }

    let strong = kit.deepBeats[at]
    if strong > 0 { hit(kit.deep, 82, 0.42 * kit.drumLevel * strong * touch, octaves: -0.9, isMusic: true) }
    let knock = kit.knockBeats[at]
    if knock > 0 { hit(kit.knock, 410, 0.26 * kit.drumLevel * knock * touch, side: 0.15, wait: late, isMusic: true) }
    // Wind needs the room that a shaker takes.
    let shake = kit.shakerBeats[at]
    if shake > 0, cue.row >= 3, cue.weather != .windy {
      hit(kit.shaker, 0, 0.13 * kit.drumLevel * shake * touch, side: -0.35, wait: late, isMusic: true)
    }
    if cue.row >= 7, cue.behind > 12, let step = kit.answer[at] {
      strike(kit.lead, step, 0.075 * kit.leadLevel * touch, octave: 2, side: -0.45, wait: late, isMusic: true)
    }
  }

  /// The heart of the storm: two beats close together, and then without a rest. It says how near the storm
  /// is, so it is there without music too.
  private mutating func beat(_ cue: Cue, at sixteenth: Int) {
    guard cue.behind < 24 else { return }
    let near = 1 - max(0, cue.behind) / 24
    let every = cue.behind < 7 ? 2 : cue.behind < 14 ? 4 : 8
    let isSecond = every > 2 && sixteenth % every == 1
    guard sixteenth % every == 0 || isSecond else { return }
    let level = (0.16 + 0.34 * near) * (isSecond ? 0.6 : 1)
    hit(.heart, 118 + 30 * near, level, octaves: -0.6)
    // A half step above the note of the bar pulls at it.
    if cue.behind < 7, sixteenth % 4 == 0 {
      hit(kit.bass, Self.hertz(root + (sixteenth % 8 == 0 ? 0 : 1)), 0.2, side: 0.1)
    }
  }

  /// Each weather has its own height, in semitones.
  private static func shift(in weather: Weather) -> Float {
    switch weather {
    case .clear: 0
    case .rain: -2
    case .dust: -3
    case .heat: 2
    case .windy: 3
    }
  }
}

extension Material {
  /// Most of it is an octave or two above, or a phone would play nothing of it.
  fileprivate static var heart: Material {
    Material(
      ratios: [1, 2, 3, 4.1], levels: [0.8, 0.7, 0.4, 0.15], seconds: [0.26, 0.2, 0.12, 0.06],
      puff: 0.12, puffSeconds: 0.03, dullness: 0.92)
  }
}
