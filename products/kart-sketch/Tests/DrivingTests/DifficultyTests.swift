import Foundation
import Testing

@testable import Driving

/// What a player does in the workshop.
private enum Buying: CaseIterable {
  case nothing, repairs, anything, sensible
}

private struct Result {
  var falls: [Int] = []
  var isWon = false
}

/// What helps nearly any car, the best first.
private let useful: [Change] = [
  .catapult, .airjump, .steering, .springs, .shield, .parts, .net, .wings, .twin, .turbo, .spoiler, .glue, .crane,
]

/// A whole run. `carrying` is on the car from the start, to see what it is worth.
private func play(
  _ skill: Pilot.Skill, _ buying: Buying, seed: UInt64, carrying: [Change: Int] = [:], isSteeringInAir: Bool = true
) -> Result {
  var run = Run(seed: seed)
  if !carrying.isEmpty { run = with(carrying, run) }
  var result = Result()
  var random = SeededRandom(state: seed ^ 0xCAFE)
  while run.stage == .ready {
    run.choose(.go)
    var game = run.game()
    var pilot = Pilot(takingLeft: .random(using: &random), skill: skill, seed: random.next())
    pilot.isSteeringInAir = isSteeringInAir
    while !game.isStopped { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    run.end(game)
    result.falls.append(game.tally.falls)
    guard run.stage == .workshop else { break }
    if buying != .nothing { while run.canChoose(.repair) { run.choose(.repair) } }
    if buying == .anything {
      while let one = run.offers.first(where: { run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
    } else if buying == .sensible {
      while let one = useful.first(where: { run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
    }
    run.choose(.track(Int.random(in: 0..<run.plans.count, using: &random)))
  }
  result.isWon = run.stage == .won
  return result
}

/// Modifiers can only be bought, so they are written into what is saved.
private func with(_ levels: [Change: Int], _ run: Run) -> Run {
  var saved = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = levels.keys.map(\.rawValue)
  saved["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
  return try! JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

/// Spread over the cores.
private func inParallel<Value: Sendable>(_ count: Int, _ work: @escaping @Sendable (UInt64) -> Value) async -> [Value] {
  await withTaskGroup(of: Value.self) { group in
    for seed in 1...UInt64(count) { group.addTask { work(seed) } }
    return await group.reduce(into: []) { $0.append($1) }
  }
}

private let environment = ProcessInfo.processInfo.environment

/// Prints a table, in about a minute. `MEASURE=run` is a new car, and `MEASURE=springs:3,airjump:1` starts each
/// run with those. With `THUMB=lifted` nobody steers in the air.
@Test(.enabled(if: environment["MEASURE"] != nil))
func measure() async {
  let count = 400
  let carrying = (environment["MEASURE"] ?? "").split(separator: ",").reduce(into: [Change: Int]()) { levels, text in
    let parts = text.split(separator: ":")
    if let change = Change(rawValue: String(parts[0])) { levels[change] = parts.count > 1 ? Int(parts[1]) : 1 }
  }
  let isSteeringInAir = environment["THUMB"] != "lifted"
  print("On the car: \(carrying)")
  for (name, skill) in [("new", Pilot.Skill.new), ("middling", .middling), ("good", .good)] {
    for buying in Buying.allCases {
      let results = await inParallel(count) {
        play(skill, buying, seed: $0, carrying: carrying, isSteeringInAir: isSteeringInAir)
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
        "| won %", results.count(where: \.isWon) * 100 / count, "| over on", ends.isEmpty ? "-" : "\(ends[ends.count / 2])")
    }
  }
}
