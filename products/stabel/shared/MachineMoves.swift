import simd

extension Arm {
  /// The hand around something at this point, where the arm has to find its own way there.
  static func at(_ bar: V3, elbow: V3, grip: V3, palm: V3, onChest: Bool = false, along: V3? = nil)
    -> Arm
  {
    Arm(hand: bar, onChest: onChest, elbow: elbow, grip: grip, palm: palm, along: along)
  }
}

extension Arm {
  /// Holds the slanted part of a curved bar.
  mutating func onCurved() { (wide, slope) = (1.35, 0.296) }
}

/// The places most machines share, and what they are built of. Every frame stands on wide feet, and
/// every cable runs over a pulley and down to its weights.
enum Room {
  static let floor: Float = -8.2, seat: Float = -3.75
  /// What the frames lie on the floor with, and how thick their tubes are.
  static let low = floor + 0.2, tube: Float = 0.36
  private static let wheel: Float = 0.35

  static func beam(
    _ from: V3, _ to: V3, _ thick: Float = tube, pair: Bool = false, far: Bool = false,
    axle: Bool = false
  ) -> Part {
    var part = Part(form: .beam(thick, to: to), at: from, look: .frame, pair: pair)
    (part.far, part.axle) = (far, axle)
    return part
  }
  /// Along the floor under the body.
  static func rail(_ from: Float, _ to: Float) -> Part { beam(V3(0, low, from), V3(0, low, to)) }
  /// Across the floor, so nothing tips over.
  static func foot(_ z: Float, _ half: Float = 1.5) -> Part {
    beam(V3(-half, low, z), V3(half, low, z))
  }

  // MARK: Legs that swing about a knee that stays still

  static let thigh: Float = 4.2254, shin: Float = 4.246
  static func hip(_ lean: Float, _ hips: V3) -> V3 {
    hips + V3(0, 1.31, 0.0675) + about(V3(1, 0, 0), lean).act(V3(1.05, -0.36, -0.0675))
  }
  /// As far from the hip as the thigh is long, forward or back.
  static func knee(_ hip: V3, x: Float = 1.5, y: Float, ahead: Float = 1) -> V3 {
    let (dx, dy) = (x - hip.x, y - hip.y)
    return V3(x, y, hip.z + ahead * (thigh * thigh - dx * dx - dy * dy).squareRoot())
  }
  /// The ankle when the shin is this many degrees from hanging down, in line with the thigh.
  static func ankle(_ hip: V3, _ knee: V3, _ degrees: Float) -> V3 {
    let ahead = unit(V3(knee.x - hip.x, 0, knee.z - hip.z))
    let angle = degrees * .pi / 180
    return knee + (ahead * sin(angle) - V3(0, 1, 0) * cos(angle)) * shin
  }
  /// The arms of a machine that go with the shins, from an axle beside the knees to a roller.
  static func swing(_ roller: V3) -> [Part] {
    let long = simd_length(roller)
    let wide: Float = 2.75
    return [Part(form: .roll(0.48, 5.6), on: .limb("shin"), at: roller)]
      + [wide, -wide].map {
        Part(
          form: .box(V3(0.3, long, 0.4)), on: .limb("shin"),
          at: V3($0, roller.y / 2, roller.z / 2), tilt: atan2(-roller.z, -roller.y) * 180 / .pi,
          look: .frame)
      }
  }
  /// What that axle turns in, held by a tube from the seat.
  static func axle(_ knee: V3, from seat: V3) -> [Part] {
    var hub = Part(form: .wheel(0.42, 0.4), at: V3(2.75, knee.y, knee.z), look: .steel, pair: true)
    hub.axle = true
    return [
      hub, beam(V3(3.05, seat.y, seat.z), V3(3.05, knee.y, knee.z), pair: true, axle: true),
      beam(V3(-3.05, seat.y, seat.z), V3(3.05, seat.y, seat.z)),
    ]
  }

  // MARK: Weights and cables

