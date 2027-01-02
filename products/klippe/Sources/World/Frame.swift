import Driving
import Foundation
import Shapes
import Sky
import Synchronization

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
  /// What they are part of, for what moves each on its own.
  public enum Of: Sendable { case land, floor, ledge, car }
  public var of: Of

  public init(mesh: Int, instances: [Instance], of: Of = .land) {
    (self.mesh, self.instances, self.of) = (mesh, instances, of)
  }
}

/// What a picture is for.
public enum Shot: Sendable {
  case driving
  /// The car on the ledge at the end of the track, seen from outside, with room for what the workshop shows.
  case workshop
  /// The same, seen from behind the car, under the tracks to choose from.
  case ledge
  /// The car on the ledge before a track, about to tip over the edge. The front page.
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
  /// How much of the dust is left with the lamps of the car.
  var throughLamps = 1.0
  /// How far it leans with the road, in radians, how far its nose is up, and how high its stone is there over the top of the platform.
  var (tilt, nose, lift) = (0.0, 0.0, 0.0)
  /// How high the road is. What falls does not jump with the car from one platform to the next.
  var ground = 0.0

  mutating func follow(_ game: Game, step: Double, isStill: Bool) {
    func ease(_ value: inout Double, to goal: Double, over seconds: Double) { value += (goal - value) * min(1, step / seconds) }
    // It stops at the mouth of a tunnel.
    let change = game.isInTunnel ? 0.08 : 1.0
    ease(&rain, to: game.strength(of: .rain), over: change)
    ease(&dust, to: game.strength(of: .dust), over: change)
    ease(&windy, to: game.strength(of: .windy), over: change)
    ease(&wind, to: game.wind, over: 0.4)
    ease(&throughLamps, to: game.dustThroughLamps, over: 1)
    if !isStill { blown += wind * step }
    ease(&snow, to: game.place == .peaks ? rain : 0, over: 8)
    ease(&lean, to: game.isOnPlatform ? 0 : game.wind * windy * 0.02, over: 0.2)
    let (car, on) = (game.car, game.lastPlatform)
    let isOn = game.isOnPlatform && !game.isBelow
    func stone(_ ahead: Double) -> Double { isOn ? game.track.lift(on: on, x: car.x, z: car.z + ahead) : 0 }
    ease(&tilt, to: isOn ? game.track.tilts[on] ?? 0 : 0, over: 0.05)
    ease(&nose, to: atan2(stone(1.2) - stone(-1.2), 2.4), over: 0.05)
    ease(&lift, to: stone(0), over: 0.03)
    ease(&ground, to: game.road.last { $0.start <= game.car.z }?.top ?? 0, over: 1)
    ease(&glow, to: !game.track.phenomena.isDisjoint(with: [.aurora, .seaglow]) ? 1 : 0, over: 2)
    // Rain washes it off.
    ease(&dirt, to: dust * (1 - 0.8 * rain), over: 8)
  }
}

/// The pillars of dust along one way. They go over to the next way when it has the storm too, and otherwise sink where
/// they are, before there are any along another.
struct Storm: Sendable {
  private var path: Path
  private var ways: Int
  /// The way before the last choice, and how far they have come from it, from 0 to 1.
  private var from: Path?
  private var over = 1.0
  /// How much they have risen, from 0 to 1.
  private(set) var share = 0.0

  init(_ path: Path, ways: Int) { (self.path, self.ways) = (path, ways) }

  mutating func follow(_ track: Track, on path: Path, step: Double) {
    let isDusty = track.phenomena.contains(.duststorm)
    if share == 0 {
      (self.path, ways, from) = (path, track.ways.count, nil)
    } else if isDusty, ways != track.ways.count {
      (from, self.path, ways, over) = (self.path, path, track.ways.count, 0)
    }
    over = min(1, over + step / 2)
    let isThere = ways == track.ways.count && isDusty
    share = max(0, min(1, share + (isThere ? step : -step) / 2))
  }

