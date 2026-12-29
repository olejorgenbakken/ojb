/// What happens once, and what it sounds like.
extension Mixer {
  /// Voices that the music does not use.
  static let kept = 32

  mutating func hit(
    _ material: Material, _ hertz: Float, _ level: Float, side: Float = 0, wait: Float = 0,
    octaves: Float = 0, isMusic: Bool = false
  ) {
    // With no room left it is not heard, which is better than cutting off another one. The music leaves
    // room for what the player does.
    let last = isMusic ? voices.count - Self.kept : voices.count
    guard let place = voices[..<last].firstIndex(where: { !$0.isPlaying }) else { return }
    voices[place] = Voice(
      material, hertz: hertz, level: level, side: side, wait: wait, octaves: octaves,
      isMusic: isMusic, pace: pitch)
  }

  /// A note that many steps up in the scale, so that it always fits the music.
  mutating func strike(
    _ material: Material, _ step: Int, _ level: Float, octave: Int = 1, side: Float = 0, wait: Float = 0,
    octaves: Float = 0, isMusic: Bool = false
  ) {
    let semitones = root + kit.scale[step % 5] + 12 * Float(step / 5 + octave)
    hit(
      material, Self.hertz(semitones), level, side: side, wait: wait, octaves: octaves, isMusic: isMusic)
  }

  private mutating func ring(_ step: Int, _ level: Float, side: Float = 0, wait: Float = 0) {
    strike(kit.ring, step, level * kit.ringLevel, side: side, wait: wait)
  }

  mutating func react(to new: Cue, after old: Cue) {
    if new.landings != old.landings { land(new) }
    if new.jumps != old.jumps { jump(new) }
    if new.airJumps != old.airJumps {
      hit(kit.jump, 390, 0.3, octaves: 5)
      hit(kit.jump, 520, 0.22, side: 0.2, wait: 0.06, octaves: 5)
      hit(.rush, 0, 0.16)
    }
    if new.nets != old.nets {
      for bounce in 0..<4 {
        hit(kit.jump, 210 + 60 * Float(bounce), 0.4 - 0.08 * Float(bounce), wait: 0.07 * Float(bounce), octaves: 4)
      }
    }
    if new.boosts != old.boosts { boost(new) }
    if new.falls != old.falls { fall(hadRow: old.row) }
    if new.parts < old.parts, new.stage != .waiting { tearOff() }
    if new.shields != old.shields {
      duck = 1
      hit(.bucket, 520, 0.55)
      hit(.bucket, 790, 0.3, side: 0.2, wait: 0.03)
      ring(5, 0.3, wait: 0.1)
      ring(7, 0.3, wait: 0.18)
    }
    if new.throwsAhead != old.throwsAhead {
      duck = 1
      flare = 1
      hit(.rush, 0, 0.6)
      hit(kit.thud, 170, 0.6, octaves: 1.5)
      for step in 0..<5 { ring(2 * step, 0.3, side: 0.4 - 0.2 * Float(step), wait: 0.05 * Float(step)) }
    }
    if new.signs != old.signs {
      sign(new.left, side: -0.8, wait: 0)
      sign(new.right, side: 0.8, wait: 0.35)
    }
    if new.gifts != old.gifts { give(new.gift, rarity: new.rarity) }
    if new.actions != old.actions { act(new.action) }
    guard new.stage != old.stage else { return }
    switch new.stage {
    case .driving:
      flare = 0.8
      hit(.scrape, 0, 0.25)
    case .finished: finish(row: new.row)
    case .over: end()
    case .waiting, .workshop: break
    }
  }

  // MARK: Driving

  private mutating func jump(_ cue: Cue) {
    // The car did it, so there is nothing to be proud of.
    guard !cue.isHelped else { return hit(kit.jump.muffled, 210, 0.4) }
    hit(kit.jump, 260, 0.6, octaves: 5)
    hit(.scrape, 0, 0.16)
  }

