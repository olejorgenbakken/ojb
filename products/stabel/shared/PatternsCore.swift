import simd

/// The middle of the body: bending it, turning it and keeping it still.
extension Patterns {
  static let core: [String: Make] = [
    "crunch": crunch, "situp": situp, "bicycle": bicycle, "vup": vup, "tuck": tuck,
    "hipraise": hipRaise, "legraise": legRaise, "hangraise": hangRaise, "lsit": lsit,
    "flutter": flutter, "plank": plank, "sideplank": sidePlank, "climber": climber,
    "deadbug": deadbug, "birddog": birddog, "hollow": hollow, "catcow": catcow, "twist": russian,
    "chop": chop, "pallof": pallof, "rollout": rollout, "superman": superman, "backext": backExt,
    "sidebend": sideBend, "landmine": landmineTurn,
  ]

  // MARK: Arms

  /// The fingers at the back of the head, elbows out.
  static let behindHead = Arm.near(
    V3(1.55, 7.75, -0.5), elbow: V3(1, 0.1, 0.1), grip: V3(-0.7, 0.45, -0.3), palm: V3(0, 0, 1))
  /// Along the floor beside the hips, for somebody on their back.
  static let beside = Arm(
    upper: V3(0.5, -0.12, 1), fore: V3(0.12, -0.05, 1), elbow: V3(1, 0, 0), grip: V3(0, 0, 1),
    palm: V3(0, -1, 0))

  /// On the back, the hips on the floor, with the spine bent this much.
  static func curled(_ bend: Float, lean: Float = -90, feet: Bool = true) -> Pose {
    var p = onBack(knees: feet)
    p.lean = lean
    p.bend = bend
    p.head = 6 + bend * 0.35
    p.fist = 0
    p.arm = behindHead
    p.rests = (Room.floor, on: [""])
    return p
  }
  private static func hold(
    _ w: inout Words, _ poses: inout [Pose], _ m: inout Move, wide: Bool = false
  ) {
    let how = w.one(
      of: ["crossed", "overhead", "reach", "plate", "goblet", "ball", "behind"], or: "behind")
    var arm = behindHead
    var fist: Float = 0
    switch how {
    case "crossed": arm = crossed
    case "overhead":
      arm = Arm.near(
        V3(1, 11.3, 0.6), elbow: V3(1, 0, 0.3), grip: V3(-0.1, 1, 0), palm: V3(-1, 0, 0))
    case "reach":
      arm = Arm.near(
        V3(wide ? 2.7 : 1.2, 3.6, 4.6), elbow: V3(1, -0.6, 0),
        grip: V3(0, -0.4, 1), palm: V3(-0.3, -1, 0))
    case "plate", "goblet", "ball":
      arm = atChest
      fist = 1
      m.kit = kit(how)
      m.weight = how == "plate" ? 10 : 8
    default: break
    }
    for i in poses.indices {
      poses[i].arm = arm
      poses[i].fist = fist
    }
  }
  private static let lyingSides = [Side(turn: 1.55), Side(turn: 0.5, tilt: 0.7)]

  // MARK: Bending

