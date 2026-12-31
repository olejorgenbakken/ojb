import Driving
import Foundation
import Shapes

/// The whole world: rock in layers above still water, the car, the signs and the weather.
struct Blocks: Part {
  private static let signs = Signs()
  static let meshes = [
    Mesh.roundedBox(radius: 0, steps: 1),
    // A wheel, one metre across and wide, with its axle up.
    Mesh.turned([[0, -0.5], [0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [0.5, 0.5], [0, 0.5]], sides: 16),
  ] + signs.meshes + [Nut.mesh, flatStone, rings, corner] + Self.more
  private static let more: [Mesh] = Form.meshes + Scenery.meshes + Sock.meshes + Nut.pieces
  /// Where each of the last ones is.
  static let nut = 2 + signs.meshes.count
  static let stone = nut + 1
  static let ring = nut + 2
  private static let floor = nut + 3
  private static let forms = nut + 4
  /// All that the car is made of, and the chain that lets it down.
  static let ofCar = forms..<(forms + Form.allCases.count)
  static let scenery = forms + Form.allCases.count
  static let sock = scenery + Scenery.meshes.count
  static let rag = sock + 1
  static let engraved = sock + Sock.meshes.count
  static let cylinder = 1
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
  let path: Path
  /// One of the next ways, with other weather than here: where it begins, and which of `rocks` it is.
  private struct Way {
    var track: Track
    var path: Path
    var start: SIMD3<Double>
    var rock: Int
  }
  private var ahead: [Way] = []
  /// The painted stones of the way that is driven, and those of the others.
  let kerbs: (own: [Kerb], other: [Kerb])
  private let drops: [SIMD3<Double>]
  /// The ways that are not driven, or not yet. The signs at their next choice stand there already.
  private let others: [(track: Track, path: Path, from: Double)]
  private let markers: [Signs.Marker]
  /// Metres of them that are built. What comes when one is chosen is behind it, in the haze.
  static let beyond = 440.0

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
    let own = stretches.count
    var others: [(track: Track, path: Path, from: Double)] = []
    func addWay(_ track: Track, from end: Double) {
      others.append((track, Path(track), end))
      add(track, others.last!.path, from: end, to: end + Self.beyond)
    }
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
    self.others = others
    markers = stretches.flatMap(Signs.markers)
    sides = Set([track.biome, track.tunnel?.to ?? track.biome]).reduce(into: [:]) { $0[$1] = Built(stretches, in: $1) }
    kerbs = (stretches.prefix(own).flatMap(Self.kerbs), stretches.dropFirst(own).flatMap(Self.kerbs))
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
    // The way in to an escape is in the gap where the line along the road ends, and lower than the road. So its last metres are lit.
    let line = Palette(game.place).strata[0]
    let escape = game.track.nextChoice.flatMap { $0.isEscape ? game.track.platforms[$0.approach].end : nil }
    var still: [Int: [Instance]] = [:]
    let here = sides[game.place]!
    for (index, rock) in here.rocks.enumerated() {
      // Dust hides the way that has it, also from here.
      let dust = ahead.first { $0.rock == index }.map { Self.haze(dust: Float(game.dust(on: $0.track))) } ?? 0
      // All that is built, so that nothing comes from nowhere. Only thin rings are not there further away, where they would flicker.
      for one in rock.still {
        guard moment.isNear(one.z, behind: 40, ahead: one.mesh == Self.ring ? 180 : .infinity) else { continue }
        var living = one.block
        if let life = one.life { live(&living, life, one.z, moment) }
        var block = beside(living)
        block.colour.w = dust
        // The sky is seen in the wet road, and its dark edge stays as dark.
        if one.block.colour.xyz == road { block.look.z = -rain }
        let leadsOut = escape.map { one.z < $0 && one.z > $0 - 45 && one.block.look.w == 0 && one.block.colour.xyz == line } ?? false
        if leadsOut || one.isSecret {
          let glint = moment.glint(at: one.z, from: 2)
          block.look.y += 0.9 * glint
          block.colour = SIMD4(block.colour.xyz + (Palette.light - block.colour.xyz) * glint, block.colour.w)
        }
        if one.mesh == Self.ring { shine(&block, 0.75 + 0.25 * sin(moment.idle * 0.7 + one.z), moment) }
        still[one.mesh, default: []].append(block)
      }
    }
    for far in game.place.setting.afar(moment.camera) { still[far.mesh, default: []].append(far.block) }
    // Further back too, since what is beside the road ahead can belong to a part of it that is behind a bend.
    let floor = here.ground.still.filter { moment.isNear($0.z, behind: 90, ahead: .infinity) }.map { beside($0.block) }
    var boxes = still.removeValue(forKey: 0) ?? []
    boxes += spray(moment)
    // A drop close to the eye would lie across all of a picture that stands still.
    boxes += weather(moment).filter { moment.page == 0 || ($0.transform.w.xyz - moment.camera.eye).length > 6 * moment.page }
    var ledges: (boxes: [Instance], patches: [Instance]) = ([], [])
    for (ledge, out) in moment.ledges where moment.isNear(ledge.edge.z, behind: 60, ahead: .infinity) {
      // All of it lies still, and more of what is ahead is there the further out the front is.
      for laid in [
        laid(on: ledge, from: -Ledge.deep, to: 0, before: out < 0 ? out : .infinity), laid(on: ledge, from: -Ledge.deep - Ledge.behind, to: -Ledge.deep),
        laid(on: ledge, from: 0, to: Ledge.ahead, before: out),
      ] {
        ledges.boxes += laid.boxes.map(beside)
        ledges.patches += laid.patches.map(beside)
      }
      ledges.boxes += self.ledge(ledge, out: out).map(beside)
    }
    for way in ahead where moment.isNear(way.start.z) { boxes += weather(over: way, moment) }
    func isHere(_ kerb: Kerb) -> Bool { kerb.biome == game.place && moment.isNear(kerb.z) }
    boxes += kerbs.other.filter(isHere).map { beside($0.block) }
    boxes += kerbs.own.filter(isHere).map { lit($0, moment) }
    boxes += stones(moment)
    // Straight below, to see where the car will land.
    let below = (game.track.platforms + game.track.below).filter {
      $0.start <= game.car.z && $0.end >= game.car.z && abs(game.car.x - $0.centre.x) < $0.size.x / 2 + 0.5
    }.map(\.top).filter { $0 <= game.car.y }.max()
    var light: [Instance] = []
    if let below, !game.isOnPlatform {
      let palette = Palette(game.place)
      // The jets light the road, all around the shadow, since that is what is seen from above.
      let burns = game.level(.rocket) > 0 ? moment.doing.fresh(.rocket, 0.5) : 0
      if burns > 0 {
        let place = path.transform(at: [game.car.x, below + 0.03, game.car.z], scale: [3.4, 0.02, 4.6])
        light.append(Instance(place, grey: 1, glow: 0.8, colour: Car.jet, castsShadow: false))
      }
      // The body and the two axles, so that it is the shadow of the car and not a hole.
      let axles = Dictionary(grouping: Mounts(game.model).wheels, by: \.z).sorted { $0.key < $1.key }.map { z, wheels -> (Double, SIMD3<Float>) in
        let wide = wheels.map { abs($0.x) * 2 + $0.wide }.max() ?? 0
        return (Double(z), [wide, 0.04, wheels[0].size])
      }
      for (along, size) in axles + [(0, [1.4, 0.04, 3])] {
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
    var rings = splash(moment) + fish(moment)
    let twist = moment.twist ?? Twist.driven(game)
    var pieces = car(game, twist, moment.stance, dark: moment.dark, air: moment.air, doing: moment.doing)
    pieces += moment.stance.leaving.flatMap { gone in
      car(gone.game.at(game), twist, Stance(parts: [gone.change: gone.part]), dark: moment.dark).filter { $0.change == gone.change }
    }
    let life = alive(moment, seat: Self.top(of: pieces))
    // It holds the hook of the car, which is pulled up over its back, and goes on from there when it has let go.
    if let up = moment.stance.hook, let own = pieces.first(where: { $0.change == .towing })?.block.transform.w.xyz,
      let hook = pieces.first(where: { $0.change == .towing && $0.form == .arch })?.block.transform.w.xyz
    {
      let held = up == 0 ? hook : own + [0, (hook - own).length + up, 0]
      pieces += Self.chain(from: held).map { Piece(form: .ring, block: $0) }
    }
    boxes += life.boxes
    rings += life.rings
    let signs = Self.signs.drawn(game, path: path, dark: moment.dark, secret: { moment.glint(at: $0, from: 2) })
    var more = [Signs.drawn(markers.filter { moment.isNear($0.z, ahead: .infinity) }, dark: moment.dark)]
    for way in others {
      guard let next = way.track.nextChoice, next.end > game.car.z, next.z < way.from + Self.beyond else { continue }
      more.append(Self.signs.drawn(game.on(way.track), path: way.path, dark: moment.dark, isAfar: true))
    }
    light += more.flatMap(\.cylinders)
    // Their meshes come after the box and the wheel.
    var plates = (signs.signs + more.flatMap(\.signs)).map { Batch(mesh: $0.mesh + 2, instances: $0.instances) }
    // On all the ways, so that nothing comes when one is chosen, and as far away as the haze lets them be seen.
    var left = game.track.pickups.indices.filter { game.isThere($0) && moment.isNear(game.track.pickups[$0].place.z, ahead: .infinity) }
      .map { (kind: game.track.pickups[$0].kind, place: game.place(of: $0), path: path) }
    for way in others {
      left += way.track.pickups.filter { one in
        [.nut, .times].contains(one.kind) && one.toll <= game.level(.toll) && one.place.z >= way.from && one.place.z < way.from + Self.beyond
          && moment.isNear(one.place.z, ahead: .infinity)
      }.map { ($0.kind, $0.place, way.path) }
    }
    let nuts = left.filter { $0.kind == .nut }
      .flatMap { nut in
        let swing = 0.3 * Float(sin(moment.idle * 2.2 + nut.place.z))
        return Self.brass(isEdged: moment.isEdged) { wider, back in
          nut.path.transform(
            at: nut.place + [0, 0, back], turn: Nut.turned + swing, scale: SIMD3(repeating: 1.1) + [1.6, 1.6, 0] * wider)
        }
      }
    plates.append(Batch(mesh: Self.nut, instances: nuts))
    for one in left where one.kind == .times { boxes += Self.times(one.path.transform(at: one.place + [0, 0.85, 0])) }
    var (cloth, rags, old) = ([Instance](), [Instance](), [Piece]())
    for (index, pickup) in game.track.pickups.enumerated() where ![.nut, .times].contains(pickup.kind) && moment.isNear(pickup.place.z) {
      // What the car lacks is the next band of its windsock.
      let isLacking = pickup.kind == .oldCar || game.parts < game.model.parts
      let hasBand = moment.shot == .driving && isLacking && game.isThere(index)
      guard pickup.kind == .oldCar || hasBand,
        let platform = game.track.platforms.first(where: { $0.start < pickup.place.z && $0.end > pickup.place.z && abs(pickup.place.x - $0.centre.x) < $0.size.x / 2 })
      else { continue }
      // At the outer edge of an island, and else on the side where it is taken.
      let glint = moment.glint(at: pickup.place.z, from: 1)
      let side = pickup.kind == .part ? (pickup.place.x < platform.centre.x ? -1 : 1) : game.track.spot?.side ?? 1
      let outer = SIMD3(platform.centre.x + side * (platform.size.x / 2 - (pickup.kind == .part ? 0.2 : 1.1)), pickup.place.y, pickup.place.z)
      var top = path.transform(at: outer + [0, 3.6, 0], scale: .one)
      if pickup.kind == .oldCar {
        let car = path.transform(at: outer, turn: -Float(side) * 0.5, roll: Float(side) * 0.07, scale: .one)
        old += Self.oldCar(at: car, side: Float(side), glow: 0.4 * glint)
        top = car * Transform(at: [0, 3.6, -1.2], scale: .one)
        light.append(Instance(car * Transform(at: [0, 2.45, -1.2], scale: [0.09, 2.3, 0.09]), grey: 1, colour: Palette.tyre))
      } else {
        light.append(Instance(path.transform(at: outer + [0, 1.8, 0], scale: [0.18, 3.6, 0.18]), grey: 1, colour: Palette.tyre))
      }
      if hasBand {
        let band = Self.band(game.parts, from: top, side: Float(side), past: Float(moment.game.car.z - pickup.place.z), isFaded: pickup.kind == .oldCar, glint, moment)
        cloth += band.dropLast()
        rags += band.suffix(1)
      }
    }
    if game.track.phenomena.contains(.duststorm) { still[Scenery.bush.mesh, default: []] += dustPillars(moment) }
    plates += [Batch(mesh: Self.floor, instances: floor, of: .floor), Batch(mesh: Self.ring, instances: rings)]
    // In the same order each time.
    plates += still.sorted { $0.key < $1.key }.map { Batch(mesh: $0.key, instances: $0.value) }
    // It is a part of the place.
    plates += Self.batches(of: old, as: .land)
    plates += [Batch(mesh: 0, instances: ledges.boxes, of: .ledge), Batch(mesh: Scenery.bush.mesh, instances: ledges.patches, of: .ledge)]
    if moment.shot == .workshop {
      boxes += framed(moment, twist).flatMap(Self.frame)
      let pole = Pole.drawn(at: path.transform(at: game.car, turn: .pi), moment)
      light += pole.rods
      plates += pole.cloth
    }
    if let hanging = moment.hanging {
      if let sign = hanging.sign(from: path.transform(at: game.car + [0, 1.6, 0]).w.xyz, to: moment.camera) { boxes += Self.times(sign) }
      plates += Self.gathered(hanging.drawn(from: moment.camera, wind: moment.air.wind, clock: moment.idle, dark: moment.dark, roll: moment.roll))
    }
    plates += [Batch(mesh: Self.sock, instances: cloth), Batch(mesh: Self.rag, instances: rags)]
    return [Batch(mesh: 0, instances: boxes), Batch(mesh: Self.cylinder, instances: signs.cylinders + light)] + plates + Self.batches(of: pieces)
  }

  /// A band that was torn off the windsock, and caught on something. It flies with the wind there, and hangs when there is none.
  /// The car pushes it out from the road when it comes close, or it would hang in front of the eye. `past` is metres it has come past.
  private static func band(_ number: Int, from top: Transform, side: Float, past: Float, isFaded: Bool, _ glint: Float, _ moment: Moment) -> [Instance] {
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
      let wide = 0.67 * Float(pow(Double(Sock.taper), Double(piece)))
      let place = Transform(SIMD4(across * wide, 0), SIMD4(ahead.cross(across) * wide, 0), SIMD4(ahead * 0.75, 0), SIMD4(at, 1))
      at += ahead * 0.75
      // The last of it is a rag of the band beside.
      let colour = colours[piece == 3 ? 1 : 0]
      return Instance(
        top * place, grey: 1, glow: 0.12 + 0.35 * moment.dark + 0.9 * glint, colour: isFaded ? colour * 0.7 + Palette.metal * 0.3 : colour)
    }
  }

  /// A car that somebody left, of the same kind as the first. Its nose is towards the road and a wheel is gone.
  private static func oldCar(at place: Transform, side: Float, glow: Float) -> [Piece] {
    let (rust, gone) = (SIMD3<Float>(hex: 0x9A5A3C), Mounts(.rally).wheels.first { $0.z > 0 && $0.x * side < 0 }!)
    var pieces = Car(.rally).pieces.filter { piece in
      let at = piece.at.w.xyz
      return !([.tyre, .slick, .hub, .nut, .drum].contains(piece.form) && (at - [gone.x, gone.size / 2, gone.z]).length < gone.size / 2)
    }
    for index in pieces.indices {
      let colour = pieces[index].colour
      pieces[index].colour = colour == Palette.lichen ? rust : colour == Palette.moss ? rust * 0.75 : colour * 0.6 + rust * 0.15
    }
    return pieces.map { Piece(change: nil, form: $0.form, isTrim: true, block: Instance(place * $0.at, grey: 1, glow: glow, colour: $0.colour)) }
  }

  /// The rock where a track begins or ends. Its front can be some metres further out than its place.
  private func ledge(_ ledge: Ledge, out: Double) -> [Instance] {
    let palette = Palette(path.track.place(at: ledge.edge.z))
    var (front, top) = (out, 0.03)
    // Down into the ground, wherever that is.
    let deep = path.track.place(at: ledge.edge.z).setting.depth + 8
    return [(high: 0.16, out: 0.0, colour: palette.strata[0]), (deep, 0.12, Self.dark(palette.strata[2]))].map { band in
      front += band.out
      let (long, middle) = (Ledge.deep + Ledge.behind + front, (front - Ledge.deep - Ledge.behind) / 2)
      let place = path.transform(
        at: ledge.edge + [0, top - band.high / 2, middle], scale: SIMD3<Float>(SIMD3(Ledge.wide, band.high, long)))
      top -= band.high
      return Instance(place, grey: 1, colour: band.colour)
    }
  }

  /// What the ground is like there: boards by the sea, tiles on the roofs, ripples in the sand, and else patches of what grows or
  /// lies there. All of it is lower than what the wheels stand on.
  private func laid(on ledge: Ledge, from rear: Double, to front: Double, before shown: Double = .infinity) -> (boxes: [Instance], patches: [Instance]) {
    let palette = Palette(path.track.place(at: ledge.edge.z))
    var random = SeededRandom(state: UInt64(abs(ledge.edge.z) * 10) + 7 + UInt64(abs(rear + Ledge.deep) * 1000))
    let (from, half, base) = (rear + 0.15, Ledge.wide / 2, palette.strata[0])
    func flat(_ x: Double, _ z: Double, _ size: SIMD2<Float>, _ colour: SIMD3<Float>, turn: Float = 0, high: Float = 0.03, above: Double = 0) -> Instance {
      Instance(
        path.transform(at: ledge.edge + [x, 0.02 + above, z], turn: turn, scale: [size.x, high, size.y]), grey: 1, colour: colour, castsShadow: false)
    }
    /// How deep a row is, how much of it is seen, how long a piece can be and how much they differ.
    func rows(_ deep: Double, _ share: Double, _ long: ClosedRange<Double>, _ shade: ClosedRange<Float>) -> [Instance] {
      stride(from: from + deep / 2, through: front - deep / 2, by: deep).flatMap { z -> [Instance] in
        var (x, row) = (-half - Double.random(in: 0...long.lowerBound, using: &random), [Instance]())
        while x < half {
          let (start, end) = (max(x, -half), min(half, x + .random(in: long, using: &random)))
          if end - start > 0.1 {
            row.append(flat((start + end) / 2, z, [Float(end - start) - 0.05, Float(deep * share)], base * Float.random(in: shade, using: &random)))
          }
          x = end
        }
        return z + deep / 2 > shown ? [] : row
      }
    }
    func patches(_ count: Int, _ high: Float, _ colours: [SIMD3<Float>]) -> [Instance] {
      (0..<Int((Double(count) * min(1, (front - rear) / Ledge.deep)).rounded())).compactMap { index in
        var size = SIMD2<Float>(.random(in: 0.9...3.4, using: &random), .random(in: 0.5...1.6, using: &random))
        // None is longer than there is room for, whichever way it lies.
        size *= min(1, Float(front - from) * 0.98 / hypot(size.x, size.y))
        let reach = Double(hypot(size.x, size.y)) / 2
        let (x, z) = (Double.random(in: reach - half...half - reach, using: &random), Double.random(in: from + reach...front - reach, using: &random))
        let turn = Float.random(in: -0.35...0.35, using: &random)
        return z + reach > shown ? nil : flat(x, z, size, colours[index % colours.count], turn: turn, high: high, above: Double(index) * 0.0006)
      }
    }
    switch path.track.place(at: ledge.edge.z) {
    case .sea: return (rows(0.55, 0.9, 5...9, 0.86...1.08), [])
    case .roofs: return (rows(0.62, 0.92, 0.7...0.9, 0.84...1.1), [])
    case .desert: return (rows(0.8, 0.45, 4...11, 0.9...0.97), [])
    case .canyon: return (patches(34, 0.03, [base * 0.9, palette.cap, base * 1.08]), [])
    case .forest: return ([], patches(46, 0.05, [palette.cap, palette.cap * 0.8, base * 0.88]))
    case .peaks: return ([], patches(40, 0.05, [palette.cap, palette.cap * 1.25, base * 0.88]))
    case .sky, .moon: return ([], patches(44, 0.05, [palette.cap, palette.cap * 0.88, base * 0.9]))
    case .mine: return (rows(0.7, 0.8, 4...9, 0.8...1.04), [])
    case .nightCity: return (rows(1.7, 0.94, 1.7...1.9, 0.9...1.05), [])
    }
  }

  /// The side of the ledge, where there are pale words in the workshop, so it is never lighter than this.
  private static func dark(_ colour: SIMD3<Float>) -> SIMD3<Float> { colour * min(1, 0.12 / colour.brightness) }

  /// Where the car is, with its own middle at the origin.
  private func held(_ game: Game, _ twist: Twist, lean: Float = 0) -> Transform {
    let turn = Float.pi / 180
    return path.transform(at: game.car, turn: twist.turn * turn, pitch: twist.tip * turn, roll: twist.lean * turn + lean)
  }

  /// The car as it stands in the workshop.
  func standing(_ game: Game, on bench: Bench) -> [Around.Block] {
    car(game, Twist(turn: Float(bench.view.yaw * 180 / .pi) - 180)).map { Around.Block(change: $0.change, transform: $0.block.transform) }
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
    guard game.isOnPlatform, !moment.isStill else { return [] }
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

  /// Rings spread where it fell into the water, and fade.
  private func splash(_ moment: Moment) -> [Instance] {
    guard let splash = moment.splash else { return [] }
    let (at, water, palette) = (
      splash.at, sides[moment.game.place]!.ground.height(at: path.place(splash.at)) - Double(path.height(at: splash.at.z)), Palette(moment.game.place))
    let fall = Splash.fall
    guard splash.since > fall else { return [] }
    // What falls into sand, moss or clouds is only gone.
    guard moment.game.place.setting.isWater else { return [] }
    let share = Float((splash.since - fall) / (Splash.lasts - fall))
    let colour = Palette.stone + (palette.ground - Palette.stone) * share * share
    let wide = 0.8 + 13 * share.squareRoot()
    let place = path.transform(at: [at.x, water + 0.15, at.z], scale: [wide, 1, wide])
    var ring = Instance(place, grey: 1, colour: colour, castsShadow: false)
    shine(&ring, Double(1 - share), moment)
    return [ring]
  }

  /// What can be taken has a colour of its own. For those who do not see it, there is a dark one behind, a little wider.
  private static func brass(isEdged: Bool, _ place: (_ wider: Float, _ back: Double) -> Transform) -> [Instance] {
    let one = Instance(place(0, 0), grey: 0.6, glow: 0.45, colour: Nut.brass)
    return isEdged ? [Instance(place(0.26, 0.3), grey: 1, colour: SIMD3(hex: Brand.deepWater), castsShadow: false), one] : [one]
  }

  /// The sign for times on a plate, pale on dark, so that it is told from a nut without its colour.
  private static func times(_ place: Transform) -> [Instance] {
    func one(_ own: Transform, _ colour: SIMD3<Float>, glow: Float) -> Instance { Instance(place * own, grey: 1, glow: glow, colour: colour) }
    let bars = [Float.pi / 4, -.pi / 4].map { one(Transform(at: [0, 0, -0.06], roll: $0, scale: [1.05, 0.24, 0.08]), Palette.stone, glow: 0.6) }
    return [
      one(Transform(at: [0, 0, 0.05], scale: [1.72, 1.42, 0.08]), Palette.stone, glow: 0.45),
      one(Transform(scale: [1.54, 1.24, 0.1]), SIMD3(hex: Brand.deepWater), glow: 0.12),
    ] + bars
  }

  /// A block of the car, and the change it is there for.
  private struct Piece {
    var change: Change?
    var form: Form
    /// A part of another piece, which has the frame.
    var isTrim = false
    var block: Instance
  }

  /// One for each mesh, in the same order each time.
  private static func gathered(_ batches: [Batch]) -> [Batch] {
    Dictionary(grouping: batches, by: \.mesh).sorted { $0.key < $1.key }.map { Batch(mesh: $0.key, instances: $0.value.flatMap(\.instances)) }
  }

  /// The highest place on the car.
  private static func top(of pieces: [Piece]) -> SIMD3<Float>? {
    let tops = pieces.map { piece -> SIMD3<Float> in
      let one = piece.block.transform
      let high: Float = abs(one.x.y) + abs(one.y.y) + abs(one.z.y)
      return one.w.xyz + SIMD3(0, high / 2, 0)
    }
    return tops.max { $0.y < $1.y }
  }

  private static func batches(of pieces: [Piece], as what: Batch.Of = .car) -> [Batch] {
    Form.allCases.compactMap { form in
      let own = pieces.filter { $0.form == form }.map(\.block)
      return own.isEmpty ? nil : Batch(mesh: forms + form.rawValue, instances: own, of: what)
    }
  }

  /// Around what is selected, and around what is on its way until it is in its place. A frame says where it belongs, and
  /// what is solid is on the car.
  private func framed(_ moment: Moment, _ twist: Twist) -> [Transform] {
    let game = moment.game
    let new = moment.bench.wanted ?? game
    return Set(moment.stance.parts.filter { $0.value.away > 0 }.keys).union([moment.bench.selected].compactMap { $0 }).sorted { $0.rawValue < $1.rawValue }.flatMap { change in
      let shown = change == moment.bench.selected ? new : game
      let pieces = car(shown.at(game), twist).filter { !$0.isTrim && $0.change == change }.map(\.block.transform)
      // One frame for a thing, and one on each side of the car for what is on both.
      return Self.boxes(around: pieces, on: held(game, twist))
    }
  }

  /// What is close together is one thing.
  private static func boxes(around pieces: [Transform], on car: Transform) -> [Transform] {
    var boxes: [(low: SIMD3<Float>, high: SIMD3<Float>)] = pieces.map { piece in
      let corners = (0..<8).map { corner -> SIMD3<Float> in
        let from = piece.corner(corner) - car.w.xyz
        return [from.dot(car.x.xyz), from.dot(car.y.xyz), from.dot(car.z.xyz)]
      }
      return (corners.reduce(corners[0], pointwiseMin), corners.reduce(corners[0], pointwiseMax))
    }
    var index = 0
    while index < boxes.count {
      let near = boxes.indices.first { other in
        other > index && (0..<3).allSatisfy { boxes[index].low[$0] - 0.12 < boxes[other].high[$0] && boxes[other].low[$0] - 0.12 < boxes[index].high[$0] }
      }
      if let near {
        let other = boxes.remove(at: near)
        boxes[index] = (pointwiseMin(boxes[index].low, other.low), pointwiseMax(boxes[index].high, other.high))
        index = 0
      } else {
        index += 1
      }
    }
    return boxes.map { car * Transform(at: ($0.low + $0.high) / 2, scale: $0.high - $0.low + 0.04) }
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

  /// The car on the road. What moves on it is in `stance`, and what it does in `doing`.
  private func car(
    _ game: Game, _ twist: Twist, _ stance: Stance = Stance(), dark: Float = 0, air: Air = Air(), doing: Car.Doing = .init()
  ) -> [Piece] {
    let place = held(game, twist, lean: Float(air.lean)) * Transform(turn: stance.yaw)
    var stance = stance
    stance.heave -= twist.sink
    let levels = Dictionary(uniqueKeysWithValues: game.changes.map { ($0, game.level($0)) })
    let car = Car(game.model, levels: levels, stance: stance, doing: doing)
    var pieces = car.pieces.map { piece -> Piece in
      var form = piece.form
      var block = Instance(place * piece.at, grey: 1, glow: max(piece.glow, 0.2 * dark), colour: piece.colour)
      if let change = piece.change, !piece.hasOwnColour, let metal = Alloy(change, level: game.level(change)) {
        block = Instance(place * piece.at, metal: metal, glow: max(0.12 + 0.18 * dark, piece.glow))
        // Its edges are cut, so that each side catches its own light.
        if form == .box, piece.at.x.xyz.length > 0.2, piece.at.z.xyz.length > 0.2, piece.at.y.xyz.length > 0.1 { form = .cut }
      }
      if piece.glow < 0.6 { block.colour += SIMD4((Palette.sand - block.colour.xyz) * 0.25 * Float(air.dirt), 0) }
      return Piece(change: piece.change, form: form, isTrim: piece.isTrim, block: block)
    }
    // Snow stays on the roof and on what is left.
    let deep = 0.12 * Float(air.snow)
    if deep > 0.01 {
      for one in car.snow(deep) {
        pieces.append(Piece(form: .cut, isTrim: true, block: Instance(place * one, grey: 1, glow: 0.2 * dark, colour: [0.86, 0.92, 1])))
      }
    }
    return pieces
  }

  /// What the weather is made of, blowing or falling through the air around the car.
  private func weather(_ moment: Moment) -> [Instance] {
    let (game, clock) = (moment.game, moment.idle)
    let (air, biome) = (moment.air, game.place)
    let platform = air.ground
    /// The same place in the world again and again, `width` metres apart.
    func around(_ place: Double, _ width: Double) -> Double { place - (place / width).rounded(.down) * width }
    // On a page the eye is close to them.
    let near: Float = 1 - 0.6 * moment.page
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

  /// How thick the haze is, how much of the sun is left, and how many metres one can see.
  static func air(_ game: Game) -> SIMD3<Float> {
    let (dust, rain) = (Float(game.dust), Float(game.strength(of: .rain)))
    // Among sunlit drops there is a rainbow.
    let cloud: Float = game.track.phenomena.contains(.rainbow) ? 0.25 : 0.6
    let (setting, opened) = (game.place.setting, opened(game))
    let clear = setting.haze + (haze(dust: 0) - setting.haze) * opened
    return [max(clear, haze(dust: dust)), 1 - cloud * rain - 0.3 * dust * (1 - rain), setting.sight + (Camera.far - setting.sight) * opened]
  }

  /// From 0 to 1 on the last metres before the finish, when all of the track is built. The places behind it come out of the haze there.
  private static func opened(_ game: Game) -> Float {
    guard game.track.nextChoice == nil else { return 0 }
    let from = max(game.track.choices.last?.end ?? 0, game.track.length - 420)
    let share = max(0, min(1, (game.car.z - from) / max(60, game.track.length - 120 - from)))
    return Float(share * share * (3 - 2 * share))
  }
}

extension Game {
  /// The same car, standing at the place of another.
  fileprivate func at(_ other: Game) -> Game {
    var game = self
    game.follow(other)
    return game
  }
}
