import Testing

@testable import Driving

private let car: [Change: Int] = [.turbo: 1, .springs: 2, .steering: 3, .tripod: 1]

private func raises(_ seeds: ClosedRange<UInt64>) -> [(track: Track, side: Side)] {
  seeds.compactMap { seed in
    let track = Track(seed: seed)
    let choice = track.nextChoice!
    return choice.left.raise != nil ? (track, .left) : choice.right.raise != nil ? (track, .right) : nil
  }
}

private func taking(_ side: Side, of track: Track, with levels: [Change: Int]) -> Game {
  var game = Game(track: track, changes: Set(levels.keys), levels: levels)
  game.place(on: track.nextChoice!.platform(side))
  while game.track.ways.isEmpty { game.advance(by: 1.0 / 60, input: Input()) }
  return game
}

@Test func someWaysRaiseWhatTheCarHasByOne() {
  let all = raises(1...200)
  #expect((30...75).contains(all.count), "\(all.count)")
  var seen: Set<Change> = []
  for (track, side) in all {
    let shown = Game(track: track, changes: Set(car.keys), levels: car).given(by: track.nextChoice![side]).change!
    let game = taking(side, of: track, with: car)
    #expect(game.raised == shown && game.levels == car.merging([shown: car[shown]! + 1]) { $1 })
    #expect(game.changes == Set(car.keys))
    seen.insert(shown)
  }
  // Not a loss, and not what is at its highest.
  #expect(seen == [.turbo, .springs])
}

/// A car without modifiers, or with all of them at the highest level.
@Test func aCarWithNothingToRaiseGetsAConsumable() {
  for (track, side) in raises(1...60) {
    for levels in [[:], [Change.turbo: 3], [.piston: 4]] as [[Change: Int]] {
      let game = taking(side, of: track, with: levels)
      #expect(game.raised == nil && game.changes.contains { $0.kind == .consumable })
      #expect(levels.allSatisfy { game.levels[$0.key] == $0.value })
    }
  }
}

/// A modifier is only bought.
@Test func noWayGivesANewModifier() {
  for seed in 1...300 as ClosedRange<UInt64> {
    var track = Track(seed: seed)
    while let choice = track.nextChoice {
      #expect([choice.left, choice.right].allSatisfy { $0.change?.kind != .modifier })
      #expect(choice.left.raise == nil || choice.right.raise == nil)
      track = track.taking(seed.isMultiple(of: 2) ? .left : .right)
    }
  }
}

@Test func anEscapeRaisesOneToTheHighestLevel() {
  let escapes = (1...300 as ClosedRange<UInt64>).map { Track(seed: $0) }.filter { $0.nextChoice!.isEscape }
  #expect(escapes.count > 5)
  for track in escapes {
    let game = taking(.middle, of: track, with: car)
    let raised = game.raised!
    #expect([.turbo, .springs].contains(raised) && game.levels == car.merging([raised: 3]) { $1 })
    #expect(taking(.middle, of: track, with: [:]).changes.isEmpty)
  }
}

/// The platforms are as long as the car needed at the start, and it still gets to the finish.
@Test(arguments: [Side.left, .right, .middle])
func aRaisedCarStillFinishes(_ side: Side) {
  let levels: [Change: Int] = [.turbo: 1, .springs: 1, .piston: 2, .hoarder: 2]
  var (count, falls) = (0, 0)
  for seed in 1...200 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    let choice = track.nextChoice!
    guard side == .middle ? choice.isEscape : choice[side].raise != nil else { continue }
    func start(room: Double, reach: Track.Reach = Track.Reach()) -> Game {
      Game(track: Track(seed: seed, room: room, reach: reach), changes: Set(levels.keys), levels: levels, nuts: 30)
    }
    let first = start(room: 0)
    var game = start(room: first.extraReach, reach: Phrase.isOn ? first.reach : Track.Reach())
    var pilot = Pilot(taking: side)
    game.place(on: game.track.nextChoice!.platform(side))
    while game.status == .driving { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    count += 1
    if game.tally.falls > 0 { falls += 1 }
    #expect(game.status == .finished, "seed \(seed)")
  }
  #expect(count > 5 && falls <= count / 20, "\(falls) of \(count)")
}
