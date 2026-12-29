import Driving
import Shapes
import Testing

@testable import World

private func moment(_ game: Game, _ path: Path, clock: Double, step: Double) -> Moment {
  Moment(game: game, path: path, clock: clock, step: step, camera: Camera(), dark: 0)
}

/// How many of each mesh are drawn, for a sled that has stood still for a moment.
private func drawn(_ game: Game) -> [Int] {
  let path = Path(game.track)
  var contraption = Contraption(track: game.track, path: path)
  return contraption.batches(at: moment(game, path, clock: 0, step: 0)).map(\.instances.count)
}

@Test(arguments: Change.allCases)
func everyChangeIsSeen(change: Change) {
  let track = Track(seed: 3)
  let without = drawn(Game(track: track))
  let with = drawn(Game(track: track, changes: [change]))
  #expect(change.isLoss ? with.reduce(0, +) < without.reduce(0, +) : with.reduce(0, +) > without.reduce(0, +))
}

/// Nobody steers, so the avalanche takes one part after the other.
@Test func everyLostPartIsSeen() {
  var game = Game(track: Track(seed: 3))
  var seen = [game.parts: drawn(game).reduce(0, +)]
  while game.status == .driving {
    game.advance(by: 1.0 / 60, input: Input())
    if seen[game.parts] == nil { seen[game.parts] = drawn(game).reduce(0, +) }
  }
  #expect(seen.count == 5)
  for parts in 0..<4 { #expect(seen[parts, default: 0] + 1 == seen[parts + 1]) }
}

/// The springs must not run away when a frame is late, as after the app has been away.
@Test(arguments: [1.0 / 120, 1.0 / 20, 2]) func theMovementHoldsAtAnyFrameRate(step: Double) {
  let track = Track(seed: 2, without: [.feather, .sail])
  let path = Path(track)
  var game = Game(track: track, changes: [.feather, .sail])
  var pilot = Pilot(track, takingLeft: true)
  var contraption = Contraption(track: track, path: path)
  var clock = 0.0
  while game.status == .driving, clock < 120 {
    let before = game.sled.z
    for _ in 0..<max(1, Int(step * 60)) {
      game.advance(by: min(step, 1.0 / 60), input: pilot.input(for: game))
    }
    clock += step
    let batches = contraption.batches(at: moment(game, path, clock: clock, step: step))
    let middle = path.place(game.sled)
    var triangles = 0
    for batch in batches {
      triangles += batch.instances.count * contraption.meshes[batch.mesh].triangles
      // Everything holds together, except for what is torn off.
      for instance in batch.instances where game.parts == 4 {
        #expect((instance.transform.w.xyz - middle).length < 5)
      }
    }
    #expect(triangles <= 30_000)
    if game.sled.z == before, game.speed == 0 { break }
  }
}
