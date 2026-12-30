import Driving
import Foundation
import Shapes
import Sky
import Testing

@testable import World

private let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))

/// Driven until a number of parts are lost, and what the sock is then.
private func driven(losing count: Int, isStill: Bool = false) -> (sock: Sock, game: Game) {
  var game = Game(track: Track(seed: 3))
  var sock = Sock()
  sock.follow(game, step: 0, isStill: isStill)
  while game.parts > 4 - count {
    game.advance(by: 1.0 / 60, input: Input())
    sock.follow(game, step: 1.0 / 60, isStill: isStill)
  }
  return (sock, game)
}

private func camera(_ shape: Float = 0.46) -> Camera {
  var world = World(track: Track(seed: 3))
  return world.frame(Game(track: Track(seed: 3)), step: 0, sun: sun, shape: shape).camera
}

/// From the left and the top of the screen, as shares of it.
private struct Seen {
  var low = SIMD2<Float>(repeating: .infinity)
  var high = SIMD2<Float>(repeating: -.infinity)

  init(_ instances: [(Mesh, Instance)], from camera: Camera) {
    for (mesh, one) in instances {
      for vertex in mesh.vertices {
        let at = camera.matrix * (one.transform * SIMD4(vertex.position, 1))
        guard at.w > 0.1 else { continue }
        let place = SIMD2((at.x / at.w + 1) / 2, (1 - at.y / at.w) / 2)
        low = SIMD2(min(low.x, place.x), min(low.y, place.y))
        high = SIMD2(max(high.x, place.x), max(high.y, place.y))
      }
    }
  }

  init(_ drawn: Sock.Drawn, from camera: Camera) {
    self.init(drawn.whole.map { (Sock.meshes[0], $0) } + drawn.rags.map { (Sock.meshes[1], $0) }, from: camera)
  }

  func overlaps(_ other: Seen) -> Bool { low.x < other.high.x && other.low.x < high.x && low.y < other.high.y && other.low.y < high.y }
}

/// One band for each part, pale and dark by turns, so that they can be counted without seeing colours.
@Test func theSockHasABandForEachPart() {
  let camera = camera()
  for lost in 0...3 {
    let (sock, _) = driven(losing: lost)
    let cloth = sock.drawn(from: camera, wind: 4, clock: 1, dark: 0).whole.map(\.colour.xyz).filter { $0 == Palette.rock || $0 == Palette.stone }
    let bands = cloth.reduce(into: [SIMD3<Float>]()) { if $0.last != $1 { $0.append($1) } }
    #expect(bands.count == 4 - lost)
  }
  func light(_ colour: SIMD3<Float>) -> Float { colour.dot([0.2126, 0.7152, 0.0722]) }
  #expect((light(Palette.stone) + 0.05) / (light(Palette.rock) + 0.05) >= 3)
}

/// A fall tears one off, which is seen on its way for a moment. What is left has a torn end until it is mended.
@Test func aFallTearsABandOff() {
  let camera = camera()
  var (sock, game) = driven(losing: 1)
  func rags() -> Int { sock.drawn(from: camera, wind: 4, clock: 1, dark: 0).rags.count }
  #expect(sock.before == 4 && sock.parts == 3 && rags() == 2)
  for _ in 0..<70 { sock.follow(game, step: 1.0 / 60, isStill: false) }
  #expect(sock.since > Sock.tearing && rags() == 1)
  // With Reduce Motion it is gone at once.
  (sock, game) = driven(losing: 1, isStill: true)
  #expect(rags() == 1)
}

/// Without wind it hangs still, however long it is looked at. In wind it moves, and points the way it blows.
@Test func theSockIsStillInDeadCalm() {
  let (sock, _) = driven(losing: 0)
  let camera = camera()
  func seen(_ wind: Double, _ clock: Double) -> [Transform] { sock.drawn(from: camera, wind: wind, clock: clock, dark: 0).whole.map(\.transform) }
  #expect(seen(0, 0) == seen(0, 7.3) && seen(5, 0) != seen(5, 7.3))
  func place(_ wind: Double) -> Seen { Seen(sock.drawn(from: camera, wind: wind, clock: 0, dark: 0), from: camera) }
  #expect(place(6).high.x - place(0).high.x > 0.1 && place(0).low.x - place(-6).low.x > 0.1)
  // The stronger it is, the higher it is lifted.
  #expect(place(0).high.y > place(3).high.y && place(3).high.y > place(7).high.y)
}

