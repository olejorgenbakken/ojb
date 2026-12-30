import Testing

@testable import Driving

private func through(_ track: Track, parts: Int, skill: Pilot.Skill? = .good) -> Game {
  var game = Game(track: track, parts: parts)
  var pilot = Pilot(taking: .left, skill: skill, seed: 1)
  while game.status == .driving, game.tally.falls == 0 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
  return game
}

@Test func theRoadIsTheSameWhateverThereIsToFind() {
  for seed in 1...40 as ClosedRange<UInt64> {
    let all = [nil, .part, .oldCar].map { Track(seed: seed, difficulty: 0.5, find: $0).taking(.left) }
    #expect(all.allSatisfy { $0.platforms == all[0].platforms && $0.spot == all[0].spot })
    // Not on the first track, where nothing is lost yet.
    #expect(Track(seed: seed, find: .part).taking(.left).spot == nil)
  }
}

@Test(arguments: [Pickup.Kind.part, .oldCar]) func aPartThatIsFoundIsBackOnTheCar(kind: Pickup.Kind) {
  var found = 0
  for seed in 1...40 as ClosedRange<UInt64> {
    let track = Track(seed: seed, difficulty: 0.3, find: kind)
    let game = through(track, parts: 2)
    #expect(game.parts == 2 + game.tally.found - min(1, game.tally.falls) && game.tally.found <= 1)
    found += game.tally.found
    // A whole car has no use for it.
    #expect(through(track, parts: Feel.parts).tally.found == 0)
    // It is beside the road, and not on it.
    #expect(through(track, parts: 2, skill: nil).tally.found == 0)
  }
  #expect(found > 20)
}
