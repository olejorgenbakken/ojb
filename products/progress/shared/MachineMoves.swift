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

/// The places most machines share.
private enum Room {
  static let floor: Float = -8.2, seat: Float = -3.75
  /// Where the knee is for someone who sits.
  static let knee = V3(1.5, -2.85, 4)

  static func sitting(_ lean: Float = 0, foot: V3 = V3(2, -7.46, 3.9)) -> Pose {
    var p = Pose()
    p.lean = lean
    p.hips = V3(0, seat - 0.1, 0)
    p.foot = foot
    p.knee = V3(0.15, 1, 0.6)
    return p
  }
  /// A seat on a post, with a back rest when there is something to lean on.
  static func chair(back lean: Float? = nil, long: Float = 3.4, rise: Float = 0) -> [Part] {
    let seat = seat + rise
    var parts = [
      Part(form: .box(V3(3, 0.6, long)), at: V3(0, seat - 0.3, long / 2 - 1)),
      Part(
        form: .box(V3(0.6, seat - 0.6 - floor, 0.6)), at: V3(0, (seat - 0.6 + floor) / 2, 0.4),
        look: .frame),
    ]
    if let lean {
      let root = V3(0, Self.seat + 1.21, 0.07)
      let turn = about(V3(1, 0, 0), lean)
      parts.append(
        Part(form: .box(V3(2.6, 6, 0.6)), at: root + turn.act(V3(0, 2.6, -1.25)), tilt: lean))
      parts.append(
        Part(
          form: .stick(0.22, to: .room, V3(0, floor, -2.4)), at: root + turn.act(V3(0, 2, -1.6)),
          look: .frame))
    }
    return parts
  }
  /// Holds the arms of a machine that swings above the head.
  static func gantry(_ z: Float, post: Float) -> [Part] {
    let top: Float = 5.6
    return [
      Part(form: .box(V3(4, 0.5, 0.5)), at: V3(0, top, z), look: .frame),
      Part(form: .stick(0.22, to: .room, V3(0, top, post)), at: V3(0, top, z), look: .frame),
      Part(form: .stick(0.22, to: .room, V3(0, floor, post)), at: V3(0, top, post), look: .frame),
    ]
  }
  static func cable(to end: V3, from offset: V3 = .zero, pair: Bool = false) -> Part {
    Part(
      form: .stick(0.05, to: .room, end), on: pair ? .hand : .hands, at: offset, look: .steel,
      pair: pair)
  }
  static let handles = Part(
    form: .roll(Grip.radius, 1.5), on: .hand, at: .zero, look: .frame, pair: true)
  /// From each hand to one point between them.
  static func joined(_ knot: V3, _ thick: Float = 0.12, end: Float) -> Part {
    Part(
      form: .stick(thick, to: .hands, knot), on: .fist, at: V3(end, 0, 0), look: .steel, pair: true)
  }
  /// Two ends of a rope that meet in a knot, and the cable from there.
  static func rope(knot: V3, to end: V3, out: Float = -0.8) -> [Part] {
    [
      cable(to: end, from: knot), joined(knot, 0.14, end: out),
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
      upper: V3(0.05, -1, 0.06), fore: V3(0.02, -1, 0.14), elbow: V3(0, 0, -1),
      grip: V3(0.1, -0.9, 0.45), palm: V3(-1, -0.1, 0))
    m.parts = Room.rope(knot: V3(0, 1.5, 0.5), to: V3(0, 18, 4))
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
    m.parts = Room.rope(knot: V3(0, -1.2, -0.9), to: V3(0, -7.8, -7))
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
      Room.chair(rise: 0.2) + [
        Part(form: .box(V3(5, 2.6, 0.5)), at: V3(0, -1.0, 2.83), tilt: -42),
        Part(
          form: .stick(0.22, to: .room, V3(0, Room.floor, 3)), at: V3(0, -0.4, 2.3), look: .frame),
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
    var shut = open
    open.arm = wide
    shut.arm = met
    var m = Move(
      name: "Cable fly", from: open, to: shut, main: ["chest"], helps: ["deltoids"], turn: 0.5,
      lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 0, tilt: 0.7, close: Side.arms), Side(turn: 1.4)]
    m.parts = [Room.handles, Room.cable(to: V3(13, 7, -3), pair: true)]
    return m
  }()
  private static let pecFly: Move = {
    var open = Room.sitting(-6)
    var shut = open
    open.arm = wide
    shut.arm = met
    open.arm.upper = V3(1, -0.12, -0.1)
    shut.arm.upper = V3(0.24, -0.12, 0.96)
    var m = Move(
      name: "Machine fly", from: open, to: shut, main: ["chest"], helps: ["deltoids"], turn: 0.6,
      lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 0, tilt: 0.8, close: Side.arms), Side(turn: 1.4)]
    m.parts =
      Room.chair(back: -6, rise: 0.13) + Room.gantry(-1, post: -2.6) + [
        Room.handles,
        Part(
          form: .stick(0.16, to: .room, V3(1.7, 5.6, -1)), on: .hand, at: V3(0, 0.63, 0),
          look: .frame, pair: true),
        Part(form: .stack(2), at: V3(0, Room.floor, -4)),
      ]
    return m
  }()
  private static let machinePress: Move = {
    var top = Room.sitting(-28)
    var low = top
    top.arm = .at(
      V3(2.0, 3.9, 3.2), elbow: V3(1, -0.7, -0.2), grip: V3(0, 0.62, 0.78), palm: V3(0, -0.78, 0.62)
    )
    low.arm = .at(
      V3(3.1, 1.2, 0.5), elbow: V3(1, -1, -0.5), grip: V3(0, 0.62, 0.78), palm: V3(0, -0.78, 0.62))
    top.head = 14
    low.head = 14
    var m = Move(
      name: "Incline machine press", from: top, to: low, main: ["chest"],
      helps: ["triceps", "deltoids"], turn: 0.8)
    m.more = [Side(turn: 0, tilt: 0.5, close: Side.arms), Side(turn: 1.5)]
    m.parts =
      Room.chair(back: -28, rise: 0.09) + [
        Room.handles,
        Part(
          form: .stick(0.18, to: .room, V3(4.2, -4.6, -3.2)), on: .hand, at: V3(0.7, 0, 0),
          look: .frame, pair: true),
        Part(form: .stack(-2), at: V3(0, Room.floor, -5)),
      ]
    return m
  }()
  private static let reverseFly: Move = {
    var shut = Room.sitting(6)
    var open = shut
    shut.arm = Arm(
      upper: V3(0.05, -0.12, 1), fore: V3(-0.16, -0.02, 1), elbow: V3(1, -0.4, 0),
      grip: V3(-0.1, 0, 1), palm: V3(-1, 0, -0.1))
    open.arm = Arm(
      upper: V3(1, -0.1, -0.2), fore: V3(1, 0, 0.1), elbow: V3(0.2, -0.4, -1),
      grip: V3(1, 0, 0.1), palm: V3(-0.1, 0, 1))
    var m = Move(
      name: "Reverse fly", from: shut, to: open, main: ["deltoids"], helps: [], turn: 2.6,
      lower: 1.4, lift: 2.2)
    m.more = [Side(turn: .pi, tilt: 0.7, close: Side.arms), Side(turn: 1.6)]
    m.parts =
      Room.chair(rise: 0.16) + Room.gantry(0.9, post: 2.6) + [
        Part(form: .box(V3(2, 4.6, 0.6)), at: V3(0, 0.2, 2.17)),
        Room.handles,
        Part(
          form: .stick(0.16, to: .room, V3(1.7, 5.6, 0.9)), on: .hand, at: V3(0, 0.6, 0),
          look: .frame, pair: true),
        Part(form: .stack(2), at: V3(0, Room.floor, 5.6)),
      ]
    return m
  }()

  // MARK: Back and core

  private static func pull(_ name: String, x: Float, bottom: V3, palm: V3, elbow: V3) -> Move {
    var top = Room.sitting(-6)
    var low = Room.sitting(-16)
    top.head = -8
    low.head = -4
    top.arm = .at(V3(x, 7.9, 0.7), elbow: elbow, grip: V3(0, 1, 0.05), palm: palm)
    low.arm = .at(bottom, elbow: elbow, grip: V3(0, 1, -0.05), palm: palm)
    var m = Move(
      name: name, from: top, to: low, main: ["upper-back"],
      helps: ["biceps", "trapezius", "deltoids"], turn: 2.5, lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 1.45), Side(turn: .pi, tilt: 0.05, close: Side.arms)]
    m.parts =
      Room.chair(rise: 0.12) + [
        Room.cable(to: V3(0, 20, 0.9), from: V3(0, 0.7, 0)),
        Part(form: .roll(0.45, 4.6), at: V3(0, -1.55, 2.9)),
        Part(
          form: .stick(0.2, to: .room, V3(0, Room.floor, 5)), at: V3(0, -1.55, 2.9), look: .frame),
        Part(form: .stack(3), at: V3(0, Room.floor, 5.6)),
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
      Part(form: .stick(0.1, to: .hands, V3(0, 0.7, 0)), on: .hands, at: .zero, look: .steel),
    ]
    return m
  }()
  private static let closePulldown: Move = {
    var m = pull(
      "Neutral-grip pulldown", x: 0.75, bottom: V3(0.75, 2.5, 2.1), palm: V3(-1, 0, 0),
      elbow: V3(0.45, -1, 0.1))
    m.parts += [
      Room.handles,
      Part(
        form: .stick(0.12, to: .hands, V3(0, 0, 0.55)), on: .hand, at: V3(0, 0, -0.55),
        look: .steel,
        pair: true),
    ]
    return m
  }()
  private static let cableRow: Move = {
    var far = Room.sitting(8, foot: V3(1.7, -4.2, 7.3))
    far.toe = -70
    far.knee = V3(0.2, 1, 0)
    var near = far
    near.lean = -4
    far.arm = .at(
      V3(0.6, 0.6, 5.3), elbow: V3(0.5, -1, 0), grip: V3(0, -0.1, 1), palm: V3(-1, 0, 0))
    near.arm = .at(
      V3(0.75, -0.55, 2.0), elbow: V3(0.35, -0.4, -1), grip: V3(0, 0, 1), palm: V3(-1, 0, 0))
    var m = Move(
      name: "Seated cable row", from: far, to: near, main: ["upper-back"], helps: ["biceps"],
      turn: 2.2, lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 1.5), Side(turn: 2.8, close: Side.arms)]
    m.parts =
      Room.chair(long: 5, rise: 0.33) + [
        Room.handles,
        Room.cable(to: V3(0, -1.2, 22), from: V3(0, 0, 1.1)),
        Room.joined(V3(0, 0, 1.1), end: 0.7), Room.joined(V3(0, 0, 1.1), end: -0.7),
        Part(form: .box(V3(5, 2.6, 0.3)), at: V3(0, -3.85, 8.4), tilt: 20, look: .frame),
        Part(
          form: .stick(0.25, to: .room, V3(0, Room.floor, 8.8)), at: V3(0, -5, 8.5), look: .frame),
        Part(form: .stick(0.25, to: .room, V3(0, -5, 8.4)), at: V3(0, -4.7, 1), look: .frame),
      ]
    return m
  }()
  private static let crunch: Move = {
    var up = Pose()
    up.hips = V3(0, -4.65, -0.35)
    up.foot = V3(1.5, -7.72, -4.2)
    up.knee = V3(0.1, -0.3, 1)
    up.toe = 172
    up.lean = 12
    var down = up
    down.hips.z = -0.8
    up.bend = 4
    up.head = 8
    down.lean = 26
    down.bend = 72
    down.head = 10
    let arm = Arm.at(
      V3(1.12, 7.9, 1.75), elbow: V3(0.5, -1, 0.7), grip: V3(-0.1, 1, 0.1), palm: V3(-1, 0, 0),
      onChest: true)
    up.arm = arm
    down.arm = arm
    down.arm.grip = V3(-0.1, -0.15, 1)
    var m = Move(
      name: "Kneeling cable crunch", from: up, to: down, main: ["abs"], helps: [], turn: 0.9,
      lower: 1.6, lift: 2.2)
    m.more = [Side(turn: 1.5)]
    m.parts =
      Room.rope(knot: V3(0, 1.3, 2.3), to: V3(0, 20, 4.6), out: 0.8) + [
        Part(form: .box(V3(5, 0.25, 6.4)), at: V3(0, -8.1, -2)),
        Part(form: .stack(2.4), at: V3(0, Room.floor, 8)),
      ]
    return m
  }()

  // MARK: Legs

  private static let holds = Part(
    form: .stick(Grip.radius, to: .room, V3(3.05, -2.7, 1.6)), at: V3(3.05, -2.7, 0),
    look: .frame, pair: true)
  private static func seatedLeg(_ from: V3, _ to: V3) -> (Pose, Pose) {
    var a = Room.sitting(-14)
    a.head = 8
    a.arm = .at(
      V3(3.05, -2.7, 0.8), elbow: V3(0.5, 0, -1), grip: V3(0, -0.8, 0.6), palm: V3(-1, 0, 0),
      along: V3(0, 0, 1))
    a.knee = V3(0.1, 1, 0.25)
    var b = a
    // The foot keeps its angle to the leg.
    a.foot = Room.knee + from
    a.toe = -atan2(from.z, -from.y) * 180 / .pi
    b.foot = Room.knee + to
    b.toe = -atan2(to.z, -to.y) * 180 / .pi
    return (a, b)
  }
  private static let legExtension: Move = {
    let (low, top) = seatedLeg(V3(0.15, -4.35, -0.8), V3(0.15, -0.2, 4.43))
    var m = Move(
      name: "Leg extension", from: low, to: top, main: ["quadriceps"], helps: [], turn: 0.9,
      lower: 1.4, lift: 2.4)
    m.more = [
      Side(turn: 1.5), Side(turn: 0.2, tilt: 0.35, close: ["thighL", "thighR", "shinL", "shinR"]),
    ]
    m.round = Room.knee
    m.parts =
      Room.chair(back: -14, long: 4.2) + [
        holds,
        Part(form: .roll(0.48, 5), on: .limb("shin"), at: V3(0, -3.6, 0.6)),
        Part(
          form: .stick(0.16, to: .room, Room.knee + V3(1.6, 0, 0)), on: .limb("shin"),
          at: V3(1.35, -3.6, 0.6), look: .frame, pair: true),
        Part(form: .stack(2), at: V3(0, Room.floor, -4.2)),
      ]
    return m
  }()
  private static let seatedCurl: Move = {
    var (top, low) = seatedLeg(V3(0.15, -0.5, 4.4), V3(0.15, -3.55, -2.6))
    top.toe -= 12
    low.toe -= 12
    var m = Move(
      name: "Seated leg curl", from: top, to: low, main: ["hamstring"], helps: ["calves"],
      turn: 1.1, lower: 1.4, lift: 2.4)
    m.more = [
      Side(turn: 1.5, tilt: 0.02),
      Side(turn: 1.6, tilt: -0.05, close: ["thighL", "shinL", "footL"]),
    ]
    m.round = Room.knee
    m.parts =
      Room.chair(back: -14, long: 4) + [
        holds,
        Part(form: .roll(0.48, 5), on: .limb("shin"), at: V3(0, -3.7, -1.0)),
        Part(form: .roll(0.45, 4.6), at: V3(0, -1.31, 3)),
        Part(
          form: .stick(0.16, to: .room, Room.knee + V3(1.8, 0, 0)), on: .limb("shin"),
          at: V3(1.68, -3.7, -1.0), look: .frame, pair: true),
        Part(form: .stack(2), at: V3(0, Room.floor, -4.2)),
      ]
    return m
  }()
  private static let lyingCurl: Move = {
    let knee = V3(1.45, -2.7, -4.8)
    var flat = Pose()
    flat.lean = 90
    flat.hips = V3(0, -3.95, -0.57)
    flat.head = -14
    flat.knee = V3(0.05, -1, -0.5)
    flat.arm = .at(
      V3(1.7, -5.3, 5.5), elbow: V3(1, 0.1, -0.2), grip: V3(0, -0.7, 0.7), palm: V3(0, -0.7, -0.7),
      along: Arm.across)
    var bent = flat
    let (from, to) = (V3(0.1, 0.1, -4.4), V3(0.1, 4.15, 1.2))
    flat.foot = knee + from
    flat.toe = 90
    bent.foot = knee + to
    bent.toe = 196
    var m = Move(
      name: "Lying leg curl", from: flat, to: bent, main: ["hamstring"],
      helps: ["calves", "gluteal"], turn: 2.0, lower: 1.4, lift: 2.4)
    m.more = [Side(turn: 1.55), Side(turn: 2.7, tilt: 0.45)]
    m.round = knee
    m.parts = [
      Part(form: .box(V3(3, 0.6, 9.4)), at: V3(0, -4.37, 0.5)),
      Part(form: .box(V3(0.6, 3.6, 0.6)), at: V3(0, -6.35, 3.4), look: .frame),
      Part(form: .box(V3(0.6, 3.6, 0.6)), at: V3(0, -6.35, -3), look: .frame),
      Part(
        form: .stick(Grip.radius, to: .room, V3(2.5, -5.3, 5.5)), at: V3(0, -5.3, 5.5),
        look: .frame, pair: true),
      Part(form: .roll(0.48, 5), on: .limb("shin"), at: V3(0, -3.7, -1.0)),
      Part(form: .stick(0.17, to: .room, V3(0, -5.3, 5.5)), at: V3(0, -4.8, 4.4), look: .frame),
      Part(form: .stack(2), at: V3(0, Room.floor, 7.8)),
      Part(
        form: .stick(0.16, to: .room, knee + V3(1.6, 0, 0)), on: .limb("shin"),
        at: V3(1.35, -3.7, -1.0), look: .frame, pair: true),
    ]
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
    low.arm = .at(
      V3(1.6, -0.4, 3.5), elbow: V3(1, -0.4, -0.4), grip: V3(-0.1, -0.3, 1), palm: V3(0, -1, -0.2),
      along: Arm.across)
    var top = low
    top.foot = ankle(ball: ball, toe: 34)
    (top.toe, top.ball) = (34, -34)
    top.arm = .at(
      V3(1.6, 0.75, 3.4), elbow: V3(1, -0.4, -0.4), grip: V3(-0.1, -0.3, 1), palm: V3(0, -1, -0.2),
      along: Arm.across)
    var m = Move(
      name: "Seated calf raise", from: low, to: top, main: ["calves"], helps: [], turn: 1.0,
      lower: 1.5, lift: 2.2)
    m.more = [
      Side(turn: 1.5, close: ["shinL", "footL", "toeL"]),
      Side(turn: 2.6, close: ["shinL", "shinR", "footL", "footR"]),
    ]
    m.parts =
      Room.chair(rise: 0.24) + [
        Part(form: .roll(0.5, 5), on: .joint("shin"), at: V3(0, 1.07, -0.7)),
        Part(form: .roll(Grip.radius, 5), on: .hands, at: .zero, look: .frame),
        Part(
          form: .stick(0.14, to: .joint("shin"), V3(0.9, 1.08, -0.7)), on: .hands,
          at: V3(2.4, 0, 0), look: .frame, pair: true),
        Part(
          form: .stick(0.18, to: .room, V3(2.9, -6.2, 8)), on: .joint("shin"),
          at: V3(1.2, 1.0, -0.7), look: .frame, pair: true),
        Part(form: .box(V3(5, 1, 1.6)), at: V3(0, -7.7, 5.4), look: .frame),
        Part(form: .stack(1.2), at: V3(0, Room.floor, 8.6)),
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
  private static let sled: [Part] = [
    Part(
      form: .box(V3(5.5, 0.35, 4.4)), on: .joint("toe"), at: slope * 0.55 + V3(0, -0.5, 0.5),
      tilt: 45, look: .frame),
    Part(form: .box(V3(2.8, 6.4, 0.6)), at: V3(0, -4.01, -5.19), tilt: -52),
    Part(form: .box(V3(3, 0.6, 2.6)), at: V3(0, -6.07, -1.4), tilt: -14),
    Part(
      form: .stick(0.18, to: .room, V3(2.75, 3.0, 8)), at: V3(2.75, -8, -3), look: .frame,
      pair: true),
    Part(
      form: .stick(0.22, to: .room, V3(0, Room.floor, -5.6)), at: V3(0, -3.6, -5.6), look: .frame),
    Part(
      form: .stick(Grip.radius, to: .room, V3(2.6, -4.7, -0.81)), at: V3(2.6, -5.5, -2.19),
      look: .frame, pair: true),
  ]
  private static let legPress: Move = {
    var m = Move(
      name: "Leg press", from: pressed(8.2), to: pressed(4.6), kit: .sled,
      main: ["quadriceps", "gluteal"], helps: [], turn: 2.2)
    m.more = [
      Side(turn: 1.5)
    ]
    m.parts = sled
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
    m.pegs = V3(0, 3.4, 0)
    m.parts = sled
    m.parts[0].at += V3(0, 1.4, -1.4) + slope * 0.08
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
      name: "Hip thrust", from: pose(-46, 20, V3(3.7, 1.11, 1.44)),
      to: pose(-90, 42, V3(3.7, 1.27, 1.31)), kit: .barbell,
      main: ["gluteal"], helps: ["hamstring", "abs"], turn: 0.9, lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 1.5), Side(turn: 2.4)]
    m.leans = edge
    m.carries = true
    m.round = V3(3.7, 1.04, 0.84)
    m.parts = [
      Part(form: .box(V3(8, 0.7, 2.6)), at: V3(0, -4.65, -5.2)),
      Part(form: .box(V3(0.6, 3.3, 0.6)), at: V3(3, -6.6, -5.2), look: .frame, pair: true),
    ]
    return m
  }()
}
