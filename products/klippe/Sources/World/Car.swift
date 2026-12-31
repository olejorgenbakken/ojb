import Driving
import Foundation
import Shapes

/// The car and all that is screwed on it, in its own space: to the right, up from the road and ahead. It knows nothing about
/// where the car is or what light there is.
struct Car {
  struct Piece {
    var form: Form
    /// The upgrade it is a part of. Nothing for the car itself.
    var change: Change?
    var upgrade: Upgrade?
    /// It is on another piece, and has no frame in the workshop.
    var isTrim = false
    /// Cloth, glass, rubber and nuts are not of metal, whatever it costs.
    var hasOwnColour = false
    var at: Transform
    var colour: SIMD3<Float>
    var glow: Float = 0
  }

  /// What the car does just now, which its parts answer to. As it is here, it stands still in the workshop.
  struct Doing: Sendable {
    var clock: Float
    init(clock: Float = 0) { self.clock = clock }
    /// From 0 to 1: how fast it goes, how much of that is a boost, and how much it is pressed down by a landing.
    var (speed, boost, landing): (Float, Float, Float) = (0, 0, 0)
    var isInAir = false
    /// Metres a second up, and to the right for the wind.
    var (climb, wind): (Float, Float) = (0, 0)
    /// How much there is of what is needed for the next boost, `×` or part. All of it in the workshop.
    var shares: [Change: Float] = [:]
    var airJumpsLeft: Int?
    /// How many strips before the edge it has reached.
    var strips = 0
    /// Whether a fall now would take the multiplier and not a part.
    var isTowed = true
    /// A bend is driven on the inside.
    var isInside = false
    /// Whether a part is lost. How many is told by the windsock, and never by the car.
    var isHurt = false
    /// Nuts that are not spent, up to what counts.
    var saved: Float = 0.4
    /// Rain, dust or wind.
    var isWeather = false
    /// Seconds since each last did something.
    var since: [Change: Float] = [:]

    /// What was seen last, to know what happened.
    private var last: (tally: Tally, row: Int, isOnPlatform: Bool, impact: Double, airJumpsLeft: Int, streak: Double)?

    /// How much is there of what it needs.
    func share(_ change: Change) -> Float { shares[change] ?? 1 }

    /// Follows the game, one frame at a time.
    mutating func follow(_ game: Game, clock: Double, step: Double, isStill: Bool) {
      func ease(_ value: inout Float, to goal: Double, over seconds: Double) { value += (Float(goal) - value) * Float(min(1, step / seconds)) }
      self.clock = isStill ? 0 : Float(clock)
      since = since.mapValues { $0 + Float(step) }.filter { $0.value < 4 }
      ease(&speed, to: min(1, game.speed / max(1, game.topSpeed)), over: 0.2)
      ease(&boost, to: game.boosted, over: 0.12)
      ease(&landing, to: 0, over: 0.12)
      (isInAir, climb, wind) = (!game.isOnPlatform, Float(game.climb), Float(game.wind))
      shares = [.piston: Float(game.share(of: .piston)), .streak: Float(game.share(of: .streak)), .dynamo: Float(game.share(of: .dynamo))]
      airJumpsLeft = game.level(.airjump) == 0 ? nil : game.isOnPlatform ? game.level(.airjump) : min(game.level(.airjump), game.airJumpsLeft)
      (strips, isTowed, isInside) = (game.rumble, game.isTowed, game.inside > 0)
      (isHurt, saved) = (game.parts < game.model.parts, Float(min(1, Double(game.tally.nuts) / 30)))
      isWeather = !game.weather.isEmpty
      let tally = game.tally
      defer { last = (tally, game.row, game.isOnPlatform, game.impact, game.airJumpsLeft, game.share(of: .streak)) }
      guard let last else { return }
      if game.isOnPlatform, !last.isOnPlatform { landing = 1 }
      let boosts = tally.boosts > last.tally.boosts
      if boosts {
        since[.echo] = 0
        if !game.isOnPlatform || !last.isOnPlatform, game.airJumpsLeft < last.airJumpsLeft { since[.rocket] = 0 }
        if game.row > last.row, game.share(of: .piston) == 0 { since[.piston] = 0 }
      }
      if tally.fastBoosts > last.tally.fastBoosts { since[.radar] = 0 }
      if game.airJumpsLeft < last.airJumpsLeft, !game.isOnPlatform {
        since[.airjump] = 0
        since[.rocket] = 0
      }
      if tally.nuts > last.tally.nuts { since[.magnet] = 0 }
      if tally.mended > last.tally.mended { since[.dynamo] = 0 }
      if tally.times > last.tally.times, game.row == last.row { since[.toll] = 0 }
      if game.row > last.row, tally.times > last.tally.times { since[.streak] = 0 }
      if !game.isOnPlatform, tally.times < last.tally.times, tally.falls == last.tally.falls { since[.hopper] = 0 }
      if tally.falls > last.tally.falls { since[.priority] = 0 }
    }

    /// 1 right when it works, and gone after `lasts` seconds.
    func fresh(_ change: Change, _ lasts: Float) -> Float { since[change].map { max(0, 1 - $0 / lasts) } ?? 0 }
  }

