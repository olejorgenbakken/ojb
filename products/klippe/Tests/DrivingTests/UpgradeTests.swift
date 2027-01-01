import Foundation
import Testing

@testable import Driving

private let tick = 1.0 / 120
private let road = Track(platforms: [Box(centre: [0, -0.5, 5000], size: [8, 1, 10_040])], length: 9000)

private func game(_ upgrades: [Upgrade: Int] = [:], on track: Track = road, model: Model = .commuter) -> Game {
  Game(track: track, upgrades: upgrades, model: model)
}

/// What it is without it and at each of the three levels.
private func each(_ upgrade: Upgrade, on track: Track = road, _ value: (Game) -> Double) -> [Double] {
  (0...3).map { value(game($0 == 0 ? [:] : [upgrade: $0], on: track)) }
}

private func isNear(_ one: [Double], _ other: [Double]) -> Bool { one.count == other.count && zip(one, other).allSatisfy { abs($0 - $1) < 1e-6 } }

@Test func thereAreSeventeenWithRoomForThreeLevels() {
  #expect(Upgrade.allCases.count == 17 && Upgrade.allCases.filter { $0.highestLevel == 1 } == [.spareWheel])
  #expect(Rarity.allCases.map { rarity in Upgrade.allCases.count { $0.rarity == rarity } } == [6, 7, 3, 1])
}

/// The words and the numbers say the same.
@Test func turboGivesMoreForEachRev() {
  let speeds = each(.turbo) { game in
    var game = game
    game.tally.times = 3
    return game.topSpeed / 24
  }
  #expect(isNear(speeds, [1.1, 1.12, 1.14, 1.16]))
  // At the lowest revs there is nothing to give more of.
  #expect(isNear(each(.turbo, \.topSpeed), [24, 24, 24, 24]))
  #expect((1...3).map { Upgrade.turbo.effect(at: $0) } == [6, 7, 8].map { "Each rev gives \($0) % more speed" })
}

