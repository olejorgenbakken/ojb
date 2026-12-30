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

private func place(_ biome: Biome, seed: UInt64 = 11, weather: Weather = [], notices: Set<Item> = [], changes: Set<Change> = [.wings, .springs]) -> Outlook.Place {
  let track = Track(seed: seed, weather: weather, daytime: notices.contains(.nightfall) ? .night : .midday, biome: biome, notices: notices)
  return Outlook.Place(Game(track: track, changes: changes, parts: 2), in: World(track: track))
}

/// At the end of a track in one place, with others to choose from.
private func outlook(from home: Biome, to biomes: [Biome], weather: Weather = [], changes: Set<Change> = [.wings, .springs]) -> Outlook {
  var track = Track(seed: 5, biome: home)
  while track.nextChoice != nil { track = track.taking(.left) }
  var game = Game(track: track, changes: changes, parts: 2)
  var pilot = Pilot(takingLeft: true)
  while !game.isDone { game.advance(by: step, input: pilot.input(for: game)) }
  game.stop()
  return Outlook(home: Outlook.Place(game, in: World(track: track)), places: biomes.map { place($0, weather: weather, changes: changes) })
}

extension Outlook {
  /// The next picture on the screen.
  fileprivate mutating func see(_ wanted: Int?, isGoing: Bool = false, shape: Float = 0.46) -> [Layer] {
    _ = advance(by: step, to: wanted, isGoing: isGoing)
    return layers(step: step, sun: sun, shape: shape, top: 0.07)
  }
}

extension Layer {
  fileprivate func instances(of what: Batch.Of) -> [Instance] { frame.batches.filter { $0.of == what }.flatMap(\.instances) }
  /// Where the middle of the car is on the screen, from -1 to 1.
  fileprivate var car: SIMD2<Float> {
    let all = instances(of: .car).map(\.transform.w.xyz)
    let seen = frame.camera.matrix * SIMD4(all.reduce(.zero, +) / Float(all.count), 1)
    return SIMD2(seen.x, seen.y) / seen.w
  }
}

private func triangles(_ layers: [Layer]) -> Int {
  layers.reduce(0) { $0 + $1.frame.batches.reduce(0) { $0 + $1.instances.count * World.meshes[$1.mesh].triangles } }
}

