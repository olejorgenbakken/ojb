import Driving
import Foundation
import Shapes
import Sky
import Testing

@testable import World

/// What stands in the world, large enough to be noticed, as it is seen on the tallest phone.
private struct Seen {
  let mesh: Int
  let at: SIMD3<Float>
  /// How many pixels it is across.
  let size: Float
  let away: Float
  /// How much of it is left in the haze where it is nearest, from 0 to 1.
  let left: Float

  fileprivate static let high: Float = 2868
  /// Half of each mesh, on every side.
  static let halves = World.meshes.map { mesh in
    mesh.vertices.reduce(SIMD3<Float>.zero) { SIMD3(max($0.x, abs($1.position.x)), max($0.y, abs($1.position.y)), max($0.z, abs($1.position.z))) }
  }

  /// Nothing when it is behind the eye, outside the view or too small.
  init?(_ one: Instance, mesh: Int, in frame: Frame) {
    let camera = frame.camera
    let half = Self.halves[mesh]
    let from = one.transform.w.xyz - camera.eye
    let ahead = from.dot(camera.forward)
    guard ahead > 6 else { return nil }
    guard abs(from.dot(camera.right)) < ahead * camera.half.x, abs(from.dot(camera.up)) < ahead * camera.half.y else { return nil }
    // As wide and as high as it is on the screen.
    func across(_ way: SIMD3<Float>) -> Float {
      2 * (abs(one.transform.x.xyz.dot(way)) * half.x + abs(one.transform.y.xyz.dot(way)) * half.y + abs(one.transform.z.xyz.dot(way)) * half.z)
    }
    size = (across(camera.right) * across(camera.up)).squareRoot() / ahead / camera.half.y * Self.high / 2
    away = from.length
    let nearest = World.meshes[mesh].vertices.reduce(Float.infinity) { min($0, ((one.transform * SIMD4($1.position, 1)).xyz - camera.eye).length) }
    let share = max(0, min(1, (nearest / frame.sight - 0.65) / 0.35))
    left = 1 - share * share * (3 - 2 * share)
    (self.mesh, at) = (mesh, one.transform.w.xyz)
  }
}

/// Not what falls or blows, a drawn shadow, a nut, which can be taken, or thin rings.
private func isLarge(_ one: Instance, _ mesh: Int) -> Bool {
  let sides = [one.transform.x.xyz.length, one.transform.y.xyz.length, one.transform.z.xyz.length].sorted()
  return ![Blocks.nut, Blocks.ring].contains(mesh) && (mesh != 0 || sides[1] > 0.6 && one.look.w == 1)
}

/// All that has a place of its own: not the car, what falls, or what hangs over the road.
private func standing(_ frame: Frame) -> [(Int, Instance)] {
  frame.batches.filter { $0.of != .car && !Blocks.ofCar.contains($0.mesh) }.flatMap { batch in batch.instances.map { (batch.mesh, $0) } }
}

private struct Spot: Hashable { let x, y, z: Int32 }

/// Where everything stands in a frame, to find what is at the same place in the next one.
private struct Places {
  private var all: [Spot: [(mesh: Int, at: SIMD3<Float>)]] = [:]
  private static let wide: Float = 3

  init(_ standing: [(Int, Instance)]) {
    for (mesh, one) in standing { all[Self.spot(one.transform.w.xyz), default: []].append((mesh, one.transform.w.xyz)) }
  }
  private static func spot(_ at: SIMD3<Float>) -> Spot {
    let cell = (at / wide).rounded(.down)
    return Spot(x: Int32(cell.x), y: Int32(cell.y), z: Int32(cell.z))
  }

  /// The same shape, no further away than something moves in a frame.
  func has(_ mesh: Int, at place: SIMD3<Float>) -> Bool {
    let middle = Self.spot(place)
    for x in middle.x - 1...middle.x + 1 { for y in middle.y - 1...middle.y + 1 { for z in middle.z - 1...middle.z + 1 {
      if all[Spot(x: x, y: y, z: z)]?.contains(where: { $0.mesh == mesh && ($0.at - place).length < 1.2 }) == true { return true }
    } } }
    return false
  }
}

