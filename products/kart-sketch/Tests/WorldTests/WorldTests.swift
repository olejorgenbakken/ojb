import Driving
import Shapes
import Sky
import Testing

@testable import World

/// Drives a whole track and looks at every tenth frame.
@Test(arguments: [1, 2, 3] as [UInt64])
func everyFrameCanBeDrawn(seed: UInt64) {
  let track = Track(seed: seed)
  var game = Game(track: track)
  var pilot = Pilot(track, takingLeft: seed % 2 == 0)
  var world = World(track: track)
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = 20
  for mesh in world.meshes {
    #expect(mesh.indices.count % 3 == 0)
    #expect(mesh.indices.allSatisfy { $0 < mesh.vertices.count })
    #expect(mesh.vertices.allSatisfy { $0.position.sum().isFinite && abs($0.normal.length - 1) < 0.01 })
  }
  while game.status == .driving {
    for _ in 0..<10 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    let frame = world.frame(game, step: 1.0 / 6, sun: sun, shape: 0.48)
    var instances = 0
    var triangles = 0
    for batch in frame.batches {
      instances += batch.instances.count
      triangles += batch.instances.count * world.meshes[batch.mesh].triangles
      #expect(batch.instances.allSatisfy { ($0.transform.w + $0.look).sum().isFinite })
    }
    // What a phone can draw 60 times a second with room to spare.
    #expect(instances <= 4000)
    #expect(triangles <= 400_000)
  }
}

/// Also when the sled is held against the side of a bend, where the view turns away from it.
@Test(arguments: [-1, 0, 1] as [Double])
func theSledStaysInThePicture(steer: Double) {
  for seed in 1...8 as ClosedRange<UInt64> {
    var scene = Scene(seed: seed)
    let track = scene.game.track
    var pilot = Pilot(track, takingLeft: true)
    while scene.game.status == .driving {
      var input = pilot.input(for: scene.game)
      let sled = scene.game.sled
      // Only so far that there is time to get back before the jump.
      let isInBend = track.bends.contains { $0.start < sled.z && sled.z < $0.end }
      if steer != 0, isInBend { input.steer = steer }
      let moment = scene.advance(input)
      // A fall may leave the picture for a moment.
      guard moment.game.isOnFloor, moment.game.speed > 5 else { continue }
      let seen = moment.camera.matrix * SIMD4(moment.path.place(moment.game.sled), 1)
      #expect(abs(seen.x / seen.w) < 0.8 && abs(seen.y / seen.w) < 0.98, "seed \(seed), z \(sled.z)")
    }
  }
}
