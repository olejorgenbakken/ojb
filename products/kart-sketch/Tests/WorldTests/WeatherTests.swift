import Driving
import Foundation
import Shapes
import Testing

@testable import World

/// What the sled, the avalanche and the camera are at, without the rest of the world.
struct Scene {
  let path: Path
  var game: Game
  var camera = Camera()
  var clock = 0.0

  init(seed: UInt64) {
    let track = Track(seed: seed)
    path = Path(track)
    game = Game(track: track)
  }

  mutating func advance(_ input: Input, by step: Double = 1.0 / 60) -> Moment {
    game.advance(by: step, input: input)
    clock += step
    camera.follow(game, on: path, step: step, shape: 0.48)
    return Moment(game: game, path: path, clock: clock, step: step, camera: camera, dark: 1)
  }
}

@Test func theSameTrackHasTheSameWeather() {
  var kinds: Set<Float> = []
  for seed in 1...20 as ClosedRange<UInt64> {
    var one = Scene(seed: seed)
    var two = Scene(seed: seed)
    let weather = Weather.now(one.advance(Input()))
    #expect(weather == Weather.now(two.advance(Input(steer: 1))))
    kinds.insert(weather.haze)
  }
  #expect(kinds.count == 4)
}

@Test(arguments: [1, 2, 3, 4, 5] as [UInt64])
func theWeatherNeverChangesSuddenly(seed: UInt64) {
  var scene = Scene(seed: seed)
  var last = Weather.now(scene.advance(Input()))
  for _ in 0..<(40 * 60) {
    let now = Weather.now(scene.advance(Input()))
    #expect(abs(now.haze - last.haze) < 0.002)
    #expect(abs(now.snow - last.snow) < 0.002)
    last = now
  }
}

/// The snow, the weather and the avalanche have a share of what a phone can draw.
@Test(arguments: [1, 2, 3, 6] as [UInt64])
func movingSnowKeepsToItsShare(seed: UInt64) {
  var scene = Scene(seed: seed)
  var pilot = Pilot(scene.game.track, takingLeft: true)
  var parts: [any Part] = [
    Avalanche(track: scene.game.track, path: scene.path), Spray(track: scene.game.track, path: scene.path),
    Weather(track: scene.game.track, path: scene.path),
  ]
  var most = SIMD2(0, 0)
  while scene.game.status == .driving {
    var moment = scene.advance(pilot.input(for: scene.game))
    for _ in 1..<6 { moment = scene.advance(pilot.input(for: scene.game)) }
    moment.step = 0.1
    var sum = SIMD2(0, 0)
    for index in parts.indices {
      for batch in parts[index].batches(at: moment) {
        sum = sum &+ SIMD2(
          batch.instances.count, batch.instances.count * parts[index].meshes[batch.mesh].triangles)
      }
    }
    most = SIMD2(max(most.x, sum.x), max(most.y, sum.y))
  }
  print("seed \(seed): \(most.x) instances, \(most.y) triangles")
  #expect(most.x <= 2500)
  #expect(most.y <= 60_000)
}
