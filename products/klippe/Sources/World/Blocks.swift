import Driving
import Foundation
import Shapes

/// The whole world as grey blocks, to find out whether the driving is fun. Real models come later.
struct Blocks: Part {
  private static let signs = Signs()
  let meshes = [
    Mesh.roundedBox(radius: 0, steps: 1),
    // A wheel, one metre across and wide, with its axle up.
    Mesh.turned([[0, -0.5], [0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [0.5, 0.5], [0, 0.5]], sides: 16),
  ] + signs.meshes + [spruce, Nut.mesh]
  /// A tree in three steps, one metre high and with a radius of one.
  private static let spruce = Mesh.turned([[0.7, 0], [1, 0.02], [0.45, 0.4], [0.78, 0.4], [0.32, 0.7], [0.55, 0.7], [0.01, 1]], sides: 9)

  let rocks: [Rock]
  private let path: Path
  /// One of the next ways, with other weather than here: where it begins, and which of `rocks` it is.
  private struct Way {
    var track: Track
    var path: Path
    var start: SIMD3<Double>
    var rock: Int
  }
  private var ahead: [Way] = []
  private let drops: [SIMD3<Double>]

  init(track: Track, path: Path) {
    self.path = path
    // The way that is driven, and as much as can be seen of the others: those that were not taken, and
    // all of the next ones.
    var stretches = [Stretch(track: track, path: path, from: -.infinity, to: .infinity)]
    func addWay(_ track: Track, from end: Double) {
      stretches.append(Stretch(track: track, path: Path(track), from: end, to: end + Track.seen))
    }
    for (index, side) in track.ways.enumerated() {
      let before = Track.before(track, choice: index)
      for other in track.choices[index].sides where other != side { addWay(before.taking(other), from: track.choices[index].end) }
    }
    if let choice = track.nextChoice {
      for side in choice.sides {
        let way = track.taking(side)
        addWay(way, from: choice.end)
        // Other weather is seen over the way that has it, long before its sign can be read.
        if way.weather != track.weather, !way.weather.isEmpty {
          let platform = track.platforms[choice.platform(side)]
          let start: SIMD3 = [platform.centre.x, platform.top, platform.start]
          ahead.append(Way(track: way, path: Path(way), start: start, rock: stretches.count - 1))
        }
      }
    }
    rocks = stretches.indices.map { index in
      Rock(stretches[index], beside: stretches.indices.filter { $0 != index }.map { stretches[$0] })
    }
    var random = SeededRandom(state: 1)
    drops = (0..<260).map { _ in .random(in: 0...1, using: &random) }
  }

  mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    if moment.shot == .workshop {
      // A floor as far as can be seen, and the car on it.
      let floor = path.transform(at: game.car - [0, 0.5, 0], scale: [900, 1, 900])
      let pieces = car(game, arriving: moment.arriving) + moment.leaving.flatMap { leaving in
        car(leaving.game, arriving: [leaving.change: leaving.share]).filter { $0.change == leaving.change }
      }
      let boxes = [Instance(floor, grey: 0.5, castsShadow: false)] + framed(moment).flatMap(Self.frame)
      return [
        Batch(mesh: 0, instances: boxes + pieces.filter { !$0.isRound }.map(\.block)),
        Batch(mesh: 1, instances: pieces.filter(\.isRound).map(\.block)),
      ]
    }
    var boxes = rocks.indices.flatMap { index in
      // Dust hides the way that has it, also from here.
      let dust = ahead.first { $0.rock == index }.map { Self.haze(dust: Float(game.dust(on: $0.track))) } ?? 0
      return rocks[index].still.filter { moment.isNear($0.z, behind: 40, ahead: 400) }.map { still in
        var block = still.block
        block.colour.w = dust
        return block
      }
    }
    // A wet road is darker.
    let wet = 1 - 0.35 * Float(game.strength(of: .rain))
    if wet < 1 { for index in boxes.indices { boxes[index].look.x *= wet } }
    let pieces = car(game, dark: moment.dark)
    boxes += pieces.filter { !$0.isRound }.map(\.block)
    let wheels = pieces.filter(\.isRound).map(\.block)
    boxes += weather(moment)
    for way in ahead where moment.isNear(way.start.z) { boxes += weather(over: way, moment) }
    // Straight below, to see where the car will land.
    let below = game.track.platforms.filter {
      $0.start <= game.car.z && $0.end >= game.car.z && abs(game.car.x - $0.centre.x) < $0.size.x / 2 + 0.5
    }.map(\.top).max()
    if let below, game.car.y >= below, !game.isOnPlatform {
      let place = path.transform(at: [game.car.x, below + 0.04, game.car.z], scale: [1.7, 0.04, 3])
      boxes.append(Instance(place, grey: 0.05, castsShadow: false))
    }
    let signs = Self.signs.drawn(game, path: path, dark: moment.dark)
    // Their meshes come after the box and the wheel.
    var plates = (signs.signs + signs.markers).map { Batch(mesh: $0.mesh + 2, instances: $0.instances) }
    let left = game.track.pickups.indices.filter { game.isThere($0) && moment.isNear(game.track.pickups[$0].place.z) }
      .map { game.track.pickups[$0] }
    let nuts = left.filter { $0.kind == .nut }
      .map { nut in
        let swing = 0.3 * Float(sin(moment.idle * 2.2 + nut.place.z))
        return Self.brass(path.transform(at: nut.place, turn: Nut.turned + swing, scale: [1.1, 1.1, 1.1]))
      }
    plates.append(Batch(mesh: 3 + Self.signs.meshes.count, instances: nuts))
    // Two bars across each other, as the sign for times.
    for one in left where one.kind == .times {
      for roll in [Float.pi / 4, -.pi / 4] {
        boxes.append(Self.brass(path.transform(at: one.place + [0, 0.75, 0], roll: roll, scale: [1.7, 0.32, 0.3])))
      }
    }
    let trees = rocks.flatMap { rock in
      rock.trees.filter { moment.isNear($0.z, behind: 20, ahead: 300) }.map(\.tree)
    }
    plates.append(Batch(mesh: 2 + Self.signs.meshes.count, instances: trees))
    return [
      Batch(mesh: 0, instances: boxes), Batch(mesh: 1, instances: wheels + signs.cylinders),
    ] + plates
  }

