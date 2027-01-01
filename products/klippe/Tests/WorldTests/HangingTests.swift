import Foundation
import Shapes
import Sky
import Testing

@testable import Driving
@testable import World

/// A track with enough to pick up.
private let nutty = (1...80 as ClosedRange<UInt64>).lazy.map { Track(seed: $0) }.first { Game(track: $0).mostNuts > 12 }!

private let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
/// An iPhone, the smallest one, both on their side, an iPad both ways and as narrow as its windows get, and a Mac.
private let sizes: [SIMD2<Float>] = [[402, 874], [375, 667], [874, 402], [667, 375], [1024, 1366], [1366, 1024], [375, 1024], [320, 1000], [744, 1133], [1280, 800]]

/// Driven until it has fallen so many times, and what hangs there then.
private func driven(falling count: Int = 0, from revs: Double = 1, isStill: Bool = false) -> (hanging: Hanging, game: Game) {
  var game = Game(track: Track(seed: 3), nuts: 1)
  game.tally.times = revs
  var hanging = Hanging()
  hanging.follow(game, isDriving: true, paid: nil, step: 0, isStill: isStill)
  while game.tally.falls < count {
    game.advance(by: 1.0 / 60, input: Input())
    hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: isStill)
  }
  return (hanging, game)
}

/// Driven to the end, so that it stands past the finish.
private func finished(each: (Game, inout Hanging) -> Void = { _, _ in }) -> (hanging: Hanging, game: Game) {
  var game = Game(track: Track(seed: 3))
  var (pilot, hanging) = (Pilot(takingLeft: true), Hanging())
  // Without wind on a clear track the car stays nearer the middle, so it takes the nuts on purpose.
  pilot.isGreedy = true
  hanging.follow(game, isDriving: true, paid: nil, step: 0, isStill: false)
  while !game.isStopped {
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: false)
    each(game, &hanging)
  }
  return (hanging, game)
}

private func camera(_ shape: Float = 0.46) -> Camera {
  var world = World(track: Track(seed: 3))
  return world.frame(Game(track: Track(seed: 3)), step: 0, sun: sun, shape: shape).camera
}

private func camera(_ size: SIMD2<Float>) -> Camera { camera(size.x / size.y) }

private let meshes = Blocks.meshes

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

  init(_ batches: [Batch], from camera: Camera) {
    self.init(batches.flatMap { batch in batch.instances.map { (meshes[batch.mesh], $0) } }, from: camera)
  }

  func overlaps(_ other: Seen) -> Bool { low.x < other.high.x && other.low.x < high.x && low.y < other.high.y && other.low.y < high.y }
}

extension [Batch] {
  /// What is cut in metal, and the nuts it is cut in, without the plates and the thread.
  fileprivate var nuts: [Batch] {
    let first = Blocks.engraved
    return filter { [first + Nut.Piece.times.rawValue, first + Nut.Piece.plain.rawValue, first + Nut.Piece.ceramic.rawValue].contains($0.mesh) || $0.mesh >= first + Nut.Piece.allCases.count }
  }
  /// Where each thing of it is.
  fileprivate func pieces(from camera: Camera) -> [Seen] { flatMap { batch in batch.instances.map { Seen([(meshes[batch.mesh], $0)], from: camera) } } }
  /// The white end of the plug.
  fileprivate var ceramic: [Instance] { filter { $0.mesh == Blocks.engraved + Nut.Piece.ceramic.rawValue }.flatMap(\.instances) }
  fileprivate func count(_ mesh: Int) -> Int { filter { $0.mesh == mesh }.reduce(0) { $0 + $1.instances.count } }
}

extension Hanging {
  /// On a screen, with the thread where that has it.
  fileprivate func on(_ size: SIMD2<Float>) -> Hanging {
    var new = self
    new.aim(at: Stand(size: size).purse(), half: camera(size).half, isLow: Stand.isLow(size))
    return new
  }
  fileprivate func drawn(_ camera: Camera) -> [Batch] { drawn(from: camera, dark: 0) }
}

// MARK: The windsock

private func sock(_ wind: Double, _ clock: Double = 0) -> Batch {
  Sock.hung(from: .zero, ahead: [wind < 0 ? -1 : 1, 0, 0], radius: 0.2, long: 1, wind: wind, clock: clock, dark: 0)
}

/// Pale and dark by turns, so that it is seen without colours.
@Test func theSockHasFourBands() {
  let cloth = sock(4).instances.map(\.colour.xyz).filter { $0 == Palette.rock || $0 == Palette.stone }
  #expect(cloth.reduce(into: [SIMD3<Float>]()) { if $0.last != $1 { $0.append($1) } }.count == 4)
  func light(_ colour: SIMD3<Float>) -> Float { colour.dot([0.2126, 0.7152, 0.0722]) }
  #expect((light(Palette.stone) + 0.05) / (light(Palette.rock) + 0.05) >= 3)
}