  let model: Shell
  let levels: [Change: Int]
  /// How it moves on its springs, and how what is screwed on moves.
  let stance: Stance
  let doing: Doing
  let mounts: Mounts
  private(set) var pieces: [Piece] = []
  /// How far the body is up on its springs.
  let up: Float
  /// What is being drawn now, and how far it still is from its place.
  private var change: Change?
  private var upgrade: Upgrade?
  private var away = SIMD3<Float>.zero
  var isSprung = true
  /// What the pieces are placed on.
  private var on = Transform(at: .zero)

  static let rust = SIMD3<Float>(hex: 0x9E3F33)
  /// What is painted dark on the car.
  static let mark = SIMD3<Float>(hex: Brand.deepWater)
  static let ore = SIMD3<Float>(hex: 0x8A7A96)
  static let glass = SIMD3<Float>(hex: 0x3A4660)
  static let sackcloth = SIMD3<Float>(hex: 0xCDA878)
  static let amber = SIMD3<Float>(hex: 0xE07A1E)
  static let laser = SIMD3<Float>(1, 0.16, 0.12)
  /// What burns in a jet, which is hotter than what comes out of a pipe.
  static let jet = SIMD3<Float>(0.56, 0.86, 1)
  static let fire = SIMD3<Float>(1, 0.36, 0.05)

  init(_ model: Model, levels: [Change: Int] = [:], stance: Stance = Stance(), doing: Doing = Doing()) {
    (self.model, self.levels, self.stance, self.doing) = (Shell(model), levels, stance, doing)
    mounts = Mounts(shell: self.model)
    let springs = levels[.springs] ?? 0
    up = 0.16 * Float(springs) * (1 - (stance.parts[.springs]?.left ?? 0)) + stance.heave
      - 0.04 * Float(levels[.tripod] ?? 0) * (1 - (stance.parts[.tripod]?.left ?? 0))
    body()
    wheels()
    for change in Change.allCases {
      guard let level = levels[change] else { continue }
      let from = Self.side(change)
      (self.change, away) = (change, from * (stance.parts[change]?.away ?? 0))
      add(change, level)
      nuts()
    }
    drop()
  }

  /// One of the six cars, with the upgrades that belong to them. It stands still, since nothing in the rules has them yet.
  init(shell: Shell, upgrades: [Upgrade: Int] = [:]) {
    (model, levels, stance, doing) = (shell, [:], Stance(), Doing())
    mounts = Mounts(shell: shell)
    up = 0
    body()
    wheels()
    for upgrade in Upgrade.allCases {
      guard let level = upgrades[upgrade] else { continue }
      self.upgrade = upgrade
      add(upgrade, level)
    }
  }

  /// The two that hold a part. They are of iron, since brass is what is paid with.
  private mutating func nuts() {
    guard let change, let root = mounts.root(of: change), root.apart > 0 else { return }
    let screws = stance.parts[change]?.screws ?? 0
    let out = Transform(at: root.at, pitch: root.isOnWall ? -.pi / 2 : 0)
    for side in [Float(-1), 1] {
      let at = out * Transform(at: [side * root.apart, 0.02 + 0.14 * screws / (4 * .pi), 0], turn: -screws, scale: [0.085, 0.05, 0.085])
      put(.hex, at, Palette.metal, own: true, trim: true)
    }
  }

  /// From where a part comes in the workshop: the side it belongs to.
  private static func side(_ change: Change) -> SIMD3<Float> {
    switch change {
    case .wings, .sail, .camper, .homing, .junction, .magnet, .garage, .scrap, .hoarder, .monsoon, .priority: [0, 1, 0]
    case .lamps, .rumble: [0, 0.25, 1]
    case .piston, .radar, .toll, .steering, .echo: [1, 0.1, 0]
    case .airjump, .hopper, .brink, .splash, .tripod: [-1, 0.1, 0]
    case .turbo, .spoiler, .streak, .dynamo, .towing, .rocket: [0, 0.25, -1]
    case .springs: .zero
    }
  }

  // MARK: Pieces

  mutating func put(_ form: Form, _ at: Transform, _ colour: SIMD3<Float>, own: Bool = false, trim: Bool = false, glow: Float = 0) {
    var moved = on * at
    if let change, change != .wings, let give = stance.parts[change]?.give, give != 0, let root = mounts.root(of: change) {
      moved = Transform(at: root.at, pitch: -give * (change == .airjump ? 0.3 : 1)) * Transform(at: -root.at) * moved
    }
    if isSprung {
      moved = Transform(at: [0, up + 0.4, 0], pitch: stance.nose, roll: stance.lean) * Transform(at: [0, -0.4, 0]) * moved
    } else {
      moved.w.y -= stance.hang
    }
    moved.w += SIMD4(away, 0)
    // What works shines, but for what is dark on it.
    let shine = own && glow == 0 ? 0 : change.flatMap { stance.parts[$0]?.shine } ?? 0
    pieces.append(Piece(form: form, change: change, upgrade: upgrade, isTrim: trim, hasOwnColour: own, at: moved, colour: colour, glow: max(glow, 0.7 * shine)))
  }

