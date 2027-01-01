import Foundation
import Shapes
import Sky
import Testing

@testable import Driving
@testable import World

private let step = 1.0 / 60
private let sun: Sun = {
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  (sun.altitude, sun.azimuth) = (25, 150)
  return sun
}()

/// A track where all choices are made.
private func whole(_ seed: UInt64, _ biome: Biome) -> Track {
  var track = Track(seed: seed, biome: biome)
  while track.nextChoice != nil { track = track.taking(.left) }
  return track
}

/// Follows the car through what is shown, and says when it is out of the picture, behind something or jumps.
private struct Watch {
  let track: Track
  let shape: Float
  var game: Game
  var world: World
  private let path: Path
  private let solids: [Rock.Solid]
  private var last: SIMD2<Float>?

  init(_ track: Track, game: Game, shape: Float) {
    (self.track, self.game, self.shape) = (track, game, shape)
    world = World(track: track)
    path = Path(track)
    solids = Blocks(track: track, path: path).sides[track.biome]!.rocks[0].solids.filter { !$0.isGround }
      + [track.before, track.after].compactMap { $0 }.map { ledge in
        let (edge, half) = (ledge.edge, Ledge.wide / 2)
        return Rock.Solid(low: [edge.x - half, edge.y - 20, edge.z - Ledge.deep], high: [edge.x + half, edge.y, edge.z])
      }
  }

  /// The place on the track of what is drawn there.
  private func unbent(_ at: SIMD3<Float>, near: Double) -> SIMD3<Double> {
    var z = near
    for _ in 0..<12 {
      let heading = path.heading(at: z)
      z += Double((at - path.place([0, 0, z])).dot([sin(heading), 0, cos(heading)]))
    }
    let heading = path.heading(at: z)
    let x = (at - path.place([0, 0, z])).dot([cos(heading), 0, -sin(heading)])
    return [Double(x), Double(at.y - path.height(at: z)), z]
  }

  private func rock(at: SIMD3<Double>) -> Rock.Solid? {
    solids.first { $0.holds(at) }
  }

