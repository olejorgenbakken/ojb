import Driving
import Foundation

/// Makes every sample from the cues it is given. It allocates nothing after `init`.
struct Mixer {
  /// Nothing is ever louder than this. It is meant to be quiet beside what else is playing.
  static let volume: Float = 0.6
  /// How long the sound goes on when the game stops sending cues, as when its window is hidden.
  private static let patience = Int(rate * 0.3)
  private static let deepD: Float = 146.83

  private var cue: Cue?
  private var sinceCue = 0
  private var sinceEnd: Float = 0
  private var noise = Noise()

  private(set) var voices = [Voice](repeating: Voice(), count: 40)
  private let tune = Tune()
  private var sixteenth = 0
  private var untilNote = 0
  /// Samples left of the held breath after a hard landing.
  private var breath = 0

  /// Skis, rush of air, wind, rumble, music, everything.
  private var levels = SIMD8<Float>.zero
  private var wanted = SIMD8<Float>.zero
  /// The pitch of the skis, the rush and the rumble, and which side the wind comes from.
  private var tones: SIMD4<Float> = [700, 400, 100, 0]
  private var snow = SIMD2<Float>.zero
  private var skis = Filter()
  private var grain = Filter()
  private var rush = Filter()
  private var wind = Filter()
  private var rumble = Filter()
  private var clock: Float = 0

  /// Three sixteenths long, so the mountain answers in time.
  private var echo = [SIMD2<Float>](repeating: .zero, count: 3 * Tune.step)
  private var echoAt = 0
  private var untilControl = 0

  /// Silent, and will stay so until a cue says something else.
  private var isAsleep: Bool { wanted[5] == 0 && levels[5] < 1e-5 }

  mutating func render(
    _ new: Cue?, left: UnsafeMutableBufferPointer<Float>, right: UnsafeMutableBufferPointer<Float>
  ) {
    if let new {
      // What happened while it was off is not played when it is turned on.
      if let cue, cue.isOn, new.isOn, !isAsleep { react(to: new, after: cue) }
      cue = new
      sinceCue = 0
    } else {
      sinceCue = min(sinceCue + left.count, Self.patience)
    }
    wanted[5] = cue?.isOn == true && sinceCue < Self.patience ? 1 : 0
    guard !isAsleep, let cue else {
      levels[5] = 0
      left.update(repeating: 0)
      right.update(repeating: 0)
      return
    }
    for index in left.indices {
      if untilControl == 0 {
        untilControl = controlStep
        control(cue)
      }
      untilControl -= 1
      let sample = next()
      left[index] = sample.x
      right[index] = sample.y
    }
  }

  // MARK: What is always there

  private mutating func control(_ cue: Cue) {
    let seconds = Float(controlStep) / rate
    clock += seconds
    let isDriving = cue.status == .driving
    sinceEnd = isDriving ? 0 : sinceEnd + seconds
    let speed = isDriving ? cue.speed : 0
    let lean = abs(cue.lean)
    let near = max(0, 1 - cue.behind / 35)

    wanted[0] = cue.isInAir ? 0 : 0.55 * speed * speed.squareRoot() * (0.7 + 0.45 * lean)
    wanted[1] = speed * (cue.isInAir ? 0.12 : 0.03)
    wanted[2] = abs(cue.wind) / 5 * (isDriving ? cue.isInAir ? 0.55 : 0.2 : 0.1)
    // It rolls on over the sled at the end, and comes to rest.
    wanted[3] =
      isDriving
      ? 0.25 * near + 3.2 * near * near : cue.status == .over ? 3.2 * max(0, 1 - sinceEnd / 3) : 0
    // Large lumps that turn over, each in its own time.
    wanted[3] *= 0.7 + 0.18 * sin(clock * 10.5) + 0.12 * sin(clock * 7.3) + 0.1 * sin(clock * 5.7)
    breath = max(0, breath - controlStep)
    wanted[4] = breath > 0 ? 0 : 0.55

    let towards: SIMD4<Float> = [
      600 + 1200 * speed + 500 * lean, 350 + 500 * speed,
      // High enough at the end for the speaker of a phone, which has nothing below about 250.
      110 + 330 * near,
      max(-1, min(1, -cue.wind)),
    ]
    tones += (towards - tones) * 0.03
    skis.tune(tones[0], width: 1.1)
    grain.tune(28, width: 1.4)
    rush.tune(tones[1], width: 1.2)
    // Too little to be mistaken for a stronger wind.
    wind.tune(480 + 50 * abs(cue.wind) + 40 * sin(clock * 1.3) + 25 * sin(clock * 3.1), width: 0.5)
    rumble.tune(tones[2], width: 1)

    for index in voices.indices where voices[index].isPlaying { voices[index].control() }
    if isDriving {
      untilNote -= controlStep
      if untilNote <= 0 {
        untilNote += Tune.step
        play(cue)
        sixteenth = (sixteenth + 1) % Tune.length
      }
    }
  }