  static func crunch(_ w: inout Words) -> Move? {
    let place = w.one(of: ["up", "ball", "decline", "standing", "side", "machine"], or: "")
    let way = w.one(of: ["cross", "heels"], or: "")
    var poses = [curled(0), curled(40)]
    var m = Move(
      name: "", from: Pose(), to: Pose(), main: ["abs"], helps: ["obliques"], turn: 1, lower: 1.2,
      lift: 1.8)
    m.more = lyingSides
    m.parts = [Room.mat(-9, 7)]
    if place == "machine" { return nil }
    if place == "standing" {
      var (up, down) = (Pose(), Pose())
      up.hips.y = -0.14
      up.hips.x = -0.7
      up.arm = behindHead
      up.fist = 0
      up.other { $0.foot = V3(1.3, -7.46, 0.1) }
      down = up
      (up.side, up.leg) = (-8, Leg(flex: 0, out: 10, knee: 8))
      down.side = 24
      down.leg = Leg(flex: 78, out: 34, knee: 100)
      up.right[0].leg = nil
      down.right[0].leg = nil
      (m.from, m.to) = (up, down.withSide(24))
      (m.main, m.helps, m.parts) = (["obliques"], ["abs"], [])
      m.turn = 0.3
      m.more = [Side(turn: 1.3), Side(turn: 2.8)]
      return m
    }
    hold(&w, &poses, &m, wide: place == "up")
    switch place {
    case "up":
      for i in [0, 1] { poses[i].leg = Leg(flex: 88, out: 3, knee: 88, ankle: 10) }
      if way == "heels" { return nil }
    case "decline":
      for i in [0, 1] {
        poses[i].rests = nil
        poses[i].lean = -108
        poses[i].hips = V3(0, -4.68, -0.17)
        poses[i].foot = V3(1.5, -5.6, 5.1)
      }
      m.parts = decline
    case "ball":
      for i in [0, 1] {
        poses[i].rests = (-2.65, on: ["spine"])
        poses[i].lean = i == 0 ? -88 : -84
        poses[i].bend = i == 0 ? -10 : 26
        poses[i].hips = V3(0, -2.75, -0.2)
        poses[i].foot = V3(1.8, -7.46, 5)
      }
      m.parts = [Part(form: .ball(2.8), at: V3(0, Room.floor + 2.8, -1.8), look: .pad)]
    default: break
    }
    if way == "cross" {
      poses[1].twist = -32
      (m.main, m.helps) = (["obliques"], ["abs"])
      var still = poses[0]
      still.twist = 0
      m.keys = [(0.5, still)]
      (m.from, m.to) = (poses[1], poses[1].mirrored)
      (m.lower, m.lift, m.stay) = (2.2, 2.2, 0.15)
      return m
    }
    if way == "heels" {
      // A little up, and the hand reaches for the heel on each side.
      var p = curled(24)
      p.foot = V3(1.6, -7.46, 4.4)
      p.arm = Arm(
        upper: V3(0.3, -0.05, 1), fore: V3(0.12, -0.15, 1), elbow: V3(1, 0, 0), grip: V3(0, 0, 1),
        palm: V3(-1, 0, 0))
      p.side = 16
      (m.from, m.to) = (p, p.mirrored)
      (m.main, m.helps) = (["obliques"], ["abs"])
      m.turn = 0.5
      m.more = [Side(turn: 1.5), Side(turn: 0.05, tilt: 0.9)]
      (m.lower, m.lift, m.stay) = (0.9, 0.9, 0.1)
      return m
    }
    (m.from, m.to) = (poses[0], poses[1])
    return m
  }
  /// A slanting bench with rollers for the feet.
  static let decline: [Part] = {
    let (head, foot) = (V3(0, -6.7, -7.4), V3(0, -3.9, 1.4))
    let tilt = atan2(foot.y - head.y, foot.z - head.z) * -180 / .pi
    let long = simd_length(foot - head)
    return [
      Part(form: .box(V3(2.8, 0.7, long)), at: (head + foot) / 2 + V3(0, -0.68, 0), tilt: tilt),
      Room.beam(foot + V3(0, -1.1, -0.4), V3(0, Room.low, 1), 0.44),
      Room.beam(foot + V3(0, -1.1, -0.4), V3(0, -5.05, 5.2), 0.44),
      Part(form: .roll(0.42, 4.6), at: V3(0, -4.5, 5.5)),
      Room.beam(V3(0, -5.05, 5.2), V3(0, -4.5, 5.5), 0.3),
      Room.beam(head + V3(0, -0.9, 0.8), V3(0, Room.low, -6.6), 0.44),
      Room.rail(-6.6, 1), Room.foot(-6.6), Room.foot(1),
    ]
  }()
  static func situp(_ w: inout Words) -> Move? {
    let place = w.one(of: ["decline", "butterfly", "straight", "press"], or: "")
    let turned = w.has("cross")
    var low = curled(0)
    var top = curled(26, lean: -18)
    var m = Move(
      name: "", from: low, to: top, main: ["abs"], helps: ["obliques"], turn: 1.05, lower: 1.4,
      lift: 2)
    m.more = [Side(turn: 1.55), Side(turn: 0.4, tilt: 0.4)]
    m.parts = [Room.mat(-9, 7)]
    if place == "press" {
      low.arm = Arm.near(
        V3(2.6, 5.75, 1.9), elbow: V3(0.8, -1, 0.3), grip: V3(0, 0.3, 1), palm: V3(0, 1, -0.3),
        along: Arm.across)
      low.fist = 1
      top.arm = overHead
      top.arm.wide = nil
      top.fist = 1
      top.head = 0
      top.bend = 8
      low.arm = Arm(
        upper: V3(0.7, -0.05, 0.6), fore: V3(-0.1, 1, 0), elbow: V3(1, 0, 0.6), grip: V3(0, 1, 0),
        palm: V3(0, 0, 1), along: Arm.across)
      m.kit = .barbell
      m.weight = 30
      low.arm.wide = 3.2
      top.arm.wide = 3.2
      (m.from, m.to) = (low, top)
      m.main = ["abs", "deltoids"]
      return m
    }
    var poses = [low, top]
    if place == "decline" {
      for i in [0, 1] {
        poses[i].rests = nil
        poses[i].lean = i == 0 ? -108 : -34
        poses[i].hips = V3(0, i == 0 ? -4.66 : -4.65, i == 0 ? -0.2 : 0)
        poses[i].foot = V3(1.5, -5.6, 5.1)
      }
      m.parts = decline
    }
    if place == "butterfly" {
      for i in [0, 1] {
        poses[i].foot = V3(0.6, -7.15, 3.9)
        poses[i].knee = V3(1, 0.25, 0.1)
        poses[i].out = 60
        poses[i].toe = 10
      }
    }
    if place == "straight" {
      for i in [0, 1] {
        poses[i].foot = V3(1.4, -7.62, 8.2)
        poses[i].toe = -70
        poses[i].knee = V3(0.1, 1, 0)
      }
    }
    hold(&w, &poses, &m)
    if turned {
      poses[1].twist = -38
      let low = poses[0]
      m.keys = [(0.5, low)]
      (m.from, m.to) = (poses[1], poses[1].mirrored)
      (m.main, m.helps) = (["abs", "obliques"], [])
      (m.lower, m.lift, m.stay) = (3, 3, 0.15)
      return m
    }
    (m.from, m.to) = (poses[0], poses[1])
    return m
  }
  static func bicycle(_ w: inout Words) -> Move? {
    var p = curled(34, feet: false)
    p.twist = 30
    p.leg = Leg(flex: 26, out: 0, knee: 14, ankle: 25)
    p.other { $0.leg = Leg(flex: 104, out: 0, knee: 112, ankle: 10) }
    var m = Move(
      name: "", from: p, to: p.mirrored, main: ["abs", "obliques"], helps: [], turn: 0.9,
      lower: 1.1, lift: 1.1)
    m.stay = 0.1
    m.more = lyingSides
    m.parts = [Room.mat(-9, 9)]
    return m
  }
  /// Arms and straight legs meet over the hips.
  static func vup(_ w: inout Words) -> Move? {
    let bent = w.has("bent")
    let half = w.has("one")
    var low = curled(0, feet: false)
    low.arm = Arm.near(
      V3(1.8, 11.4, 0.3), elbow: V3(1, 0, 0), grip: V3(0, 1, 0), palm: V3(-0.3, 0, 1))
    low.leg = Leg(flex: 4, out: 0, knee: 4, ankle: 30)
    low.rests = (Room.floor, on: [""])
    var top = low
    top.lean = bent ? -44 : -52
    top.bend = 30
    top.head = 10
    top.rests = (Room.floor, on: [""])
    top.leg =
      bent ? Leg(flex: 100, out: 0, knee: 92, ankle: 20) : Leg(flex: 92, out: 0, knee: 5, ankle: 30)
    top.arm = Arm.near(
      V3(1.6, 5.4, 5.1), elbow: V3(1, -0.6, 0), grip: V3(0, 0, 1), palm: V3(-0.2, -1, 0))
    if half {
      low.other { _ in }
      top.other { $0.leg = low.leg }
    }
    var m = Move(
      name: "", from: low, to: top, main: ["abs"], helps: ["obliques", "quadriceps"], turn: 1.1,
      lower: 1.3, lift: 1.9)
    m.more = [Side(turn: 1.55), Side(turn: 0.4, tilt: 0.4)]
    m.parts = [Room.mat(-13, 10)]
    return m
  }
  /// Sitting, the knees come in and go out.
  static func tuck(_ w: inout Words) -> Move? {
    let bench = w.has("bench")
    let up: Float = bench ? 4.4 : 0
    let pose = { (lean: Float, leg: Leg, bend: Float) -> Pose in
      var p = Pose()
      p.lean = lean
      p.bend = bend
      p.rests = (Room.floor + up, on: ["hips", "thigh"])
      p.hips = V3(0, -7.4 + up, 0)
      p.leg = leg
      p.fist = -1
      p.reach = 0.4
      p.arm = .at(
        V3(2.4, Room.floor + up + 0.36, -2.65),
        elbow: V3(0.3, 0.2, -1),
        grip: V3(1, 0, 0.2), palm: V3(0, -1, 0))
      return p
    }
    var m = Move(
      name: "", from: pose(-44, Leg(flex: 58, out: 0, knee: 12, ankle: 25), 8),
      to: pose(-40, Leg(flex: 118, out: 0, knee: 112, ankle: 10), 16), main: ["abs"],
      helps: ["quadriceps"], turn: 1.05, lower: 1.3, lift: 1.8)
    m.more = [Side(turn: 1.55), Side(turn: 0.4)]
    m.parts = bench ? Room.sideBench : [Room.mat(-6, 10)]
    return m
  }

  // MARK: Lifting the legs

