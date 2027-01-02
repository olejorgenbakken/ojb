import Foundation
import Testing

@testable import Driving

private let road = Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 200)

/// In a workshop with this car to rebuild to.
private func workshop(_ other: Model, on model: Model = .commuter, _ upgrades: [Upgrade: Int] = [:]) -> Run {
  var run = Run(seed: 5)
  run.choose(.go)
  var game = Game(track: road)
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  run.end(game)
  return rewritten(with(upgrades, run, car: model.rawValue)) { ($0["nuts"], $0["otherModel"]) = (100, other.rawValue) }
}

/// Six of any kind, some more of one kind, and one kind it cannot have.
@Test func eachCarHasItsSlots() {
  let of = Dictionary(grouping: Upgrade.allCases, by: \.kind)
  let (speed, air, safety, nuts) = (of[.speed]!, of[.air]!, of[.safety]!, of[.nuts]!)
  #expect(speed.count == 4 && air.count == 3 && safety.count == 5 && nuts.count == 3)
  for model in Model.allCases {
    for one in Upgrade.allCases { #expect(model.holds([one]) == (one.kind != model.barred), "\(model) \(one)") }
    // One more than there is room for, of the kinds without places of their own.
    let plain = Upgrade.allCases.filter { $0.kind != model.barred && model.extra($0.kind) == 0 }
    #expect(model.holds(plain.prefix(model.slots)) && !model.holds(plain.prefix(model.slots + 1)), "\(model)")
  }
  let full = Array(speed.prefix(4)) + safety.prefix(2)
  #expect(Model.commuter.holds(full) && !Model.commuter.holds(full + [.jets]) && !Model.commuter.holds(full + [.magnet]))
  #expect(Model.buggy.holds(full + [.jets]) && !Model.buggy.holds(full + [.jets, .wings]))
  // Mine cart: one for air. Monster: one for nuts. Paper plane: one for speed. Bus: two for safety.
  #expect(Model.cart.holds(safety + [.magnet, .jets]) && !Model.cart.holds(safety + [.magnet, .jets, .wings]))
  #expect(Model.monster.holds(speed + [.jets, .wings, .magnet]) && !Model.monster.holds(speed + [.jets, .wings, .magnet, .satnav]))
  #expect(Model.paper.holds(speed + safety.prefix(3)) && !Model.paper.holds(speed + safety.prefix(4)))
  #expect(Model.bus.holds(speed + [.jets, .wings] + safety.prefix(2)) && !Model.bus.holds(speed + [.jets, .wings] + safety.prefix(3)))
}

@Test func upgradesStayWhenTheCarIsRebuilt() {
  let had: [Upgrade: Int] = [.chains: 2, .wings: 1, .turbo: 3]
  for (other, lost) in [(Model.monster, Upgrade.chains), (.cart, .turbo), (.paper, .wings), (.buggy, nil), (.bus, nil)] {
    // Only Monster can be bought yet, so the others are what the rule says.
    #expect(workshop(.monster, had).lost(in: other) == [lost].compactMap(\.self), "\(other)")
  }
  var run = workshop(.monster, had)
  run.choose(.rebuild(.monster))
  #expect(run.model == .monster && run.nuts == 100 - Model.monster.price && run.otherModel == nil && run.upgrades == [.wings: 1, .turbo: 3])
  // What there is no place for is not for sale.
  for _ in 0..<20 {
    #expect(run.offers.allSatisfy { $0.kind != .safety })
    run.choose(.newOffers)
  }
  #expect(!run.hasRoom(for: .chains))
}

/// The lowest level comes off when there are too many of a kind.
@Test func theLowestLevelComesOff() {
  let run = workshop(.monster, on: .buggy, [.turbo: 2, .nitro: 2, .tuneUp: 1, .jets: 2, .wings: 2, .airBrake: 2, .noLimit: 2])
  #expect(run.owned.count == 7 && run.lost(in: .commuter) == [.tuneUp] && run.lost(in: .buggy).isEmpty)
}

/// A car is for sale after a track in the place it is from, and not before that place is there.
@Test func aCarIsForSaleWhereItIsFrom() {
  var (there, count) = (0, 0)
  for seed in 1...200 as ClosedRange<UInt64> {
    var run = Run(seed: seed)
    while run.stage == .ready {
      run.choose(.go)
      var game = Game(track: road)
      while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
      run.end(game)
      guard run.stage == .workshop else { break }
      #expect(run.otherModel == nil || run.otherModel == .monster && run.plan.biome == .canyon)
      if run.plan.biome == .canyon { (there, count) = (there + (run.otherModel == nil ? 0 : 1), count + 1) }
      run.choose(.tracks)
      run.choose(.track(0))
    }
  }
  #expect(abs(Double(there) / Double(count) - Run.modelShare) < 0.08, "\(there) of \(count)")
}

@Test func eachCarHasItsRule() {
  func game(_ model: Model, _ upgrades: [Upgrade: Int] = [:]) -> Game { Game(track: road, upgrades: upgrades, model: model) }
  #expect(Model.allCases.filter { game($0).airJumps == 1 } == [.buggy])
  #expect(game(.commuter).turning > game(.cart).turning && game(.bus).turning < game(.cart).turning)
  #expect(game(.monster).jumpHeight < game(.commuter).jumpHeight)
  #expect(Model.allCases.filter { game($0).canGlide } == [.paper])
  #expect(!Game(track: Track(seed: 3, weather: .rain), model: .paper).canGlide)
  #expect(Game(track: Track(seed: 3, weather: .rain), upgrades: [.wings: 1]).canGlide)
  let windy = Track(seed: 3, weather: .windy)
  #expect(abs(Game(track: windy, model: .paper).strongestWind) > abs(Game(track: windy).strongestWind))
  #expect(Game(track: Track(seed: 3, weather: .clear), model: .paper).strongestWind == 0)
  /// Comes down so far past the side of the next platform.
  func lands(_ model: Model, past: Double) -> Bool {
    let boxes = [Box(centre: [0, -0.5, 30], size: [8, 1, 60]), Box(centre: [4 + past, -0.5, 130], size: [8, 1, 126])]
    var game = Game(track: Track(platforms: boxes, length: 180), model: model)
    while game.car.z < 58 { game.advance(by: 1.0 / 120, input: Input()) }
    while !game.isOnPlatform || game.car.z < 62, game.tally.falls == 0 { game.advance(by: 1.0 / 120, input: Input(jump: game.car.z < 60)) }
    return game.tally.falls == 0
  }
  #expect(lands(.commuter, past: 0.2) && !lands(.commuter, past: 0.5) && lands(.monster, past: 0.5) && !lands(.monster, past: 0.8))
}

/// The front of a platform used to take the speed of all but a bus. It no longer does.
@Test func aBusRollsOverAStep() {
  func speed(_ model: Model) -> Double {
    var track = Track(platforms: [Box(centre: [0, -0.5, 60], size: [8, 1, 140]), Box(centre: [0, 0, 330], size: [8, 1, 400])], length: 500)
    track.winds = [0, 0]
    var game = Game(track: track, model: model)
    game.tally.times = 2
    while game.car.z < 133 { game.advance(by: 1.0 / 120, input: Input()) }
    #expect(game.tally.falls == 0 && game.isOnPlatform, "\(model)")
    return game.speed
  }
  #expect(speed(.commuter) > 24 && speed(.bus) > 24)
  func revs(_ model: Model) -> Double {
    var track = Track(platforms: [Box(centre: [0, -0.5, 60], size: [8, 1, 140]), Box(centre: [0, -0.5, 332.5], size: [8, 1, 400])], length: 500)
    track.winds = [0, 0]
    var game = Game(track: track, model: model)
    game.tally.times = 2
    while game.car.z < 136 { game.advance(by: 1.0 / 120, input: Input()) }
    return game.tally.times
  }
  #expect(revs(.commuter) == 2 && revs(.bus) == 2)
}

/// Downhill gives a cart and a paper plane more than the others.
@Test func theLandMovesSomeCarsMore() throws {
  let (track, slope) = try #require((1...400 as ClosedRange<UInt64>).lazy.compactMap { seed -> (Track, Slope)? in
    // The first stretch is level, so it is after a way.
    let track = Track(seed: seed).taking(.left)
    return track.slopes.first { $0.steepness > 0 }.map { (track, $0) }
  }.first)
  func gain(_ model: Model) -> Double {
    var game = Game(track: track, model: model)
    let level = game.topSpeed
    game.put(at: [0, 0, slope.range.upperBound])
    return game.topSpeed - level
  }
  let plain = gain(.commuter)
  #expect(plain > 0 && abs(gain(.cart) - plain * 1.75) < 1e-9 && abs(gain(.paper) - plain * 1.5) < 1e-9)
}
