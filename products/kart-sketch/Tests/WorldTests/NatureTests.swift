import Driving
import Foundation
import Shapes
import Sky
import Testing

@testable import World

@Test(arguments: 1...12 as ClosedRange<UInt64>)
func natureIsNeverInTheWay(seed: UInt64) {
  let track = Track(seed: seed)
  let path = Path(track)
  let view = OpenView(track: track, path: path)
  let places = NaturePlaces(track: track, path: path)
  #expect(places.things.count > 100)
  for thing in places.things where thing.kind != .fence && thing.kind != .chevron {
    #expect(view.isFree(thing.foot, radius: 0.6, height: 3))
  }
  // A fence is low and close, but still outside of every floor.
  for thing in places.things {
    for floor in track.floors {
      for z in stride(from: floor.start, through: floor.end, by: 1) {
        let away = thing.foot - path.place([floor.centre.x, floor.top, z])
        #expect(SIMD2(away.x, away.z).squared.squareRoot() > Float(floor.size.x / 2) + 1)
      }
    }
  }
}

@Test func aForkHasASignOnEachSide() throws {
  let track = Track(seed: 3)
  let path = Path(track)
  let fork = try #require(track.fork)
  let floor = track.floors[fork.leftFloor - 1]
  let signs = NaturePlaces(track: track, path: path).things.filter {
    $0.kind == .chevron && $0.z > floor.start && $0.z < floor.end
  }
  // One points to the left and one to the right.
  #expect(signs.map(\.scale.x).sorted() == [-1, 1])
}

@Test func eachTrackHasItsOwnNature() {
  func feet(_ seed: UInt64) -> [SIMD3<Float>] {
    let track = Track(seed: seed)
    return NaturePlaces(track: track, path: Path(track)).things.map(\.foot)
  }
  #expect(feet(1) == feet(1))
  #expect(feet(1) != feet(2))
}

@Test(arguments: 1...8 as ClosedRange<UInt64>)
func socksPointWithTheWindAndOut(seed: UInt64) throws {
  let track = Track(seed: seed)
  let path = Path(track)
  let game = Game(track: track)
  var nature = Nature(track: track, path: path)
  let moment = Moment(game: game, path: path, clock: 0, step: 0, camera: Camera(), dark: 0)
  let batches = nature.batches(at: moment)
  // The first floor is straight ahead at the start, so x is to the right.
  let pole = try #require(batches[Nature.Shape.pole.rawValue].instances.first).transform.w
  let toe = try #require(batches[Nature.Shape.toe.rawValue].instances.first).transform.w
  let wind = Float(track.winds[0])
  #expect((toe.x - pole.x) * wind > 0)
  #expect(abs(toe.x) > abs(pole.x))
  #expect(abs(pole.x) > Float(track.floors[0].size.x / 2))
}

@Test func aStrongerWindLiftsMore() {
  for ring in 0..<5 {
    #expect(Nature.droop(0.2, ring: ring) > Nature.droop(0.7, ring: ring))
  }
  #expect(Nature.droop(1, ring: 4) == 0)
}

@Test(arguments: 1...6 as ClosedRange<UInt64>)
func natureIsLightEnough(seed: UInt64) {
  let track = Track(seed: seed)
  let path = Path(track)
  var game = Game(track: track)
  var pilot = Pilot(track, takingLeft: true)
  var nature = Nature(track: track, path: path)
  var camera = Camera()
  var (most, mostInstances) = (0, 0)
  while game.status == .driving {
    for _ in 0..<10 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    camera.follow(game, on: path, step: 1.0 / 6, shape: 0.48)
    let batches = nature.batches(
      at: Moment(game: game, path: path, clock: 0, step: 1.0 / 6, camera: camera, dark: 0))
    most = max(most, batches.reduce(0) { $0 + $1.instances.count * nature.meshes[$1.mesh].triangles })
    mostInstances = max(mostInstances, batches.reduce(0) { $0 + $1.instances.count })
  }
  #expect(most <= 80_000)
  #expect(mostInstances <= 1500)
}

extension SIMD2 where Scalar == Float {
  fileprivate var squared: Float { (self * self).sum() }
}