@Test func nitroGainsSpeedFaster() {
  let times = each(.nitro) { game in
    var (game, time) = (game, 0.0)
    while game.speed < 24 { game.advance(by: tick, input: Input()); time += tick }
    return time
  }
  for (time, faster) in zip(times, [1, 1.3, 1.6, 2]) { #expect(abs(time - 2 / faster) < 0.03, "\(times)") }
}

/// So many spark plugs on the road, and then the revs.
private func revs(_ upgrades: [Upgrade: Int], plugs: Int) -> Game {
  var track = Track(platforms: [Box(centre: [0, -0.5, 300], size: [8, 1, 600])], length: 500)
  track.pickups = (0..<plugs).map { Pickup(kind: .times, place: [0, 0, 60 + 10 * Double($0)]) }
  var game = game(upgrades, on: track)
  while game.status == .driving { game.advance(by: tick, input: Input()) }
  return game
}

@Test func aSparkPlugGivesMoreWithTuneUp() {
  #expect(isNear([[:], [.tuneUp: 1], [.tuneUp: 2], [.tuneUp: 3]].map { revs($0, plugs: 2).tally.times }, [1.5, 1.6, 1.8, 2]))
  // What it gave besides what all plugs give is told at the finish.
  #expect(revs([.tuneUp: 3], plugs: 2).shares == [.init(upgrade: .tuneUp, gift: .times(0.5))] && revs([:], plugs: 2).shares.isEmpty)
}

@Test func theRevsGoHigherWithNoLimit() {
  #expect([[:], [.noLimit: 1], [.noLimit: 2], [.noLimit: 3]].map { revs($0, plugs: 30).tally.times } == [4, 5, 6, 7])
}

@Test func aBadLandingCostsLessWithHydraulics() {
  let boxes = [Box(centre: [0, -0.5, 60], size: [12, 1, 140]), Box(centre: [0, -0.5, 240], size: [6, 1, 200])]
  let left = each(.hydraulics, on: Track(platforms: boxes, length: 330)) { game in
    var game = game
    game.tally.times = 2
    while game.landings == 0 { game.advance(by: tick, input: Input(steer: max(-1, min(1, (2.9 - game.car.x) * 3)), jump: game.car.z > 126)) }
    return game.tally.times
  }
  #expect(left == [2, 2, 2, 2])
}

@Test func jetsJumpHigher() {
  let heights = each(.jets, \.jumpHeight)
  #expect(zip(heights, [1, 1.18, 1.31, 1.44]).allSatisfy { abs($0 / heights[0] - $1) < 0.006 }, "\(heights)")
}

/// How long one jump takes with these holds, in shares of a second after it began.
private func air(_ upgrades: [Upgrade: Int], model: Model = .commuter, holds: [ClosedRange<Double>]) -> Double {
  var (game, time) = (game(upgrades, model: model), 0.0)
  game.advance(by: 1, input: Input())
  game.advance(by: tick, input: Input(jump: true))
  while !game.isOnPlatform {
    game.advance(by: tick, input: Input(glide: holds.contains { $0.contains(time) }))
    time += tick
  }
  return time
}

/// A touch that was the jump and is not let go.
private let kept = [0.0...9]
/// Let go, and then held on the way down.
private let later = [0.45...9.0]

@Test func aHoldWithWingsGlides() {
  let times = [[:], [.wings: 1], [.wings: 2], [.wings: 3]].map { air($0, holds: kept) }
  #expect(times == times.sorted() && Set(times).count == 4)
  // It begins by itself at the top when the first touch is kept, and also when it comes later. Without wings a hold does nothing.
  #expect(air([.wings: 1], holds: later) > times[0] && air([:], holds: later) == times[0] && air([.wings: 1], holds: []) == times[0])
}

@Test func aHoldWithAirBrakeComesDownFast() {
  let plain = air([:], holds: [])
  let times = [1, 2, 3].map { air([.airBrake: $0], holds: later) }
  #expect(times[0] < plain && times == times.sorted(by: >) && Set(times).count == 3, "\(plain) \(times)")
  // A touch that was the jump never brakes, however long it is held.
  #expect(air([.airBrake: 3], holds: kept) == plain)
}

/// With both, the first hold glides and the next brakes.
@Test func theSecondHoldBrakes() {
  let both: [Upgrade: Int] = [.wings: 1, .airBrake: 3]
  #expect(air(both, holds: kept) == air([.wings: 1], holds: kept))
  let onlyGlides = air([.wings: 1], holds: [0...0.5, 0.55...9])
  #expect(air(both, holds: [0...0.5, 0.55...9]) < onlyGlides && air([.wings: 1], holds: [0...0.5]) == onlyGlides)
  // The same for a car that glides by itself.
  #expect(air([.airBrake: 3], model: .paper, holds: kept) == air([:], model: .paper, holds: kept))
  #expect(air([.airBrake: 3], model: .paper, holds: [0...0.5, 0.55...9]) < air([:], model: .paper, holds: [0...0.5, 0.55...9]))
}

/// The hold begins again with each jump.
@Test func eachJumpHasItsOwnGlide() {
  var game = game([.wings: 1])
  for _ in 0..<2 {
    game.advance(by: 1, input: Input())
    game.advance(by: tick, input: Input(jump: true))
    var hasGlided = false
    while !game.isOnPlatform { game.advance(by: tick, input: Input(glide: true)); hasGlided = hasGlided || game.isGliding }
    #expect(hasGlided && !game.isGliding)
  }
}

@Test func chainsTurnBetterWhereItIsRough() {
  for weather in [Weather.rain, .dust] {
    let turns = each(.chains, on: Track(seed: 3, weather: weather), \.turning)
    #expect(isNear(turns.map { $0 / turns[0] }, [1, 1.3, 1.45, 1.6]), "\(turns)")
  }
  #expect(Set(each(.chains, on: Track(seed: 3, weather: .clear), \.turning)).count == 1)
}

@Test func aSpoilerTakesTheWind() {
  let pushes = each(.spoiler, on: Track(seed: 3, weather: .windy), \.push)
  #expect(pushes[0] != 0 && isNear(pushes.map { $0 / pushes[0] }, [1, 0.7, 0.5, 0.3]))
}

@Test func headlightsShowMoreInDust() {
  #expect(isNear(each(.headlights, on: Track(seed: 3, weather: .dust), \.dust), [1, 0.8, 0.6, 0.35]))
}

/// A nut each so many metres. A fall leads back, and what is driven again gives nothing.
@Test func aTaximeterPaysForTheWayOnce() {
  func nuts(_ level: Int, falls: Bool) -> Game {
    let road = [Box(centre: [0, -0.5, 310], size: [8, 1, 660]), Box(centre: [0, -0.5, 1000], size: [8, 1, 700])]
    var game = Game(track: Track(platforms: road, length: 1300), upgrades: [.taximeter: level], nuts: 5)
    game.tally.times = 4
    while game.status == .driving { game.advance(by: tick, input: Input(jump: game.car.z > 638 && (!falls || game.tally.falls > 0))) }
    #expect(game.status == .finished && (game.tally.falls > 0) == falls)
    return game
  }
  for (level, each) in [(1, 300.0), (2, 220), (3, 150)] {
    let (whole, fallen) = (nuts(level, falls: false), nuts(level, falls: true))
    #expect(whole.tally.nuts == Int((1300 - whole.track.start) / each) && fallen.tally.isBroke && fallen.tally.nuts < whole.tally.nuts, "\(level)")
    #expect(whole.shares == [.init(upgrade: .taximeter, gift: .nuts(whole.tally.nuts))])
    #expect(whole.tally.nuts <= whole.mostNuts)
  }
}

/// A fall takes what the taximeter gave too.
@Test func aFallThatTakesTheNutsTakesThoseFromTheTaximeter() {
  let road = [Box(centre: [0, -0.5, 200], size: [8, 1, 440])]
  var game = Game(track: Track(platforms: road, length: 900), upgrades: [.taximeter: 3])
  while game.tally.falls == 0 { game.advance(by: tick, input: Input()) }
  #expect(game.status == .driving && game.tally.isBroke && game.tally.nuts == 0 && game.shares.isEmpty)
}

/// In the first workshop with these.
private func workshop(_ upgrades: [Upgrade: Int], seed: UInt64) -> Run {
  var run = Run(seed: seed)
  run.choose(.go)
  var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60))
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  run.end(game)
  return with(upgrades, run)
}