  /// What can be taken has a colour of its own.
  private static func brass(_ place: Transform) -> Instance {
    Instance(place, grey: 0.6, glow: 0.45, colour: Nut.brass)
  }

  /// A block of the car, and the change it is there for.
  private struct Piece {
    var change: Change?
    var isRound = false
    var block: Instance
  }

  /// Around what is selected, and around what is on its way until it is in its place. A frame says where it belongs, and
  /// what is solid is on the car.
  private func framed(_ moment: Moment) -> [Transform] {
    let game = moment.game
    let new = moment.bench.wanted ?? game
    return Set(moment.arriving.keys).union([moment.bench.selected].compactMap { $0 }).sorted { $0.rawValue < $1.rawValue }.flatMap { change in
      let pieces = car(change == moment.bench.selected ? new : game)
      switch change {
      // The first piece is the car itself. Without its weight it is inside what it was.
      case .springs: return [pieces[0].block.transform]
      case .paper: return [car(game.with(game.changes.subtracting([.paper])))[0].block.transform]
      case .tripod:
        let left = Set(pieces.filter { $0.change == .steering }.map(\.block.transform.w))
        return car(game.with(game.changes.subtracting([.tripod])))
          .filter { $0.change == .steering && !left.contains($0.block.transform.w) }.map(\.block.transform)
      default: return pieces.filter { $0.change == change }.map(\.block.transform)
      }
    }
  }

  /// The twelve edges of a box, each as a thin one.
  private static func frame(_ box: Transform) -> [Instance] {
    let thick: Float = 0.045
    let axes = [box.x.xyz, box.y.xyz, box.z.xyz]
    return (0..<3).flatMap { along in
      let (one, other) = ((along + 1) % 3, (along + 2) % 3)
      return [SIMD2<Float>(-1, -1), [-1, 1], [1, -1], [1, 1]].map { corner in
        let middle = box.w.xyz + axes[one] * corner.x / 2 + axes[other] * corner.y / 2
        var thin = [SIMD4<Float>](repeating: .zero, count: 3)
        for axis in 0..<3 {
          thin[axis] = SIMD4(axes[axis].normalized * (axis == along ? axes[axis].length + thick : thick), 0)
        }
        return Instance(Transform(thin[0], thin[1], thin[2], SIMD4(middle, 1)), grey: 0.02, castsShadow: false)
      }
    }
  }