  mutating func put(
    _ form: Form, _ at: SIMD3<Float>, _ size: SIMD3<Float>, _ colour: SIMD3<Float>, turn: Float = 0, pitch: Float = 0, roll: Float = 0,
    own: Bool = false, trim: Bool = false, glow: Float = 0
  ) {
    put(form, Transform(at: at, turn: turn, pitch: pitch, roll: roll, scale: size), colour, own: own, trim: trim, glow: glow)
  }

  /// What has let go falls until the lowest of it is on the stone, and slides out to its side.
  private mutating func drop() {
    for (change, part) in stance.parts where part.fallen > 0 || part.out > 0 {
      let own = pieces.indices.filter { pieces[$0].change == change }
      guard !own.isEmpty else { continue }
      func low(_ at: Transform) -> Float { at.w.y - (abs(at.x.y) + abs(at.y.y) + abs(at.z.y)) / 2 }
      let lowest = own.map { low(pieces[$0].at) }.min()!
      let middle = own.reduce(SIMD3<Float>.zero) { $0 + pieces[$1].at.w.xyz } / Float(own.count)
      for index in own {
        let at = pieces[index].at
        // What is on both sides goes to both.
        let x = change == .wings || change == .splash ? at.w.x : middle.x
        let side: Float = x < -0.3 ? -1 : x > 0.3 ? 1 : 0
        let around = SIMD3(side == 0 ? 0 : x, lowest, middle.z)
        let out: SIMD3<Float> = side == 0 ? [0, 0, -part.out] : [side * part.out, 0, 0]
        pieces[index].at = Transform(at: around + out - [0, part.fallen * lowest, 0], roll: -side * part.tipped) * Transform(at: -around) * at
      }
    }
  }

  /// A lamp at the back, from dark to lit.
  private static func lit(_ share: Float) -> SIMD3<Float> {
    let more = (share - Motion.lamp) / (1 - Motion.lamp)
    return more < 0 ? Palette.lamp * max(0.35, 1 + more) : Palette.lamp + SIMD3(0.5, 0.08, 0.03) * more
  }

  /// How full of air the bags are, from 0 to 1. This is the one place that says when.
  var full: Float { stance.airbag }

  /// Pieces that move together.
  mutating func group(_ at: Transform, _ body: (inout Car) -> Void) {
    let before = on
    on = on * at
    body(&self)
    on = before
  }

  /// A straight one between two places.
  mutating func bar(
    _ from: SIMD3<Float>, _ to: SIMD3<Float>, _ thick: Float, _ colour: SIMD3<Float>, form: Form = .box, own: Bool = false, trim: Bool = false, glow: Float = 0
  ) {
    let along = to - from
    let up = along.normalized
    let across = (abs(up.y) > 0.9 ? SIMD3<Float>(1, 0, 0) : SIMD3(0, 1, 0)).cross(up).normalized
    let deep = across.cross(up)
    put(form, Transform(SIMD4(across * thick, 0), SIMD4(along, 0), SIMD4(deep * thick, 0), SIMD4((from + to) / 2, 1)), colour, own: own, trim: trim, glow: glow)
  }

  /// One of those that belong to one kind of car.
  private mutating func hull(_ form: Form, _ colour: SIMD3<Float>, glow: Float = 0) {
    put(form, form.own.at, form.own.size, colour, own: true, glow: glow)
  }

  // MARK: The car

  private static let (green, moss, stone, metal, tyre) = (Palette.lichen, Palette.moss, Palette.stone, Palette.metal, Palette.tyre)

