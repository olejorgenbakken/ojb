import Driving
import Foundation
import Shapes
import Sky

/// One drawing of a mesh. 96 bytes, laid out as `float4x4` and two `float4` in Metal.
public struct Instance: Equatable, Sendable {
  public var transform: Transform
  /// Grey from 0 to 1, light of its own, how much it is snow from 0 to 1 (soft and glittering), and 1
  /// when it casts a shadow. The third is also how wet it is, from 0 to -1, and how rough a metal is, below -1.
  public var look: SIMD4<Float>
  /// Red, green and blue, which the grey is multiplied with. The last is how thick the haze is there, where it is
  /// thicker than in the rest of the view.
  public var colour: SIMD4<Float>

  public init(
    _ transform: Transform, grey: Float, glow: Float = 0, snow: Float = 0, colour: SIMD3<Float> = .one,
    castsShadow: Bool = true
  ) {
    self.transform = transform
    look = [grey, glow, snow, castsShadow ? 1 : 0]
    self.colour = SIMD4(colour, 0)
  }
}

/// The same mesh, drawn many times at once.
public struct Batch: Sendable {
  /// An index in the meshes of the part, and after `World` in all of them.
  public var mesh: Int
  public var instances: [Instance]

  public init(mesh: Int, instances: [Instance]) {
    self.mesh = mesh
    self.instances = instances
  }
}

/// What a picture is for.
public enum Shot: Sendable {
  case driving
  /// The car on a stone before the place it is in, with room for what the workshop shows.
  case workshop
  /// A track to choose, seen from above its start and without what is on the screen while driving.
  case preview
  /// The car at the edge of a platform, about to tip over. The front page.
  case edge
  /// In the air past the last platform, seen from below. The end of a run that was finished.
  case leap
  /// On its way down, seen from above. The end of a run without parts left.
  case fall
}

/// Where the car fell, and what it left there.
struct Splash: Sendable {
  /// In seconds, the fall and all. Long enough for the car to come back to the gap and see it.
  static let lasts = 7.0
  /// The first of them, down to the water.
  static let fall = 0.7
  var at: SIMD3<Double>
  var isPart: Bool
  var since = 0.0
}

/// The weather as it is seen. It comes and goes over some seconds, while the rules change at once.
struct Air: Sendable {
  /// How much there is, from 0 to 1.
  var (rain, dust, windy) = (0.0, 0.0, 0.0)
  /// Metres a second to the right, and how far it has blown.
  var (wind, blown) = (0.0, 0.0)
  /// How much snow and dust lies on the car, and how far it leans against the wind, in radians.
  var (snow, dirt, lean) = (0.0, 0.0, 0.0)
  /// How much the sky or the sea shines by itself, from 0 to 1.
  var glow = 0.0
  /// How high the road is. What falls does not jump with the car from one platform to the next.
  var ground = 0.0

  /// Somebody who drives into a way has seen its weather already, so half of it is there at once.
  mutating func enter(_ game: Game) {
    rain = max(rain, game.strength(of: .rain) / 2)
    dust = max(dust, game.strength(of: .dust) / 2)
    windy = max(windy, game.strength(of: .windy) / 2)
  }

  mutating func follow(_ game: Game, step: Double, isStill: Bool) {
    func ease(_ value: inout Double, to goal: Double, over seconds: Double) { value += (goal - value) * min(1, step / seconds) }
    // It stops at the mouth of a tunnel.
    let change = game.isInTunnel ? 0.08 : 1.0
    ease(&rain, to: game.strength(of: .rain), over: change)
    ease(&dust, to: game.strength(of: .dust), over: change)
    ease(&windy, to: game.strength(of: .windy), over: change)
    ease(&wind, to: game.wind, over: 0.4)
    if !isStill { blown += wind * step }
    ease(&snow, to: game.place == .peaks ? rain : 0, over: 8)
    ease(&lean, to: game.isOnPlatform ? 0 : game.wind * windy * 0.02, over: 0.2)
    ease(&ground, to: game.road.last { $0.start <= game.car.z }?.top ?? 0, over: 1)
    ease(&glow, to: !game.track.phenomena.isDisjoint(with: [.aurora, .seaglow]) ? 1 : 0, over: 2)
    // Rain washes it off.
    ease(&dirt, to: dust * (1 - 0.8 * rain), over: 8)
  }
}

