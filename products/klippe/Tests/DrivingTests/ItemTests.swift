import Foundation
import Testing

@testable import Driving

/// In the first workshop of a run, with these on the car and these in the hands.
private func workshop(_ seed: UInt64 = 5, _ levels: [Change: Int] = [:], items: [Item] = [], tool: Item? = nil, nuts: Int = 100) throws -> Run {
  var run = Run(seed: seed)
  run.choose(.go)
  run.end(finished())
  var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(run)) as! [String: Any]
  saved["changes"] = levels.keys.map(\.rawValue)
  saved["levels"] = levels.flatMap { [$0.key.rawValue, $0.value] as [Any] }
  saved["items"] = items.map(\.rawValue)
  saved["tool"] = tool?.rawValue
  saved["nuts"] = nuts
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

/// Uses it at the first track, and gives both.
private func puttingUp(_ item: Item, seed: UInt64 = 5) throws -> (before: Run, after: Run) {
  var run = try workshop(seed, items: [item])
  let option = item.isUsedAtOnce ? Run.Option.use(item, at: 0) : .putUp(item, at: 0)
  #expect(!run.options.contains(option))
  run.choose(.tracks)
  let before = run
  run.choose(option)
  #expect(run.items.isEmpty == item.isUsedAtOnce && run.stage == .tracks && Array(run.plans.dropFirst()) == Array(before.plans.dropFirst()))
  return (before, run)
}

private func whole(_ track: Track) -> Track {
  var track = track
  while track.nextChoice != nil { track = track.taking(.left) }
  return track
}

@Test func aThirdNoticeStaysWhereItIs() throws {
  let game = finished(items: 2)
  #expect(game.items.count == Run.held && game.items == Array(whole(Track(seed: 3, trait: .loaded)).choices.compactMap(\.left.item).prefix(Run.held)))
  var run = Run(seed: 1)
  run.choose(.go)
  run.end(game)
  #expect(run.items == game.items)
  // One is held already, so there is room for one.
  run = try workshop(items: [.quarry])
  run.choose(.tracks)
  run.choose(.track(0))
  var next = run.game()
  var pilot = Pilot(takingLeft: true)
  while !next.isStopped { next.advance(by: 1.0 / 60, input: pilot.input(for: next)) }
  #expect(next.items.count <= 1)
  run.choose(.go)
  run.end(next)
  #expect(run.items == [.quarry] + next.items)
}

@Test func thereAreNeverMoreThanThreeThingsForSale() {
  for seed in 1...200 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    run.choose(.go)
    run.end(finished())
    for _ in 0..<3 {
      #expect(run.shelf.count + (run.tool == nil ? 0 : 1) + (run.otherModel == nil ? 0 : 1) == 3 && (run.tool == nil || run.otherModel == nil))
      run.choose(.newOffers)
    }
  }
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
  }
}

@Test func aNoticeIsOnlyUsedUpByTheTrackThatIsChosen() throws {
  var run = try workshop(items: [.quarry, .market])
  run.choose(.tracks)
  let before = run
  run.choose(.putUp(.quarry, at: 0))
  #expect(run.plans[0].notices == [.quarry] && !run.canChoose(.putUp(.quarry, at: 0)) && !run.canChoose(.takeBack(.quarry, at: 1)))
  // There is only one, so it is moved.
  run.choose(.putUp(.quarry, at: 1))
  #expect(run.plans[0].notices.isEmpty && run.plans[1].notices == [.quarry])
  run.choose(.takeBack(.quarry, at: 1))
  #expect(run.plans.allSatisfy(\.notices.isEmpty) && run.items == before.items && run.options == before.options)
  run.choose(.putUp(.quarry, at: 1))
  run.choose(.putUp(.market, at: 0))
  run.choose(.track(1))
  #expect(run.plan.notices == [.quarry] && run.items == [.market])

  // Two of the same can be up at two tracks.
  var two = try workshop(items: [.quarry, .quarry])
  two.choose(.tracks)
  two.choose(.putUp(.quarry, at: 0))
  two.choose(.putUp(.quarry, at: 1))
  #expect(two.plans[0].notices == [.quarry] && two.plans[1].notices == [.quarry])
  two.choose(.track(0))
  #expect(two.items == [.quarry])
}

@Test func whatIsUpStaysWhenTheTrackIsAnother() throws {
  var run = try workshop(items: [.quarry, .detour])
  run.choose(.tracks)
  run.choose(.putUp(.quarry, at: 0))
  let before = run.plans[0]
  run.choose(.use(.detour, at: 0))
  #expect(run.plans[0].seed != before.seed && run.plans[0].notices == [.quarry] && run.items == [.quarry])
}

@Test func roadworkHasMoreHazardsAndPaysTwice() {
  var (plain, more) = (0, 0)
  for seed in 1...100 as ClosedRange<UInt64> {
    func nuts(_ notices: Set<Item>) -> Int {
      var track = Track(seed: seed, notices: notices)
      while let choice = track.nextChoice {
        let left = choice.left
        track = track.taking(left.kinds.contains(.narrow) || left.weather == .windy ? .left : .right)
      }
      return track.hazards.reduce(0) { $0 + $1.nuts }
    }
    (plain, more) = (plain + nuts([]), more + nuts([.roadwork]))
    #expect(nuts([.roadwork]) > 0, "\(seed)")
  }
  #expect(more > 3 * plain, "\(more) \(plain)")
}