  private mutating func body() {
    let (green, moss, stone, metal, dark) = (Self.green, Self.moss, Self.stone, Self.metal, Self.tyre)
    let m = mounts
    switch model {
    case .rally:
      hull(.rallyTub, green); hull(.rallySkirt, moss); hull(.rallyCab, green); hull(.rallyGlass, Self.glass)
      put(.box, [0, 0.45, 0], [0.9, 0.12, 2.8], dark)
      floor(from: -1.36, to: 0.4, wide: 1.26)
      patches(0.72, 0.84, 0.86)
    case .monster:
      hull(.monsterTub, green); hull(.monsterSkirt, moss); hull(.monsterCab, green); hull(.monsterGlass, Self.glass)
      put(.box, [0, 0.86, 0], [0.5, 0.14, 2.5], dark)
      floor(from: -1.3, to: -0.24, wide: 1.2)
      for side in [Float(-1), 1] {
        // A pipe behind the cab, and what holds the axles.
        put(.drum, [side * 0.6, 1.8, -0.28], [0.12, 0.86, 0.12], metal)
        for end in [Float(-1), 1] { bar([side * 0.3, 1, end * 0.5], [side * 0.62, 0.75, end * 1.15], 0.11, metal) }
      }
      patches(0.7, 1.26, 0.2)
    case .soapbox:
      hull(.soapboxTub, green); hull(.soapboxSkirt, moss)
      // Open, with a seat, a wheel to steer with and a rope.
      put(.box, [0, 0.965, 0.18], [0.72, 0.06, 0.6], dark)
      put(.cut, [0, 1.12, -0.2], [0.66, 0.44, 0.12], Self.rust, pitch: -0.15)
      bar([0, 0.94, 0.62], [0, 1.16, 0.4], 0.05, metal)
      put(.ring, [0, 1.18, 0.38], [0.36, 0.36, 0.07], dark, pitch: 0.75)
      for z in [Float(-1), 1] { put(.box, [0, 0.42, z * 1.05], [1.4, 0.09, 0.14], metal) }
      put(.box, [0, 0.94, -0.95], [0.98, 0.07, 1.06], moss)
      for side in [Float(-1), 1] { bar([side * 0.2, 0.6, 1.5], [side * 0.62, 0.44, 1.1], 0.04, stone) }
    case .trike:
      hull(.trikeTub, green); hull(.trikeSkirt, moss); hull(.trikeCab, green); hull(.trikeGlass, Self.glass)
      put(.box, [0, 0.45, -0.4], [0.9, 0.12, 1.9], dark)
      floor(from: -1.36, to: -0.08, wide: 1.26)
      for side in [Float(-1), 1] { bar([side * 0.23, 0.42, 1.18], [side * 0.18, 0.86, 1.02], 0.07, metal) }
    case .buggy:
      hull(.buggyTub, green); hull(.buggySkirt, moss)
      // A cage of pipes with two seats in it, and the engine open to the wind.
      for side in [Float(-1), 1] {
        bar([side * 0.5, 0.86, 0.72], [side * 0.46, 1.5, 0.3], 0.08, metal)
        bar([side * 0.5, 0.9, -0.55], [side * 0.46, 1.5, -0.34], 0.08, metal)
        bar([side * 0.46, 1.5, 0.34], [side * 0.46, 1.5, -0.38], 0.08, metal)
        put(.cut, [side * 0.24, 1.08, -0.14], [0.36, 0.46, 0.12], Self.rust, pitch: -0.18)
        for end in [Float(-1), 1] { bar([side * 0.4, 0.62, end * 0.9], [side * 0.9, 0.46, end * 1.06], 0.07, metal) }
      }
      for z in [Float(0.32), -0.36] { put(.box, [0, 1.5, z], [1, 0.08, 0.08], metal) }
      put(.box, [0, 0.93, 0.2], [0.82, 0.05, 0.62], dark)
      put(.box, [0, 0.99, -0.95], [0.96, 0.07, 0.92], moss)
    case .bus:
      hull(.busTub, green); hull(.busSkirt, moss); hull(.busCab, green); hull(.busGlass, Self.glass)
      put(.box, [0, 0.44, 0], [0.9, 0.12, 3.1], dark)
      // A pale line around it, and a rail on the roof.
      put(.box, [0, 1.09, 0], [1.54, 0.07, 3.42], stone)
      for side in [Float(-1), 1] { put(.box, [side * 0.66, 1.84, -0.1], [0.05, 0.07, 2.9], metal) }
    case .paper:
      hull(.paperTub, green); hull(.paperSkirt, moss); hull(.paperCab, green); hull(.paperGlass, Self.glass)
      // The folds are pale, as the edge of a sheet is, but not those that meet in front, which would be a brow. The tail stands up.
      for side in [Float(-1), 1] {
        put(.ramp, [side * 0.67, 1.16, -1.2], [0.6, 0.46, 0.05], green, turn: -.pi / 2, own: true)
        bar([side * 0.69, 0.98, -1.5], [side * 0.67, 0.965, 0.4], 0.035, stone)
      }
      bar([0, 1.03, -1.5], [0, 0.84, 1.68], 0.03, stone)
    case .commuter:
      hull(.commuterTub, green); hull(.commuterSkirt, moss); hull(.commuterCab, green); hull(.commuterGlass, Self.glass)
      put(.box, [0, 0.4, 0], [0.9, 0.1, 2.8], dark)
      for side in [Float(-1), 1] {
        // A flash on the door, since it has no engine that is heard.
        put(.flash, [side * 0.725, 0.8, 0.06], [0.22, 0.32, 0.03], Self.mark, turn: -.pi / 2)
        // The edge of the doors, and a mirror.
        put(.box, [side * 0.72, 0.8, 0.42], [0.02, 0.34, 0.025], moss)
        put(.cut, [side * 0.76, 1.06, 0.78], [0.16, 0.1, 0.1], green)
      }
      // Where it is charged.
      put(.cut, [0.725, 0.84, -1.2], [0.03, 0.14, 0.16], stone)
    case .cart:
      hull(.cartTub, green); hull(.cartSkirt, moss)
      for side in [Float(-1), 1] {
        // Bands that hold the sheets together, along the side that leans.
        for (low, high) in [(Float(-0.62), Float(-0.84)), (0, 0), (0.62, 0.84)] { bar([side * 0.55, 0.58, low], [side * 0.735, 1.16, high], 0.07, Self.mark) }
      }
      // What it carries, in front, so that there is room behind it.
      for (at, size, turn) in [
        (SIMD3<Float>(-0.3, 1.32, 0.9), SIMD3<Float>(0.62, 0.42, 0.6), Float(0.4)), ([0.3, 1.36, 0.72], [0.62, 0.52, 0.66], -0.3),
        ([-0.18, 1.38, 0.24], [0.74, 0.58, 0.68], 0.9), ([0.36, 1.3, 0.1], [0.5, 0.4, 0.56], 0.2), ([0, 1.28, -0.24], [0.9, 0.3, 0.46], 0.1),
      ] { put(.hex, at, size, Self.ore, turn: turn, pitch: 0.12, roll: turn * 0.4, own: true) }
    }
    if [.soapbox, .buggy, .paper, .cart].contains(model) { brackets() } else { arches() }
    face(at: m.face)
    tail()
  }

