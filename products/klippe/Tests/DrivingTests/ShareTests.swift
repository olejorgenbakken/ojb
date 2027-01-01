import Foundation
import Testing

@testable import Driving

/// The same drive with one more upgrade that does not change it gives what its share says, also after falls.
@Test func theShareIsWhatItGave() {
  var gave = 0
  for seed in UInt64(1)...16 {
    let track = Track(seed: seed)
    func drive(_ upgrades: [Upgrade: Int]) -> Game {
      var game = Game(track: track, upgrades: upgrades, nuts: 25)
      var pilot = Pilot(takingLeft: true)
      pilot.isGreedy = true
      while game.status == .driving { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
      return game
    }
    let (without, with) = (drive([:]), drive([.taximeter: 2]))
    guard with.status == .finished else { continue }
    #expect(without.shares.isEmpty)
    let share = with.shares.first { $0.upgrade == .taximeter }?.gift
    #expect(share == .nuts(with.tally.nuts - without.tally.nuts), "\(seed)")
    gave += 1
  }
  #expect(gave > 8)
}