  /// On the back, and the hips roll up from the floor.
  static func hipRaise(_ w: inout Words) -> Move? {
    let straight = w.has("straight")
    var low = curled(0, feet: false)
    low.arm = beside
    low.leg =
      straight ? Leg(flex: 86, knee: 8, ankle: 20) : Leg(flex: 86, out: 1, knee: 100, ankle: 10)
    var top = low
    top.lean = -128
    top.bend = 38
    top.head = 10
    top.leg =
      straight ? Leg(flex: 58, knee: 6, ankle: 20) : Leg(flex: 98, out: 1, knee: 112, ankle: 10)
    top.rests = (Room.floor, on: ["chest"])
    top.hips = V3(0, -6.6, -0.6)
    var m = Move(
      name: "", from: low, to: top, main: ["abs"], helps: ["obliques"], turn: 1.05, lower: 1.3,
      lift: 2)
    m.more = lyingSides
    m.parts = [Room.mat(-9, 7)]
    return m
  }
  static func legRaise(_ w: inout Words) -> Move? {
    let bent = w.has("bent")
    let bench = w.has("bench")
    let one = w.has("one")
    let band = w.has("standing")
    if band {
      var low = Pose()
      low.hips = V3(-0.7, -0.15, 0)
      low.arm = .loose
      low.fist = 0.3
      low.other { $0.foot = V3(1.4, -7.46, 0.1) }
      var top = low
      low.leg = Leg(flex: 18, knee: 30, ankle: -8)
      top.leg = bent ? Leg(flex: 98, out: 2, knee: 92) : Leg(flex: 78, out: 0, knee: 5)
      top.lean = -3
      var m = Move(
        name: "", from: low, to: top, main: ["quadriceps", "abs"], helps: [], turn: 1, lower: 1.2,
        lift: 1.8)
      m.more = [Side(turn: 1.55)]
      return m
    }
    let up: Float = bench ? 4.45 : 0
    var low = curled(0, feet: false)
    low.rests = (Room.floor + up, on: bench ? ["hips", "spine", "chest"] : [""])
    low.arm = beside
    if bench {
      low.arm = Arm.near(
        V3(1.35, 8.7, -0.5), elbow: V3(1, 0.4, 0.6), grip: V3(0, 0.2, -1), palm: V3(-1, 0, 0))
      low.fist = 0.6
    }
    low.leg = Leg(flex: 5, out: 0, knee: bent ? 20 : 4, ankle: 30)
    var top = low
    top.leg = Leg(flex: 86, out: 0, knee: bent ? 82 : 6, ankle: 25)
    if one {
      low.other { _ in }
      top.other { $0.leg = low.leg }
    }
    var m = Move(
      name: "", from: low, to: top, main: ["abs"], helps: ["quadriceps"], turn: 1.05, lower: 1.4,
      lift: 2.4)
    m.more = lyingSides
    m.parts =
      bench
      ? [
        Part(form: .box(V3(2.8, 0.7, 10)), at: V3(0, -4.1, -3.4)),
        Room.beam(V3(0, -4.4, 1), V3(0, Room.low, 1), 0.44),
        Room.beam(V3(0, -4.4, -7.4), V3(0, Room.low, -7.4), 0.44), Room.rail(-7.4, 1),
        Room.foot(-7.4), Room.foot(1),
      ] : [Room.mat(-9, 10)]
    return m
  }
  /// Hanging from a bar, or resting on the forearms, with the legs coming up.
  static func hangRaise(_ w: inout Words) -> Move? {
    let how = w.one(of: ["knees", "straight", "toes", "side"], or: "knees")
    let place = w.one(of: ["chair", "bars", "rings"], or: "bar")
    let alternate = w.has("alt")
    let bar: Float = 12.9
    let pose = { (lean: Float, bend: Float, leg: Leg) -> Pose in
      var p = Pose()
      p.lean = lean
      p.bend = bend
      p.leg = leg
      if place == "chair" {
        p.hips = V3(0, 0.4, 0.12)
        p.arm = .at(
          V3(2.3, 3.1, 3.4), elbow: V3(0.1, -1, -0.4), grip: V3(0, 0.35, 1), palm: V3(-1, 0, 0),
          along: V3(0, 1, -0.3))
      } else if place == "bars" {
        p.hips = V3(0, 1.95, 0)
        p.arm = .at(
          V3(2.75, 1.5, 0.35), elbow: V3(0.2, 0.2, -1), grip: V3(0, -1, 0), palm: V3(-1, 0, 0),
          along: V3(0, 0, 1))
      } else {
        // The body leans back under the bar as the legs become heavier in front.
        p.hips = V3(0, 1.4 + abs(lean) * (how == "toes" ? 0.046 : 0.012), -0.3 - lean * -0.045)
        p.arm = .at(
          V3(3, bar, 0), elbow: V3(0.8, -1, 0.15), grip: V3(0, 1, 0), palm: V3(0, 0, 1),
          along: Arm.across)
        if place == "rings" { (p.arm.palm, p.arm.along) = (V3(-1, 0, 0), nil) }
      }
      return p
    }
    let low = pose(
      place == "bar" ? 0 : -2, 0,
      place == "chair" ? Leg(flex: 10, knee: 34, ankle: 0) : Leg(flex: 2, knee: 8, ankle: 25))
    let still: Float = place == "bar" || place == "rings" ? 1 : 0.35
    var top: Pose
    switch how {
    case "straight": top = pose(-20 * still, 14, Leg(flex: 88, knee: 5, ankle: 25))
    case "toes": top = pose(-52 * still, 32, Leg(flex: 109, knee: 6, ankle: 25))
    default: top = pose(-24 * still, 24, Leg(flex: 102, knee: 105, ankle: 15))
    }
    var m = Move(
      name: "", from: low, to: top, main: ["abs"], helps: ["quadriceps", "forearm"], turn: 0.9,
      lower: 1.4, lift: 2.2)
    if alternate {
      var a = low
      a.leg = Leg(flex: 92, knee: 98, ankle: 15)
      a.other { $0.leg = low.leg }
      (m.from, m.to) = (a, a.mirrored)
      (m.lower, m.lift, m.stay) = (1.3, 1.3, 0.1)
    }
    if how == "side" {
      top.twist = 0
      top.side = 14
      top.leg = Leg(flex: 88, out: 14, turn: 0, knee: 105, ankle: 15)
      top.other { $0.leg = Leg(flex: 88, out: -14, turn: 0, knee: 105, ankle: 15) }
      m.keys = [(0.5, low.withOther())]
      (m.from, m.to) = (top, top.mirrored)
      (m.main, m.helps) = (["obliques", "abs"], ["quadriceps"])
      (m.lower, m.lift, m.stay) = (2.4, 2.4, 0.15)
    }
    m.flies = true
    m.more = [Side(turn: 1.55), Side(turn: 2.5)]
    switch place {
    case "chair":
      m.helps.removeAll { $0 == "forearm" }
      m.parts = [
        Part(form: .box(V3(2.4, 5.6, 0.7)), at: V3(0, 3.8, -1.4)),
        Part(form: .box(V3(1.1, 0.5, 4)), at: V3(2.5, 2.2, 0.6), pair: true),
        Room.beam(V3(2.5, 1.9, 0.5), V3(2.5, 1.9, -2.4), 0.36, pair: true),
        Room.beam(V3(-2.5, 1.9, -2.4), V3(2.5, 1.9, -2.4), 0.36),
        Room.beam(V3(0, 3.8, -2.4), V3(0, 3.8, -1.6), 0.36),
        Room.beam(V3(0, 6, -2.4), V3(0, Room.low, -2.4), 0.5),
        Room.beam(V3(3, Room.low, -2.4), V3(3, Room.low, 3), pair: true),
        Room.beam(V3(-3, Room.low, -2.4), V3(3, Room.low, -2.4)),
        Part(
          form: .stick(Grip.radius, to: .room, V3(2.3, 2.5, 3.5)), at: V3(2.3, 3.5, 3.2),
          look: .steel, pair: true),
        Room.beam(V3(2.3, 2.3, 2.6), V3(2.3, 2.5, 3.5), 0.24, pair: true),
      ]
    case "bars": m.parts = Room.dips
    case "rings":
      m.parts =
        [
          Room.handles,
          Part(
            form: .stick(0.07, to: .room, V3(3, 16.5, 0)), on: .hand, at: .zero, look: .band,
            pair: true),
        ] + Room.rig(16.5)
    default: m.parts = Room.rig(bar)
    }
    return m
  }
  /// Held up on the hands with the legs straight ahead.
  static func lsit(_ w: inout Words) -> Move? {
    let tucked = w.has("tuck")
    let wide = w.has("straddle")
    var p = Pose()
    p.hips = V3(0, 1.95, 0)
    p.lean = -4
    p.arm = .at(
      V3(2.75, 1.5, 0.35), elbow: V3(0.2, 0.2, -1), grip: V3(0, -1, 0), palm: V3(-1, 0, 0),
      along: V3(0, 0, 1))
    p.leg = Leg(flex: 86, out: wide ? 32 : 0, knee: tucked ? 105 : 4, ankle: 30)
    var q = p
    q.leg!.flex -= 4
    var m = Move(
      name: "", from: q, to: p, main: ["abs", "triceps"], helps: ["quadriceps"], turn: 0.9,
      lower: 2, lift: 2.4)
    m.flies = true
    m.more = [Side(turn: 1.55)]
    m.parts = Room.dips
    return m
  }
  static func flutter(_ w: inout Words) -> Move? {
    let across = w.has("cross")
    var p = curled(14, feet: false)
    p.arm = beside
    p.leg =
      across
      ? Leg(flex: 27, out: 24, knee: 4, ankle: 30) : Leg(flex: 34, out: 0, knee: 4, ankle: 30)
    p.other {
      $0.leg =
        across
        ? Leg(flex: 27, out: 24, knee: 4, ankle: 30) : Leg(flex: 12, out: 0, knee: 4, ankle: 30)
    }
    var q = p.mirrored
    if across {
      q = p
      q.leg = Leg(flex: 48, out: -7, knee: 4, ankle: 30)
      q.right[0].leg = Leg(flex: 11, out: -7, knee: 4, ankle: 30)
    }
    var m = Move(
      name: "", from: p, to: q, main: ["abs"], helps: ["quadriceps"], turn: 1, lower: 0.7, lift: 0.7
    )
    m.stay = 0
    m.more = lyingSides
    m.parts = [Room.mat(-9, 10)]
    return m
  }