  /// The open deck, a little darker than the car.
  private mutating func floor(from: Float, to: Float, wide: Float) {
    put(.box, [0, mounts.deck + 0.004, (from + to) / 2], [wide, 0.014, to - from], Self.moss)
    // Ribs, so that it is a floor also when there is nothing on it.
    for rib in [Float(-1), 0, 1] { put(.box, [rib * wide * 0.25, mounts.deck + 0.012, (from + to) / 2], [0.05, 0.02, (to - from) * 0.94], Self.green) }
  }

  /// A hatch from another car on one side, and a piece of metal over a hole on the other.
  private mutating func patches(_ x: Float, _ y: Float, _ z: Float) {
    put(.cut, [x, y, z - 0.9], [0.03, 0.22, 0.46], Self.moss, pitch: 0.03)
    put(.box, [x + 0.02, y + 0.04, z - 0.74], [0.03, 0.035, 0.1], Self.stone)
    put(.cut, [-x, y, z - 1.0], [0.03, 0.2, 0.34], Self.metal, pitch: -0.12)
  }

  private mutating func arches() {
    for wheel in mounts.wheels where wheel.x != 0 {
      let side: Float = wheel.x < 0 ? -1 : 1
      let (size, wide) = (wheel.size * 1.24, wheel.wide + 0.06)
      if model == .monster {
        // Only over the top, so that the wheels are seen from all sides.
        let (thick, long) = (size * 0.22, size * 0.72)
        put(
          .arc, Transform([0, thick, 0, 0], [0, 0, long, 0], [wide, 0, 0, 0], [wheel.x, wheel.size / 2 + size * 0.41, wheel.z, 1]), Self.green, own: true)
        continue
      }
      put(.arch, [wheel.x + side * 0.02, wheel.size / 2 + size / 4, wheel.z], [size, size / 2, wide], Self.green, turn: .pi / 2)
    }
  }

  /// Where there is no arch over the wheel, a shelf holds what is on it, and only when there is something.
  private mutating func brackets() {
    for (change, place, side) in [
      (Change.airjump, mounts.rear, Float(-1)), (.echo, mounts.front, 1), (.hopper, mounts.front, -1),
      (.piston, mounts.side, 1), (.brink, mounts.side, -1),
    ] where levels[change] != nil && stance.parts[change]?.away ?? 0 == 0 {
      let isBeside = change == .piston || change == .brink
      let y = place.y - (isBeside ? 0.12 : 0.02)
      if !isBeside { put(.box, [side * place.x, y, place.z], [0.34, 0.05, 0.36], Self.metal) }
      for end in [Float(-1), 1] {
        bar([side * place.x, y - 0.02, place.z + end * 0.12], [side * 0.3, min(y - 0.02, mounts.deck - 0.2), place.z + end * 0.12], 0.05, Self.metal)
      }
    }
  }

  /// The car has no face. Its lamps are the two ends of a straight bumper, low down and in line with it, and a narrow nose has
  /// one lamp only. Over them is a hatch to one side, so that nothing stands where a nose or a mouth would.
  private mutating func face(at: SIMD3<Float>) {
    let (x, stone, metal) = (mounts.lamps, Self.stone, Self.metal)
    guard x > 0.3 else {
      // The nose of paper is folded, so that a lamp across it would be two. It has one right under its tip.
      put(.box, model == .paper ? [0, 0.72, 1.68] : at, [model == .paper ? 0.16 : 0.26, 0.12, 0.1], stone, glow: 0.35)
      if model != .soapbox, model != .paper { put(.cut, at + [0, -0.26, 0.06], [0.5, 0.12, 0.12], metal) }
      return
    }
    let half = x + 0.22
    put(.box, at + [0, -0.26, 0.06], [half * 2 - 0.36, 0.14, 0.13], metal)
    for side in [Float(-1), 1] { put(.cut, at + [side * (half - 0.09), -0.26, 0.06], [0.18, 0.14, 0.14], stone, glow: 0.35) }
    put(.box, at + [x * 0.42, 0.02, 0.0], [x * 1.05, 0.22, 0.03], Self.moss)
    put(.box, at + [x * 0.8, 0.02, 0.025], [0.05, 0.12, 0.03], metal)
  }

