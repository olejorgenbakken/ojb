import Driving
import Foundation
import Testing

@testable import Tones

/// Both sides of a piece of sound.
private struct Take {
  var left: [Float] = []
  var right: [Float] = []

  func part(_ from: Double, _ to: Double) -> Take {
    let range = Int(from * Band.rate)..<Int(to * Band.rate)
    return Take(left: Array(left[range]), right: Array(right[range]))
  }

  /// Without what the speaker of a phone does not play, which is most of what is below 200.
  var onPhone: Take {
    func high(_ side: [Float]) -> [Float] {
      var filter = Filter()
      filter.tune(200, width: 1.4)
      return side.map { sample in
        filter.next(SIMD2(repeating: sample))
        return sample - filter.low.x - 1.4 * filter.band.x
      }
    }
    return Take(left: high(left), right: high(right))
  }
  /// As a phone or one earphone gives it, where the two sides can cancel each other.
  var inMono: Take { Take(left: middle, right: middle) }

  var level: Float { ((Self.power(left) + Self.power(right)) / 2).squareRoot() }
  /// Above 0 when it is louder to the right.
  var balance: Float { Self.power(right) - Self.power(left) }
  /// The largest step from one sample to the next, which is what a click is.
  var steepest: Float { max(Self.steepest(left), Self.steepest(right)) }
  var middle: [Float] { zip(left, right).map { ($0 + $1) / 2 } }

  /// The note that stands out the most over the whole sound, and how many times stronger it is than all else the ear
  /// hears together with it. Noise is about a half. What is at 1 or more is heard as a hum.
  var hum: (hertz: Double, share: Double) {
    let size = 16_384
    var power = [Double](repeating: 0, count: size / 2)
    for side in [left, right] {
      for start in stride(from: 0, through: side.count - size, by: size / 2) {
        let part = (0..<size).map { index in
          SIMD2(Double(side[start + index]) * (1 - cos(2 * .pi * Double(index) / Double(size))), 0)
        }
        for (index, wave) in Self.waves(part).prefix(size / 2).enumerated() { power[index] += (wave * wave).sum() }
      }
    }
    let step = Band.rate / Double(size)
    var best = (hertz: 0.0, share: 0.0)
    var hertz = 60.0
    while hertz < 6000 {
      // As wide as the ear puts together, from Zwicker's measurements.
      let ear = 25 + 75 * pow(1 + 1.4 * pow(hertz / 1000, 2), 0.69)
      let near = max(6, 0.03 * hertz)
      func sum(_ reach: Double) -> Double {
        power[max(0, Int((hertz - reach) / step))...Int((hertz + reach) / step)].reduce(0, +)
      }
      let note = sum(near)
      let share = note / max(1e-12, sum(near + ear / 2) - note)
      if share > best.share { best = (hertz, share) }
      hertz *= 1.01
    }
    return best
  }

  /// How much there is of each pitch. The count is a power of 2.
  private static func waves(_ sound: [SIMD2<Double>]) -> [SIMD2<Double>] {
    guard sound.count > 1 else { return sound }
    let even = waves(stride(from: 0, to: sound.count, by: 2).map { sound[$0] })
    let odd = waves(stride(from: 1, to: sound.count, by: 2).map { sound[$0] })
    let half = even.count
    var all = even + even
    for index in 0..<half {
      let (across, up) = (cos(.pi * Double(index) / Double(half)), -sin(.pi * Double(index) / Double(half)))
      let turned = SIMD2(odd[index].x * across - odd[index].y * up, odd[index].x * up + odd[index].y * across)
      all[index] += turned
      all[index + half] -= turned
    }
    return all
  }

  /// The strongest pitch, found by moving the sound until it fits on itself, and how well it fits.
  func pitch(from low: Double = 70, to high: Double = 1500) -> (hertz: Double, fit: Float) {
    let sound = middle
    let half = sound.count / 2
    var fits: [Float] = []
    let shortest = Int(Band.rate / high)
    for lag in shortest...min(half, Int(Band.rate / low)) {
      var same: Float = 0
      var power: Float = 1e-12
      for index in stride(from: 0, to: half, by: 2) {
        same += sound[index] * sound[index + lag]
        power += (sound[index] * sound[index] + sound[index + lag] * sound[index + lag]) / 2
      }
      fits.append(same / power)
    }
    let best = fits.max() ?? 0
    // The first that is nearly as good, or an octave below could win.
    let index = fits.indices.dropFirst().dropLast().first {
      fits[$0] > 0.9 * best && fits[$0] >= fits[$0 - 1] && fits[$0] >= fits[$0 + 1]
    }
    return (Band.rate / Double(shortest + (index ?? 0)), best)
  }