  func transform(at place: SIMD3<Double>, turn: Float, scale: SIMD3<Float>) -> Transform {
    var to = path.transform(at: place, turn: turn, scale: scale)
    guard let from, over < 1 else { return to }
    let was = from.transform(at: place, turn: turn, scale: scale)
    let much = Float(over * over * (3 - 2 * over))
    (to.x, to.y, to.z, to.w) = (
      was.x + (to.x - was.x) * much, was.y + (to.y - was.y) * much, was.z + (to.z - was.z) * much,
      was.w + (to.w - was.w) * much)
    return to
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
  var stance = Stance()
  var trail = Trail()
  var land = Land()
  /// To the right of the road where the car is, for what goes over all of the place.
  var side: SIMD3<Float> = [1, 0, 0]
  /// What the clocks show.
  var hour = 3.0
  var bench = Bench()
  var doing = Car.Doing()
  var splash: Splash?
  /// While driving, and the nut of it in the workshop.
  var hanging: Hanging?
  var roll = 0.0
  var air = Air()
  var storm: Storm?
  /// How the car is turned, when it is not only by its driving.
  var twist: Twist?
  /// The ledges, how far ahead of its place the front of each is, and how much there is on each side of it.
  var ledges: [(ledge: Ledge, out: Double, beside: Double)] = []
  /// How much this is a page and not the road, from 0 to 1.
  var page: Float = 0

  /// With Reduce Motion, what moves without a reason in the game stands still.
  public var isStill = false
  /// Nuts have a dark edge.
  public var isEdged = false

  /// How much the dust hides of another way, from 0 to 1.
  func dust(over way: Track) -> Float { Float(game.strength(of: .dust, on: way) * air.throughLamps) }

  /// The clock for such movement.
  var idle: Double { isStill ? 0 : clock }

  /// How much light of its own a thing there gets from the lamps of the car, from 0 to 1. A secret needs level 2. It moves
  /// slowly, as what sends light back to one who goes by, and never goes out.
  func glint(at z: Double, from needed: Int = 1) -> Float {
    Float(game.glint(at: z, from: needed) * (0.8 + 0.2 * sin(idle * 2.5 + z)))
  }

  /// Whether something at this place along the track can be seen.
  public func isNear(_ z: Double, behind: Double = 30, ahead: Double = 260) -> Bool {
    z > game.car.z - behind && z < game.car.z + ahead
  }
}

/// A part of the world: the terrain, the contraption, the trees. Its meshes are the
/// same for all tracks, and only the batches are made for each frame.
public protocol Part: Sendable {
  init(track: Track, path: Path)
  static var meshes: [Mesh] { get }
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
  /// What is seen below the edge of the sky, lit as it is now, and how much lower that is where the land goes down.
  public var water: SIMD4<Float>
  /// From 0 in daylight to 1 at night, when what the light falls on has little colour left.
  public var dark: Float
  /// What the weather does to the view: how thick the haze is, from 0 to 1.
  public var haze: Float
  /// Metres from the eye to where the haze is full.
  public var sight: Float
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
  /// The front of the ledge the car is on or was on last, at the top and with the way ahead along z, and of which place it is.
  public var ledge: Transform
  public var place: Biome
  /// The light of the car on the road: where it comes from and how many metres it reaches, and then which way and how strong it
  /// is, from 0 in daylight to 1 at night.
  public var beam: SIMD4<Float>
  public var beamWay: SIMD4<Float>
  public var batches: [Batch]
  /// How much of the speed streaks to lay on the screen, from 0 to 1.
  public var rush: Float = 0
}

/// The world after each of the next ways, built in the background before one is chosen, since that takes longer than a frame.
final class Coming: Sendable {
  /// Metres before the choice where it begins, some seconds at full speed.
  static let before = 150.0
  private let built = Mutex<[(track: Track, blocks: Blocks)]>([])

  init(_ game: Game) {
    Task.detached(priority: .userInitiated) { [weak self] in
      for side in game.track.nextChoice?.sides ?? [] where self != nil {
        let track = game.track(after: side).atRest
        let blocks = Blocks(track: track, path: Path(track))
        self?.built.withLock { $0.append((track, blocks)) }
      }
    }
  }

