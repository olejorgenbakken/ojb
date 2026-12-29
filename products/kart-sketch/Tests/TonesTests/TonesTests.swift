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

  var level: Float { ((Self.power(left) + Self.power(right)) / 2).squareRoot() }
  /// Above 0 when it is louder to the right.
  var balance: Float { Self.power(right) - Self.power(left) }
  /// The largest step from one sample to the next, which is what a click is.
  var steepest: Float { max(Self.steepest(left), Self.steepest(right)) }
  var middle: [Float] { zip(left, right).map { ($0 + $1) / 2 } }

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
    for _ in 0..<Int(seconds * 60) { play(cue, into: &take) }
    return take
  }
}

private struct Fact {
  var time: Double
  var text: String
}

/// A careful player for most of the way, who then lets go: every kind of thing happens.
private func run(seed: UInt64, letsGoAt far: Double = 0.7) -> (take: Take, facts: [Fact]) {
  let track = Track(seed: seed)
  var game = Game(track: track)
  var pilot = Pilot(track, takingLeft: seed % 2 == 0)
  let band = Band()
  var cue = Cue()
  var take = Take()
  var facts: [Fact] = []
  var after = 0
  while after < 240, take.left.count < Int(Band.rate) * 120 {
    let isCareful = game.sled.z < track.length * far
    game.advance(by: 1.0 / 60, input: isCareful ? pilot.input(for: game) : Input())
    let old = cue
    cue.follow(game)
    let time = Double(take.left.count) / Band.rate
    func note(_ happened: Bool, _ text: String) {
      if happened { facts.append(Fact(time: time, text: text)) }
    }
    note(cue.jumps != old.jumps, "jump")
    note(cue.landings != old.landings, "land")
    note(cue.parts < old.parts, "torn")
    note(cue.gifts > old.gifts, "gift")
    note(cue.losses > old.losses, "loss")
    note(cue.status != old.status, "\(cue.status)")
    note(cue.isInBend != old.isInBend, cue.isInBend ? "bend" : "straight")
    note((cue.behind < 12) != (old.behind < 12), cue.behind < 12 ? "near" : "far")
    band.play(cue, into: &take)
    if game.status != .driving { after += 1 }
  }
  return (take, facts)
}

private func driving(
  _ speed: Float = 1, wind: Float = 0, behind: Float = 1000, isInAir: Bool = false
) -> Cue {
  var cue = Cue()
  cue.speed = speed
  cue.wind = wind
  cue.behind = behind
  cue.isInAir = isInAir
  cue.parts = 4
  return cue
}

@Test func aWholeRunIsClean() {
  let (take, facts) = run(seed: 3, letsGoAt: 0.4)
  let all = take.left + take.right
  #expect(all.allSatisfy { $0.isFinite })
  #expect(all.allSatisfy { abs($0) < Mixer.volume })
  // The soft limit is for the rare case, and is not how the mix is held down.
  let limited = all.count { abs($0) > Mixer.volume / 2 }
  #expect(Double(limited) < 0.002 * Double(all.count))
  #expect(abs(all.reduce(0, +) / Float(all.count)) < 0.001)
  #expect(
    ["jump", "land", "torn", "over"].allSatisfy { text in facts.contains { $0.text == text } })

  // The snow goes quiet in the air, and that is what makes the landing stand out.
  func level(from start: Double, to end: Double, _ text: String) -> Float {
    let levels = facts.filter { $0.text == text && $0.time > 1 }
      .map { take.part($0.time + start, $0.time + end).level }
    return levels.sorted()[levels.count / 2]
  }
  let landing = level(from: 0, to: 0.12, "land")
  #expect(landing > 1.6 * level(from: -0.2, to: -0.02, "land"))
  #expect(landing > 1.6 * level(from: -0.3, to: -0.02, "jump"))
}

@Test func theSameCuesGiveTheSameSamples() {
  var end = driving(1, wind: 3, behind: 10)
  end.status = .over
  let takes = (0..<2).map { _ in
    let band = Band()
    return [driving(1, wind: 3, behind: 10), end].map { band.play($0, seconds: 1.5) }
  }
  #expect(zip(takes[0], takes[1]).allSatisfy { $0.left == $1.left && $0.right == $1.right })
}

/// Each change is made in the middle of a steady sound, and must not be steeper than what was there
/// before or comes after.
@Test func changesDoNotClick() {
  let slow = driving(0.2)
  let fast = driving(1.2, wind: 5, behind: 5)
  let air = driving(1, wind: -5, behind: 25, isInAir: true)
  var off = fast
  off.isOn = false
  var over = fast
  over.status = .over
  for (from, to) in [
    (slow, fast), (fast, slow), (fast, air), (air, fast), (fast, off), (fast, over),
  ] {
    let band = Band()
    let before = band.play(from, seconds: 2)
    let after = band.play(to, seconds: 2)
    let seam = Take(
      left: before.left.suffix(100) + after.left.prefix(700),
      right: before.right.suffix(100) + after.right.prefix(700))
    #expect(seam.steepest <= 1.3 * max(before.steepest, after.steepest))
  }
}

