import Driving
import Foundation
import Shapes

/// The whole world: rock in layers above still water, the car, the signs and the weather.
struct Blocks: Part {
  private static let signs = Signs()
  let meshes = [
    Mesh.roundedBox(radius: 0, steps: 1),
    // A wheel, one metre across and wide, with its axle up.
    Mesh.turned([[0, -0.5], [0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [0.5, 0.5], [0, 0.5]], sides: 16),
  ] + signs.meshes + [Nut.mesh, flatStone, rings, .roundedBox(radius: 0.07, steps: 1), corner, .cut()] + Scenery.meshes + [cloth]
  /// Where each of the last ones is.
  private static let nut = 2 + signs.meshes.count
  static let stone = nut + 1
  static let ring = nut + 2
  static let soft = nut + 3
  private static let floor = nut + 4
  /// Of metal: flat all over, with its edges cut, so that each side catches its own light.
  static let cut = nut + 5
  static let scenery = nut + 6
  static let sleeve = scenery + Scenery.meshes.count
  /// A short length of a windsock, open at both ends and seen from both sides. One metre across and long, with its axle up.
  private static let cloth = Mesh.turned([[0.46, -0.5], [0.5, 0.5], [0.5, 0.5], [0.46, 0.5], [0.46, 0.5], [0.42, -0.5]], sides: 10)
  private static let leaves: Set = [Scenery.crown.mesh, Scenery.spruce.mesh]
  private static let small = [ring, Scenery.bush.mesh, Scenery.window.mesh]

  /// Half a square of the ground, one metre along two of its sides.
  private static let corner: Mesh = {
    var mesh = Mesh()
    mesh.add(triangle: [0, 0, 0], [1, 0, 0], [0, 0, 1], normal: [0, 1, 0])
    return mesh
  }()

  /// A box of one metre with its corners cut and its sides a little uneven. Turned either way, they never line up.
  private static let flatStone: Mesh = {
    let edge: [SIMD2<Float>] = [
      [-0.5, -0.41], [-0.42, -0.5], [0.4, -0.5], [0.5, -0.43], [0.475, 0.05], [0.5, 0.42], [0.43, 0.5], [-0.41, 0.5], [-0.5, 0.4],
      [-0.48, -0.08],
    ]
    var mesh = Mesh()
    for (index, one) in edge.enumerated() {
      let two = edge[(index + 1) % edge.count]
      let (a, b, c, d) = (
        SIMD3(one.x, -0.5, one.y), SIMD3(two.x, -0.5, two.y), SIMD3(two.x, 0.5, two.y), SIMD3(one.x, 0.5, one.y))
      let normal = SIMD3(two.y - one.y, 0, one.x - two.x).normalized
      mesh.add(triangle: a, b, c, normal: normal)
      mesh.add(triangle: a, c, d, normal: normal)
      mesh.add(triangle: [0, 0.5, 0], c, d, normal: [0, 1, 0])
    }
    return mesh
  }()

  /// Three thin rings that lie flat, the innermost with a radius of one.
  private static let rings: Mesh = {
    let sides = 22
    var mesh = Mesh()
    for radius in [Float(1), 1.28, 1.6] {
      for side in 0..<sides {
        let (from, to) = (Float(side) / Float(sides) * 2 * .pi, Float(side + 1) / Float(sides) * 2 * .pi)
        let (one, two) = (SIMD3(cos(from), 0, sin(from)) * radius, SIMD3(cos(to), 0, sin(to)) * radius)
        let wide = 1 + 0.028 / radius
        mesh.add(triangle: one, two, two * wide, normal: [0, 1, 0])
        mesh.add(triangle: one, two * wide, one * wide, normal: [0, 1, 0])
      }
    }
    return mesh
  }()

  /// All that is built in one biome. A track with a tunnel has two, and only one of them is there at a time.
  struct Built {
    let rocks: [Rock]
    let ground: Ground

    fileprivate init(_ all: [Stretch], in biome: Biome) {
      let stretches = all.filter { $0.biome == biome }
      let setting = biome.setting
      let ground = Ground(stretches, depth: setting.depth, reach: setting.reach, colour: Palette(biome).ground)
      rocks = stretches.indices.map { index in
        Rock(stretches[index], beside: stretches.indices.filter { $0 != index }.map { stretches[$0] }, on: ground)
      }
      self.ground = ground
    }
  }
  let sides: [Biome: Built]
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
    var stretches: [Stretch] = []
    func add(_ track: Track, _ path: Path, from: Double, to: Double) {
      let turn = track.tunnel?.turn ?? .infinity
      if from < turn { stretches.append(Stretch(track: track, path: path, from: from, to: to, biome: track.biome, roadEnds: turn)) }
      if let tunnel = track.tunnel, to > turn { stretches.append(Stretch(track: track, path: path, from: max(from, turn), to: to, biome: tunnel.to)) }
    }
    add(track, path, from: -.infinity, to: .infinity)
    func addWay(_ track: Track, from end: Double) { add(track, Path(track), from: end, to: end + Track.seen) }
    for (index, side) in track.ways.enumerated() {
      let before = Track.before(track, choice: index)
      for other in track.choices[index].sides where other != side { addWay(before.taking(other), from: track.choices[index].end) }
    }
    if let choice = track.nextChoice {
      for side in choice.sides {
        let way = track.taking(side)
        let rock = stretches.count { $0.biome == way.place(at: choice.end) }
        addWay(way, from: choice.end)
        // Other weather is seen over the way that has it, long before its sign can be read.
        let weather = way.weather(at: choice.end)
        if weather != track.weather(at: choice.end), !weather.isEmpty {
          let platform = track.platforms[choice.platform(side)]
          let start: SIMD3 = [platform.centre.x, platform.top, platform.start]
          ahead.append(Way(track: way, path: Path(way), start: start, rock: rock))
        }
      }
    }
    sides = Set([track.biome, track.tunnel?.to ?? track.biome]).reduce(into: [:]) { $0[$1] = Built(stretches, in: $1) }
    var random = SeededRandom(state: 1)
    drops = (0..<260).map { _ in .random(in: 0...1, using: &random) }
  }

  mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    // What is wet is darker. Snow is not.
    let rain = game.place == .peaks ? 0 : Float(moment.air.rain)
    let wet = 1 - 0.25 * rain
    let road = Palette(game.place).road
    /// What has no light of its own turns grey at night, so the least there can be is enough to keep what is left here.
    func beside(_ block: Instance) -> Instance {
      // The lamps in a tunnel are all the light there is.
      if block.look.x == 0 { return block }
      var block = block
      block.look.x *= wet
      if block.look.y > 0 {
        block.look.y *= moment.lamps
        block.colour = SIMD4(block.colour.xyz * (0.2 + 0.8 * moment.lamps), block.colour.w)
      }
      if moment.dark > 0, block.look.y == 0, block.colour.xyz != road {
        block.colour = SIMD4(Palette.atNight(block.colour.xyz, dark: moment.dark), block.colour.w)
        block.look.y = 0.0001
      }
      return block
    }
    var still: [Int: [Instance]] = [:]
    let here = sides[game.place]!
    for (index, rock) in here.rocks.enumerated() {
      // Dust hides the way that has it, also from here.
      let dust = ahead.first { $0.rock == index }.map { Self.haze(dust: Float(game.dust(on: $0.track))) } ?? 0
      // Thin rings would only flicker further away, and a bush and a window are too small to be seen.
      for one in rock.still {
        let isAfar = one.z > game.track.length + Horizon.from
        // From above, the choice of track is only about the track.
        if isAfar, moment.shot == .preview { continue }
        guard moment.isNear(one.z, behind: 40, ahead: isAfar ? 900 : Self.small.contains(one.mesh) ? 180 : 400) else { continue }
        // The eye can be where the next platform is, and looks back.
        if let pose = moment.pose, pose.looksBack, one.z > game.platform.end + 1 { continue }
        var block = beside(one.block)
        block.colour.w = dust
        // The sky is seen in the wet road, and its dark edge stays as dark.
        if one.block.colour.xyz == road { block.look.z = -rain }
        if !isAfar, Self.leaves.contains(one.mesh) { sway(&block, one.z, moment) }
        if one.mesh == Self.ring { shine(&block, 0.75 + 0.25 * sin(moment.idle * 0.7 + one.z), moment) }
        let isFar = one.z > game.car.z + Scenery.far
        still[isFar ? Scenery.simpler[one.mesh] ?? one.mesh : one.mesh, default: []].append(block)
      }
    }
    // Further back too, since what is beside the road ahead can belong to a part of it that is behind a bend.
    let floor = here.ground.still.filter { moment.isNear($0.z, behind: 90, ahead: 400) }.map { beside($0.block) }
    var boxes = still.removeValue(forKey: 0) ?? []
    boxes += spray(moment)
    // A drop close to the eye would lie across all of a picture that stands still.
    boxes += weather(moment).filter { moment.pose == nil || ($0.transform.w.xyz - moment.camera.eye).length > 6 }
    for way in ahead where moment.isNear(way.start.z) { boxes += weather(over: way, moment) }
    // Straight below, to see where the car will land.
    let below = (game.track.platforms + game.track.below).filter {
      $0.start <= game.car.z && $0.end >= game.car.z && abs(game.car.x - $0.centre.x) < $0.size.x / 2 + 0.5
    }.map(\.top).filter { $0 <= game.car.y }.max()
    if let below, !game.isOnPlatform {
      let palette = Palette(game.place)
      // The body and the two axles, so that it is the shadow of the car and not a hole.
      for (along, size) in [(0.0, SIMD3<Float>(1.4, 0.04, 3)), (-1.05, [1.95, 0.04, 0.74]), (1.05, [1.95, 0.04, 0.74])] {
        let place = path.transform(at: [game.car.x, below + 0.04, game.car.z + along], scale: size)
        boxes.append(Instance(place, grey: 1, colour: palette.road * 0.12 + palette.edge * 0.88, castsShadow: false))
      }
    }
    // Painted as the line along the road, since the dark one is where to jump. Those the car has reached shine.
    for (index, platform) in game.track.platforms.enumerated() where moment.isNear(platform.end, behind: 10, ahead: 120) {
      for (strip, z) in game.strips(on: platform).enumerated() where z > platform.start + 1 {
        let isLit = strip < game.rumble && index == game.lastPlatform
        boxes.append(
          Instance(
            path.transform(at: [platform.centre.x, platform.top + 0.03, z], scale: [Float(platform.size.x) * 0.9, 0.04, 0.45]),
            grey: 1, glow: isLit ? 0.9 : 0, colour: isLit ? Nut.brass : Palette(game.place).strata[0], castsShadow: false))
      }
    }
    let (splash, lost) = splash(moment)
    let rings = splash + fish(moment)
    let signs = Self.signs.drawn(game, path: path, dark: moment.dark)
    // Their meshes come after the box and the wheel.
    var plates = (signs.signs + signs.markers).map { Batch(mesh: $0.mesh + 2, instances: $0.instances) }
    let left = game.track.pickups.indices.filter { moment.pose == nil && game.isThere($0) && moment.isNear(game.track.pickups[$0].place.z) }
      .map { (kind: game.track.pickups[$0].kind, place: game.place(of: $0)) }
    let nuts = left.filter { $0.kind == .nut }
      .flatMap { nut in
        let swing = 0.3 * Float(sin(moment.idle * 2.2 + nut.place.z))
        return Self.brass(isEdged: moment.isEdged) { wider, back in
          path.transform(
            at: nut.place + [0, 0, back], turn: Nut.turned + swing, scale: SIMD3(repeating: 1.1) + [1.6, 1.6, 0] * wider)
        }
      }
    plates.append(Batch(mesh: Self.nut, instances: nuts))
    // Two bars across each other, as the sign for times.
    for one in left where one.kind == .times {
      for roll in [Float.pi / 4, -.pi / 4] {
        boxes += Self.brass(isEdged: moment.isEdged) { wider, back in
          path.transform(at: one.place + [0, 0.75, back], roll: roll, scale: SIMD3(1.7, 0.32, 0.3) + [wider, wider, 0])
        }
      }
    }
    var (cloth, rods) = ([Instance](), signs.cylinders)
    for (index, pickup) in game.track.pickups.enumerated() where ![.nut, .times].contains(pickup.kind) && moment.isNear(pickup.place.z) {
      // What the car lacks is the next band of its windsock.
      let isLacking = pickup.kind == .oldCar || game.parts < game.model.parts
      let hasBand = moment.pose == nil && isLacking && game.isThere(index)
      guard pickup.kind == .oldCar || hasBand,
        let platform = game.track.platforms.first(where: { $0.start < pickup.place.z && $0.end > pickup.place.z && abs(pickup.place.x - $0.centre.x) < $0.size.x / 2 })
      else { continue }
      // At the outer edge of an island, and else on the side where it is taken.
      let side = pickup.kind == .part ? (pickup.place.x < platform.centre.x ? -1 : 1) : game.track.spot?.side ?? 1
      let outer = SIMD3(platform.centre.x + side * (platform.size.x / 2 - (pickup.kind == .part ? 0.2 : 1.1)), pickup.place.y, pickup.place.z)
      var top = path.transform(at: outer + [0, 3.6, 0], scale: .one)
      if pickup.kind == .oldCar {
        let car = path.transform(at: outer, turn: -Float(side) * 0.5, roll: Float(side) * 0.07, scale: .one)
        boxes += Self.oldCar(side: Float(side)).map { Instance(car * $0.transform, grey: 1, colour: $0.colour.xyz) }
        top = car * Transform(at: [0, 3.6, -1.2], scale: .one)
        rods.append(Instance(car * Transform(at: [0, 2.45, -1.2], scale: [0.09, 2.3, 0.09]), grey: 1, colour: Palette.tyre))
      } else {
        rods.append(Instance(path.transform(at: outer + [0, 1.8, 0], scale: [0.18, 3.6, 0.18]), grey: 1, colour: Palette.tyre))
      }
      if hasBand { cloth += Self.band(game.parts, from: top, side: Float(side), past: Float(moment.game.car.z - pickup.place.z), isFaded: pickup.kind == .oldCar, moment) }
    }
    plates.append(Batch(mesh: Self.sleeve, instances: cloth))
    if game.track.phenomena.contains(.duststorm) { still[Scenery.bush.mesh, default: []] += dustPillars(moment) }
    plates += [Batch(mesh: Self.floor, instances: floor), Batch(mesh: Self.ring, instances: rings), Batch(mesh: Self.soft, instances: lost)]
    // In the same order each time.
    plates += still.sorted { $0.key < $1.key }.map { Batch(mesh: $0.key, instances: $0.value) }
    if moment.shot == .workshop {
      // Without the gate and the line where the track starts, and with nothing in front of the car.
      func isFar(_ one: Instance) -> Bool {
        one.transform.w.z > path.place(game.car).z + 10 || one.transform.z.xyz.length > 12 || abs(one.transform.w.x) > 11
      }
      let far = ([Batch(mesh: 0, instances: boxes)] + plates).map { Batch(mesh: $0.mesh, instances: $0.instances.filter(isFar)) }
      return far + workshop(moment)
    }
    var pieces = car(game, dark: moment.dark, air: moment.air)
    if let pose = moment.pose { boxes += hold(&pieces, as: pose, moment) }
    return [Batch(mesh: 0, instances: boxes), Batch(mesh: 1, instances: rods)] + plates + Self.batches(of: pieces)
  }

  /// A band that was torn off the windsock, and caught on something. It flies with the wind there, and hangs when there is none.
  /// The car pushes it out from the road when it comes close, or it would hang in front of the eye. `past` is metres it has come past.
  private static func band(_ number: Int, from top: Transform, side: Float, past: Float, isFaded: Bool, _ moment: Moment) -> [Instance] {
    let colours = number.isMultiple(of: 2) ? [Palette.rock, Palette.stone] : [Palette.stone, Palette.rock]
    let (wind, clock) = (Float(moment.air.wind), moment.idle)
    let share = min(1, abs(wind) / 7)
    let push = max(0, min(1, (past + 16) / 11))
    var at = SIMD3<Float>.zero
    return (0..<4).map { piece in
      let loose = (0.25 + share) * Float(piece + 1) / 4
      let lift = share.squareRoot() * 1.3 + 0.3 * loose * Float(sin(clock * 7.5 - Double(piece) * 1.2))
      let swing = 0.4 * loose * Float(sin(clock * 6 - Double(piece)))
      // Towards the eye a little, so that its round mouth is seen.
      let free = SIMD3((wind < 0 ? -1 : 1) * sin(lift), -cos(lift), -0.3 + swing)
      let ahead = (free + (SIMD3(side, 0.15 * swing, 0.3) - free) * push).normalized
      let across = ahead.cross([0, 0, 1]).normalized
      let wide = 1.35 - 0.09 * Float(piece)
      let place = Transform(
        SIMD4(across * wide, 0), SIMD4(ahead * -0.78, 0), SIMD4(across.cross(ahead) * -wide, 0), SIMD4(at + ahead * 0.375, 1))
      at += ahead * 0.75
      // The last of it is torn from the band beside.
      let colour = colours[piece == 3 ? 1 : 0]
      return Instance(
        top * place, grey: 1, glow: 0.12 + 0.35 * moment.dark, colour: isFaded ? colour * 0.7 + Palette.metal * 0.3 : colour)
    }
  }

  /// A car that somebody left. Its nose is towards the road, the bonnet is up and a wheel is gone.
  private static func oldCar(side: Float) -> [Instance] {
    func box(_ at: SIMD3<Float>, _ size: SIMD3<Float>, pitch: Float = 0, _ colour: SIMD3<Float>) -> Instance {
      Instance(Transform(at: at, pitch: pitch, scale: size), grey: 1, colour: colour)
    }
    let rust = SIMD3<Float>(hex: 0x9A5A3C)
    return [
      box([0, 0.62, 0], [1.4, 0.5, 2.9], rust), box([0, 1.08, -0.4], [1.2, 0.5, 1.3], rust * 0.8), box([0, 1.05, -0.4], [1.22, 0.3, 0.9], Palette.tyre),
      box([0, 0.9, 0.95], [1.1, 0.06, 0.9], Palette.tyre), box([0, 1.25, 0.62], [1.3, 0.07, 1], pitch: -1, rust),
      box([-0.72, 0.33, -0.9], [0.22, 0.66, 0.66], Palette.tyre), box([0.72, 0.33, -0.9], [0.22, 0.66, 0.66], Palette.tyre),
      box([side * 0.72, 0.33, 0.9], [0.22, 0.66, 0.66], Palette.tyre),
    ]
  }

  /// The car on its stone, and a frame around what is selected.
  private func workshop(_ moment: Moment) -> [Batch] {
    let (game, dark, base, palette) = (moment.game, moment.dark, path.place(moment.game.car), Palette(moment.game.place))
    let turned = turned(game, by: moment.bench.view.yaw)
    var pieces = car(game, arriving: moment.arriving, dark: dark) + moment.leaving.flatMap { leaving in
      car(leaving.game, arriving: [leaving.change: leaving.share], dark: dark).filter { $0.change == leaving.change }
    }
    for index in pieces.indices { pieces[index].block.transform = turned * pieces[index].block.transform }
    let page = moment.bench.stand
    // Its edge is always at the same place on the page, whatever the hand does, since there are words right below it.
    var front = min(-0.5, moment.camera.reach(to: page.edge, on: page, height: base.y) - base.z)
    var top: Float = 0.03
    let stones = [(high: Float(0.16), out: Float(0), colour: palette.strata[0]), (30, 0.12, Self.dark(palette.strata[2]))].map { band -> Instance in
      front -= band.out
      let place = Transform(
        at: base + [0, top - band.high / 2, (front + Self.behind) / 2], scale: [80, band.high, Self.behind - front])
      top -= band.high
      return Instance(
        place, grey: 1, glow: dark > 0 ? 0.0001 : 0, colour: dark > 0 ? Palette.atNight(band.colour, dark: dark) : band.colour)
    }
    let frames = framed(moment).map { turned * $0 }.flatMap(Self.frame)
    return [Batch(mesh: 0, instances: stones + frames)] + Self.batches(of: pieces)
  }

  /// How far the stone goes on behind the car.
  private static let behind: Float = 4

  /// The side of the stone, where there are pale words, so it is never lighter than this.
  private static func dark(_ colour: SIMD3<Float>) -> SIMD3<Float> { colour * min(1, 0.12 / colour.brightness) }

  /// A little above the road, and around its own middle.
  private func turned(_ game: Game, by yaw: Double) -> Transform {
    let base = path.place(game.car)
    return Transform(at: base + [0, 0.04, 0], turn: Float(yaw), scale: .one) * Transform(at: -base, scale: .one)
  }

  /// The car as it stands in the workshop, and the places of what has no block of its own there.
  func standing(_ game: Game, on bench: Bench) -> (blocks: [Around.Block], spots: [Change: [SIMD3<Float>]]) {
    let (turned, base) = (turned(game, by: bench.view.yaw), path.place(game.car))
    let up = 0.45 + 0.18 * Float(game.level(.springs))
    let under: [SIMD3<Float>] = [[0, up, 1.3], [0, up, -1.3], [0.7, up, 0], [-0.7, up, 0]]
    let wheels = Self.lost.prefix(game.level(.tripod)).map { SIMD3($0.x * 0.75, 0.36, $0.y * 1.05) }
    return (
      car(game).map { Around.Block(change: $0.change, transform: turned * $0.block.transform) },
      [.springs: under, .tripod: Array(wheels)].mapValues { $0.map { turned.point(base + $0) } }
    )
  }

  /// Which wheels are gone, one for each level, and there is always one left in front.
  private static let lost: [SIMD2<Float>] = [[-1, -1], [1, 1], [1, -1]]

  /// Moves the car to where it is held, and gives the parts that fall beside it.
  private func hold(_ pieces: inout [Piece], as pose: Pose, _ moment: Moment) -> [Instance] {
    let edge = moment.game.platform.edge(on: path)
    func turned(_ degrees: Float) -> Float { degrees * .pi / 180 }
    let held = edge * Transform(at: pose.at, turn: turned(pose.turn), pitch: turned(pose.tip), roll: turned(pose.lean))
    // From where it stands on the track, without its place and its turn there.
    let stood = path.transform(at: moment.game.car)
    func own(_ one: SIMD4<Float>) -> SIMD4<Float> { [one.xyz.dot(stood.x.xyz), one.xyz.dot(stood.y.xyz), one.xyz.dot(stood.z.xyz), 0] }
    for index in pieces.indices {
      let one = pieces[index].block.transform
      let from = one.w - stood.w
      pieces[index].block.transform = held * Transform(own(one.x), own(one.y), own(one.z), own(from) + [0, 0, 0, 1])
    }
    return pose.lost.map { part in
      let place = Transform(at: part.at, turn: turned(part.turn), pitch: turned(part.tip), roll: turned(20), scale: [0.4, 0.4, 1.2])
      return Instance(edge * place, grey: 1, glow: 0.2 * moment.dark, colour: Palette.stone)
    }
  }

  /// Trees lean with the wind and back, one after the other as a gust goes along the road.
  private func sway(_ block: inout Instance, _ z: Double, _ moment: Moment) {
    let gust = moment.isStill ? 1 : 0.65 + 0.35 * sin(moment.idle * 2 - z * 0.06)
    let lean = Float(moment.air.wind * (0.4 + 0.6 * moment.air.windy) * gust) * 0.035
    block.transform.y.x += lean * block.transform.y.xyz.length
    block.transform.w.x += lean * 6
  }

  /// At night there can be something in the sea that shines where the water moves.
  private func shine(_ ring: inout Instance, _ share: Double, _ moment: Moment) {
    guard moment.game.place == .sea, moment.air.glow > 0 else { return }
    let much = Float(moment.air.glow * share) * moment.dark
    ring.look.y = max(ring.look.y, 0.6 * much)
    ring.colour = SIMD4(ring.colour.xyz + (Palette.seaglow - ring.colour.xyz) * much, ring.colour.w)
  }

  /// Rings where fish come up, or drops and waves, seen only when the water shines.
  private func fish(_ moment: Moment) -> [Instance] {
    guard moment.game.place == .sea, moment.air.glow > 0.01 else { return [] }
    let sea = Palette.atNight(Palette(.sea).ground, dark: moment.dark)
    return drops.prefix(Int(24 + 40 * max(moment.air.rain, moment.air.windy))).map { drop in
      let share = around(drop.y + moment.idle * 0.12)
      let z = ((moment.game.car.z / 160 - drop.z).rounded(.up) + drop.z) * 160
      let x = (drop.x < 0.5 ? -1 : 1) * (8 + 40 * around(drop.x * 2))
      let water = sides[moment.game.place]!.ground.height(at: path.place([x, 0, z])) - Double(path.height(at: z))
      let wide = Float(0.4 + 3 * share.squareRoot())
      let place = path.transform(at: [x, water + 0.15, z], scale: [wide, 1, wide])
      var ring = Instance(place, grey: 1, colour: sea, castsShadow: false)
      shine(&ring, 1 - share, moment)
      return ring
    }
  }

  /// What the wheels at the back throw up: water, snow or dust. It is low, so that the road ahead is seen over it.
  private func spray(_ moment: Moment) -> [Instance] {
    let (game, air) = (moment.game, moment.air)
    guard game.isOnPlatform, !moment.isStill, moment.pose == nil else { return [] }
    let colour: SIMD3<Float> = air.dust > air.rain ? Palette.sand : [1, 1, 1]
    return drops.prefix(Int(36 * max(air.rain, air.dust) * min(1, game.speed / 20))).enumerated().map { index, drop in
      let age = around(drop.x + moment.idle * 2.2)
      let side = index.isMultiple(of: 2) ? -0.75 : 0.75
      let place = game.car + [
        side + (drop.y - 0.5) * (0.3 + 1.4 * age), 0.08 + age * (1.2 + drop.z) * (1 - 0.75 * age), -1.3 - age * (1.4 + 1.2 * drop.z),
      ]
      let size = Float(0.04 + 0.07 * age)
      return Instance(path.transform(at: place, scale: SIMD3(repeating: size)), grey: 0.6, glow: 0.12, colour: colour, castsShadow: false)
    }
  }

  /// What was lost falls into the water, and the rings spread from there and fade.
  private func splash(_ moment: Moment) -> (rings: [Instance], lost: [Instance]) {
    guard let splash = moment.splash else { return ([], []) }
    let (at, water, palette) = (
      splash.at, sides[moment.game.place]!.ground.height(at: path.place(splash.at)) - Double(path.height(at: splash.at.z)), Palette(moment.game.place))
    let fall = Splash.fall
    guard splash.since > fall else {
      let share = splash.since / fall
      let place = SIMD3(at.x, at.y + (water - at.y) * share * share, at.z)
      let turned = path.transform(at: place, pitch: Float(share) * 4, roll: Float(share) * 3, scale: [0.4, 0.4, 1.2])
      return ([], splash.isPart ? [Instance(turned, grey: 1, colour: Palette.stone)] : [])
    }
    // What falls into sand, moss or clouds is only gone.
    guard moment.game.place.setting.isWater else { return ([], []) }
    let share = Float((splash.since - fall) / (Splash.lasts - fall))
    let colour = Palette.stone + (palette.ground - Palette.stone) * share * share
    let wide = 0.8 + 13 * share.squareRoot()
    let place = path.transform(at: [at.x, water + 0.15, at.z], scale: [wide, 1, wide])
    var ring = Instance(place, grey: 1, colour: colour, castsShadow: false)
    shine(&ring, Double(1 - share), moment)
    return ([ring], [])
  }

  /// What can be taken has a colour of its own. For those who do not see it, there is a dark one behind, a little wider.
  private static func brass(isEdged: Bool, _ place: (_ wider: Float, _ back: Double) -> Transform) -> [Instance] {
    let one = Instance(place(0, 0), grey: 0.6, glow: 0.45, colour: Nut.brass)
    return isEdged ? [Instance(place(0.26, 0.3), grey: 1, colour: SIMD3(hex: Brand.deepWater), castsShadow: false), one] : [one]
  }

  /// A block of the car, and the change it is there for.
  private struct Piece {
    var change: Change?
    var mesh = Blocks.soft
    /// A part of another piece, which has the frame.
    var isTrim = false
    /// Cloth is not made of metal, whatever it costs.
    var isCloth = false
    var block: Instance
  }

  private static func batches(of pieces: [Piece]) -> [Batch] {
    [soft, 1, nut, cut].map { mesh in Batch(mesh: mesh, instances: pieces.filter { $0.mesh == mesh }.map(\.block)) }
  }

  /// Around what is selected, and around what is on its way until it is in its place. A frame says where it belongs, and
  /// what is solid is on the car.
  private func framed(_ moment: Moment) -> [Transform] {
    let game = moment.game
    let new = moment.bench.wanted ?? game
    return Set(moment.arriving.keys).union([moment.bench.selected].compactMap { $0 }).sorted { $0.rawValue < $1.rawValue }.flatMap { change in
      let pieces = car(change == moment.bench.selected ? new : game).filter { !$0.isTrim }
      switch change {
      // The first piece is the car itself.
      case .springs: return [pieces[0].block.transform]
      case .tripod:
        let left = Set(pieces.filter { $0.change == .steering }.map(\.block.transform.w))
        return car(game.with(game.changes.subtracting([.tripod])))
          .filter { $0.change == .steering && !$0.isTrim && !left.contains($0.block.transform.w) }.map(\.block.transform)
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
        return Instance(Transform(thin[0], thin[1], thin[2], SIMD4(middle, 1)), grey: 1, colour: Palette(.canyon).edge, castsShadow: false)
      }
    }
  }

  /// `arriving` is how far each part still is from its place, from 1 to 0. It comes from the side of the car where it belongs.
  private func car(_ game: Game, arriving: [Change: Float] = [:], dark: Float = 0, air: Air = Air()) -> [Piece] {
    var pieces: [Piece] = []
    // The nose follows the jump.
    let nose = game.isOnPlatform ? 0 : Float(-atan2(game.climb, max(game.speed, 1))) * 0.6
    let place = path.transform(at: game.car, pitch: nose, roll: Float(game.lean) * 0.12 + Float(air.lean))
    /// Not further than that, since the eye is on the same side.
    func off(_ change: Change?, _ side: SIMD3<Float>) -> SIMD3<Float> { side * 6 * (change.flatMap { arriving[$0] } ?? 0) }
    func box(
      _ at: SIMD3<Float>, _ size: SIMD3<Float>, _ colour: SIMD3<Float>, glow: Float = 0, of change: Change? = nil,
      from side: SIMD3<Float> = .zero, isCloth: Bool = false
    ) {
      let block = Instance(place * Transform(at: at + off(change, side), scale: size), grey: 1, glow: max(glow, 0.2 * dark), colour: colour)
      pieces.append(Piece(change: change, isCloth: isCloth, block: block))
    }
    func round(_ change: Change, _ at: Transform, _ colour: SIMD3<Float>, mesh: Int = 1, isTrim: Bool = false) {
      let block = Instance(place * at, grey: 1, glow: 0.2 * dark, colour: colour)
      pieces.append(Piece(change: change, mesh: mesh, isTrim: isTrim, block: block))
    }
    let (body, green, stone, metal) = (Palette.lichen, Palette.moss, Palette.stone, Palette.metal)
    func there(_ change: Change) -> Float { 1 - (arriving[change] ?? 0) }
    let (top, front, back): (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>) = ([0, 1, 0], [0, 0.25, 1], [0, 0.25, -1])
    let high: Float = 0.85
    let up = 0.18 * Float(game.level(.springs)) * there(.springs)
    box([0, 0.5 + up + high / 2, 0], [1.5, high - 0.24, 3], body)
    // Screwed together from what there was: a dark lower side, a board that is not quite level and a bent bumper.
    box([0, 0.53 + up, 0], [1.42, 0.2, 2.9], green)
    func crooked(_ at: SIMD3<Float>, _ size: SIMD3<Float>, _ roll: Float, _ colour: SIMD3<Float>, mesh: Int = Self.soft) {
      let own = place * Transform(at: at, roll: roll, scale: size)
      pieces.append(Piece(mesh: mesh, block: Instance(own, grey: 1, glow: 0.2 * dark, colour: colour)))
    }
    crooked([0.03, 0.42 + up + high * 0.6, -1.5], [0.62, 0.34, 0.1], 0.09, stone)
    for side in [Float(-1), 1] {
      crooked([0.03 + side * 0.22, 0.42 + up + high * 0.6 + side * 0.02, -1.56], [0.16, 0.16, 0.16], 0, Nut.brass, mesh: Self.nut)
    }
    crooked([0, 0.44 + up, -1.56], [1.3, 0.13, 0.12], -0.05, metal)
    // The nose, what is under the car, and the lamps at the back.
    box([0, 0.38 + up + high, 1.02], [1.3, 0.22, 0.8], body)
    box([0, 0.34 + up, 0], [1, 0.16, 2.8], Palette.tyre)
    for side in [Float(-1), 1] {
      box([side * 0.52, 0.38 + up + high * 0.6, -1.49], [0.28, 0.15, 0.08], Palette.lamp, glow: 0.4)
      box([side * 0.52, 0.38 + up + high * 0.6, 1.49], [0.26, 0.2, 0.08], stone, glow: 0.3)
    }
    if game.changes.contains(.turbo) {
      box([0, 0.6 + up + high, 1.1], [0.7, 0.15 + 0.15 * Float(game.level(.turbo)), 0.6], metal, of: .turbo, from: front)
    }
    if game.changes.contains(.spoiler) {
      box([0, 0.75 + up + high, -1.3], [1.7, 0.1, 0.45], green, of: .spoiler, from: back)
      for side in [Float(-1), 1] { box([side * 0.55, 0.56 + up + high, -1.3], [0.08, 0.4, 0.2], green, of: .spoiler, from: back) }
    }
    // Mudguards, lamps ahead, and a sail across the wind.
    if game.changes.contains(.splash) {
      for side in [Float(-1), 1] { box([side * 0.8, 0.82, 0], [0.4, 0.08, 3.1], green, of: .splash, from: [side, 0, 0]) }
    }
    for lamp in 0..<(game.level(.lamps) * 2) {
      let across = (Float(lamp) - Float(game.level(.lamps)) + 0.5) * 0.26
      box([across, 0.6 + up + high, 0.75], [0.2, 0.2, 0.12], stone, glow: 0.7, of: .lamps, from: front)
    }
    if game.changes.contains(.sail) {
      let mast = 1.1 + 0.35 * Float(game.level(.sail))
      box([0, 1.4 + up + high, -0.6], [0.06, mast - 0.1, 1], stone, of: .sail, from: top, isCloth: true)
      box([0, 0.85 + up + high + mast / 2, -0.06], [0.12, mast, 0.12], metal, of: .sail, from: top)
      box([0, 0.84 + up + high, -0.6], [0.12, 0.1, 1.1], metal, of: .sail, from: top)
    }
    if game.changes.contains(.camper) {
      box([0, 0.58 + up + high, 0.25], [1.1, 0.3, 0.6], stone, of: .camper, from: top, isCloth: true)
      box([0, 0.76 + up + high, 0.25], [0.8, 0.1, 0.6], green, of: .camper, from: top)
    }
    // One small machine on the bonnet for each that works on what the others do.
    let machines = [Change.piston, .rocket, .scrap, .streak, .dynamo, .echo, .radar, .toll, .magnet, .priority, .junction, .hoarder, .brink, .monsoon, .rumble, .hopper, .homing]
      .filter(game.changes.contains)
    for (index, machine) in machines.enumerated() {
      let across = (Float(index) - Float(machines.count - 1) / 2) * min(0.3, 1.4 / Float(machines.count))
      box(
        [across, 0.45 + up + high * 0.6, 1.55], [0.2, 0.3, 0.2], index.isMultiple(of: 2) ? stone : metal, of: machine, from: front)
    }
    let width = 0.34 + 0.16 * Float(game.level(.steering))
    func isLost(_ side: Float, _ end: Float) -> Bool { Self.lost.prefix(game.level(.tripod)).contains([side, end]) }
    for side in [Float(-1), 1] {
      for end in [Float(-1), 1] {
        // A wheel that is lost leaves the way the others come.
        let gone = isLost(side, end) ? SIMD3(side * 6 * there(.tripod), 0, 0) : off(.steering, [side, 0, 0])
        guard !isLost(side, end) || arriving[.tripod] != nil else { continue }
        let at = Transform(at: [side * 0.75, 0.36, end * 1.05] + gone, roll: .pi / 2, scale: [0.74, width, 0.74])
        round(.steering, at, Palette.tyre)
        // A pale hub with a nut, on the side that is out.
        let face = SIMD3<Float>(side * (0.75 + width / 2), 0.36, end * 1.05) + gone
        round(.steering, Transform(at: face, roll: .pi / 2, scale: [0.44, 0.05, 0.44]), stone, isTrim: true)
        round(.steering, Transform(at: face, turn: .pi / 2, scale: [0.28, 0.28, 0.28]), Nut.brass, mesh: Self.nut, isTrim: true)
      }
      if game.changes.contains(.airjump) { box([side * 0.95, 0.75, -1.1], [0.3, 0.3, 1.2], stone, of: .airjump, from: [side, 0, 0]) }
      if game.changes.contains(.wings) {
        let level = Float(game.level(.wings))
        box([side * (1.2 + 0.3 * level), 1.1, 0], [1 + 0.6 * level, 0.08, 0.9], stone, of: .wings, from: [side, 0, 0])
      }
    }
    // The luggage on the roof is one for each part that is left. They keep their places, so that a gap is seen.
    let all = max(game.parts, game.model.parts)
    for part in Self.luggage(game.parts, of: all) {
      let across = (Float(part) - Float(all - 1) / 2) * min(0.32, 1.3 / Float(all))
      box([across, 0.5 + up + high, 0], [0.24, 0.24, 0.9], stone)
    }
    // A barrel at the back for each that is for a fall.
    let barrels = [Change.towing, .garage].filter(game.changes.contains)
    for (index, barrel) in barrels.enumerated() {
      let across = (Float(index) - Float(barrels.count - 1) / 2) * 0.5
      round(barrel, Transform(at: [across, 0.8 + up, -1.7] + off(barrel, back), scale: [0.4, 0.6, 0.4]), metal)
    }
    for index in pieces.indices {
      if let change = pieces[index].change, let metal = Alloy(change, level: game.level(change)), !pieces[index].isCloth {
        pieces[index].block = Instance(pieces[index].block.transform, metal: metal, glow: 0.12 + 0.18 * dark)
        if pieces[index].mesh == Self.soft { pieces[index].mesh = Self.cut }
      }
      let clean = pieces[index].block.colour
      pieces[index].block.colour += SIMD4((Palette.sand - clean.xyz) * 0.25 * Float(air.dirt), 0)
    }
    // Snow stays on the roof and the nose.
    let deep = 0.14 * Float(air.snow)
    if deep > 0.01 {
      let snow = SIMD3<Float>(0.86, 0.92, 1)
      crooked([0, 0.38 + up + high + deep / 2, -0.4], [1.4, deep, 2], 0, snow)
      crooked([0, 0.49 + up + high + deep / 2, 1.05], [1.2, deep, 0.7], 0.02, snow)
    }
    return pieces
  }

  /// Which places on the roof still have a part. The first that is lost leaves a gap between the others.
  static func luggage(_ parts: Int, of all: Int) -> [Int] {
    let order = Array(stride(from: 1, to: all, by: 2)) + Array(stride(from: 0, to: all, by: 2))
    return order.dropFirst(all - parts).sorted()
  }

  /// What the weather is made of, blowing or falling through the air around the car.
  private func weather(_ moment: Moment) -> [Instance] {
    let (game, clock) = (moment.game, moment.idle)
    let (air, biome) = (moment.air, game.place)
    let platform = air.ground
    /// The same place in the world again and again, `width` metres apart.
    func around(_ place: Double, _ width: Double) -> Double { place - (place / width).rounded(.down) * width }
    // On the front page and the end page the eye is close to them.
    let near: Float = moment.pose == nil ? 1 : 0.4
    /// How many, how far they have moved each way, how large, how high up they reach, and how far down they begin.
    func fill(
      _ count: Double, _ moved: SIMD3<Double>, _ size: SIMD3<Float>, high: Double, low: Double, grey: Float = 0.4,
      pitch: Double = 0, roll: Double = 0, tumble: Double = 0, colour: SIMD3<Float> = .one
    ) -> [Instance] {
      drops.prefix(Int(count)).map { drop in
        let place: SIMD3<Double> = [
          game.car.x * 0.8 - 15 + around(drop.x * 30 + moved.x, 30),
          platform - low + around(drop.y * high + moved.y, high),
          game.car.z + 4 + around(drop.z * 60 + moved.z - game.car.z, 60),
        ]
        let turned = path.transform(at: place, pitch: Float(pitch), roll: Float(roll + tumble * (drop.x * 9 + clock * 3)), scale: size * near)
        return Instance(turned, grey: grey, glow: 0.14, colour: colour, castsShadow: false)
      }
    }
    var all: [Instance] = []
    if biome == .peaks {
      all += fill(260 * air.rain, [air.blown * 1.6, -5 * clock, -clock], [0.15, 0.15, 0.15], high: 16, low: 4, grey: 0.9)
    } else {
      // Long the way it falls as seen from the car, so that it comes towards the one who drives fast.
      let isMud = game.track.phenomena.contains(.mudrain)
      all += fill(
        260 * air.rain, [air.blown, -26 * clock, 0], isMud ? [0.09, 0.7, 0.09] : [0.045, 1.1, 0.045], high: 16, low: 4, grey: 0.55,
        pitch: atan(game.speed * 0.5 / 26), roll: atan(air.wind / 26), colour: isMud ? [0.75, 0.55, 0.4] : [0.88, 0.95, 1])
    }
    all += fill(150 * air.dust, [5 * clock, 0.4 * clock, -4 * clock], [0.3, 0.07, 0.12], high: 9, low: 2, grey: 0.6, colour: Palette.sand)
    // A wind is seen in what the place has that is light enough to blow away.
    let carried = biome.setting.carried
    all += fill(
      130 * air.windy, [air.blown * 5, 0, -2 * clock], carried.size, high: carried.high, low: 1, grey: 1,
      tumble: carried.tumbles ? 1 : 0, colour: carried.colour)
    let phenomena = game.track.phenomena
    if phenomena.contains(.dustdevil) { all += warmAir(moment) }
    if phenomena.contains(.thunder) { all += bolt(moment, on: platform) }
    if phenomena.contains(.rainbow) { all += rainbow(moment, on: platform) }
    if phenomena.contains(.mirage) { all += mirage(moment) }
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
      _ kind: Weather, _ count: Double, _ speed: SIMD3<Double>, _ size: SIMD3<Float>, high: Double, grey: Float,
      colour: SIMD3<Float> = .one
    ) -> [Instance] {
      drops.prefix(Int(count * moment.game.strength(of: kind, on: track))).map { drop in
        let place: SIMD3<Double> = [
          middle - wide / 2 + around(drop.x * wide + speed.x * clock, wide),
          way.start.y - 6 + around(drop.y * high + speed.y * clock, high),
          way.start.z + around(drop.z * 90 + speed.z * clock, 90),
        ]
        var one = Instance(way.path.transform(at: place, scale: size), grey: grey, glow: 0.12, colour: colour, castsShadow: false)
        one.colour.w = dust * 0.7
        return one
      }
    }
    let (isSnow, carried) = (way.track.place(at: way.start.z) == .peaks, way.track.place(at: way.start.z).setting.carried)
    let drop: SIMD3<Float> = isSnow ? [0.5, 0.5, 0.5] : [0.2, 5, 0.2]
    let fall: SIMD3<Double> = isSnow ? [wind, -5, -1] : [0, -30, 0]
    return fill(.rain, 240, fall, drop, high: 44, grey: isSnow ? 0.95 : 0.22)
      + fill(.dust, 260, [wind, 0.4, 0], [0.6, 0.4, 0.6], high: 24, grey: 0.42)
      + fill(.windy, 160, [wind * 5, 0, 0], carried.size * 5, high: 26, grey: 1, colour: carried.colour)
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

  /// Two pillars of dust that turn, one on each side of the road: soft lumps on top of each other, wider further up.
  private func dustPillars(_ moment: Moment) -> [Instance] {
    return [-1.0, 1].flatMap { side in
      (0..<14).map { index in
        let up = Double(index) / 13
        let turn = moment.idle * (1.6 - up) + Double(index) * 2.4
        let wide = 2.2 + 8 * up * up
        let z = moment.game.car.z + 74 + side * 14 + sin(turn) * wide * 0.16
        let x = side * (19 + 2 * sin(moment.idle * 0.4 + side + up)) + cos(turn) * wide * 0.16
        var one = Instance(
          path.transform(at: [x, moment.air.ground - 8 + 36 * up, z], turn: Float(turn), scale: [Float(wide), 4.6, Float(wide)]),
          grey: 0.7, colour: Palette.sand * 0.8, castsShadow: false)
        one.colour.w = 0.6 + 0.35 * Float(up)
        return one
      }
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
    let cloud: Float = game.track.phenomena.contains(.rainbow) ? 0.25 : 0.6
    return [haze(dust: dust), 1 - cloud * rain - 0.3 * dust * (1 - rain)]
  }
}

extension Game {
  /// The same car with other changes, standing at the start.
  fileprivate func with(_ changes: Set<Change>) -> Game { Game(track: track, changes: changes, levels: levels, parts: parts) }
}