  /// Nothing when it is not finished, or when the car has changed since and the track with it.
  func blocks(for track: Track) -> Blocks? { built.withLock { $0.first { $0.track == track.atRest }?.blocks } }
}

/// The whole world for one track.
public struct World: Sendable {
  /// How steep the mountain is, in radians.
  public static let slope: Float = 0.2

  /// Whether it is night in the game.
  public var isNight: Bool { sun.map { Daytime(altitude: $0.altitude, azimuth: $0.azimuth) == .night } ?? false }

  private static let kinds: [any Part.Type] = [Blocks.self]
  /// The same for all tracks, so that one can follow another without a wait.
  public static let meshes = kinds.flatMap { $0.meshes }
  static let bounds = meshes.map(\.bounds)
  private static let firstMesh = kinds.indices.map { index in kinds[..<index].reduce(0) { $0 + $1.meshes.count } }
  private(set) var path: Path
  private var ways: Int
  private var parts: [any Part]
  private(set) var coming: Coming?
  /// How many worlds were taken from those built ahead.
  private(set) var taken = 0
  private var camera = Camera()
  /// On the way to the road, what is seen is not yet what the camera behind the car sees.
  private var shownCamera: Camera?
  private var clock = 0.0
  private var motion = Motion()
  private var trail = Trail()
  private var land = Land()
  /// What the clocks show, from 0 to 24, where the track has no time of its own.
  public var hour = 3.0
  /// Seconds since anything was touched on the page, and whether the car is held in the hand.
  public var (untouched, isHeld) = (0.0, false)
  /// Birds flew up from the road in this frame.
  public var isFlockUp: Bool { land.isFlockUp }
  /// Seconds from when a part is bought until it is fast.
  public static let fastening = Motion.fast
  /// Which thumbs are down, while the car waits for them.
  public var thumbs: (left: Bool, right: Bool)?
  /// The track is chosen, and the car is ready to leap.
  public var isReady = false
  /// The pictures of the tracks hang over the car, and the ground goes on to them.
  var isUnderPictures = false
  /// How far ahead of its place the front of the ledge was in the last frame, and when the shot began.
  private var front = (now: 0.0, first: 0.0)
  /// The haze, how much of the sun is left, and `sight`. They change slowly, also when the weather does not.
  private var air: SIMD3<Float>?
  private var weather: Air?
  private var storm: Storm?
  private var fog: SIMD2<Float>?
  private var splash: Splash?
  private var hanging = Hanging()
  /// The nuts the track paid, before and after they were multiplied. It is set when the car has come down at the finish, and
  /// then they are counted.
  public var paid: (before: Int, after: Int)?
  /// The place the nut goes to then, which is right below the thread. `Stand` says how it is measured.
  public var purse = Stand.phone.purse()
  /// The screen is that of an iPhone on its side, as `Stand.isLow` says.
  public var isLow = false
  /// The page of the workshop is there, or about to be, and has room for the nut, and how far that is turned there, in degrees.
  public var hasPurse = true
  /// What is on that page comes into view, or has. The nut is let go by this, and never by a time of its own.
  public var isPageOpen = true
  /// Seconds from the road until it does, when nobody touches the screen.
  public static let pageComes = 1.2
  /// How hard the nut hit the ground in this frame, from 0 to 1, or nothing.
  public var nutHit: Double? { hanging.hit }
  /// The spark plug that a fall took, until it is left behind.
  var loose: Hanging.Loose? { hanging.left }
  /// Where it is while it falls: how far up from the middle of the screen, in half heights, and how wide it is.
  public private(set) var nutFall: SIMD2<Float>?
  public var roll = 0.0
  /// Seconds since they began to be counted, or nothing when they are not.
  public var paying: Double? { hanging.paying.flatMap { $0 < 0 ? nil : $0 } }
  /// Where there is room beside the nuts while they are counted, from the upper right corner of a screen of so many points: left of
  /// them, and below the island of a phone that is upright. `trailing` is what the phone has over that edge.
  public static func besideNuts(width: Double, height: Double, trailing: Double) -> (x: Double, y: Double) {
    let page = SIMD2(Float(width), Float(height))
    let size = Hanging.Layout.size(page / 2)
    return (Double(Stand.nut(in: page, trailing: Float(trailing)) + 0.375 * size), Double(size) * (width < height ? 0.38 : 0.18))
  }
  /// Whether they have been counted, and the car can go on to the workshop.
  public var isPaid: Bool { hanging.isPaid }
  private var doing = Car.Doing()
  private var cloud: Cloud?
  /// It came through the cloud, and goes on from the last picture also when the shot is the same.
  private var isPutElsewhere = false
  private var last: (car: SIMD3<Double>, falls: Int, bounces: Int)?
  /// Where the sun is drawn. It moves when a way leads into another time of the day.
  private var sun: (altitude: Double, azimuth: Double)?
  /// Another hour than what the track and the real sun say, while a sign makes it night.
  public var lowered: (altitude: Double, azimuth: Double)?
  /// What was seen in the last frame, and the way from the shot before it.
  private var seen: (shot: Shot, aim: Aim, twist: Twist, page: Float, at: SIMD3<Double>)?
  private var move: Move?
  private var fall: Fall?
  private var flight: Flight?
  /// Nothing goes from one shot to the next any more.
  public var isSettled: Bool { move == nil }
  /// What hung over the picture of the track when it was chosen, and seconds since the car left.
  var leaving: (tells: Tells, since: Double)?
  /// The last picture was this one, and not on the way to it.
  func isSettled(at shot: Shot) -> Bool { seen?.shot == shot && move == nil }
  /// For Reduce Motion: no tilt, jolts or idle movement. What must be seen is the same.
  public var isStill = false
  /// For colour blindness: a dark edge around nuts, which only their colour sets apart from the road and the sky.
  public var isEdged = false