  private static func power(_ side: [Float]) -> Float {
    side.reduce(0) { $0 + $1 * $1 } / Float(max(1, side.count))
  }
  private static func steepest(_ side: [Float]) -> Float {
    zip(side, side.dropFirst()).reduce(0) { max($0, abs($1.0 - $1.1)) }
  }
}

extension Band {
  /// One frame of the game at 60 a second. It is not a whole number of the mixer's own steps.
  fileprivate func play(_ cue: Cue?, into take: inout Take, samples: Int = 800) {
    if let cue { send(cue) }
    var left = [Float](repeating: .nan, count: samples)
    var right = left
    left.withUnsafeMutableBufferPointer { left in
      right.withUnsafeMutableBufferPointer { right in render(left: left, right: right) }
    }
    take.left += left
    take.right += right
  }

  fileprivate func play(_ cue: Cue?, seconds: Double) -> Take {
    var take = Take()
    for _ in 0..<Int((seconds * 60).rounded()) { play(cue, into: &take) }
    return take
  }
}

/// The first cue is never something that happened, so it is played before.
private func hear(
  _ style: Style, from cue: Cue = driving(), seconds: Double = 0.25, _ change: (inout Cue) -> Void
) -> (before: Take, after: Take) {
  let band = Band(style: style)
  var cue = cue
  cue.hasMusic = false
  let before = band.play(cue, seconds: 1).part(0.7, 1)
  change(&cue)
  return (before, band.play(cue, seconds: seconds))
}

private struct Fact {
  var time: Double
  var text: String
}

/// A careful player for most of the way, who then lets go: every kind of thing happens.
private func run(_ style: Style, seed: UInt64, letsGoAt far: Double) -> (take: Take, facts: [Fact]) {
  var game = Game(track: Track(seed: seed), changes: [.piston, .echo])
  var pilot = Pilot(takingLeft: seed % 2 == 0)
  let band = Band(style: style)
  var cue = Cue()
  var take = Take()
  var facts: [Fact] = []
  var after = 0
  while after < 240, take.left.count < Int(Band.rate) * 90 {
    let isCareful = game.car.z < 1200 * far
    game.advance(by: 1.0 / 60, input: isCareful ? pilot.input(for: game) : Input())
    let old = cue
    cue.follow(game)
    let time = Double(take.left.count) / Band.rate
    for (happened, text) in [
      (cue.jumps != old.jumps, "jump"), (cue.landings != old.landings, "land"), (cue.boosts != old.boosts, "boost"),
      (cue.falls != old.falls, "fall"), (cue.parts < old.parts, "torn"), (cue.stage == .over && old.stage != .over, "over"),
    ] where happened { facts.append(Fact(time: time, text: text)) }
    band.play(cue, into: &take)
    if game.status != .driving { after += 1 }
  }
  return (take, facts)
}

private func driving(
  _ speed: Float = 1, wind: Float = 0, isInAir: Bool = false
) -> Cue {
  var cue = Cue()
  cue.stage = .driving
  cue.speed = speed
  cue.wind = wind
  cue.isInAir = isInAir
  cue.parts = 4
  return cue
}

@Test(arguments: Style.allCases) func aWholeRunIsClean(style: Style) {
  let (take, facts) = run(style, seed: 3, letsGoAt: 0.4)
  let all = take.left + take.right
  #expect(all.allSatisfy { $0.isFinite })
  #expect(all.allSatisfy { abs($0) < Mixer.volume })
  // The soft limit is for the rare case, and is not how the mix is held down.
  let limited = all.count { abs($0) > Mixer.volume / 2 }
  #expect(Double(limited) < 0.005 * Double(all.count))
  #expect(abs(all.reduce(0, +) / Float(all.count)) < 0.001)
  #expect(
    ["jump", "land", "boost", "fall", "torn", "over"].allSatisfy { text in facts.contains { $0.text == text } })
  // Little is lost on a phone, or when both sides are played as one.
  #expect(take.onPhone.level > 0.6 * take.level)
  #expect(take.inMono.level > 0.85 * take.level)
}