  /// A plate to one side in two nuts, and a straight bumper with two red lamps.
  private mutating func tail() {
    // The lamps are the ends of the bumper here too.
    let low = mounts.bumper
    put(.cut, [0, low.y, low.z], [mounts.wide, 0.13, 0.13], Self.metal)
    for side in [Float(-1), 1] {
      let light = side < 0 ? stance.lamps.x : stance.lamps.y
      put(.box, [side * (mounts.wide / 2 + 0.06), low.y, low.z - 0.01], [0.16, 0.16, 0.15], Self.lit(light), glow: light)
    }
    put(.cut, [0.27, low.y + 0.02, low.z - 0.08], [0.46, 0.22, 0.05], Self.stone)
    for side in [Float(-1), 1] { put(.hex, [0.27 + side * 0.18, low.y + 0.02, low.z - 0.11], [0.06, 0.03, 0.06], Self.metal, pitch: .pi / 2) }
  }

  private mutating func wheels() {
    isSprung = false
    defer { isSprung = true }
    let extra = levels[.steering] ?? 0
    for wheel in mounts.wheels {
      let side: Float = wheel.x < 0 ? -1 : wheel.x > 0 ? 1 : 0
      (change, away) = (nil, .zero)
      let turn = wheel.z > 0 ? stance.steer : 0
      let place = Transform(at: [wheel.x, wheel.size / 2, wheel.z], turn: turn)
      func along(_ out: Float, _ size: SIMD3<Float>, roll: Float = .pi / 2) -> Transform { place * Transform(at: [out, 0, 0], roll: roll, scale: size) }
      put(.tyre, along(0, [wheel.size, wheel.wide, wheel.size]), Self.tyre, own: true)
      let outs: [Float] = side == 0 ? [-1, 1] : [side]
      for out in outs {
        var face = out * wheel.wide / 2
        // Another tyre outside of it for each level, with a gap between.
        if extra > 0 {
          change = .steering
          let from = away
          away += [out * (stance.parts[.steering]?.away ?? 0), 0, 0]
          let each: Float = side == 0 ? 0.09 : 0.115
          for one in 0..<extra {
            put(.slick, along(face + out * (0.05 + each / 2), [wheel.size * 0.97, each, wheel.size * 0.97]), Self.tyre, own: true, trim: one > 0)
            face += out * (each + 0.05)
          }
          (change, away) = (nil, from)
          face = side == 0 ? out * wheel.wide / 2 + out * 0.13 * Float(extra) : face
        }
        put(.hub, along(face - out * 0.02, [wheel.size * 0.6, 0.07, wheel.size * 0.6], roll: -out * .pi / 2), Self.stone, own: true, trim: true)
        let nut = Transform(at: [face + out * 0.035, 0, 0], turn: .pi / 2, scale: [wheel.size * 0.36, wheel.size * 0.36, 0.08])
        put(.nut, place * nut, Nut.brass, own: true, trim: true)
      }
    }
    (change, away) = (nil, .zero)
  }
}

extension Car {
  /// Snow on the cab, and in the bed behind it.
  func snow(_ deep: Float) -> [Transform] {
    var on: [Transform] = []
    if let roof = mounts.roofs.first, model != .buggy {
      let isTaken = levels.keys.contains { $0.place == .roof && $0 != .wings }
      let long: Float = model == .bus ? 1.3 : 0.62
      if !isTaken { on.append(Transform(at: roof + [0, up + deep / 2, model == .bus ? -0.3 : -0.04], roll: 0.015, scale: [1, deep, long])) }
    }
    let long = mounts.bedLong + 0.06
    on.append(Transform(at: mounts.bed + [0, up + deep * 0.3, 0], scale: [mounts.bedWide * 0.96, deep * 0.6, long]))
    return on
  }
}

/// Where things are screwed on: one place for each upgrade, so that none is ever in the way of another.
struct Mounts {
  struct Wheel { var x: Float, z: Float, size: Float, wide: Float }
  var wheels: [Wheel]
  /// How high the deck is, and the back of it, which has nothing but what is screwed on.
  var deck: Float = 1
  var bed: SIMD3<Float> = [0, 1.01, -0.98]
  var bedWide: Float = 1.26
  var bedLong: Float = 0.66
  /// Behind the cab: three on poles.
  var poles: Float = 0.26
  /// Behind them, where the bed is free.
  var bag: Float = 0
  /// The place on the roof. A bus has another.
  var roofs: [SIMD3<Float>] = [[0, 1.46, 0.97]]
  /// Out from the middle.
  var wing: SIMD3<Float> = [0.58, 1.36, 0.6]
  var hoop: SIMD3<Float> = [0.56, 1.44, 1.24]
  /// The middle of the back, level with the deck, and the lamps on it.
  var tail: SIMD3<Float> = [0, 1, -1.5]
  var tailLamps: Float = 0.62
  var bumper: SIMD3<Float> = [0, 0.56, -1.56]
  var wide: Float = 1.42
  /// On top of each wheel, on the sides between them, and at the corners behind.
  var rear: SIMD3<Float> = [0.88, 0.95, -1.02]
  var side: SIMD3<Float> = [0.9, 0.9, -0.06]
  var front: SIMD3<Float> = [0.92, 0.95, 1.02]
  var corner: SIMD3<Float> = [0.84, 0.6, -1.62]
  var nose: SIMD3<Float> = [0.7, 0.6, 1.5]
  /// The front, and how far out its lamps are.
  var face: SIMD3<Float> = [0, 0.84, 1.51]
  var lamps: Float = 0.45