  public init(track: Track) {
    path = Path(track)
    ways = track.ways.count
    parts = Self.kinds.map { [path] in $0.init(track: track, path: path) }
  }

  /// The same with another track, which goes on from what is seen of the car in the last one.
  public init(track: Track, after last: World?) {
    self.init(track: track)
    guard let last else { return }
    (seen, move, clock, camera, motion) = (last.seen, last.move, last.clock, last.camera, last.motion)
    (isStill, isEdged, hour) = (last.isStill, last.isEdged, last.hour)
    land = Land(after: last.land)
    guard last.cloud != nil else { return }
    // The light on the cloud goes on, and the camera on the road begins where the car is.
    (cloud, sun, camera, isPutElsewhere) = (last.cloud, last.sun, Camera(), true)
  }

  /// The car falls into a cloud, on its way to another track. When `isCovered`, the world of that is made after this one.
  public mutating func enterCloud() { cloud = isStill ? nil : Cloud() }
  /// Nothing is seen but the car and the cloud.
  public var isCovered: Bool { cloud.map { $0.since >= Cloud.covers } ?? true }

  /// All that stands still along the way the car is on.
  private func rocks(_ game: Game) -> [Rock.Solid] { parts.lazy.compactMap { ($0 as? Blocks)?.sides[game.place]?.rocks[0].solids }.first ?? [] }

  /// Goes to the end of the movement at once, for a touch that does not want to wait.
  public mutating func settle() { move?.since = .infinity }
  /// And this is for one that waits for the movement.
  mutating func hasten(by step: Double) { move?.since += step }

  /// The car is seen as it stands in the other world.
  mutating func stand(as other: World) { motion = other.motion }
  /// How much snow and dust lies on the car.
  var coat: SIMD2<Double> {
    get { weather.map { [$0.snow, $0.dirt] } ?? .zero }
    set {
      weather?.snow = newValue.x
      weather?.dirt = newValue.y
    }
  }

  /// What the car is seen in between the lamps of a tunnel.
  private static let lamplight: Light = {
    var light = Light(altitude: -14)
    (light.zenith, light.horizon) = (Palette.light * 0.05, Palette.light * 0.12)
    (light.ambient, light.sun) = (Palette.light * 0.35 + 0.22, .zero)
    return light
  }()