  /// Two posts with weights between them. Out is the way to the body.
  private static func posts(_ z: Float, top: Float, far: Bool) -> [Part] {
    [
      beam(V3(1.35, low, z), V3(1.35, top, z), pair: true, far: far),
      beam(V3(-1.35, top, z), V3(1.35, top, z), far: far),
      beam(V3(1.35, low, z - 1.4), V3(1.35, low, z + 1.4), pair: true, far: far),
      beam(V3(-1.35, low, z), V3(1.35, low, z), far: far),
    ]
  }
  private static func pulley(_ at: V3, yaw: Float = 0, pair: Bool = false, far: Bool) -> Part {
    var part = Part(form: .wheel(wheel, 0.16), at: at, look: .steel, pair: pair)
    (part.yaw, part.far) = (yaw, far)
    return part
  }
  private static func cord(
    _ on: Part.Spot, _ at: V3, _ to: V3, pair: Bool = false, far: Bool
  ) -> Part {
    var part = Part(form: .stick(0.05, to: .room, to), on: on, at: at, look: .steel, pair: pair)
    part.far = far
    return part
  }
  private static func stack(
    _ at: V3, _ travel: Float, _ pull: (Float, Float)?, rails: Float, pair: Bool = false, far: Bool
  ) -> Part {
    var part = Part(form: .stack(travel), at: at, pair: pair)
    (part.pull, part.rails, part.far) = (pull, rails, far)
    return part
  }
  /// Weights whose cable goes down again to the frame, for a machine with arms.
  static func column(_ z: Float, travel: Float, out: Float) -> [Part] {
    let top = max(low + 14.6, low + 4.8 + abs(travel) + 1.3)
    return posts(z, top: top, far: false) + [
      stack(V3(0, low, z), travel, nil, rails: top - low, far: false),
      pulley(V3(0, top - 0.5, z + out * wheel), far: false),
      cord(.weight, .zero, V3(0, top - 0.5, z), far: false),
      cord(
        .room, V3(0, top - 0.5, z + out * 2 * wheel), V3(0, low, z + out * 2 * wheel), far: false),
      rail(z, z + out * 2),
    ]
  }
  /// Weights with a pulley above the body. The cable is this long when the weights are down.
  static func high(_ z: Float, top: Float, over: Float, slack: Float) -> [Part] {
    let out: Float = over < z ? -1 : 1
    return posts(z, top: top, far: true) + [
      stack(V3(0, low, z), 1, (slack, 0.5), rails: top - low, far: true),
      pulley(V3(0, top - 0.5, z + out * wheel), far: true),
      cord(.weight, .zero, V3(0, top - 0.5, z), far: true),
      pulley(V3(0, top - 0.5, over - out * wheel), far: true),
      beam(V3(0, top, z), V3(0, top, over - out * wheel), far: true), sign(top - 2.6, z, out),
    ]
  }
  /// A plate between the posts, over the weights, with the mark on the side of the body.
  private static func sign(_ y: Float, _ z: Float, _ out: Float) -> Part {
    var part = Part(form: .box(V3(2.9, 2.6, 0.2)), at: V3(0, y, z + out * 0.27), look: .frame)
    (part.yaw, part.far, part.signed) = (out < 0 ? 180 : 0, true, true)
    return part
  }
  /// Where a handle's cable meets that pulley.
  static func above(_ top: Float, _ over: Float) -> V3 { V3(0, top - 0.5, over) }
  /// Weights with a pulley low down that the cable goes under. Steep is for a cable from above.
  static func under(_ z: Float, top: Float, y: Float, out: Float, steep: Bool, slack: Float)
    -> ([Part], V3)
  {
    let middle = V3(0, y, z + out * 3 * wheel)
    let end = middle + (steep ? V3(0, 0, out * wheel) : V3(0, -wheel, 0))
    let parts =
      posts(z, top: top, far: true) + [
        stack(V3(0, low, z), 1, (slack, 0.5), rails: top - low, far: true),
        pulley(V3(0, top - 0.5, z + out * wheel), far: true),
        cord(.weight, .zero, V3(0, top - 0.5, z), far: true),
        cord(
          .room, V3(0, y, z + out * 2 * wheel), V3(0, top - 0.5, z + out * 2 * wheel), far: true),
        pulley(middle, far: true),
        beam(V3(1.35, y, z), V3(1.35, y, middle.z), 0.24, pair: true, far: true),
        beam(V3(-1.35, y, middle.z), V3(1.35, y, middle.z), 0.14, far: true),
      ]
    return (parts, end)
  }
  /// A tower on each side of the body, with a pulley that faces it.
  static func sides(x: Float, z: Float, top: Float, slack: Float) -> [Part] {
    [-0.95, 0.95].flatMap { d in
      [
        beam(V3(x, low, z + d), V3(x, top, z + d), pair: true, far: true),
        beam(V3(x - 1.5, low, z + d), V3(x + 1.5, low, z + d), pair: true, far: true),
      ]
    } + [
      beam(V3(x, top, z - 0.95), V3(x, top, z + 0.95), pair: true, far: true),
      beam(V3(x, low, z - 0.95), V3(x, low, z + 0.95), pair: true, far: true),
      beam(V3(x, top, z), V3(x - wheel, top, z), pair: true, far: true),
      stack(V3(x, low, z), 1, (slack, 0.5), rails: top - low, pair: true, far: true),
      pulley(V3(x - wheel, top - 0.5, z), yaw: 90, pair: true, far: true),
      cord(.weight, .zero, V3(x, top - 0.5, z), pair: true, far: true),
      cord(.hand, .zero, V3(x - 2 * wheel, top - 0.5, z), pair: true, far: false),
    ]
  }

  // MARK: What the body rests on

  /// A bench whose back rest is held up from below at any slope.
  /// How far the seat lies below the back, so the glutes rest on the pad instead of in it.
  static let give: Float = 0.08
  static func bench(_ slope: Float) -> [Part] {
    let turn = about(V3(1, 0, 0), slope)
    let give: Float = slope == 0 ? 0.3 : 0.36
    let hinge = V3(0, seat - 0.35, -0.9 + slope * 0.004)
    let back = turn.act(V3(0, 0, -1))
    let down = turn.act(V3(0, -1, 0))
    let under = hinge + down * 0.5
    let held = under + back * 5.4
    return [
      Part(form: .box(V3(2.8, 0.7, 3)), at: V3(0, seat - 0.35 - give, 0.6)),
      Part(form: .box(V3(2.8, 0.7, 8)), at: hinge + back * 4, tilt: slope),
      beam(V3(0, seat - 0.85 - give, 1.7), V3(0, seat - 0.85 - give, -1.1), 0.44),
      beam(under, under + back * 7.2, 0.44),
      beam(V3(0, seat - 0.85 - give, 1.2), V3(0, low, 1.6), 0.44),
      beam(V3(0, low, -5.2), held, 0.44),
      rail(1.6, -7.4), foot(1.6, 1.3), foot(-7.4, 1.6),
    ]
  }