  private mutating func land(_ cue: Cue) {
    guard !cue.isHelped else {
      hit(kit.thud.muffled, 130, 0.55 * cue.landing, octaves: -1)
      return
    }
    duck = max(duck, 0.45)
    hit(kit.thud, 165 - 25 * cue.landing, 0.62 * cue.landing, octaves: -1.2)
    // The closer it was to missing, the less it rings, and the more stones and loose parts are heard.
    let poor = 1 - cue.clean
    if poor > 0.35 {
      hit(.scrape, 0, 0.42 * poor, side: 0.2)
      hit(kit.scrap, 430, 0.24 * poor, side: -0.2, wait: 0.03)
      hit(kit.scrap, 610, 0.16 * poor, side: 0.3, wait: 0.09)
    }
    if cue.clean > 0.4 { ring(cue.rung, 0.17 * cue.clean, wait: 0.012) }
  }

  /// Climbs with the row and with boosts right after each other, has more notes when it is bigger, and
  /// comes as many times as `echo` says.
  private mutating func boost(_ cue: Cue) {
    let size = 0.5 + 0.5 * cue.boost
    duck = max(duck, 0.6 + 0.4 * cue.boost)
    flare = max(flare, 0.3 + 0.7 * cue.boost)
    // It is pushed: a low blow under a long breath of air.
    hit(.rush, 0, 0.5 * size)
    hit(kit.deep, 92, 0.6 * size, octaves: -0.9)
    for time in 0..<cue.times {
      let wait = 0.085 * Float(time)
      let level = 0.44 * size * (1 - 0.14 * Float(time))
      let side: Float = time % 2 == 0 ? -0.25 : 0.45
      let step = cue.rung + time
      ring(step, level, side: side, wait: wait)
      ring(step + 2, 0.7 * level, side: -side, wait: wait + 0.03)
      if cue.boost > 0.3 { ring(step + 5, 0.45 * level, side: side, wait: wait + 0.055) }
    }
  }

  private mutating func fall(hadRow row: Int) {
    duck = 1
    hit(kit.thud, 110, 0.7, octaves: -1.5)
    hit(.scrape, 0, 0.4)
    // What was built up comes down again.
    let top = min(row, 10)
    guard top > 2 else { return }
    for step in 0..<3 { ring(top * (2 - step) / 2, 0.2 - 0.04 * Float(step), wait: 0.1 + 0.11 * Float(step)) }
  }

  /// A part comes loose, and bounces away behind to one side.
  private mutating func tearOff() {
    duck = 1
    hit(.scrape, 0, 0.7)
    hit(.bucket, 240, 0.55, octaves: -2)
    let side: Float = chance() < 0 ? -1 : 1
    var wait: Float = 0.1
    var gap: Float = 0.2
    for bounce in 0..<8 {
      let far = Float(bounce) / 8
      hit(kit.scrap, 420 + 420 * abs(chance()), 0.4 * (1 - far), side: side * far, wait: wait)
      wait += gap * (1 + 0.3 * chance())
      gap *= 0.8
    }
  }

  // MARK: Choices

  /// One note for each sign from its own side, higher the more seldom it is.
  private mutating func sign(_ rarity: Int, side: Float, wait: Float) {
    guard rarity > 0 else { return hit(kit.knock, 520, 0.4, side: side, wait: wait) }
    ring(2 * rarity + 1, 0.3, side: side, wait: wait)
  }