  /// `shape` is the width of the view divided by its height.
  /// In the workshop the car is seen as `bench` says.
  public mutating func frame(
    _ game: Game, step: Double, sun: Sun, shape: Float, shot: Shot = .driving, bench: Bench = Bench()
  ) -> Frame {
    var game = game
    // There is more of the track after a choice. What is seen already is the same, and so are the meshes.
    if ways != game.track.ways.count {
      ways = game.track.ways.count
      let ahead = coming?.blocks(for: game.track)
      taken += ahead == nil ? 0 : 1
      let blocks = ahead ?? Blocks(track: game.track, path: Path(game.track))
      (path, parts, coming) = (blocks.path, [blocks], nil)
      // The way had this haze already when it was seen from the other.
      let seen = Blocks.haze(dust: Float(game.strength(of: .dust) * (weather?.throughLamps ?? 1)))
      if let before = air { air?.x = max(before.x, seen, Blocks.air(game).x) }
    }
    if shot == .driving, coming == nil, let choice = game.track.nextChoice, game.car.z > choice.z - Coming.before { coming = Coming(game) }
    clock += step
    let sun = moved(sun, in: game.track, at: game.place, step: step)
    let fog = sea(game, step: step)
    camera.isLively = !isStill
    let hold = see(&game, as: shot, on: bench, step: step, shape: shape)
    var moment = Moment(
      game: game, path: path, clock: clock, step: step, camera: shownCamera ?? camera,
      dark: Float(max(0, min(1, -sun.altitude / 5))), shot: shot, isStill: isStill, isEdged: isEdged)
    switch shot {
    case .driving: motion.drive(game, thumbs: thumbs, step: step, isStill: isStill)
    case .workshop: motion.stand(game, on: bench, step: step, isStill: isStill)
    case .ledge: motion.wait(isReady: isReady, step: step, isStill: isStill)
    case .edge, .leap, .fall: motion.wait(isReady: false, step: step, isStill: isStill)
    }
    moment.stance = motion.stance
    if shot == .driving { trail.follow(game, step: step, isStill: isStill) } else { trail = Trail() }
    moment.trail = trail
    moment.bench = bench
    (moment.twist, moment.page, moment.ledges) = hold
    moment.lamps = Float(max(0, min(1, (15 - sun.altitude) / 12)))
    moment.side = path.transform(at: [0, 0, game.car.z]).x.xyz.normalized
    moment.hour = game.track.hasOwnDaytime ? sun.azimuth / 15 : hour
    land.follow(
      game, step: step, shot: shot, isDay: sun.altitude > 3 && game.place.setting.hour == nil, areLampsLit: moment.lamps > 0, untouched: untouched, isHeld: isHeld,
      isStill: isStill)
    if land.isSwitching, let window = parts.lazy.compactMap({ $0 as? Blocks }).first?.window(near: game) { land.turn(window) }
    moment.land = land
    // The car is put back at once, so where it was is what the last frame saw.
    splash?.since += step
    if let last, game.tally.falls > last.falls, shot == .driving { splash = Splash(at: last.car) }
    // It is on the water already.
    if let last, game.tally.bounces > last.bounces { splash = Splash(at: last.car, since: Splash.fall + step) }
    if splash.map({ $0.since > Splash.lasts }) ?? false { splash = nil }
    last = (game.car, game.tally.falls, game.tally.bounces)
    moment.splash = splash
    let hasPlace = shot == .workshop && hasPurse && cloud == nil
    hanging.follow(game, isDriving: shot == .driving, hasPlace: hasPlace, isOpen: isPageOpen, paid: paid, step: step, isStill: isStill)
    hanging.aim(at: purse, half: moment.camera.half, isLow: isLow)
    nutFall = hanging.fall(on: moment.camera.half)
    hanging.lose(from: moment.camera, beside: game, on: path, step: step)
    // The same nut all the way, for as long as the workshop is there.
    if shot == .driving || hanging.isInWorkshop { (moment.hanging, moment.roll) = (hanging, roll) }
    // What is there when the track begins has been there for long.
    var weather = weather ?? Air()
    weather.follow(game, step: self.weather == nil ? 60 : step, isStill: isStill)
    if self.weather == nil { weather.blown = 0 }
    var storm = storm ?? Storm(path, ways: ways)
    storm.follow(game.track, on: path, step: self.weather == nil ? 60 : step)
    (self.weather, self.storm) = (weather, storm)
    (moment.air, moment.storm) = (weather, storm)
    // On a page that stands still, all of it is as it is in the workshop.
    if shot == .driving { doing.follow(game, clock: clock, step: step, isStill: isStill) } else { doing = Car.Doing(clock: isStill ? 0 : Float(clock)) }
    moment.doing = doing
    let ledge = game.track.after.flatMap { game.car.z > $0.edge.z - Ledge.deep - 2 ? $0 : nil } ?? game.track.before
    var batches: [Batch] = []
    if let one = hanging.left {
      let place = path.transform(at: one.place, turn: 0.3, pitch: Float(one.tip))
      batches += Nut.times([0: one.words], at: place, size: Float(one.size), dark: moment.dark)
    }
    for index in parts.indices {
      for var batch in parts[index].batches(at: moment) where !batch.instances.isEmpty {
        batch.mesh += Self.firstMesh[index]
        batches.append(batch)
      }
    }
    cloud?.since += step
    if cloud?.since ?? 0 > Cloud.lasts { cloud = nil }
    if let cloud {
      let lumps = cloud.lumps(before: moment.camera, around: path.place(game.car) + [0, Float(Aim.middle), 0], dark: moment.dark)
      if !lumps.isEmpty { batches.append(Batch(mesh: Self.firstMesh[0] + Scenery.bush.mesh, instances: lumps)) }
    }
    if let (tells, since) = leaving {
      let camera = moment.camera
      batches += tells.drawn(
        on: Tells.Hold(camera, of: tells.page), open: 1, up: Float(since * since) / 0.05 * 200 * tells.page.scale, dark: moment.dark,
        half: camera.half)
      leaving = since < 0.22 ? (tells, since + step) : nil
    }
    let wanted = Blocks.air(game)
    // Before the car is out of a tunnel it is the haze of the place there.
    let air = air.map { $0 + (wanted - $0) * Float(min(1, step * (game.isInTunnel ? 8 : 1.5))) } ?? wanted
    self.air = air
    // The sun is out where there is a rainbow.
    let overcast = Float(weather.rain) * (game.track.phenomena.contains(.rainbow) ? 0.4 : 1)
    var light = game.place.setting.light ?? Light(altitude: sun.altitude)
    light.sun *= air.y
    let palette = Palette(game.place)
    let towards = Self.onSlope(sun)
    // Clouds take the light out of the sky, and most of its colour.
    var sky = palette.sky(at: sun.altitude)
    sky += (SIMD3<Float>(0.94, 1, 1.05) * sky.brightness - sky) * 0.6 * overcast
    // As light as it was, so that the dust does not shine at night.
    let sand = Palette.sand * (sky.brightness / Palette.sand.brightness)
    // Fog has the colour of the sky.
    let dust = game.isInFog ? 0 : Float(weather.dust * weather.throughLamps)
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
    let down = (path.height(at: game.car.z) - path.height(at: game.car.z + 160)) / 160
    // As the road bends ahead, and level with it.
    let (lamp, ahead) = (path.place(game.car + [0, 1.1, 0.5]), path.place(game.car + [0, 1.1, 14]))
    let reach = shot == .driving && moment.dark > 0 ? Float(game.lampReach) : 0
    return Frame(
      camera: shownCamera ?? camera, light: light, sun: towards,
      worldUp: [0, cos(Self.slope), -sin(Self.slope)], clock: Float(moment.idle), water: SIMD4(water, max(0, down)), dark: moment.dark,
      haze: air.x, sight: air.z, clouds: [max(overcast, 0.5 * Float(weather.windy)), Float(weather.blown) * 0.02], rain: overcast,
      fog: fog,
      aurora: [game.place == .peaks ? Float(weather.glow) * moment.dark : 0, Pose.aurora * moment.page], earth: earth,
      ledge: path.transform(at: ledge.edge), place: game.place, beam: SIMD4(lamp, reach),
      beamWay: SIMD4((ahead - lamp).normalized, moment.dark), batches: batches,
      rush: Self.rush(of: game, shot: shot, isStill: isStill))
  }

