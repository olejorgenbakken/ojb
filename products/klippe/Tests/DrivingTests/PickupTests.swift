import Testing

@testable import Driving

private let tracks = (1...200 as ClosedRange<UInt64>).map { whole(Track(seed: $0)) }

/// With all its choices made.
private func whole(_ track: Track, _ side: Side = .left) -> Track {
  var track = track
  while track.nextChoice != nil { track = track.taking(side) }
  return track
}

@Test func pickupsStayWhereTheyAreWhenTheTrackGoesOn() {
  for seed in 1...60 as ClosedRange<UInt64> {
    var track = Track(seed: seed)
    while track.nextChoice != nil {
      let next = track.taking(.right)
      #expect(Array(next.pickups.prefix(track.pickups.count)) == track.pickups, "seed \(seed)")
      track = next
    }
  }
}

/// Few enough to be worth something, and no track is far from the others for its length.
@Test func thereAreNutsAndNowAndThenATimes() {
  func average(_ kind: Pickup.Kind) -> Double {
    Double(tracks.reduce(0) { $0 + $1.pickups.count { $0.kind == kind && $0.toll == 0 } }) / Double(tracks.count)
  }
  #expect((3...6).contains(average(.nut)) && (0.6...2).contains(average(.times)), "\(average(.nut)) \(average(.times))")
}

/// What has to be driven over lies on the road.
@Test func aTimesLiesOnAPlatform() {
  for track in tracks {
    for pickup in track.pickups where pickup.kind == .times {
      #expect(
        track.platforms.contains {
          $0.top == pickup.place.y && $0.start < pickup.place.z && $0.end > pickup.place.z
            && abs($0.centre.x - pickup.place.x) < $0.size.x / 2
        }, "seed \(track.seed)")
    }
  }
}

/// A straight road with a gap, a nut over it and a times at each of its ends.
private func road(jumpingAt edge: Double, falls: Bool = false) -> Game {
  var track = Track(
    platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 200]), Box(centre: [0, -0.5, 412], size: [8, 1, 400])], length: 500)
  track.pickups = [Pickup(kind: .times, place: [0, 0, 199.5]), Pickup(kind: .nut, place: [0, 1.6, 206])]
  var game = Game(track: track)
  while game.car.z < 230, game.tally.falls == 0 {
    game.advance(by: 1.0 / 120, input: Input(jump: !falls && game.car.z > edge))
  }
  return game
}

@Test func onlyALateJumpTakesTheTimesAtAnEdge() {
  let (late, early) = (road(jumpingAt: 199.6), road(jumpingAt: 195))
  #expect(late.tally.times == 1.5 && late.tally.nuts == 1 && late.tally.falls == 0)
  #expect(early.tally.times == 1 && early.tally.nuts == 1 && early.tally.falls == 0)
}

@Test func aFallTakesTheMultiplierAndNotTheNuts() {
  let game = road(jumpingAt: 0, falls: true)
  #expect(game.tally.falls == 1 && game.tally.times == 1 && game.taken.contains(0))
  #expect(game.tally.mostTimes == 1.5)
}

@Test func allThatATrackPaysIsMultiplied() {
  var run = Run(seed: 2)
  run.choose(.go)
  var track = Track(platforms: [Box(centre: [0, -0.5, 300], size: [8, 1, 600])], length: 400)
  track.pickups = [100, 120, 140].map { Pickup(kind: .nut, place: [0, 1.6, $0]) } + [160, 180].map { Pickup(kind: .times, place: [0, 0, $0]) }
  var game = Game(track: track)
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  run.end(game)
  // ×2, so what is added is as much as all the rest.
  let times = run.pay.first { $0.reason == .times }?.nuts
  #expect(run.pay.first { $0.reason == .nuts }?.nuts == 3 && times == run.pay.filter { $0.reason != .times }.reduce(0) { $0 + $1.nuts })
  #expect(run.nuts == run.pay.reduce(0) { $0 + $1.nuts })
}