@Test func nothingStartsWithAClick() {
  for material in [Material.tub, .string, .bottle, .bucket] {
    var voice = Voice(
      material, hertz: 300, level: 1, side: 0, wait: 0.01, octaves: 0, isMusic: false)
    let sound = (0..<4800).map { _ in voice.next(0).x }
    #expect(sound.prefix(481).allSatisfy { abs($0) < 0.01 })
    let steps = zip(sound, sound.dropFirst()).map { abs($0 - $1) }
    #expect((steps.prefix(500).max() ?? 1) < (steps.max() ?? 0) / 2)
  }
}

@Test(arguments: [-5, 0, 7, 12, 24] as [Float])
func stringsAreInTune(semitones: Float) {
  let hertz = 146.83 * exp2(semitones / 12)
  var voice = Voice(
    .string, hertz: hertz, level: 1, side: 0, wait: 0, octaves: 0, isMusic: true)
  let sound = (0..<9600).map { _ in voice.next(0).x }
  let pitch = Take(left: sound, right: sound).pitch().hertz
  #expect(abs(pitch / Double(hertz) - 1) < 0.01)
}

@Test func windIsHeardFromWhereItComes() {
  // It pushes to the right, so it comes from the left.
  let right = Band().play(driving(0, wind: 4, isInAir: true), seconds: 3)
  let left = Band().play(driving(0, wind: -4, isInAir: true), seconds: 3)
  let still = Band().play(driving(0, wind: 0, isInAir: true), seconds: 3)
  #expect(right.balance < still.balance)
  #expect(left.balance > still.balance)
}

@Test func theAvalancheGetsLouderAsItComesNearer() {
  let levels = [30, 20, 12, 5, 1].map {
    Band().play(driving(0, behind: $0), seconds: 3).level
  }
  #expect(zip(levels, levels.dropFirst()).allSatisfy { $0 < $1 })
}

@Test func offIsSilentAndSoIsAGameThatStopped() {
  let band = Band()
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
@Test func thereIsRoomForEverything() {
  var mixer = Mixer()
  var cue = driving(1.2, wind: 5, behind: 3)
  cue.isInBend = true
  var most = 0
  var left = [Float](repeating: 0, count: 800)
  var right = left
  for frame in 0..<900 {
    if frame % 42 == 0 {
      cue.landings &+= 1
      cue.landing = 1
    }
    if frame % 42 == 1 { cue.jumps &+= 1 }
    if frame % 240 == 0 { cue.parts -= 1 }
    if frame == 721 { cue.gifts += 1 }
    left.withUnsafeMutableBufferPointer { left in
      right.withUnsafeMutableBufferPointer { right in mixer.render(cue, left: left, right: right) }
    }
    most = max(most, mixer.voices.count(where: \.isPlaying))
  }
  #expect(most < mixer.voices.count)
}

/// Nobody can listen on a machine without sound. `LISTEN=run.wav swift test --filter listen` writes a run
/// to a file, and prints how loud, how high and from which side it is over time.
@Test(.enabled(if: ProcessInfo.processInfo.environment["LISTEN"] != nil))
func listen() throws {
  let environment = ProcessInfo.processInfo.environment
  let seed = environment["SEED"].flatMap(UInt64.init) ?? 2
  let far = environment["FAR"].flatMap(Double.init) ?? 0.7
  let clock = ContinuousClock()
  var result: (take: Take, facts: [Fact]) = (Take(), [])
  let spent = clock.measure { result = run(seed: seed, letsGoAt: far) }
  let (take, facts) = result
  let length = Double(take.left.count) / Band.rate
  print("\(length) s, made in \(spent)")
  print("   time  level  pitch  fit  side  what")
  for start in stride(from: 0, to: length - 0.5, by: 0.5) {
    let part = take.part(start, start + 0.5)
    let pitch = part.pitch()
    let what = facts.filter { $0.time >= start && $0.time < start + 0.5 }.map(\.text)
    let side = part.balance / (2 * part.level * part.level + 1e-12)
    print(
      String(
        format: "%7.1f %6.1f %6.0f %4.2f %5.2f  ", start, 20 * log10(part.level + 1e-9),
        pitch.hertz, pitch.fit, side)
        + what.joined(separator: " "))
  }
  var file = Data("RIFF".utf8)
  func add(_ number: Int, bytes: Int) {
    for byte in 0..<bytes { file.append(UInt8(truncatingIfNeeded: number >> (8 * byte))) }
  }
  let size = take.left.count * 4
  add(36 + size, bytes: 4)
  file.append(Data("WAVEfmt ".utf8))
  for (number, bytes) in [(16, 4), (1, 2), (2, 2), (48_000, 4), (192_000, 4), (4, 2), (16, 2)] {
    add(number, bytes: bytes)
  }
  file.append(Data("data".utf8))
  add(size, bytes: 4)
  for index in take.left.indices {
    add(Int(take.left[index] * 32_767), bytes: 2)
    add(Int(take.right[index] * 32_767), bytes: 2)
  }
  try file.write(to: URL(filePath: environment["LISTEN"] ?? ""))
}