/// Without wind it hangs still, however long it is looked at. In wind it moves, and is lifted higher the stronger it is.
@Test func theSockIsStillInDeadCalm() {
  func seen(_ wind: Double, _ clock: Double) -> [Transform] { sock(wind, clock).instances.map(\.transform) }
  #expect(seen(0, 0) == seen(0, 7.3) && seen(5, 0) != seen(5, 7.3))
  func low(_ wind: Double) -> Float { sock(wind).instances.map(\.transform.w.y).min()! }
  #expect(low(0) < low(3) && low(3) < low(7))
}

/// Some of the jumps in a wind that is felt have one, on every kind of track, and the others have none. It stands on the road where the car
/// jumps from, and hangs out from it. The same one is there however often it is asked for, also when more of the track is known.
@Test func socksStandWhereTheWindIsFelt() {
  var (standing, windy) = (0, 0)
  for seed in 1...80 as ClosedRange<UInt64> {
    var track = Track(seed: seed, biome: Biome.allCases[Int(seed) % 6])
    var before: [Int] = []
    while true {
      let game = Game(track: track)
      let all = Sock.platforms(of: game)
      // Where a way leads out of the wind, there is none behind the car any more either.
      #expect(all.starts(with: before.filter { abs(game.wind(from: $0)) >= 1.5 }) && all.allSatisfy { abs(game.wind(from: $0)) >= 1.5 })
      for index in all {
        let (here, wind) = (track.platforms[index], game.wind(from: index))
        let one = Sock.standing(on: here, wind: wind, path: Path(track), clock: 0, dark: 0)
        let middle = Path(track).place([here.centre.x, here.top, here.end - 5])
        let away = one.cloth.instances.map { (($0.transform.w.xyz - middle) * [1, 0, 1]).length }
        #expect(away.min()! > Float(here.size.x) / 2 - 1 && away.last! > away[0], "seed \(seed): \(away)")
      }
      before = all
      guard track.nextChoice != nil else {
        standing += all.count
        windy += track.platforms.indices.count { abs(game.wind(from: $0)) >= 1.5 }
        break
      }
      track = track.taking(.left)
    }
  }
  let share = Double(standing) / Double(windy)
  #expect(share > 0.1 && share < 0.35, "\(share)")
  // None in dead calm, and none when the weather is not windy.
  var calm = Track(seed: 3, weather: .windy)
  calm.winds = calm.winds.map { _ in 0 }
  #expect(Sock.platforms(of: Game(track: calm)).isEmpty)
  #expect(Sock.platforms(of: Game(track: Track(seed: 3, weather: .clear))).isEmpty)
}

// MARK: The spark plug

/// Sooty for a moment after a fall that cost something, also when only nuts are gone, and then white again.
@Test(arguments: [false, true]) func thePlugIsSootyAfterAFall(isStill: Bool) {
  let camera = camera()
  for revs in [1.0, 4] {
    var (hanging, game) = driven(falling: 1, from: revs, isStill: isStill)
    var white: [Bool] = []
    for _ in 0..<180 {
      hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: isStill)
      white += hanging.drawn(camera).ceramic.map { $0.colour.xyz == Palette.stone }
    }
    #expect(white.contains(false) && white.last == true)
    // It changes once from the new one on.
    let first = white.firstIndex(of: false)!
    #expect(white[first...].drop { !$0 }.allSatisfy { $0 })
    #expect(read(hanging.drawn(camera)).hasSuffix(revs == 4 ? "2" : "1"), "\(read(hanging.drawn(camera)))")
    // A fall that costs nothing leaves no soot.
    game = Game(track: Track(seed: 3), upgrades: [.spareWheel: 1])
    hanging = Hanging()
    hanging.follow(game, isDriving: true, paid: nil, step: 0, isStill: isStill)
    while game.tally.falls == 0 {
      game.advance(by: 1.0 / 60, input: Input())
      hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: isStill)
    }
    #expect(hanging.soot == nil)
  }
}

/// A landing right at the edge turns it back to a lower number. It stays on the thread.
@Test func aBadLandingOnlyTurnsThePlug() {
  var (hanging, game) = driven(from: 3)
  game.tally.times = 2.75
  for _ in 0..<60 { hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: false) }
  #expect(hanging.lost == nil && hanging.soot == nil && hanging.times == 2.75 && read(hanging.drawn(camera())).hasSuffix("2.75"))
}

// MARK: Where it is

/// On a phone the island is beside it, from 34 to 66 % of the width.
@Test(arguments: sizes) func itIsInItsCorner(size: SIMD2<Float>) {
  let (hanging, camera) = (driven().hanging.on(size), camera(size))
  let nuts = Seen(hanging.drawn(camera).nuts, from: camera)
  #expect(nuts.low.x > 0.655 && nuts.high.x < 1 && nuts.low.y > 0 && nuts.high.y < 0.5, "\(nuts)")
}