/// What a part of the world needs to know to draw itself now.
public struct Moment: Sendable {
  public var game: Game
  public var path: Path
  /// Seconds since the track began, and since the last frame.
  public var clock: Double
  public var step: Double
  public var camera: Camera
  /// From 0 in daylight to 1 at night. What the player must see shines by itself in the dark.
  public var dark: Float

  /// How much lamps shine, from 0 at midday to 1 when the sun is down.
  var lamps: Float = 0

  public var shot = Shot.driving
  /// How far each part that was just bought still is from its place on the car, from 1 to 0.
  var arriving: [Change: Float] = [:]
  /// What was just taken off, from the car as it was, and how far away it is, from 0 to 1.
  var leaving: [(change: Change, game: Game, share: Float)] = []
  var bench = Bench()
  var splash: Splash?
  var air = Air()
  /// How the car is held in a shot that is not from the track.
  var pose: Pose?

  /// With Reduce Motion, what moves without a reason in the game stands still.
  public var isStill = false
  /// Nuts and `×` have a dark edge.
  public var isEdged = false

  /// The clock for such movement.
  var idle: Double { isStill ? 0 : clock }

  /// Whether something at this place along the track can be seen.
  public func isNear(_ z: Double, behind: Double = 30, ahead: Double = 260) -> Bool {
    z > game.car.z - behind && z < game.car.z + ahead
  }
}

/// A part of the world: the terrain, the contraption, the trees. Its meshes are made once for each
/// track, and only the batches for each frame.
public protocol Part: Sendable {
  init(track: Track, path: Path)
  var meshes: [Mesh] { get }
  mutating func batches(at moment: Moment) -> [Batch]
}

/// Everything there is to draw. Both the app and `Preview` draw this and nothing else.
public struct Frame: Sendable {
  public var camera: Camera
  public var light: Light
  /// Towards the sun, on the tilted mountain.
  public var sun: SIMD3<Float>
  /// The mountain is drawn flat, and the sky is tilted instead. This is what is really up.
  public var worldUp: SIMD3<Float>
  public var clock: Float
  /// What is seen below the edge of the sky, lit as it is now.
  public var water: SIMD3<Float>
  /// From 0 in daylight to 1 at night, when what the light falls on has little colour left.
  public var dark: Float
  /// What the weather does to the view: how thick the haze is, from 0 to 1.
  public var haze: Float
  /// How much of the sky has clouds, from 0 to 1, and how far they have drifted.
  public var clouds: SIMD2<Float>
  /// How much of the sun and the stars the rain or the snow hides, from 0 to 1.
  public var rain: Float
  /// The sea of fog: how high up it reaches, and how much it covers, from 0 to 1.
  public var fog: SIMD2<Float>
  /// How bright the northern lights are, from 0 to 1, and how much higher they are than on the road.
  public var aurora: SIMD2<Float>
  /// The ground nearby, lit as it is now, as metal reflects it.
  public var earth: SIMD3<Float>
  public var edges: Edges
  public var batches: [Batch]
}

/// The whole world for one track.
public struct World: Sendable {
  /// How steep the mountain is, in radians.
  public static let slope: Float = 0.2

  /// Whether it is night in the game.
  public var isNight: Bool { sun.map { Daytime(altitude: $0.altitude, azimuth: $0.azimuth) == .night } ?? false }

  public let meshes: [Mesh]
  private var path: Path
  private var ways: Int
  private var parts: [any Part]
  private let firstMesh: [Int]
  private var camera = Camera()
  private var clock = 0.0
  private var edges = Edges()
  /// The level of all that was on the car in the last frame of the workshop, and when what is new began to arrive.
  private var worn: [Change: Int]?
  private var arrivals: [Change: Double] = [:]
  private var lastOnBench: Game?
  private var departures: [(change: Change, game: Game, start: Double)] = []
  /// How long a part takes, in seconds.
  static let arrival = 0.6
  static let departure = 0.35
  /// The haze, and how much of the sun is left. They change slowly, also when the weather does not.
  private var air: SIMD2<Float>?
  private var weather: Air?
  private var fog: SIMD2<Float>?
  private var splash: Splash?
  private var last: (car: SIMD3<Double>, falls: Int, parts: Int, bounces: Int)?
  /// Where the sun is drawn. It moves when a way leads into another time of the day.
  private var sun: (altitude: Double, azimuth: Double)?
  /// For Reduce Motion: no tilt, jolts or idle movement. What must be seen is the same.
  public var isStill = false
  /// For colour blindness: a dark edge around nuts and `×`, which only their colour sets apart from the road and the sky.
  public var isEdged = false