/// Along a straight road, past so many that multiply and one nut.
private func road(_ count: Int, _ levels: [Change: Int] = [:]) -> Game {
  var track = Track(platforms: [Box(centre: [0, -0.5, 300], size: [8, 1, 600])], length: 400)
  track.pickups = [Pickup(kind: .nut, place: [0, 1.6, 100])] + (0..<count).map { Pickup(kind: .times, place: [0, 0, 120 + 10 * Double($0)]) }
  var game = Game(track: track, changes: Set(levels.keys), levels: levels)
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  return game
}

@Test func theMultiplierGoesFromOneToFive() {
  #expect([0, 1, 2, 8, 12].map { road($0).tally.times } == [1, 1.5, 2, 5, 5])
  #expect([0, 1, 2, 5].map { road($0, [.toll: 4]).tally.times } == [1, 2, 3, 5])
  // Half a nut is a whole one.
  #expect(Run.multiplied(5, by: 0.5) == 3 && Run.multiplied(5, by: 1) == 5 && Run.multiplied(9, by: 0.75) == 7)
}

/// What keeps the car safe takes from it, and all of it together never takes it below a half.
@Test func safetyTakesTheMultiplierDown() {
  #expect(road(0, [.steering: 1]).tally.times == 0.75 && road(0, [.homing: 3]).tally.times == 0.75)
  #expect(road(1, [.steering: 1, .homing: 1]).tally.times == 1)
  #expect(road(0, Dictionary(uniqueKeysWithValues: Change.allCases.map { ($0, 3) })).tally.times >= Feel.leastTimes)
}

@Test func tollPutsMoreOfThemOnTheWay() {
  let counts = (0...4).map { level in
    tracks.reduce(0) { sum, track in
      let game = Game(track: track, changes: level == 0 ? [] : [.toll], levels: [.toll: level])
      return sum + track.pickups.indices.count { track.pickups[$0].kind == .times && game.isThere($0) }
    }
  }
  #expect(counts[0] < counts[1] && counts[1] < counts[2] && counts[2] < counts[3] && counts[3] == counts[4], "\(counts)")
  #expect(2 * counts[3] > 3 * counts[0] && counts[3] < 5 * counts[0], "\(counts)")
}

private let escapes = (1...600 as ClosedRange<UInt64>).map { Track(seed: $0) }.filter { $0.nextChoice?.isEscape == true }

/// Jumps from the middle as late as it can.
private func going(into track: Track, _ levels: [Change: Int] = [:], before: Double) -> Game {
  let choice = track.nextChoice!
  var game = Game(track: track, changes: Set(levels.keys), levels: levels)
  game.place(on: choice.approach)
  let edge = track.platforms[choice.approach].end
  while game.tally.falls == 0, game.track.ways.isEmpty {
    let steer = max(-1, min(1, -game.car.x * 3 - game.slide * 0.3 - (game.isOnPlatform ? 0 : game.wind / 10)))
    game.advance(by: 1.0 / 120, input: Input(steer: steer, jump: game.car.z > edge - before))
  }
  return game
}

@Test func anEscapeNeedsALateJumpOrABetterCar() {
  #expect(escapes.count > 20)
  for track in escapes.prefix(20) {
    #expect(going(into: track, before: -0.8).track.ways == [.middle], "seed \(track.seed)")
    #expect(going(into: track, before: 4).track.ways.isEmpty, "seed \(track.seed)")
    #expect(going(into: track, [.springs: 3], before: 3).track.ways == [.middle], "seed \(track.seed)")
  }
}

@Test func anEscapeIsAShortcutThatEveryCarCanFinish() {
  for track in escapes {
    let there = track.taking(.middle)
    #expect(there.allChoices == track.allChoices - 1)
    var game = Game(track: track)
    var pilot = Pilot(taking: .middle)
    game.place(on: track.nextChoice!.middlePlatform!)
    while game.status == .driving, game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    #expect(game.status == .finished && game.tally.isEscaped, "seed \(track.seed), z \(game.car.z)")
  }
}