/// All of it makes room before the signs of a choice can be read, and is never in front of them.
@Test(arguments: [sizes[0], [1024, 1366], [1280, 800], [874, 402]]) func nothingHangsInFrontOfTheSigns(size: SIMD2<Float>) {
  let (signs, shape) = (Signs(), size.x / size.y)
  var looks = 0
  var game = Game(track: Track(seed: 1))
  var pilot = Pilot(takingLeft: true)
  var world = World(track: game.track)
  (world.purse, world.isLow) = (Stand(size: size).purse(), Stand.isLow(size))
  let path = Path(game.track)
  while game.status == .driving, game.track.ways.isEmpty {
    for _ in 0..<6 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    guard game.track.ways.isEmpty, let choice = game.track.nextChoice else { continue }
    let left = game.track.platforms[choice.leftPlatform].start - game.car.z
    // Drawn from well before, so that it has the time it has in the game to make room.
    guard left > 12, left < 120 else { continue }
    let frame = world.frame(game, step: 0.1, sun: sun, shape: shape)
    guard left < 60 else { continue }
    let drawn = signs.drawn(game, path: path).signs.flatMap { batch in batch.instances.map { (signs.meshes[batch.mesh], $0) } }
      .filter { ($0.1.transform.w.xyz - path.place(game.car)).length < Float(left) + 30 }
    // The plugs on the road have such an end too.
    for hanging in [frame.batches.nuts.filter { $0.mesh != Blocks.engraved + Nut.Piece.ceramic.rawValue }] {
      let one = Seen(hanging, from: frame.camera)
      let behind = drawn.map { Seen([$0], from: frame.camera) }.filter(one.overlaps)
      #expect(behind.isEmpty, "\(Int(left)) m: \(one.low) \(one.high) \(behind.first.map { "\($0.low) \($0.high)" } ?? "")")
    }
    looks += 1
  }
  #expect(looks > 10)
}

// MARK: The nuts

/// The meshes that `text` is cut with.
private func cut(_ text: String) -> [Int] {
  text.compactMap { Digits.signs.firstIndex(of: $0) }.map { Blocks.engraved + Nut.Piece.allCases.count + $0 * 3 }
}

/// What is cut in the front of a nut, from the left. What is cut in the others is not as deep, or not there.
private func read(_ batches: [Batch]) -> String {
  let first = Blocks.engraved + Nut.Piece.allCases.count
  return batches.filter { $0.mesh >= first && ($0.mesh - first).isMultiple(of: 3) }.map { String(Digits.signs[($0.mesh - first) / 3]) }.joined()
}

/// Any number a run can give is cut whole and inside the front, on both.
@Test func anyNumberHasRoom() {
  for text in ["0", "7", "42", "111", "123", "888", "1234", "1.25", "2.75", "3.5"] {
    let isRevs = text.contains(".")
    let drawn = isRevs ? Nut.times([0: text], at: Transform(), size: 1, dark: 0) : Nut.drawn([0: text], at: Transform(), size: 1, dark: 0)
    #expect(read(drawn) == text)
    let body: Nut.Body = isRevs ? .times : .brass
    let marks = drawn.filter { $0.mesh >= Blocks.engraved + Nut.Piece.allCases.count }
    for one in marks {
      for vertex in meshes[one.mesh].vertices {
        let at = (one.instances[0].transform * SIMD4(vertex.position, 1)).xyz
        #expect(abs(at.x) < body.room.x + 0.01 && abs(at.y) < body.room.y + 0.01 && at.z < -0.4)
      }
    }
  }
}

/// While it turns only one number is read. The last one is gone before the next one is in front.
@Test func onlyOneNumberIsReadAtATime() {
  for step in 0...20 {
    let drawn = Nut.drawn([3: "17", 4: "18"], at: Transform(), size: 1, turn: 3 + Float(step) / 20, goal: 4, dark: 0)
    #expect(["17", "18", ""].contains(read(drawn)), "\(read(drawn))")
  }
  #expect(read(Nut.drawn([3: "17", 4: "18"], at: Transform(), size: 1, turn: 4, goal: 4, dark: 0)) == "18")
}

/// The number is that of the game half a second after the last nut, however many there were, and its front is towards the eye.
@Test func theNumberIsNeverFarBehind() {
  let camera = camera()
  var (changes, last) = (0, 0)
  var since = 0
  _ = finished { game, hanging in
    (changes, since) = game.tally.earned == last ? (changes, since + 1) : (changes + 1, 0)
    last = game.tally.earned
    #expect(hanging.count == last)
    guard since == 30 else { return }
    let drawn = hanging.drawn(camera)
    #expect(read(drawn).hasPrefix("\(last)"), "\(read(drawn)) for \(last)")
  }
  #expect(changes > 1)
}