  private mutating func give(_ gift: Cue.Gift, rarity: Int) {
    duck = max(duck, 0.6)
    switch gift {
    case .road:
      hit(kit.knock, 330, 0.4)
      hit(kit.knock, 440, 0.4, wait: 0.09)
      return
    case .speed:
      flare = 1
      hit(.rush, 0, 0.4)
      strike(kit.jump, 0, 0.4, octaves: 2.5)
    case .safety:
      hit(.bucket, 300, 0.3)
      strike(kit.deep, 0, 0.5)
      strike(kit.deep, 2, 0.4, wait: 0.1)
    case .distance:
      hit(.rush, 0, 0.3)
      strike(kit.bass, 5, 0.32, octaves: -1.2)
    case .weather:
      hit(.rush, 0, 0.22)
      ring(4, 0.2, side: -0.5)
      ring(2, 0.2, side: 0.5, wait: 0.12)
    case .nuts:
      for coin in 0..<4 {
        hit(.coin, 1500 + 350 * Float(coin), 0.2, side: 0.15 * Float(coin), wait: 0.05 * Float(coin))
      }
    }
    // One note more for each bar on the sign.
    for step in 0...rarity { ring(3 + 2 * step, 0.24, side: 0.2, wait: 0.12 + 0.08 * Float(step)) }
  }

  // MARK: The end of a track, and the workshop

  private mutating func finish(row: Int) {
    duck = 1
    // Higher up when there was no fall for a long time.
    let from = min(row / 4, 3)
    let steps: SIMD4<Int> = [0, 2, 3, 5]
    for index in steps.indices {
      let wait = 0.174 * Float(index)
      ring(from + steps[index], 0.34, side: -0.2, wait: wait)
      strike(kit.lead, steps[index], 0.3, side: 0.2, wait: wait)
    }
    for (index, step) in zip(0..<3, stride(from: 5, through: 9, by: 2)) {
      ring(from + step, 0.3, side: 0.4 * Float(index - 1), wait: 0.87)
    }
    strike(kit.bass, 0, 0.6, octave: 0, wait: 0.87)
    hit(kit.deep, 98, 0.6, wait: 0.87)
  }

  /// Down in steps that get slower.
  private mutating func end() {
    tearOff()
    var wait: Float = 0.7
    let steps: SIMD4<Int> = [8, 5, 3, 0]
    for index in steps.indices {
      let step = steps[index]
      strike(kit.lead, step, 0.4, wait: wait, octaves: -0.12)
      wait += 0.3 + 0.03 * Float(8 - step)
    }
    hit(kit.thud, 98, 0.5, wait: wait)
  }

  private mutating func act(_ action: Cue.Action) {
    switch action {
    case .move: hit(kit.knock, 620, 0.24)
    case .choose:
      ring(3, 0.24)
      ring(5, 0.28, wait: 0.09)
    case .buy:
      hit(.coin, 1700, 0.2)
      hit(.coin, 1300, 0.2, wait: 0.06)
      hit(.bucket, 360, 0.22, wait: 0.13)
      ring(5, 0.3, wait: 0.2)
    case .sell:
      hit(.bucket, 300, 0.25)
      for coin in 0..<3 { hit(.coin, 1300 + 250 * Float(coin), 0.2, wait: 0.1 + 0.07 * Float(coin)) }
    case .repair:
      // A spanner that turns three times.
      for turn in 0..<3 { hit(kit.scrap, 700 + 90 * Float(turn), 0.24, wait: 0.11 * Float(turn)) }
      ring(5, 0.25, wait: 0.36)
    case .newOffers:
      for step in 0..<3 {
        let turn = Float(step)
        hit(kit.knock, 420 + 130 * turn, 0.3, side: 0.4 * (turn - 1), wait: 0.07 * turn)
      }
    case .refuse:
      hit(kit.deep.muffled, 330, 0.5)
      hit(kit.deep.muffled, 247, 0.5, wait: 0.11)
    case .win:
      for step in 0..<10 { ring(step, 0.3, side: 0.08 * Float(step) - 0.4, wait: 0.11 * Float(step)) }
      for step in stride(from: 10, through: 14, by: 2) { ring(step, 0.3, wait: 1.3) }
      strike(kit.bass, 0, 0.6, octave: 0, wait: 1.3)
    }
  }
}