@Test(arguments: Style.allCases) func theSameCuesGiveTheSameSamples(style: Style) {
  var end = driving(1, wind: 3)
  end.stage = .over
  let takes = (0..<2).map { _ in
    let band = Band(style: style)
    return [driving(1, wind: 3), end].map { band.play($0, seconds: 1.5) }
  }
  #expect(zip(takes[0], takes[1]).allSatisfy { $0.left == $1.left && $0.right == $1.right })
}

/// Each change is made in the middle of a steady sound, and must not be steeper than what was there
/// before or comes after.
@Test(arguments: Style.allCases) func changesDoNotClick(style: Style) {
  let slow = driving(0.2)
  let fast = driving(1.2, wind: 5)
  let air = driving(1, wind: -5, isInAir: true)
  var off = fast
  off.isOn = false
  var over = fast
  over.stage = .over
  var inside = slow
  inside.bend = 1
  var edge = slow
  edge.edge = 1
  var rain = slow
  (rain.weather, rain.strength) = (.rain, 1)
  for (from, to) in [
    (slow, fast), (fast, slow), (fast, air), (air, fast), (fast, off), (fast, over),
    (slow, inside), (inside, slow), (slow, edge), (edge, slow), (slow, rain), (rain, slow),
  ] {
    let band = Band(style: style)
    let before = band.play(from, seconds: 2)
    let after = band.play(to, seconds: 2)
    let seam = Take(
      left: before.left.suffix(100) + after.left.prefix(700),
      right: before.right.suffix(100) + after.right.prefix(700))
    #expect(seam.steepest <= 1.3 * max(before.steepest, after.steepest))
  }
}

@Test(arguments: Style.allCases) func nothingStartsWithAClick(style: Style) {
  let kit = Kit(style)
  for material in [
    kit.thud, kit.ring, kit.jump, kit.scrap, kit.deep, kit.knock, kit.bass, kit.lead, .bucket, .coin,
  ] {
    var voice = Voice(
      material, hertz: 300, level: 1, side: 0, wait: 0.01, octaves: 0, isMusic: false)
    let sound = (0..<4800).map { _ in voice.next(0).x }
    #expect(sound.prefix(481).allSatisfy { abs($0) < 0.02 })
    let steps = zip(sound, sound.dropFirst()).map { abs($0 - $1) }
    #expect((steps.prefix(490).max() ?? 1) < (steps.max() ?? 0) / 2)
  }
}

@Test(arguments: Style.allCases) func notesAreInTune(style: Style) {
  let kit = Kit(style)
  for semitones: Float in [-5, 0, 7, 12] {
    let hertz = Mixer.hertz(semitones)
    for material in [kit.bass, kit.lead] {
      var voice = Voice(material, hertz: hertz, level: 1, side: 0, wait: 0, octaves: 0, isMusic: true)
      let sound = (0..<9600).map { _ in voice.next(0).x }
      let pitch = Take(left: sound, right: sound).pitch().hertz
      #expect(abs(pitch / Double(hertz) - 1) < 0.012)
    }
  }
}

@Test(arguments: Style.allCases) func whatMattersStandsOutOnAPhone(style: Style) {
  let changes: [(String, (inout Cue) -> Void)] = [
    ("landing", { $0.landings &+= 1; $0.landing = 1 }),
    ("poor landing", { $0.landings &+= 1; $0.landing = 1; $0.clean = 0 }),
    ("boost", { $0.boosts &+= 1; $0.boost = 0.5 }), ("fall", { $0.falls &+= 1 }),
    ("missing", { $0.isInAir = true; $0.depth = 3 }),
    ("part", { $0.parts -= 1 }), ("shield", { $0.shields &+= 1 }), ("over", { $0.stage = .over }),
  ]
  for (name, change) in changes {
    let (before, after) = hear(style, change)
    #expect(after.onPhone.level > 1.35 * before.onPhone.level, "\(name)")
  }
}

