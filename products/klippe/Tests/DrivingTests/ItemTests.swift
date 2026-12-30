import Foundation
import Testing

@testable import Driving

/// In the first workshop of a run, with these on the car and these in the hands.
private func workshop(_ seed: UInt64 = 5, _ levels: [Change: Int] = [:], items: [Item]) throws -> Run {
  var run = Run(seed: seed)
  run.choose(.go)
  run.end(finished())
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = levels.keys.map(\.rawValue)
  saved["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
  saved["items"] = items.map(\.rawValue)
  return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
}

private func finished(items: Int = 0) -> Game {
  var track = Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60)
  if items > 0 { track = Track(seed: 3, trait: .loaded) }
  var game = Game(track: track)
  var pilot = Pilot(takingLeft: true)
  while !game.isStopped { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
  return game
}

/// Puts it up at the first track, and gives both.
private func puttingUp(_ item: Item, seed: UInt64 = 5) throws -> (before: Run, after: Run) {
  var run = try workshop(seed, items: [item])
  #expect(!run.options.contains(.putUp(item, at: 0)))
  run.choose(.tracks)
  let before = run
  run.choose(.putUp(item, at: 0))
  #expect(run.items.isEmpty && run.stage == .tracks && Array(run.plans.dropFirst()) == Array(before.plans.dropFirst()))
  return (before, run)
}

private func whole(_ track: Track) -> Track {
  var track = track
  while track.nextChoice != nil { track = track.taking(.left) }
  return track
}

@Test func whatTheWaysGiveIsKeptAndTheNewestStay() {
  let game = finished(items: 2)
  #expect(game.items.count == game.track.ways.count && game.items.count >= Run.held)
  var run = Run(seed: 1)
  run.choose(.go)
  run.end(game)
  #expect(run.items == game.items.suffix(Run.held))
}

@Test func noticesChangeWhatTheTrackIs() throws {
  for seed in 1...20 as ClosedRange<UInt64> {
    var (before, after) = try puttingUp(.detour, seed: seed)
    #expect(after.plans[0].seed != before.plans[0].seed && !before.plans.map(\.biome).contains(after.plans[0].biome))
    #expect(after.plans[0].biome != after.plan.biome)
    (before, after) = try puttingUp(.forecast, seed: seed)
    #expect(after.plans[0].weather != before.plans[0].weather && after.plans[0].biome.weathers.contains(after.plans[0].weather))
    (before, after) = try puttingUp(.nightfall, seed: seed)
    #expect(after.preview(of: 0).track.daytime == .night && after.pay(for: after.plans[0]) == before.pay(for: before.plans[0]) + Plan.nightPay)
    (before, after) = try puttingUp(.shortcut, seed: seed)
    var track = after.preview(of: 0).track
    var isThere = track.nextChoice!.isEscape
    while track.nextChoice != nil { track = track.taking(.left); isThere = isThere || track.nextChoice?.isEscape == true }
    #expect(isThere, "\(seed)")
    // The same twice would do nothing.
    #expect(!after.options.contains { if case .putUp = $0 { true } else { false } })
  }
}

@Test func roadworkHasMoreHazardsAndPaysTwice() {
  var (plain, more) = (0, 0)
  for seed in 1...100 as ClosedRange<UInt64> {
    func nuts(_ notices: Set<Item>) -> Int {
      var track = Track(seed: seed, notices: notices)
      while let choice = track.nextChoice {
        let left = choice.left
        track = track.taking(left.roadType == .slope || left.roadType == .narrow || left.weather == .windy ? .left : .right)
      }
      return track.hazards.reduce(0) { $0 + $1.nuts }
    }
    (plain, more) = (plain + nuts([]), more + nuts([.roadwork]))
    #expect(nuts([.roadwork]) > 0, "\(seed)")
  }
  #expect(more > 3 * plain, "\(more) \(plain)")
}

@Test func nutsAndMultipliersCanCountTwice() {
  func drive(_ notices: Set<Item>) -> Tally {
    var track = Track(seed: 3, notices: notices)
    while track.nextChoice != nil { track = track.taking(.left) }
    var game = Game(track: track, changes: [.magnet], levels: [.magnet: 3])
    var pilot = Pilot(takingLeft: true)
    while !game.isStopped { game.advance(by: 1.0 / 120, input: pilot.input(for: game)) }
    return game.tally
  }
  let plain = drive([])
  #expect(plain.nuts > 0 && plain.times > 1 && plain.times < 3)
  #expect(drive([.quarry]).nuts == 2 * plain.nuts && drive([.viewpoint]).times == 2 * plain.times - 1)
}

@Test func aMarketHasSomethingRare() throws {
  for seed in 1...40 as ClosedRange<UInt64> {
    var run = try workshop(seed, items: [.market])
    run.choose(.tracks)
    run.choose(.putUp(.market, at: 0))
    run.choose(.track(0))
    run.choose(.go)
    run.end(finished())
    #expect(run.offers.contains { run.rarity(of: $0) >= .rare } && run.offers.count == 3)
  }
}

@Test func toolsWorkOnTheCar() throws {
  var run = try workshop(5, [.turbo: 1, .springs: 2, .piston: 3], items: [.weld, .copy])
  #expect(run.options.contains(.weld(.turbo, losing: .piston)) && !run.options.contains(.weld(.piston, losing: .turbo)))
  #expect(!run.options.contains(.copy(.piston)) && !run.options.contains(.swap(.turbo)))
  run.choose(.copy(.springs))
  #expect(run.level(.springs) == 3 && run.items == [.weld] && !run.options.contains(.copy(.turbo)))
  run.choose(.weld(.turbo, losing: .piston))
  #expect(run.levels == [.turbo: 3, .springs: 3] && run.items.isEmpty)

  var other = try workshop(5, [.turbo: 2, .wings: 1, .hopper: 1], items: [.swap])
  #expect(!other.options.contains(.swap(.hopper)))
  other.choose(.swap(.turbo))
  let new = try #require(other.owned.first { $0 != .wings && $0 != .hopper })
  // Its place is free, and the one on the roof is still there.
  #expect(new.rarity == .uncommon && other.level(new) == 2 && other.owned.count == 3 && other.changes.contains(.wings) && other.items.isEmpty)
}

/// What an older version saved goes on with what there still is.
@Test func whatIsNoLongerMadeIsLeftOut() throws {
  let run = try workshop(items: [])
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = ["nomad", "scout", "waterski", "twin", "highway", "turbo", "tripod"]
  saved["levels"] = ["nomad", 3, "scout", 2, "waterski", 1, "twin", 1, "highway", 2, "turbo", 2, "tripod", 1, "paper", 3]
  saved["shelf"] = ["castle", "nomad", NSNull()]
  saved["pay"] = [["reason": "castle", "nuts": 4]]
  saved.removeValue(forKey: "items")
  saved.removeValue(forKey: "hasMarket")
  let old = try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved))
  // TRIPOD and what NOMAD became share a place now, and the highest level stays.
  #expect(old.levels == [.turbo: 2, .lamps: 2, .splash: 3] && old.owned.count == 3)
  #expect(old.shelf == [nil, .splash, nil] && old.pay.isEmpty && old.items.isEmpty && old.nuts == run.nuts)
}