  mutating func see(_ shot: Shot, _ what: String, isFree: Bool = true) {
    let bench = Bench(stand: Stand(size: shape < 1 ? [400, 400 / shape] : [400 * shape, 400]))
    let frame = world.frame(game, step: step, sun: sun, shape: shape, shot: shot, bench: bench)
    let body = frame.batches.filter { Blocks.ofCar.contains($0.mesh) }.flatMap(\.instances).map { $0.transform.w.xyz }
    let middle = body.reduce(SIMD3<Float>(), +) / Float(body.count)
    let seen = frame.camera.matrix * SIMD4(middle, 1)
    let on = SIMD2(seen.x, seen.y) / seen.w
    #expect(seen.w > 0 && abs(on.x) < 0.8 && abs(on.y) < 0.8, "\(what): out of the picture at \(on)")
    if let last { #expect(abs(on.x - last.x) < 0.09 && abs(on.y - last.y) < 0.09, "\(what): it jumped from \(last) to \(on)") }
    last = on
    guard isFree else { return }
    let (eye, car) = (frame.camera.eye, unbent(middle, near: game.car.z))
    let from = unbent(eye, near: car.z)
    #expect(rock(at: from) == nil, "\(what): the eye is in the rock at \(from)")
    // Up to the roof of the car.
    let between = (0..<16).compactMap { rock(at: from + (car + [0, 0.5, 0] - from) * Double($0) / 20) }.first
    #expect(between == nil, "\(what): the car at \(car) is hidden from \(from)")
  }
}

private let shapes: [Float] = [0.46, 0.75, 1.6, 2.17]

/// From the ledge down to the road and off, or to a stop when no thumb is there, and never through rock.
@Test(arguments: Biome.allCases + Biome.coming, shapes) func theCarIsAlwaysSeenFromTheFrontPageToTheRoad(biome: Biome, shape: Float) {
  for (seed, model) in zip(1...7 as ClosedRange<UInt64>, Model.allCases) {
    let track = Track(seed: seed, biome: biome)
    for isDriven in [true, false] {
      var watch = Watch(track, game: Game(track: track, upgrades: [.wings: 1, .jets: 1], model: model), shape: shape)
      for _ in 0..<5 { watch.see(.edge, "\(model) on the edge") }
      watch.game.arrive(rolling: false)
      for frame in 0..<110 {
        if isDriven { watch.game.advance(by: step, input: Input()) } else { watch.game.wait(by: step) }
        watch.see(.driving, "\(model) \(isDriven), \(frame)")
      }
      #expect(watch.world.isSettled)
    }
  }
}

/// Over the finish, around to the workshop, and back to where the next track is chosen. Or off the ledge, after the last one.
@Test(arguments: Biome.allCases + Biome.coming, shapes) func theCarIsAlwaysSeenAfterTheFinish(biome: Biome, shape: Float) {
  for (seed, model) in zip(1...7 as ClosedRange<UInt64>, Model.allCases) {
    let track = whole(seed, biome)
    var game = Game(track: track, upgrades: [.wings: 1, .spareWheel: 1], model: model)
    game.place(on: track.platforms.count - 1)
    while !game.isDone { game.advance(by: step, input: Input()) }
    var watch = Watch(track, game: game, shape: shape)
    let begun = watch
    watch.see(.driving, "at the finish")
    for frame in 0..<170 {
      watch.game.advance(by: step, input: Input())
      watch.see(.workshop, "\(model) to the workshop, \(frame)")
    }
    #expect(watch.game.isStopped && watch.world.isSettled)
    for frame in 0..<70 { watch.see(.ledge, "\(model) to the ledge, \(frame)") }
    watch = begun
    watch.see(.driving, "at the finish")
    for frame in 0..<170 { watch.see(.leap, "\(model) off the ledge, \(frame)") }
  }
}

/// A saved run goes on from the front page, and one that is won goes on as an endless one.
@Test(arguments: Biome.allCases + Biome.coming, shapes) func theCarIsAlwaysSeenBetweenThePages(biome: Biome, shape: Float) {
  let track = whole(4, biome)
  var game = Game(track: track, upgrades: [.wings: 1], model: .bus)
  var watch = Watch(track, game: game, shape: shape)
  for page in [Shot.workshop, .ledge] {
    watch = Watch(track, game: game, shape: shape)
    for _ in 0..<5 { watch.see(.edge, "on the edge") }
    for frame in 0..<80 { watch.see(page, "from the front page to \(page), \(frame)") }
  }
  game.place(on: track.platforms.count - 1)
  while !game.isStopped { game.advance(by: step, input: Input()) }
  watch = Watch(track, game: game, shape: shape)
  watch.see(.leap, "in the air")
  for frame in 0..<90 { watch.see(.workshop, "from the air, \(frame)") }
}

/// Wherever it is lost, nothing comes between it and the eye.
@Test(arguments: Biome.allCases + Biome.coming, [0.46, 2.17] as [Float]) func theCarIsAlwaysSeenInTheLastFall(biome: Biome, shape: Float) {
  for seed in 1...12 as ClosedRange<UInt64> {
    let track = whole(seed, biome)
    var random = SeededRandom(state: seed)
    var game = Game(track: track, upgrades: [.jets: 1, .wings: 1])
    game.place(on: Int.random(in: 1..<track.platforms.count - 2, using: &random))
    let (steer, jumps) = (Double.random(in: -1...1, using: &random), Bool.random(using: &random))
    while !game.isDone { game.advance(by: step, input: Input(steer: game.car.z > game.platform.end - 9 ? steer : 0, jump: jumps)) }
    var watch = Watch(track, game: game, shape: shape)
    watch.see(.driving, "lost", isFree: false)
    for frame in 0..<200 { watch.see(.fall, "seed \(seed) at \(Int(game.car.z)), \(frame)", isFree: frame > 40) }
  }
}

/// A touch cuts it short, and then the picture is what it would have been.
@Test func aPassageCanBeCutShort() {
  let track = whole(3, .canyon)
  var game = Game(track: track)
  game.place(on: track.platforms.count - 1)
  while !game.isStopped { game.advance(by: step, input: Input()) }
  func eye(settling: Bool, still: Bool = false) -> SIMD3<Float> {
    var world = World(track: track)
    world.isStill = still
    _ = world.frame(game, step: 0, sun: sun, shape: 0.46, shot: .driving)
    _ = world.frame(game, step: 0, sun: sun, shape: 0.46, shot: .workshop)
    if settling { world.settle() }
    if !settling, !still { for _ in 0..<120 { _ = world.frame(game, step: step, sun: sun, shape: 0.46, shot: .workshop) } }
    return world.frame(game, step: 0, sun: sun, shape: 0.46, shot: .workshop).camera.eye
  }
  #expect((eye(settling: true) - eye(settling: false)).length < 0.01)
  // With Reduce Motion nothing moves at all.
  #expect((eye(settling: false, still: true) - eye(settling: false)).length < 0.01)
}

/// The car goes on from the same place on the screen when the track under it is another.
@Test func aNewTrackGoesOnFromTheLast() {
  let (first, second) = (whole(3, .canyon), Track(seed: 9, biome: .sea))
  var game = Game(track: first)
  game.place(on: first.platforms.count - 1)
  while !game.isStopped { game.advance(by: step, input: Input()) }
  func place(_ world: inout World, _ game: Game, _ shot: Shot, _ step: Double) -> SIMD2<Float> {
    let frame = world.frame(game, step: step, sun: sun, shape: 0.46, shot: shot)
    let body = frame.batches.filter { Blocks.ofCar.contains($0.mesh) }.flatMap(\.instances).map { $0.transform.w.xyz }
    let seen = frame.camera.matrix * SIMD4(body.reduce(SIMD3<Float>(), +) / Float(body.count), 1)
    return SIMD2(seen.x, seen.y) / seen.w
  }
  var world = World(track: first)
  let before = place(&world, game, .ledge, 0)
  var next = World(track: second, after: world)
  var arriving = Game(track: second)
  arriving.arrive(rolling: true)
  let after = place(&next, arriving, .driving, 0)
  #expect(abs(after.x - before.x) < 0.03 && abs(after.y - before.y) < 0.03 && !next.isSettled)
}

/// From any page to the road of another track, through the cloud. The car goes on from where it is on the screen, and is always in
/// the picture, and nothing but the cloud is seen around it when the place is changed.
@Test(arguments: Biome.allCases, shapes) func theCarFallsThroughACloudToAnotherTrack(biome: Biome, shape: Float) {
  let first = whole(6, biome)
  let second = Track(seed: 11, biome: Biome.allCases[(Biome.allCases.firstIndex(of: biome)! + 1) % Biome.allCases.count])
  // The smallest that a lump is from its middle.
  let lump = Scenery.meshes[Scenery.bush.mesh - Blocks.scenery].thinnest
  for page in [Shot.edge, .driving, .fall, .leap] {
    var game = Game(track: first, upgrades: [.wings: 1], model: .bus)
    if page == .fall { game.drop(at: [0, -3, 200]) }
    if page == .leap {
      game.place(on: first.platforms.count - 1)
      while !game.isStopped { game.advance(by: step, input: Input()) }
    }
    var (world, last, isPassed) = (World(track: first), SIMD2<Float>?.none, false)
    for frame in 0..<140 {
      let seen = world.frame(game, step: step, sun: sun, shape: shape, shot: isPassed ? .driving : page)
      let camera = seen.camera
      let body = seen.batches.filter { Blocks.ofCar.contains($0.mesh) }.flatMap(\.instances).map { $0.transform.w.xyz }
      let place = camera.matrix * SIMD4(body.reduce(SIMD3<Float>(), +) / Float(body.count), 1)
      let on = SIMD2(place.x, place.y) / place.w
      #expect(place.w > 0 && abs(on.x) < 0.85 && abs(on.y) < 0.85, "\(page), \(frame): out of the picture at \(on)")
      if let last { #expect(abs(on.x - last.x) < 0.12 && abs(on.y - last.y) < 0.12, "\(page), \(frame): it jumped from \(last) to \(on)") }
      last = on
      if frame == 4 { world.enterCloud() }
      if isPassed { game.wait(by: step) } else if frame > 4, world.isCovered {
        let lumps = seen.batches.last { $0.mesh == Scenery.bush.mesh }?.instances ?? []
        for x in stride(from: -1 as Float, through: 1, by: 0.05) {
          for y in stride(from: -1 as Float, through: 1, by: 0.05) {
            let ray = (camera.forward + camera.right * (x * camera.half.x) + camera.up * (y * camera.half.y)).normalized
            let isHidden = lumps.contains { one in
              let to = one.transform.w.xyz - camera.eye
              return (to - ray * to.dot(ray)).length < lump * one.transform.x.xyz.length
            }
            #expect(isHidden, "\(page): seen past the cloud at \(x), \(y)")
          }
        }
        world = World(track: second, after: world)
        game = Game(track: second)
        game.arriveFromAbove()
        isPassed = true
      }
    }
    #expect(isPassed && !game.isArriving || game.speed == 0)
  }
}

extension Mesh {
  /// From its middle to the nearest of its corners.
  fileprivate var thinnest: Float { vertices.map(\.position.length).min()! }
}

/// No window stops the game, also one that is smaller than any page. Where it is not tiny all signs are there.
@Test func theCarStandsInEveryWindow() {
  let track = Track(seed: 3)
  let game = Game(track: track, upgrades: [.wings: 1, .spoiler: 1, .jets: 1, .headlights: 1])
  var world = World(track: track)
  // The least that the page tells of itself, and then what is guessed before it has.
  var stands = [Stand(size: [320, 480], across: 0...201, down: 0...121, edge: 1)]
  for wide in [60, 200, 320, 400, 1400] as [Float] {
    for high in [60, 200, 400, 480, 1000] as [Float] { stands.append(Stand(size: [wide, high])) }
  }
  for stand in stands {
    let bench = Bench(stand: stand)
    let frame = world.frame(game, step: 0, sun: sun, shape: stand.size.x / stand.size.y, shot: .workshop, bench: bench)
    let signs = world.around(game, on: bench).signs.count
    #expect(!frame.batches.isEmpty && (signs == 4 || stand.size.min() < 320), "\(stand.size)")
  }
}

/// The track where its next choice has a secret way, which is only after a way with kickers.
func atSecretWay(_ track: Track) -> Track? {
  var track = track
  while let choice = track.nextChoice {
    if choice.isEscape { return track }
    track = track.taking(choice.left.kinds.contains(.kicker) ? .left : .right)
  }
  return nil
}

/// Beside the car another way can be lower and begin later, and the eye does not go by it.
@Test func theEyeFollowsTheWayTheCarIsAt() throws {
  var escapes = 0
  for seed in 1...200 as ClosedRange<UInt64> {
    guard let track = atSecretWay(Track(seed: seed, weather: .clear)) else { continue }
    let choice = try #require(track.nextChoice), path = Path(track)
    for index in [choice.leftPlatform, choice.rightPlatform] {
      let side = track.platforms[index]
      // Before it begins the eye is also on its way to it, when it is higher or lower.
      let isLevel = abs(side.top - track.platforms[choice.approach].top) < 0.01
      for z in stride(from: side.start - (isLevel ? 6 : 0), to: side.end, by: 1) {
        var (game, camera) = (Game(track: track), Camera())
        game.put(at: [side.centre.x, side.top, z])
        camera.follow(game, on: path, step: 1, shape: 1)
        // Down a slope it is higher and further back.
        let slope = max(0, track.steepness(at: game.car.z)) * 4
        let up = Double(camera.eye.y) - Double(path.height(at: game.car.z - 7 - 2.5 * slope)) - side.top - 3 * slope
        #expect(abs(up - 5) < 0.01, "seed \(seed), \(z - side.start) metres in, \(up) over the road")
      }
    }
    escapes += 1
  }
  #expect(escapes > 20, "\(escapes)")
}