  // MARK: Staying still

  /// Straight from the toes to the head, on the hands or the forearms.
  static func board(hands: Bool, rise: Float = 0) -> Pose {
    let toes = V3(1.1, -6.36, -6.4)
    let shoulder = Room.floor + (hands ? 5.35 : 3.3) + rise
    var p = Pose.plank(ankle: toes, lean: acos((shoulder - toes.y) / 13.29) * 180 / .pi)
    p.toe = 72
    p.ball = -68
    p.fist = hands ? -1 : 0.7
    p.head = -14
    let z = point(p, V3(0, 5.8, 0)).z
    p.arm =
      hands
      ? .at(
        V3(2.6, Room.floor + rise + 0.36, z - 0.2), elbow: V3(0.6, 0.2, -1), grip: V3(0, 0, 1),
        palm: V3(0, -1, 0))
      : Arm(
        upper: V3(0, -1, 0.06), fore: V3(-0.12, 0, 1), elbow: V3(0, -1, 0), grip: V3(-0.1, 0, 1),
        palm: V3(-1, 0, 0))
    return p
  }
  static func plank(_ w: inout Words) -> Move? {
    let hands = w.has("hands")
    let how = w.one(
      of: ["leg", "reach", "jacks", "saw", "updown", "spider", "twist", "knees", "pike"], or: "")
    var p = board(hands: hands)
    if hands == false { p.arm.hand = nil }
    var m = Move(
      name: "", from: p, to: p, main: ["abs"], helps: ["obliques", "gluteal"], turn: 1.1, lower: 2,
      lift: 2.4)
    m.more = [Side(turn: 1.55), Side(turn: 0.4)]
    m.parts = [Room.mat(-8, 8)]
    let toes = V3(1.1, -6.36, -6.4)
    switch how {
    case "":
      m.to.bend -= 1.2
    case "knees":
      let lean = acos((Room.floor + (hands ? 5.35 : 3.3) + 7.55) / 9.2) * 180 / .pi
      var k = Pose.kneeling(knee: V3(1.1, -7.55, -2.6), lean: lean)
      (k.arm, k.fist, k.head) = (p.arm, p.fist, -14)
      if hands { k.arm.hand!.z = point(k, V3(0, 5.8, 0)).z }
      (m.from, m.to) = (k, k)
      m.to.bend -= 1.2
    case "leg":
      var a = p
      a.other { _ in }
      a.foot = toes + V3(0.1, 2.2, 0)
      a.toe = 100
      a.ball = -10
      var still = p
      still.other { _ in }
      (m.from, m.to, m.keys) = (a, a.mirrored, [(0.5, still)])
      m.main = ["abs", "gluteal"]
    case "reach":
      var a = p
      a.other { _ in }
      a.arm = Arm(
        upper: V3(0.12, 0.3, 1), fore: V3(0, 0.25, 1), elbow: V3(1, 0, 0), grip: V3(0, 0.15, 1),
        palm: V3(-0.5, -1, 0))
      a.fist = 0
      if hands {
        a.right[0].arm = p.arm
        a.arm = .at(
          V3(1.8, -1.9, point(p, V3(0, 5.8, 0)).z + 4.6), elbow: V3(1, 0, 0), grip: V3(0, 0.1, 1),
          palm: V3(-0.4, -1, 0))
      }
      if !hands { return nil }
      var still = p
      still.other { _ in }
      (m.from, m.to, m.keys) = (a, a.mirrored, [(0.5, still)])
      (m.lower, m.lift, m.stay) = (2.4, 2.4, 0.2)
    case "jacks":
      m.to.foot = toes + V3(2.6, 0, 0.45)
      m.keys = [
        (
          0.5,
          {
            var h = p
            h.foot = toes + V3(1.3, 0.8, 0.1)
            h.ball = -30
            h.hips.y += 0.25
            return h
          }()
        )
      ]
      (m.lower, m.lift, m.stay) = (0.5, 0.5, 0)
    case "saw":
      if hands { return nil }
      // The feet stay, and the whole body rolls forward over them.
      for i in [0, 1] {
        var q = i == 0 ? m.from : m.to
        let far: Float = i == 0 ? -1 : 1
        q.hips.z += far
        q.foot.z += far
        q.arm.hand = nil
        let at = point(q, V3(2.03, 5.83, 0.2))
        q.arm.upper = V3(0, -(at.y + 7.7), point(p, V3(2.03, 5.83, 0.2)).z - at.z)
        if i == 0 { m.from = q } else { m.to = q }
      }
    case "updown":
      m.from = board(hands: false)
      m.to = board(hands: true)
      let elbows = m.from
      let z = point(elbows, V3(0, 5.8, 0)).z
      m.from.arm = .at(
        V3(1.6, Room.floor + 0.5, z + 3.2), elbow: V3(0, -1, -0.4), grip: V3(0, 0, 1),
        palm: V3(0, -1, 0))
      m.from.fist = 0
      m.helps = ["triceps", "chest"]
    case "spider":
      var a = p
      a.other { _ in }
      a.leg = nil
      a.foot = V3(3.4, -6.1, -0.6)
      a.knee = V3(1, 0.1, 0.8)
      a.toe = 60
      a.ball = -20
      var still = p
      still.other { _ in }
      (m.from, m.to, m.keys) = (a, a.mirrored, [(0.5, still)])
      m.main = ["abs", "obliques"]
    case "twist":
      m.from.roll = 24
      m.to = m.from.mirrored
      m.main = ["abs", "obliques"]
      return nil
    case "pike": return nil
    default: return nil
    }
    return m
  }
  static func climber(_ w: inout Words) -> Move? {
    let cross = w.has("cross")
    let slow = w.has("easy")
    var p = board(hands: true)
    p.other { _ in }
    p.foot = V3(cross ? 0.95 : 1.1, -5.5, cross ? -1.3 : -1.9)
    p.hips.y += 0.3
    p.knee = V3(cross ? 0.1 : 0.15, 0.2, 1)
    p.toe = 60
    p.ball = -40
    var m = Move(
      name: "", from: p, to: p.mirrored, main: ["abs"], helps: ["quadriceps", "deltoids"],
      turn: 1.1, lower: slow ? 0.9 : 0.42, lift: slow ? 0.9 : 0.42)
    if cross { m.main = ["abs", "obliques"] }
    var pass = board(hands: true)
    pass.hips.y += 0.5
    pass.foot = V3(1.1, -5.6, -3.7)
    (pass.toe, pass.ball) = (45, -20)
    pass.other { _ in }
    m.keys = [(0.5, pass)]
    m.stay = 0
    m.more = [Side(turn: 1.55), Side(turn: 0.4)]
    m.parts = [Room.mat(-8, 8)]
    return m
  }
  /// On the right forearm, facing left of where one lies.
  static func sidePlank(_ w: inout Words) -> Move? {
    let how = w.one(of: ["lift", "knees", "leg"], or: "")
    let hand = w.has("hand")
    let bells = w.has("dumbbells")
    let pose = { (sink: Float) -> Pose in
      var p = Pose()
      let tilt: Float = (hand ? 66 : 75) + sink * 3
      p.roll = tilt
      p.hips = V3(0, 0, 0)
      let feet = Room.floor + (hand ? 0.85 : 0.5)
      let up = about(V3(0, 0, 1), tilt)
      // Straight from the feet to the shoulders, or sagging at the hips.
      let hip = V3(0, 1.31, 0.07)
      let foot = hip + up.act(V3(-1.6, -7.7, 0.1) - hip)
      p.hips = V3(-foot.x, feet - foot.y, 0)
      p.leg = Leg(flex: 0, out: sink * -7, knee: 3, ankle: 12)
      p.other { $0.leg = Leg(flex: 0, out: sink * 7, knee: 3, ankle: 12) }
      p.side = 0
      p.arm = Arm.near(
        V3(2.5, 1.9, 0.6), elbow: V3(1, 0, -0.8), grip: V3(-0.6, -0.6, 0.6), palm: V3(-0.8, 0.5, 0))
      p.fist = 0.1
      p.right[0].arm =
        hand
        ? Arm(
          upper: V3(0, -1, 0.02), fore: V3(0, -1, 0.04), elbow: V3(0, 0, -1),
          grip: V3(0.9, -0.1, 0.4), palm: V3(0, -1, 0))
        : Arm(
          upper: V3(0, -1, 0), fore: V3(0, -0.02, 1), elbow: V3(0, -1, 0), grip: V3(0, 0, 1),
          palm: V3(-1, 0, 0))
      p.right[0].fist = hand ? 0 : 0.8
      return p
    }
    var top = pose(0)
    var low = pose(how == "lift" ? 0.35 : 0)
    if how == "knees" { return nil }
    if how == "leg" { top.leg = Leg(flex: 0, out: 32, knee: 3, ankle: 12) }
    if how == "lift" {
      low.side = 12
    } else {
      low.bend += 1.2
    }
    var m = Move(
      name: "", from: low, to: top, main: ["obliques"], helps: ["abs", "gluteal", "deltoids"],
      turn: 0.35, lower: 1.4, lift: 2)
    m.more = [Side(turn: -0.6), Side(turn: 2.8)]
    let hips = top.hips.x
    m.parts = [Part(form: .box(V3(18, 0.16, 6)), at: V3(hips + 1.5, Room.floor + 0.08, 1))]
    if bells { return nil }
    return m
  }
  static func deadbug(_ w: inout Words) -> Move? {
    let tool = w.has("dumbbells")
    var p = curled(0, feet: false)
    p.arm = Arm(
      upper: V3(0.1, 0.25, -1), fore: V3(0, 0.12, -1), elbow: V3(1, 0, 0), grip: V3(0, 0.05, -1),
      palm: V3(-0.5, 1, 0))
    p.leg = Leg(flex: 88, out: 0, knee: 88, ankle: 10)
    p.fist = tool ? 1 : 0
    p.other {
      $0.arm = Arm(
        upper: V3(0.05, 1, 0), fore: V3(0, 1, 0), elbow: V3(1, 0, 0), grip: V3(0, 1, 0),
        palm: V3(-1, 0, 0))
      $0.leg = Leg(flex: 12, out: 0, knee: 8, ankle: 20)
    }
    var still = p
    still.arm = p.right[0].arm
    still.right[0].leg = p.leg
    var m = Move(
      name: "", from: p, to: p.mirrored, main: ["abs"], helps: ["obliques", "quadriceps"],
      turn: 0.95, lower: 2.8, lift: 2.8)
    m.keys = [(0.5, still)]
    m.stay = 0.2
    if tool { (m.kit, m.weight) = (.dumbbells, 6) }
    m.more = [Side(turn: 1.55), Side(turn: 0.5, tilt: 0.8)]
    m.parts = [Room.mat(-12, 10)]
    return m
  }
  static func birddog(_ w: inout Words) -> Move? {
    var a = allFours
    a.arm = .at(V3(1.7, -2.5, 9.7), elbow: V3(1, 0, 0), grip: V3(0, 0.1, 1), palm: V3(-0.6, -1, 0))
    a.other {
      $0.arm = allFours.arm
      $0.leg = Leg(flex: -8, out: 0, knee: 4, ankle: 25)
    }
    a.leg = Leg(flex: 80, out: 0, knee: 86, ankle: 60)
    var still = allFours
    still.leg = Leg(flex: 80, out: 0, knee: 86, ankle: 60)
    still.other { _ in }
    var m = Move(
      name: "", from: a, to: a.mirrored, main: ["lower-back", "gluteal"],
      helps: ["abs", "deltoids"], turn: 1.1, lower: 2.8, lift: 2.8)
    m.keys = [(0.5, still)]
    m.stay = 0.2
    m.more = [Side(turn: 1.55), Side(turn: 2.2)]
    m.parts = [Room.mat(-8, 9)]
    return m
  }
  static func hollow(_ w: inout Words) -> Move? {
    var p = curled(26, feet: false)
    p.lean = -96
    p.rests = (Room.floor, on: [""])
    p.arm = Arm.near(
      V3(1.7, 11.3, 0.4), elbow: V3(1, 0, 0), grip: V3(0, 1, 0), palm: V3(-0.4, 0, 1))
    p.leg = Leg(flex: 26, out: 0, knee: 3, ankle: 35)
    var q = p
    q.leg!.flex = 23
    q.bend = 24
    var m = Move(
      name: "", from: q, to: p, main: ["abs"], helps: ["quadriceps"], turn: 1.1, lower: 2, lift: 2.4
    )
    m.more = [Side(turn: 1.55)]
    m.parts = [Room.mat(-13, 10)]
    return m
  }
  static func catcow(_ w: inout Words) -> Move? {
    let only = w.has("cat")
    var (cat, cow) = (allFours, allFours)
    (cat.lean, cat.bend, cat.head) = (62, 40, 30)
    cat.hips = V3(0, -4.5, 0.15)
    (cow.lean, cow.bend, cow.head) = (94, -26, -38)
    cow.hips.y = -4.72
    let top = only ? allFours : cow
    var m = Move(
      name: "", from: top, to: cat, main: ["abs", "lower-back"], helps: ["trapezius"], turn: 1.2,
      lower: 2.6, lift: 2.6)
    m.more = [Side(turn: 1.55)]
    m.parts = [Room.mat(-8, 9)]
    return m
  }