  init(_ model: Model) { self.init(shell: Shell(model)) }

  init(shell model: Shell) {
    func four(_ x: Float, _ z: Float, _ size: Float, _ wide: Float) -> [Wheel] {
      [Wheel(x: -x, z: -z, size: size, wide: wide), Wheel(x: x, z: -z, size: size, wide: wide), Wheel(x: -x, z: z, size: size, wide: wide), Wheel(x: x, z: z, size: size, wide: wide)]
    }
    wheels = four(0.8, 1.02, 0.84, 0.34)
    switch model {
    case .rally, .commuter, .cart: break
    case .monster:
      wheels = four(1.02, 1.12, 1.44, 0.62)
      (deck, bed, bedWide, bedLong) = (1.46, [0, 1.47, -0.98], 1.2, 0.56)
      (poles, roofs) = (-0.24, [[0, 1.98, 0.26]])
      (wing, hoop) = ([0.56, 1.88, 0.1], [0.52, 1.96, 0.56])
      (tail, tailLamps, bumper, wide) = ([0, 1.46, -1.45], 0.36, [0, 1.02, -1.52], 1.1)
      (rear, side, front) = ([1.02, 1.62, -1.12], [0.92, 1.4, 0], [1.04, 1.62, 1.12])
      (corner, nose, face, lamps) = ([0.58, 1.06, -1.58], [0.66, 1.1, 1.48], [0, 1.28, 1.5], 0.42)
    case .soapbox:
      wheels = [Wheel(x: -0.84, z: -1.05, size: 0.84, wide: 0.16), Wheel(x: 0.84, z: -1.05, size: 0.84, wide: 0.16), Wheel(x: -0.76, z: 1.1, size: 0.62, wide: 0.14), Wheel(x: 0.76, z: 1.1, size: 0.62, wide: 0.14)]
      (deck, bed, bedWide, bedLong) = (0.98, [0, 0.98, -1.06], 0.98, 0.6)
      (poles, roofs) = (0.0, [])
      (wing, hoop) = ([0.54, 1, 0], [0.4, 0.86, 1.0])
      (tail, tailLamps, bumper, wide) = ([0, 0.94, -1.5], 0.42, [0, 0.48, -1.54], 1)
      (rear, side, front) = ([0.84, 0.9, -1.05], [0.74, 0.86, -0.04], [0.78, 0.7, 1.1])
      (corner, nose, face, lamps) = ([0.6, 0.54, -1.58], [0.34, 0.5, 1.5], [0, 0.62, 1.6], 0.2)
    case .trike:
      wheels = [Wheel(x: -0.8, z: -1.02, size: 0.84, wide: 0.34), Wheel(x: 0.8, z: -1.02, size: 0.84, wide: 0.34), Wheel(x: 0, z: 1.26, size: 0.8, wide: 0.24)]
      (bed, bedLong, poles) = ([0, 1.01, -1.04], 0.56, -0.16)
      (roofs, wing, hoop) = ([[0, 1.46, 0.36]], [0.54, 1.36, 0.16], [0.52, 1.44, 0.56])
      (side, front, nose) = ([0.86, 0.9, -0.1], [0.66, 0.94, 0.74], [0.5, 0.66, 1.2])
      (face, lamps) = ([0, 0.9, 1.42], 0.24)
    case .buggy:
      wheels = [Wheel(x: -0.92, z: -1.06, size: 0.94, wide: 0.44), Wheel(x: 0.92, z: -1.06, size: 0.94, wide: 0.44), Wheel(x: -0.9, z: 1.08, size: 0.76, wide: 0.28), Wheel(x: 0.9, z: 1.08, size: 0.76, wide: 0.28)]
      (deck, bed, bedWide, bedLong) = (1.02, [0, 1.02, -1.12], 0.94, 0.54)
      (poles, roofs) = (-0.52, [[0, 1.54, 0]])
      (wing, hoop) = ([0.5, 1.5, -0.1], [0.44, 1.54, 0.3])
      (tail, tailLamps, bumper, wide) = ([0, 0.92, -1.45], 0.38, [0, 0.52, -1.5], 1.1)
      (rear, side, front) = ([0.92, 1.0, -1.06], [0.72, 0.84, 0.04], [0.92, 0.82, 1.08])
      (corner, nose, face, lamps) = ([0.66, 0.56, -1.56], [0.36, 0.56, 1.44], [0, 0.7, 1.5], 0.2)
    case .bus:
      wheels = four(0.82, 1.16, 0.8, 0.32)
      (deck, bed, bedLong) = (1.79, [0, 1.79, -1.24], 0.62)
      (poles, roofs) = (-0.1, [[0, 1.79, 0.98], [0, 1.79, 0.36]])
      (wing, hoop) = ([0.72, 1.62, 0.6], [0.6, 1.78, 1.42])
      (tail, tailLamps, bumper, wide) = ([0, 1.06, -1.72], 0.64, [0, 0.54, -1.78], 1.5)
      (rear, side, front) = ([0.9, 0.95, -1.16], [0.92, 0.9, 0], [0.94, 0.95, 1.16])
      (corner, nose, face, lamps) = ([0.92, 0.6, -1.84], [0.72, 0.6, 1.72], [0, 0.88, 1.73], 0.5)
    case .paper:
      wheels = four(0.74, 1.0, 0.8, 0.08)
      (wheels[2].x, wheels[3].x) = (-0.6, 0.6)
      (deck, bed, bedWide, bedLong) = (1.02, [0, 1.02, -1.04], 1.16, 0.56)
      (poles, roofs) = (-0.3, [[0, 1.48, 0.25]])
      (wing, hoop) = ([0.42, 1.36, 0.1], [0.34, 1.46, 0.48])
      (tail, tailLamps, bumper, wide) = ([0, 0.98, -1.5], 0.54, [0, 0.52, -1.52], 1.1)
      (rear, side, front) = ([0.8, 0.9, -1.0], [0.8, 0.88, -0.1], [0.68, 0.88, 0.9])
      (corner, nose, face, lamps) = ([0.72, 0.56, -1.56], [0.3, 0.6, 1.3], [0, 0.72, 1.45], 0.16)
    }
    // A row of its own over the boot, and the rest as on the car it replaces.
    if model == .commuter {
      (deck, bed, bedLong, poles) = (0.98, [0, 0.98, -1.2], 0.5, -0.94)
      (roofs, wing, hoop) = ([[0, 1.48, -0.08]], [0.56, 1.36, -0.06], [0.54, 1.47, 0.3])
      (tail, bumper, face) = ([0, 0.98, -1.5], [0, 0.54, -1.56], [0, 0.8, 1.51])
    }
    if model == .cart {
      wheels = four(0.66, 0.72, 0.8, 0.24)
      (deck, bed, bedLong, poles) = (1.24, [0, 1.24, -1.08], 0.5, -0.62)
      (roofs, wing, hoop) = ([[0, 1.62, 0.42]], [0.72, 1.18, 0.5], [0.6, 1.24, 1.38])
      (tail, tailLamps, bumper, wide) = ([0, 1.2, -1.46], 0.4, [0, 0.5, -1.46], 1.1)
      (rear, side, front) = ([0.9, 1.1, -0.74], [0.88, 0.9, -0.3], [0.9, 1.1, 0.74])
      (nose, face, lamps) = ([0.5, 0.5, 1.4], [0, 0.76, 1.4], 0.36)
    }
    bag = model == .soapbox ? -0.46 : poles - 0.24
    // Over the lamps at the ends of the bumper, and out from them, so that they are never hidden.
    // On the monster they are between its wheels.
    corner = [model == .monster ? 0.5 : wide / 2 + 0.15, bumper.y + 0.2, bumper.z - 0.06]
  }

