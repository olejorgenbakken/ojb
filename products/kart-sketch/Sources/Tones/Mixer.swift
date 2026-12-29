import Foundation

/// Makes every sample from the cues it is given. It allocates nothing after `init`.
struct Mixer {
  /// Nothing is ever louder than this. It is meant to be quiet beside what else is playing.
  static let volume: Float = 0.6
  /// How long the sound goes on when the game stops sending cues, as when its window is hidden.
  private static let patience = Int(rate * 0.3)

  let kit: Kit
  private var cue: Cue?
  private var sinceCue = 0
  private var noise = Noise()

  // Used by what happens once and by the music, in their own files.
  var voices = [Voice](repeating: Voice(), count: 56)
  var music = Music()
  /// Semitones from the lowest D, for the music and for everything that must fit it.
  var root: Float = 0
  /// How much the rest makes room for what just happened, from 0 to 1.
  var duck: Float = 0
  /// How much the engine is pushed by a boost.
  var flare: Float = 0
  /// The pitch of everything. It follows the pace.
  private(set) var pitch: Float = 1

  /// Which level belongs to which of the things that are always there.
  private enum Level {
    static let engine = 0, wheels = 1, rattle = 2, rush = 3, wind = 4, storm = 5, sand = 6, rain = 7
    static let skid = 8, edge = 9, inside = 10, depth = 11, whistle = 12, heat = 13, music = 14, all = 15
  }
  private var wanted = SIMD16<Float>.zero
  private var levels = SIMD16<Float>.zero
  /// Which tone in `hums` is which.
  private enum Hum {
    static let engine = 0, edge = 1, gate = 2, inside = 3, putt = 4, depth = 5, whistle = 6, heat = 7
  }
  private var hums = Hums()
  private var hertz: SIMD8<Float> = [30, 600, 16, 150, 10, 700, 600, 1900]
  /// Which side the wind comes from, and how much of what is high gets through.
  private var side: Float = 0
  private var openness: Float = 1

  private var engine = Filter()
  private var wheels = Filter()
  private var grain = Filter()
  private var rush = Filter()
  private var wind = Filter()
  private var rumble = Filter()
  private var sand = Filter()
  private var skid = Filter()
  /// What is taken from the rain, from slow time and from everything.
  private var low = SIMD2<Float>.zero
  private var dull = SIMD2<Float>.zero
  private var deepest = SIMD2<Float>.zero
  private var clock: Float = 0
  private var sinceEnd: Float = 0

  /// Three sixteenths long, so the canyon answers in time.
  private var echo = [SIMD2<Float>](repeating: .zero, count: 3 * Music.step)
  private var echoAt = 0
  private var untilControl = 0

  init(_ style: Style) { kit = Kit(style) }