  // MARK: Turning

  /// Sitting back, and the hands go from side to side.
  static func russian(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["plate", "ball", "goblet", "bell"], or: "")
    let up = w.has("up")
    var p = Pose()
    p.lean = -34
    p.bend = 14
    p.hips = V3(0, -7.4, 0)
    p.rests = (Room.floor, on: ["hips", "spine", "thigh"])
    if up {
      p.leg = Leg(flex: 98, knee: 78, ankle: 15)
    } else {
      p.foot = V3(1.3, -7.46, 5.4)
      p.knee = V3(0.1, 1, 0.2)
    }
    p.twist = 46
    p.arm = Arm.near(
      V3(tool.isEmpty ? 0.35 : 0.6, 4.6, 3.3), elbow: V3(1, -0.6, 0),
      grip: V3(tool.isEmpty ? -0.3 : 0, tool.isEmpty ? -0.2 : 1, tool.isEmpty ? 1 : 0),
      palm: V3(-1, 0, 0))
    p.fist = tool.isEmpty ? 0.3 : 1
    var m = Move(
      name: "", from: p, to: p.mirrored, main: ["obliques", "abs"], helps: [], turn: 0.7,
      lower: 1.3, lift: 1.3)
    m.stay = 0.1
    if !tool.isEmpty {
      // Over the thighs on the way across.
      var over = p
      over.twist = 0
      over.arm.hand = V3(
        tool == "ball" ? 1.75 : 0.6, tool == "ball" ? 5.7 : 6.05, tool == "ball" ? 4.6 : 4)
      if tool == "ball" {
        for i in [0, 1] {
          var side = p
          side.arm = .near(
            V3(1.75, 5, 4), elbow: V3(1, -0.6, 0), grip: V3(0, 0, 1), palm: V3(-1, 0, 0))
          side.fist = 0.3
          if i == 0 { m.from = side } else { m.to = side.mirrored }
        }
        over.arm.grip = V3(0, 0, 1)
        over.fist = 0.3
      } else {
        m.from.arm.hand = V3(0.6, 5.95, 4)
        m.to = m.from.mirrored
      }
      m.keys = [(0.5, over)]
    }
    m.kit = kit(tool)
    m.weight = 8
    m.more = [Side(turn: 1.5), Side(turn: 0.05)]
    m.parts = [Room.mat(-6, 8)]
    return m
  }
  /// Pulled across the body by straight arms.
  static func chop(_ w: inout Words) -> Move? {
    let way = w.one(of: ["high", "low", "level"], or: "high")
    let tool = w.one(of: ["cable", "band", "ball", "goblet", "plate"], or: "cable")
    let turn = { (side: Float, hand: V3) -> Pose in
      var p = Pose()
      p.hips.y = -0.55
      p.foot = V3(2.1, -7.46, 0)
      p.knee = V3(0.3, 0, 1)
      p.yaw = side * 0.45
      p.twist = side * 0.55
      p.arm = Arm.at(
        hand + V3(0.3, 0, 0), elbow: V3(1, -0.6, 0), grip: V3(0, 0, 1), palm: V3(-1, 0, 0))
      p.arm = Arm.at(hand, elbow: V3(1, -0.6, -0.3), grip: V3(0, 0, 1), palm: V3(-1, 0, 0))
      p.other {
        $0.arm = Arm.at(
          V3(-hand.x, hand.y - 0.05, hand.z), elbow: V3(1, -0.6, -0.3), grip: V3(0, 0, 1),
          palm: V3(-1, 0, 0))
      }
      return p
    }
    // From the left side to the right.
    let start: Float = way == "high" ? 8.6 : way == "low" ? -0.8 : 4.6
    let end: Float = way == "high" ? -0.8 : way == "low" ? 8.2 : 4.6
    var a = turn(46, V3(2.2, max(0, min(start, 6.9)), 2.9))
    var b = turn(-46, V3(-2.2, max(0, min(end, 6.9)), 2.9))
    var middle = turn(0, V3(0.35, 4.3, 4.6))
    for i in 0..<3 {
      var p = [a, middle, b][i]
      let grip = V3(p.arm.hand!.x * 0.6, p.arm.hand!.y > 6 ? 0.7 : p.arm.hand!.y < 1 ? -0.7 : 0, 1)
      p.arm.grip = grip
      p.arm.palm = V3(-1, 0, grip.x)
      p.arm.hand!.x += 0.45
      p.right[0].arm.grip = V3(-grip.x, grip.y, 1)
      p.right[0].arm.palm = V3(-1, 0, -grip.x)
      p.right[0].arm.hand!.x += 0.45
      if i == 0 { a = p } else if i == 1 { middle = p } else { b = p }
    }
    if way == "high" {
      b.lean = 14
      b.hips.y = -0.9
    } else if way == "low" {
      a.lean = 14
      a.hips.y = -0.9
    }
    a.foot = middle.foot
    var m = Move(
      name: "", from: a, to: b, main: ["obliques", "abs"], helps: ["deltoids"], turn: 0.3,
      lower: 1.4, lift: 2.2)
    m.keys = [(0.5, middle)]
    m.more = [Side(turn: 1.3), Side(turn: -0.9)]
    m.weight = 15
    let y: Float = way == "high" ? 11.5 : way == "low" ? -7 : 4.6
    switch tool {
    case "cable", "band":
      let (parts, end) = tool == "band" ? Room.post(left: 11, y: y) : Room.tower(left: 11, y: y)
      m.parts = shifted(parts + Room.held("close", to: end, band: tool == "band"), V3(0, 0, 4))
    default:
      m.kit = kit(tool)
      m.weight = 6
      return nil
    }
    return m
  }
  static func pallof(_ w: inout Words) -> Move? {
    let band = w.has("band")
    let turned = w.has("turn")
    var b = base(&w)
    b.pose.hips.y -= b.pose.toe == 172 ? 0 : 0.2
    let hand = { (z: Float) in
      Arm.at(
        V3(0.55, point(b.pose, V3(0, 5, 0)).y, z), elbow: V3(1, -0.6, -0.2), grip: V3(0, 0.2, 1),
        palm: V3(-1, 0, 0))
    }
    let out = point(b.pose, V3(0, 5, 0)).z
    var m = b.move(hand(out + 2.6), hand(out + 5.4), ["obliques", "abs"], ["deltoids"])
    m.turn = 0.7
    if turned {
      m.from = m.to
      m.from.twist = 24
      m.to.twist = -30
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.arm = Arm.near(
          V3(0.55, 5, 5.3), elbow: V3(1, -0.6, -0.2), grip: V3(0, 0.1, 1), palm: V3(-1, 0, 0))
        if i == 0 { m.from = p } else { m.to = p }
      }
    }
    let y = point(b.pose, V3(0, 5, 0)).y
    let (parts, end) = band ? Room.post(left: 11, y: y) : Room.tower(left: 11, y: y)
    m.parts += shifted(parts + Room.held("close", to: end, band: band), V3(0, 0, 4))
    m.weight = 12
    m.more = [Side(turn: 1.55), Side(turn: -0.5)]
    return m
  }

  /// From the knees, and the hands roll out ahead.
  static func rollout(_ w: inout Words) -> Move? {
    let standing = w.has("standing")
    let tool = w.one(of: ["barbell", "wheel", "ball", "straps"], or: "wheel")
    if standing || tool == "ball" || tool == "straps" { return nil }
    let bar = Room.floor + (tool == "barbell" ? 2.25 : 0.95)
    let x: Float = tool == "barbell" ? 3 : 2.3
    let pose = { (lean: Float, hips: V3, z: Float) -> Pose in
      var p = Pose()
      p.lean = lean
      p.hips = hips
      p.foot = V3(1.4, -7.67, -4.2)
      p.knee = V3(0.05, -1, 0.2)
      p.toe = 172
      p.head = -4
      p.arm = .at(
        V3(x, bar, z), elbow: V3(0.6, -1, 0), grip: V3(0, -0.5, 1), palm: V3(0, -1, -0.5),
        along: Arm.across)
      return p
    }
    var from = pose(tool == "barbell" ? 56 : 72, V3(0, -4.5, 0.35), 4.7)
    from.bend = 14
    var to = pose(97, V3(0, -5.5, 2.6), tool == "barbell" ? 10.4 : 11.6)
    to.bend = 0
    to.head = -14
    var m = Move(
      name: "", from: from, to: to, main: ["abs"], helps: ["upper-back", "deltoids", "obliques"],
      turn: 1.1, lower: 2.4, lift: 2)
    m.more = [Side(turn: 1.55), Side(turn: 0.5)]
    m.parts = [Room.mat(-7, 3)]
    m.leans = V3(0, -7.55, 0)
    if tool == "barbell" {
      m.kit = .barbell
      m.weight = 40
      m.leans = nil
    } else {
      m.leans = nil
      m.parts += [
        Part(form: .roll(Grip.radius, 6), on: .hands, at: .zero, look: .frame),
        Part(form: .wheel(0.95, 0.5), on: .hands, at: .zero, look: .frame),
      ]
    }
    return m
  }

  // MARK: The back

  static func superman(_ w: inout Words) -> Move? {
    let how = w.one(of: ["alt", "arms"], or: "")
    let pose = { (up: Float) -> Pose in
      var p = Pose()
      p.lean = 90
      p.hips = V3(0, -8.3, 0)
      p.rests = (Room.floor, on: [""])
      p.bend = -24 * up
      p.head = -10 - 8 * up
      p.leg = Leg(flex: -14 * up, out: 3, knee: 3, ankle: 40)
      p.fist = 0
      p.arm =
        how == "arms"
        ? Arm.near(
          V3(3.6, 1.8, -0.6 - up * 0.6), elbow: V3(0.4, 0, -1), grip: V3(0.1, -1, 0),
          palm: V3(-0.6, 0, -1))
        : Arm.near(
          V3(2.2, 11.2, 0.4 - up * 0.6), elbow: V3(1, 0, 0), grip: V3(0, 1, 0), palm: V3(-0.3, 0, 1)
        )
      return p
    }
    var m = Move(
      name: "", from: pose(0), to: pose(1), main: ["lower-back"], helps: ["gluteal", "hamstring"],
      turn: 1.1, lower: 1.2, lift: 1.9)
    if how == "alt" {
      var a = pose(0.8)
      a.other {
        $0.leg = pose(1).leg
        $0.arm = pose(0).arm
      }
      a.leg = pose(0).leg
      (m.from, m.to) = (a, a.mirrored)
      m.keys = [
        (
          0.5,
          {
            var s = pose(0.4)
            s.other { _ in }
            return s
          }()
        )
      ]
    }
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    m.parts = [Room.mat(-10, 13)]
    return m
  }
  /// The thighs against a pad and the heels behind a roller, bending at the hips.
  static func backExt(_ w: inout Words) -> Move? {
    let single = w.has("one")
    let side = w.has("side")
    let hold = w.one(of: ["plate", "goblet"], or: "")
    if single || side { return nil }
    // The legs make a line at forty-five degrees, and stay there.
    let slope: Float = 45
    let hip = V3(0, 1.2, 0)
    let ankle = hip + about(V3(1, 0, 0), slope).act(V3(0, -8.35, 0.1))
    let pose = { (lean: Float) -> Pose in
      var p = Pose()
      p.lean = lean
      let joint = about(V3(1, 0, 0), lean).act(V3(1.05, 0.95, 0) - V3(0, 1.31, 0.07))
      p.hips = V3(0, hip.y - joint.y - 1.31, hip.z - joint.z - 0.07)
      p.foot = V3(1.4, ankle.y, ankle.z)
      p.knee = about(V3(1, 0, 0), slope).act(V3(0.05, 0, 1))
      p.toe = 14
      p.head = -8
      p.arm = hold.isEmpty ? crossed : atChest
      p.fist = hold.isEmpty ? 0.2 : 1
      return p
    }
    var low = pose(118)
    low.bend = 12
    let top = pose(45)
    var m = Move(
      name: "", from: low, to: top, main: ["lower-back"], helps: ["gluteal", "hamstring"],
      turn: 1.2, lower: 1.5, lift: 2.2)
    if !hold.isEmpty {
      m.kit = kit(hold)
      m.weight = 10
    }
    let turn = about(V3(1, 0, 0), slope)
    let on = { (y: Float, z: Float) in hip + turn.act(V3(0, y, z)) }
    let (pad, low1) = (on(-2.7, 1.95), on(-7.6, -0.7))
    let plate = on(-9.25, 0.9)
    m.parts = [
      Part(form: .box(V3(4.2, 2.2, 0.8)), at: pad, tilt: slope),
      Part(form: .roll(0.42, 4.4), at: low1),
      Room.beam(on(-1.9, 2.1), on(-9.4, 2.1), 0.44),
      Part(form: .box(V3(5, 0.3, 2.6)), at: plate + V3(0, -0.1, 0), tilt: 14, look: .frame),
      Room.beam(plate + V3(0, -0.2, 0), on(-9.4, 2.1), 0.44),
      Room.beam(low1 + V3(2.5, 0, 0), plate + V3(2.4, 0, -0.2), 0.3, pair: true),
      Room.beam(low1 + V3(-2.5, 0, 0), low1 + V3(2.5, 0, 0), 0.24),
      Room.beam(on(-1.9, 2.1), V3(0, Room.low, 0.6), 0.44),
      Room.beam(on(-9.4, 2.1), V3(0, Room.low, plate.z), 0.44),
      Room.rail(plate.z - 0.6, 2.2), Room.foot(plate.z - 0.6), Room.foot(2.2),
    ]
    m.more = [Side(turn: 1.55), Side(turn: 2.6)]
    return m
  }
  // MARK: To the side

  static func sideBend(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["dumbbells", "kettlebells", "barbell", "cable", "band", "plate"], or: "")
    var a = Pose()
    a.hips.y = -0.14
    a.foot = V3(1.7, -7.46, 0.1)
    a.side = 26
    a.arm = hanging
    a.fist = tool.isEmpty ? 0.3 : 1
    a.other {
      $0.arm = tool.isEmpty ? .loose : behindHead
      $0.fist = tool.isEmpty ? 0.3 : 0
    }
    var b = a
    b.side = -18
    var m = Move(
      name: "", from: a, to: b, main: ["obliques"], helps: ["lower-back"], turn: 0.25, lower: 1.4,
      lift: 2)
    m.more = [Side(turn: 1.3), Side(turn: 3)]
    m.weight = 16
    switch tool {
    case "dumbbells": m.kit = .dumbbell
    case "kettlebells": m.kit = .kettlebell
    case "barbell":
      for i in [0, 1] {
        var p = i == 0 ? a : b
        p.arm = onBack
        p.right = []
        p.side = i == 0 ? 24 : -24
        p.fist = 1
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.kit = .barbell
      m.weight = 30
      m.stay = 0.1
    case "cable", "band":
      let (parts, end) = tool == "band" ? Room.post(left: 7, y: -7) : Room.tower(left: 7, y: -7)
      m.parts = parts + Room.held("one", to: end, band: tool == "band")
    case "plate": return nil
    default:
      for i in [0, 1] {
        var p = a
        p.arm = behindHead
        p.fist = 0
        p.right = []
        p.side = i == 0 ? 24 : -24
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.stay = 0.1
    }
    return m
  }
  /// The end of a bar swung from hip to hip, the other end on the floor ahead.
  static func landmineTurn(_ w: inout Words) -> Move? {
    let pose = { (side: Float) -> Pose in
      var p = Pose()
      p.hips.y = -0.6
      p.foot = V3(2.2, -7.46, 0)
      p.knee = V3(0.3, 0, 1)
      p.twist = side * 26
      p.yaw = side * 14
      let hand = V3(side * 2.3, side == 0 ? 6 : 2.4, side == 0 ? 3.7 : 3)
      let grip = V3(side * 0.35, side == 0 ? 0.6 : -0.1, 1)
      p.arm = .at(hand + V3(0.45, 0, 0), elbow: V3(1, -0.7, 0), grip: grip, palm: V3(-1, 0, 0))
      p.other {
        $0.arm = .at(
          V3(-hand.x + 0.45, hand.y, hand.z), elbow: V3(1, -0.7, 0), grip: V3(-grip.x, grip.y, 1),
          palm: V3(-1, 0, 0))
      }
      return p
    }
    var m = Move(
      name: "", from: pose(1), to: pose(-1), main: ["obliques", "abs"], helps: ["deltoids"],
      turn: 0.6, lower: 1.4, lift: 1.4)
    m.keys = [(0.5, pose(0))]
    m.kit = .landmine
    m.weight = 30
    m.stay = 0.1
    m.more = [Side(turn: 1.5), Side(turn: 0)]
    return m
  }
}