  static func sitting(_ lean: Float = 0, foot: V3 = V3(2, -7.46, 3.9)) -> Pose {
    var p = Pose()
    p.lean = lean
    p.hips = V3(0, seat - 0.1, 0)
    p.foot = foot
    p.knee = V3(0.15, 1, 0.6)
    return p
  }
  /// A seat on a post, with a back rest when there is something to lean on.
  static func chair(
    back lean: Float? = nil, long: Float = 3.4, rise: Float = 0, post: Float = 0.4
  ) -> [Part] {
    let seat = seat + rise - give
    var parts = [
      Part(form: .box(V3(3, 0.6, long)), at: V3(0, seat - 0.3, long / 2 - 1)),
      beam(V3(0, seat - 0.7, post), V3(0, low, post), 0.5),
      beam(V3(0, seat - 0.75, -0.8), V3(0, seat - 0.75, long - 1.5)),
      rail(-2.6, 1.4), foot(-2.6), foot(1.2, 1.1),
    ]
    if let lean {
      let root = V3(0, Self.seat + 1.21, 0.07)
      let turn = about(V3(1, 0, 0), lean)
      parts.append(
        Part(form: .box(V3(2.6, 6, 0.6)), at: root + turn.act(V3(0, 2.6, -1.25)), tilt: lean))
      parts.append(beam(V3(0, low, -2.4), root + turn.act(V3(0, 2, -1.7))))
      parts.append(beam(V3(0, seat - 0.75, -0.8), V3(0, seat - 0.75, -2.4)))
    }
    return parts
  }
  /// Two arms that swing about upright axles above the shoulders, with a handle hanging from each.
  static func swings(_ axle: V3, reach: Float, hand: Float, post: Float) -> [Part] {
    let drop = axle.y - hand - 0.6
    let spot = Part.Spot.arm(axle, about: .upright, to: .hand, .zero)
    var hub = Part(form: .box(V3(0.7, 0.6, 0.7)), at: axle, look: .steel, pair: true)
    hub.axle = true
    return [
      hub, beam(V3(-axle.x, axle.y, axle.z), axle, axle: true),
      beam(V3(0, axle.y, axle.z), V3(0, axle.y, post)),
      beam(V3(0, axle.y, post), V3(0, low, post)),
      Part(
        form: .box(V3(0.34, 0.34, reach + 0.17)), on: spot, at: V3(0, 0, reach / 2), look: .frame,
        pair: true),
      Part(
        form: .box(V3(0.28, drop, 0.28)), on: spot, at: V3(0, -drop / 2, reach), look: .frame,
        pair: true),
      handles,
    ]
  }
  static func cable(to end: V3, from offset: V3 = .zero) -> Part {
    Part(form: .stick(0.05, to: .room, end), on: .hands, at: offset, look: .steel)
  }
  static let handles = Part(
    form: .roll(Grip.radius, 1.5), on: .hand, at: .zero, look: .frame, pair: true)
  /// From each hand to one point between them.
  static func joined(_ knot: V3, _ thick: Float = 0.12, end: Float) -> Part {
    Part(
      form: .stick(thick, to: .hands, knot), on: .fist, at: V3(end, 0, 0), look: .steel, pair: true)
  }
  /// Two ends of a rope that meet in a knot, and the cable from there.
  static func rope(to pulley: V3, long: Float = 2, out: Float = -0.8) -> [Part] {
    let knot = Part.Spot.knot(end: out, long: long, pulley)
    return [
      Part(form: .stick(0.05, to: .room, pulley), on: knot, at: .zero, look: .steel),
      Part(
        form: .stick(0.13, to: knot, .zero), on: .fist, at: V3(out, 0, 0), look: .frame, pair: true),
      Part(form: .roll(0.22, 0.6), on: knot, at: .zero, look: .steel),
      Part(form: .roll(Grip.radius, 1.6), on: .hand, at: .zero, look: .frame, pair: true),
    ]
  }
}

extension Move {
  static let onMachines: [Move] = [
    ropePushdown, overheadRope, skullcrusher, preacher, cableFly, pecFly, machinePress, reverseFly,
    pulldown, closePulldown, cableRow, crunch, legExtension, seatedCurl, lyingCurl, seatedCalf,
    legPress, calfPress, thrust,
  ]

  // MARK: Arms

  private static let ropePushdown: Move = {
    var m = pushdown
    m.name = "Rope pushdown"
    m.kit = .none
    m.from.arm = Arm(
      upper: V3(0.05, -1, 0.16), fore: V3(-0.42, 0.35, 0.9), elbow: V3(0, 0, -1),
      grip: V3(-0.25, 0.2, 0.95), palm: V3(-1, 0, -0.2))
    m.to.arm = Arm(
      upper: V3(0.05, -1, 0.06), fore: V3(0.02, -1, 0.3), elbow: V3(0, 0, -1),
      grip: V3(0.1, -0.9, 0.45), palm: V3(-1, -0.1, 0))
    m.parts = Room.high(7.6, top: 12.5, over: 5, slack: 5) + Room.rope(to: Room.above(12.5, 5))
    return m
  }()
  private static let overheadRope: Move = {
    var low = Pose()
    var top = Pose()
    low.lean = 6
    top.lean = 6
    low.arm = Arm(
      upper: V3(0.18, 1, 0.28), fore: V3(-0.25, -0.62, -0.8), elbow: V3(0.2, 1, 0.5),
      grip: V3(-0.1, -0.3, -0.95), palm: V3(-1, 0, 0.1))
    top.arm = Arm(
      upper: V3(0.12, 1, 0.24), fore: V3(-0.1, 1, 0.2), elbow: V3(0.2, 0.3, 1),
      grip: V3(-0.02, 1, 0), palm: V3(-1, 0, 0))
    var m = Move(
      name: "Overhead rope extension", from: low, to: top, main: ["triceps"], helps: ["abs"],
      turn: 2.1, lower: 1.2, lift: 2.2)
    m.more = [Side(turn: 1.5, close: Side.arms)]
    let (weights, pulley) = Room.under(-8, top: 1, y: -7.3, out: 1, steep: true, slack: 14)
    m.parts = weights + Room.rope(to: pulley)
    return m
  }()
  private static let skullcrusher: Move = {
    var m = bench
    m.name = "EZ bar skullcrusher"
    m.kit = .curved
    m.main = ["triceps"]
    m.helps = []
    m.from.arm = Arm(
      upper: V3(-0.22, 1, -0.22), fore: V3(-0.05, 1, -0.2), elbow: V3(0.2, 0.2, 1),
      grip: V3(0, 1, -0.1), palm: V3(-0.3, 0, 1))
    m.to.arm = Arm(
      upper: V3(-0.22, 1, -0.3), fore: V3(-0.05, -0.45, -1), elbow: V3(0.2, 1, 0.5),
      grip: V3(0, -0.3, -1), palm: V3(-0.3, 1, -0.3))
    m.from.arm.onCurved()
    m.to.arm.onCurved()
    m.turn = 1.2
    m.more = [Side(turn: 1.55, close: Side.arms), Side(turn: .pi, tilt: 0.7, close: Side.arms)]
    return m
  }()
  private static let preacher: Move = {
    var low = Room.sitting(14)
    var top = Room.sitting(14)
    low.head = 8
    top.head = 8
    low.arm = Arm(
      upper: V3(-0.12, -0.74, 0.67), fore: V3(-0.06, -0.66, 0.75), elbow: V3(0, -1, -0.6),
      grip: V3(0, -0.6, 0.8), palm: V3(-0.3, 0.8, 0.6))
    top.arm = Arm(
      upper: V3(-0.12, -0.74, 0.67), fore: V3(-0.08, 1, 0.34), elbow: V3(0, -1, -0.6),
      grip: V3(0, 1, -0.05), palm: V3(-0.3, -0.05, -1))
    low.arm.onCurved()
    top.arm.onCurved()
    var m = Move(
      name: "Preacher curl", from: low, to: top, kit: .curved, main: ["biceps"], helps: [],
      turn: 0.9, lower: 1.3, lift: 2.2)
    m.more = [Side(turn: 1.5, close: Side.arms)]
    m.parts =
      Room.chair(rise: 0.16) + [
        Part(form: .box(V3(5, 2.6, 0.5)), at: V3(0, -1.02, 2.85), tilt: -42),
        Room.beam(V3(0, Room.low, 3), V3(0, -1.2, 2.5)), Room.rail(1.2, 3.6), Room.foot(3.6, 1.1),
      ]
    return m
  }()