/// All the weather there is at once, in every place: it is heard, it does not hiss, and it hides nothing.
@Test(arguments: Biome.allCases) func weatherIsHeardAndHidesNothing(biome: Biome) {
  var calm = driving(1, wind: 2)
  (calm.biome, calm.hasMusic) = (biome, false)
  let clear = Band(style: .toybox).play(calm, seconds: 2).part(1, 2)
  for weather in biome.kinds + [[.rain, .windy], [.dust, .windy]] {
    var cue = calm
    (cue.weather, cue.strength) = (weather, 1)
    if weather.contains(.windy) { cue.wind = 7 }
    let sound = Band(style: .toybox).play(cue, seconds: 2).part(1, 2)
    #expect(sound.level > 1.03 * clear.level || weather == .rain && biome == .peaks, "\(weather)")
    // White noise takes steps that are 1.4 times as large as itself, and it tires the ear.
    let steps = zip(sound.middle, sound.middle.dropFirst()).reduce(Float(0)) { $0 + ($1.0 - $1.1) * ($1.0 - $1.1) }
    let power = sound.middle.reduce(Float(0)) { $0 + $1 * $1 }
    #expect((steps / power).squareRoot() < 0.5, "\(weather)")
    for (name, change) in [
      ("landing", { (cue: inout Cue) in (cue.landings, cue.landing) = (1, 1) }), ("missing", { (cue: inout Cue) in (cue.isInAir, cue.depth) = (true, 3) }),
    ] {
      let (before, after) = hear(.toybox, from: cue, change)
      #expect(after.onPhone.level > 1.35 * before.onPhone.level, "\(name) in \(weather)")
    }
  }
}

/// What is always there is heard for a whole track, and a note that stands still in it is a hum that tires.
@Test(arguments: Biome.allCases) func nothingHums(biome: Biome) {
  for weather in [.clear] + biome.kinds + [[.rain, .windy], [.dust, .windy]] {
    for (speed, wind, parts) in [(1, 7, 4), (1, -7, 4), (0.6, 1.5, 4), (1, 1.5, 1)] as [(Float, Float, Int)] {
      var cue = driving(speed, wind: wind)
      (cue.biome, cue.weather, cue.strength, cue.hasMusic, cue.parts) = (biome, weather, 1, false, parts)
      let hum = Band(style: .toybox).play(cue, seconds: 5).part(1, 5).hum
      #expect(hum.share < 1, "\(weather) at \(speed) in a wind of \(wind) with \(parts) parts: \(hum.share) at \(hum.hertz)")
    }
  }
}

@Test func thunderIsHeardFarAway() {
  var cue = driving(0)
  (cue.biome, cue.weather, cue.strength, cue.hasMusic) = (.sea, [.rain, .windy], 1, false)
  let sound = Band(style: .toybox).play(cue, seconds: 7)
  #expect(sound.part(4.2, 5.2).level > 1.3 * sound.part(2.8, 3.8).level)
}

@Test(arguments: Style.allCases) func aHelpedLandingIsPlainer(style: Style) {
  let own = hear(style) { $0.landings &+= 1; $0.landing = 1; $0.row = 5 }.after.onPhone.level
  let helped = hear(style) { $0.landings &+= 1; $0.landing = 1; $0.row = 5; $0.isHelped = true }.after.onPhone.level
  #expect(own > 1.4 * helped)
}

/// How high a boost sounds: the share of its power for each pitch, from how fast it crosses the middle.
@Test(arguments: Style.allCases) func aChainRises(style: Style) {
  let kit = Kit(style)
  let steps = (0..<15).map { (step: Int) -> Float in
    let octave = 12 * (step / 5)
    return kit.scale[step % 5] + Float(octave)
  }
  #expect(zip(steps, steps.dropFirst()).allSatisfy { $0 < $1 })
  func boost(row: Int, chain: Int, times: Int = 1, size: Float = 0.5) -> Take {
    hear(style, from: driving(0.01), seconds: 0.4) { cue in
      cue.boosts &+= 1
      (cue.row, cue.chain, cue.times, cue.boost) = (row, chain, times, size)
    }.after.onPhone
  }
  let bright = [(0, 0), (4, 1), (8, 3), (10, 4)].map { row, chain in
    let sound = boost(row: row, chain: chain).middle
    return zip(sound, sound.dropFirst()).count { ($0 < 0) != ($1 < 0) }
  }
  #expect(zip(bright, bright.dropFirst()).allSatisfy { $0 < $1 })
  // More of them, and bigger ones, are heard as more.
  #expect(boost(row: 5, chain: 0, times: 4).level > 1.2 * boost(row: 5, chain: 0).level)
  #expect(boost(row: 5, chain: 0, size: 1).level > 1.2 * boost(row: 5, chain: 0, size: 0).level)
}