  private mutating func next() -> SIMD2<Float> {
    levels += (wanted - levels) * 0.0015
    let one: SIMD2<Float> = [noise.next(), noise.next()]
    // Turned around, so that the four of them do not move together.
    let other = SIMD2(one.y, -one.x)

    // Snow swallows what is high, or the skis would hiss.
    snow += (one - snow) * 0.3
    skis.next(snow)
    grain.next(other)
    rush.next(other)
    wind.next(one)
    rumble.next(other)
    let lean = tones[3]
    // Snow gives way in lumps.
    let crunch = max(0.2, min(2.2, 1 + 14 * grain.low.x))
    var sound = skis.band * (levels[0] * crunch) + rush.band * levels[1]
    sound += SIMD2(repeating: wind.band.x) * levels[2] * SIMD2(0.6 - 0.4 * lean, 0.6 + 0.4 * lean)
    sound += rumble.low * levels[3]

    var hits = SIMD2<Float>.zero
    var music = SIMD2<Float>.zero
    for index in voices.indices where voices[index].isPlaying {
      let sample = voices[index].next(one.x)
      if voices[index].isMusic { music += sample } else { hits += sample }
    }
    music *= levels[4]
    let back = echo[echoAt]
    // The other side answers. What is too faint to hear is dropped, since tiny numbers are slow.
    let kept = (music + hits * 0.5) * 0.22 + SIMD2(back.y, back.x) * 0.3
    echo[echoAt] = (kept * kept).max() < 1e-14 ? .zero : kept
    echoAt = echoAt + 1 == echo.count ? 0 : echoAt + 1
    // Low enough that the limit is only for the hardest hits.
    let all = (sound + hits + music + back) * 0.6
    let volume = levels[5] * Self.volume
    return [Self.soft(all.x) * volume, Self.soft(all.y) * volume]
  }

  /// As it is up to a half, and then gently closer to 1 without reaching it.
  private static func soft(_ sound: Float) -> Float {
    let over = abs(sound) - 0.5
    return over < 0 ? sound : (0.5 + over / (1 + 2 * over)) * (sound < 0 ? -1 : 1)
  }
}

// MARK: What happens once

extension Mixer {
  private mutating func hit(
    _ material: Material, _ hertz: Float, _ level: Float, side: Float = 0, wait: Float = 0,
    octaves: Float = 0, isMusic: Bool = false
  ) {
    // With no room left it is not heard, which is better than cutting off another one.
    guard let free = voices.firstIndex(where: { !$0.isPlaying }) else { return }
    voices[free] = Voice(
      material, hertz: hertz, level: level, side: side, wait: wait, octaves: octaves,
      isMusic: isMusic)
  }

  /// Semitones above the D that the music rests on.
  private static func pitch(_ semitones: Float) -> Float { deepD * exp2(semitones / 12) }

