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
    let all = [false, true].map { Track(seed: seed, difficulty: 0.5, hasOldCar: $0).taking(.left) }
    #expect(all.allSatisfy { $0.platforms == all[0].platforms && $0.spot == all[0].spot })
    // Not on the first track, where nothing is lost yet.
    #expect(Track(seed: seed, hasOldCar: true).taking(.left).spot == nil)
  }
}

@Test func anOldCarHasAPartForOneThatLacksIt() {
  var found = 0
  for seed in 1...40 as ClosedRange<UInt64> {
    let track = Track(seed: seed, difficulty: 0.3, hasOldCar: true)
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

/// Further on along the same track, on the side of the road, and one for each fall.
@Test func whatAFallTookLiesFurtherOn() {
  func after(parts: Int, x: Double, falls: [Double] = [110], changes: Set<Change> = []) -> Game {
    let road = [(0.0, 86.0), (90, 160), (164, 230), (234, 420)].map { Box(centre: [0, -0.5, ($0 + $1) / 2], size: [8, 1, $1 - $0]) }
    var track = Track(platforms: road, length: 380)
    track.pickups = [100, 200, 300, 350].map { Pickup(kind: .part, place: [3, 0, $0]) }
    var game = Game(track: track, changes: changes, parts: parts)
    while !game.isStopped, game.status != .over {
      // Off the side.
      let isFalling = game.tally.falls < falls.count && game.car.z > falls[game.tally.falls]
      let next = game.track.platforms.first { $0.end > game.car.z }!
      game.advance(by: 1.0 / 60, input: Input(steer: isFalling ? 1 : max(-1, min(1, x - game.car.x)), jump: next.end - game.car.z < 2 && game.car.z < 230))
    }
    return game
  }
  let found = after(parts: 4, x: 3)
  #expect(found.tally.falls == 1 && found.tally.found == 1 && found.parts == 4, "\(found.tally.falls) \(found.parts)")
  #expect(after(parts: 4, x: 0, changes: [.magnet]).parts == 3)
  #expect(after(parts: 4, x: 3, falls: []).tally.found == 0)
  // The next fall puts out another, further on.
  let again = after(parts: 4, x: 3, falls: [110, 240])
  #expect(again.tally.falls == 2 && again.tally.found == 2 && again.parts == 4, "\(again.tally.falls) \(again.tally.found) \(again.parts)")
  // One that was lost before is not there.
  #expect(after(parts: 2, x: 3, falls: []).parts == 2)
}
