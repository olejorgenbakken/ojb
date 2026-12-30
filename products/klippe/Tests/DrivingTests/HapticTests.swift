import Testing

@testable import Driving

/// All that is felt, and when.
private func play(_ palm: inout Palm, seconds: Double, step: Double = 1.0 / 60) -> [(at: Double, knock: Knock)] {
  var (all, clock): ([(at: Double, knock: Knock)], Double) = ([], 0)
  while clock < seconds {
    clock += step
    all += palm.knocks(after: step).map { (clock, $0) }
  }
  return all
}

private let every: [Haptic] = [
  .fell, .caught, .timesUp, .closeCall, .thumb, .strip(1), .strip(3), .fastened, .bought, .welded, .tooFew, .legendary, .trackChosen, .signPutUp, .nutDown,
  .newPlate, .switchedOn,
]

@Test func eachIsFeltAsItIsWritten() {
  for haptic in every {
    for step in [1.0 / 120, 1.0 / 60, 1.0 / 30] {
      var palm = Palm()
      palm.feel(haptic)
      let (all, knocks) = (play(&palm, seconds: 1, step: step), haptic.knocks())
      #expect(all.map(\.knock) == knocks, "\(haptic) at \(step)")
      for (one, knock) in zip(all, knocks) { #expect(one.at >= knock.after - 1e-5 && one.at < knock.after + step + 1e-5) }
      #expect(palm.next == nil)
    }
    #expect(haptic.knocks(isStill: true).allSatisfy { $0.after < 0.2 })
    // The strongest of all is a fall that took something.
    #expect(haptic == .fell || haptic == .legendary || haptic.knocks().allSatisfy { $0.force < Haptic.fell.knocks()[0].force })
  }
}

@Test func onlyTheStrongestOfTwoIsFelt() {
  var palm = Palm()
  palm.feel(.closeCall)
  palm.feel(.thumb)
  #expect(play(&palm, seconds: 1).map(\.knock) == Haptic.closeCall.knocks())
  // The other way around too, and all of it goes.
  palm.feel(.tooFew)
  palm.feel(.trackChosen)
  #expect(play(&palm, seconds: 1).map(\.knock) == Haptic.trackChosen.knocks())
  // Not right after a stronger one that was felt.
  palm.feel(.trackChosen)
  _ = palm.knocks(after: 0.01)
  palm.feel(.thumb)
  #expect(play(&palm, seconds: 1).isEmpty)
  palm.feel(.thumb)
  #expect(play(&palm, seconds: 1).count == 1)
}

@Test func afterAFallNothingElseIsFelt() {
  var palm = Palm()
  palm.feel(.timesUp)
  palm.feel(.fell)
  palm.feel(.closeCall)
  _ = palm.knocks(after: 0.2)
  palm.feel(.thumb)
  #expect(play(&palm, seconds: 0.19).isEmpty)
  _ = palm.knocks(after: 0.02)
  palm.feel(.thumb)
  #expect(play(&palm, seconds: 1).count == 1)
}

/// Two platforms with a gap, and what is felt on the way.
private func drive(jumpAt edge: Double?, levels: [Change: Int] = [:], parts: Int = 4, step: Double = 1.0 / 60) -> (all: [Knock], game: Game) {
  let road = [Box(centre: [0, -0.5, 60], size: [8, 1, 140]), Box(centre: [0, -0.5, 243], size: [8, 1, 200])]
  var game = Game(track: Track(platforms: road, length: 260), changes: Set(levels.keys), levels: levels, parts: parts)
  var (palm, all): (Palm, [Knock]) = (Palm(), [])
  for _ in 0..<Int(20 / step) where game.status == .driving {
    game.advance(by: step, input: Input(jump: edge.map { game.car.z > $0 } ?? false))
    palm.drive(game)
    all += palm.knocks(after: step)
  }
  return (all, game)
}

@Test func aFallIsFeltOnceAndASavedOneSoftly() {
  for step in [1.0 / 120, 1.0 / 30] {
    let lost = drive(jumpAt: nil, parts: 1, step: step)
    #expect(lost.game.status == .over && lost.all == [Haptic.fell.knocks()[0]])
    // Rumble takes the place of all but the fall.
    let felt = drive(jumpAt: nil, levels: [.rumble: 1], parts: 1, step: step).all
    #expect(felt.count == 4 && felt.last == Haptic.fell.knocks()[0] && felt.dropLast().allSatisfy { $0.weight == .rigid })
  }
}

@Test func onlyALandingAtTheEdgeIsFelt() {
  // There are 13 metres from the end of the first to the start of the next, so where the jump begins says where it lands.
  let landings = stride(from: 118.0, to: 131, by: 0.5).map { drive(jumpAt: $0) }.filter { $0.game.tally.falls == 0 }
  #expect(!landings.isEmpty)
  for (all, game) in landings {
    #expect(all == (game.landedAfter < Palm.closeCall ? Haptic.closeCall.knocks() : []), "\(game.landedAfter)")
    #expect(game.landings == 1 && game.leftBefore < 13)
  }
}

@Test func theThumbsAreFeltWhenTheyAreFound() {
  let game = Game(track: Track(seed: 1))
  var palm = Palm()
  palm.wait(thumbs: 0)
  #expect(play(&palm, seconds: 0.3).isEmpty)
  palm.wait(thumbs: 1)
  palm.wait(thumbs: 1)
  #expect(play(&palm, seconds: 0.3).count == 1)
  // The last one it waits for lets it go.
  palm.drive(game)
  #expect(play(&palm, seconds: 0.3).count == 1)
  palm.drive(game)
  #expect(play(&palm, seconds: 0.3).isEmpty)
}