@Test(arguments: Biome.allCases, [0.46, 0.75, 1.6, 2.17] as [Float])
func theCarStandsStillWhileThePlaceChanges(_ biome: Biome, _ shape: Float) throws {
  let others = Biome.allCases.filter { $0 != biome }
  var outlook = outlook(from: others[0], to: [others[1], biome, others[2]], weather: [.rain, .windy])
  var last: SIMD2<Float>?
  // There, back from half way, and there again.
  for (wanted, seconds) in [(nil, 0.5), (1, 0.55), (nil, 0.2), (1, 1), (nil, 1.0)] as [(Int?, Double)] {
    for _ in 0..<Int(seconds / step) {
      let layers = outlook.see(wanted, shape: shape)
      // It is in front of all else.
      let car = try #require(layers.last).car
      #expect(abs(car.x) < 0.3 && abs(car.y) < 0.8, "out of the picture at \(car)")
      if let last { #expect(abs(car.x - last.x) < 0.02 && abs(car.y - last.y) < 0.09, "it jumped from \(last) to \(car)") }
      last = car
      #expect(triangles(layers) < 100_000)
      #expect(layers.count <= 4 && layers.filter { $0.frame.light.sun.x > 0 }.count <= 3)
    }
    #expect(outlook.isThere == (wanted == 1 && seconds == 1))
  }
  #expect(outlook.open == nil && outlook.time == 0)
}

/// Nothing jumps in the frames where the two places become one.
@Test(arguments: Biome.allCases) func theLastBlockIsWhereItStays(_ biome: Biome) throws {
  var outlook = outlook(from: biome == .sea ? .roofs : .sea, to: [biome, .forest])
  var before: [Layer] = []
  while !outlook.isThere {
    before = outlook.layers(step: step, sun: sun, shape: 0.46, top: 0.07)
    _ = outlook.advance(by: step, to: 0)
  }
  let after = outlook.layers(step: 0, sun: sun, shape: 0.46, top: 0.07)
  #expect(before.count == 2 && after.count == 1 && before[0].window == .all && before[0].frame.camera.shift == .zero)
  let (light, new) = (before[1].frame, after[0].frame)
  #expect(abs(light.light.sun.x - new.light.sun.x) < 0.01 && light.sun.dot(new.sun) > 0.999)
  #expect(abs(before[1].car.y - after[0].car.y) < 0.01)
  // All that is seen then was there before, at the same place.
  let old = Dictionary(grouping: before.flatMap(\.frame.batches), by: \.mesh).mapValues { $0.flatMap(\.instances) }
  var (lost, all) = (0, 0)
  for batch in after[0].frame.batches {
    for one in batch.instances {
      // What the ledge is made of is many blocks before that.
      if batch.of == .ledge, one.transform.x.xyz.length > 20 { continue }
      all += 1
      let isThere = old[batch.mesh]?.contains { ($0.transform.w - one.transform.w).max() < 0.06 && ($0.transform.w - one.transform.w).min() > -0.06 }
      if isThere != true { lost += 1 }
    }
  }
  #expect(all > 100 && lost == 0, "\(lost) of \(all) came from nothing")
}

/// The picture that opens begins as the one on the board, and it only grows until it is outside the page.
@Test func thePictureGrowsUntilItIsAllThereIs() throws {
  var outlook = outlook(from: .canyon, to: [.roofs, .peaks, .sea])
  let pictures = outlook.pictures(sun: sun, shape: 0.46, top: 0.07)
  let rest = outlook.layers(step: 1, sun: sun, shape: 0.46, top: 0.07)
  #expect(rest.flatMap(\.boards).map(\.picture) == pictures.map(\.window))
  // Edge to edge, and none over the car.
  #expect(zip(pictures, pictures.dropFirst()).allSatisfy { $0.window.high.y == $1.window.low.y })
  var last = pictures[1].window
  for count in 0..<53 {
    let layers = outlook.see(1)
    if outlook.isThere { break }
    let front = layers[layers.count - 2]
    if count == 0 {
      let (one, two) = (front.frame.camera, pictures[1].frame.camera)
      #expect(front.window == last && (one.shift - two.shift).max() < 1e-4 && (one.half - two.half).max() < 1e-4)
    }
    #expect(front.window == .all || front.window.low.y <= last.low.y && front.window.high.y >= last.high.y)
    last = front.window
    // The others are below the page before the ledge begins to change.
    if outlook.time > 0.4 { #expect(layers.count == 2 && last == .all) }
  }
  #expect(outlook.isThere)
}

@Test func aPressIsNeverLost() {
  var outlook = outlook(from: .canyon, to: [.roofs, .peaks, .sea])
  // The way on is pressed in the middle, and does not wait for the rest.
  for _ in 0..<18 { _ = outlook.see(2) }
  var frames = 0
  while !outlook.isThere { (_, frames) = (outlook.see(2, isGoing: true), frames + 1) }
  #expect(Double(frames) * step < 0.2)
  // Another is chosen before the first is there, as with keys.
  frames = 0
  while !(outlook.isThere && outlook.open == 0) { (_, frames) = (outlook.see(0), frames + 1) }
  #expect(Double(frames) * step < Outlook.lasts * 1.6)
  // One that is not there any more is not chosen.
  for _ in 0..<60 { _ = outlook.see(7) }
  #expect(outlook.open == nil)
}

/// The car in the workshop turns to the ledge first, and is not cut short.
@Test func itWaitsForTheCamera() {
  var outlook = outlook(from: .canyon, to: [.roofs, .peaks])
  for _ in 0..<60 { _ = outlook.home.world.frame(outlook.home.game, step: step, sun: sun, shape: 0.46, shot: .workshop) }
  _ = outlook.see(0)
  #expect(outlook.open == nil && !outlook.home.world.isSettled)
  for _ in 0..<30 { _ = outlook.see(0) }
  #expect(outlook.open == 0)
}

@Test func theOnlyTrackComesByItself() {
  var outlook = outlook(from: .canyon, to: [.roofs])
  let first = outlook.see(0)
  #expect(first.count == 1)
  let layers = outlook.see(0)
  #expect(layers.flatMap(\.boards).isEmpty && layers[layers.count - 2].window.size.x < 0.01)
}

// MARK: Signs

@Test func nightFallsWhenTheSignStandsStill() {
  var outlook = outlook(from: .canyon, to: [.roofs, .sea])
  for _ in 0..<60 { _ = outlook.see(1) }
  let day = outlook.see(1)[0].frame
  outlook.renew(1, place(.sea, notices: [.nightfall]))
  #expect(outlook.isThere, "it is the same place")
  var suns: [Float] = [], lights = [day.light.sun.x]
  for count in 1...80 {
    let frame = outlook.see(1)[0].frame
    if Double(count) * step < Outlook.nightWaits { #expect(frame.light == day.light) }
    suns.append(frame.sun.y)
    lights.append(frame.light.sun.x)
  }
  #expect(zip(suns, suns.dropFirst()).allSatisfy { $0 >= $1 - 1e-4 }, "the sun goes only down")
  #expect(lights.last == 0 && outlook.seen.world.isNight)
  // Back in half the time.
  outlook.renew(1, place(.sea))
  for _ in 0..<Int(Outlook.nightLasts / 2 / step + 2) { _ = outlook.see(1) }
  let again = outlook.see(1)[0].frame
  #expect(again.light == day.light && !outlook.seen.world.isNight)
}

/// A sign that shows another track where the car already stands.
@Test func anotherTrackTakesThePlaceOfTheOpenOne() {
  var outlook = outlook(from: .canyon, to: [.roofs, .sea])
  for _ in 0..<60 { _ = outlook.see(1) }
  outlook.renew(1, place(.peaks, seed: 3))
  #expect(!outlook.isThere && outlook.open == 1)
  let first = outlook.see(1)
  #expect(first[0].frame.place == .sea && first.last?.frame.place == .peaks && first.flatMap(\.boards).isEmpty)
  for _ in 0..<55 { _ = outlook.see(1) }
  let other = outlook.see(1)
  #expect(outlook.isThere && other.first?.frame.place == .peaks)
  for _ in 0..<55 { _ = outlook.see(nil) }
  let home = outlook.see(nil)
  #expect(outlook.open == nil && home.first?.frame.place == .canyon)
}

@Test func withReduceMotionItIsThereAtOnce() {
  var outlook = outlook(from: .canyon, to: [.roofs, .sea])
  var still = World(track: outlook.home.game.track)
  still.isStill = true
  outlook.follow(still)
  /// If it is changed at once.
  func isCut(to wanted: Int?) -> Bool { outlook.advance(by: step, to: wanted) }
  let cuts = [isCut(to: nil), isCut(to: 1), isCut(to: 1)]
  #expect(cuts == [false, true, false] && outlook.isThere)
  let day = outlook.layers(step: step, sun: sun, shape: 0.46, top: 0.07)
  outlook.renew(1, place(.sea, notices: [.nightfall]))
  let isNightCut = isCut(to: 1)
  #expect(isNightCut)
  let night = outlook.layers(step: step, sun: sun, shape: 0.46, top: 0.07)
  #expect(day.count == 1 && night.count == 1 && day[0].frame.camera == night[0].frame.camera && night[0].frame.light.sun == .zero)
  let isOtherCut = isCut(to: 0)
  #expect(isOtherCut && outlook.open == 0 && outlook.isThere)
  let isBackCut = isCut(to: nil)
  #expect(isBackCut && outlook.open == nil)
}

/// The car goes out on the road from where it stands, and nothing is made for it.
@Test func theCarLeapsOutIntoThePicture() throws {
  var outlook = outlook(from: .canyon, to: [.roofs, .sea])
  while !outlook.isThere { _ = outlook.see(1) }
  var last = try #require(outlook.see(1).last)
  var (game, world) = (outlook.seen.game, outlook.seen.world)
  game.arrive(rolling: true)
  for _ in 0..<60 {
    game.wait(by: step)
    let next = Layer(world.frame(game, step: step, sun: sun, shape: 0.46, shot: .driving))
    #expect(abs(next.car.x - last.car.x) < 0.09 && abs(next.car.y - last.car.y) < 0.09)
    last = next
  }
}