  private mutating func react(to new: Cue, after old: Cue) {
    if new.jumps != old.jumps { hit(.tub, 175, 0.55, octaves: 5) }
    if new.landings != old.landings {
      hit(.tub, 135 - 25 * new.landing, 0.75 * new.landing, octaves: -1.2)
      hit(.bucket, 330, 0.12 * new.landing, side: 0.2, wait: 0.015)
      if new.landing > 1.2 { breath = 2 * Tune.step }
    }
    if new.parts < old.parts { clatter() }
    if new.gifts > old.gifts {
      let notes: SIMD4<Float> = [12, 14, 19, 24]
      for index in notes.indices {
        hit(.bottle, Self.pitch(notes[index] + 12), 0.45, side: 0.2, wait: Float(index) * 0.08)
      }
    }
    if new.losses > old.losses {
      hit(.bucket, 392, 0.36, side: -0.1)
      hit(.string, Self.pitch(9), 0.55, wait: 0.12, octaves: -0.3)
      hit(.string, Self.pitch(3), 0.6, wait: 0.34, octaves: -0.8)
    }
    guard new.status != old.status else { return }
    sixteenth = 0
    untilNote = 0
    switch new.status {
    case .driving: break
    case .finished: finish()
    case .over: end()
    }
  }

  /// A part comes loose, and bounces away behind to one side.
  private mutating func clatter() {
    breath = 3 * Tune.step
    let side: Float = noise.next() < 0 ? -1 : 1
    var wait: Float = 0.08
    var gap: Float = 0.2
    for bounce in 0..<9 {
      let far = Float(bounce) / 9
      let hertz = 420 + 260 * abs(noise.next())
      hit(
        bounce % 3 == 2 ? .spoon : .bucket, bounce % 3 == 2 ? 3 * hertz : hertz, 0.42 * (1 - far),
        side: side * far, wait: wait)
      wait += gap * (1 + 0.3 * noise.next())
      gap *= 0.8
    }
  }

  /// Up in steps, a wait, and one last knock on the tub.
  private mutating func finish() {
    let notes: SIMD4<Float> = [0, 7, 9, 14]
    for index in notes.indices {
      let wait = Float(index) * 0.174
      hit(.string, Self.pitch(notes[index]), 0.45, side: -0.2, wait: wait)
      hit(.bottle, Self.pitch(notes[index] + 24), 0.22, side: 0.3, wait: wait + 0.03)
    }
    hit(.tub, 110, 0.5, wait: 1.05)
    hit(.string, Self.pitch(0), 0.45, wait: 1.05)
    hit(.string, Self.pitch(12), 0.35, side: -0.2, wait: 1.07)
    hit(.bottle, Self.pitch(33), 0.25, side: 0.3, wait: 1.1)
  }

  /// Down in steps that get slower, and a spoon that lands last.
  private mutating func end() {
    clatter()
    var wait: Float = 0.7
    let notes: SIMD4<Float> = [12, 9, 3, 0]
    for index in notes.indices {
      hit(.string, Self.pitch(notes[index]), 0.45, wait: wait, octaves: -0.12)
      wait += 0.26 + 0.09 * Float(index)
    }
    hit(.spoon, 2300, 0.25, side: 0.4, wait: 2.7)
    hit(.spoon, 2500, 0.15, side: 0.45, wait: 2.86)
  }

  // MARK: The music

  /// What is heard in this sixteenth. More things join as the avalanche comes nearer.
  private mutating func play(_ cue: Cue) {
    let touch = 1 + 0.15 * noise.next()
    if sixteenth % 8 == 0 { hit(.tub, 98, 0.3 * touch, isMusic: true) }
    if let note = tune.low(at: sixteenth) {
      hit(.string, Self.pitch(note), 0.5 * touch, side: -0.25, isMusic: true)
    }
    if let note = tune.high(at: sixteenth) {
      hit(.bottle, Self.pitch(note + 24), 0.26 * touch, side: 0.3, isMusic: true)
      if cue.behind < 12 {
        hit(
          .bottle, Self.pitch(note + 36), 0.13 * touch, side: -0.4,
          wait: Float(Tune.step) / rate, isMusic: true)
      }
    }
    if cue.isInBend {
      hit(.washboard, 0, sixteenth % 4 == 2 ? 0.3 : 0.14, side: 0.5, isMusic: true)
    }
    if cue.behind < 20, sixteenth % 4 == 2 {
      let near = 1 - max(0, cue.behind) / 20
      hit(
        .string, Self.pitch(tune.root(at: sixteenth) - 12), 0.35 + 0.3 * near, isMusic: true)
    }
    if cue.behind < 12 {
      let isStrong = sixteenth % 8 % 3 == 0
      hit(.spoon, 2100, isStrong ? 0.3 : 0.12, side: -0.5, isMusic: true)
    }
  }
}
