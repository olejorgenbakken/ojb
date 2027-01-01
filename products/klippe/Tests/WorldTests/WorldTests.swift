import Foundation
import Driving
import Shapes
import Sky
import Testing

@testable import World

/// What the car and the camera are at, without the rest of the world.
struct Scene {
  var path: Path
  var game: Game
  var camera = Camera()
  var clock = 0.0

  init(seed: UInt64) {
    let track = Track(seed: seed)
    path = Path(track)
    game = Game(track: track)
  }

  mutating func advance(_ input: Input, by step: Double = 1.0 / 60) -> Moment {
    let ways = game.track.ways.count
    game.advance(by: step, input: input)
    if ways != game.track.ways.count { path = Path(game.track) }
    clock += step
    camera.follow(game, on: path, step: step, shape: 0.48)
    return Moment(game: game, path: path, clock: clock, step: step, camera: camera, dark: 1)
  }
}

extension Frame {
  /// How much is sent to the graphics processor, and how many triangles of it are in the picture.
  var heaviness: (instances: Int, triangles: Int) {
    drawn(ShadowView(self)).reduce((0, 0)) { ($0.0 + $1.instances.count, $0.1 + ($1.instances.count - $1.seen) * World.meshes[$1.mesh].triangles) }
  }
}

/// Drives a whole track and looks at every tenth frame.
@Test(arguments: (Biome.allCases + Biome.coming).map { ($0, UInt64($0.title.count)) } + [5, 21, 26, 31].map { (.forest, $0) })
func everyFrameCanBeDrawn(biome: Biome, seed: UInt64) {
  let track = Track(seed: seed, biome: biome)
  var game = Game(track: track)
  var pilot = Pilot(takingLeft: seed % 2 == 0)
  var world = World(track: track)
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = 20
  for mesh in World.meshes {
    #expect(mesh.indices.count % 3 == 0)
    #expect(mesh.indices.allSatisfy { $0 < mesh.vertices.count })
    #expect(mesh.vertices.allSatisfy { $0.position.sum().isFinite && abs($0.normal.length - 1) < 0.01 })
  }
  while game.status == .driving {
    for _ in 0..<10 { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    let frame = world.frame(game, step: 1.0 / 6, sun: sun, shape: 0.48)
    for batch in frame.batches { #expect(batch.instances.allSatisfy { ($0.transform.w + $0.look).sum().isFinite }) }
    // Of what is in the picture or has its shadow there. The buffer has room for three of the forest, which has most. Of seeds 1 to 36, 21 has the most triangles and 5 the most instances.
    #expect(frame.heaviness.instances <= (biome == .forest ? 5200 : 4000))
    #expect(frame.heaviness.triangles <= (biome == .forest ? 130_000 : 75_000))
  }
}

/// On one of twelve tracks at sea and nowhere else, and then the road points at it for a while.
@Test func theBigOneIsSeldomAndSeen() {
  let big = (1...1200 as ClosedRange<UInt64>).filter { Track(seed: $0, biome: .sea).hasBigOne }
  #expect((75...130).contains(big.count))
  #expect(!Track(seed: big[0], biome: .desert).hasBigOne)
  for seed in big.prefix(12) {
    let track = Track(seed: seed, biome: .sea)
    let whole = track.taking(.left)
    // It stays where it was when more of the track is made.
    let places = [track, whole].map { track -> [SIMD3<Double>] in
      let rock = Blocks(track: track, path: Path(track)).sides[track.biome]!.rocks[0]
      return rock.still.filter { $0.mesh == Scenery.mountain.mesh }.map { [$0.z, Double($0.block.transform.w.x), Double($0.block.transform.w.z)] }
    }
    #expect(places[0].count == 8 && places[0] == places[1], "seed \(seed)")
  }
}

/// From the last platform, with nothing close to the road in front of them.
@Test(arguments: Biome.allCases)
func theNextPlacesStandBehindTheFinish(biome: Biome) throws {
  var track = Track(seed: 4, biome: biome)
  track.horizon = Biome.allCases.filter { $0 != biome }
  while track.nextChoice != nil { track = track.taking(.left) }
  let still = Blocks(track: track, path: Path(track)).sides[track.biome]!.rocks[0].still
  let afar = still.filter { $0.z > track.length + Horizon.from }
  #expect(afar.count > 50)
  if biome.setting.isClose {
    #expect(!still.contains { ($0.z > track.length + Horizon.opens + 30) && $0.z < track.length + Horizon.from })
  }
  var game = Game(track: track)
  game.place(on: track.platforms.count - 1)
  var world = World(track: track)
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = 20
  let frame = world.frame(game, step: 0, sun: sun, shape: 0.48)
  #expect(frame.heaviness.triangles <= 100_000)
  let drawn = frame.batches.flatMap(\.instances).map(\.transform)
  // The hills do not lean in the wind either.
  let isDrawn = afar.allSatisfy { drawn.contains($0.block.transform) }
  #expect(isDrawn)
}

/// Also when the car is held against the side of a bend, where the view turns away from it.
@Test(arguments: [-1, 0, 1] as [Double])
func theSledStaysInThePicture(steer: Double) {
  for seed in 1...8 as ClosedRange<UInt64> {
    var scene = Scene(seed: seed)
    let track = scene.game.track
    var pilot = Pilot(takingLeft: true)
    while scene.game.status == .driving {
      var input = pilot.input(for: scene.game)
      let car = scene.game.car
      // Only so far that there is time to get back before the jump.
      let isInBend = scene.game.track.bends.contains { $0.start < car.z && car.z < $0.end }
      if steer != 0, isInBend { input.steer = steer }
      let moment = scene.advance(input)
      // A fall may leave the picture for a moment.
      guard moment.game.isOnPlatform, moment.game.speed > 5 else { continue }
      let seen = moment.camera.matrix * SIMD4(moment.path.place(moment.game.car), 1)
      #expect(abs(seen.x / seen.w) < 0.8 && abs(seen.y / seen.w) < 0.98, "seed \(seed), z \(car.z)")
    }
  }
}

/// It looks the same however often it has fallen.
@Test func changesAreSeenOnTheCarAndFallsAreNot() {
  let track = Track(seed: 1, daytime: .evening)
  func drawn(_ game: Game, isOnlyCar: Bool = false) -> [Instance] {
    var world = World(track: track)
    let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
    let batches = world.frame(game, step: 0, sun: sun, shape: 0.48).batches
    return batches.filter { !isOnlyCar || Blocks.ofCar.contains($0.mesh) }.flatMap(\.instances)
  }
  let whole = drawn(Game(track: track))
  for change in Change.allCases {
    #expect(drawn(Game(track: track, changes: [change])) != whole)
  }
  var fallen = Game(track: track, nuts: 9)
  while fallen.tally.falls == 0 { fallen.advance(by: 1.0 / 60, input: Input()) }
  fallen.stand(on: track.before)
  fallen.put(at: Game(track: track).car)
  #expect(drawn(fallen, isOnlyCar: true) == drawn(Game(track: track), isOnlyCar: true))
}

/// From the ground and up through all that touches: what is not reached floats.
private func floating(_ solids: [Rock.Solid]) -> [Rock.Solid] {
  let sorted = solids.sorted { $0.low.z < $1.low.z }
  let longest = sorted.map { $0.high.z - $0.low.z }.max() ?? 0
  var isHeld = sorted.map(\.isGround)
  var next = sorted.indices.filter { isHeld[$0] }
  while let from = next.popLast() {
    let one = sorted[from]
    // The first that could reach back to it.
    var (low, high) = (0, sorted.count)
    while low < high {
      let middle = (low + high) / 2
      if sorted[middle].low.z < one.low.z - longest - 0.01 { low = middle + 1 } else { high = middle }
    }
    for index in low..<sorted.count {
      let two = sorted[index]
      if two.low.z > one.high.z + 0.01 { break }
      guard !isHeld[index], one.low.x <= two.high.x + 0.01, two.low.x <= one.high.x + 0.01,
        one.low.y <= two.high.y + 0.01, two.low.y <= one.high.y + 0.01, one.low.z <= two.high.z + 0.01
      else { continue }
      isHeld[index] = true
      next.append(index)
    }
  }
  return sorted.indices.filter { !isHeld[$0] }.map { sorted[$0] }
}

/// The whole track of a seed and some of the choices, and what is drawn before each of them.
private func tracks(_ seed: UInt64, _ biome: Biome) -> [Track] {
  let start = Track(seed: seed, biome: biome)
  // The hard way wherever there is one, for half of them.
  let sides: [Side] = seed % 3 == 0 ? [.left, .right, .left] : seed % 3 == 1 ? [.right, .right, .left] : [.left, .left, .right]
  return sides.reduce(into: [start]) { tracks, side in
    guard let choice = tracks.last!.nextChoice else { return }
    tracks.append(tracks.last!.taking(seed % 2 == 0 && choice.middlePlatform != nil ? .middle : side))
  }
}

@Test(arguments: Biome.allCases + Biome.coming) func nothingFloats(biome: Biome) {
  for seed in UInt64(1)...6 {
    for track in tracks(seed, biome) {
      let blocks = Blocks(track: track, path: Path(track))
      for rock in blocks.sides[track.biome]!.rocks { #expect(floating(rock.solids).isEmpty, "seed \(seed)") }
      // Each platform of the rules has rock or a bridge under all of it.
      for platform in track.platforms {
        let under = blocks.sides[track.biome]!.rocks[0].solids.filter {
          !$0.isGround && abs($0.high.y - platform.top) < 0.01
            && $0.low.x <= platform.centre.x - platform.size.x / 2 + 0.01
            && $0.high.x >= platform.centre.x + platform.size.x / 2 - 0.01
            && $0.high.z > platform.start && $0.low.z < platform.end
        }
        // What is seen is what is hit, so it is not a bit larger either. The ledge is over the end of the last one.
        let end = platform.end - (track.after?.edge.z == platform.end ? Ledge.deep : 0)
        #expect(under.allSatisfy { abs($0.high.x - $0.low.x - platform.size.x) < 0.001 }, "seed \(seed)")
        #expect(under.map(\.low.z).min() == platform.start && under.map(\.high.z).max() == end, "seed \(seed)")
        for z in stride(from: platform.start + 0.1, to: end, by: 1) {
          let isThere = under.contains { $0.low.z <= z && $0.high.z >= z }
          #expect(isThere, "seed \(seed), z \(z)")
        }
      }
    }
  }
}

/// It is held up as all other road is, and what holds the road above it leaves room for the car.
@Test(arguments: Biome.allCases + Biome.coming)
func theRoadBelowIsHeldAndOpen(biome: Biome) throws {
  for seed in 1...200 as ClosedRange<UInt64> {
    let track = Track(seed: seed, biome: biome, difficulty: 0.5).taking(.left)
    guard let last = track.below.last else { continue }
    let blocks = Blocks(track: track, path: Path(track))
    let near = blocks.sides[track.biome]!.rocks[0].solids.filter { $0.isGround || $0.high.z > track.below[0].start - 20 && $0.low.z < last.end + 60 }
    #expect(floating(blocks.sides[track.biome]!.rocks[0].solids).isEmpty, "seed \(seed)")
    for low in track.below {
      #expect(near.contains { abs($0.high.y - low.top) < 0.01 && abs($0.high.x - $0.low.x - low.size.x) < 0.01 })
      let isBlocked = near.contains { solid in
        guard solid.high.y > low.top + 0.1, solid.low.y < low.top + 2, solid.high.y - solid.low.y > 1.1 else { return false }
        // A mountain narrows down to its top, so it is only as wide as it is at the height of the road.
        let share = biome == .peaks && solid.high.y - solid.low.y > 12 ? (solid.high.y - low.top) / (solid.high.y - solid.low.y) : 1
        let (middle, half) = ((solid.low + solid.high) / 2, (solid.high - solid.low) / 2 * share)
        return abs(middle.x - low.centre.x) < half.x + low.size.x / 2 - 1 && middle.z - half.z < low.end && middle.z + half.z > low.start
      }
      #expect(!isBlocked, "seed \(seed)")
    }
  }
}

/// Whether a line straight up from the place goes out through the mesh.
private func isUnder(_ mesh: Mesh, _ place: SIMD3<Float>) -> Bool {
  var count = 0
  for first in stride(from: 0, to: mesh.indices.count, by: 3) {
    let corners = (0..<3).map { mesh.vertices[Int(mesh.indices[first + $0])].position }
    func share(_ one: Int, _ two: Int) -> Float {
      let (from, to) = (corners[one], corners[two])
      return (to.x - from.x) * (place.z - from.z) - (to.z - from.z) * (place.x - from.x)
    }
    let shares = [share(1, 2), share(2, 0), share(0, 1)]
    guard shares.allSatisfy({ $0 > 0 }) || shares.allSatisfy({ $0 < 0 }) else { continue }
    let up = zip(corners, shares).reduce(0) { $0 + $1.0.y * $1.1 } / shares.reduce(0, +)
    if up > place.y { count += 1 }
  }
  return !count.isMultiple(of: 2)
}

/// Also where the rock of one way stands close to another.
@Test(arguments: Biome.allCases + Biome.coming) func nothingStandsInTheWay(biome: Biome) {
  for seed in Array(UInt64(1)...6) + [107, 145, 149, 161, 169] + Array(201...206) {
    for track in tracks(seed, biome) {
      let path = Path(track)
      let all = Blocks(track: track, path: path)
      let blocks = all.sides[biome]!.rocks.flatMap(\.still).map { (mesh: $0.mesh, block: $0.block.transform) }
      for platform in track.platforms {
        let middle = path.place([0, platform.top, platform.centre.z])
        let near = blocks.filter { _, block in
          let away = block.w.xyz - middle
          let reach = Float(platform.size.z) + 30 + (block.x.xyz.length + block.z.xyz.length) / 2
          return away.x * away.x + away.z * away.z < reach * reach
        }
        // Not further than to the next one, which can be higher.
        let next = track.platforms.map(\.start).filter { $0 >= platform.end }.min() ?? .infinity
        for z in stride(from: platform.start + 1, to: min(platform.end + 8, next), by: 4) {
          // Where the car is, and where the camera is behind it.
          for at in [SIMD3(platform.centre.x, platform.top + 1, z), [platform.centre.x * 0.8, platform.top + 5, z]] {
            let place = path.place(at)
            let isInside = near.contains { mesh, block in
              let away = place - block.w.xyz
              // Upright and level across, and in a slope lower ahead.
              func share(_ side: SIMD3<Float>) -> Float { (away * side * [1, 0, 1]).sum() / (side * side * [1, 0, 1]).sum() }
              let (across, along) = (share(block.x.xyz), share(block.z.xyz))
              let up = away.y - across * block.x.y - along * block.z.y
              guard abs(across) < 0.5, abs(along) < 0.5, abs(up) < block.y.y / 2 else { return false }
              // A box and a trunk fill their place. A mountain is narrow where the road is.
              return ![Scenery.mountain, .snow, .dune, .crown, .bush, .spruce, .puff].map(\.mesh).contains(mesh)
                || isUnder(Blocks.meshes[mesh], [across, up / block.y.y, along])
            }
            #expect(!isInside, "seed \(seed), ways \(track.ways), z \(z)")
          }
        }
      }
    }
  }
}

@Test func theOtherWaysAreSeenAndStayTheSame() {
  let track = (1...50 as ClosedRange<UInt64>).lazy.map { Track(seed: $0) }.first {
    $0.nextChoice?.middlePlatform == nil && $0.taking(.left).nextChoice != nil && $0.taking(.left).nextChoice?.middlePlatform == nil
  }!
  #expect(Blocks(track: track, path: Path(track)).sides[track.biome]!.rocks.count == 3)
  let after = track.taking(.left)
  #expect(Blocks(track: after, path: Path(after)).sides[track.biome]!.rocks.count == 4)
  // Near the choice, all that was there before is there after.
  let end = track.nextChoice!.end
  let new = Set(Blocks(track: after, path: Path(after)).sides[track.biome]!.rocks.flatMap(\.still).map { "\($0.block)" })
  let old = Blocks(track: track, path: Path(track)).sides[track.biome]!.rocks.flatMap(\.still)
  let near = old.filter { $0.z > end - 80 && $0.z < end + 80 }
  let gone = near.count { !new.contains("\($0.block)") }
  #expect(near.count > 200 && gone == 0)
}

/// The road in the shade is brighter than the sky, the fog and all rock in the sun, at every hour and in every weather.
@Test(arguments: Biome.allCases + Biome.coming) func nothingLargeIsAsPaleAsTheRoad(biome: Biome) {
  let palette = Palette(biome)
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  for weather in [Weather.clear, .rain, .dust, .windy, [.rain, .windy], [.rain, .dust]] {
    let track = Track(seed: 3, weather: weather, biome: biome)
    for altitude in stride(from: -20.0, through: 60, by: 2) {
      sun.altitude = altitude
      var world = World(track: track)
      let frame = world.frame(Game(track: track), step: 0, sun: sun, shape: 0.48)
      let grey = frame.batches[0].instances.map(\.look.x).max()!
      let road = (palette.road * frame.light.ambient).brightness * grey
      let rock = ([palette.cap] + palette.strata).map { ($0 * (frame.light.ambient + frame.light.sun)).brightness * 1.06 * grey }
      let sky = [frame.light.horizon, frame.light.zenith, frame.light.horizon * 0.86 + frame.light.sun * 0.1].map(\.brightness)
      #expect(road > (rock + sky).max()! * 1.05, "\(weather.title(in: biome)) at \(altitude)")
    }
  }
}

/// The car is put back at once, and what it lost goes on down into the water.
@Test func aLostPartFallsIntoTheWater() {
  let track = Track(seed: 1, weather: .clear)
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = 20
  var game = Game(track: track, nuts: 1)
  var world = World(track: track)
  func rings() -> Int {
    world.frame(game, step: 0.1, sun: sun, shape: 0.48).batches.filter { $0.mesh == Blocks.ring }.flatMap(\.instances)
      .count { $0.colour.xyz != Palette(track.biome).ring }
  }
  while game.tally.falls == 0 {
    game.advance(by: 1.0 / 60, input: Input())
    #expect(rings() == 0)
  }
  let seen = (0..<80).map { _ in rings() }
  #expect(seen.contains(1) && seen.last == 0)
}

@Test func aFloatingBlockIsFound() {
  let ground = Rock.Solid(low: [-9, -9, -9], high: [9, 0, 9], isGround: true)
  let pillar = Rock.Solid(low: [-1, -1, -1], high: [1, 5, 1])
  let deck = Rock.Solid(low: [-4, 5, -4], high: [4, 6, 4])
  let loose = Rock.Solid(low: [-4, 7, -4], high: [4, 8, 4])
  #expect(floating([deck, ground, pillar]).isEmpty)
  #expect(floating([deck, ground]).count == 1)
  #expect(floating([deck, ground, pillar, loose]).count == 1)
}

@Test func theSignsStandStillUntilTheCarIsPastThem() {
  let signs = Signs()
  var game = Game(track: Track(seed: 3))
  var pilot = Pilot(takingLeft: true)
  var places: [Int: Transform] = [:]
  while game.status == .driving {
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    let choice = game.track.ways.count
    let first = signs.drawn(game, path: Path(game.track)).signs.first?.instances[0].transform
    guard let next = game.track.nextChoice, let first else {
      #expect(game.track.nextChoice == nil)
      continue
    }
    // Those over a hard way hang 30.1 metres before the choice, and swing up when the car is under them.
    if next.isHard, next.z - game.car.z < 30.2 { continue }
    if places[choice] == nil, choice > 0 {
      // New ones are first there so far ahead that nobody sees them come.
      #expect(next.z - game.car.z > 150)
    }
    #expect(places[choice] == nil || places[choice] == first)
    places[choice] = first
  }
  #expect(places.count == game.track.choices.count)
}

@Test func theSignsStandOnRock() {
  for seed in 1...10 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    guard track.nextChoice!.middlePlatform == nil else { continue }
    let platform = track.platforms[track.nextChoice!.leftPlatform]
    let solids = Blocks(track: track, path: Path(track)).sides[track.biome]!.rocks[0].solids
    for x in [-2.6, 2.6].flatMap({ [$0 - Signs.posts.out, $0 + Signs.posts.out] }) {
      let isThere = solids.contains {
        $0.low.x < x - 0.2 && $0.high.x > x + 0.2 && $0.low.z < platform.start + 2.8 && $0.high.z > platform.start + 3.3
          && abs($0.high.y - (platform.top - Signs.rock.down)) < 0.01
      }
      #expect(isThere, "seed \(seed)")
    }
  }
}

@Test func theSignShowsTheLevelItWillHave() {
  let titles = Change.allCases.map(\.title) + Item.allCases.map(\.title) + RoadType.allCases.map(\.title) + Daytime.allCases.map(\.title) + ["Rain", "Snow", "Dust", "Windy", "Clear"]
  for letter in titles.joined() { #expect(Letters.drawn[letter] != nil, "\(letter)") }
  func way(_ change: Change? = nil, _ road: RoadType = .road, _ weather: Weather? = nil, _ daytime: Daytime? = nil, _ item: Item? = nil) -> Way {
    var way = Track(seed: 3).choices[0].left
    (way.raise, way.item) = (nil, item)
    (way.change, way.roadType, way.weather, way.daytime) = (change, road, weather, daytime)
    return way
  }
  let signs = Signs()
  var seen: Set<Int> = []
  func check(_ way: Way, _ game: Game, _ picture: Mesh, _ name: String) {
    let indices = Signs.indices(of: way, in: game)
    #expect(signs.meshes[indices.name] == Letters.mesh(name))
    #expect(signs.meshes[indices.picture] == picture)
    seen.formUnion([indices.name, indices.picture])
  }
  for change in Change.allCases {
    for level in 0...3 {
      let game = Game(track: Track(seed: 3), changes: level == 0 ? [] : [change], levels: [change: level])
      check(way(change), game, Pictures.mesh(of: change, level: min(3, level + 1)), change.title)
    }
  }
  let game = Game(track: Track(seed: 3))
  for item in Item.allCases { check(way(nil, .road, nil, nil, item), game, Pictures.mesh(of: item), item.title) }
  for road in RoadType.allCases { check(way(nil, road), game, Pictures.mesh(of: road), road.title) }
  for biome in Biome.allCases + Biome.coming {
    let game = Game(track: Track(seed: 3, biome: biome))
    for weather in [.clear] + biome.kinds {
      check(way(nil, .road, weather), game, Pictures.mesh(of: weather, in: biome), weather.title(in: biome))
    }
  }
  for daytime in Daytime.allCases { check(way(nil, .road, nil, daytime), game, Pictures.mesh(of: daytime), daytime.title) }
  // All but the boards, the plates and the marker. The levels of an upgrade have one name.
  #expect(seen.count == signs.meshes.count - Signs.pictures)
}

@Test func namesFitOnTheirSigns() {
  for title in Change.allCases.map(\.title) + Item.allCases.map(\.title) + Daytime.allCases.map(\.title) {
    let across = Letters.mesh(title).vertices.map(\.position.x)
    #expect((across.max()! - across.min()!) * Signs.letters < Signs.plateWidths.max()! - 0.3, "\(title)")
  }
  // The ends are cut at the top and the bottom.
  for letter in Letters.drawn.keys {
    let up = Letters.mesh(String(letter)).vertices.map(\.position.z)
    let high: Float = "acegmnopqrsuvwxyz".contains(letter) ? 0.5 - (1 - Letters.small) * 0.845 : 0.5
    if letter != "t" { #expect(abs(up.max()! - high) < 0.01, "\(letter)") }
    if "gjpqy".contains(letter) { #expect(up.min()! < -0.65, "\(letter)") } else { #expect(abs(up.min()! + 0.5) < 0.01, "\(letter)") }
  }
}

@Test func picturesAreWhereTheyAreOnRealSigns() {
  func check(_ way: Way, in biome: Biome = .canyon, _ picture: Mesh, _ name: String) {
    let look = Signs.Look(way, in: biome)
    let points = picture.vertices.map { SIMD2($0.position.x, $0.position.z) }
    let (across, up) = (points.map(\.x), points.map(\.y))
    if look != .warning {
      #expect(abs(across.min()! + across.max()!) / 2 < 0.01 && abs(up.min()! + up.max()!) / 2 < 0.01, "\(name)")
      #expect(abs(max(across.max()! - across.min()!, up.max()! - up.min()!) - 0.72) < 0.01, "\(name)")
    }
    // The panel goes counterclockwise, and all of the picture is to the left of its sides.
    let sides = zip(look.panel, look.panel.dropFirst() + look.panel.prefix(1))
    for (from, to) in sides {
      let along = to - from
      let isInside = points.allSatisfy { along.x * ($0.y - from.y) - along.y * ($0.x - from.x) > -1e-5 }
      #expect(isInside, "\(name)")
    }
    #expect((1...400).contains(picture.triangles), "\(name)")
  }
  var way = Track(seed: 3).choices[0].left
  way.change = nil
  for item in Item.allCases {
    way.item = item
    check(way, Pictures.mesh(of: item), item.title)
  }
  way.item = nil
  (way.weather, way.daytime) = (nil, nil)
  for road in RoadType.allCases {
    way.roadType = road
    check(way, Pictures.mesh(of: road), road.title)
  }
  for biome in Biome.allCases {
    for weather in [.clear] + biome.kinds {
      way.weather = weather
      check(way, in: biome, Pictures.mesh(of: weather, in: biome), weather.title(in: biome))
    }
  }
  way.weather = nil
  for daytime in Daytime.allCases {
    way.daytime = daytime
    check(way, Pictures.mesh(of: daytime), daytime.title)
  }
}

/// The page can draw it once more between the moment it comes off the car and the next picture of the world.
@Test func whatHasComeOffTheCarCanStillBeDrawn() {
  for change in Change.allCases { #expect(Pictures.shapes(of: change, level: 0) == Pictures.shapes(of: change, level: 1), "\(change)") }
}

@Test func aLevelIsHowManyThereAre() {
  for change in Change.allCases {
    var before: Float = 0
    for level in 1...(change.hasFourthLevel ? 4 : 3) {
      let shapes = Pictures.shapes(of: change, level: level)
      let points = shapes.joined()
      let (across, up) = (points.map(\.x), points.map(\.y))
      let (wide, high) = (across.max()! - across.min()!, up.max()! - up.min()!)
      #expect(max(wide, high) < 0.77 && abs(across.max()! + across.min()!) < 0.01 && abs(up.max()! + up.min()!) < 0.01, "\(change) \(level)")
      var area: Float = 0
      for shape in shapes {
        for (from, to) in zip(shape, shape.dropFirst() + shape.prefix(1)) { area += from.x * to.y - from.y * to.x }
      }
      #expect(area != before, "\(change) \(level)")
      before = area
      #expect((1...500).contains(Pictures.mesh(of: change, level: level).triangles), "\(change) \(level)")
    }
  }
}

@Test func metalTellsHowRareItIsAndNothingElseIsOfIt() {
  #expect(Alloy(.turbo, level: 3) == nil && Alloy(.wings, level: 1) == .bronze && Alloy(.echo, level: 2) == .silver && Alloy(.homing, level: 1) == .gold)
  // A fourth level is legendary, whatever it was.
  #expect(Alloy(.piston, level: 3) == nil && Alloy(.piston, level: 4) == .gold)

  let shines = [-16.0, 3, 20, 50].map { altitude in
    Alloy.Shine(light: Light(altitude: altitude), sun: SIMD3(-0.4, Float(max(0.1, altitude / 60)), -0.8).normalized, earth: [0.3, 0.12, 0.08])
  }
  for shine in shines {
    let tones = Alloy.allCases.map { metal -> Float in
      let field = AlloyBoard(metal).shaded(in: shine, glow: 0.4).field
      return field.reduce(0) { $0 + $1.dot([0.2126, 0.7152, 0.0722]) } / Float(field.count)
    }
    // Bronze is the darkest and silver the lightest, also for those who do not see the colours.
    #expect(tones[0] < tones[2] * 0.85 && tones[2] < tones[1], "\(tones)")
    // And the dark picture is clear on all of them.
    #expect((tones[0] + 0.05) / (0.011 + 0.05) > 3, "\(tones)")
  }
}

/// A sign without ground reaches up to its crossbar, and one with it stands.
@Test func aSignHangsOrStands() {
  let signs = Signs()
  let game = Game(track: Track(seed: 3))
  let way = game.track.choices[0].left
  for ground in [nil, 0.0] {
    var drawn = Signs.Drawn()
    signs.add(way, in: game, path: Path(game.track), at: [0, 7, 50], ground: ground, dark: 0, to: &drawn)
    let ends = drawn.cylinders.map { ($0.transform.w.y - $0.transform.y.y / 2, $0.transform.w.y + $0.transform.y.y / 2) }
    if ground == nil {
      #expect(ends.count == 2 && ends.allSatisfy { abs($0.1 - 7 - Float(Signs.posts.up)) < 0.001 })
    } else {
      #expect(ends.allSatisfy { abs($0.0) < 0.001 })
    }
  }
}

/// Rain, snow, dust and wind are seen over the way that has them before the sign can be read, and on the right side.
@Test(arguments: Biome.allCases + Biome.coming) func theWeatherOfTheNextWaysIsSeenFromAfar(biome: Biome) throws {
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  var checked = 0
  for seed in UInt64(1)...20 {
    let track = Track(seed: seed, weather: [], biome: biome)
    let choice = try #require(track.nextChoice)
    let sides = choice.sides.filter { !track.taking($0).weather.isEmpty }
    guard sides.count == 1, sides[0] != .middle, choice.z > 90 else { continue }
    var game = Game(track: track)
    var pilot = Pilot(takingLeft: true)
    while game.car.z < choice.z - 80, game.status == .driving { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    var world = World(track: track)
    let frame = world.frame(game, step: 0, sun: sun, shape: 0.5)
    // Weather casts no shadow, and is high above the road here.
    let path = Path(track)
    let start = track.platforms[choice.platform(sides[0])]
    let middle: SIMD3<Float> = path.place([0, start.top, start.start])
    let out: SIMD3<Float> = path.place([start.centre.x, start.top, start.start]) - middle
    let weather = frame.batches.filter { $0.mesh == 0 }.flatMap(\.instances).filter { $0.look.w == 0 }
    let drops = weather.map { instance -> SIMD3<Float> in
      let place = instance.transform.w
      return SIMD3(place.x, place.y, place.z) - middle
    }.filter { $0.y > 8 }
    let onItsSide = drops.count { $0.dot(out) > 0 }
    #expect(drops.count > 30, "seed \(seed)")
    #expect(onItsSide * 10 > drops.count * 6, "seed \(seed)")
    checked += 1
  }
  #expect(checked > 0 || biome.kinds.isEmpty)
}

/// The dust over a way was seen as boulders beside the car, and all of it was gone in the frame where the way was chosen (#570).
@Test func theWeatherOfAWayBecomesSmallAndStaysWhenItIsChosen() throws {
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let track = try #require((1...60 as ClosedRange<UInt64>).map { Track(seed: $0, weather: .clear, biome: .desert) }.first { $0.nextChoice?.left.weather == .dust })
  var (game, pilot, world) = (Game(track: track), Pilot(takingLeft: true), World(track: track))
  var last = 0
  while game.track.ways.isEmpty, game.status == .driving {
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    let frame = world.frame(game, step: 1.0 / 60, sun: sun, shape: 0.5)
    let grains = frame.batches.filter { $0.mesh == 0 }.flatMap(\.instances).filter { $0.look.x == 0.42 && $0.look.w == 0 }
    let car = world.path.place(game.car)
    #expect(grains.allSatisfy { ($0.transform.w.xyz - car).length > 35 || $0.transform.x.xyz.length < 0.3 })
    // Dust over the ways at the choice after this one is there too, behind the haze.
    let near = grains.count { ($0.transform.w.xyz - car).length < 200 }
    if !game.track.ways.isEmpty { #expect(near > 50 && near == last) }
    last = near
  }
  #expect(game.track.ways == [.left])
}

/// What is built before a choice is used only when it is the same track, also when the way changes the car.
@Test func theTrackAfterAWayIsKnownBeforeItIsChosen() {
  var changed = 0
  let levels: [Change: Int] = [.rocket: 1, .piston: 1, .splash: 1]
  for seed in UInt64(1)...20 {
    var (game, pilot) = (Game(track: Track(seed: seed), changes: Set(levels.keys), levels: levels), Pilot(takingLeft: seed % 2 == 0))
    while game.status == .driving {
      let before = game
      game.advance(by: 1.0 / 60, input: pilot.input(for: game))
      guard let side = game.track.ways.dropFirst(before.track.ways.count).first else { continue }
      #expect(before.track(after: side) == game.track)
      if game.raised != nil { changed += 1 }
    }
  }
  #expect(changed > 0)
}

@Test func weatherComesOverSomeSecondsAndTheRoadIsWetThen() throws {
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let dry = try #require((1...60 as ClosedRange<UInt64>).map { Track(seed: $0, weather: .clear) }.first { $0.nextChoice?.left.weather == .rain })
  var world = World(track: dry)
  func rain(_ track: Track) -> (sky: Float, road: Float) {
    let frame = world.frame(Game(track: track), step: 0.1, sun: sun, shape: 0.48)
    // Below -1 it is metal, and not wet.
    return (frame.rain, -frame.batches.flatMap(\.instances).map(\.look.z).filter { $0 >= -1 }.min()!)
  }
  #expect(rain(dry) == (0, 0))
  let wet = dry.taking(.left)
  let all = (0..<60).map { _ in rain(wet) }
  #expect((0.05...0.15).contains(all[0].sky) && all.last!.sky > 0.95)
  #expect(zip(all, all.dropFirst()).allSatisfy { $0.sky <= $1.sky && $1.sky - $0.sky < 0.1 })
  #expect(all.allSatisfy { $0.sky == $0.road })
  for _ in 0..<60 { _ = rain(dry) }
  #expect(rain(dry).sky < 0.05)
}

/// The sky went from sand to blue in the frame where a dusty way was left.
@Test func theDustLeavesTheSkyOverSomeSeconds() {
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let track = Track(seed: 25, biome: .canyon)
  var (game, pilot, world) = (Game(track: track), Pilot(takingLeft: false), World(track: track))
  var last: SIMD3<Float>?
  while game.track.ways.count < 2 || game.car.z < 800, game.status == .driving {
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    let sky = world.frame(game, step: 1.0 / 60, sun: sun, shape: 0.46).light.horizon
    if let last { #expect((sky - last).length < 0.02) }
    last = sky
  }
  #expect(game.track.ways.count == 2)
}

/// Past a tunnel there are other walls than those beside the way that was not taken.
@Test func theDustBeforeATunnelHidesNoWallAfterIt() throws {
  let track = Track(seed: 28, biome: .canyon, tunnel: .desert, difficulty: 0.5).taking(.right)
  var game = Game(track: track)
  game.put(at: [0, 0, try #require(track.tunnel).turn + 60])
  #expect(game.place == .desert)
  var world = World(track: track)
  let frame = world.frame(game, step: 0, sun: Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10)), shape: 0.46)
  #expect(!frame.batches.flatMap(\.instances).contains { $0.colour.w > 1 })
}

/// With Reduce Motion the pillars of dust stand still and become thicker, from nothing. They are never a pale shape in front of clear rock.
@Test func thePillarsOfDustDoNotRiseWithReduceMotion() throws {
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let track = Track(seed: 25, biome: .canyon)
  var (game, pilot, world) = (Game(track: track), Pilot(takingLeft: false), World(track: track))
  world.isStill = true
  var before = game
  while game.track.ways.isEmpty, game.status == .driving {
    before = game
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
  }
  _ = world.frame(before, step: 0, sun: sun, shape: 0.46)
  func pillars(_ step: Double) -> [Instance] {
    let blocks = world.frame(game, step: step, sun: sun, shape: 0.46).batches.flatMap(\.instances)
    return blocks.filter { $0.look.x == 0.7 && $0.colour.xyz == Palette.sand * 0.8 }
  }
  func wide(_ one: Instance) -> Float { one.transform.x.xyz.length }
  let (first, thin, last) = (pillars(1.0 / 60), pillars(0.5), pillars(3))
  #expect(!first.isEmpty && first.map(\.transform.w.y) == last.map(\.transform.w.y) && first.map(\.transform.y) == last.map(\.transform.y))
  #expect(first.allSatisfy { wide($0) < 0.01 } && last.allSatisfy { wide($0) > 2 })
  #expect((first + last).allSatisfy { $0.colour.w < 0.96 })
  // Each lump meets the one above it, also when they are thin.
  for (one, next) in zip(thin, thin.dropFirst()) where one.transform.w.y < next.transform.w.y {
    #expect(((next.transform.w.xyz - one.transform.w.xyz) * [1, 0, 1]).length < (wide(one) + wide(next)) / 2)
  }
}

/// The car lands, and the wind is another in the next jump. Nothing in the air may be thrown about by it.
@Test func theWeatherDoesNotJumpWithTheCar() {
  var game = Game(track: Track(seed: 4, weather: [.rain, .windy], biome: .peaks))
  var (pilot, air) = (Pilot(takingLeft: true), Air())
  air.follow(game, step: 60, isStill: false)
  while game.car.z < 500, game.status == .driving {
    let before = air
    game.advance(by: 1.0 / 60, input: pilot.input(for: game))
    air.follow(game, step: 1.0 / 60, isStill: false)
    #expect(abs(air.ground - before.ground) < 0.06 && abs(air.lean - before.lean) < 0.02 && abs(air.blown - before.blown) < 0.2)
  }
}

@Test func theSunFollowsTheWayAndTheFogLiesBelowTheRoad() {
  func frames(_ track: Track, _ seconds: Int) -> [Frame] {
    var world = World(track: track)
    var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
    (sun.altitude, sun.azimuth) = (40, 180)
    return (0..<(seconds * 10)).map { _ in world.frame(Game(track: track), step: 0.1, sun: sun, shape: 0.48) }
  }
  let tracks = (1...60 as ClosedRange<UInt64>).map { Track(seed: $0) }
  let isNight = { (way: Way) in way.daytime == .night }
  let choosing = tracks.first { $0.nextChoice.map { isNight($0.left) } ?? false }!
  #expect(frames(choosing, 8).last!.light.sun != .zero)
  #expect(frames(choosing.taking(.left), 8).last!.light.sun == .zero)

  let foggy = (1...40 as ClosedRange<UInt64>).map { Track(seed: $0, weather: .clear, daytime: .evening, biome: .peaks) }
    .first { $0.phenomena.contains(.fogsea) }!
  let fog = frames(foggy, 1).last!.fog
  #expect(fog.y > 0.9 && Double(fog.x) < foggy.platforms[0].top - 2)
  #expect(frames(Track(seed: 1), 1).last!.fog.y == 0)
}

/// Only on a track with luck, and never in the way of the road.
@Test func theSkyTheSeaAndTheStreetsHaveSomethingToSee() {
  func frame(_ weather: Weather, _ daytime: Daytime, _ biome: Biome) -> Frame {
    let track = (1...60 as ClosedRange<UInt64>).map { Track(seed: $0, weather: weather, daytime: daytime, biome: biome) }
      .first { track in Phenomenon.allCases.allSatisfy { !$0.fits(weather, in: biome, at: daytime) || track.phenomena.contains($0) } }!
    var world = World(track: track)
    var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
    (sun.altitude, sun.azimuth) = daytime == .night ? (-16, 330) : (12, 100)
    return world.frame(Game(track: track), step: 0.1, sun: sun, shape: 0.48)
  }
  func shining(_ frame: Frame) -> Int {
    frame.batches.filter { $0.mesh == Blocks.ring }.flatMap(\.instances).count { $0.look.y > 0.2 }
  }
  let peaks = frame(.clear, .night, .peaks)
  #expect(peaks.aurora.x > 0.9 && peaks.fog.y > 0.9)
  #expect(frame(.rain, .night, .peaks).aurora.x == 0 && frame(.clear, .night, .sea).aurora.x == 0)
  #expect(shining(frame(.clear, .night, .sea)) > 20 && shining(frame(.rain, .night, .sea)) > 20 && shining(frame(.rain, .morning, .sea)) == 0)
  let streets = frame(.clear, .morning, .roofs).fog
  #expect(streets.y > 0.9 && streets.x < -4)
  #expect(frame(.rain, .morning, .roofs).fog.y > 0.9 && frame(.windy, .morning, .roofs).fog.y == 0)
}

/// Down 10 metres in 100, and not where the way begins, or it would move when it is taken.
@Test func aSlopeGoesDownEvenly() {
  var count = 0
  for seed in 1...120 as ClosedRange<UInt64> {
    let track = Track(seed: seed)
    guard let choice = track.nextChoice else { continue }
    for side in [Side.left, .right] where choice[side].roadType == .slope {
      count += 1
      let next = track.taking(side)
      let path = Path(next)
      #expect(next.slopes[0].lowerBound > next.platforms[choice.approach].end, "seed \(seed)")
      #expect(abs(path.height(at: next.slopes[0].lowerBound)) < 0.001)
      #expect(path.height(at: next.slopes[0].upperBound) < -6, "seed \(seed)")
      let middle = (next.slopes[0].lowerBound + next.slopes[0].upperBound) / 2
      #expect(abs(path.height(at: middle) - path.height(at: middle + 10) - 1) < 0.05)
    }
  }
  #expect(count > 5)
}

/// What is only seen on a track to choose: in the middle of its sign, as large as the others, and none alike.
@Test func theConditionsOfATrackHavePictures() {
  let all =
    Biome.allCases.map(Pictures.shapes(of:)) + Daytime.allCases.map(Pictures.shapes(of:))
    + Burden.allCases.map(Pictures.shapes(of:))
  for (index, shapes) in all.enumerated() {
    let points = shapes.joined()
    let (across, up) = (points.map(\.x), points.map(\.y))
    #expect(abs(across.min()! + across.max()!) < 0.02 && abs(up.min()! + up.max()!) < 0.02, "\(index)")
    #expect(abs(max(across.max()! - across.min()!, up.max()! - up.min()!) - 0.72) < 0.01, "\(index)")
    #expect(!all.dropFirst(index + 1).contains(shapes), "\(index)")
  }
}

/// What is bought comes from the side of the car, and is in its place soon. What was there before stays.
@Test func aNewPartComesToTheCar() {
  let track = Track(seed: 3)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  for change in Change.allCases {
    var world = World(track: track)
    func places(_ changes: Set<Change>, step: Double) -> [SIMD4<Float>] {
      // Without the place behind it, where things move all the time.
      let car = Path(track).place(track.before.stand)
      return world.frame(Game(track: track, changes: changes), step: step, sun: sun, shape: 0.48, shot: .workshop)
        .batches.flatMap { $0.instances.map(\.transform.w) }.filter { ($0.xyz - car).length < 9 }
    }
    let other: Change = change == .turbo ? .sail : .turbo
    let before = places([other], step: 0)
    #expect(places([other], step: 0) == before)
    let coming = places([other, change], step: 0.05)
    let there = places([other, change], step: 1)
    #expect(coming != there, "\(change)")
    // It stays there, and only what turns, drips or burns moves a little.
    let after = places([other, change], step: 1)
    #expect(after.count == there.count && zip(after, there).allSatisfy { ($0 - $1).xyz.length < 0.6 }, "\(change)")
  }
}

/// Words on the sky are seven times as light or as dark as it is, and the rest of the picture is as it was.
@Test func wordsOnTheSkyCanAlwaysBeRead() {
  let (width, height) = (160, 120)
  func check(_ colour: @escaping (Int) -> SIMD3<Double>) {
    for ink in [Ink.light, .dark] {
      var pixels = (0..<height).flatMap { y in
        (0..<width).flatMap { x in [colour(x).x, colour(x).y, colour(x).z, 1].map { UInt8($0 * 255) } }
      }
      let before = pixels
      ink.prepare(&pixels, width: width, height: height)
      let words = brightness(ink == .light ? Brand.paleStone : Brand.deepWater)
      for at in stride(from: 0, to: width * 48 * 4, by: 4) {
        let sky = Ink.brightness(SIMD3(Double(pixels[at]), Double(pixels[at + 1]), Double(pixels[at + 2])) / 255)
        let (light, dark) = (max(sky, words), min(sky, words))
        if (light + 0.05) / (dark + 0.05) < 6.9 { Issue.record("\(ink) on \(sky)"); return }
      }
      #expect(pixels.suffix(width * 30 * 4) == before.suffix(width * 30 * 4))
    }
  }
  for grey in stride(from: 0.0, through: 1, by: 0.05) { check { _ in [grey, grey * 0.8, 1 - grey] } }
  // Snow beside a dark wall.
  check { $0 % 40 < 20 ? [0.95, 0.95, 0.95] : [0.1, 0.1, 0.1] }
}

/// As WCAG counts it.
private func brightness(_ hex: UInt32) -> Double {
  Ink.brightness(SIMD3(Double(hex & 255), Double(hex >> 8 & 255), Double(hex >> 16)) / 255)
}

/// All that is written with in the menus, on all that it is written on.
@Test func theColoursOfTheMenusCanBeRead() {
  for (words, behind) in [
    (Brand.paleStone, Brand.deepWater), (Brand.deepWater, Brand.paleStone), (Brand.deepWater, Brand.lichen),
    (Brand.deepWater, Brand.evening),
  ] { #expect(contrast(words, behind) >= 7) }
  for menu in [Brand.Menu.day, .night] {
    #expect(contrast(menu.words, menu.page) >= 7)
    // As clear by day as by night.
    #expect(contrast(menu.edge, menu.page) >= 7)
  }
}

private func contrast(_ one: UInt32, _ other: UInt32) -> Double {
  let (one, other) = (brightness(one), brightness(other))
  return (max(one, other) + 0.05) / (min(one, other) + 0.05)
}

/// The menus are dark when the world is, also when a sign made it night, and in the workshop where the car is lit.
@Test func theMenusFollowTheHourOfTheGame() {
  var sun = Sun(at: Date(timeIntervalSince1970: 1_780_000_000), from: Place(latitude: 45, longitude: 0))
  for (altitude, daytime, isNight) in [(40.0, nil, false), (-20, nil, true), (3, nil, false), (40, Daytime.night, true), (-20, .midday, false)] {
    (sun.altitude, sun.azimuth) = (altitude, 200)
    let track = daytime.map { goal in
      (1...400 as ClosedRange<UInt64>).lazy.flatMap { seed in [Side.left, .right].map { Track(seed: seed, daytime: .evening).taking($0) } }
        .first { $0.hasOwnDaytime && $0.daytime == goal }!
    } ?? Track(seed: 1)
    var world = World(track: track)
    for shot in [Shot.driving, .workshop] {
      _ = world.frame(Game(track: track), step: 0, sun: sun, shape: 0.5, shot: shot)
      #expect(world.isNight == isNight, "\(altitude) \(shot)")
    }
  }
}

@Test func theNutHasSixFlatSidesAndAHole() {
  func out(_ at: SIMD3<Float>) -> Float { SIMD3(at.x, at.y, 0).length }
  let vertices = Nut.mesh.vertices
  #expect(vertices.allSatisfy { out($0.position) > 0.249 && out($0.position) < 0.501 })
  // The outside looks six ways, and not all around.
  let sides = vertices.filter { abs($0.normal.z) < 0.01 && out($0.position) > 0.4 }
  let ways = sides.map { SIMD2<Int>(Int(($0.normal.x * 100).rounded()), Int(($0.normal.y * 100).rounded())) }
  #expect(Set(ways).count == 6)
  #expect(sides.contains { $0.normal.y > 0.999 })
  for turn in stride(from: Float(0), to: 6.3, by: 0.5) {
    #expect(Nut.faces(turn: turn).flatMap(\.points).allSatisfy { abs($0.x) < 0.56 && abs($0.y) < 0.56 })
  }
}

/// The turn stays. The distance goes back when the hand lets go, or the signs would not fit around the car.
@Test func theCarStaysAsItWasTurned() {
  func wait(_ orbit: inout Orbit, _ seconds: Double, isStill: Bool = false) {
    for _ in 0..<Int(seconds * 60) { orbit.advance(by: 1.0 / 60, isStill: isStill) }
  }
  for isStill in [false, true] {
    var orbit = Orbit()
    #expect(orbit.isAtRest)
    orbit.hold()
    orbit.drag(-100)
    orbit.pinch(3)
    let held = orbit.view
    wait(&orbit, 1, isStill: isStill)
    #expect(orbit.view == held && !orbit.isAtRest)
    orbit.release()
    wait(&orbit, 2, isStill: isStill)
    #expect(orbit.isAtRest && orbit.view.yaw == held.yaw)
    #expect(orbit.view.zoom == Orbit.home.zoom)
    // A quarter of a turn by keys, and back the shortest way.
    orbit.turn(by: .pi / 4)
    orbit.turn(by: .pi / 4)
    wait(&orbit, 2, isStill: isStill)
    #expect(orbit.isAtRest && abs(orbit.view.yaw - held.yaw - .pi / 2) < 0.01)
    orbit.reset()
    wait(&orbit, 2, isStill: isStill)
    #expect(orbit.isAtRest && abs((orbit.view.yaw - Orbit.home.yaw).remainder(dividingBy: 2 * .pi)) < 0.01)
  }
  // Thrown, it goes on for a while.
  var orbit = Orbit()
  orbit.hold()
  orbit.release(600)
  wait(&orbit, 0.1)
  #expect(!orbit.isAtRest)
  wait(&orbit, 4)
  #expect(orbit.isAtRest && abs(orbit.view.yaw - Orbit.home.yaw) > 0.5)
}

/// A wide screen gets more at the sides, up to 85 degrees. The car is as large on all of them, and what is far away is not smaller.
@Test func theViewIsNeverTooWide() {
  let track = Track(seed: 3)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let game = Game(track: track)
  let path = Path(track)
  func seen(_ shape: Float) -> (across: Float, car: Float, far: Float) {
    var world = World(track: track)
    let camera = world.frame(game, step: 0, sun: sun, shape: shape).camera
    // How much of the height one metre fills there.
    func metre(_ z: Double) -> Float {
      let at = path.place([0, 1, z])
      return 1 / ((at - camera.eye).dot(camera.forward) * 2 * camera.half.y)
    }
    return (atan(camera.half.x) * 2 * 180 / .pi, metre(game.car.z), metre(game.car.z + 40))
  }
  let phone = seen(0.46)
  for shape in [Float(0.75), 1, 1.33, 1.6, 1.78, 2.17] {
    let wide = seen(shape)
    #expect(wide.across < 85.6, "\(shape)")
    #expect(abs(wide.car / phone.car - 1) < 0.05 && wide.far > phone.far * 0.99, "\(shape)")
  }
  #expect(seen(2.17).far > phone.far * 1.2)
}

@Test func theLayoutFollowsTheSize() {
  // An iPhone both ways, a Mac, a small window on it, an iPad and a TV.
  for (width, height, isWide, scale) in [
    (402.0, 874.0, false, 1.0), (874, 402, true, 1), (1440, 900, true, 1.41), (400, 480, false, 1), (820, 1180, false, 1.28), (1920, 1080, true, 1.69),
    (3440, 1440, true, 1.7),
  ] {
    let fit = Fit(width: width, height: height)
    #expect(fit.isWide == isWide && abs(fit.scale - scale) < 0.01, "\(width) \(height)")
  }
}

/// What only a colour sets apart is seen without it: the dark edge is as clear on the road as text is on a page. A spark
/// plug is pale and dark for all, and is as clear.
@Test func nutsCanHaveADarkEdge() {
  let track = Track(seed: 12)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  func colours(isEdged: Bool) -> [SIMD3<Float>] {
    var world = World(track: track)
    world.isEdged = isEdged
    return world.frame(Game(track: track), step: 0, sun: sun, shape: 0.48).batches.flatMap(\.instances).map(\.colour.xyz)
  }
  let (without, with) = (colours(isEdged: false), colours(isEdged: true))
  #expect(with.count > without.count)
  #expect(with.count { $0 == SIMD3(hex: Brand.deepWater) } - without.count { $0 == SIMD3(hex: Brand.deepWater) } == with.count - without.count)
  #expect(contrast(Brand.deepWater, 0xFBF1E2) >= 7 && contrast(Brand.deepWater, Brand.paleStone) >= 7)
}

/// An iPhone upright, a small one, on its side, an iPad, and a Mac, with what the workshop leaves free there.
private let pages = [
  Stand.phone, Stand(size: [375, 667], across: 8...367, down: 64...302, edge: 294),
  Stand(size: [874, 402], across: 70...764, down: 0...243, edge: 235), Stand(size: [820, 1180], across: 8...812, down: 74...760, edge: 752),
  Stand(size: [1440, 900], across: 0...1392, down: 0...539, edge: 531),
]

/// The near side follows the hand, and the car stays in the middle of its room. There are words below the edge of the stone, so
/// that is at the same place whatever the hand does.
@Test func theCarIsInItsRoom() {
  let track = Track(seed: 3)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let game = Game(track: track, changes: [.wings, .spoiler])
  var world = World(track: track)
  let base = Path(track).place(track.before.stand)
  for page in pages {
    var bench = Bench(stand: page)
    for zoom in [1, 0.7, 1.2] {
      bench.view.zoom = zoom
      let frame = world.frame(game, step: 0, sun: sun, shape: page.size.x / page.size.y, shot: .workshop, bench: bench)
      let seen = Around.View(frame.camera, size: page.size)
      let middle = seen.point(base + [0, 0.7, 0])
      #expect(abs(middle.x - (page.room.across.lowerBound + page.room.across.upperBound) / 2) < 1 && page.room.down.contains(middle.y))
      let stone = frame.batches.flatMap(\.instances).first { $0.transform.x.x == Float(Ledge.wide) }!.transform
      #expect(abs(seen.point(stone.w.xyz + [0, stone.y.y / 2, stone.z.z / 2]).y - page.edge) < 6, "\(page.size) \(zoom)")
    }
  }
  var orbit = Orbit()
  func nearest() -> Float {
    let blocks = Blocks(track: track, path: Path(track)).standing(game, on: Bench(view: orbit.view))
    // The nose is towards the eye.
    return blocks[0].transform.point([0, 0, 0.5]).x
  }
  let before = nearest()
  orbit.drag(20)
  // The eye is ahead of it and looks back, so its left is towards the right of the track.
  #expect(nearest() < before)
}

/// A hand turns the car and not the eye, which would go through the ground.
@Test func onlyTheCarIsTurned() {
  let track = Track(seed: 3)
  let game = Game(track: track)
  func seen(_ orbit: Orbit) -> (eye: SIMD3<Float>, forward: SIMD3<Float>, nose: SIMD3<Float>) {
    var world = World(track: track)
    let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
    let bench = Bench(view: orbit.view)
    let camera = world.frame(game, step: 0, sun: sun, shape: 0.46, shot: .workshop, bench: bench).camera
    return (camera.eye, camera.forward, Blocks(track: track, path: Path(track)).standing(game, on: bench)[0].transform.point([0, 0, 0.5]))
  }
  var orbit = Orbit()
  let before = seen(orbit)
  orbit.hold()
  for _ in 0..<40 { orbit.drag(25) }
  let after = seen(orbit)
  #expect(after.eye == before.eye && after.forward == before.forward)
  #expect((after.nose - before.nose).length > 0.1)
}

/// No sign covers the car or another sign, and no line crosses another, on any page, whatever is on the car and however it is
/// turned. The smallest screen has
/// least room, and there one can lie over a bit of the car now and then. On an iPad that is upright it happens for one of 64 with some sets.
@Test func theSignsStandAroundTheCar() {
  var random = SeededRandom(state: 7)
  let track = Track(seed: 3)
  let world = World(track: track)
  for page in pages {
    var (wrong, all) = (0, 0)
    for _ in 0..<8 {
      var owned: [Change] = []
      for change in Change.allCases.shuffled(using: &random) where owned.count < 6 {
        if let place = change.place, owned.contains(where: { $0.place == place }) { continue }
        owned.append(change)
      }
      let levels = Dictionary(uniqueKeysWithValues: owned.map { ($0, Int.random(in: 1...3, using: &random)) })
      let game = Game(track: track, changes: Set(owned), levels: levels)
      for turn in 0..<8 {
        var bench = Bench(stand: page)
        bench.view.yaw = Double(turn) * .pi / 4 + 0.1
        let around = world.around(game, on: bench)
        #expect(Set(around.signs.map(\.change)) == Set(owned))
        #expect(around.signs.allSatisfy { page.room.across.contains($0.at.x) && page.room.down.contains($0.at.y) })
        (wrong, all) = (wrong + (around.problems.count > 0 ? 1 : 0), all + 1)
      }
    }
    #expect(Double(wrong) <= (page.size.x > page.size.y ? 0 : page.room.sign < 48 ? 0.05 : 0.02) * Double(all), "\(page.size): \(wrong) of \(all)")
  }
}

/// Pale words are right on the side of the stone, in all places.
@Test(arguments: Biome.allCases + Biome.coming) func theStoneIsDarkUnderWords(biome: Biome) {
  let track = Track(seed: 3, biome: biome)
  var world = World(track: track)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let stones = world.frame(Game(track: track), step: 0, sun: sun, shape: 0.46, shot: .workshop).batches.flatMap(\.instances)
    .filter { $0.transform.x.x == Float(Ledge.wide) }
  // At 0.12 the least that was measured in a picture was 8.2 to 1.
  #expect(stones.count == 2 && stones[1].colour.xyz.brightness < 0.121)
}

/// A frame shows where it belongs, and it is not on the car before it is bought.
@Test func whatIsSelectedHasAFrameOnTheCar() {
  let track = Track(seed: 3)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  var world = World(track: track)
  // Else a gust brings more leaves in some of the pictures.
  world.isStill = true
  func count(_ changes: Set<Change>, _ bench: Bench = Bench(), step: Double = 1) -> Int {
    world.frame(Game(track: track, changes: changes), step: step, sun: sun, shape: 0.48, shot: .workshop, bench: bench)
      .batches.reduce(0) { $0 + $1.instances.count }
  }
  for change in Change.allCases {
    // What was on it before has to leave first.
    _ = count([])
    let without = count([])
    let framed = count([], Bench(selected: change, wanted: Game(track: track, changes: [change])))
    #expect(framed > without && (framed - without).isMultiple(of: 12), "\(change)")
    _ = count([change])
    #expect(count([change], Bench(selected: change)) > count([change]), "\(change)")
  }
}

/// Upright, the picture that is shared, a window on a Mac, and a phone on its side.
@Test(arguments: [Shot.edge, .leap, .fall], [0.46, 1, 1.6, 2.17] as [Float])
func theCarIsWhereThePagesHaveRoomForIt(shot: Shot, shape: Float) {
  let place = Pose(shot).map { shape < 1 ? $0.high : shape > 1 ? $0.wide : Pose.square } ?? Pose.fall(shape).at
  let wanted = place * 2 - 1
  for (index, biome) in Biome.allCases.enumerated() {
    let track = Track(seed: UInt64(index + 1), daytime: .evening, biome: biome)
    // Some of what is largest, and a fall at the end.
    let game = Game(track: track, changes: [.wings, .springs, .towing])
    let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
    var world = World(track: track)
    world.isStill = true
    func car(_ frame: Frame) -> [Instance] { frame.batches.filter { Blocks.ofCar.contains($0.mesh) }.flatMap(\.instances) }
    let frame = world.frame(game, step: 0, sun: sun, shape: shape, shot: shot)
    let body = car(frame).map { $0.transform.w.xyz }
    let middle = body.reduce(SIMD3<Float>(), +) / Float(body.count)
    let seen = frame.camera.matrix * SIMD4(middle, 1)
    #expect(seen.w > 0 && abs(seen.x / seen.w - wanted.x) < 0.3 && abs(-seen.y / seen.w - wanted.y) < 0.3, "\(biome)")
    #expect(frame.heaviness.instances <= 4000)

    // With Reduce Motion it stands still, and without it moves.
    #expect(car(world.frame(game, step: 1, sun: sun, shape: shape, shot: shot)) == car(frame))
    world.isStill = false
    #expect(car(world.frame(game, step: 1, sun: sun, shape: shape, shot: shot)) != car(frame))
  }
}

/// The weather of the place is there too, and nothing in it moves with Reduce Motion.
@Test(arguments: [Shot.edge, .leap, .fall])
func thePagesHaveWeatherThatCanStandStill(shot: Shot) {
  let night = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  for (biome, weather) in [(Biome.sea, Weather.rain), (.peaks, .rain), (.peaks, .clear), (.desert, .dust)] {
    let track = (1...80 as ClosedRange<UInt64>).map { Track(seed: $0, weather: weather, daytime: .night, biome: biome) }
      .first { biome != .peaks || weather != .clear || $0.phenomena.contains(.aurora) }!
    let game = Game(track: track)
    var world = World(track: track)
    world.isStill = true
    let frame = world.frame(game, step: 0, sun: night, shape: 0.46, shot: shot)
    #expect(weather == .clear ? frame.aurora.x > 0.9 && frame.aurora.y > 0.5 : frame.rain > 0.9 || frame.haze > 0.1)
    func places(_ frame: Frame) -> [Transform] { frame.batches.flatMap(\.instances).map(\.transform) }
    let later = world.frame(game, step: 1, sun: night, shape: 0.46, shot: shot)
    #expect(places(later) == places(frame) && later.clock == frame.clock && later.clouds == frame.clouds, "\(biome)")
    world.isStill = false
    #expect(weather == .clear || places(world.frame(game, step: 1, sun: night, shape: 0.46, shot: shot)) != places(frame))
  }
}

@Test func whatIsOnTheCarHasAPlaceOfItsOwn() {
  func places(_ model: Model, _ change: Change) -> [Transform] {
    var doing = Car.Doing()
    doing.clock = 0.3
    return Car(model, levels: [change: 3], doing: doing).pieces.filter { $0.change == change }.map(\.at)
  }
  /// The middle of one is inside the box of the other.
  func isIn(_ one: Transform, _ other: Transform) -> Bool {
    let from = one.w.xyz - other.w.xyz
    return [other.x.xyz, other.y.xyz, other.z.xyz].allSatisfy { abs(($0 * from).sum()) < 0.42 * ($0 * $0).sum() }
  }
  for model in Model.allCases {
    // Springs only lift the car.
    let all = Change.allCases.filter { $0 != .springs && ($0.place.map { model.places($0) > 0 } ?? true) }.map { ($0, places(model, $0)) }
    for (index, one) in all.enumerated() {
      for other in all[(index + 1)...] where one.0.place == nil || one.0.place != other.0.place {
        let both = one.1.reduce(0) { sum, a in sum + other.1.count { isIn(a, $0) || isIn($0, a) } }
        // Two that share a foot may touch there.
        #expect(both < 3, "\(model): \(one.0) is in \(other.0), \(both) times")
      }
    }
  }
}

@Test func theCarIsNotTooHeavy() {
  func triangles(_ car: Car) -> Int { car.pieces.reduce(0) { $0 + Form.meshes[$1.form.rawValue].triangles } }
  for model in Model.allCases { #expect(triangles(Car(model)) < 2400, "\(model)") }
  // The eight that are the most, with one on the wheels.
  let most = Change.allCases.map { change in (change, triangles(Car(.rally, levels: [change: 3])) - triangles(Car(.rally))) }.sorted { $0.1 > $1.1 }
  let eight = most.prefix(8).filter { $0.0.place != .wheels || $0.0 == .steering }.map(\.0)
  let worst = triangles(Car(.rally, levels: Dictionary(uniqueKeysWithValues: eight.map { ($0, 3) })))
  print("The heaviest:", eight, worst)
  #expect(worst < 6500)
}

private func seen(_ game: Game, altitude: Double = 30) -> Frame {
  var world = World(track: game.track)
  var sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  sun.altitude = altitude
  return world.frame(game, step: 0, sun: sun, shape: 0.5)
}

/// The light of the car is only there at night, reaches as far as the game says, and points where the car goes.
@Test func lampsLightTheRoadAtNight() {
  func game(_ daytime: Daytime, _ level: Int) -> Game {
    Game(track: Track(seed: 3, weather: .clear, daytime: daytime), changes: level == 0 ? [] : [.lamps], levels: [.lamps: level])
  }
  #expect(seen(game(.midday, 3)).beam.w == 0)
  #expect(seen(game(.night, 0), altitude: -20).beam.w == 0)
  for level in 1...3 {
    let frame = seen(game(.night, level), altitude: -20)
    #expect(frame.beam.w == Float(game(.night, level).lampReach) && frame.beamWay.w == frame.dark && frame.beamWay.z > 0.9)
  }
}

/// The small sign of a secret way sends light back to lamps from the second level, and nothing tells of it before that.
@Test func lampsShowTheSecretWay() throws {
  let track = try #require((1...300 as ClosedRange<UInt64>).lazy.map { Track(seed: $0, weather: .clear) }.first { $0.nextChoice?.isEscape == true })
  let choice = try #require(track.nextChoice)
  let hidden = track.platforms[try #require(choice.middlePlatform)]
  let place = Path(track).place([hidden.centre.x + 1.3, hidden.top + 2.1, hidden.start + 1.5])
  func light(_ level: Int) -> Float {
    var game = Game(track: track, changes: level == 0 ? [] : [.lamps], levels: [.lamps: level])
    game.place(on: choice.approach)
    return seen(game).batches.flatMap(\.instances).filter { ($0.transform.w.xyz - place).length < 0.5 }.map(\.look.y).max() ?? -1
  }
  #expect(light(0) >= 0 && light(1) == light(0) && light(2) > light(1) + 0.2, "\((0...2).map(light))")
}

/// At the highest level they are larger far away, and as large as always when they are near.
@Test func signsAreReadEarlierWithTheBestLamps() throws {
  let signs = Signs()
  // Those at a hard way hang from a crossbar, and are passed earlier.
  let track = try #require((1...80 as ClosedRange<UInt64>).lazy.map { Track(seed: $0) }.first { $0.nextChoice?.isHard == false })
  let choice = try #require(track.nextChoice)
  func size(_ level: Int, from away: Double) -> Float {
    var game = Game(track: track, changes: [.lamps], levels: [.lamps: level])
    var pilot = Pilot(takingLeft: true)
    let sign = track.platforms[choice.leftPlatform].start + 3
    while !game.isStopped, game.car.z < sign - away { game.advance(by: 1.0 / 60, input: pilot.input(for: game)) }
    return signs.drawn(game, path: Path(track)).signs[0].instances[0].transform.x.xyz.length
  }
  #expect(size(3, from: 100) > size(2, from: 100) * 1.3)
  #expect(abs(size(3, from: 15) - size(2, from: 15)) < 0.01)
  // Two next to each other never cover each other's name.
  for seed in UInt64(1)...40 {
    let game = Game(track: Track(seed: seed), changes: [.lamps], levels: [.lamps: 3])
    let plates = signs.drawn(game, path: Path(game.track)).signs.filter { (Signs.plates..<Signs.plates + Signs.plateWidths.count).contains($0.mesh) }
    for plate in plates { #expect(plate.instances[0].transform.x.xyz.length * Signs.plateWidths[plate.mesh - Signs.plates] < Signs.apart) }
  }
}

/// The way in to an escape is lit for one that is better, and nothing tells it in words. Its sign is below the road, so the end
/// of the line that leads to it shines too.
@Test func aSecretWayIsLitForBetterLamps() throws {
  let tracks = (1...600 as ClosedRange<UInt64>).lazy.map { Track(seed: $0, weather: .clear) }
  let escape = try #require(tracks.first { $0.nextChoice?.isEscape == true })
  let usual = try #require(tracks.first { $0.nextChoice?.middlePlatform == nil })
  func light(_ track: Track, _ level: Int) -> (line: Int, sign: Float) {
    var game = Game(track: track, changes: [.lamps], levels: [.lamps: level])
    let choice = track.nextChoice!
    game.place(on: choice.approach)
    let line = seen(game).batches.flatMap(\.instances).count { $0.look.y > 0.6 && $0.look.w == 0 && $0.transform.w.z < Float(track.platforms[choice.approach].end) }
    let signs = Signs().drawn(game, path: Path(track), secret: { Float(game.glint(at: $0, from: 2)) }).signs.flatMap(\.instances)
    return (line, signs.filter { $0.transform.x.xyz.length < 0.5 * 3.2 }.map(\.look.y).max() ?? 0)
  }
  #expect(light(escape, 2).line > light(escape, 1).line + 3 && light(escape, 2).sign > light(escape, 1).sign + 0.5)
  #expect(light(usual, 2).line == light(usual, 1).line)
}

/// What the car does is told by the car and the road, so a frame is only the world: the eye, the light, the weather and what stands there.
/// Light at the edges of the screen was taken away, and nothing like it comes back without being seen here.
@Test func nothingIsLaidOverThePicture() {
  let track = Track(seed: 3)
  var world = World(track: track)
  let sun = Sun(at: .init(timeIntervalSince1970: 0), from: Place(latitude: 60, longitude: 10))
  let frame = world.frame(Game(track: track), step: 0, sun: sun, shape: 0.46)
  let ofTheWorld = [
    "camera", "light", "sun", "worldUp", "clock", "water", "dark", "haze", "sight", "clouds", "rain", "fog", "aurora", "earth", "ledge", "place", "beam",
    "beamWay", "batches",
  ]
  #expect(Mirror(reflecting: frame).children.compactMap(\.label) == ofTheWorld)
}