  /// Where the chain of `towing` is fastened: to the right under the bumper.
  var hook: SIMD3<Float> { [wide / 2 - 0.1, bumper.y - 0.06, bumper.z - 0.08] }

  /// One of four places in a row across the bed.
  func slot(_ index: Int) -> SIMD3<Float> { [(Float(index) - 1.5) * bedWide / 4, deck, bed.z] }

  /// Where a part is screwed on, which is also what it swings around. Nothing for what is a part of the wheels.
  func root(of change: Change) -> (at: SIMD3<Float>, isOnWall: Bool, apart: Float)? {
    let left: SIMD3<Float> = [-1, 1, 1]
    switch change {
    case .steering, .springs, .splash, .tripod: return nil
    case .rocket: return ([0, bumper.y - 0.16, bumper.z + 0.2], false, 0)
    case .airjump: return (rear * left, false, 0.14)
    case .echo: return (front, false, 0.14)
    case .hopper: return (front * left, false, 0.14)
    case .piston: return (side, false, 0.1)
    case .brink: return (side * left, false, 0.1)
    case .hoarder: return (slot(0), false, 0.13)
    case .magnet: return (slot(1), false, 0.13)
    case .garage: return (slot(2), false, 0.13)
    case .scrap: return (slot(3), false, 0.13)
    case .junction: return ([-bedWide * 0.4, deck, poles], false, 0.11)
    case .homing: return ([0, deck, poles], false, 0.11)
    case .monsoon: return ([bedWide * 0.4, deck, poles], false, 0.11)
    case .sail, .camper: return roofs.first.map { ($0, false, 0.2) }
    case .wings: return (wing * [0, 1, 1], false, wing.x)
    case .lamps: return (hoop * [0, 1, 1], false, hoop.x * 0.9)
    case .spoiler: return (tail + [0, 0.02, 0.16], false, 0.36)
    case .streak: return (tail + [0, -0.13, -0.075], true, 0)
    case .dynamo: return ([0.1 - wide / 2, bumper.y + 0.065, bumper.z], false, 0.055)
    case .priority: return ([0, deck + 0.02, bag - 0.17], false, 0.2)
    case .turbo: return (bumper + [-0.36, 0.065, 0], false, 0.1)
    case .towing: return (bumper + [wide / 2 - 0.1, 0.065, 0], false, 0.05)
    case .rumble: return (bumper + [0, 0.065, 0], false, wide * 0.44)
    case .radar: return (nose, false, 0.05)
    case .toll: return (nose * left, false, 0.05)
    }
  }
}