/// The black one that a fall takes falls from where it was seen on the thread, bounces on the road, never goes into it or the car, and is left
/// behind. Also on a wide screen, where the thread hangs out past the road. With Reduce Motion it is only gone.
@Test(arguments: sizes + [[1180, 820]]) func whatAFallTakesIsLeftBehind(size: SIMD2<Float>) throws {
  let track = try #require((1...40 as ClosedRange<UInt64>).lazy.map { Track(seed: $0, trait: nil) }.first { track in
    track.pickups.first { $0.kind == .times }.map { $0.place.z < 150 } ?? false
  })
  for isStill in [false, true] {
    var (game, world, pilot) = (Game(track: track), World(track: track), Pilot(takingLeft: true))
    pilot.isGreedy = true
    world.isStill = isStill
    (world.purse, world.isLow) = (Stand(size: size).purse(), Stand.isLow(size))
    func next(_ input: Input) -> (loose: Hanging.Loose?, at: SIMD2<Float>?) {
      game.advance(by: 1.0 / 60, input: input)
      let frame = world.frame(game, step: 1.0 / 60, sun: sun, shape: size.x / size.y)
      let loose = world.loose
      return (loose, loose.map { Around.View(frame.camera, size: size).point(Path(track).place($0.place)) })
    }
    while game.tally.times <= 1 { _ = next(pilot.input(for: game)) }
    for _ in 0..<40 { _ = next(pilot.input(for: game)) }
    while game.tally.falls == 0 { _ = next(Input(steer: 1)) }
    var way: [(loose: Hanging.Loose, at: SIMD2<Float>, under: Double?, car: SIMD3<Double>)] = []
    for _ in 0..<300 {
      let (loose, at) = next(pilot.input(for: game))
      guard let loose, let at else { continue }
      let under = track.platforms.first { abs(loose.place.x - $0.centre.x) < $0.size.x / 2 && loose.place.z > $0.start && loose.place.z < $0.end }
      way.append((loose, at, under?.top, game.car))
    }
    guard !isStill else { #expect(way.isEmpty); continue }
    let first = try #require(way.first)
    // Right below the thread, which is at the right, away from the road ahead.
    #expect(abs(first.at.x - (world.purse.x + 1) / 2 * size.x) < 30 && first.at.y > 0 && first.at.y < size.y / 2, "\(size) \(first.at)")
    #expect(way.allSatisfy { $0.at.x > size.x * 0.6 || $0.loose.place.z < game.car.z }, "\(size)")
    #expect(way.allSatisfy { one in one.under.map { one.loose.place.y - one.loose.low > $0 - 0.001 } ?? true })
    let touch = try #require(way.first { $0.loose.speed.y > 1 }, "\(size) \(first.loose.place)")
    #expect(touch.under != nil)
    #expect(zip(way, way.dropFirst()).allSatisfy { abs($1.loose.tip - $0.loose.tip) < 0.25 })
    for one in way where size.x > size.y && abs(one.loose.place.z - one.car.z) < 2.2 {
      #expect(one.loose.place.x - one.car.x > 1 + one.loose.size / 2, "\(size) \(one.loose.place)")
    }
    // It is gone in the end, and not while it is seen.
    #expect(world.loose == nil && way.count > 30 && way.count < 299, "\(way.count)")
  }
}

/// It lands right inside the edge of the road, also from a jump, and falls past one that has no room for it beside the car.
@Test(arguments: [8, 5, 4, 1.6], [-6, 0, 9.0]) func thePlugNeverGoesIntoTheCar(wide: Double, up: Double) {
  let (road, car) = (Box(centre: [0, -0.5, 50], size: [wide, 1, 200]), SIMD3(0, 1.0, 0))
  var loose = Hanging.Loose(words: "1.25", size: 0.9, place: [5, 4, 0], speed: [0, up, 12])
  loose.comeIn(over: [road], from: car)
  var hasLanded = false
  for _ in 0..<90 {
    loose.fall(on: [road], step: 1.0 / 60)
    #expect(loose.place.x - loose.size / 2 > car.x + 1)
    if loose.speed.y > 1, loose.speed.x == 0, loose.place.y < 2, !hasLanded {
      hasLanded = true
      #expect(abs(loose.place.x - (wide / 2 - loose.size)) < 0.2, "\(loose.place)")
    }
  }
  #expect(hasLanded == (wide >= 5), "\(loose.place)")
}

/// A fall takes the plug off the end of the thread, and one with lower revs comes on. All of it then rests.
@Test func aFallTakesThePlugOff() throws {
  let camera = camera()
  // The first plug is well before the end, so that there is a gap left to fall into.
  let track = try #require((1...40 as ClosedRange<UInt64>).lazy.map { Track(seed: $0, trait: nil) }.first { track in
    track.pickups.first { $0.kind == .times }.map { $0.place.z < 150 } ?? false
  })
  var game = Game(track: track)
  var (pilot, hanging) = (Pilot(takingLeft: true), Hanging())
  pilot.isGreedy = true
  func next(_ input: Input) {
    game.advance(by: 1.0 / 60, input: input)
    hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: false)
  }
  while game.tally.times <= 1, game.status == .driving { next(pilot.input(for: game)) }
  #expect(hanging.flight != nil && hanging.times == 1)
  for _ in 0..<20 { next(pilot.input(for: game)) }
  #expect(hanging.flight == nil && hanging.times == game.tally.times)
  let falls = game.tally.falls
  while game.tally.falls == falls, game.status == .driving { next(Input()) }
  #expect(game.tally.falls > falls)
  #expect(hanging.lost != nil && hanging.times == game.tally.times)
  let still = game
  for _ in 0..<180 { hanging.follow(still, isDriving: true, paid: nil, step: 1.0 / 60, isStill: false) }
  #expect(hanging.lost == nil && read(hanging.drawn(camera)).hasSuffix("1") && hanging.soot == nil)
  let before = hanging.drawn(camera).nuts.flatMap(\.instances).map(\.transform.w)
  hanging.follow(still, isDriving: true, paid: nil, step: 0.5, isStill: false)
  let after = hanging.drawn(camera).nuts.flatMap(\.instances).map(\.transform.w)
  #expect(zip(before, after).allSatisfy { ($0 - $1).xyz.length < 0.001 })
}

