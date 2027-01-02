import Foundation
import Testing

@testable import Driving

/// Three times before each edge, closer and closer, and nothing after it or where the road ends.
@Test func theEdgeIsFeltBeforeItComes() {
  let road = [Box(centre: [0, -0.5, 30], size: [8, 1, 70]), Box(centre: [0, -0.5, 170], size: [8, 1, 180])]
  var game = Game(track: Track(platforms: road, length: 240))
  #expect(game.strips(on: road[0]).isEmpty)
  game.warnsAtEdge = true
  #expect(game.strips(on: road[0]).count == 3 && game.strips(on: road[1]).isEmpty)
  var (felt, clock): ([Double], Double) = ([], 0)
  while game.isOnPlatform {
    let before = game.rumble
    game.advance(by: 1.0 / 120, input: Input())
    clock += 1.0 / 120
    if game.rumble > before { felt.append(clock) }
  }
  #expect(felt.count == 3 && game.rumble == 0)
  #expect(abs(clock - felt[0] - 0.45) < 0.03 && felt[1] - felt[0] > felt[2] - felt[1])
  while !game.isStopped, game.tally.falls == 0, game.car.z < 200 {
    game.advance(by: 1.0 / 120, input: Input())
    if game.isOnPlatform, game.car.z > 80 { #expect(game.rumble == 0) }
  }
}
