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
      isMusic: isMusic)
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
    if new.boosts != old.boosts { boost(new) }
    if new.falls != old.falls { fall(hadRow: old.row) }
    if new.misfires != old.misfires { cough() }
    if new.shields != old.shields {
      duck = 1
      hit(.bucket, 520, 0.55)
      hit(.bucket, 790, 0.3, side: 0.2, wait: 0.03)
      ring(5, 0.3, wait: 0.1)
      ring(7, 0.3, wait: 0.18)
    }
    if new.nuts > old.nuts {
      ring(new.rung + 3, 0.2)
      ring(new.rung + 5, 0.16, wait: 0.05)
    }
    if new.multiplier > old.multiplier {
      duck = max(duck, 0.6)
      for step in 0..<3 { ring(2 * step + min(new.multiplier, 6), 0.34, side: 0.3 - 0.3 * Float(step), wait: 0.06 * Float(step)) }
    }
    if new.signs != old.signs {
      sign(new.left, side: -0.8, wait: 0)
      sign(new.right, side: 0.8, wait: 0.35)
    }
    if new.gifts != old.gifts { give(new.gift, rarity: new.rarity) }
    if new.actions != old.actions { act(new) }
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
    // Lower the more there are.
    if cue.loosened > 0 {
      hit(kit.scrap, 620 - 220 * cue.loosened, 0.12 + 0.08 * cue.loosened, side: -0.2, wait: 0.07)
      hit(kit.scrap, 500 - 180 * cue.loosened, 0.08 + 0.08 * cue.loosened, side: 0.25, wait: 0.15)
    }
  }

  private mutating func land(_ cue: Cue) {
    guard !cue.isHelped else {
      hit(kit.thud.muffled, 130, 0.55 * cue.landing, octaves: -1)
      return
    }
    duck = max(duck, 0.45)
    hit(kit.thud, 165 - 25 * cue.landing, 0.62 * cue.landing, octaves: -1.2)
    // The closer it was to missing, the less it rings, and the more stones are heard.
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

  /// The engine misses three turns: dull and uneven, each one weaker.
  private mutating func cough() {
    for (index, wait) in ([0.16, 0.27, 0.48] as [Float]).enumerated() {
      let share = 1 - 0.2 * Float(index)
      hit(kit.thud, 150 + 20 * chance(), 0.6 * share, wait: wait, octaves: -1)
      hit(.bucket, 270 + 30 * chance(), 0.45 * share, wait: wait, octaves: -1)
    }
    hit(.scrape, 0, 0.5, wait: 0.16)
  }

  /// What was loose bounces away behind to one side, at the end of a run.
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

  private mutating func act(_ cue: Cue) {
    let wait = cue.wait
    switch cue.action {
    case .move: hit(kit.knock, 620, 0.24)
    case .choose:
      ring(3, 0.24)
      ring(5, 0.28, wait: 0.09)
    case .buy:
      // The nuts are turned, and then it is fast. The last note is higher for each level.
      if wait > 0 { for click in 0..<4 { hit(kit.knock, 760 + 70 * Float(click), 0.16, wait: wait - 0.18 + 0.045 * Float(click)) } }
      hit(.coin, 1700, 0.2, wait: wait)
      hit(.coin, 1300, 0.2, wait: wait + 0.06)
      hit(.bucket, 360, 0.22, wait: wait + 0.13)
      ring(4 + cue.level, 0.3, wait: wait + 0.2)
    case .putUp:
      if wait > 0 { hit(kit.knock, 300, 0.3, wait: 0.12) }
      hit(kit.knock, 250, 0.4, wait: wait > 0 ? 0.23 : 0)
    case .remove:
      hit(.bucket, 300, 0.25)
      hit(kit.scrap, 520, 0.2, wait: 0.12)
    case .newOffers:
      for step in 0..<3 {
        let turn = Float(step)
        // One for each sign, when the new side is seen.
        hit(kit.knock, 420 + 130 * turn, 0.3, side: 0.4 * (turn - 1), wait: (wait > 0 ? 0.14 : 0) + 0.05 * turn)
      }
    case .refuse:
      hit(kit.deep.muffled, 330, 0.5)
      hit(kit.deep.muffled, 247, 0.5, wait: 0.11)
    case .wings:
      // Quiet, and each one a little after the last.
      for beat in 0..<7 { hit(.rush, 0, 0.07 - 0.006 * Float(beat), side: 0.1 * Float(beat - 3), wait: 0.05 * Float(beat)) }
    case .nut(let force):
      hit(.coin, 1150, 0.3 * Float(force))
      hit(kit.knock, 240, 0.35 * Float(force))
    case .win:
      for step in 0..<10 { ring(step, 0.3, side: 0.08 * Float(step) - 0.4, wait: 0.11 * Float(step)) }
      for step in stride(from: 10, through: 14, by: 2) { ring(step, 0.3, wait: 1.3) }
      strike(kit.bass, 0, 0.6, octave: 0, wait: 1.3)
    }
  }
}
