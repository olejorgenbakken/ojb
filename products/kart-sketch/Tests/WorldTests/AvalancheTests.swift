import Driving
import Shapes
import Testing

@testable import World

/// Nobody drives, so the avalanche comes all the way, tears off parts and begins again.
@Test(arguments: [1, 2, 3] as [UInt64])
func theAvalancheNeverHidesTheSled(seed: UInt64) {
  var scene = Scene(seed: seed)
  var avalanche = Avalanche(track: scene.game.track, path: scene.path)
  var nearest = Double.infinity
  while scene.game.status == .driving {
    let moment = scene.advance(Input(), by: 1.0 / 30)
    let batches = avalanche.batches(at: moment)
    // Just after a fall the camera is still on its way up.
    guard moment.game.isOnFloor, moment.camera.eye.y > Float(moment.game.sled.y) + 3 else { continue }
    nearest = min(nearest, moment.game.sled.z - moment.game.avalanche)
    let sled = moment.path.place(moment.game.sled + [0, 0.7, 0])
    let sight = sled - moment.camera.eye
    let way = sight.normalized
    for batch in batches {
      for instance in batch.instances {
        let from = instance.transform.w.xyz - moment.camera.eye
        let along = from.dot(way)
        guard along > 0, along < sight.length else { continue }
        let aside = (from - way * along).length
        #expect(aside > instance.transform.x.xyz.length / 2, "mesh \(batch.mesh) at \(moment.clock) s")
      }
    }
  }
  #expect(nearest < 9)
}