  /// `arriving` is how far each part still is from its place, from 1 to 0. It comes from the side of the car where it belongs.
  private func car(_ game: Game, arriving: [Change: Float] = [:], dark: Float = 0) -> [Piece] {
    var pieces: [Piece] = []
    // The nose follows the jump.
    let nose = game.isOnPlatform ? 0 : Float(-atan2(game.climb, max(game.speed, 1))) * 0.6
    let place = path.transform(at: game.car, pitch: nose, roll: Float(game.lean) * 0.12)
    /// Not further than that, since the eye is on the same side.
    func off(_ change: Change?, _ side: SIMD3<Float>) -> SIMD3<Float> { side * 6 * (change.flatMap { arriving[$0] } ?? 0) }
    func box(
      _ at: SIMD3<Float>, _ size: SIMD3<Float>, _ grey: Float, glow: Float = 0, of change: Change? = nil, from side: SIMD3<Float> = .zero
    ) {
      let block = Instance(place * Transform(at: at + off(change, side), scale: size), grey: grey, glow: max(glow, 0.35 * dark))
      pieces.append(Piece(change: change, block: block))
    }
    func round(_ change: Change, _ at: Transform, _ grey: Float, glow: Float) {
      pieces.append(Piece(change: change, isRound: true, block: Instance(place * at, grey: grey, glow: glow * dark)))
    }
    func there(_ change: Change) -> Float { 1 - (arriving[change] ?? 0) }
    let (top, front, back): (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>) = ([0, 1, 0], [0, 0.25, 1], [0, 0.25, -1])
    // Thinner without its weight.
    let high: Float = game.changes.contains(.paper) ? 0.85 - 0.45 * there(.paper) : 0.85
    let up = 0.18 * Float(game.level(.springs)) * there(.springs)
    box([0, 0.38 + up + high / 2, 0], [1.5, high, 3], 0.85)
    if game.changes.contains(.turbo) {
      box([0, 0.5 + up + high, 1.1], [0.7, 0.15 + 0.15 * Float(game.level(.turbo)), 0.6], 0.3, of: .turbo, from: front)
    }
    if game.changes.contains(.spoiler) {
      box([0, 0.75 + up + high, -1.3], [1.7, 0.08, 0.4], 0.12, of: .spoiler, from: back)
      for side in [Float(-1), 1] { box([side * 0.55, 0.56 + up + high, -1.3], [0.08, 0.4, 0.2], 0.12, of: .spoiler, from: back) }
    }
    // Mudguards, lamps ahead, a sail across the wind, and a blanket at the back.
    if game.changes.contains(.splash) {
      for side in [Float(-1), 1] { box([side * 0.8, 0.82, 0], [0.4, 0.06, 3.1], 0.12, of: .splash, from: [side, 0, 0]) }
    }
    for lamp in 0..<(game.level(.lamps) * 2) {
      let across = (Float(lamp) - Float(game.level(.lamps)) + 0.5) * 0.26
      box([across, 0.5 + up + high, 0.75], [0.2, 0.2, 0.12], 0.95, glow: 0.7, of: .lamps, from: front)
    }
    if game.changes.contains(.sail) {
      box([0, 1.4 + up + high, -0.6], [0.06, 1 + 0.35 * Float(game.level(.sail)), 1], 0.95, of: .sail, from: top)
    }
    if game.changes.contains(.nomad) { box([0, 0.55 + up + high, -0.95], [1.2, 0.35, 0.35], 0.4, of: .nomad, from: back) }
    // One small machine on the bonnet for each that works on what the others do.
    let machines = [Change.piston, .rocket, .scrap, .streak, .dynamo, .echo, .toll, .hoarder, .brink, .twin, .monsoon, .hopper, .homing, .scout]
      .filter(game.changes.contains)
    for (index, machine) in machines.enumerated() {
      let across = (Float(index) - Float(machines.count - 1) / 2) * min(0.3, 1.4 / Float(machines.count))
      box(
        [across, 0.45 + up + high * 0.6, 1.55], [0.2, 0.3, 0.2], index.isMultiple(of: 2) ? 0.95 : 0.4, of: machine, from: front)
    }
    let width = 0.34 + 0.16 * Float(game.level(.steering))
    // One for each level, and always one left in front.
    func isLost(_ side: Float, _ end: Float) -> Bool {
      let order: [SIMD2<Float>] = [[-1, -1], [1, 1], [1, -1]]
      return order.prefix(game.level(.tripod)).contains([side, end])
    }
    for side in [Float(-1), 1] {
      for end in [Float(-1), 1] {
        // A wheel that is lost leaves the way the others come.
        let gone = isLost(side, end) ? SIMD3(side * 6 * there(.tripod), 0, 0) : off(.steering, [side, 0, 0])
        guard !isLost(side, end) || arriving[.tripod] != nil else { continue }
        let at = Transform(at: [side * 0.75, 0.36, end * 1.05] + gone, roll: .pi / 2, scale: [0.74, width, 0.74])
        round(.steering, at, 0.06, glow: 0.25)
      }
      if game.changes.contains(.airjump) { box([side * 0.95, 0.75, -1.1], [0.3, 0.3, 1.2], 0.95, of: .airjump, from: [side, 0, 0]) }
      if game.changes.contains(.wings) {
        let level = Float(game.level(.wings))
        box([side * (1.2 + 0.3 * level), 1.1, 0], [1 + 0.6 * level, 0.06, 0.9], 0.95, of: .wings, from: [side, 0, 0])
      }
    }
    // The luggage on the roof is one for each part that is left.
    for part in 0..<game.parts {
      let across = (Float(part) - Float(game.parts - 1) / 2) * min(0.32, 1.3 / Float(game.parts))
      box([across, 0.5 + up + high, 0], [0.24, 0.24, 0.9], 0.12)
    }
    // A barrel at the back for each thing that lasts for this track only.
    let barrels = Change.allCases.filter { $0.kind == .consumable && game.changes.contains($0) }
    for (index, barrel) in barrels.enumerated() {
      let across = (Float(index) - Float(barrels.count - 1) / 2) * 0.5
      round(barrel, Transform(at: [across, 0.8 + up, -1.7] + off(barrel, back), scale: [0.4, 0.6, 0.4]), 0.4, glow: 0.35)
    }
    return pieces
  }