@Test func anEscapeGivesBetterOffers() {
  func better(_ isEscaped: Bool) -> Double {
    var count = 0
    var all = 0
    for seed in 1...300 as ClosedRange<UInt64> {
      var run = Run(seed: seed)
      run.choose(.go)
      var track = Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 60)
      if isEscaped { track = escapes[0] }
      var game = Game(track: track)
      var pilot = Pilot(taking: .middle)
      if isEscaped { game.place(on: track.nextChoice!.middlePlatform!) }
      while !game.isStopped { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
      run.end(game)
      all += run.offers.count
      count += run.offers.count { $0.rarity > .common }
    }
    return Double(count) / Double(all)
  }
  let (with, without) = (better(true), better(false))
  #expect(with > without + 0.2, "\(with) \(without)")
}

@Test func aMagnetTakesWhatIsFurtherAway() {
  func taken(_ level: Int, aside: Double) -> Int {
    var track = Track(platforms: [Box(centre: [0, -0.5, 300], size: [12, 1, 600])], length: 400)
    track.pickups = [Pickup(kind: .nut, place: [aside, 1.6, 100]), Pickup(kind: .times, place: [-aside, 0, 120])]
    var game = Game(track: track, changes: level == 0 ? [] : [.magnet], levels: [.magnet: level])
    var last = game.place(of: 0)
    while !game.isStopped {
      game.advance(by: 1.0 / 60, input: Input())
      // It comes to the car little by little, and is there when it is taken.
      if game.isThere(0) {
        #expect(abs(game.place(of: 0).x - last.x) < 1)
        last = game.place(of: 0)
      }
    }
    if level > 0, game.taken.contains(0) { #expect(abs(last.x) < 0.7) }
    return game.taken.count
  }
  #expect((0...3).map { taken($0, aside: 1) } == [2, 2, 2, 2])
  #expect((0...3).map { taken($0, aside: 2) } == [0, 2, 2, 2])
  #expect((0...3).map { taken($0, aside: 3.8) } == [0, 0, 0, 2])
}

/// Also when the car comes into reach right beside it, or jumps away from it.
@Test(arguments: 1...3) func aPickupNeverLeapsToTheCar(level: Int) {
  for seed in 1...20 as ClosedRange<UInt64> {
    var game = Game(track: Track(seed: seed), changes: [.magnet], levels: [.magnet: level])
    var pilot = Pilot(takingLeft: true)
    var last: [Int: SIMD3<Double>] = [:]
    while !game.isStopped {
      game.advance(by: 1.0 / 60, input: pilot.input(for: game))
      let now = Dictionary(uniqueKeysWithValues: game.track.pickups.indices.filter(game.isThere).map { ($0, game.place(of: $0)) })
      for (index, place) in now {
        guard let before = last[index] else { continue }
        #expect(max(abs(place.x - before.x), abs(place.y - before.y)) < 0.8, "seed \(seed)")
      }
      last = now
    }
  }
}

@Test func priorityKeepsSomeOfTheMultiplier() {
  func after(_ level: Int, taking count: Int) -> Double {
    var track = Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 200]), Box(centre: [0, -0.5, 700], size: [8, 1, 100])], length: 720)
    track.pickups = (0..<count).map { Pickup(kind: .times, place: [0, 0, 40 + 10 * Double($0)]) }
    var game = Game(track: track, changes: level == 0 ? [] : [.priority], levels: [.priority: level])
    while game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: Input()) }
    return game.tally.times
  }
  #expect((0...3).map { after($0, taking: 6) } == [1, 2, 2.5, 3])
  #expect((0...3).map { after($0, taking: 1) } == [1, 1.25, 1.25, 1.25])
}

@Test func aPartIsFoundByACarThatHasLostMoreThanOne() {
  func after(_ parts: Int, x: Double = 2.5, changes: Set<Change> = []) -> Game {
    var track = Track(platforms: [Box(centre: [0, -0.5, 100], size: [8, 1, 220])], length: 150)
    track.pickups = [60, 90].map { Pickup(kind: .part, place: [2.5, 0, $0]) }
    var game = Game(track: track, changes: changes, parts: parts)
    while !game.isStopped { game.advance(by: 1.0 / 60, input: Input(steer: max(-1, min(1, x - game.car.x)))) }
    return game
  }
  // One on a track at most.
  #expect((1...4).map { after($0).parts } == [2, 3, 3, 4])
  // It has to be driven to, also with a magnet.
  #expect(after(1, x: 0, changes: [.magnet]).parts == 1)
}