/// At the finish they are counted from what the track gave to what the revs make of it, and then they go.
@Test func theFinishCountsWhatWasPaid() {
  let camera = camera()
  var (hanging, game) = finished()
  var counts: [Int] = []
  var began: Double?
  for step in 0..<240 where !hanging.isPaid {
    hanging.follow(game, isDriving: true, paid: (13, 26), step: 1.0 / 60, isStill: false)
    if began == nil, hanging.paying ?? -1 >= 0 { began = Double(step) / 60 }
    if counts.last != hanging.count { counts.append(hanging.count) }
    if hanging.paying.map({ $0 > 1 && $0 < 1.1 }) ?? false { #expect(read(hanging.drawn(camera)).hasPrefix("26")) }
  }
  #expect(abs((began ?? 0) - Hanging.wait) < 0.05)
  #expect(counts.contains(13) && counts.last == 26 && counts == counts.sorted() && hanging.isPaid)
  // With Reduce Motion the sum is there, and nothing turns.
  hanging = Hanging()
  hanging.follow(game, isDriving: true, paid: nil, step: 0, isStill: true)
  for _ in 0..<60 { hanging.follow(game, isDriving: true, paid: (13, 26), step: 1.0 / 60, isStill: true) }
  #expect(hanging.count == 26 && !hanging.isPaid && read(hanging.drawn(camera)).hasPrefix("26"))
  for _ in 0..<30 { hanging.follow(game, isDriving: true, paid: (13, 26), step: 1.0 / 60, isStill: true) }
  #expect(hanging.isPaid)
  // And then only the nut is there, where the workshop has it.
  hanging.follow(game, isDriving: false, hasPlace: true, paid: (13, 26), step: 1.0 / 60, isStill: true)
  let drawn = hanging.drawn(camera)
  #expect(brass(drawn, from: camera, on: sizes[0]).count == 1 && !drawn.contains { $0.mesh == Blocks.engraved + Nut.Piece.screw.rawValue })
}

/// Where the middle of the brass nut is, in points from the top left, and how large it is.
private func brass(_ batches: [Batch], from camera: Camera, on size: SIMD2<Float>) -> [(at: SIMD2<Float>, wide: Float)] {
  batches.filter { $0.mesh == Blocks.engraved + Nut.Piece.brass.rawValue }.flatMap(\.instances).map { one in
    let at = camera.matrix * one.transform.w
    let place = SIMD2(at.x, at.y) / at.w
    return ([(place.x + 1) / 2 * size.x, (1 - place.y) / 2 * size.y], one.transform.x.xyz.length / at.w / camera.half.y * size.y / 2)
  }
}

/// It is at the very bottom with no nuts, right on the black one, and at the top with all there are. In between it is as far up as the number
/// is of the most, and it goes there without a jerk.
@Test(arguments: [false, true]) func theNutIsAsHighAsTheNumberIsOfTheMost(isStill: Bool) {
  let (size, track) = (sizes[0], nutty)
  let camera = camera(size)
  let game = Game(track: track)
  var hanging = Hanging().on(size)
  func down() -> Float { brass(hanging.drawn(camera), from: camera, on: size)[0].at.y }
  hanging.follow(game, isDriving: true, paid: nil, step: 0, isStill: isStill)
  let (most, lowest) = (game.mostNuts, down())
  #expect(most > 4)
  var downs: [Float] = []
  for nuts in 0...most {
    var game = game
    game.give(nuts)
    var last = down()
    for _ in 0..<90 {
      hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: isStill)
      if !isStill { #expect(abs(down() - last) < 4) }
      last = down()
    }
    downs.append(last)
  }
  let long = lowest - downs[most]
  #expect(abs(downs[0] - lowest) < 0.5 && long > (isStill ? 15 : 40), "\(downs)")
  for (nuts, down) in downs.enumerated() { #expect(abs((lowest - down) / long - Float(nuts) / Float(most)) < 0.02, "\(nuts) of \(most)") }
  // More than there is cannot be, and it would not go past the top.
  var more = game
  more.give(3 * most)
  for _ in 0..<90 { hanging.follow(more, isDriving: true, paid: nil, step: 1.0 / 60, isStill: isStill) }
  #expect(abs(down() - downs[most]) < 1)
  // And down again with the number.
  for _ in 0..<120 { hanging.follow(game, isDriving: true, paid: nil, step: 1.0 / 60, isStill: isStill) }
  #expect(abs(down() - lowest) < 0.5)
}

/// From the first frame of the track until the workshop is left there is one brass nut and never two or none. It hangs right above its place,
/// goes up when the black one pushes it, and then down, off the end and straight to where the workshop has it.
@Test(arguments: sizes + [[1180, 820]]) func theNutFallsStraightToItsPlaceInTheWorkshop(size: SIMD2<Float>) throws {
  let track = Track(seed: 3)
  let stand = Stand(size: size)
  var (game, world, pilot) = (Game(track: track), World(track: track), Pilot(takingLeft: true))
  (world.purse, world.isLow) = (stand.purse(), Stand.isLow(size))
  let place = SIMD2((world.purse.x + 1) / 2 * size.x, (1 - world.purse.y) / 2 * size.y)
  #expect(place.x > 0 && place.x < size.x - Stand.nut / 2 && place.y < size.y - Stand.nut / 2)
  // On the edge of the stone.
  #expect(abs(place.y - stand.edge) < 30)
  func next(_ shot: Shot) throws -> (at: SIMD2<Float>, wide: Float) {
    let frame = world.frame(game, step: 1.0 / 60, sun: sun, shape: size.x / size.y, shot: shot, bench: Bench(stand: stand))
    let nuts = brass(frame.batches, from: frame.camera, on: size)
    #expect(nuts.count == 1)
    return try #require(nuts.first)
  }
  while !game.isStopped {
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    _ = try next(.driving)
  }
  let before = try next(.driving)
  // The car can still sway a little.
  #expect(abs(before.at.x - place.x) < 3)
  world.paid = (13, 26)
  world.isPageOpen = false
  var way: [(at: SIMD2<Float>, wide: Float)] = []
  while !world.isPaid { way.append(try next(.driving)) }
  // The page is slow, and the nut waits on the thread for as long as that takes.
  for _ in 0..<150 { way.append(try next(.workshop)) }
  let waits = way[way.count - 1]
  #expect((way[way.count - 60].at - waits.at).length < 1 && place.y - waits.at.y > 40 && waits.wide > way[0].wide - 1, "\(waits)")
  // On an iPhone on its side it is let go from high up, or it would not be seen to fall.
  if Stand.isLow(size) { #expect(place.y - waits.at.y > 0.4 * size.y, "\(waits)") }
  world.isPageOpen = true
  var hits: [Double] = []
  for _ in 0..<120 {
    way.append(try next(.workshop))
    if let hit = world.nutHit { hits.append(hit) }
  }
  let top = way.indices.min { way[$0].at.y < way[$1].at.y }!
  #expect(way[top].at.y < before.at.y - 10, "\(way[top]) from \(before)")
  for (one, two) in zip(way[...top], way[...top].dropFirst()) { #expect(two.at.y < one.at.y + 3) }
  // It hits hard once, and then less each time.
  #expect(hits.first == 1 && hits.count > 1 && hits.dropFirst().allSatisfy { $0 < 0.5 }, "\(hits)")
  // Never to the side.
  for one in way { #expect(abs(one.at.x - place.x) < 3, "\(one)") }
  // It is there for as long as that is seen.
  for _ in 0..<60 { #expect((try next(.workshop).at - place).length < 1) }
  // The page tells where it is, and that is only further down.
  world.purse = stand.purse(down: place.y + 20)
  let lower = try next(.workshop).at - place
  #expect(abs(lower.x) < 1 && abs(lower.y - 20) < 1, "\(lower)")
}

/// An iPhone pulls the nut down as hard on its side as upright, in points, and the other screens as before.
@Test func theNutFallsAsHardHoweverThePhoneIsHeld() {
  func pull(_ size: SIMD2<Float>) -> Float { Hanging.Layout(half: size / 2, nut: 0.8, isAside: 0, isLow: Stand.isLow(size)).upright }
  #expect(pull([874, 402]) == pull([402, 874]) && pull([667, 375]) == pull([375, 667]))
  // A wide window on a Mac is none.
  for size in sizes + [[1920, 800], [1920, 480]] where !Stand.isLow(size) { #expect(pull(size) == Hanging.Layout.size(size / 2)) }
}

/// What is on the page lets the nut go, whenever it comes: the first frame of it is the first frame that the nut falls.
@Test(arguments: [0.0, 0.4, 1.2, 3]) func theNutIsLetGoByThePage(after: Double) throws {
  let camera = camera()
  var (hanging, game) = finished()
  while !hanging.isPaid { hanging.follow(game, isDriving: true, paid: (13, 26), step: 1.0 / 60, isStill: false) }
  func next(isOpen: Bool) throws -> SIMD2<Float> {
    hanging.follow(game, isDriving: false, hasPlace: true, isOpen: isOpen, paid: (13, 26), step: 1.0 / 60, isStill: false)
    hanging.aim(at: Stand.phone.purse(), half: camera.half)
    return try #require(brass(hanging.drawn(camera), from: camera, on: sizes[0]).first).at
  }
  var last = SIMD2<Float>.zero
  for _ in 0..<Int(after * 60) { last = try next(isOpen: false) }
  let end = try next(isOpen: false)
  if after > World.pageComes { #expect((end - last).length < 0.5) }
  var frames = 0
  while hanging.hit == nil, frames < 100 { (_, frames) = (try next(isOpen: true), frames + 1) }
  // What is left of the thread takes no longer than an eighth of a second.
  #expect(Double(frames) / 60 < 0.62, "\(frames)")
}

/// A stiff body: it falls as fast as the height gives, touches with an edge and never goes through the ground, loses what it has of speed
/// each time, and ends standing on a side, right in its place, from any height a screen has.
@Test(arguments: [2.0, 3.6, 5.5, 9, 12, 14, 17, 19, 23, 32]) func theNutHitsTheGroundAsAStiffBody(height: Double) {
  for pull in [80.0, 140, 170, 190, 230] {
    let tumble = Tumble(from: height, pull: pull)
    let times = stride(from: 0.0, through: tumble.lasts + 0.1, by: 1.0 / 480)
    let poses = times.map { tumble.pose(at: $0) }
    #expect(abs(tumble.falls - (2 * height / pull).squareRoot()) < 0.03)
    #expect(poses.allSatisfy { Tumble.clearance($0) > -0.02 }, "\(poses.map(Tumble.clearance).min()!)")
    #expect(abs(Tumble.clearance(tumble.pose(at: tumble.falls))) < 0.03)
    // Not flat when it touches, and not thrown around after.
    let touch = abs(tumble.pose(at: tumble.falls).tip - .pi / 2)
    #expect(touch > 0.35 && touch < 0.55)
    #expect(zip(times, poses).allSatisfy { $0 < tumble.falls || abs($1.tip - .pi / 2) < 0.7 })
    let up = zip(times, poses).filter { $0.0 > tumble.falls }.map(\.1.up).max()!
    #expect(up > 0.05 && up < 0.25 * height, "\(up) of \(height)")
    // It turns, tips and slides without a jump.
    for (one, two) in zip(poses, poses.dropFirst()) {
      #expect(abs(one.tip - two.tip) < 0.1 && abs(one.ahead - two.ahead) < 0.06 && abs(one.up - two.up) < 1.1 * (2 * pull * height).squareRoot() / 480 + 0.01)
    }
    let last = poses.last!
    #expect(abs(last.up) < 1e-6 && abs(last.tip - .pi / 2) < 1e-6 && abs(last.ahead) < 1e-6)
    #expect(tumble.hits.count > 1 && tumble.hits[0].force == 1 && tumble.lasts - tumble.falls < 0.8 && tumble.lasts - tumble.falls > 0.1, "\(height) \(pull) \(tumble.lasts - tumble.falls) \(tumble.hits)")
  }
}

/// A touch does not wait for the count. The same nut goes on down to its place, with what was paid in it.
@Test func aTouchDoesNotTakeTheNutAway() throws {
  let camera = camera()
  for wait in [0.1, 0.8, 1.2, 1.6, 2.0, 2.8] {
    var (hanging, game) = finished()
    for _ in 0..<Int(wait * 60) { hanging.follow(game, isDriving: true, paid: (13, 26), step: 1.0 / 60, isStill: false) }
    var last = try #require(brass(hanging.drawn(camera), from: camera, on: sizes[0]).first).at
    for step in 0..<200 {
      hanging.follow(game, isDriving: false, hasPlace: true, isOpen: step > 40, paid: (13, 26), step: 1.0 / 60, isStill: false)
      hanging.aim(at: Stand.phone.purse(), half: camera.half)
      let nuts = brass(hanging.drawn(camera), from: camera, on: sizes[0])
      #expect(nuts.count == 1 && (nuts[0].at - last).length < 90, "\(wait)")
      last = nuts[0].at
    }
    let place = Stand.phone.purse()
    #expect(abs(last.x - (place.x + 1) / 2 * 402) < 1.5 && abs(last.y - (1 - place.y) / 2 * 874) < 1.5)
  }
}

/// The black one goes on from where it is when it comes off the end, also when a touch took the time from the count.
@Test(arguments: [0.1, 0.8, 1.2, 2]) func theBlackOneComesOffWhereItIs(wait: Double) {
  let size = SIMD2<Float>(667, 375)
  let camera = camera(size)
  var (hanging, game) = finished()
  for _ in 0..<Int(wait * 60) { hanging.follow(game, isDriving: true, paid: (13, 26), step: 1.0 / 60, isStill: false) }
  var way: [Float] = []
  for _ in 0..<120 {
    hanging.follow(game, isDriving: false, hasPlace: true, paid: (13, 26), step: 1.0 / 60, isStill: false)
    if let white = hanging.on(size).drawn(camera).ceramic.first { way.append(Around.View(camera, size: size).point(white.transform.w.xyz).y) }
  }
  let steps = zip(way, way.dropFirst()).map { $1 - $0 }
  #expect(zip(steps, steps.dropFirst()).allSatisfy { abs($1 - $0) < 12 }, "\(steps)")
}

/// The nut while it falls from the thread, `frames` after it was let go.
private func falling(_ frames: Int) -> (hanging: Hanging, game: Game) {
  var (hanging, game) = finished()
  while !hanging.isPaid { hanging.follow(game, isDriving: true, paid: (13, 26), step: 1.0 / 60, isStill: false) }
  var fell = 0
  while fell < frames {
    hanging.follow(game, isDriving: false, hasPlace: true, paid: (13, 26), step: 1.0 / 60, isStill: false)
    hanging.aim(at: Stand.phone.purse(), half: camera().half)
    if hanging.fall(on: camera().half) != nil { fell += 1 }
  }
  return (hanging, game)
}

/// It goes on down to where its place is when the phone has turned, and is not moved at the end.
@Test(arguments: [2, 8, 16, 24]) func theNutFallsToItsNewPlaceWhenThePhoneTurns(after: Int) throws {
  var (hanging, game) = falling(after)
  let size = SIMD2<Float>(874, 402)
  let (camera, purse) = (camera(size), Stand(size: size).purse())
  let place = SIMD2((purse.x + 1) / 2 * size.x, (1 - purse.y) / 2 * size.y)
  var way: [SIMD2<Float>] = []
  for _ in 0..<120 {
    hanging.follow(game, isDriving: false, hasPlace: true, paid: (13, 26), step: 1.0 / 60, isStill: false)
    hanging.aim(at: purse, half: camera.half)
    way.append(try #require(brass(hanging.drawn(camera), from: camera, on: size).first).at)
  }
  for (one, two) in zip(way, way.dropFirst()) { #expect((two - one).length < 60, "\(one) \(two)") }
  for one in way { #expect(abs(one.x - place.x) < 3, "\(one)") }
  #expect((way[119] - place).length < 1)
}

/// The settings are opened while it falls. It goes out from where it is, and never to its place first.
@Test(arguments: [2, 8, 16, 24]) func theNutGoesOutFromWhereItFalls(after: Int) throws {
  var (hanging, game) = falling(after)
  let camera = camera()
  func now() -> (at: SIMD2<Float>, wide: Float)? { brass(hanging.drawn(camera), from: camera, on: sizes[0]).first }
  var (last, frames) = (try #require(now()), 0)
  while true {
    hanging.follow(game, isDriving: false, hasPlace: false, paid: (13, 26), step: 1.0 / 60, isStill: false)
    hanging.aim(at: Stand.phone.purse(), half: camera.half)
    guard hanging.isInWorkshop, let one = now() else { break }
    #expect((one.at - last.at).length < 160 && abs(one.wide - last.wide) < 12, "\(last) \(one)")
    (last, frames) = (one, frames + 1)
  }
  #expect(frames > 5 && frames < 14 && last.at.y > 700, "\(frames) \(last)")
}

/// It comes in with the page when it is not from the road, and goes out with it. With Reduce Motion it is there or not.
@Test(arguments: [false, true]) func theNutComesAndGoesWithThePage(isStill: Bool) {
  let game = Game(track: Track(seed: 3))
  for size in [sizes[0], sizes[2]] {
    let camera = camera(size)
    var hanging = Hanging().on(size)
    func seen(_ frames: Int, hasPlace: Bool) -> [SIMD2<Float>] {
      (0..<frames).compactMap { _ in
        hanging.follow(game, isDriving: false, hasPlace: hasPlace, paid: nil, step: 1.0 / 60, isStill: isStill)
        return hanging.isInWorkshop ? brass(hanging.drawn(camera), from: camera, on: size).first?.at : nil
      }
    }
    let come = seen(40, hasPlace: true)
    #expect(isStill ? come[0] == come[39] : (come[0] - come[39]).length > 20)
    #expect(come.suffix(5).allSatisfy { ($0 - come[39]).length < 0.1 })
    let gone = seen(40, hasPlace: false)
    #expect(isStill ? gone.isEmpty : gone.count > 5 && gone.count < 14)
    #expect(!hanging.isInWorkshop)
  }
}

// MARK: The digits

/// Each has the holes it must have, no part of a wall goes past another, and the corners are not cut off.
@Test func theDigitsAreClean() {
  let holes: [Character: Int] = ["0": 1, "6": 1, "8": 2, "9": 1]
  for (index, sign) in Digits.signs.enumerated() {
    let outlines = Digits.outlines(of: sign)
    #expect(outlines.count == 1 + (holes[sign] ?? 0), "\(sign) has \(outlines.count)")
    let (top, walls, floor) = (Digits.meshes[index * 3], Digits.meshes[index * 3 + 1], Digits.meshes[index * 3 + 2])
    func area(_ mesh: Mesh) -> Float {
      stride(from: 0, to: mesh.indices.count, by: 3).reduce(0) { sum, at in
        let c = (0..<3).map { mesh.vertices[Int(mesh.indices[at + $0])].position }
        return sum + abs((c[1].x - c[0].x) * (c[2].y - c[0].y) - (c[1].y - c[0].y) * (c[2].x - c[0].x)) / 2
      }
    }
    // Together they cover the tile once.
    let tile = (Digits.width(sign) + Digits.gap) * (1 + 2 * Digits.margin)
    #expect(abs(area(top) + area(walls) + area(floor) - tile) < 0.003, "\(sign): \(area(top) + area(walls) + area(floor)) of \(tile)")
    #expect(top.triangles + walls.triangles + floor.triangles < 1200, "\(sign)")
  }
  // A dot has four corners, and so has each end of a line.
  #expect(Digits.outlines(of: ".")[0].count == 4)
}