  /// What the weather is made of, blowing or falling through the air around the car.
  private func weather(_ moment: Moment) -> [Instance] {
    let (game, clock) = (moment.game, moment.idle)
    let (weather, biome, wind) = (game.track.weather, game.track.biome, game.wind)
    let platform = game.track.platforms.last { $0.start <= game.car.z }?.top ?? 0
    /// The same place in the world again and again, `width` metres apart.
    func around(_ place: Double, _ width: Double) -> Double { place - (place / width).rounded(.down) * width }
    /// How many, how fast each way, how large, how high up they reach, and how far down they begin.
    func fill(
      _ count: Double, _ speed: SIMD3<Double>, _ size: SIMD3<Float>, high: Double, low: Double, grey: Float = 0.4
    ) -> [Instance] {
      drops.prefix(Int(count)).map { drop in
        let place: SIMD3<Double> = [
          game.car.x * 0.8 - 15 + around(drop.x * 30 + speed.x * clock, 30),
          platform - low + around(drop.y * high + speed.y * clock, high),
          game.car.z - 1 + around(drop.z * 60 + speed.z * clock - game.car.z, 60),
        ]
        return Instance(path.transform(at: place, scale: size), grey: grey, glow: 0.25, castsShadow: false)
      }
    }
    var all: [Instance] = []
    let rain = game.strength(of: .rain)
    if rain > 0 {
      all +=
        biome == .peaks
        ? fill(260 * rain, [wind * 1.6, -5, -1], [0.13, 0.13, 0.13], high: 16, low: 4, grey: 0.9)
        : fill(260 * rain, [wind, -26, 0], weather.contains(.dust) ? [0.08, 0.8, 0.08] : [0.03, 1, 0.03], high: 16, low: 4)
    }
    all += fill(150 * game.strength(of: .dust), [5, 0.4, -4], [0.16, 0.16, 0.16], high: 9, low: 2)
    all += fill(110 * game.strength(of: .windy), [wind * 5, 0, -2], [2.4, 0.03, 0.03], high: 10, low: 2)
    switch game.track.phenomenon {
    case .dustdevil: all += warmAir(moment)
    case .duststorm: all += dustPillars(moment, on: platform)
    case .thunder: all += bolt(moment, on: platform)
    case .rainbow: all += rainbow(moment, on: platform)
    case .mirage: all += mirage(moment)
    case .mudrain, .blizzard, .fogsea, .ice, nil: break
    }
    return all
  }