  public init(track: Track) {
    path = Path(track)
    ways = track.ways.count
    let kinds: [any Part.Type] = [Blocks.self]
    parts = []
    var meshes: [Mesh] = []
    var firstMesh: [Int] = []
    for kind in kinds {
      let part = kind.init(track: track, path: path)
      firstMesh.append(meshes.count)
      meshes += part.meshes
      parts.append(part)
    }
    self.meshes = meshes
    self.firstMesh = firstMesh
  }

  /// What the car is seen in between the lamps of a tunnel.
  private static let lamplight: Light = {
    var light = Light(altitude: -14)
    (light.zenith, light.horizon) = (Palette.light * 0.05, Palette.light * 0.12)
    (light.ambient, light.sun) = (Palette.light * 0.35 + 0.22, .zero)
    return light
  }()

  /// `shape` is the width of the view divided by its height.
  /// In the workshop the car stands still and is seen as `bench` says.
  public mutating func frame(
    _ game: Game, step: Double, sun: Sun, shape: Float, shot: Shot = .driving, bench: Bench = Bench()
  ) -> Frame {
    let isWorkshop = shot == .workshop
    var game = game
    var pose = Pose(shot)?.above(game.place.setting.depth)
    // What is seen is around the platform the car leaves, and the last one is as far as the road is known.
    if pose != nil { game.place(on: shot == .leap ? game.track.platforms.count - 1 : 1) }
    // There is more of the track after a choice. What is seen already is the same, and so are the meshes.
    if ways != game.track.ways.count {
      ways = game.track.ways.count
      path = Path(game.track)
      parts = [Blocks(track: game.track, path: path)]
      // The way had this haze already when it was seen from the other.
      if let before = air { air?.x = max(before.x, Blocks.air(game).x) }
      weather?.enter(game)
    }
    clock += step
    var sun = moved(sun, in: game.track, step: step)
    // The hour is the real one, and the light comes from where the car is seen best.
    if isWorkshop { sun.azimuth = sun.altitude < 0 ? 330 : 150 }
    let fog = sea(game, step: step)
    edges.follow(game, step: step, isStill: isStill)
    camera.isLively = !isStill
    switch shot {
    case .driving: camera.follow(game, on: path, step: step, shape: shape)
    case .workshop: camera.stand(before: path.place(game.car), on: bench)
    case .preview: camera.overlook(game.track, on: path, shape: shape)
    case .edge, .leap, .fall:
      if let still = pose {
        camera.look(at: still, from: game.platform.edge(on: path), shape: shape)
        if !isStill { pose = still.moved(by: clock) }
      }
    }
    var moment = Moment(
      game: game, path: path, clock: clock, step: step, camera: camera,
      dark: Float(max(0, min(1, -sun.altitude / 5))), shot: shot, isStill: isStill, isEdged: isEdged)
    moment.arriving = arriving(game, isWorkshop: isWorkshop)
    moment.leaving = departures.map { ($0.change, $0.game, Float(pow((clock - $0.start) / Self.departure, 2))) }
    moment.bench = bench
    moment.pose = pose
    moment.lamps = Float(max(0, min(1, (15 - sun.altitude) / 12)))
    // The car is put back at once, so where it was is what the last frame saw.
    splash?.since += step
    if let last, game.tally.falls > last.falls { splash = Splash(at: last.car, isPart: game.parts < last.parts) }
    // It is on the water already.
    if let last, game.tally.bounces > last.bounces { splash = Splash(at: last.car, isPart: false, since: Splash.fall + step) }
    if splash.map({ $0.since > Splash.lasts }) ?? false { splash = nil }
    last = (game.car, game.tally.falls, game.parts, game.tally.bounces)
    moment.splash = splash
    // What is there when the track begins has been there for long.
    var weather = weather ?? Air()
    weather.follow(game, step: self.weather == nil ? 60 : step, isStill: isStill)
    if self.weather == nil { weather.blown = 0 }
    // The workshop is dry and calm.
    if isWorkshop { weather = Air() }
    self.weather = weather
    moment.air = weather
    var batches: [Batch] = []
    for index in parts.indices {
      for var batch in parts[index].batches(at: moment) where !batch.instances.isEmpty {
        batch.mesh += firstMesh[index]
        batches.append(batch)
      }
    }
    var wanted = Blocks.air(game)
    // The place is calm behind the car.
    if isWorkshop { wanted.x = 0.75 }
    // Thinner than when it is driven, so that the track can be seen through it.
    if shot == .preview { wanted.x /= 2 }
    // And in a slope, which has a longer view than the rest of the track.
    wanted.x *= 1 - 0.5 * Float(game.track.steepness(at: game.car.z) * 10)
    let air = isWorkshop ? wanted : air.map { $0 + (wanted - $0) * Float(min(1, step * 1.5)) } ?? wanted
    self.air = air
    // The sun is out where there is a rainbow.
    let overcast = Float(weather.rain) * (game.track.phenomena.contains(.rainbow) ? 0.4 : 1)
    var light = Light(altitude: sun.altitude)
    light.sun *= air.y
    let palette = Palette(game.place)
    let towards = Self.onSlope(sun)
    // Clouds take the light out of the sky, and most of its colour.
    var sky = palette.sky(at: sun.altitude)
    sky += (SIMD3<Float>(0.94, 1, 1.05) * sky.brightness - sky) * 0.6 * overcast
    // As light as it was, so that the dust does not shine at night.
    let sand = Palette.sand * (sky.brightness / Palette.sand.brightness)
    // Fog has the colour of the sky.
    let dust = game.isInFog ? 0 : Float(game.dust)
    sky += (sand - sky) * 0.8 * dust
    let blue = 0.35 * air.y * (1 - dust)
    light.zenith = sky * (0.35 + 0.65 * air.y - blue) + light.zenith * blue
    light.horizon = sky * (0.35 + 0.65 * air.y)
    // The eye gets used to the lamps in a tunnel. It has when the place is changed, so that no light is seen to jump, and it
    // is out again before the car is.
    if let tunnel = game.track.tunnel {
      let (into, out) = ((game.car.z - tunnel.range.lowerBound) / (tunnel.turn - tunnel.range.lowerBound - 0.5), 1 - (game.car.z - tunnel.turn - 1.5) / 14)
      let share = Float(max(0, min(1, into, out)))
      for side in [\Light.zenith, \.horizon, \.ambient, \.sun] { light[keyPath: side] += (Self.lamplight[keyPath: side] - light[keyPath: side]) * share }
    }
    let onGround = light.ambient + light.sun * max(0, towards.y).squareRoot()
    // As bright as the water that is drawn.
    let water = Palette.atNight(palette.ground, dark: moment.dark) * onGround
    let earth = Palette.atNight(palette.cap, dark: moment.dark) * onGround
    return Frame(
      camera: camera, light: light, sun: towards,
      worldUp: [0, cos(Self.slope), -sin(Self.slope)], clock: Float(moment.idle), water: water, dark: moment.dark,
      haze: air.x, clouds: [max(overcast, 0.5 * Float(weather.windy)), Float(weather.blown) * 0.02], rain: overcast,
      fog: isWorkshop ? .zero : fog,
      aurora: [game.place == .peaks ? Float(weather.glow) * moment.dark : 0, pose?.aurora ?? 0], earth: earth,
      edges: shot == .driving ? edges : Edges(), batches: batches)
  }