@Test func nutsAndMultipliersCanCountTwice() {
  func drive(_ notices: Set<Item>, _ seed: UInt64) -> Tally {
    var track = Track(seed: seed, notices: notices)
    while track.nextChoice != nil { track = track.taking(.left) }
    var game = Game(track: track, changes: [.magnet], levels: [.magnet: 3])
    var pilot = Pilot(takingLeft: true)
    while !game.isStopped { game.advance(by: 1.0 / 120, input: pilot.input(for: game)) }
    return game.tally
  }
  let seed = (1...40 as ClosedRange<UInt64>).first { drive([], $0).nuts > 0 && drive([], $0).times > 1 && drive([], $0).times < 3 }!
  let plain = drive([], seed)
  #expect(drive([.quarry], seed).nuts == 2 * plain.nuts && drive([.viewpoint], seed).times == 2 * plain.times - 1)
}

@Test func aMarketHasSomethingRare() throws {
  for seed in 1...40 as ClosedRange<UInt64> {
    var run = try workshop(seed, items: [.market])
    run.choose(.tracks)
    run.choose(.putUp(.market, at: 0))
    run.choose(.track(0))
    run.choose(.go)
    run.end(finished())
    #expect(run.offers.contains { run.rarity(of: $0) >= .rare } && run.offers.count >= 2)
  }
}

@Test func toolsWorkOnTheCar() throws {
  var run = try workshop(5, [.turbo: 1, .springs: 2, .piston: 3], tool: .copy)
  #expect(!run.options.contains(.copy(.piston)) && !run.options.contains(.weld(.turbo, losing: .piston)))
  #expect(run.price(.copy(.springs)) == 12)
  run.choose(.copy(.springs))
  #expect(run.level(.springs) == 3 && run.nuts == 88 && run.tool == nil && !run.options.contains(.copy(.turbo)))

  run = try workshop(5, [.turbo: 1, .springs: 3, .piston: 3], tool: .weld)
  #expect(run.options.contains(.weld(.turbo, losing: .piston)) && !run.options.contains(.weld(.piston, losing: .turbo)))
  run.choose(.weld(.turbo, losing: .piston))
  #expect(run.levels == [.turbo: 3, .springs: 3] && run.tool == nil && run.nuts == 100 - Run.toolPrice)

  var other = try workshop(5, [.turbo: 2, .wings: 1, .hopper: 1], tool: .swap)
  #expect(!other.options.contains(.swap(.hopper)))
  other.choose(.swap(.turbo))
  let new = try #require(other.owned.first { $0 != .wings && $0 != .hopper })
  // Its place is free, and the one on the roof is still there.
  #expect(new.rarity == .uncommon && other.level(new) == 2 && other.owned.count == 3 && other.changes.contains(.wings) && other.tool == nil)
}

@Test func aToolWithNothingToUseItOnIsNotForSale() throws {
  for tool in Item.tools { #expect(try workshop(tool: tool).options.allSatisfy { ![.copy(.turbo), .swap(.turbo), .weld(.turbo, losing: .turbo)].contains($0) }) }
  // One has nothing to lose, and nothing is paid when there is too little.
  #expect(try workshop(5, [.turbo: 1], tool: .weld).options == workshop(5, [.turbo: 1]).options)
  var poor = try workshop(5, [.turbo: 1], tool: .swap, nuts: 13)
  let before = poor
  poor.choose(.swap(.turbo))
  #expect(poor == before)
}

@Test func toolsAreOnlySoldAndNeverGiven() throws {
  #expect((1...100 as ClosedRange<UInt64>).allSatisfy { whole(Track(seed: $0)).choices.allSatisfy { $0.left.item?.kind != .tool && $0.right.item?.kind != .tool } })
  var there = 0
  for seed in 1...200 as ClosedRange<UInt64> {
    var run = try workshop(seed, [.turbo: 1, .springs: 1])
    run.choose(.newOffers)
    if run.tool != nil { there += 1 }
  }
  // Half of those without a car.
  #expect((55...95).contains(there), "\(there)")
}

/// Two that were for sale are one now, or one the car has at its highest level.
@Test(arguments: [("scout", "lamps", Change.lamps), ("splash", "nomad", .splash)]) func whatBecameTheSameIsForSaleOnce(first: String, second: String, change: Change) throws {
  func shelf(level: Int?) throws -> [Change?] {
    var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(try workshop(items: []))) as! [String: Any]
    saved["shelf"] = [first, "turbo", second]
    if let level { (saved["changes"], saved["levels"]) = ([second], [second, level]) }
    return try JSONDecoder().decode(Run.self, from: JSONSerialization.data(withJSONObject: saved)).shelf
  }
  #expect(try shelf(level: nil) == [change, .turbo, nil])
  #expect(try shelf(level: 2) == [change, .turbo, nil])
  #expect(try shelf(level: 3) == [nil, .turbo, nil])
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
  // Tripod and what Nomad became share a place now, and the highest level stays.
  #expect(old.levels == [.turbo: 2, .lamps: 2, .splash: 3] && old.owned.count == 3)
  #expect(old.shelf == [nil, nil, nil] && old.pay.isEmpty && old.items.isEmpty && old.nuts == run.nuts)
}