  /// The weather over one of the next ways, seen from here: out over its own side, and as high as the walls.
  /// Each drop is larger than it is around the car, or it would be too small to see from so far away.
  private func weather(over way: Way, _ moment: Moment) -> [Instance] {
    let (track, clock) = (way.track, moment.idle)
    let dust = Self.haze(dust: Float(moment.game.dust(on: track)))
    let wide = 34.0
    let middle = way.start.x + (way.start.x < 0 ? -9 : 9)
    let wind = way.start.x < 0 ? 4.0 : -4
    func around(_ place: Double, _ width: Double) -> Double { place - (place / width).rounded(.down) * width }
    func fill(
      _ kind: Weather, _ count: Double, _ speed: SIMD3<Double>, _ size: SIMD3<Float>, high: Double, grey: Float
    ) -> [Instance] {
      drops.prefix(Int(count * moment.game.strength(of: kind, on: track))).map { drop in
        let place: SIMD3<Double> = [
          middle - wide / 2 + around(drop.x * wide + speed.x * clock, wide),
          way.start.y - 6 + around(drop.y * high + speed.y * clock, high),
          way.start.z + around(drop.z * 90 + speed.z * clock, 90),
        ]
        var one = Instance(way.path.transform(at: place, scale: size), grey: grey, glow: 0.12, castsShadow: false)
        one.colour.w = dust * 0.7
        return one
      }
    }
    let isSnow = track.biome == .peaks
    let drop: SIMD3<Float> = isSnow ? [0.5, 0.5, 0.5] : [0.2, 5, 0.2]
    let fall: SIMD3<Double> = isSnow ? [wind, -5, -1] : [0, -30, 0]
    return fill(.rain, 240, fall, drop, high: 44, grey: isSnow ? 0.95 : 0.22)
      + fill(.dust, 260, [wind, 0.4, 0], [0.6, 0.4, 0.6], high: 24, grey: 0.42)
      + fill(.windy, 60, [wind * 5, 0, 0], [9, 0.18, 0.18], high: 30, grey: 0.4)
  }

  /// What looks like water on the road far ahead, and is gone before the car is there.
  private func mirage(_ moment: Moment) -> [Instance] {
    let (car, track) = (moment.game.car, moment.game.track)
    let first = Int(car.z / 14) + 1
    return (first..<(first + 16)).flatMap { index -> [Instance] in
      let z = Double(index) * 14
      let seen = Float(max(0, min(1, (z - car.z - 35) / 25)))
      return track.platforms.filter { $0.start < z - 4 && $0.end > z + 4 && seen > 0 }.map { platform in
        let wide = Float(platform.size.x) * (0.45 + 0.3 * Float(index % 3) / 2) * seen
        let place: SIMD3<Double> = [platform.centre.x, platform.top + 0.03, z]
        return Instance(
          path.transform(at: place, scale: [wide, 0.02, 7]), grey: 0.2, glow: 0.75, colour: [0.72, 0.84, 0.95],
          castsShadow: false)
      }
    }
  }

  /// Warm air over a gap is seen by the dust that turns and rises in it, from the ground and up.
  private func warmAir(_ moment: Moment) -> [Instance] {
    let track = moment.game.track
    return track.warm.sorted().filter { index in
      track.platforms.indices.contains(index + 1) && moment.isNear(track.platforms[index].end, behind: 10, ahead: 170)
    }.prefix(4).flatMap { index in
      let (from, to) = (track.platforms[index], track.platforms[index + 1])
      return drops.prefix(130).enumerated().map { number, drop in
        let up = around(drop.y + moment.idle * 0.15)
        let turn = Double(number % 3) * 2.1 + drop.x * 0.7 + up * 9 - moment.idle * 1.5
        let wide = (0.75 + 0.25 * drop.z) * (1 + 3.5 * up)
        let place: SIMD3<Double> = [
          (from.centre.x + to.centre.x) / 2 + cos(turn) * wide, to.top - 14 + 32 * up,
          (from.end + to.start) / 2 + sin(turn) * wide,
        ]
        let size = 0.14 + 0.34 * Float(drop.x * drop.x)
        return Instance(
          path.transform(at: place, scale: SIMD3(repeating: size)), grey: 0.45, glow: 0.4,
          colour: [1, 0.72, 0.42], castsShadow: false)
      }
    }
  }