  /// Where the signs of what is on the car stand around it, on the page that `bench` has.
  public func around(_ game: Game, on bench: Bench) -> Around {
    var camera = Camera()
    camera.stand(before: path.place(game.car), on: bench)
    let (blocks, spots) = Blocks(track: game.track, path: path).standing(game, on: bench)
    let owned = Change.allCases.filter(game.changes.contains)
    return Around(owned, on: blocks, spots: spots, seen: Around.View(camera, size: bench.stand.size), in: bench.stand.room)
  }

  /// Fast at first, and slowly into place. What was on the car when the workshop opened is there already.
  private mutating func arriving(_ game: Game, isWorkshop: Bool) -> [Change: Float] {
    guard isWorkshop else {
      (worn, arrivals, departures, lastOnBench) = (nil, [:], [], nil)
      return [:]
    }
    let now = Dictionary(uniqueKeysWithValues: game.changes.map { ($0, game.level($0)) })
    if let worn, !isStill {
      let new = now.keys.filter { worn[$0] == nil }
      for change in new.isEmpty ? now.keys.filter({ now[$0]! > worn[$0]! }) : new { arrivals[change] = clock }
    }
    // The wheels and the car itself stay, whatever is done to them.
    if let worn, let before = lastOnBench, !isStill {
      for change in worn.keys where now[change] == nil && ![.steering, .springs, .tripod].contains(change) {
        departures.append((change, before, clock))
      }
    }
    departures.removeAll { clock - $0.start >= Self.departure }
    (worn, lastOnBench) = (now, game)
    arrivals = arrivals.filter { now[$0.key] != nil && clock - $0.value < Self.arrival }
    return arrivals.mapValues { Float(pow(1 - (clock - $0) / Self.arrival, 3)) }
  }

