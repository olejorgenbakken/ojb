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
  #expect(late.tally.times == 1 && late.tally.nuts == 1 && late.tally.falls == 0)
  #expect(early.tally.times == 0.5 && early.tally.nuts == 1 && early.tally.falls == 0)
}

@Test func aFallTakesTheMultiplierAndNotTheNuts() {
  let game = road(jumpingAt: 0, falls: true)
  #expect(game.tally.falls == 1 && game.tally.times == 0.5 && game.taken.contains(0))
}

@Test func nutsAreMultipliedAtTheFinish() {
  var run = Run(seed: 2)
  run.choose(.go)
  var track = Track(platforms: [Box(centre: [0, -0.5, 300], size: [8, 1, 600])], length: 400)
  track.pickups = [100, 120, 140].map { Pickup(kind: .nut, place: [0, 1.6, $0]) } + [160, 180].map { Pickup(kind: .times, place: [0, 0, $0]) }
  var game = Game(track: track)
  while !game.isStopped { game.advance(by: 1.0 / 60, input: Input()) }
  run.end(game)
  #expect(run.pay.first { $0.reason == .nuts }?.nuts == 3 && run.pay.first { $0.reason == .times }?.nuts == 2)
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

@Test func theMultiplierGoesFromAHalfToFive() {
  #expect([0, 1, 2, 9, 12].map { road($0).tally.times } == [0.5, 1, 1.5, 5, 5])
  #expect([0, 1, 2, 5].map { road($0, [.toll: 4]).tally.times } == [0.5, 1.5, 2.5, 5])
  let run = Run(seed: 2)
  // Half a nut is a whole one.
  #expect(run.multiplied(in: road(0)) == 1 && run.multiplied(in: road(2)) == 2)
}

@Test func tollPutsMoreOfThemOnTheWay() {
  let counts = (0...4).map { level in
    tracks.reduce(0) { sum, track in
      let game = Game(track: track, changes: level == 0 ? [] : [.toll], levels: [.toll: level])
      return sum + track.pickups.indices.count { track.pickups[$0].kind == .times && game.isThere($0) }
    }
  }
  #expect(counts[0] < counts[1] && counts[1] < counts[2] && counts[2] < counts[3] && counts[3] == counts[4], "\(counts)")
  #expect(counts[3] > 2 * counts[0] && counts[3] < 5 * counts[0], "\(counts)")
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