  /// Where the signs of what is on the car stand around it, on the page that `bench` has.
  public func around(_ game: Game, on bench: Bench) -> Around {
    var (camera, game) = (Camera(), game)
    if game.status != .finished { game.stand(on: game.track.before) }
    camera.stand(before: path.place(game.car), heading: path.heading(at: game.car.z), on: bench)
    let blocks = Blocks(track: game.track, path: path).standing(game, on: bench)
    return Around(Upgrade.allCases.filter { game.level($0) > 0 }, on: blocks, seen: Around.View(camera, size: bench.stand.size), in: bench.stand.room)
  }

  /// Puts the car where the shot has it, and the eye where it sees it, or on its way there from the last shot.
  private mutating func see(
    _ game: inout Game, as shot: Shot, on bench: Bench, step: Double, shape: Float
  ) -> (twist: Twist, page: Float, ledges: [(ledge: Ledge, out: Double, beside: Double)]) {
    if let seen, seen.shot != shot || isPutElsewhere {
      front.first = front.now
      isPutElsewhere = false
      if shot == .fall { fall = Fall(game, among: rocks(game)) }
      if shot == .leap { flight = game.track.after.map { Flight(game, from: $0) } }
      let way = Move.way(from: seen.shot, to: shot, edge: flight?.untilEdge ?? 0)
      move = isStill ? nil : Move(aim: seen.aim, twist: seen.twist, page: seen.page, at: [.edge, .leap].contains(seen.shot) ? seen.at : nil, way: way)
    } else {
      move?.since += step
      if move?.isDone == true { move = nil }
    }

    let (before, after) = (game.track.before, game.track.after)
    // A run that was saved between two tracks is on the ledge before the last one.
    if [.workshop, .ledge].contains(shot), game.status != .finished { game.stand(on: before) }
    var (twist, aim) = (Twist.driven(game), Aim?.none)
    let idle = isStill ? 0 : clock
    switch shot {
    case .workshop:
      // It turns as it comes to a stop.
      let rest = Move.ease(1 - min(1, game.speed / 12.3), 0...1)
      let turn = Float(bench.view.yaw * 180 / .pi) - 180
      twist = twist.to(Twist(turn: turn, sink: twist.sink), rest)
      twist.lean -= 4 * sin(rest * .pi)
    case .edge:
      let pose = Pose(shot)!.moved(by: idle)
      game.stand(on: before)
      game.put(at: before.edge + SIMD3<Double>(pose.at))
      twist = pose.twist
    case .leap:
      let (still, ledge) = (Pose(shot)!, after ?? before)
      let pose = still.moved(by: idle)
      if !isStill { flight?.advance(by: step) }
      let isThere = isStill || flight == nil
      game.put(at: (isThere ? ledge.edge + SIMD3<Double>(still.at) : flight!.at) + SIMD3<Double>(pose.at - still.at))
      twist = isThere ? pose.twist : flight!.twist(pose)
    case .fall:
      var now = fall ?? Fall.cold(game, among: rocks(game))
      if fall == nil || isStill { now.advance(by: max(0, Fall.settled - now.since)) } else { now.advance(by: step) }
      fall = now
      game.put(at: now.at)
      twist = now.twist
    case .driving, .ledge: break
    }
    if let from = move?.at, [.workshop, .ledge].contains(shot) { game.put(at: from + (game.car - from) * Double(move!.turned)) }
    // What the car is on is a little over the road there.
    let ledge = after.map { game.car.z > $0.edge.z - Ledge.deep - Ledge.behind - 2 ? $0 : before } ?? before
    if [.driving, .workshop, .ledge].contains(shot), game.isOnPlatform, abs(game.car.y - ledge.edge.y) < 0.5 {
      game.put(at: game.car + [0, 0.04 * max(0, min(1, (game.car.z - ledge.edge.z + Ledge.deep + Ledge.behind + 1) / 1.5)), 0])
    }

    let (heading, place) = (path.heading(at: game.car.z), path.place(game.car))
    let middle = place + [0, Float(Aim.middle), 0]
    switch shot {
    case .workshop: camera.stand(before: place, heading: heading, on: bench)
    case .ledge: aim = Pose.ledge(shape)
    case .edge, .leap:
      camera.look(at: Pose(shot)!, from: path.transform(at: shot == .edge ? before.edge : ledge.edge), shape: shape)
    case .fall: aim = fall?.aim(shape)
    case .driving: camera.follow(game, on: path, step: step, shape: shape)
    }
    var goal = aim ?? camera.aim(at: middle, heading: heading)
    var page: Float = shot == .driving ? 0 : 1
    if let move {
      goal = move.aim.to(goal, move.share, over: move.way.over)
      twist = move.twist.to(twist, move.turned)
      page = move.page + (page - move.page) * move.share
    }
    if move != nil || aim != nil {
      var held = camera
      held.hold(middle, as: goal, heading: heading, shape: shape) { right, ahead in
        self.lowest(game, right: right, ahead: ahead)
      }
      // While it drives, the camera that follows goes on by itself.
      if shot == .driving { shownCamera = held } else { (camera, shownCamera) = (held, nil) }
    } else {
      shownCamera = nil
    }
    seen = (shot, goal, twist, page, game.car)

    // There are words right under the edge in the workshop, so there it is where the page has it.
    var (out, beside) = (0.0, 0.0)
    if shot == .workshop {
      var standing = Camera()
      standing.stand(before: place, heading: heading, on: bench)
      let front = standing.reach(to: bench.stand.edge, on: bench.stand, from: place, heading: heading)
      out = Double(max(0.5, front)) - (ledge.edge - ledge.stand).z
      if let move { out *= Double(move.share) }
    } else if shot == .ledge, isUnderPictures {
      out = move.map { front.first + (Ledge.ahead - front.first) * Double($0.share) } ?? Ledge.ahead
      // As wide as the page is where the pictures end, which is the furthest away.
      beside = Ledge.beside(11.5 * Double(shape)) * Double(move?.share ?? 1)
    }
    front.now = out
    // A wide page shows more than all of the one a track begins on. It is there the whole time, so that nothing comes or goes.
    let sides = Ledge.beside(8 * Double(shape))
    return (twist, page, [before, after].compactMap { $0 }.map { one in
      (one, one == ledge ? out : 0, max(one == ledge ? beside : 0, one == before ? sides : 0))
    })
  }

