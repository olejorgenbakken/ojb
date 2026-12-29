import Driving
import Shapes
import Testing

@testable import World

private let lump = 0
private let shadow = 1

@Test func theShadowIsStraightBelowTheSled() throws {
  var scene = Scene(seed: 3)
  var spray = Spray(track: scene.game.track, path: scene.path)
  var widest: Float = 0
  var narrowest = Float.infinity
  for index in 0..<120 {
    let moment = scene.advance(Input(jump: index == 60))
    let instances = spray.batches(at: moment)[shadow].instances
    let round = try #require(instances.last)
    let sled = moment.path.place(moment.game.sled)
    let place = round.transform.w.xyz
    #expect(abs(place.x - sled.x) < 0.01)
    #expect(place.y > 0 && place.y < 0.1)
    // The very start of the track cuts it.
    guard moment.game.sled.z > 2 else { continue }
    #expect(abs(place.z - sled.z) < 0.01)
    widest = max(widest, round.transform.x.xyz.length)
    narrowest = min(narrowest, round.transform.x.xyz.length)
  }
  #expect(abs(narrowest / widest - 0.6) < 0.05)
}

@Test func landingThrowsUpSnow() {
  var scene = Scene(seed: 3)
  var spray = Spray(track: scene.game.track, path: scene.path)
  var before = 0
  var wasUp = false
  for index in 0..<120 {
    let moment = scene.advance(Input(jump: index == 60))
    let count = spray.batches(at: moment)[lump].instances.count
    if wasUp, moment.game.isOnFloor {
      #expect(count >= before + 12)
      return
    }
    wasUp = !moment.game.isOnFloor
    before = count
  }
  Issue.record("It never landed")
}
