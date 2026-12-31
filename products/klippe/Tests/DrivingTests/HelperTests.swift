import Foundation
import Testing

@testable import Driving

/// It reaches further at each level, and no car has a light of its own without it.
@Test func headlightsReachFurtherForEachLevel() {
  func game(_ level: Int) -> Game { Game(track: Track(seed: 3), upgrades: level == 0 ? [:] : [.headlights: level]) }
  let reach = (0...3).map { game($0).lampReach }
  #expect(reach[0] == 0 && reach[1] > 0 && reach == reach.sorted() && Set(reach).count == 4)

  // What is beside the road is seen by its glint from afar, not from anywhere, and not when the car is past it.
  func glint(_ ahead: Double, from needed: Int = 1, with level: Int) -> Double { game(level).glint(at: game(level).car.z + ahead, from: needed) }
  #expect(glint(60, with: 0) == 0 && glint(60, with: 1) == 1 && glint(-20, with: 3) == 0 && glint(300, with: 3) == 0)
  let far = (1...3).map { level in (0...300).last { glint(Double($0), with: level) > 0 }! }
  #expect(far == far.sorted() && Set(far).count == 3)
  // It comes and goes little by little.
  for ahead in -30...300 { #expect(abs(glint(Double(ahead), with: 3) - glint(Double(ahead + 1), with: 3)) < 0.11) }
  // A secret takes more.
  #expect(glint(60, from: 2, with: 1) == 0 && glint(60, from: 2, with: 2) == 1)
}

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
