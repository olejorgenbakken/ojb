import Foundation
import Testing

@testable import Driving

/// What an upgrade cost for each of its three levels before there were 17 of them, and a fourth level cost 32.
private let oldPrices = [
  "turbo": 8, "steering": 8, "springs": 8, "splash": 8, "lamps": 8, "rumble": 8, "piston": 8, "magnet": 8, "airjump": 14, "wings": 14, "tripod": 0, "sail": 14,
  "rocket": 14, "radar": 14, "toll": 14, "monsoon": 14, "junction": 14, "spoiler": 22, "streak": 22, "echo": 22, "towing": 32, "hopper": 32, "homing": 32,
]

/// Runs that the version before wrote, at every point of a run. Together they have each upgrade at each level, each tool, each sign in the
/// hands and at a track, each car, each trait and each burden there was. `KLIPPE_RUNS` is another file with one run on each line.
private let lines: [String] = {
  let own = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "Saved/before-upgrades.jsonl")
  let file = ProcessInfo.processInfo.environment["KLIPPE_RUNS"].map { URL(filePath: $0) } ?? own
  return try! String(contentsOf: file, encoding: .utf8).split(separator: "\n").map(String.init)
}()

@Test func theSavedRunsHaveAllThatIsGone() throws {
  let all = lines.joined()
  for name in Array(oldPrices.keys) + ["weld", "swap", "copy", "roadwork", "quarry", "viewpoint", "market", "detour", "shortcut", "forecast", "nightfall"]
    + ["rally", "monster", "trike", "buggy", "bus", "paper", "loaded", "lucky", "trailer", "crosswind"]
  { #expect(all.contains("\"\(name)\""), "\(name)") }
}

/// It is where it was, and all that was paid for is on the car or in the nuts.
@Test func aRunFromBeforeTheUpgradesLosesNothing() throws {
  for line in lines {
    let old = try JSONSerialization.jsonObject(with: Data(line.utf8)) as! [String: Any]
    let run = try JSONDecoder().decode(Run.self, from: Data(line.utf8))
    #expect(run.stage.rawValue == old["stage"] as? String && run.number == old["number"] as? Int && run.plans.count == (old["plans"] as! [Any]).count)
    #expect(run.model.holds(run.owned) && run.upgrades.allSatisfy { (1...$0.key.highestLevel).contains($0.value) }, "\(line)")

    var worth = old["nuts"] as! Int
    let levels = old["levels"] as! [Any]
    for index in stride(from: 0, to: levels.count, by: 2) {
      let level = levels[index + 1] as! Int
      worth += min(level, 3) * oldPrices[levels[index] as! String]! + max(0, level - 3) * 32
    }
    // Towing cost the same for each of its levels, and never had more than one here.
    if ["trike", "soapbox"].contains(old["model"] as? String) { worth += 22 }
    #expect(run.nuts + run.upgrades.reduce(0) { $0 + $1.value * $1.key.price } == worth, "\(line)")
    #expect(try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(run)) == run)
  }
}

/// All there is to choose can be chosen, and the next track is driven to its end.
@Test func aRunFromBeforeTheUpgradesGoesOn() async throws {
  let all = lines.prefix(60)
  await withTaskGroup(of: Void.self) { group in
    for line in all {
      group.addTask {
        var run = try! JSONDecoder().decode(Run.self, from: Data(line.utf8))
        for option in run.options {
          var next = run
          next.choose(option)
          _ = (next.goods, next.game().mostNuts)
        }
        if run.stage == .won { run.choose(.endless) }
        if run.stage == .over { run.choose(.newRun) }
        if run.stage == .workshop { run.choose(.newOffers); run.choose(.tracks) }
        if run.stage == .tracks { run.choose(.track(run.plans.count - 1)) }
        if run.stage == .ready { run.choose(.go) }
        #expect(run.stage == .driving, "\(line)")
        var game = run.game()
        var pilot = Pilot(takingLeft: true)
        while !game.isStopped { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
        run.end(game)
        #expect([.workshop, .won].contains(run.stage), "\(line)")
      }
    }
  }
}
