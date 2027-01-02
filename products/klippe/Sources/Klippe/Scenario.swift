import Driving
import Foundation
import Sky
import World

/// A moment to draw, from what is asked for on the command line. `Preview` links to this file, so that
/// both draw the same one.
///
///   [z=200] [seed=3] [altitude=20] [azimuth=150] [width=430] [height=900] [left=1]
///   [upgrades=wings:2,turbo] [car=cart] [weather=rain,windy] [biome=desert] [trait=long] [steer=1] [jump=1] [frames=24]
///   [workshop=1] [adding=spoiler] [selecting=wings] [edged=1] [page=leap] [horizon=sea,peaks] [below=1] [tunnel=sea] [off=300]
///
/// `z` is how far down the track, or `choice=1` with `before=10` metres before the road where that choice is. `steer` holds the car over for the last `frames`, and `jump` starts a
/// jump there. `adding` is on its way to the car in the workshop, and `selecting` is
/// only selected there. `page` is `edge`, `leap` or `fall`, as on the front page and the end page, or `ledge`, where a
/// track is chosen, and `tracks` is that with the ground as it is under the pictures, `after`
/// so many seconds since the first was touched.
struct Scenario {
  let options: [String: String]
  let track: Track
  private(set) var game: Game
  private(set) var world: World
  private(set) var frame: Frame

  func number(_ name: String, _ fallback: Double) -> Double { Self.number(options, name, fallback) }
  var width: Int { Int(number("width", 430)) }
  var height: Int { Int(number("height", 900)) }