  /// The real sun, or where it is at the time that a way led into.
  private mutating func moved(_ real: Sun, in track: Track, step: Double) -> Sun {
    var goal = (altitude: real.altitude, azimuth: real.azimuth)
    if track.hasOwnDaytime {
      goal =
        switch track.daytime {
        case .night: (-16, 330)
        case .morning: (12, 100)
        case .midday: (42, 180)
        case .evening: (7, 258)
        }
    }
    let share = sun == nil ? 1 : min(1, step * 1.2)
    let from = sun ?? goal
    let now = (
      altitude: from.altitude + (goal.altitude - from.altitude) * share,
      azimuth: from.azimuth + (goal.azimuth - from.azimuth) * share)
    sun = now
    var shown = real
    (shown.altitude, shown.azimuth) = now
    return shown
  }

  /// It lies a little below the road that can be seen, or down in the streets, and is gone where the road goes down into it: there it is
  /// all around, and is haze.
  private mutating func sea(_ game: Game, step: Double) -> SIMD2<Float> {
    let (track, z) = (game.track, game.car.z)
    let ahead = track.platforms.filter { platform in
      platform.end > z - 10 && platform.start < z + 130 && !track.fog.contains { $0.overlaps(platform.start...platform.end) }
    }
    let isDown = track.fog.contains { $0.lowerBound < z + 50 && $0.upperBound > z }
    let isThere = !track.phenomena.isDisjoint(with: [.fogsea, .streetfog]) && !isDown
    let below: Float = game.place == .roofs ? 4.5 : 3
    let top = ahead.map { Float($0.top) + path.height(at: $0.centre.z) }.min().map { $0 - below }
    let from = fog ?? [top ?? 0, isThere ? 1 : 0]
    let share = Float(min(1, step * 1.5))
    let now: SIMD2<Float> = [
      from.x + ((top ?? from.x) - from.x) * share, from.y + ((isThere ? 1 : 0) - from.y) * min(1, share * 2),
    ]
    fog = now
    return now.y < 0.01 ? [now.x, 0] : now
  }

  /// The track starts to the south, so the sun rises on the left and is ahead at midday.
  private static func onSlope(_ sun: Sun) -> SIMD3<Float> {
    let altitude = Float(sun.altitude) * .pi / 180
    let azimuth = Float(sun.azimuth) * .pi / 180
    let level = SIMD3<Float>(
      -sin(azimuth) * cos(altitude), sin(altitude), -cos(azimuth) * cos(altitude))
    return [
      level.x, level.y * cos(slope) + level.z * sin(slope),
      level.z * cos(slope) - level.y * sin(slope),
    ]
  }
}
