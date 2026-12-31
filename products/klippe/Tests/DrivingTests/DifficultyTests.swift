import Foundation
import Testing

@testable import Driving

/// What a player does in the workshop.
enum Buying: CaseIterable {
  case nothing, sensible
  /// And then anything else that is no loss, with new offers for as long as there are nuts for one.
  case spends
}

private struct Result {
  var falls: [Int] = []
  var isWon = false
  /// What each finished track gave.
  var nuts: [Int] = []
  var isEscaped = 0
}

/// What helps nearly any car, the best first.
let useful: [Change] = [
  .airjump, .steering, .rumble, .springs, .towing, .hopper, .homing, .wings, .turbo, .spoiler,
]

/// A whole run. `carrying` is on the car from the start, to see what it is worth.
private func play(
  _ skill: Pilot.Skill, _ buying: Buying, seed: UInt64, carrying: [Change: Int] = [:], isDragging: Bool = false,
  isBurdened: Bool = false, isGreedy: Bool = false
) -> Result {
  var run = Run(seed: seed)
  if !carrying.isEmpty { run = with(carrying, run) }
  var result = Result()
  var random = SeededRandom(state: seed ^ 0xCAFE)
  while run.stage == .ready {
    run.choose(.go)
    var game = run.game()
    var pilot = Pilot(taking: Bool.random(using: &random) ? .left : .right, skill: skill, seed: random.next())
    pilot.isDragging = isDragging
    pilot.isGreedy = isGreedy
    while !game.isStopped { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    run.end(game)
    result.falls.append(game.tally.falls)
    if game.status == .finished { result.nuts.append(run.pay.reduce(0) { $0 + $1.nuts }) }
    guard run.stage == .workshop else { break }
    if buying == .sensible {
      while let one = useful.first(where: { run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
    }
    run.choose(.tracks)
    // There is always one without a burden, for those who do not want it.
    let wanted = run.plans.indices.filter { (run.plans[$0].burden != nil) == isBurdened }
    run.choose(.track((wanted.isEmpty ? Array(run.plans.indices) : wanted).randomElement(using: &random)!))
  }
  result.isWon = run.stage == .won
  return result
}

/// Upgrades can only be bought, so they are written into what is saved.
func with(_ levels: [Change: Int], _ run: Run, car: String? = nil) -> Run {
  var saved = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = levels.keys.map(\.rawValue)
  saved["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
  return try! JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

/// Spread over the cores.
func inParallel<Value: Sendable>(_ count: Int, _ work: @escaping @Sendable (UInt64) -> Value) async -> [Value] {
  await withTaskGroup(of: Value.self) { group in
    for seed in 1...UInt64(count) { group.addTask { work(seed) } }
    return await group.reduce(into: []) { $0.append($1) }
  }
}

/// Falls on tracks of one number, for a car without changes that can always pay for them, up to four.
private func falls(_ skill: Pilot.Skill, on number: Int, count: Int) async -> Double {
  let all = await inParallel(count) { seed in
    let track = Track(seed: seed, difficulty: Double(number - 1) / Double(Run.tracks - 1))
    var game = Game(track: track)
    var pilot = Pilot(taking: seed.isMultiple(of: 2) ? .left : .right, skill: skill, seed: seed)
    while game.status == .driving, game.tally.falls < 4 {
      if !game.canPay { game.give(1) }
      game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    }
    return Double(game.tally.falls)
  }
  return all.reduce(0, +) / Double(count)
}

@Test func eachTrackIsHarderThanTheOneBefore() async {
  var averages: [Double] = []
  for number in 1...Run.tracks { averages.append(await falls(.middling, on: number, count: 160)) }
  // Two at a time, since luck is large.
  let pairs = zip(averages, averages.dropFirst(2))
  #expect(pairs.allSatisfy { $0 < $1 }, "\(averages)")
  #expect(averages[0] < 0.8 && averages[7] > 3 * averages[0], "\(averages)")
}

/// The numbers the difficulty is made for. They hold for these drivers, and what people do is not known.
@Test func aRunIsWonNowAndThen() async {
  func runs(_ skill: Pilot.Skill, _ buying: Buying, count: Int = 120) async -> (third: Double, won: Double) {
    let results = await inParallel(count) { play(skill, buying, seed: $0) }
    func share(_ count: Int) -> Double { Double(count) / Double(results.count) }
    return (share(results.count { $0.falls.count >= 3 }), share(results.count(where: \.isWon)))
  }
  let (new, poor) = (await runs(.new, .nothing, count: 400), await runs(.middling, .nothing, count: 400))
  let (middling, good) = (await runs(.middling, .sensible), await runs(.good, .sensible))
  // The first two tracks let most middling drivers through, and some of the new ones. Since a fall takes nuts and not one of four parts,
  // fewer get that far than before. The numbers are set again when slope and the kinds of road are there.
  #expect(new.third > 0.35 && poor.third > 0.75, "\(new) \(poor)")
  #expect(poor.won < 0.25 && middling.won > poor.won + 0.1 && middling.won < 0.75, "\(poor) \(middling)")
  #expect(good.won > 0.8, "\(good)")
}

func changes(in text: String) -> [Change: Int] {
  text.split(separator: ",").reduce(into: [:]) { levels, text in
    let parts = text.split(separator: ":")
    if let change = Change(rawValue: String(parts[0])) { levels[change] = parts.count > 1 ? Int(parts[1]) : 1 }
  }
}

private let environment = ProcessInfo.processInfo.environment

/// Prints a table, in about a minute. `MEASURE=run` is a new car, and `MEASURE=springs:3,airjump:1` starts each
/// run with those. With `THUMB=dragged` they drag a thumb, and with
/// `BURDEN=always` a track with a burden is taken when there is one. With `TIMES=always` the driver goes for all that multiplies.
@Test(.enabled(if: environment["MEASURE"] != nil))
func measure() async {
  let count = 150
  let carrying = (environment["MEASURE"] ?? "").split(separator: ",").reduce(into: [Change: Int]()) { levels, text in
    let parts = text.split(separator: ":")
    if let change = Change(rawValue: String(parts[0])) { levels[change] = parts.count > 1 ? Int(parts[1]) : 1 }
  }
  let isDragging = environment["THUMB"] == "dragged"
  let isBurdened = environment["BURDEN"] == "always"
  let isGreedy = environment["TIMES"] == "always"
  print("On the car: \(carrying)")
  for (name, skill) in [("new", Pilot.Skill.new), ("middling", .middling), ("good", .good)] {
    for buying in Buying.allCases {
      let results = await inParallel(count) {
        play(skill, buying, seed: $0, carrying: carrying, isDragging: isDragging, isBurdened: isBurdened, isGreedy: isGreedy)
      }
      let tracks = 1...Run.tracks
      let reached = tracks.map { track in results.count { $0.falls.count >= track } }
      let falls = tracks.map { track in
        let there = results.filter { $0.falls.count >= track }.map { Double($0.falls[track - 1]) }
        return there.isEmpty ? "  -" : String(format: "%.1f", there.reduce(0, +) / Double(there.count))
      }
      let ends = results.filter { !$0.isWon }.map(\.falls.count).sorted()
      print(
        "\(name), \(buying)".padding(toLength: 20, withPad: " ", startingAt: 0),
        "falls", falls.joined(separator: " "),
        "| reached %", reached.map { String($0 * 100 / count) }.joined(separator: " "),
        "| nuts a track", String(format: "%.1f", Double(results.flatMap(\.nuts).reduce(0, +)) / Double(max(1, results.flatMap(\.nuts).count))),
        "most", results.flatMap(\.nuts).max() ?? 0,
        "| won %", results.count(where: \.isWon) * 100 / count, "| over on", ends.isEmpty ? "-" : "\(ends[ends.count / 2])")
    }
  }
}
