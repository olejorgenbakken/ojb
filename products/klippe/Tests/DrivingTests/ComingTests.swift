import Testing

@testable import Driving

/// What a run and its tracks are, in one number that is the same on every machine.
private func mark(of text: String) -> UInt64 { text.utf8.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 } }

/// Centimetres, so that the last digit of a machine does not count.
private func told(_ track: Track) -> String {
  func round(_ at: SIMD3<Double>) -> [Int] { [at.x, at.y, at.z].map { Int(($0 * 100).rounded()) } }
  let platforms = track.platforms.map { round($0.centre) + round($0.size) }
  return "\(track.biome) \(track.weather.rawValue) \(platforms) \(track.pickups.map { "\($0.kind) \(round($0.place))" }) \(track.choices.count)"
}

/// Places that are only drawn change no track that somebody has the code of, or is in the middle of.
@Test func thePlacesThatAreComingChangeNothing() throws {
  #expect(Biome.allCases == [.canyon, .desert, .forest, .peaks, .sea, .roofs])
  var all = ""
  for seed in 1...40 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    // Each is finished without driving it, since only what comes next is looked at.
    var done = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60))
    while !done.isStopped { done.advance(by: 1.0 / 60, input: Input()) }
    run.choose(.go)
    for _ in 0..<4 {
      all += told(run.game().track.taking(.left))
      run.end(done)
      guard run.stage == .workshop else { break }
      all += "\(run.plans.map { "\($0.seed) \($0.biome) \($0.weather.rawValue)" })"
      #expect(run.plans.allSatisfy { Biome.allCases.contains($0.biome) })
      for option in [Run.Option.tracks, .track(0), .go] { run.choose(option) }
    }
  }
  for biome in Biome.allCases { all += told(Track(seed: 7, biome: biome).taking(.right)) }
  // From when the weather comes and goes along a track.
  #expect(mark(of: all) == 15_213_703_818_758_546_981)
}