  // MARK: Chest and shoulders

  private static let wide = Arm(
    upper: V3(1, -0.28, -0.12), fore: V3(0.72, -0.12, 0.7), elbow: V3(0.2, -0.4, -1),
    grip: V3(0.72, -0.1, 0.7), palm: V3(-0.7, 0, 0.72))
  private static let met = Arm(
    upper: V3(0.24, -0.34, 0.92), fore: V3(-0.62, -0.05, 0.8), elbow: V3(1, -0.3, 0),
    grip: V3(-0.4, 0, 0.92), palm: V3(-0.92, 0, -0.4))
  private static let cableFly: Move = {
    var open = Pose()
    open.lean = 12
    open.hips.y = -0.5
    open.foot = V3(1.3, -7.46, 1.7)
    open.other {
      $0.foot = V3(1.3, -6.95, -2)
      $0.toe = 24
      $0.ball = -22
    }
    var shut = open
    open.arm = wide
    // Down in front of the lower ribs.
    shut.arm = met
    shut.arm.upper = V3(0.2, -0.75, 0.7)
    shut.arm.fore = V3(-0.5, -0.35, 0.8)
    shut.arm.grip = V3(-0.4, -0.35, 0.85)
    (open.right[0].arm, shut.right[0].arm) = (open.arm, shut.arm)
    var m = Move(
      name: "Cable fly", from: open, to: shut, main: ["chest"], helps: ["deltoids"], turn: 0.5,
      lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 0, tilt: 0.7, close: Side.arms), Side(turn: 1.4)]
    m.parts = [Room.handles] + Room.sides(x: 11.5, z: -1, top: 11, slack: 8.65)
    return m
  }()
  /// The hand on an arm that swings about the shoulder, this many degrees out from straight ahead.
  private static func swung(_ axle: V3, _ reach: Float, _ hand: Float, _ degrees: Float) -> V3 {
    let angle = degrees * .pi / 180
    return V3(axle.x + reach * sin(angle), hand, axle.z + reach * cos(angle))
  }
  private static let pecFly: Move = {
    var open = Room.sitting(-6)
    var shut = open
    let (axle, reach, hand) = (V3(2.03, 6.3, -0.26), Float(5), Float(1.5))
    open.arm = wide
    shut.arm = met
    open.arm.hand = swung(axle, reach, hand, 84)
    shut.arm.hand = swung(axle, reach, hand, -19)
    open.arm.elbow = V3(0.2, -0.7, -1)
    shut.arm.elbow = V3(1, -0.5, 0)
    var m = Move(
      name: "Machine fly", from: open, to: shut, main: ["chest"], helps: ["deltoids"], turn: 0.6,
      lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 0, tilt: 0.8, close: Side.arms), Side(turn: 1.4)]
    m.round = V3(axle.x, hand, axle.z)
    m.parts =
      Room.chair(back: -6, rise: 0.13) + Room.swings(axle, reach: reach, hand: hand, post: -3.4)
      + Room.column(-5.6, travel: 2, out: 1)
    return m
  }()
  private static let machinePress: Move = {
    var top = Room.sitting(-28)
    var low = top
    // The arms hang from an axle behind the head, square to the middle of the way the hands go.
    let (axle, reach) = (V3(4.5, 7.15, -2.75), Float(6.774))
    top.arm = .at(
      V3(2.5, 3.9, 3.2), elbow: V3(1, -0.7, -0.2), grip: V3(0, 0.62, 0.78),
      palm: V3(0, -0.78, 0.62), along: Arm.across)
    low.arm = .at(
      V3(2.5, 1.2, 0.5), elbow: V3(1, -1, -0.5), grip: V3(0, 0.62, 0.78), palm: V3(0, -0.78, 0.62),
      along: Arm.across)
    top.head = 14
    low.head = 14
    var m = Move(
      name: "Incline machine press", from: top, to: low, main: ["chest"],
      helps: ["triceps", "deltoids"], turn: 0.8)
    m.more = [Side(turn: 0, tilt: 0.5, close: Side.arms), Side(turn: 1.5)]
    m.round = V3(2.5, axle.y, axle.z)
    let arm = Part.Spot.arm(axle, about: .across, to: .hand, .zero)
    var hub = Part(form: .wheel(0.45, 0.5), at: axle, look: .steel, pair: true)
    hub.axle = true
    m.parts =
      Room.chair(back: -28, rise: 0.09) + [
        Part(
          form: .stick(Grip.radius, to: arm, V3(0, 0, reach)), on: .hands, at: V3(1.9, 0, 0),
          look: .frame, pair: true),
        Part(
          form: .box(V3(0.34, 0.34, reach + 0.17)), on: arm, at: V3(0, 0, reach / 2), look: .frame,
          pair: true),
        hub, Room.beam(V3(-4.5, axle.y, axle.z), axle, axle: true),
        Room.beam(V3(0, axle.y, axle.z), V3(0, axle.y, -4.6)),
        Room.beam(V3(0, axle.y, -4.6), V3(0, Room.low, -4.6)),
      ] + Room.column(-6.6, travel: -2, out: 1)
    return m
  }()
  private static let reverseFly: Move = {
    var shut = Room.sitting(6)
    var open = shut
    let (axle, reach, hand) = (V3(2.03, 6.3, 0.69), Float(5.1), Float(1.75))
    shut.arm = Arm(
      hand: swung(axle, reach, hand, -9), elbow: V3(1, -0.5, 0), grip: V3(-0.1, 0, 1),
      palm: V3(-1, 0, -0.1))
    open.arm = Arm(
      hand: swung(axle, reach, hand, 92), elbow: V3(0.2, -0.5, -1), grip: V3(1, 0, 0.1),
      palm: V3(-0.1, 0, 1))
    var m = Move(
      name: "Reverse fly", from: shut, to: open, main: ["deltoids"], helps: [], turn: 2.6,
      lower: 1.4, lift: 2.2)
    m.more = [Side(turn: .pi, tilt: 0.7, close: Side.arms), Side(turn: 1.6)]
    m.round = V3(axle.x, hand, axle.z)
    m.parts =
      Room.chair(rise: 0.16) + Room.swings(axle, reach: reach, hand: hand, post: 3.2) + [
        Part(form: .box(V3(2, 4.6, 0.6)), at: V3(0, 0.2, 2.17)),
        Room.beam(V3(0, 0.2, 2.4), V3(0, 0.2, 3.2)), Room.rail(1.2, 5),
      ] + Room.column(6.6, travel: 2, out: -1)
    return m
  }()

  // MARK: Back and core

  private static func pull(
    _ name: String, x: Float, high: Float = 7.9, bottom: V3, palm: V3, elbow: V3
  ) -> Move {
    var top = Room.sitting(-6)
    var low = Room.sitting(-16)
    top.head = -8
    low.head = -4
    top.arm = .at(V3(x, high, 0.7), elbow: elbow, grip: V3(0, 1, 0.05), palm: palm)
    low.arm = .at(bottom, elbow: elbow, grip: V3(0, 1, -0.05), palm: palm)
    var m = Move(
      name: name, from: top, to: low, main: ["upper-back"],
      helps: ["biceps", "trapezius", "deltoids"], turn: 2.5, lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 1.45), Side(turn: .pi, tilt: 0.05, close: Side.arms)]
    m.parts =
      Room.chair(rise: 0.12) + Room.high(6.8, top: 13.5, over: 0.9, slack: 12.3 - high) + [
        Room.cable(to: Room.above(13.5, 0.9), from: V3(0, 0.7, 0)),
        Part(form: .roll(0.45, 4.6), at: V3(0, -1.55, 2.9)),
        Room.beam(V3(0, Room.low, 4), V3(0, -1.55, 2.9)), Room.rail(1.2, 6.8),
      ]
    return m
  }
  private static let pulldown: Move = {
    var m = pull(
      "Lat pulldown", x: 3.9, bottom: V3(3.9, 2.9, 1.5), palm: V3(0, 0, 1),
      elbow: V3(0.5, -1, -0.15))
    m.parts += [
      Part(form: .roll(Grip.radius, 8.8), on: .hands, at: .zero, look: .steel),
      Part(
        form: .stick(Grip.radius, to: .hands, V3(5.3, -0.7, 0)), on: .hands, at: V3(4.3, 0, 0),
        look: .steel),
      Part(
        form: .stick(Grip.radius, to: .hands, V3(-5.3, -0.7, 0)), on: .hands, at: V3(-4.3, 0, 0),
        look: .steel),
      Part(form: .stick(0.11, to: .hands, V3(0, 0.7, 0)), on: .hands, at: .zero, look: .steel),
    ]
    return m
  }()
  private static let closePulldown: Move = {
    var m = pull(
      "Neutral-grip pulldown", x: 0.75, high: 8.8, bottom: V3(0.75, 2.5, 2.1), palm: V3(-1, 0, 0),
      elbow: V3(0.45, -1, 0.1))
    m.parts += [
      Room.handles,
      Part(
        form: .stick(0.12, to: .hands, V3(0, 0, 0.55)), on: .hand, at: V3(0, 0, -0.55),
        look: .steel, pair: true),
      Part(form: .roll(Grip.radius, 1.7), on: .hands, at: V3(0, 0, 0.55), look: .steel),
      Part(
        form: .stick(0.11, to: .hands, V3(0, 0.7, 0)), on: .hands, at: V3(0, 0, 0.55), look: .steel),
    ]
    return m
  }()
  private static let cableRow: Move = {
    var far = Room.sitting(8, foot: V3(1.7, -4.2, 7.3))
    far.toe = -70
    far.knee = V3(0.2, 1, 0)
    var near = far
    near.lean = -4
    far.lean = 14
    far.arm = .at(
      V3(0.65, 0.6, 6.6), elbow: V3(0.5, -1, 0), grip: V3(0, -0.05, 1), palm: V3(-1, 0, 0))
    near.arm = .at(
      V3(0.65, -0.55, 2.05), elbow: V3(0.45, -0.4, -1), grip: V3(0, -0.05, 1), palm: V3(-1, 0, 0))
    var m = Move(
      name: "Seated cable row", from: far, to: near, main: ["upper-back"], helps: ["biceps"],
      turn: 2.2, lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 1.5), Side(turn: 2.8, close: Side.arms)]
    let (weights, pulley) = Room.under(11.4, top: 1.6, y: -0.3, out: -1, steep: false, slack: 2.8)
    m.parts =
      Room.chair(long: 4, rise: 0.18) + weights + [
        Room.handles,
        Room.cable(to: pulley, from: V3(0, 0, 1.1)),
        Part(form: .roll(0.14, 0.5), on: .hands, at: V3(0, 0, 1.1), look: .steel),
        Room.joined(V3(0, 0, 1.1), end: 0.7), Room.joined(V3(0, 0, 1.1), end: -0.7),
        Part(form: .box(V3(5, 2.6, 0.3)), at: V3(0, -3.85, 8.4), tilt: 20, look: .frame),
        Room.beam(V3(0, Room.low, 8.8), V3(0, -4, 8.6)), Room.rail(1.2, 11),
      ]
    return m
  }()
  private static let crunch: Move = {
    var up = Pose()
    up.hips = V3(0, -4.42, -0.35)
    up.foot = V3(1.5, -7.55, -4.2)
    up.knee = V3(0.1, -0.3, 1)
    up.toe = 172
    up.lean = 12
    var down = up
    down.hips.z = -0.8
    up.bend = 4
    up.head = 8
    down.lean = 10
    down.bend = 88
    down.head = 20
    let arm = Arm.at(
      V3(1.12, 7.6, 2.7), elbow: V3(0.5, -1, 0.7), grip: V3(-0.1, 1, 0.1), palm: V3(-1, 0, 0),
      onChest: true)
    up.arm = arm
    down.arm = arm
    down.arm.hand = V3(1.12, 9.4, 2.4)
    down.arm.grip = V3(-0.1, -0.15, 1)
    var m = Move(
      name: "Kneeling cable crunch", from: up, to: down, main: ["abs"], helps: [], turn: 0.9,
      lower: 1.6, lift: 2.2)
    m.more = [Side(turn: 1.5)]
    m.parts =
      Room.high(11.8, top: 9.5, over: 8, slack: 5.97)
      + Room.rope(to: Room.above(9.5, 8), out: 0.8) + [
        Part(form: .box(V3(5, 0.25, 6.4)), at: V3(0, -8.1, -2))
      ]
    return m
  }()

  // MARK: Legs

  private static let seatedHip = Room.hip(-14, V3(0, Room.seat - 0.1, 0))
  private static let seatedKnee = Room.knee(seatedHip, y: -2.85)
  private static func seatedLeg(_ from: Float, _ to: Float) -> (Pose, Pose) {
    var a = Room.sitting(-14)
    a.head = 8
    a.arm = .at(
      V3(3.45, -2.7, 0.8), elbow: V3(0.5, 0, -1), grip: V3(0, -0.8, 0.6), palm: V3(-1, 0, 0),
      along: V3(0, 0, 1))
    a.knee = V3(0, 1, 0)
    var b = a
    // The foot keeps its angle to the leg.
    a.foot = Room.ankle(seatedHip, seatedKnee, from)
    a.toe = -from
    b.foot = Room.ankle(seatedHip, seatedKnee, to)
    b.toe = -to
    return (a, b)
  }
  /// The seat of a machine for the legs, with something to hold on to and an axle at the knees.
  private static func legSeat(long: Float, post: Float) -> [Part] {
    let seat = V3(0, Room.seat - 0.75, -0.4)
    return Room.chair(back: -14, long: long, rise: 0.08, post: post)
      + Room.axle(seatedKnee, from: seat) + [
        Part(
          form: .stick(Grip.radius, to: .room, V3(3.45, -2.7, 1.6)), at: V3(3.45, -2.7, -0.4),
          look: .frame, pair: true),
        Room.beam(V3(3.45, -2.7, -0.4), V3(3.05, seat.y, seat.z), 0.26, pair: true),
      ] + Room.column(-6, travel: 2, out: 1)
  }
  private static let legExtension: Move = {
    let (low, top) = seatedLeg(-10, 86)
    var m = Move(
      name: "Leg extension", from: low, to: top, main: ["quadriceps"], helps: [], turn: 0.9,
      lower: 1.4, lift: 2.4)
    m.more = [
      Side(turn: 1.5), Side(turn: 0.2, tilt: 0.35, close: ["thighL", "thighR", "shinL", "shinR"]),
    ]
    m.round = seatedKnee
    m.parts = legSeat(long: 4.2, post: 0.4) + Room.swing(V3(0, -3.6, 0.7))
    return m
  }()
  private static let seatedCurl: Move = {
    var (top, low) = seatedLeg(84, -32)
    top.toe -= 12
    low.toe -= 12
    var m = Move(
      name: "Seated leg curl", from: top, to: low, main: ["hamstring"], helps: ["calves"],
      turn: 1.1, lower: 1.4, lift: 2.4)
    m.more = [
      Side(turn: 1.5, tilt: 0.02),
      Side(turn: 1.6, tilt: -0.05, close: ["thighL", "shinL", "footL"]),
    ]
    m.round = seatedKnee
    m.parts =
      legSeat(long: 3.6, post: -0.4) + Room.swing(V3(0, -3.7, -1)) + [
        Part(form: .roll(0.45, 6.1), at: V3(0, -1.5, 3)),
        Room.beam(V3(3.05, -3.2, 3.2), V3(3.05, -1.5, 3), 0.26, pair: true),
      ]
    return m
  }()
  private static let lyingCurl: Move = {
    let hips = V3(0, -3.95, -0.57)
    let hip = Room.hip(90, hips)
    let knee = Room.knee(hip, x: 1.45, y: -2.7, ahead: -1)
    var flat = Pose()
    flat.lean = 90
    flat.hips = hips
    flat.head = -14
    flat.knee = V3(0, -1, 0)
    flat.arm = .at(
      V3(1.7, -5.3, 5.5), elbow: V3(1, 0.1, -0.2), grip: V3(0, -0.7, 0.7), palm: V3(0, -0.7, -0.7),
      along: Arm.across)
    var bent = flat
    flat.foot = Room.ankle(hip, knee, 90)
    flat.toe = 90
    bent.foot = Room.ankle(hip, knee, 194)
    bent.toe = 194
    var m = Move(
      name: "Lying leg curl", from: flat, to: bent, main: ["hamstring"],
      helps: ["calves", "gluteal"], turn: 2.0, lower: 1.4, lift: 2.4)
    m.more = [Side(turn: 1.55), Side(turn: 2.7, tilt: 0.45)]
    m.round = knee
    m.parts =
      [
        Part(form: .box(V3(3, 0.6, 9.4)), at: V3(0, -4.37, 0.5)),
        Room.beam(V3(0, -4.85, -4), V3(0, -4.85, 4.6), 0.44),
        Room.beam(V3(0, -4.85, 3.4), V3(0, Room.low, 3.4), 0.44),
        Room.beam(V3(0, -4.85, -3), V3(0, Room.low, -3), 0.44),
        Room.rail(-3, 9), Room.foot(-3), Room.foot(3.4),
        Room.beam(V3(0, -4.85, 4.4), V3(0, -5.3, 5.5), 0.26),
        Part(
          form: .stick(Grip.radius, to: .room, V3(2.5, -5.3, 5.5)), at: V3(-2.5, -5.3, 5.5),
          look: .frame),
      ] + Room.axle(knee, from: V3(0, -4.85, -3.6)) + Room.swing(V3(0, -3.7, -1))
      + Room.column(11, travel: 2, out: -1)
    return m
  }()
  /// Where the ankle is when the ball of the foot stays put and the foot tips.
  private static func ankle(ball: V3, toe: Float) -> V3 {
    ball - about(V3(1, 0, 0), toe).act(V3(-0.285, -0.382, 1.426))
  }
  private static let seatedCalf: Move = {
    var low = Room.sitting(4)
    let ball = V3(1.6, -6.85, 4.9)
    low.foot = ankle(ball: ball, toe: -16)
    (low.toe, low.ball) = (-16, 16)
    // The lever turns about an axle out in front, square to the way the knees go.
    let (axle, turn) = (V3(3, -0.14, 8.2), Float(13.75))
    let pad = V3(0, -1.61, 3.37)
    let reach = simd_length(V3(0, pad.y - axle.y, pad.z - axle.z))
    let held = V3(1.6, -0.22, 3.45) - V3(1.6, axle.y, axle.z)
    low.arm = .at(
      V3(1.6, axle.y, axle.z) + held, elbow: V3(1, -0.4, -0.4), grip: V3(-0.1, -0.3, 1),
      palm: V3(0, -1, -0.2),
      along: Arm.across)
    var top = low
    top.foot = ankle(ball: ball, toe: 34)
    (top.toe, top.ball) = (34, -34)
    top.arm = .at(
      V3(1.6, axle.y, axle.z) + about(V3(1, 0, 0), turn).act(held), elbow: V3(1, -0.4, -0.4),
      grip: V3(-0.1, -0.3, 1), palm: V3(0, -1, -0.2),
      along: Arm.across)
    var m = Move(
      name: "Seated calf raise", from: low, to: top, main: ["calves"], helps: [], turn: 1.0,
      lower: 1.5, lift: 2.2)
    m.more = [
      Side(turn: 1.5, close: ["shinL", "footL", "toeL"]),
      Side(turn: 2.6, close: ["shinL", "shinR", "footL", "footR"]),
    ]
    m.round = V3(1.6, axle.y, axle.z)
    let over = V3(0, 1.2, -0.7)
    let arm = Part.Spot.arm(axle, about: .across, to: .joint("shin"), over)
    let lever = Part.Spot.arm(V3(0, axle.y, axle.z), about: .across, to: .joint("shin"), over)
    var hub = Part(form: .wheel(0.42, 0.5), at: axle, look: .steel, pair: true)
    hub.axle = true
    m.parts =
      Room.chair(rise: 0.15) + [
        Part(form: .roll(0.5, 5.6), on: lever, at: V3(0, 0, reach)),
        Part(form: .roll(Grip.radius, 5), on: .hands, at: .zero, look: .frame),
        Part(
          form: .stick(0.14, to: arm, V3(0, 0, reach - 0.2)), on: .hands, at: V3(2.4, 0, 0),
          look: .frame, pair: true),
        Part(
          form: .box(V3(0.34, 0.34, reach + 0.17)), on: arm, at: V3(0, 0, reach / 2), look: .frame,
          pair: true),
        hub,
        Room.beam(V3(axle.x, axle.y, axle.z), V3(axle.x, Room.low, axle.z), pair: true, axle: true),
        Room.beam(V3(-axle.x, Room.low, axle.z), V3(axle.x, Room.low, axle.z)),
        Part(form: .box(V3(5, 1, 1.6)), at: V3(0, -7.7, 5.4), look: .frame),
        Room.rail(1.2, 9),
        // Its weight is a plate on the lever.
        Part(form: .roll(0.24, 1.6), on: lever, at: V3(0, 1.1, reach * 0.42), look: .steel),
        Part(form: .wheel(1.7, 0.5), on: lever, at: V3(0, 1.1, reach * 0.42), look: .dark),
        Part(
          form: .box(V3(0.34, 1.1, 0.34)), on: lever, at: V3(0, 0.6, reach * 0.42), look: .frame),
        Part(form: .roll(0.17, 6), on: lever, at: V3(0, 0, reach * 0.42), look: .frame),
      ]
    return m
  }()

  private static let slope = unit(V3(0, 1, 1))
  private static func pressed(_ far: Float) -> Pose {
    var p = Pose()
    p.lean = -52
    p.hips = V3(0, -6.3, -2)
    p.head = 22
    p.knee = V3(0.4, 0.7, -0.7)
    p.toe = -135
    p.foot = V3(1.9, -5.4, -1.8) + slope * far + V3(0, 0.3, -0.3)
    p.arm = .at(
      V3(2.6, -5.1, -1.5), elbow: V3(0.6, 0, -1), grip: V3(0, -0.8, 0.6), palm: V3(-1, 0, 0),
      along: V3(0, 0.5, 0.866))
    return p
  }
  /// Up is how much higher on the plate the rails and the weights sit than when it is pushed flat.
  private static func sled(up: Float = 0) -> [Part] {
    let rise = V3(0, up, -up)
    let plate = slope * 0.55 + V3(0, -0.5, 0.5) + rise
    // It runs on two rails, held by a strut along each side of the plate.
    var rail = Part(
      form: .stick(0.18, to: .room, V3(3, 3.4, 8.4)), at: V3(3, -8, -3), look: .steel, pair: true)
    rail.axle = true
    return [
      Part(form: .box(V3(5.5, 0.35, 4.4)), on: .joint("toe"), at: plate, tilt: 45, look: .frame)
    ]
      + [Float(2.9), -2.9].flatMap { x in
        [
          Part(
            form: .box(V3(0.35, 0.4, 5)), on: .joint("toe"), at: plate + V3(x, 0, 0), tilt: 45,
            look: .frame),
          Part(
            form: .box(V3(0.6, 0.7, 1.6)), on: .joint("toe"), at: plate + V3(x, -1.5, 1.5),
            tilt: -45, look: .steel),
          // What the weights hang on.
          Part(
            form: .box(V3(0.35, 0.5, 1.6)), on: .joint("toe"),
            at: plate + V3(x * 2.74 / 2.9, 1.31, 0.61) - slope * 0.5, tilt: -45, look: .frame),
        ]
      } + [
        rail,
        Part(form: .box(V3(2.8, 6.4, 0.6)), at: V3(0, -4.01, -5.19), tilt: -52),
        Part(form: .box(V3(3, 0.6, 1.8)), at: V3(0, -6.36, -1.82), tilt: -14),
        Room.beam(V3(3, Room.low, -6.6), V3(3, Room.low, 8.4), pair: true),
        Room.beam(V3(3, Room.low, 8.4), V3(3, 3.4, 8.4), pair: true),
        Room.beam(V3(-3, Room.low, 8.4), V3(3, Room.low, 8.4)),
        Room.beam(V3(-3, Room.low, -6.6), V3(3, Room.low, -6.6)),
        Room.beam(V3(-3, Room.low, -1.6), V3(3, Room.low, -1.6)),
        Room.beam(V3(0, Room.low, -1.6), V3(0, -6.7, -1.6), 0.5),
        Room.beam(V3(0, Room.low, -6.6), V3(0, -4.1, -5.9)),
        Part(
          form: .stick(Grip.radius, to: .room, V3(2.6, -4.7, -0.81)), at: V3(2.6, -5.5, -2.19),
          look: .frame, pair: true),
        Room.beam(V3(2.6, -5.5, -2.19), V3(3, -7.2, -2.2), 0.26, pair: true),
      ]
  }
  private static let legPress: Move = {
    var m = Move(
      name: "Leg press", from: pressed(8.2), to: pressed(4.6), kit: .sled,
      main: ["quadriceps", "gluteal"], helps: [], turn: 2.2)
    m.more = [
      Side(turn: 1.5)
    ]
    m.parts = sled()
    return m
  }()
  private static let calfPress: Move = {
    var low = pressed(8.0)
    let ball = V3(1.6, -5.4, -1.8) + slope * 8.5 + V3(0, 0.3, -0.3)
    low.toe = -150
    low.ball = 15
    low.foot = ankle(ball: ball - slope * 0.6, toe: -150)
    var top = low
    top.toe = -103
    top.ball = -32
    top.foot = ankle(ball: ball + slope * 0.7, toe: -103)
    var m = Move(
      name: "Leg press calf raise", from: low, to: top, kit: .sled, main: ["calves"], helps: [],
      turn: 2.2, lower: 1.5, lift: 2.2)
    m.more = [Side(turn: 1.5, close: ["shinL", "footL", "toeL"])]
    m.parts = sled(up: 1)
    m.parts[0].at += V3(0, 0.4, -0.4) + slope * 0.1
    m.pegs += V3(0, 1, -1)
    return m
  }()
  private static let thrust: Move = {
    let edge = V3(0, -4.3, -4.2)
    let pose = { (lean: Float, head: Float, bar: V3) -> Pose in
      let turn = about(V3(1, 0, 0), lean)
      var p = Pose()
      p.lean = lean
      p.head = head
      p.hips = edge - turn.act(V3(0, 3.09, -0.99)) - V3(0, 1.31, 0.0675)
      p.foot = V3(2, -7.46, 3.2)
      p.knee = V3(0.3, 1, 0.5)
      p.arm = .at(
        bar, elbow: V3(1, -0.2, -0.6), grip: V3(0, -1, 0), palm: V3(0, 0, -1),
        onChest: true, along: Arm.across)
      p.arm.grip = turn.act(V3(0, -1, 0.1))
      p.arm.palm = turn.act(V3(0, -0.1, -1))
      return p
    }
    var m = Move(
      name: "Hip thrust", from: pose(-46, 20, V3(3.7, 2.31, 1.53)),
      to: pose(-90, 58, V3(3.7, 1, 1.34)), kit: .barbell,
      main: ["gluteal"], helps: ["hamstring", "abs"], turn: 0.9, lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 1.5), Side(turn: 2.4)]
    m.leans = edge
    m.carries = true
    m.parts = [
      Part(form: .box(V3(8, 0.7, 2.6)), at: V3(0, -4.65, -5.2)),
      Room.beam(V3(-3.6, -5.1, -5.2), V3(3.6, -5.1, -5.2)),
      Room.beam(V3(3.2, -5.1, -5.2), V3(3.2, Room.low, -5.2), 0.44, pair: true),
      Room.beam(V3(3.2, Room.low, -6.6), V3(3.2, Room.low, -3.8), pair: true),
    ]
    return m
  }()
}
