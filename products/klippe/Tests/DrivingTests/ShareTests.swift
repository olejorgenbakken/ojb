import Foundation
import Testing

@testable import Driving

/// The same drive with one more upgrade that does not change it gives what its share says, also after falls.
@Test(arguments: [Change.radar, .streak, .hoarder, .brink]) func theShareIsWhatItGave(change: Change) {
  var gave = 0
  for seed in UInt64(1)...8 {
    let track = Track(seed: seed)
    func drive(_ changes: Set<Change>) -> Game {
      var game = Game(track: track, changes: changes.union([.piston, .turbo, .echo]), levels: [.piston: 3, .turbo: 3, .echo: 2].merging(changes.map { ($0, 2) }) { $1 }, nuts: 25)
      var pilot = Pilot(takingLeft: true)
      while game.status == .driving { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
      return game
    }
    let (without, with) = (drive([]), drive([change]))
    guard with.status == .finished, with.tally.mostTimes < 5 else { continue }
    var share: Game.Share.Gift?
    for one in with.shares where one.change == change { share = one.gift }
    switch share {
    case .nuts(let nuts): #expect(with.tally.nuts - without.tally.nuts == nuts)
    case .times(let times): #expect(abs(with.tally.times - without.tally.times - times) < 0.01)
    case nil: #expect(with.tally.nuts == without.tally.nuts && abs(with.tally.times - without.tally.times) < 0.01)
    }
    gave += share == nil ? 0 : 1
    #expect(without.shares.isEmpty)
  }
  // No part is lost by one who drives this well.
  #expect(gave > 0 || change == .brink)
}