extension Pose {
  func withSide(_ side: Float) -> Pose {
    var p = self
    p.side = side
    return p
  }
  /// The right side written out, the same as the left.
  func withOther() -> Pose {
    var p = self
    p.other { _ in }
    return p
  }
}
extension Room {
  /// Two bars at the height of the hips to hold oneself up on.
  static let dips: [Part] = [
    Part(
      form: .stick(Grip.radius, to: .room, V3(2.75, 1.5, 2.6)), at: V3(2.75, 1.5, -2.6),
      look: .steel, pair: true),
    beam(V3(2.75, 1.5, -2.6), V3(2.75, low, -2.6), 0.3, pair: true),
    beam(V3(2.75, 1.5, 2.6), V3(2.75, low, 2.6), 0.3, pair: true),
    beam(V3(2.75, low, -3.4), V3(2.75, low, 3.4), pair: true),
    beam(V3(-2.75, low, -3.4), V3(2.75, low, -3.4)),
  ]
  /// A bench across, for sitting on its long side.
  static let sideBench: [Part] = [
    Part(form: .box(V3(9, 0.7, 3)), at: V3(0, -4.15, -1)),
    beam(V3(3.6, -4.4, -1), V3(3.6, low, -1), 0.44, pair: true),
    beam(V3(3.6, low, -2.4), V3(3.6, low, 0.4), pair: true),
  ]
}