  init(_ arguments: some Sequence<String>) {
    let options = Dictionary(
      arguments.compactMap { argument -> (String, String)? in
        let parts = argument.split(separator: "=", maxSplits: 1).map(String.init)
        return parts.count == 2 ? (parts[0], parts[1]) : nil
      }, uniquingKeysWith: { $1 })
    func number(_ name: String, _ fallback: Double) -> Double { Self.number(options, name, fallback) }

    let shape = Float(number("width", 430) / number("height", 900))
    // As `turbo:2,wings`, where one without a number is at the first level.
    let upgrades = Dictionary(
      (options["upgrades"] ?? "").split(separator: ",").compactMap { one -> (Upgrade, Int)? in
        let parts = one.split(separator: ":")
        return Upgrade(rawValue: String(parts[0])).map { ($0, parts.count > 1 ? Int(parts[1]) ?? 1 : 1) }
      }, uniquingKeysWith: { $1 })
    let model = options["car"].flatMap(Model.init) ?? .commuter
    var sun = Sun(at: .now, from: Place(latitude: 60, longitude: 10))
    sun.altitude = number("altitude", 20)
    sun.azimuth = number("azimuth", 150)

    let kinds: [String: Weather] = ["rain": .rain, "dust": .dust, "windy": .windy]
    let weather = options["weather"].map { Weather($0.split(separator: ",").compactMap { kinds[String($0)] }) }
    let daytime = options["time"].flatMap(Daytime.init) ?? Daytime(altitude: sun.altitude, azimuth: sun.azimuth)
    var track = Track(
      seed: UInt64(number("seed", 3)), weather: weather, daytime: daytime, trait: options["trait"].flatMap(Trait.init),
      biome: options["biome"].flatMap(Biome.init) ?? .canyon,
      tunnel: options["tunnel"].flatMap(Biome.init),
      difficulty: number("difficulty", 0),
      kinds: options["kinds"].map { Set($0.split(separator: ",").compactMap { Kind(rawValue: String($0)) }) })
    // One that is asked for is there all the way.
    if let weather { track.hold(weather) }
    track.horizon = (options["horizon"] ?? "").split(separator: ",").compactMap { Biome(rawValue: String($0)) }
    var game = Game(track: track, upgrades: upgrades, model: model)
    let isLeft = options["tunnel"] != nil ? track.choices.first?.left.roadType == .tunnel : number("left", 1) == 1
    var pilot = Pilot(takingLeft: isLeft)
    var world = World(track: track)
    world.isEdged = options["edged"] != nil
    let step = 1.0 / 60
    let choice = Int(number("choice", 0)) - 1
    let side = number("left", 1) == 1 ? Side.left : .right
    let there = (0..<max(0, choice)).reduce(track) { track, _ in track.taking(side) }
    let goal =
      there.choices.indices.contains(choice)
      ? there.platforms[there.choices[choice].approach].start - number("before", 10) : number("z", 200)
    let stand = Stand(size: [Float(number("width", 430)), Float(number("height", 900))])
    var frame = world.frame(game, step: 0, sun: sun, shape: shape)
    func drive(_ input: Input) {
      game.advance(by: step, input: input)
      frame = world.frame(game, step: step, sun: sun, shape: shape)
    }
    while game.car.z < goal, game.status == .driving {
      var input = pilot.input(for: game)
      // Off the side at so many metres, once.
      if let off = options["off"].flatMap(Double.init), game.tally.falls == 0, game.car.z > off { input = Input(steer: 1) }
      // Off the edge above the road below, and down on it.
      if options["below"] != nil, !game.isBelow, let low = game.track.below.first, abs(low.start - game.car.z) < 14 {
        input = Input(steer: max(-1, min(1, low.centre.x - game.car.x)))
      }
      drive(input)
    }
    if options["steer"] != nil || options["jump"] != nil {
      for _ in 0..<Int(number("frames", 24)) {
        drive(Input(steer: number("steer", 0), jump: options["jump"] != nil))
      }
    }
    // The car stands at the start in the workshop, as in the game.
    if options["workshop"] != nil { game = Game(track: track, upgrades: upgrades, model: model) }
    var home = Orbit.home
    home.yaw += number("turn", 0) * .pi / 180
    if options["workshop"] != nil {
      let bench = Bench(view: home, stand: stand)
      _ = world.frame(game, step: 0, sun: sun, shape: shape, shot: .workshop, bench: bench)
      // Not on the way there.
      world.settle()
      frame = world.frame(game, step: 1, sun: sun, shape: shape, shot: .workshop, bench: bench)
    }
    if let one = options["selecting"].flatMap(Upgrade.init) {
      let wanted = Game(track: track, upgrades: upgrades.merging([one: 1]) { $0 + $1 }, model: model)
      let bench = Bench(view: home, stand: stand, selected: one, wanted: wanted)
      frame = world.frame(game, step: 0, sun: sun, shape: shape, shot: .workshop, bench: bench)
    }
    if let new = options["adding"].flatMap(Upgrade.init) {
      let bought = Game(track: track, upgrades: upgrades.merging([new: 1]) { $0 + $1 }, model: model)
      _ = world.frame(bought, step: 0, sun: sun, shape: shape, shot: .workshop)
      frame = world.frame(bought, step: number("after", 0.12), sun: sun, shape: shape, shot: .workshop, bench: Bench(view: home, stand: stand))
    }
    if let shot = ["edge": Shot.edge, "ledge": .ledge, "leap": .leap, "fall": .fall][options["page"] ?? ""] {
      let car = Game(track: game.track, upgrades: upgrades, model: model)
      frame = world.frame(car, step: 0, sun: sun, shape: shape, shot: shot)
    }
    // The ground and the car as they are under the pictures of the tracks, which are left out.
    if options["page"] == "tracks" {
      let car = Game(track: game.track, upgrades: upgrades, model: model)
      // Each has a world of its own, as in the game, which does not come there from the road.
      let place = Outlook.Place(car, in: World(track: car.track))
      var outlook = Outlook(home: Outlook.Place(car, in: world), places: [place, place])
      let page = Outlook.Page(size: [Float(number("width", 430)), Float(number("height", 900))])
      for _ in 0..<90 { _ = outlook.layers(step: step, sun: sun, on: page) }
      for _ in 0..<Int(number("after", 0) * 60) { _ = outlook.advance(by: step, to: 0) }
      let layers = outlook.layers(step: step, sun: sun, on: page)
      frame = layers[0].frame
      frame.batches += layers.last!.frame.batches
    }
    (self.options, self.track, self.game, self.world, self.frame) = (options, track, game, world, frame)
  }

  /// What a picture is of, and how much there is in it.
  var summary: String {
    let drawn = frame.drawn(ShadowView(frame))
    let instances = drawn.reduce(0) { $0 + $1.instances.count }
    let triangles = drawn.reduce(0) { $0 + ($1.instances.count - $1.seen) * World.meshes[$1.mesh].triangles }
    let below = (game.track.below.first.map { "below \(Int($0.start)), " } ?? "") + (game.track.tunnel.map { "tunnel \(Int($0.range.lowerBound)), " } ?? "")
    return below + "z \(Int(game.car.z)), revs \(game.tally.times), batches \(frame.batches.count), "
      + "instances \(instances), triangles \(triangles)"
  }

  private static func number(_ options: [String: String], _ name: String, _ fallback: Double) -> Double {
    options[name].flatMap(Double.init) ?? fallback
  }
}