@Test(arguments: Style.allCases) func windIsHeardFromWhereItComes(style: Style) {
  // It pushes to the right, so it comes from the left.
  let right = Band(style: style).play(driving(0, wind: 4, isInAir: true), seconds: 3)
  let left = Band(style: style).play(driving(0, wind: -4, isInAir: true), seconds: 3)
  let still = Band(style: style).play(driving(0, wind: 0, isInAir: true), seconds: 3)
  #expect(right.balance < still.balance)
  #expect(left.balance > still.balance)
}

/// The start of a run is quieter than its end, and no biome sounds like another.
@Test func theSoundGrowsAndEachBiomeHasItsOwn() {
  func play(_ biome: Biome, _ intensity: Float) -> Take {
    var cue = driving()
    (cue.biome, cue.intensity) = (biome, intensity)
    return Band(style: .toybox).play(cue, seconds: 6).part(0.2, 1)
  }
  let levels = ([0, 0.35, 0.65, 1] as [Float]).map { play(.canyon, $0).onPhone.level }
  #expect(zip(levels, levels.dropFirst()).allSatisfy { $0 < $1 } && levels[3] > 1.3 * levels[0], "\(levels)")
  let biomes = Biome.allCases.map { play($0, 0.7) }
  // Not one that is much louder than the others.
  let loud = biomes.map(\.onPhone.level)
  #expect(loud.max()! < 1.5 * loud.min()!, "\(loud)")
  for (index, one) in biomes.enumerated() {
    for other in biomes.dropFirst(index + 1) { #expect(one.left != other.left) }
  }
}

/// Which way it came from is not heard in there, so that the place does not give itself away before it is seen.
@Test func aTunnelSoundsTheSameFromEverywhere() {
  func play(_ biome: Biome, isInTunnel: Bool) -> Take {
    var cue = driving()
    (cue.biome, cue.isInTunnel, cue.hasMusic) = (biome, isInTunnel, false)
    return Band(style: .toybox).play(cue, seconds: 3).part(1, 2)
  }
  let inside = Biome.allCases.map { play($0, isInTunnel: true) }
  #expect(inside.allSatisfy { $0.left == inside[0].left })
  let outside = play(.canyon, isInTunnel: false).level
  #expect(inside[0].level > 1.1 * outside && inside[0].level < 2 * outside, "\(inside[0].level / outside)")
}

@Test func offIsSilentAndSoIsAGameThatStopped() {
  let band = Band(style: .gravel)
  var cue = driving()
  #expect(band.play(cue, seconds: 1).level > 0.001)
  #expect(band.play(nil, seconds: 1).part(0.8, 1).level == 0)
  #expect(band.play(cue, seconds: 1).level > 0.001)
  cue.isOn = false
  #expect(band.play(cue, seconds: 1).part(0.5, 1).level == 0)
  cue.isOn = true
  #expect(band.play(cue, seconds: 1).level > 0.001)
}

/// The most that can happen at once must not leave a sound without room.
@Test(arguments: Style.allCases) func thereIsRoomForEverything(style: Style) {
  var mixer = Mixer(style)
  var cue = driving(1.2, wind: 5)
  (cue.row, cue.times, cue.boost, cue.landing) = (10, 4, 1, 1)
  var most = 0
  var left = [Float](repeating: 0, count: 800)
  var right = left
  for frame in 0..<900 {
    if frame % 42 == 0 {
      cue.landings &+= 1
      cue.boosts &+= 1
    }
    if frame % 42 == 1 { cue.jumps &+= 1 }
    if frame % 240 == 0 { cue.parts -= 1 }
    if frame == 721 {
      cue.gifts &+= 1
      (cue.gift, cue.rarity) = (.nuts, 4)
    }
    left.withUnsafeMutableBufferPointer { left in
      right.withUnsafeMutableBufferPointer { right in mixer.render(cue, left: left, right: right) }
    }
    most = max(most, mixer.voices.count(where: \.isPlaying))
  }
  #expect(most < mixer.voices.count)
}

// MARK: What the cues say about the game

private func drive(_ game: inout Game, _ cue: inout Cue, while condition: (Game) -> Bool, input: (Game) -> Input) {
  var frames = 0
  while condition(game), frames < 6000 {
    game.advance(by: 1.0 / 60, input: input(game))
    cue.follow(game)
    frames += 1
  }
}

/// Long platforms straight ahead, and gaps that need a jump. The first ends at 40.
private func plainTrack() -> Track {
  Track(
    platforms: (0..<8).map { Box(centre: [0, -0.5, Double($0) * 50 + 20], size: [8, 1, 40]) }, length: 380)
}

@Test func theEdgeAndTheRowAreFollowed() {
  var game = Game(track: plainTrack())
  var cue = Cue()
  cue.follow(game)
  #expect(cue.stage == .waiting)
  drive(&game, &cue, while: { $0.car.z < 25 }) { _ in Input() }
  #expect(cue.stage == .driving)
  #expect(cue.edge == 0)
  drive(&game, &cue, while: { $0.car.z < 39 }) { _ in Input() }
  #expect(cue.edge > 0.8)
  var pilot = Pilot(takingLeft: true)
  drive(&game, &cue, while: { $0.car.z < 170 }) { pilot.input(for: $0) }
  #expect(cue.jumps == 3)
  #expect(cue.row == 3)
  // And without a jump, it is heard at once that the car missed.
  var deepest: Float = 0
  while game.tally.falls == 0, game.status == .driving {
    game.advance(by: 1.0 / 60, input: Input())
    cue.follow(game)
    deepest = max(deepest, cue.depth)
  }
  #expect(deepest > 5)
  #expect(cue.falls == 1)
  #expect(cue.row == 0)
}

@Test func whatTheHopperDoesIsHelped() {
  var game = Game(track: plainTrack(), changes: [.hopper])
  var cue = Cue()
  drive(&game, &cue, while: { $0.car.z < 64 }) { _ in Input() }
  #expect(cue.jumps == 1)
  #expect(cue.landings == 1)
  #expect(cue.isHelped)
  #expect(cue.row == 0)
}

@Test func boostsAreCountedWithTheirEchoes() {
  var game = Game(track: plainTrack(), changes: [.piston, .echo], levels: [.piston: 3])
  var cue = Cue()
  var pilot = Pilot(takingLeft: true)
  drive(&game, &cue, while: { $0.car.z < 170 }) { pilot.input(for: $0) }
  #expect(cue.boosts == 3)
  #expect(cue.times == 2)
  #expect(cue.boost > 0.3)
  #expect(cue.chain == 2)
}

@Test func nothingFromTheLastTrackIsPlayedOnTheNext() {
  var game = Game(track: plainTrack(), changes: [.piston])
  var cue = Cue()
  var pilot = Pilot(takingLeft: true)
  drive(&game, &cue, while: { !$0.isStopped }) { pilot.input(for: $0) }
  #expect(cue.stage == .workshop)
  let old = cue
  cue.follow(Game(track: plainTrack(), parts: 3))
  #expect(cue.stage == .waiting)
  #expect(cue.row == 0)
  #expect(
    (cue.boosts, cue.landings, cue.shields, cue.gifts) == (old.boosts, old.landings, old.shields, old.gifts))
}