  /// Silent, and will stay so until a cue says something else.
  private var isAsleep: Bool { wanted[Level.all] == 0 && levels[Level.all] < 1e-5 }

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
    wanted[Level.all] = cue?.isOn == true && sinceCue < Self.patience ? 1 : 0
    guard !isAsleep, let cue else {
      levels[Level.all] = 0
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

  /// From -1 to 1, the same each time the same is played.
  mutating func chance() -> Float { noise.next() }

  // MARK: What is always there

  private mutating func control(_ cue: Cue) {
    let seconds = Float(controlStep) / rate
    clock += seconds
    sinceEnd = cue.stage == .over ? sinceEnd + seconds : 0
    duck *= 1 - seconds / 0.16
    flare *= 1 - seconds / 0.35
    // A quarter lower at the slowest, so that the time is felt and the music still knows where it is.
    pitch += ((cue.pace + 1) / 2 - pitch) * 0.03
    let open: Float = min(1, exp((cue.pace - 1) * 5.5)) * (1 - 0.6 * (cue.weather == .dust ? cue.strength : 0))
    openness += (open - openness) * 0.02

    level(cue)
    tune(cue)
    for index in voices.indices where voices[index].isPlaying { voices[index].control(pace: pitch) }
    music.untilNote -= Float(controlStep) * pitch
    if music.untilNote <= 0 {
      music.untilNote += Float(Music.step)
      play(cue)
    }
  }

  private mutating func level(_ cue: Cue) {
    let isMoving = cue.stage == .driving || cue.stage == .finished
    let speed = isMoving ? cue.speed : 0
    let near = max(0, 1 - cue.behind / 30)
    let lost = Float(max(0, 4 - cue.parts))
    let onRoad: Float = cue.isInAir ? 0 : 1
    let wet = cue.weather == .rain ? cue.strength : 0
    let load = 0.75 + 0.25 * min(1, abs(cue.lean)) + 0.5 * flare
    // The engine steps back for what helps the player drive.
    let room = 1 - 0.45 * max(cue.edge, duck)

    wanted[Level.engine] = isMoving ? kit.engine.level * (0.5 + 0.5 * speed) * load * (cue.isInAir ? 0.75 : 1) * room : 0
    if cue.stage == .waiting { wanted[Level.engine] = 0.3 * kit.engine.level }
    // It is played in sixteenths, each of them dying away.
    if kit.engine.isInTune { wanted[Level.engine] *= 0.35 + 0.9 * music.untilNote / Float(Music.step) }
    wanted[Level.wheels] = onRoad * 0.3 * kit.wheels * speed * speed.squareRoot() * room
    wanted[Level.rattle] = isMoving ? 0.05 * lost * speed * (0.5 + 0.5 * onRoad) : 0
    wanted[Level.rush] = speed * (cue.isInAir ? 0.1 : 0.015)
    // Stronger towards the jump it is about to push.
    let push = min(1.4, abs(cue.wind) / 5)
    wanted[Level.wind] = isMoving ? push * (cue.isInAir ? 0.4 : 0.07 + 0.28 * cue.edge) : 0.05 * push
    wanted[Level.whistle] = isMoving ? 0.035 * push * push * (cue.isInAir ? 1 : cue.edge) : 0

    // It rolls on over the car at the end, and comes to rest. Large lumps turn over, each in its own time.
    let lumps = 0.7 + 0.18 * sin(clock * 10.5) + 0.12 * sin(clock * 7.3) + 0.1 * sin(clock * 5.7)
    let closeness =
      switch cue.stage {
      case .driving: 0.12 * near + 1.1 * near * near
      case .over: 1.2 * max(0, 1 - sinceEnd / 3)
      case .waiting, .finished, .workshop: Float(0)
      }
    wanted[Level.storm] = closeness * lumps
    wanted[Level.sand] = 0.16 * closeness * closeness * (1.4 - lumps)

    wanted[Level.rain] = wet * (isMoving ? 0.035 + 0.045 * onRoad * speed : 0.025)
    wanted[Level.heat] = cue.weather == .heat ? 0.006 * cue.strength * (0.6 + 0.4 * sin(clock * 0.9)) : 0
    wanted[Level.skid] = max(0, -cue.bend) * 0.2 * speed
    wanted[Level.inside] = max(0, cue.bend) * 0.05 * min(1, speed)
    wanted[Level.edge] = cue.edge > 0 ? 0.08 + 0.24 * cue.edge : 0
    // At once when it is clear that the road is missed.
    wanted[Level.depth] = isMoving ? 0.14 * min(1, max(0, cue.depth - 0.4)) : 0
    let calm: Float = cue.stage == .workshop ? 1.3 : 1
    let quiet = (1 - 0.65 * duck) * (1 - 0.25 * cue.edge) * (cue.depth > 0.4 ? 0.4 : 1)
    wanted[Level.music] = cue.hasMusic ? calm * quiet : 0
  }

  private mutating func tune(_ cue: Cue) {
    let speed = cue.speed
    let near = max(0, 1 - cue.behind / 30)
    let wet = cue.weather == .rain ? cue.strength : 0
    let note = Self.hertz(root + 12)
    let edge = kit.scale[3]

    var towards = SIMD8<Float>.zero
    towards[Hum.engine] = turns(cue) / 2
    towards[Hum.edge] = note * exp2((edge + 5 * cue.edge) / 12) * 2
    // As stones under the wheels, faster the closer it is.
    towards[Hum.gate] = 11 + 13 * cue.edge
    let rise = exp2(max(0, speed - 1) * 1.6)
    towards[Hum.inside] = note * rise / 2
    towards[Hum.putt] = towards[Hum.engine] / 4
    towards[Hum.depth] = 900 * exp2(-0.16 * cue.depth)
    // Higher from the right, for a phone that plays both sides as one.
    towards[Hum.whistle] = (cue.wind < 0 ? 960 : 640) * (1 + 0.03 * sin(clock * 5) + 0.04 * sin(clock * 1.7))
    towards[Hum.heat] = 1880 + 25 * sin(clock * 2.3)
    hertz += (towards * pitch - hertz) * 0.06
    hums.tune(hertz)

    side += (max(-1, min(1, -cue.wind)) - side) * 0.03
    engine.tune((kit.engine.tone * (0.75 + 0.35 * speed + 0.7 * flare)) * pitch, width: 0.9)
    wheels.tune((700 + 500 * speed + 400 * abs(cue.lean) + 1200 * wet) * pitch, width: 1.1 + wet)
    grain.tune(28, width: 1.4)
    rush.tune(420 + 500 * speed, width: 1.2)
    // Too little to be mistaken for a stronger wind.
    wind.tune(520 + 60 * abs(cue.wind) + 40 * sin(clock * 1.3) + 25 * sin(clock * 3.1), width: 0.5)
    // High enough when it is near for the speaker of a phone, which has nothing below about 250.
    rumble.tune((130 + 330 * near) * pitch, width: 1)
    sand.tune(3200, width: 0.8)
    skid.tune((1050 + 250 * abs(cue.lean)) * pitch, width: 0.35)
  }

  /// How fast the engine turns. It has gears, so that it has something to do when the speed comes back.
  private func turns(_ cue: Cue) -> Float {
    let speed = cue.speed
    let within: Float =
      switch speed {
      case ..<0.01: 0.42
      case ..<0.35: 0.55 + 0.45 * speed / 0.35
      case ..<0.65: 0.62 + 0.38 * (speed - 0.35) / 0.3
      case ..<0.92: 0.7 + 0.3 * (speed - 0.65) / 0.27
      default: 0.8 + 0.7 * (speed - 0.92)
      }
    guard cue.stage != .waiting else { return 0.42 * kit.engine.hertz }
    guard !kit.engine.isInTune else {
      // One of the notes of the chord, and an octave of them for a car at its fastest.
      let step: Float = within < 0.6 ? -12 : within < 0.79 ? -5 : speed < 1.1 ? 0 : speed < 1.2 ? 7 : 12
      return Self.hertz(root + step) * (1 + 0.4 * flare) * (cue.isInAir ? 1.06 : 1)
    }
    return kit.engine.hertz * (within + 0.25 * flare) * (cue.isInAir ? 1.14 : 1) * (1 + 0.006 * sin(clock * 9))
  }

  private mutating func next() -> SIMD2<Float> {
    levels += (wanted - levels) * 0.0015
    let one: SIMD2<Float> = [noise.next(), noise.next()]
    // Turned around, so that the four of them do not move together.
    let other = SIMD2(one.y, -one.x)
    hums.next()

    // The engine: every other turn is a little different, and each one spits.
    let turns = hums.overtones(of: Hum.engine)
    let spit = max(0, turns.y)
    let push = (turns * kit.engine.orders).sum() * kit.engine.drive
    let drive = push + one.x * kit.engine.rough * spit * spit
    engine.next(SIMD2(repeating: drive / (1 + abs(drive))))
    let putt = 1 - kit.engine.putt * (0.5 + 0.5 * hums.up[Hum.putt])
    var bed = (engine.band * 1.4 + engine.low * 0.25) * (levels[Level.engine] * putt)
    let loose = max(0, turns.x)
    bed += (one - other) * (levels[Level.rattle] * loose * loose * loose * loose)

    // Gravel gives way in lumps.
    wheels.next(one)
    grain.next(other)
    bed += wheels.band * (levels[Level.wheels] * max(0.2, min(2.2, 1 + kit.crunch * grain.low.x)))
    rush.next(other)
    bed += rush.band * levels[Level.rush]
    skid.next(one)
    bed += skid.band * levels[Level.skid]
    low += (one - low) * 0.5
    bed += (one - low) * levels[Level.rain]
    let heat = hums.up[Hum.heat]
    bed += SIMD2(heat, -heat) * levels[Level.heat] * grain.band.x * 12

    wind.next(one)
    let from = SIMD2(0.6 - 0.4 * side, 0.6 + 0.4 * side)
    var help = from * (wind.band.x * levels[Level.wind] + hums.up[Hum.whistle] * levels[Level.whistle])
    let gate = max(0, hums.up[Hum.gate])
    let edge = hums.overtones(of: Hum.edge)
    let stones = 0.5 * edge.x + 0.2 * edge.z + 1.7 * wheels.band.x
    help += SIMD2(repeating: stones * gate * gate * levels[Level.edge])
    // The note of the bar and a fifth above it.
    let inside = hums.overtones(of: Hum.inside)
    help += SIMD2(repeating: (inside.y + 0.6 * inside.z) * levels[Level.inside])
    let depth = hums.overtones(of: Hum.depth)
    help += SIMD2(repeating: (depth.x + 0.25 * depth.y) * levels[Level.depth])

    rumble.next(other)
    sand.next(one)
    let storm = rumble.low * levels[Level.storm] + sand.band * (levels[Level.sand] * max(0, 1 + 16 * grain.low.x))

    var hits = SIMD2<Float>.zero
    var played = SIMD2<Float>.zero
    for index in voices.indices where voices[index].isPlaying {
      let sample = voices[index].next(one.x)
      if voices[index].isMusic { played += sample } else { hits += sample }
    }
    played *= levels[Level.music]
    let back = echo[echoAt]
    // The other side answers. What is too faint to hear is dropped, since tiny numbers are slow.
    let sent: SIMD2<Float> = (played + hits * 0.4) * 0.2
    let answer: SIMD2<Float> = SIMD2(back.y, back.x) * 0.3
    let kept = sent + answer
    echo[echoAt] = (kept * kept).max() < 1e-14 ? .zero : kept
    echoAt = echoAt + 1 == echo.count ? 0 : echoAt + 1

    // Slow time takes what is high from all but the storm and what helps the player.
    let far = bed + played + back
    dull += (far - dull) * openness
    let sound = (dull + hits + help + storm) * kit.volume
    // Nothing here can be heard below this, and it would only take room.
    deepest += (sound - deepest) * 0.006
    let all = sound - deepest
    let volume = levels[Level.all] * Self.volume
    return [Self.soft(all.x) * volume, Self.soft(all.y) * volume]
  }

  /// As it is up to a half, and then gently closer to 1 without reaching it.
  private static func soft(_ sound: Float) -> Float {
    let over = abs(sound) - 0.5
    return over < 0 ? sound : (0.5 + over / (1 + 2 * over)) * (sound < 0 ? -1 : 1)
  }

  /// Semitones above the D below the middle of a piano.
  static func hertz(_ semitones: Float) -> Float { 146.83 * exp2(semitones / 12) }
}