@Test func gpsPaysMoreFromTheSecondLevel() {
  let runs = (0...3).map { workshop($0 == 0 ? [:] : [.gps: $0], seed: 5) }
  #expect(runs.map { $0.pay(for: $0.plan) - runs[0].pay(for: runs[0].plan) } == [0, 0, 2, 4])
}

/// From the track after the one that is driven next, and never the places that are already seen.
@Test func satnavFindsTheRarerPlaces() {
  var shares: [Double] = []
  for level in 0...3 {
    var (rare, all) = (0, 0)
    for seed in 1...150 as ClosedRange<UInt64> {
      var run = workshop(level == 0 ? [:] : [.satnav: level], seed: seed)
      #expect(run.plans == workshop([:], seed: seed).plans)
      while run.stage == .workshop {
        run.choose(.tracks)
        run.choose(.track(0))
        run.choose(.go)
        var game = Game(track: Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60))
        while !game.isStopped { game.advance(by: 0.1, input: Input()) }
        run.end(game)
        for plan in run.plans { (rare, all) = (rare + (plan.biome.rarity == .common ? 0 : 1), all + 1) }
      }
    }
    shares.append(Double(rare) / Double(all))
  }
  #expect(shares == shares.sorted() && shares[3] > shares[0] + 0.05, "\(shares)")
}

/// Used once, it is not for sale again, and a new run has a new one.
@Test func aSpareWheelIsForOneRun() {
  let run = rewritten(workshop([.spareWheel: 1], seed: 4)) { $0["towed"] = true }
  #expect(run.hasUsedSpare && !run.game().hasSpare && !Run(seed: 1).hasUsedSpare)
}