/// On a phone it is always below the island, and leaves room for the nuts at the left. It is never outside the screen.
@Test func theSockHasItsOwnPlace() {
  let (sock, _) = driven(losing: 0)
  let camera = camera()
  for wind in stride(from: -7.0, through: 7, by: 1) {
    for clock in stride(from: 0.0, to: 3, by: 0.4) {
      let seen = Seen(sock.drawn(from: camera, wind: wind, clock: clock, dark: 0), from: camera)
      #expect(seen.low.x > 0.33 && seen.high.x < 0.99 && seen.low.y > 0.058 && seen.high.y < 0.31, "\(wind) at \(clock): \(seen)")
    }
  }
}

/// It makes room before the signs of a choice can be read, and is never in front of them.
@Test(arguments: [Float(0.46), 0.7, 1.6, 2.17]) func theSockIsNeverInFrontOfTheSigns(shape: Float) {
  let signs = Signs()
  var looks = 0
  var game = Game(track: Track(seed: 1))
  var pilot = Pilot(takingLeft: true)
  var world = World(track: game.track)
  let path = Path(game.track)
  while game.status == .driving, game.track.ways.isEmpty {
    for _ in 0..<6 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    guard game.track.ways.isEmpty, let choice = game.track.nextChoice else { continue }
    let left = game.track.platforms[choice.leftPlatform].start - game.car.z
    // Drawn from well before, so that it has the time it has in the game to make room.
    guard left > 10, left < 120 else { continue }
    let frame = world.frame(game, step: 0.1, sun: sun, shape: shape)
    guard left < 60 else { continue }
    let drawn = signs.drawn(game, path: path).signs.flatMap { batch in batch.instances.map { (signs.meshes[batch.mesh], $0) } }
      .filter { ($0.1.transform.w.xyz - path.place(game.car)).length < Float(left) + 30 }
    let sock = frame.batches.filter { $0.mesh >= Blocks.sock }.flatMap { batch in batch.instances.map { (Sock.meshes[batch.mesh - Blocks.sock], $0) } }
    let one = Seen(sock, from: frame.camera)
    for sign in drawn { #expect(!one.overlaps(Seen([sign], from: frame.camera)), "\(Int(left)) m") }
    looks += 1
  }
  #expect(looks > 10)
}

/// Past the last jump there is no wind to know of, and it is drawn up out of the picture.
@Test func theSockIsGoneAtTheFinish() {
  var game = Game(track: Track(seed: 3))
  var pilot = Pilot(takingLeft: true)
  var sock = Sock()
  while game.status == .driving {
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    sock.follow(game, step: 1.0 / 60, isStill: false)
  }
  for _ in 0..<180 { sock.follow(game, step: 1.0 / 60, isStill: false) }
  #expect(sock.isGone > 0.99 && sock.drawn(from: camera(), wind: 4, clock: 0, dark: 0).whole.isEmpty)
}

/// The windsock beside the car in the workshop has a band for each part that is left, of two lengths each, and its mouth.
@Test func thePoleInTheWorkshopHasABandForEachPart() {
  let track = Track(seed: 3)
  for parts in 1...4 {
    let frame = World(track: track).framed(Game(track: track, parts: parts))
    func count(_ mesh: Int) -> Int { frame.batches.filter { $0.mesh == mesh }.reduce(0) { $0 + $1.instances.count } }
    #expect(count(Blocks.sock) == 2 * parts + 1 && count(Blocks.sock + 1) == (parts < 4 ? 1 : 0))
  }
}

extension World {
  fileprivate func framed(_ game: Game) -> Frame {
    var world = self
    return world.frame(game, step: 0, sun: Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10)), shape: 0.46, shot: .workshop)
  }
}
