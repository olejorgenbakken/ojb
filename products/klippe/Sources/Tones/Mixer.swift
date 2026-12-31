import Driving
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
  /// How much the engine is heard as a note, from 0 to 1. Only while its pitch moves, since a note that stands still
  /// for a whole track is a hum.
  private var strain: Float = 0

  /// Which level belongs to which of the things that are always there.
  private enum Level {
    static let engine = 0, wheels = 1, rattle = 2, rush = 3, wind = 4, rain = 5, air = 6
    static let skid = 8, edge = 9, depth = 11, purr = 12, music = 14, all = 15
  }
  private var wanted = SIMD16<Float>.zero
  private var levels = SIMD16<Float>.zero
  /// Which tone in `hums` is which.
  private enum Hum {
    static let engine = 0, edge = 1, gate = 2, putt = 4, depth = 5
  }
  private var hums = Hums()
  private var hertz: SIMD8<Float> = [30, 600, 16, 150, 10, 700, 0, 0]
  /// Which side the wind comes from, and how much of what is high gets through.
  private var side: Float = 0
  private var openness: Float = 1
  /// How much the place answers.
  private var answering: Float = 0.3

  private var engine = Filter()
  private var wheels = Filter()
  private var grain = Filter()
  private var rush = Filter()
  private var wind = Filter()
  private var skid = Filter()
  private var rain = Filter()
  /// Dust against the car, what a strong wind takes with it, or the water at sea.
  private var air = Filter()
  /// What is taken from dust and from everything.
  private var dull = SIMD2<Float>.zero
  private var deepest = SIMD2<Float>.zero
  private var clock: Float = 0
  /// Seconds to the next drop that hits the car, metres to the next joint in the road, and seconds to the next thunder.
  private var (untilDrop, untilJoint, untilThunder): (Float, Float, Float) = (0, 0, 4)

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
    duck *= 1 - seconds / 0.16
    flare *= 1 - seconds / 0.35
    // Dust takes what is high, and snow some of it.
    let open: Float = cue.weather.contains(.dust) ? 0.4 : cue.weather.contains(.rain) && cue.biome == .peaks ? 0.6 : 1
    openness += (open - openness) * 0.02

    level(cue)
    tune(cue)
    if cue.stage == .driving || cue.stage == .waiting { fall(cue, seconds) }
    for index in voices.indices where voices[index].isPlaying { voices[index].control() }
    music.untilNote -= Float(controlStep)
    if music.untilNote <= 0 {
      music.untilNote += Float(Music.step)
      play(cue)
    }
  }

  /// What comes one at a time: drops on the car, joints in the road and thunder far away.
  private mutating func fall(_ cue: Cue, _ seconds: Float) {
    let isWet = cue.weather.contains(.rain) && cue.biome != .peaks
    untilDrop -= seconds
    if isWet, untilDrop < 0 {
      untilDrop = 0.1 + 0.08 * chance()
      hit(.drop, 1050 + 400 * chance(), 0.05 + 0.025 * chance(), side: 0.6 * chance())
    }
    // Loose planks at sea and loose tiles on the roofs. Never at an even pace, which would be a hum too.
    untilJoint -= cue.isInAir ? 0 : cue.speed * 24 * seconds
    if untilJoint < 0, cue.stage == .driving {
      untilJoint = 7 + 4 * chance()
      let level: Float = 1 - 0.6 * duck
      if cue.isInTunnel { return }
      if cue.biome == .sea { hit(kit.thud.muffled, 175 + 15 * chance(), 0.07 * level) }
      if cue.biome == .roofs { hit(.tile, 760 + 120 * chance(), 0.035 * level, side: 0.3 * chance()) }
    }
    // Every other flash is heard, long after it is seen.
    untilThunder -= seconds
    if untilThunder < 0 {
      untilThunder += 14
      guard isWet, cue.weather.contains(.windy) else { return }
      let side = 0.7 * chance()
      hit(.thunder, 0, 1.3, side: side)
      hit(.thunder, 0, 0.8, side: -side, wait: 0.7)
    }
  }

  /// How a biome sounds: how loud the wheels are, how high they sound, and how much the place answers.
  /// A higher tune is heard better, so it is played softer. `rain` is what it falls on, and `air` what the wind takes.
  private static func place(_ cue: Cue) -> (wheels: Float, tone: Float, answer: Float, music: Float, rain: Float, air: Float) {
    // Walls on both sides and over it: the wheels are loud, and come back from everywhere.
    if cue.isInTunnel { return (1.5, 0.85, 2, 0.8, 1400, 2100) }
    return switch cue.biome {
    case .canyon: (1, 1, 1, 1, 1400, 2100)
    // Soft sand, and nothing to answer.
    case .desert: (0.8, 0.6, 0.35, 1, 1300, 2800)
    // Needles on the ground, and trees that take the sound.
    case .forest: (0.6, 0.75, 0.5, 1.25, 1250, 1700)
    // Hard, cold ground, and a long way to the next wall.
    case .peaks: (1.1, 1.5, 1.6, 0.75, 900, 1300)
    // Planks, and nothing to answer but the water.
    case .sea: (0.9, 0.7, 0.6, 1.2, 1100, 420)
    // Tiles, and houses close by.
    case .roofs: (1.05, 1.25, 1.25, 0.95, 1350, 1700)
    // Soft, and nothing to answer.
    case .sky: (0.5, 0.8, 0.3, 1, 1400, 2400)
    // As in a tunnel, and larger.
    case .mine: (1.3, 0.85, 1.9, 0.85, 1400, 2100)
    case .nightCity: (1.1, 1.1, 1.4, 0.95, 1350, 1500)
    // Only what comes up through the car.
    case .moon: (0.6, 0.5, 0.2, 1.1, 1400, 2100)
    }
  }

  private mutating func level(_ cue: Cue) {
    let place = Self.place(cue)
    answering += (0.3 * place.answer - answering) * (cue.isInTunnel ? 0.06 : 0.02)
    let isMoving = cue.stage == .driving || cue.stage == .finished
    let speed = isMoving ? cue.speed : 0
    let lost = Float(max(0, 4 - cue.parts))
    let onRoad: Float = cue.isInAir ? 0 : 1
    let wet = cue.weather.contains(.rain) ? cue.strength : 0
    let load = 0.75 + 0.25 * min(1, abs(cue.lean)) + 0.5 * flare
    // The engine steps back for what helps the player drive.
    let room = 1 - 0.45 * max(0.3 * cue.edge, duck)

    wanted[Level.engine] = isMoving ? kit.engine.level * (0.5 + 0.5 * speed) * (0.75 + 0.25 * cue.intensity) * load * (cue.isInAir ? 0.9 : 1) * room : 0
    if cue.stage == .waiting { wanted[Level.engine] = 0.3 * kit.engine.level }
    // Under the note it runs evenly, as a soft rumble without a pitch.
    wanted[Level.purr] = 0.3 * wanted[Level.engine]
    wanted[Level.engine] *= strain
    // It is played in sixteenths, each of them dying away.
    if kit.engine.isInTune { wanted[Level.engine] *= 0.35 + 0.9 * music.untilNote / Float(Music.step) }
    wanted[Level.wheels] = onRoad * 0.3 * kit.wheels * place.wheels * speed * speed.squareRoot() * room
    wanted[Level.rattle] = isMoving ? 0.006 * lost * speed : 0
    // What the air does is the same on the road and in a jump. It is the weather, and not the car.
    wanted[Level.rush] = 0.02 * speed
    let push = min(1.4, abs(cue.wind) / 5)
    // Gusts, but not so much that they are mistaken for a stronger wind.
    let isWindy = cue.weather.contains(.windy)
    let gust: Float = isWindy ? sin(clock * 1.1) * sin(clock * 0.47 + 1) : 0
    wanted[Level.wind] = (isMoving ? 0.15 : 0.057) * push * (1 + 0.2 * gust)

    // Snow falls almost without a sound.
    wanted[Level.rain] = wet * (cue.biome == .peaks ? 0.3 : 1) * (isMoving ? 0.05 + 0.03 * onRoad * speed : 0.035)
    // The sea laps against the piles by itself.
    wanted[Level.air] = cue.biome == .sea && !cue.isInTunnel ? 0.022 + 0.016 * sin(clock * 0.8) : 0
    if isWindy { wanted[Level.air] += 0.03 * (1 + 0.8 * gust) }
    if cue.weather.contains(.dust) { wanted[Level.air] += 0.02 + 0.03 * speed }
    wanted[Level.skid] = max(0, -cue.bend) * 0.2 * speed
    // Only a hint. The inside of a bend is seen, and not heard.
    wanted[Level.edge] = 0.055 * cue.edge
    // At once when it is clear that the road is missed.
    wanted[Level.depth] = isMoving ? 0.14 * min(1, max(0, cue.depth - 0.4)) : 0
    let calm: Float = cue.stage == .workshop ? 1.3 : cue.stage == .driving ? (0.5 + 0.55 * cue.intensity) * place.music : 1
    let quiet = (1 - 0.65 * duck) * (cue.depth > 0.4 ? 0.4 : 1)
    wanted[Level.music] = cue.hasMusic ? calm * quiet : 0
  }

  private mutating func tune(_ cue: Cue) {
    let speed = cue.speed
    let place = Self.place(cue)
    let wet = cue.weather.contains(.rain) ? cue.strength : 0
    let note = Self.hertz(root + 12)
    let edge = kit.scale[3]

    var towards = SIMD8<Float>.zero
    towards[Hum.engine] = turns(cue) / 2
    towards[Hum.edge] = note * exp2((edge + 5 * cue.edge) / 12) * 2
    // As stones under the wheels, faster the closer it is.
    towards[Hum.gate] = 11 + 13 * cue.edge
    towards[Hum.putt] = towards[Hum.engine] / 4
    towards[Hum.depth] = 900 * exp2(-0.16 * cue.depth)
    // A new gear or a boost. Neither each jump nor the unevenness of a car that has lost parts.
    strain = max(strain * 0.998, min(1, 10 * abs(towards[Hum.engine] / hertz[Hum.engine] - 1) - 0.6))
    hertz += (towards - hertz) * 0.06
    hums.tune(hertz)

    side += (max(-1, min(1, -cue.wind)) - side) * 0.03
    engine.tune((kit.engine.tone * (0.75 + 0.35 * speed + 0.7 * flare)), width: 0.9)
    let ground: Float = 700 + 500 * speed + 400 * abs(cue.lean)
    wheels.tune((ground * place.tone + 300 * wet), width: 1.1 + 0.5 * wet)
    rain.tune(place.rain, width: 1.3)
    air.tune(cue.weather.contains(.dust) ? 2600 : place.air, width: 0.8)
    grain.tune(28, width: 1.4)
    rush.tune(420 + 500 * speed, width: 1.2)
    // It moves too little to be mistaken for a stronger wind, and is higher from the right, for a phone that plays
    // both sides as one.
    let blow: Float = 520 + 60 * abs(cue.wind) + 40 * sin(clock * 1.3) + 25 * sin(clock * 3.1)
    wind.tune(blow * (1.2 + 0.2 * side), width: 0.9)
    skid.tune((1050 + 250 * abs(cue.lean)), width: 0.35)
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
    // A whole car runs evenly. Each lost part makes it turn slower and less evenly, but never stutter.
    let lost = Float(max(0, 4 - cue.parts))
    let wobble: Float = (1 - 0.04 * lost) * (1 + 0.012 * lost * sin(clock * 11) + 0.008 * lost * sin(clock * 17))
    return kit.engine.hertz * (within + 0.25 * flare) * (cue.isInAir ? 1.05 : 1) * wobble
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
    engine.next(SIMD2(repeating: drive / (1 + abs(drive)) * levels[Level.engine] + one.y * levels[Level.purr]))
    let putt = 1 - kit.engine.putt * (0.5 + 0.5 * hums.up[Hum.putt])
    var bed = (engine.band * 1.4 + engine.low * 0.25) * putt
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
    rain.next(other)
    bed += rain.band * levels[Level.rain]
    air.next(one)
    // In lumps too, as sand and leaves come.
    bed += air.band * (levels[Level.air] * max(0.3, min(2, 1 + 2 * grain.low.y)))

    wind.next(one)
    let from = SIMD2(0.6 - 0.4 * side, 0.6 + 0.4 * side)
    var help = from * (wind.band.x * levels[Level.wind])
    let gate = max(0, hums.up[Hum.gate])
    let edge = hums.overtones(of: Hum.edge)
    let stones = 0.3 * edge.x + 1.2 * wheels.band.x
    help += SIMD2(repeating: stones * gate * gate * levels[Level.edge])
    let depth = hums.overtones(of: Hum.depth)
    help += SIMD2(repeating: (depth.x + 0.25 * depth.y) * levels[Level.depth])

    var hits = SIMD2<Float>.zero
    var played = SIMD2<Float>.zero
    for index in voices.indices where voices[index].isPlaying {
      let sample = voices[index].next(one.x)
      if voices[index].isMusic { played += sample } else { hits += sample }
    }
    played *= levels[Level.music]
    let back = echo[echoAt]
    // The other side answers. What is too faint to hear is dropped, since tiny numbers are slow.
    let sent: SIMD2<Float> = (played + hits * 0.4) * (answering * 0.67)
    let answer: SIMD2<Float> = SIMD2(back.y, back.x) * answering
    let kept = sent + answer
    echo[echoAt] = (kept * kept).max() < 1e-14 ? .zero : kept
    echoAt = echoAt + 1 == echo.count ? 0 : echoAt + 1

    // Dust takes what is high from all but what helps the player.
    let far = bed + played + back
    dull += (far - dull) * openness
    let sound = (dull + hits + help) * kit.volume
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