/// The app can be opened there, with a car that has not been driven.
@Test func aCarBetweenTwoTracksIsParked() {
  var cue = Cue()
  let game = Game(track: Track(seed: 1))
  cue.follow(game)
  #expect(cue.stage == .waiting)
  cue.follow(game, isBetween: true)
  #expect(cue.stage == .workshop && cue.speed == 0 && cue.depth == 0)
}

@Test func theWorkshopSaysWhatCannotBeChosen() {
  var cue = Cue()
  let run = Run(seed: 1)
  cue.choose(.go, in: run)
  #expect(cue.action == .choose)
  cue.choose(.newOffers, in: run)
  #expect(cue.action == .refuse)
  #expect(cue.actions == 2)
}

/// The sound of a purchase waits for the part, and nothing else does.
@Test func whatCannotBeBoughtIsToldAtOnce() {
  let run = Run(seed: 1)
  var cue = Cue()
  cue.act(.buy)
  #expect(cue.wait == 0 && cue.level == 1)
  cue.choose(.newOffers, in: run, fastening: 0.46)
  #expect(cue.action == .refuse && cue.wait == 0)
}

/// What `homing` steers is not the player's own landing, and the next one is.
@Test func aLandingThatHomingHelpedIsPlain() {
  func landings(_ changes: Set<Change>) -> [Bool] {
    let track = Track(
      platforms: [
        Box(centre: [0, -0.5, 60], size: [8, 1, 120]), Box(centre: [4.2, -0.5, 160], size: [6, 1, 62]),
        Box(centre: [4.2, -0.5, 420], size: [6, 1, 440]),
      ], length: 600)
    var game = Game(track: track, changes: changes)
    var cue = Cue()
    var helped: [Bool] = []
    while game.car.z < 260, game.tally.falls == 0 {
      let isAtEdge = (game.car.z > 117 && game.car.z < 120) || (game.car.z > 188 && game.car.z < 191)
      game.advance(by: 1.0 / 60, input: Input(jump: isAtEdge))
      let old = cue
      cue.follow(game)
      if cue.landings != old.landings { helped.append(cue.isHelped) }
    }
    return helped
  }
  #expect(landings([.homing]) == [true, false])
}

