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
  /// What is heard in this sixteenth. It begins with little more than the bass, and the drums join as the
  /// track and the run go on. More joins as the row gets longer.
  mutating func play(_ cue: Cue) {
    let now = music.sixteenth
    music.sixteenth += 1
    let isCalm = cue.stage == .waiting || cue.stage == .workshop
    let bar = now / 16
    if now % 16 == 0 { root = kit.chords[bar % 8] + Self.shift(in: cue) }
    guard cue.hasMusic, isCalm || cue.stage == .driving else { return }
    let at = now % 32
    let late = now % 2 == 1 ? kit.swing * Float(Music.step) / rate : 0
    let touch = 1 + 0.12 * chance()

    if let step = kit.bassLine[at] {
      strike(kit.bass, step, 0.3 * touch, octave: -1, side: -0.1, wait: late, isMusic: true)
    }
    if let step = kit.phrases[bar / 2 % 8][at] {
      strike(kit.lead, step, (isCalm ? 0.12 : 0.17) * kit.leadLevel * touch, octave: 1, side: 0.3, wait: late, isMusic: true)
    }
    guard !isCalm else { return }

    let drums = kit.drumLevel * (0.6 + 0.5 * cue.intensity)
    let strong = kit.deepBeats[at]
    if strong > 0, cue.intensity > 0.12 { hit(kit.deep, 82, 0.42 * drums * strong * touch, octaves: -0.9, isMusic: true) }
    let knock = kit.knockBeats[at]
    if knock > 0, cue.intensity > 0.3 { hit(kit.knock, 410, 0.26 * drums * knock * touch, side: 0.15, wait: late, isMusic: true) }
    // Wind needs the room that a shaker takes.
    let shake = kit.shakerBeats[at]
    if shake > 0, cue.row >= 3 || cue.intensity > 0.55, !cue.weather.contains(.windy) {
      hit(kit.shaker, 0, 0.13 * drums * shake * touch, side: -0.35, wait: late, isMusic: true)
    }
    if cue.row >= 7 || cue.intensity > 0.8, let step = kit.answer[at] {
      strike(kit.lead, step, 0.075 * kit.leadLevel * touch, octave: 2, side: -0.45, wait: late, isMusic: true)
    }
  }

  /// Each biome has its own height, in semitones, and bad weather lowers it a little.
  private static func shift(in cue: Cue) -> Float {
    let biome: Float =
      switch cue.biome {
      case .canyon: 0
      case .desert: 3
      case .forest: -2
      case .peaks: 5
      case .sea: -4
      case .roofs: 2
      case .sky: 4
      case .mine: -5
      case .nightCity: 1
      case .moon: -3
      case .harbour: -1
      case .beach: 4
      case .fjord: -4
      case .swamp: -5
      case .ruins: 1
      }
    return biome - (cue.weather.contains(.dust) ? 2 : 0) - (cue.weather.contains(.rain) ? 1 : 0)
  }
}