  /// Two pillars of dust that turn, one on each side of the road.
  private func dustPillars(_ moment: Moment, on platform: Double) -> [Instance] {
    drops.prefix(140).enumerated().map { index, drop in
      let side = index.isMultiple(of: 2) ? -1.0 : 1
      let up = around(drop.y + moment.idle * 0.12)
      let turn = drop.x * 2 * .pi + moment.idle * (3.5 - 1.5 * up)
      let wide = 1 + 4.5 * up * up
      let z = moment.game.car.z + 62 + side * 14 + sin(turn) * wide
      let place = [side * (16 + 2 * sin(moment.idle * 0.4 + side)) + cos(turn) * wide, platform - 8 + 34 * up, z]
      let size = Float(0.5 + 0.9 * drop.z)
      return Instance(
        path.transform(at: SIMD3(place[0], place[1], place[2]), turn: Float(turn), scale: SIMD3(repeating: size)),
        grey: 0.3, castsShadow: false)
    }
  }

  private func around(_ share: Double) -> Double { share - share.rounded(.down) }

  /// Far away, seldom, and never the whole sky, so that nothing blinks. None at all with Reduce Motion.
  private func bolt(_ moment: Moment, on platform: Double) -> [Instance] {
    let (every, seen) = (7.0, 0.7)
    let now = moment.clock / every
    let since = (now - now.rounded(.down)) * every - 2
    guard !moment.isStill, since > 0, since < seen else { return [] }
    var random = SeededRandom(state: UInt64(now) &+ 9)
    let z = ((moment.game.car.z + 190) / 40).rounded() * 40
    var at = SIMD2<Double>(Bool.random(using: &random) ? -34 : 34, platform + 95)
    return (0..<9).map { _ in
      let to = SIMD2<Double>(at.x + .random(in: -7...7, using: &random), at.y - 11)
      let along = to - at
      let length = (along * along).sum().squareRoot()
      let middle = (at + to) / 2
      at = to
      return Instance(
        path.transform(
          at: [middle.x, middle.y, z], roll: Float(atan2(-along.x, along.y)), scale: [0.7, Float(length) + 0.4, 0.7]),
        grey: 0, glow: 3 * Float(1 - since / seen), castsShadow: false)
    }
  }

  /// Only by day. It stays as far ahead as it was, as they do.
  private func rainbow(_ moment: Moment, on platform: Double) -> [Instance] {
    let colours: [SIMD3<Float>] = [
      [0.9, 0.12, 0.1], [0.95, 0.45, 0.08], [0.95, 0.8, 0.15], [0.2, 0.7, 0.25], [0.15, 0.4, 0.9], [0.45, 0.2, 0.75],
    ]
    let camera = moment.camera
    let day = 1 - moment.dark
    guard day > 0 else { return [] }
    let ahead = SIMD3(camera.forward.x, 0, camera.forward.z).normalized
    let side = SIMD3<Float>(ahead.z, 0, -ahead.x)
    let middle = SIMD3(camera.eye.x, Float(platform) - 12, camera.eye.z) + ahead * 230
    return colours.enumerated().flatMap { band, colour in
      let radius = 92 - Float(band) * 2.6
      return (0..<32).map { step in
        let angle = (Float(step) + 0.5) / 32 * .pi
        let out = side * cos(angle) + SIMD3(0, sin(angle), 0)
        let along = SIMD3(0, cos(angle), 0) - side * sin(angle)
        let place = Transform(
          SIMD4(out * 2.6, 0), SIMD4(along * (radius * .pi / 32 + 0.3), 0), SIMD4(ahead * 0.5, 0),
          SIMD4(middle + out * radius, 1))
        return Instance(place, grey: 0, glow: 1.1 * day, colour: colour, castsShadow: false)
      }
    }
  }

  private static func haze(dust: Float) -> Float { 0.12 + 1.03 * dust }

  /// How thick the haze is, and how much of the sun is left.
  static func air(_ game: Game) -> SIMD2<Float> {
    let (dust, rain) = (Float(game.dust), Float(game.strength(of: .rain)))
    // Among sunlit drops there is a rainbow.
    let cloud: Float = game.track.phenomenon == .rainbow ? 0.25 : 0.6
    return [haze(dust: dust), 1 - cloud * rain - 0.3 * dust * (1 - rain)]
  }
}

extension Game {
  /// The same car with other changes, standing at the start.
  fileprivate func with(_ changes: Set<Change>) -> Game { Game(track: track, changes: changes, levels: levels, parts: parts) }
}