/// Trees became other trees 65 metres ahead, and signs and hills came from nowhere. Nothing that is as large as a letter on the phone may
/// come, go or become another shape in the middle of the picture, on the way or when a way is chosen. What is behind the next choice is first
/// built when this one is made, and comes behind the haze. The first two are driven all the way, and the others looked at where a way is chosen.
@Test(arguments: Biome.allCases + Biome.coming, 1...12 as ClosedRange<UInt64>)
func nothingChangesWhileItIsSeen(biome: Biome, seed: UInt64) {
  let track = Track(seed: seed, biome: biome)
  var game = Game(track: track)
  var pilot = Pilot(takingLeft: seed % 2 == 0)
  var world = World(track: track)
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = 20
  var last: (frame: Frame, places: Places, game: Game)?
  func isTaken(_ at: SIMD3<Float>, _ before: Game) -> Bool {
    before.track.pickups.indices.contains { before.isThere($0) && !game.isThere($0) && (world.path.place(before.track.pickups[$0].place) - at).length < 3 }
  }
  var found: [String: Int] = [:]
  while game.status == .driving {
    let isNear = game.track.nextChoice.map { game.car.z > $0.z - 2 } ?? false
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    // 25 is the one with the pillars of dust, which rise and sink between the choices.
    guard seed <= 2 || seed == 25 || isNear else {
      last = nil
      continue
    }
    let frame = world.frame(game, step: 1.0 / 60, sun: sun, shape: 0.46)
    let now = (frame: frame, places: Places(standing(frame)), game: game)
    if let last {
      func look(_ from: Frame, _ others: Places, _ how: String) {
        // The Earth goes with the eye, and is all that is round on the Moon.
        for (mesh, one) in standing(from) where (biome != .moon || ![Scenery.ball.mesh, Scenery.puff.mesh].contains(mesh)) && (isLarge(one, mesh) || mesh == Blocks.nut && how == "comes") {
          guard let seen = Seen(one, mesh: mesh, in: from), seen.size > 30, seen.left > 0.02, !others.has(mesh, at: seen.at) else { continue }
          // The post of a part is gone when the car takes it.
          if mesh == Blocks.cylinder, seen.away < 12 { continue }
          // The spark plug that a fall or a bad landing took flies off, and one that the car took flies to the end of the thread, which hangs
          // twelve metres ahead of the eye and a little more from a corner.
          if mesh > Blocks.sock, seen.away < 12.5 { continue }
          // What the car has taken is gone.
          if how == "goes", isTaken(seen.at, last.game) { continue }
          found["\(how) \(mesh), \(Int(seen.size)) px, \(Int(seen.away)) m", default: 0] += 1
        }
      }
      look(now.frame, last.places, "comes")
      look(last.frame, now.places, "goes")
    }
    last = now
  }
  #expect(found.isEmpty, "\(found.sorted { $0.key < $1.key }.prefix(12).map { "\($0.key): \($0.value)" })")
}

/// A choice can be nearer than the haze when the one before it is made, and the ground past it is seen. It is measured here on every way, since
/// the one above only sees what is in the middle of the picture on one of them.
@Test(arguments: 1...12 as ClosedRange<UInt64>) func theGroundStaysWhenAWayIsTaken(seed: UInt64) {
  var track = Track(seed: seed, biome: .forest)
  func corners(_ track: Track) -> [SIMD2<Float>: Float] {
    let ground = Blocks(track: track, path: Path(track)).sides[.forest]!.ground
    return Dictionary(ground.still.map { ([$0.block.transform.w.x, $0.block.transform.w.z], $0.block.transform.w.y) }) { one, _ in one }
  }
  while let choice = track.nextChoice {
    let before = corners(track)
    for side in choice.sides {
      let way = track.taking(side)
      let eye = Path(way).place([0, 0, choice.end - 20])
      let moved = corners(way).compactMap { at, height -> Float? in
        guard let old = before[at], (SIMD3(at.x - eye.x, 0, at.y - eye.z)).length < way.biome.setting.sight - 5 else { return nil }
        return abs(height - old)
      }.max()
      #expect(moved! < 1, "\(track.ways.count) \(side)")
    }
    track = track.taking(choice.sides[Int(seed) % choice.sides.count])
  }
}