  /// How low the eye can be there without going into the road or a ledge: over what it is above, and less the further beside it is.
  private func lowest(_ game: Game, right: Float, ahead: Float) -> Float {
    let (x, z) = (game.car.x + Double(right), game.car.z + Double(ahead))
    let ledges = [game.track.before, game.track.after].compactMap { $0 }.map { ledge in
      (x: ledge.edge.x, half: Ledge.wide / 2, from: ledge.edge.z - Ledge.deep - Ledge.behind, to: ledge.edge.z, top: ledge.edge.y)
    }
    let roads = game.track.platforms.map { (x: $0.centre.x, half: $0.size.x / 2, from: $0.start, to: $0.end, top: $0.top) }
    let over = (ledges + roads).map { one -> Double in
      let aside = max(0, abs(x - one.x) - one.half), along = max(0, one.from - z, z - one.to)
      return one.top + 1.5 - 1.5 * hypot(aside, along)
    }.max() ?? 0
    return Float(over) + path.height(at: z)
  }

  /// The real sun, or where it is at the time that a way led into.
  private mutating func moved(_ real: Sun, in track: Track, at place: Biome, step: Double) -> Sun {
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
    if let hour = place.setting.hour { goal = hour }
    if let lowered { goal = lowered }
    let share = sun == nil || lowered != nil ? 1 : min(1, step * 1.2)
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

  /// Streaks while the car is on the road. None in a jump or before a choice, so the landing stays clear.
  private static func rush(of game: Game, shot: Shot, isStill: Bool) -> Float {
    guard shot == .driving, !isStill, game.isOnPlatform else { return 0 }
    if let choice = game.track.nextChoice, choice.z - game.car.z < 28 { return 0 }
    return Streaks.rush(speed: game.speed)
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
