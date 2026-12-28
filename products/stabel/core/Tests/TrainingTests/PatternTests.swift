import Foundation
import Testing

@testable import Training

private struct Dice: RandomNumberGenerator {
  var state: UInt64
  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }
  /// Around zero, with a spread of one.
  mutating func noise() -> Double {
    (-2 * log(Double.random(in: 1e-12..<1, using: &self))).squareRoot()
      * cos(2 * .pi * Double.random(in: 0..<1, using: &self))
  }
}
private let now = Calendar.current.date(
  bySettingHour: 12, minute: 0, second: 0, of: Date(timeIntervalSince1970: 1_790_000_000))!

private let byID: [String: Exercise] = {
  let file = URL(filePath: #filePath).appending(path: "../../../../library/exercises.json")
    .standardized
  let all = try! JSONDecoder().decode([Exercise].self, from: Data(contentsOf: file))
  return Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}()

/// Sessions two days apart. `sleep` is what an hour more of it gives, in percent.
private func sessions(
  _ count: Int, seed: Int, sleep: Double = 0, isKnown: (Int) -> Bool = { _ in true }
) -> [Findings.Session] {
  var dice = Dice(state: UInt64(seed) &* 7919)
  return (0..<count).map { at in
    let hours = 7 + dice.noise()
    let values: [Findings.Factor: Double] = [
      .sleep: hours, .carbs: 3 + dice.noise(), .energy: 32 + 3 * dice.noise(),
      .gap: 4 + dice.noise(),
    ]
    let result = (hours - 7) * sleep + 2.5 * dice.noise()
    return .init(
      date: Date(timeIntervalSince1970: Double(at) * 172_800), result: result,
      values: values.filter { $0.key != .sleep || isKnown(at) }, rest: 5 + dice.noise())
  }
}

@Suite struct Finding {
  @Test func whatIsThereIsMostlyFound() {
    let found = (0..<200).count { seed in
      let all = Findings(sessions(80, seed: seed, sleep: 1.5)).findings
      return all.contains { $0.factor == .sleep && (1...4).contains($0.effect) }
    }
    #expect(found >= 160)
  }
  @Test func noiseIsSeldomTakenForAPattern() {
    let wrong = (0..<500).count { !Findings(sessions(80, seed: $0)).findings.isEmpty }
    #expect(wrong <= 25)
  }
  @Test func whatGoesAgainstTheResearchIsNotSaid() {
    let all = (0..<50).flatMap { Findings(sessions(80, seed: $0, sleep: -2)).findings }
    #expect(all.allSatisfy { $0.factor != .sleep })
  }
  @Test func fewKnownNightsSayNothing() {
    let some = Findings(sessions(80, seed: 1, sleep: 4) { $0 < Findings.least - 1 })
    #expect(some.known(.sleep) == Findings.least - 1)
    #expect(some.findings.allSatisfy { $0.factor != .sleep })
    #expect(
      Findings(sessions(80, seed: 1, sleep: 4) { $0 % 3 > 0 }).findings.first?.factor == .sleep)
    #expect(Findings([]).findings.isEmpty)
  }
  @Test func theExampleShowsTheSleepThatWasPutInIt() throws {
    let nights = Vital.nights(until: now)
    let diary = Diary.example(until: now)
    let log = Log.example(in: byID, until: now, form: nights.form)
    let found = Findings(log, diary, sleep: nights, at: now)
    #expect(found.findings.map(\.factor) == [.sleep])
    let even = Findings(Log.example(in: byID, until: now), diary, sleep: nights, at: now)
    #expect(even.findings.isEmpty)
    let some = Findings(log, diary, sleep: nights, among: [.gap], at: now)
    #expect(some.known(.gap) > 0 && some.known(.sleep) == 0 && some.known(.energy) == 0)
    #expect(Findings(log, diary, sleep: Vital(), at: now).findings.isEmpty)
  }
  @Test func theCarefulFirstWeightsDoNotHideIt() {
    let found = (0..<10).count { seed in
      var dice = Dice(state: UInt64(seed) &* 7919)
      var nights = Vital.nights(until: now)
      for at in nights.days.indices { nights.days[at].value = 6.7 + 0.8 * dice.noise() }
      let log = Log.example(in: byID, until: now, form: nights.form)
      return Findings(log, Diary(), sleep: nights, at: now).findings.map(\.factor) == [.sleep]
    }
    #expect(found >= 8)
  }
}