/// The first choice leads into a duststorm, and the second out of it (#659).
@Test func thePillarsOfDustRiseAndSink() { nothingChangesWhileItIsSeen(biome: .canyon, seed: 25) }

/// Whoever chooses a way sees what lies on it.
@Test(arguments: 1...6 as ClosedRange<UInt64>) func theNutsOfAllWaysAreSeen(seed: UInt64) throws {
  let track = Track(seed: seed)
  let choice = try #require(track.nextChoice)
  var game = Game(track: track)
  game.put(at: [0, 0, choice.z - 20])
  var world = World(track: track)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let nuts = world.frame(game, step: 0, sun: sun, shape: 0.46).batches.filter { $0.mesh == Blocks.nut }.flatMap(\.instances)
  for side in choice.sides {
    let way = track.taking(side)
    let path = Path(way)
    for one in way.pickups where one.kind == .nut && one.place.z > choice.end && one.place.z < choice.end + 300 {
      #expect(nuts.contains { ($0.transform.w.xyz - path.place(one.place)).length < 0.5 }, "\(side) \(one.place)")
    }
  }
}

/// The sheets of a sign are 6 centimetres apart, and the graphics processor has 24 bits after the point.
@Test func theSheetsOfASignKeepTheirOrderFarAway() {
  let track = Track(seed: 1, biome: .forest)
  var world = World(track: track)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let camera = world.frame(Game(track: track), step: 0, sun: sun, shape: 0.46).camera
  func depth(_ away: Float) -> Float {
    let at = camera.matrix * SIMD4(camera.eye + camera.forward * away, 1)
    return at.z / at.w
  }
  #expect(abs(depth(Camera.near) - 1) < 0.01 && abs(depth(Camera.far)) < 0.0001)
  for away in stride(from: Float(10), to: 450, by: 0.37) { #expect(depth(away) > depth(away + 0.06), "\(away) m") }
}

/// What is not drawn has no corner in the picture that is nearer than the full haze, and no shadow there.
@Test(arguments: Biome.allCases + Biome.coming) func onlyWhatIsNotSeenIsLeftOut(biome: Biome) {
  let track = Track(seed: 4, biome: biome)
  var (game, world, pilot) = (Game(track: track), World(track: track), Pilot(takingLeft: true))
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = 20
  var out = 0
  while game.status == .driving {
    for _ in 0..<60 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    let frame = world.frame(game, step: 1, sun: sun, shape: 0.46)
    let shadow = ShadowView(frame)
    let whole = frame.drawn(shadow, isWhole: true), drawn = frame.drawn(shadow)
    #expect(whole.reduce(0) { $0 + $1.casting } == drawn.reduce(0) { $0 + $1.casting })
    for batch in whole {
      let seen = drawn.filter { $0.mesh == batch.mesh }.flatMap { $0.instances.dropFirst($0.seen) }
      let kept = Set(seen.map(\.transform.w))
      for one in batch.instances where !kept.contains(one.transform.w) {
        out += 1
        let isSeen = World.meshes[batch.mesh].vertices.contains { corner in
          let at = one.transform * SIMD4(corner.position, 1)
          let on = frame.camera.matrix * at
          return on.w > 0 && abs(on.x) < on.w && abs(on.y) < on.w && (at.xyz - frame.camera.eye).length < frame.sight
        }
        #expect(!isSeen, "\(batch.mesh)")
      }
    }
  }
  #expect(out > 1000)
}

/// The places behind the finish come out of the haze before the car is there, and until then nothing further away than the haze is seen.
@Test(arguments: Biome.allCases + Biome.coming) func theHazeOpensBeforeTheFinish(biome: Biome) {
  var track = Track(seed: 3, biome: biome)
  var game = Game(track: track)
  #expect(Blocks.air(game).z == biome.setting.sight && Double(biome.setting.sight) < Blocks.beyond - 60)
  while track.nextChoice != nil { track = track.taking(.left) }
  game = Game(track: track)
  game.drop(at: [0, 0, track.length - 100])
  #expect(Blocks.air(game).z == Camera.far && Blocks.air(game).x < 0.13 || !track.weather.isEmpty)
}