/// A hint before an edge, and nothing at all for the inside of a bend, which is seen along the screen.
@Test(arguments: Style.allCases) func theEdgeIsAHintAndTheInsideIsSilent(style: Style) {
  let edge = hear(style) { $0.edge = 1 }
  #expect(edge.after.onPhone.level < 1.3 * edge.before.onPhone.level)
  let inside = hear(style) { $0.bend = 1 }
  #expect(inside.after.level < 1.1 * inside.before.level)
}

/// The wind is the weather, so a jump does not change it.
@Test(arguments: Style.allCases) func aJumpDoesNotChangeTheWind(style: Style) {
  func wind(isInAir: Bool) -> Float {
    // Without speed there is nothing of the car in it.
    let calm = Band(style: style).play(driving(0, isInAir: isInAir), seconds: 2).part(1, 2).level
    let windy = Band(style: style).play(driving(0, wind: 6, isInAir: isInAir), seconds: 2).part(1, 2).level
    return (windy * windy - calm * calm).squareRoot()
  }
  let (road, air) = (wind(isInAir: false), wind(isInAir: true))
  #expect(road > 0.001 && abs(air / road - 1) < 0.1, "\(road) \(air)")
}

/// The car hums evenly under all the rest, and is heard to be damaged when it has lost parts.
@Test func theCarRunsEvenlyAndSoundsDamaged() {
  func car(parts: Int) -> Take {
    var cue = driving()
    (cue.parts, cue.hasMusic) = (parts, false)
    return Band(style: .toybox).play(cue, seconds: 3).part(1, 3)
  }
  func unevenness(_ take: Take) -> Float {
    let size = 1200
    let windows = stride(from: 0, to: take.left.count - size, by: size).map { start -> Float in
      take.left[start..<(start + size)].reduce(0) { $0 + $1 * $1 }.squareRoot()
    }
    return (windows.max() ?? 0) / max(1e-9, windows.min() ?? 0)
  }
  let whole = car(parts: 4)
  #expect(unevenness(whole) < 1.8, "\(unevenness(whole))")
  #expect(whole.level < 0.04, "\(whole.level)")
  let damaged = car(parts: 1)
  #expect(unevenness(damaged) < 1.8, "\(unevenness(damaged))")
  #expect(damaged.level < 1.3 * whole.level && damaged.level > 0.6 * whole.level, "\(damaged.level) \(whole.level)")
}
