import simd

/// Squatting, stepping, hinging and everything else the legs do.
extension Patterns {
  static let lower: [String: Make] = [
    "squat": squat, "lunge": lunge, "sidelunge": sideLunge, "curtsy": curtsy, "stepup": stepUp,
    "hinge": hinge, "singlehinge": singleHinge, "swing": swing, "pullthrough": pullThrough,
    "bridge": bridge, "thrust": thrust, "legback": legBack, "legout": legOut,
    "clamshell": clamshell,
    "calf": calf, "shin": shin, "nordic": nordic, "slide": slide, "walk": walk,
  ]

  // MARK: What is carried

  struct Load {
    var top = Arm.loose, low = Arm.loose
    var kit = Kit.none, kilos = 0.0, share: Float = 0
    var parts: [Part] = []

    func on(_ m: inout Move) {
      m.from.arm = top
      m.to.arm = low
      m.kit = kit
      m.weight = kilos
      m.parts += parts
      if kit == .none, parts.isEmpty { (m.from.fist, m.to.fist) = (0.3, 0.3) }
    }
  }
  /// The hands hang straight down, whatever the body does.
  static let hanging = Arm(
    upper: V3(0.24, -1, 0), fore: V3(0.12, -1, 0.1), elbow: V3(0.3, 0, -1), grip: V3(0, -1, 0),
    palm: V3(-1, 0, 0))
  /// A bar over the back of the shoulders, in front of them, or held straight up.
  static let onBack = Arm.near(
    V3(3, 6.49, -0.67), elbow: V3(0.35, -1, -0.5), grip: V3(0, 1, -0.2), palm: V3(0, 0.1, 1),
    along: Arm.across)
  static let inFront = Arm.near(
    V3(3.4, 6.05, 1.85), elbow: V3(0.3, -1, 0.8), grip: V3(0, 0.7, -0.7), palm: V3(0, 0.7, 0.7),
    along: Arm.across)
  static let atChest = Arm.near(
    V3(0.6, 5.3, 2.4), elbow: V3(0.6, -1, 0), grip: V3(0, 1, 0), palm: V3(-1, 0, 0))
  static let overHead: Arm = {
    var arm = Arm(
      upper: V3(0.5, 1, 0), fore: V3(0.2, 1, 0), elbow: V3(1, 0, 0), grip: V3(0, 1, 0),
      palm: V3(0, 0, 1), along: Arm.across)
    arm.wide = 3.9
    return arm
  }()
  /// Straight ahead, as a balance to the hips.
  static let ahead = Arm(
    upper: V3(0.02, 0, 1), fore: V3(-0.06, 0.03, 1), elbow: V3(0.6, -1, 0), grip: V3(0, 0, 1),
    palm: V3(-0.4, -1, 0))

  static func load(_ w: inout Words, reach: Bool = false) -> Load {
    var l = Load()
    let tool = w.one(
      of: [
        "barbell", "smith", "dumbbells", "kettlebells", "goblet", "bell", "plate", "ball", "trap",
        "band", "landmine",
      ], or: "")
    let how = w.one(of: ["front", "overhead", "sides", "one"], or: "")
    if tool.isEmpty {
      if reach { l.low = ahead }
      return l
    }
    l.kit = kit(tool)
    l.kilos = kilos(l.kit, 1.2)
    l.share = 0.5
    switch tool {
    case "barbell", "smith":
      let arm = how == "front" ? inFront : how == "overhead" ? overHead : onBack
      (l.top, l.low) = (arm, arm)
      l.kilos = how == "front" ? 60 : how == "overhead" ? 40 : 80
    case "goblet", "bell", "plate", "ball", "landmine":
      (l.top, l.low) = (atChest, atChest)
      l.share = 0.2
    case "trap":
      l.kit = .trap
      l.kilos = 100
      l.top = hanging
      l.top.wide = 3.2
      l.top.along = V3(0, 0, 1)
      l.low = l.top
    case "band":
      let arm = Arm.near(
        V3(3.6, 6.2, 2.4), elbow: V3(0.5, -1, 0.3), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
      (l.top, l.low, l.parts, l.share) = (arm, arm, underfoot(1.2), 0.2)
    default:
      l.share = 0.35
      switch how {
      case "front":
        let arm =
          tool == "kettlebells"
          ? Arm.near(
            V3(1.75, 6.05, 1.75), elbow: V3(0.45, -1, 0.35), grip: V3(-0.1, 1, 0),
            palm: V3(-1, 0, 0.35))
          : Arm.near(
            V3(2.45, 6.9, 2.15), elbow: V3(0.4, -1, 0.5), grip: V3(0, 1, 0), palm: V3(-1, 0, 0))
        (l.top, l.low) = (arm, arm)
      case "overhead":
        var arm = overHead
        (arm.palm, arm.along, arm.wide) = (V3(-1, 0, 0), nil, nil)
        arm.upper.x = 0.25
        (l.top, l.low) = (arm, arm)
        l.kilos = 10
      default:
        (l.top, l.low) = (hanging, hanging)
        (l.low.upper.x, l.low.fore) = (0.28, V3(0.17, -1, 0.16))
      }
    }
    if how == "one" { l.kit = tool == "kettlebells" ? .kettlebell : .dumbbell }
    return l
  }
  /// The other hand hangs empty.
  static func alone(_ m: inout Move, rest: Arm = .loose) {
    for i in [0, 1] {
      let change = { (p: inout Pose) in
        p.other {
          $0.arm = rest
          $0.fist = 0.25
        }
      }
      if i == 0 { change(&m.from) } else { change(&m.to) }
    }
  }
  /// Up on the ball of the foot, which stays where it is. Zero is flat.
  static func step(_ x: Float, _ z: Float, tip: Float = 0, y: Float = 0) -> (V3, Float, Float) {
    let ball = V3(x - 0.285, -7.842 + y, z + 1.426)
    let ankle = ball - about(V3(1, 0, 0), tip).act(V3(-0.285, -0.382, 1.426))
    return (ankle, tip, -tip)
  }
  private static let legs = [
    Side(turn: 1.5), Side(turn: 0.1, close: ["shinL", "shinR", "footL", "footR"], air: 1.9),
  ]

  // MARK: Squats

  static func squat(_ w: inout Words) -> Move? {
    let stance = w.one(of: ["sumo", "narrow", "wide"], or: "")
    let deep = w.one(of: ["deep", "half"], or: "")
    let how = w.one(of: ["box", "wall", "pistol", "sissy", "heels", "straps"], or: "")
    let single = w.has("one")
    let hands = w.one(of: ["prisoner"], or: "")
    let smith = w.has("smith")
    var l = smith ? Load() : load(&w, reach: how != "wall")
    if smith {
      var words = Words(w.has("front") ? "barbell front" : "barbell")
      l = load(&words)
    }
    if hands == "prisoner" {
      let arm = Arm.near(
        V3(2, 7.7, -0.75), elbow: V3(1, 0, 0), grip: V3(-0.8, 0.3, -0.3), palm: V3(0, 0, 1))
      (l.top, l.low) = (arm, arm)
    }
    let upright = l.kit != .barbell || l.top.hand?.z ?? 1 > 0
    var (top, low) = (Pose(), Pose())
    top.foot = V3(stance == "narrow" ? 1.15 : stance.isEmpty ? 2.1 : 3.2, -7.46, 0)
    top.knee = V3(stance == "narrow" ? 0.12 : stance.isEmpty ? 0.45 : 0.95, 0, 1)
    if l.kit == .trap { (top.foot.x, top.knee.x) = (1.6, 0.15) }
    top.out = stance.isEmpty ? 12 : stance == "narrow" ? 3 : 32
    top.hips.y = stance == "sumo" || stance == "wide" ? -0.35 : -0.14
    (low.foot, low.knee, low.out) = (top.foot, top.knee, top.out)
    top.lean = 4
    low.lean = upright ? 27 : 42
    low.hips.y = deep == "deep" ? -5.5 : deep == "half" ? -2.6 : -4.6
    low.bend = -4
    low.head = upright ? -12 : -22
    if l.top.wide != nil || (l.kit == .dumbbells && l.top.upper.y > 0) {
      (low.lean, low.bend, low.head) = (22, 0, -10)
    }
    (top.load, low.load) = (l.share, l.share)
    switch how {
    case "heels":
      (top.foot, top.toe, top.ball) = (V3(1.4, -6.95, 0), 20, 0)
      (low.foot, low.toe, low.ball) = (top.foot, 20, 0)
      (top.load, low.load) = (nil, nil)
      (low.lean, low.hips.y, low.hips.z) = (16, -4.9, -0.7)
      (top.hips.z, top.hips.y) = (0.4, 0.2)
      (top.knee, low.knee) = (V3(0.2, 0, 1), V3(0.2, 0, 1))
      l.parts.append(Part(form: .box(V3(6, 0.5, 2)), at: V3(0, -7.93, -0.85), look: .frame))
    case "pistol":
      for i in [0, 1] {
        var p = i == 0 ? top : low
        p.foot = V3(0.75, -7.46, 0)
        p.knee = V3(0.12, 0, 1)
        p.out = 4
        p.leg = nil
        p.other {
          $0.leg = Leg(
            flex: i == 0 ? 34 : 122, out: i == 0 ? 2 : -4, knee: i == 0 ? 40 : 8, ankle: -10)
        }
        if i == 0 { top = p } else { low = p }
      }
      (low.lean, low.bend, low.hips.y) = (34, 12, single || deep == "half" ? -3.8 : -5.7)
    default: break
    }
    var m = Move(
      name: "", from: top, to: low, main: ["quadriceps", "gluteal"],
      helps: stance == "sumo"
        ? ["adductors", "hamstring"] : ["hamstring", "adductors", "lower-back"],
      turn: 0.9)
    m.more = legs
    if how == "pistol" {
      if ![Kit.none, .goblet, .bell].contains(l.kit) { return nil }
      // The free leg is lifted before the hips are low.
      var half = top
      half.hips.y = -1.6
      (half.lean, half.bend) = (16, 6)
      half.right[0].leg = Leg(flex: 92, out: -2, knee: 24, ankle: -10)
      half.arm = l.kit == .none ? ahead : l.top
      half.right[0].arm = half.arm
      half.right[0].fist = l.kit == .none ? half.fist : 1
      if l.kit != .none { half.fist = 1 }
      m.keys = [(0.36, half)]
    }
    if stance == "sumo" { m.main = ["quadriceps", "gluteal", "adductors"] }
    if how == "straps" {
      // Leaning back a little against two straps.
      for i in [0, 1] {
        var p = i == 0 ? top : low
        p.load = nil
        p.lean = i == 0 ? -4 : 12
        p.hips.z = i == 0 ? -0.9 : -3.6
        if i == 0 { m.from = p } else { m.to = p }
      }
      l.top = Arm.near(
        V3(1.2, 4.2, 3.6), elbow: V3(0.5, -1, -0.3), grip: V3(0, 0.3, 1), palm: V3(-1, 0, 0))
      l.low = Arm(
        upper: V3(0.02, 0.35, 1), fore: V3(-0.05, 0.4, 1), elbow: V3(0.6, -1, 0),
        grip: V3(0, 0.4, 1),
        palm: V3(-1, 0, 0))
      l.parts = Room.straps(6)
    }
    l.on(&m)
    if how == "pistol", l.kit != .none {
      l.low.hand = V3(0.6, 7.7, 4.3)
      m.to.arm = l.low
      copyArms(&m, l)
    }
    if l.kit == .none, !stance.isEmpty, hands.isEmpty { m.from.arm.upper.x += 0.3 }
    if smith {
      // The bar cannot leave its line, so the feet stand a little in front of it.
      let line: Float = l.top.hand!.z > 0 ? 0.9 : -1
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.load = nil
        let bar = p.arm.hand!
        p.lean = i == 0 ? 0 : 20
        p.hips.z = 0
        let at = point(p, bar)
        p.hips.z = line - at.z
        p.arm = l.top
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.parts += Room.guides(line)
    }
    if how == "box" {
      let rise: Float = l.kit == .dumbbells || (l.top.hand?.z ?? 0) > 1 ? 0.95 : 0
      m.to.hips.y = -5 + rise
      m.to.load = nil
      m.to.hips.z = -3.1
      m.to.lean = max(m.to.lean, 30)
      m.stay = 0.7
      m.parts.append(Room.box(V3(4.4, 2.55 + rise, 3.2), V3(0, 0, -3.9)))
    }
    if how == "wall" {
      for i in [0, 1] {
        var p = Pose()
        p.hips = V3(0, i == 0 ? -1.4 : -4.15, -3.6)
        p.foot = V3(1.5, -7.46, 0.65)
        p.knee = V3(0.2, 0, 1)
        p.arm = l.top
        p.fist = l.kit == .none ? 0.2 : 1
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.parts.append(
        Part(form: .box(V3(10, 17, 2.2)), at: V3(0, 0.3, -6.35), look: .frame))
      m.main = ["quadriceps"]
      m.helps = ["gluteal"]
    }
    if how == "sissy" {
      if ![Kit.none, .plate].contains(l.kit) { return nil }
      for i in [0, 1] {
        let (foot, toe, ball) = step(1.2, 0, tip: i == 0 ? 0 : 52)
        var p = Pose()
        (p.foot, p.toe, p.ball) = (foot, toe, ball)
        p.knee = V3(0.1, 0, 1)
        p.lean = i == 0 ? 0 : -44
        p.hips = i == 0 ? V3(0, -0.14, 0.1) : V3(0, -3.4, 0.5)
        p.head = i == 0 ? 0 : 14
        p.arm = i == 0 ? .loose : ahead
        p.fist = 0.3
        if l.kit != .none { (p.arm, p.fist) = (l.top, 1) }
        if i == 0 { m.from = p } else { m.to = p }
      }
      (m.main, m.helps) = (["quadriceps"], ["abs"])
    }
    return m
  }

  // MARK: Steps

  private static func split(_ lift: Bool, front: Float = 0) -> Pose {
    var p = Pose()
    p.foot = V3(1.3, -7.46, 3.7)
    p.knee = V3(0.12, 0, 1)
    p.lean = lift ? 2 : 7
    p.hips = V3(0, lift ? -1.15 : -4.35, lift ? 0 : 0.2)
    p.other {
      ($0.foot, $0.toe, $0.ball) = step(1.3, -4.9, tip: lift ? 42 : 62)
      $0.knee = V3(0.05, -0.6, 1)
    }
    return p
  }
  static func lunge(_ w: inout Words) -> Move? {
    let way = w.one(of: ["split", "forward", "reverse", "bulgarian", "straps"], or: "split")
    let smith = w.has("smith")
    if smith, way == "forward" || way == "reverse" { return nil }
    var l: Load
    if smith {
      var words = Words("barbell")
      l = load(&words)
    } else {
      l = load(&w)
    }
    var m = Move(
      name: "", from: split(true), to: split(false), main: ["quadriceps", "gluteal"],
      helps: ["hamstring", "adductors"], turn: 1.05)
    m.more = [Side(turn: 1.55), Side(turn: 0.25)]
    switch way {
    case "forward", "reverse":
      // From standing: one foot leaves the floor on the way.
      let still: Float = way == "forward" ? -4.9 : 3.7
      var stand = Pose()
      stand.hips = V3(0, -0.14, still + 0.1)
      stand.foot = V3(1.3, -7.46, still)
      stand.knee = V3(0.1, 0, 1)
      stand.other { _ in }
      var on = stand
      on.hips = V3(0, -0.7, way == "forward" ? -3.1 : 2.4)
      on.lean = 4
      if way == "forward" {
        on.foot = V3(1.3, -6.35, 0.4)
        on.toe = -8
        on.other { ($0.foot, $0.toe, $0.ball) = step(1.3, still, tip: 14) }
      } else {
        on.other {
          $0.foot = V3(1.3, -6.2, 0)
          $0.toe = 35
          $0.ball = -10
        }
      }
      m.from = stand
      m.keys = [(0.38, on)]
      (m.lower, m.lift) = (1.8, 1.6)
    case "bulgarian":
      let bench = V3(0, -5.44, -5.45)
      for i in [0, 1] {
        var p = split(i == 0)
        p.foot = V3(1.3, -7.46, 2.4)
        p.hips = V3(0, i == 0 ? -0.75 : -3.9, i == 0 ? -0.1 : -0.7)
        p.lean = i == 0 ? 6 : 16
        p.other {
          $0.foot = V3(1.3, -4.1, -4.9)
          $0.toe = i == 0 ? 128 : 142
          $0.ball = 0
          $0.knee = V3(0.05, -1, 0.7)
        }
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.parts += [
        Part(form: .box(V3(8, 0.7, 2.4)), at: bench),
        Room.beam(bench + V3(3.2, -0.4, 0), V3(3.2, Room.low, bench.z), 0.44, pair: true),
        Room.beam(V3(3.2, Room.low, bench.z - 1.4), V3(3.2, Room.low, bench.z + 1.4), pair: true),
      ]
    default: break
    }
    l.on(&m)
    if smith {
      let line = point(m.to, l.top.hand!).z
      m.from.hips.z += line - point(m.from, l.top.hand!).z
      m.parts += Room.guides(line)
    }
    if way == "straps" { return nil }
    for i in m.keys.indices {
      m.keys[i].1.arm = l.top
      m.keys[i].1.fist = m.from.fist
      m.keys[i].1.other {
        $0.arm = l.top
        $0.fist = m.from.fist
      }
    }
    copyArms(&m, l)
    return m
  }
  /// The right side was made before the arms were known.
  static func copyArms(_ m: inout Move, _ l: Load) {
    let fist: Float = l.kit == .none && l.parts.isEmpty ? 0.3 : 1
    if !m.from.right.isEmpty { (m.from.right[0].arm, m.from.right[0].fist) = (l.top, fist) }
    if !m.to.right.isEmpty { (m.to.right[0].arm, m.to.right[0].fist) = (l.low, fist) }
  }

  static func sideLunge(_ w: inout Words) -> Move? {
    var l = load(&w, reach: true)
    if l.kit == .dumbbells || l.kit == .kettlebells {
      (l.low.upper, l.low.fore) = (V3(0.5, -1, 0.55), V3(0.38, -1, 0.5))
    }
    var stand = Pose()
    stand.hips = V3(-1.5, -0.14, 0.1)
    stand.foot = V3(-0.4, -7.46, 0)
    stand.knee = V3(0.1, 0, 1)
    stand.other { $0.foot = V3(2.6, -7.46, 0) }
    var low = stand
    low.hips = V3(3, -3.6, -1.7)
    low.lean = 34
    low.head = -14
    low.foot = V3(4.7, -7.46, 0)
    low.knee = V3(0.45, 0, 1)
    low.out = 12
    low.other {
      $0.foot = V3(2.6, -7.46, 0)
      $0.out = 0
      $0.knee = V3(0.4, 0, 1)
    }
    var on = stand
    on.hips = V3(0, -0.9, -0.3)
    on.foot = V3(2.4, -6.8, 0)
    on.lean = 8
    var m = Move(
      name: "", from: stand, to: low, main: ["quadriceps", "gluteal", "adductors"],
      helps: ["hamstring"], turn: 0.4)
    m.keys = [(0.4, on)]
    m.more = [Side(turn: 1.5)]
    l.on(&m)
    m.keys[0].1.arm = l.top
    m.keys[0].1.fist = m.from.fist
    m.keys[0].1.other {
      $0.foot = V3(2.6, -7.46, 0)
      $0.arm = l.top
      $0.fist = m.from.fist
    }
    copyArms(&m, l)
    if l.kit == .dumbbells || l.kit == .kettlebells {
      // One on each side of the bent leg.
      m.to.right[0].arm.upper = V3(0, -1, 0.55)
      m.to.right[0].arm.fore = V3(-0.05, -1, 0.5)
    }
    (m.lower, m.lift) = (1.8, 1.6)
    return m
  }
  static func curtsy(_ w: inout Words) -> Move? {
    let l = load(&w)
    var stand = Pose()
    stand.hips.y = -0.14
    stand.foot = V3(1.3, -7.46, 0)
    stand.knee = V3(0.1, 0, 1)
    stand.other { _ in }
    var low = stand
    let light = l.kit == .none || l.kit == .goblet
    low.hips = V3(0.7, light ? -3.9 : -3.5, -1.2)
    low.lean = 16
    low.head = -8
    low.out = 8
    low.other {
      ($0.foot, $0.toe, $0.ball) = step(light ? -3.4 : -3, -5.6, tip: 58)
      $0.knee = V3(-0.3, -0.6, 1)
      $0.out = -12
    }
    var on = stand
    on.hips = V3(0.4, -0.9, 0)
    on.other {
      $0.foot = V3(0.4, -6.3, -2.4)
      $0.toe = 35
    }
    var m = Move(
      name: "", from: stand, to: low, main: ["gluteal", "quadriceps"],
      helps: ["adductors", "hamstring"], turn: 0.6)
    m.more = [Side(turn: 1.55), Side(turn: 2.6)]
    l.on(&m)
    on.arm = l.top
    on.fist = m.from.fist
    on.other {
      $0.arm = l.top
      $0.fist = m.from.fist
    }
    m.keys = [(0.4, on)]
    copyArms(&m, l)
    (m.lower, m.lift) = (1.8, 1.6)
    return m
  }
  static func stepUp(_ w: inout Words) -> Move? {
    let knee = w.has("knee")
    let high = w.has("high")
    let l = load(&w)
    let rise: Float = high ? 4.4 : 3.2
    var low = Pose()
    low.hips = V3(0, -0.45, -0.6)
    low.lean = 14
    low.foot = V3(1.2, -7.46 + rise, 2.6)
    low.knee = V3(0.1, 0, 1)
    low.other {
      ($0.foot, $0.toe, $0.ball) = step(1.2, -1.6, tip: 12)
    }
    var top = low
    top.hips = V3(0.35, rise - 0.16, 2.75)
    top.lean = 2
    top.other {
      if knee {
        $0.foot = V3(1.1, -2.2 + rise - 1.2, 5)
        $0.toe = 12
        $0.ball = 0
      } else {
        $0.foot = V3(1.4, -7.2 + rise, 2.2)
        $0.toe = 6
        $0.ball = 0
      }
    }
    var on = low
    on.hips = V3(0.25, rise * 0.45, 1.7)
    on.lean = 16
    on.other {
      $0.foot = V3(1.3, -6.8 + rise * 0.6, -1.7)
      $0.toe = 45
      $0.ball = 0
      $0.knee = V3(0.1, -0.2, 1)
    }
    var m = Move(
      name: "", from: low, to: top, main: ["quadriceps", "gluteal"],
      helps: ["hamstring", "calves"],
      turn: 1.05, lower: 1.6, lift: 2)
    m.more = [Side(turn: 1.55), Side(turn: 0.25)]
    m.parts = [Room.box(V3(5.4, rise, 3.6), V3(0, 0, 3.4))]
    l.on(&m)
    on.arm = l.top
    on.fist = m.from.fist
    on.other {
      $0.arm = l.top
      $0.fist = m.from.fist
    }
    var over = on
    over.hips = V3(0.3, rise * 0.8 - 0.1, 2.4)
    over.lean = 8
    over.right[0].foot = V3(1.3, -6.1 + rise, 0.7)
    over.right[0].toe = 25
    m.keys = [(0.5, on), (0.78, over)]
    copyArms(&m, l)
    return m
  }

  // MARK: Hinges

  static func hinge(_ w: inout Words) -> Move? {
    let way = w.one(of: ["floor", "sumo", "stiff", "morning", "rack", "stagger"], or: "rdl")
    let tool = w.one(
      of: ["barbell", "dumbbells", "kettlebells", "bell", "trap", "smith", "band", "cable"], or: "")
    var (top, low) = (Pose(), Pose())
    top.lean = 2
    top.hips.y = -0.12
    top.foot = V3(1.5, -7.46, 0)
    top.knee = V3(0.2, 0, 1)
    low.foot = top.foot
    low.knee = top.knee
    low.lean = 72
    low.hips.y = -0.8
    low.head = -20
    let sumo = way == "sumo"
    var arm = Arm(
      upper: V3(0.1, -1, 0.08), fore: V3(0.04, -1, 0.34), elbow: V3(0.3, 0, -1),
      grip: V3(0, -1, 0), palm: V3(0, 0, -1), along: Arm.across)
    var down = arm
    (down.upper, down.fore) = (V3(0.1, -1, -0.2), V3(0.04, -1, -0.16))
    switch tool {
    case "barbell", "smith", "band":
      (arm.wide, down.wide) = (sumo ? 1.5 : 2.75, sumo ? 1.5 : 2.75)
    case "dumbbells", "kettlebells":
      arm = hanging
      arm.fore = V3(0.12, -1, 0.14)
      down = arm
      if tool == "dumbbells", way != "floor" {
        (arm.palm, arm.along, arm.wide) = (V3(0, 0, -1), Arm.across, 2.1)
        arm.fore = V3(0.04, -1, 0.42)
        down = arm
        (down.upper, down.fore) = (V3(0.1, -1, -0.16), V3(0.04, -1, -0.1))
      }
    case "bell", "cable":
      (arm.palm, arm.along) = (V3(-1, 0, 0), nil)
      (arm.upper, arm.fore) = (V3(-0.02, -1, 0.18), V3(-0.22, -1, tool == "cable" ? 0.55 : 0.42))
      down = arm
      (down.upper, down.fore) = (V3(-0.05, -1, -0.05), V3(-0.2, -1, 0))
    case "trap":
      arm = hanging
      (arm.wide, arm.along) = (3.2, V3(0, 0, 1))
      down = arm
    default:
      // Nothing in the hands: arms folded over the chest.
      arm = crossed
      down = crossed
    }
    let share: Float = tool.isEmpty ? 0 : tool == "bell" ? 0.25 : 0.5
    (top.load, low.load) = (share, share)
    if way == "floor" || sumo || way == "rack" || tool == "trap" {
      // The bar starts on the floor: hips low, back flat.
      let deep: Float = way == "rack" ? -1.6 : tool == "trap" ? -3.6 : sumo ? -3.75 : -3
      low.lean = way == "rack" ? 48 : tool == "trap" ? 44 : sumo ? 50 : 62
      low.hips.y = deep
      if tool == "bell" { low.hips.y += sumo ? 0.4 : -0.3 }
      down.elbow = V3(0.3, 0, -1)
      if tool.isEmpty { (arm, down) = (.loose, hanging) }
      if tool == "dumbbells" || tool == "kettlebells" {
        low.hips.y = tool == "dumbbells" ? -3.1 : -2.6
        low.lean = 58
      }
      (down.upper, down.fore) =
        tool == "trap"
        ? (hanging.upper, hanging.fore)
        : (V3(down.upper.x, -1, -0.02), V3(down.fore.x, -1, tool == "cable" ? 0.8 : 0.3))
    }
    if sumo {
      top.foot = V3(3.3, -7.46, 0)
      top.knee = V3(0.95, 0, 0.8)
      top.out = 38
      top.hips.y = -0.42
      (low.foot, low.knee, low.out) = (top.foot, top.knee, top.out)
    }
    if way == "stiff" { (low.lean, low.hips.y) = (80, -0.5) }
    if way == "stagger" {
      top.other { ($0.foot, $0.toe, $0.ball) = step(1.7, -2.2, tip: 32) }
      low.other { ($0.foot, $0.toe, $0.ball) = step(1.7, -2.2, tip: 32) }
      (low.hips.y, top.hips.y) = (-1, -0.35)
      if !tool.isEmpty { (arm.upper.z, arm.fore.z) = (0.34, 0.66) }
    }
    if way == "morning" {
      if tool.isEmpty == false { (arm, down) = (onBack, onBack) }
      if tool == "dumbbells" || tool == "band" { return nil }
      (low.lean, low.hips.y) = (68, -0.8)
    }
    var m = Move(
      name: "", from: top, to: low, main: ["hamstring", "gluteal"],
      helps: ["lower-back", "trapezius", "forearm"], turn: 1)
    m.more = [Side(turn: 1.55), Side(turn: 2.6)]
    if way == "floor" || sumo { m.main = ["gluteal", "hamstring", "quadriceps"] }
    if sumo { m.helps = ["adductors", "lower-back", "trapezius"] }
    if way == "morning" || tool.isEmpty { m.helps = ["lower-back"] }
    m.kit = tool == "trap" ? .trap : kit(tool == "smith" ? "barbell" : tool)
    m.weight = tool == "barbell" ? (way == "morning" ? 40 : 100) : tool == "trap" ? 120 : 20
    var l = Load()
    (l.top, l.low, l.kit) = (arm, down, m.kit)
    if tool == "band" || tool == "cable" {
      (m.kit, l.kit) = (.none, .none)
      if tool == "band" {
        l.parts = [
          Part(
            form: .stick(0.09, to: .joint("foot"), V3(0.8, -0.6, 0.6)), on: .hand, at: .zero,
            look: .band, pair: true),
          Room.handles,
        ]
      } else {
        let (parts, end) = Room.tower(ahead: 8, y: -7)
        l.parts = parts + Room.held("close", to: end)
      }
    }
    (m.from.arm, m.to.arm) = (arm, down)
    m.parts += l.parts
    if tool == "smith" {
      guard way == "rdl" || way == "stiff" else { return nil }
      // The bar cannot leave its line, so the hips go back behind it.
      let line: Float = 1.5
      (m.from.load, m.to.load) = (nil, nil)
      m.to.hips.z = way == "stiff" ? -1.7 : -2.7
      m.from.arm.hand = V3(2.75, -0.3, line)
      m.to.arm.hand = V3(2.75, way == "stiff" ? -4.2 : -3.9, line)
      var half = m.from
      half.lean = (m.from.lean + m.to.lean) / 2
      half.hips = (m.from.hips + m.to.hips) / 2
      half.head = -10
      half.arm.hand!.y = -1.7
      m.keys = [(0.5, half)]
      m.parts += Room.guides(line)
    }
    if tool.isEmpty { (m.from.fist, m.to.fist) = (0.2, 0.2) }
    copyArms(&m, l)
    return m
  }
  /// Folded over the chest, each hand at the other shoulder.
  static let crossed = Arm.near(
    V3(-1.3, 5.35, 1.75), elbow: V3(0.5, -1, 0.5), grip: V3(-0.9, 0.45, 0), palm: V3(0, 0, -1))

  /// On the left leg, while the right one goes back as the chest comes down.
  static func singleHinge(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["barbell", "dumbbells", "kettlebells", "bell"], or: "")
    let single = w.has("one")
    var (top, low) = (Pose(), Pose())
    top.lean = 4
    top.hips.y = -0.2
    top.foot = V3(0.7, -7.46, 0)
    top.knee = V3(0.1, 0, 1)
    low.foot = top.foot
    low.knee = top.knee
    (low.lean, low.hips.y, low.head) = (72, tool.isEmpty ? -0.4 : -0.6, -18)
    (top.load, low.load) = (0.2, 0.2)
    var arm = hanging
    if tool == "barbell" {
      arm = Arm(
        upper: V3(0.1, -1, 0.08), fore: V3(0.04, -1, 0.34), elbow: V3(0.3, 0, -1),
        grip: V3(0, -1, 0), palm: V3(0, 0, -1), along: Arm.across)
      arm.wide = 2.75
    } else if tool == "bell" {
      arm.upper = V3(-0.03, -1, 0.1)
      arm.fore = V3(-0.2, -1, 0.3)
    }
    var down = arm
    if tool == "barbell" { (down.upper, down.fore) = (V3(0.1, -1, -0.1), V3(0.04, -1, -0.05)) }
    if tool.isEmpty {
      down = Arm(
        upper: V3(0.2, -1, 0.1), fore: V3(0.05, -1, 0.2), elbow: V3(0.3, 0, -1),
        grip: V3(0, -1, 0.2), palm: V3(-1, 0, 0))
    }
    (top.arm, low.arm) = (arm, down)
    if tool.isEmpty { (top.fist, low.fist) = (0.25, 0.25) }
    top.other { $0.leg = Leg(flex: 16, out: 0, knee: 54, ankle: -12) }
    low.other { $0.leg = Leg(flex: -4, out: 0, knee: 6, ankle: 14) }
    var m = Move(
      name: "", from: top, to: low, main: ["hamstring", "gluteal"], helps: ["lower-back"], turn: 1)
    m.more = [Side(turn: 1.6), Side(turn: 2.6)]
    m.kit = kit(tool)
    m.weight = tool == "barbell" ? 40 : 16
    if single {
      m.kit = tool == "kettlebells" ? .kettlebell : .dumbbell
      alone(&m)
    }
    return m
  }
  static func swing(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["bell", "goblet"], or: "bell")
    var (low, top) = (Pose(), Pose())
    low.lean = 62
    low.hips.y = -1.5
    low.head = -16
    low.foot = V3(2.9, -7.46, 0)
    low.knee = V3(0.7, 0, 1)
    low.out = 22
    (top.foot, top.knee, top.out) = (low.foot, low.knee, low.out)
    top.hips = V3(0, -0.2, 0.2)
    top.lean = -3
    (low.load, top.load) = (0.05, 0.05)
    low.arm = Arm(
      upper: V3(-0.16, -1, -0.42), fore: V3(-0.2, -0.75, -0.75), elbow: V3(0.6, 0.3, 0.6),
      grip: V3(0, -0.7, -0.7), palm: V3(-1, 0, 0))
    top.arm = Arm(
      upper: V3(-0.16, -0.12, 1), fore: V3(-0.24, 0, 1), elbow: V3(0.6, -1, 0), grip: V3(0, 0, 1),
      palm: V3(-1, 0, 0))
    var m = Move(
      name: "", from: low, to: top, main: ["gluteal", "hamstring"],
      helps: ["lower-back", "abs", "deltoids"], turn: 1.1)
    m.kit = kit(tool)
    m.weight = 16
    (m.lower, m.lift, m.stay) = (0.75, 0.85, 0.05)
    m.more = [Side(turn: 1.55), Side(turn: 0.3)]
    return m
  }
  static func pullThrough(_ w: inout Words) -> Move? {
    let band = w.has("band")
    var words = Words("bell")
    guard var m = swing(&words) else { return nil }
    (m.kit, m.weight) = (.none, 30)
    m.from.arm.fore = V3(-0.12, -1, -0.4)
    m.to.arm.upper = V3(-0.06, -1, 0.47)
    m.to.arm.fore = V3(-0.24, -1, 0.65)
    let (parts, end) = band ? Room.post(ahead: -9, y: -7) : Room.tower(ahead: -9, y: -7)
    m.parts = parts + Room.rope(to: end)
    (m.lower, m.lift, m.stay) = (1.4, 2, 0.4)
    m.helps = ["lower-back"]
    return m
  }

  // MARK: Hips from the floor

  static func bridge(_ w: inout Words) -> Move? {
    let way = w.one(of: ["one", "frog", "high", "march"], or: "")
    let tool = w.one(of: ["barbell", "band"], or: "")
    var low = onBack(knees: true)
    low.lean = -90
    low.rests = nil
    low.hips = V3(0, -7.05, -0.2)
    low.arm = Arm(
      upper: V3(0.5, -0.12, 1), fore: V3(0.12, -0.1, 1), elbow: V3(1, 0, 0), grip: V3(0, 0, 1),
      palm: V3(0, -1, 0))
    low.fist = 0
    if way == "frog" { low.arm.upper = V3(1, -0.12, 0.8) }
    var top = low
    top.lean = -121
    top.hips = V3(0, -5.55, 0.2)
    top.head = 28
    if way == "frog" {
      for i in [0, 1] {
        var p = i == 0 ? low : top
        p.foot = V3(0.9, -7.3, 4.2)
        p.knee = V3(1, 0.3, 0.1)
        p.out = 50
        if i == 0 { low = p } else { top = p }
      }
    }
    var m = Move(
      name: "", from: low, to: top, main: ["gluteal"], helps: ["hamstring", "abs"], turn: 0.95,
      lower: 1.3, lift: 2.1)
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    m.parts = [Room.mat(-9, 7)]
    if way == "one" {
      for i in [0, 1] {
        var p = i == 0 ? low : top
        p.other { $0.leg = Leg(flex: i == 0 ? 36 : 4, out: 2, knee: 6, ankle: 5) }
        if i == 0 { m.from = p } else { m.to = p }
      }
    }
    if way == "high" {
      m.parts.append(Room.box(V3(5, 2.6, 3), V3(0, 0, 6)))
      m.from.foot = V3(1.4, -4.86, 5.2)
      m.to.foot = m.from.foot
      m.to.lean = -128
      m.to.hips.y = -4.6
    }
    if way == "march" { return nil }
    if tool == "barbell" {
      let hold = { (lean: Float, at: V3) -> Arm in
        let turn = about(V3(1, 0, 0), lean)
        var arm = Arm.at(
          at, elbow: V3(1, -0.2, -0.6), grip: turn.act(V3(0, -1, 0.1)),
          palm: turn.act(V3(0, -0.1, -1)),
          onChest: true, along: Arm.across)
        arm.near = false
        return arm
      }
      m.kit = .barbell
      m.weight = 60
      m.carries = true
      m.from.arm = hold(-90, V3(3.7, 1.5, 1.6))
      m.to.arm = hold(-121, V3(3.7, 1, 1.32))
      (m.from.fist, m.to.fist) = (1, 1)
    }
    if tool == "band" {
      m.parts += loop
    }
    return m
  }
  /// The shoulders on a bench, and the hips go down and up.
  static func thrust(_ w: inout Words) -> Move? {
    let single = w.has("one")
    let tool = w.one(of: ["barbell"], or: "")
    guard var m = Move.all.first(where: { $0.name == "Hip thrust" }) else { return nil }
    if tool.isEmpty {
      m.kit = .none
      m.carries = false
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.arm = crossed
        p.fist = 0.2
        if i == 0 { m.from = p } else { m.to = p }
      }
    }
    if single {
      m.from.other { $0.leg = Leg(flex: 70, out: 2, knee: 60, ankle: 0) }
      m.to.other { $0.leg = Leg(flex: 62, out: 2, knee: 80, ankle: 0) }
      m.from.leg = nil
    }
    return m
  }

  // MARK: One leg in the air

  /// On hands and knees.
  static let allFours: Pose = {
    var p = Pose()
    p.lean = 80
    p.hips = V3(0, -4.36, 0.45)
    p.foot = V3(1.5, -7.67, -4.2)
    p.knee = V3(0.05, -1, 0.2)
    p.toe = 172
    p.fist = -1
    p.head = -14
    p.arm = .at(
      V3(1.9, Room.floor + 0.36, 5.1), elbow: V3(0.2, 0.2, -1), grip: V3(0, 0, 1),
      palm: V3(0, -1, 0))
    return p
  }()
  /// An elastic loop around both thighs, just above the knees.
  static let loop = [Float(1), -0.75].map { z in
    Part(
      form: .stick(0.13, to: .limb("thighR"), V3(0.4, -3, z)), on: .limb("thighL"),
      at: V3(-0.4, -3, z), look: .band)
  }
  static func legBack(_ w: inout Words) -> Move? {
    let place = w.one(of: ["fours", "cable", "band"], or: "fours")
    let bent = w.has("bent")
    if place == "fours" {
      var (low, top) = (allFours, allFours)
      low.other { $0.leg = nil }
      top.other { $0.leg = nil }
      low.leg = Leg(flex: 98, out: 0, knee: 116, ankle: 20)
      top.leg =
        bent ? Leg(flex: -8, out: 2, knee: 88, ankle: 0) : Leg(flex: -6, out: 0, knee: 6, ankle: 30)
      top.bend = -3
      top.reach = 0.4
      top.hips.y -= bent ? 0.14 : 0.2
      var m = Move(
        name: "", from: low, to: top, main: ["gluteal"], helps: ["hamstring"], turn: 2.1,
        lower: 1.2,
        lift: 1.9)
      m.more = [Side(turn: 1.55), Side(turn: 2.7)]
      m.parts = [Room.mat(-8, 8)]
      return m
    }
    var low = Pose()
    low.lean = 24
    low.hips = V3(-0.7, -0.25, -0.6)
    low.head = -12
    low.arm = .at(
      V3(1.6, 1.8, 5.2), elbow: V3(1, -0.6, 0), grip: V3(0, 0, 1), palm: V3(0, -1, 0),
      along: Arm.across)
    low.other {
      $0.foot = V3(1.4, -7.46, 0)
      $0.knee = V3(0.1, 0, 1)
      $0.leg = nil
    }
    low.leg = Leg(flex: 58, out: 0, knee: 82, ankle: -12)
    var top = low
    top.leg = Leg(flex: -14, out: 2, knee: 8, ankle: 8)
    top.lean = 30
    var m = Move(
      name: "", from: low, to: top, main: ["gluteal"], helps: ["hamstring"], turn: 2,
      lower: 1.2, lift: 2)
    m.more = [Side(turn: 1.55), Side(turn: 2.7)]
    let (parts, end) = place == "band" ? Room.post(ahead: 7, y: -7) : Room.tower(ahead: 7, y: -7)
    m.parts =
      parts + [
        Part(
          form: .stick(Grip.radius, to: .room, V3(-3, 1.8, 5.2)), at: V3(3, 1.8, 5.2), look: .frame),
        Room.beam(V3(3, 1.8, 5.2), V3(3, Room.low, 5.2), pair: true),
        Room.beam(V3(3, Room.low, 4), V3(3, Room.low, 6.4), pair: true),
        Part(
          form: .stick(place == "band" ? 0.09 : 0.05, to: .room, end), on: .joint("footL"),
          at: V3(0, 0.6, 0.3),
          look: place == "band" ? .band : .steel),
      ]
    m.weight = 15
    return m
  }
  /// The leg goes out to the side, or in over the middle.
  static func legOut(_ w: inout Words) -> Move? {
    let place = w.one(of: ["fours", "lying", "cable", "band"], or: "")
    let inward = w.has("in")
    if place == "fours" {
      var (low, top) = (allFours, allFours)
      let still = Leg(flex: 80, out: 0, knee: 90, ankle: 80)
      low.other { $0.leg = nil }
      top.other { $0.leg = nil }
      low.leg = still
      top.leg = Leg(flex: 86, out: 62, knee: 90, ankle: 40)
      var m = Move(
        name: "", from: low, to: top, main: ["gluteal"], helps: ["obliques"], turn: 2.4, lower: 1.2,
        lift: 1.8)
      m.more = [Side(turn: 3.1), Side(turn: 1.2)]
      m.parts = [Room.mat(-8, 8)]
      return m
    }
    if place == "lying" {
      var low = onSide
      var top = low
      low.leg = Leg(flex: 0, out: 1, knee: 3, ankle: 10)
      top.leg = Leg(flex: -4, out: 42, knee: 3, ankle: 10)
      low.other {
        $0.leg = Leg(flex: 26, out: 2, knee: 50, ankle: 20)
        $0.arm = underHead
        $0.fist = 0
      }
      top.other {
        $0.leg = Leg(flex: 26, out: 2, knee: 50, ankle: 20)
        $0.arm = underHead
        $0.fist = 0
      }
      var m = Move(
        name: "", from: low, to: top, main: ["gluteal"], helps: ["obliques"], turn: 0.6, lower: 1.2,
        lift: 1.8)
      m.more = [Side(turn: 1.5), Side(turn: -0.6)]
      m.parts = [Room.mat(-9, 9)]
      return m
    }
    var low = Pose()
    low.hips = V3(-0.7, -0.2, 0)
    low.other {
      $0.foot = V3(1.4, -7.46, 0.1)
      $0.arm = .loose
      $0.fist = 0.3
    }
    low.arm = Arm.near(
      V3(2.2, 1.9, 0.5), elbow: V3(1, 0.2, -0.6), grip: V3(-0.7, -0.4, 0.5),
      palm: V3(-0.6, -0.6, -0.3))
    low.arm = .loose
    low.arm.upper.x = 0.85
    low.fist = 0.3
    var top = low
    low.leg = Leg(flex: inward ? 6 : 24, out: inward ? 36 : -3, knee: inward ? 4 : 28, ankle: -10)
    top.leg = Leg(flex: inward ? 26 : -2, out: inward ? -5 : 40, knee: inward ? 26 : 4, ankle: -10)
    top.side = inward ? 0 : -6
    var m = Move(
      name: "", from: low, to: top, main: inward ? ["adductors"] : ["gluteal"],
      helps: inward ? [] : ["obliques"], turn: 0.25, lower: 1.2, lift: 1.9)
    m.more = [Side(turn: 1.2), Side(turn: 2.9)]
    if !place.isEmpty {
      let band = place == "band"
      let far: Float = inward ? 9 : -9
      let (parts, end) = band ? Room.post(left: far, y: -7) : Room.tower(left: far, y: -7)
      m.parts =
        shifted(parts, V3(0, 0, 2)) + [
          Part(
            form: .stick(band ? 0.09 : 0.05, to: .room, end + V3(0, 0, 2)), on: .joint("footL"),
            at: V3(0, 0.6, 0.3), look: band ? .band : .steel)
        ]
    }
    m.weight = 10
    return m
  }
  /// On the right side with the head behind.
  static let onSide: Pose = {
    var p = Pose()
    p.lean = -90
    p.roll = 88
    p.hips = V3(0, -7.2, 0)
    p.rests = (Room.floor, on: [""])
    p.head = 6
    p.side = 4
    p.arm = Arm.near(
      V3(-1.7, 4.4, 2.9), elbow: V3(1, -0.6, 0.3), grip: V3(0, 0.7, 0.7), palm: V3(-1, 0, 0))
    p.fist = 0
    return p
  }()
  static let underHead = Arm(
    upper: V3(0.5, -0.02, -1), fore: V3(0.1, 0.05, -1), elbow: V3(0, 0, 1), grip: V3(0, 0, -1),
    palm: V3(0, 1, 0))
  static func clamshell(_ w: inout Words) -> Move? {
    let band = w.has("band")
    var low = onSide
    low.leg = Leg(flex: 46, out: 2, knee: 88, ankle: 0)
    low.other {
      $0.leg = Leg(flex: 46, out: 2, knee: 88, ankle: 0)
      $0.arm = underHead
      $0.fist = 0
    }
    var top = low
    top.leg = Leg(flex: 42, out: 40, turn: 62, knee: 88, ankle: 0)
    var m = Move(
      name: "", from: low, to: top, main: ["gluteal"], helps: [], turn: 0.7, lower: 1.2, lift: 1.8)
    m.more = [Side(turn: 1.5), Side(turn: 0.2, tilt: 0.5)]
    m.parts = [Room.mat(-9, 7)]
    if band {
      m.parts += loop
    }
    return m
  }

  // MARK: Below the knee

  static func calf(_ w: inout Words) -> Move? {
    let single = w.has("one")
    let bent = w.has("bent")
    let floor = w.has("floor")
    let smith = w.has("smith")
    var words = Words("barbell")
    let l = smith ? load(&words) : load(&w)
    let rise: Float = floor ? 0 : 1.1
    let pose = { (tip: Float) -> Pose in
      var p = Pose()
      (p.foot, p.toe, p.ball) = step(1.3, 0, tip: tip, y: rise)
      p.knee = V3(0.1, 0, 1)
      p.hips = V3(0, p.foot.y + 7.46 - (bent ? 0.8 : 0.1), p.foot.z + 0.5)
      if bent {
        p.lean = 6
        p.hips.z = 0.2
      }
      if single {
        p.other {
          $0.leg = Leg(flex: 6, out: 0, knee: 62, ankle: 20)
        }
        p.hips.x = -1
        p.foot.x = 0.2
      }
      return p
    }
    var m = Move(
      name: "", from: pose(floor ? 0 : -18), to: pose(38), main: ["calves"], helps: [], turn: 2.3,
      lower: 1.2, lift: 2.2)
    m.more = [
      Side(turn: 1.55, close: ["shinL", "footL", "toeL"]),
      Side(turn: 2.8, close: ["shinL", "shinR", "footL", "footR"]),
    ]
    if !floor { m.parts.append(Room.box(V3(5.4, rise, 2), V3(0, 0, 1.75))) }
    l.on(&m)
    copyArms(&m, l)
    // It is seen from behind, so the posts stand in front.
    if smith { m.parts += Room.guides(point(m.to, onBack.hand!).z, back: 5) }
    return m
  }
  static func shin(_ w: inout Words) -> Move? {
    let l = load(&w)
    let pose = { (tip: Float) -> Pose in
      var p = Pose()
      p.lean = -5
      p.foot = V3(1.4, -7.46, 1.6)
      p.toe = tip
      p.hips = V3(0, -0.5, -0.9)
      p.knee = V3(0.1, 0, 1)
      return p
    }
    var m = Move(
      name: "", from: pose(0), to: pose(-24), main: ["tibialis"], helps: [], turn: 0.9, lower: 1.1,
      lift: 1.9)
    m.more = [Side(turn: 1.55, close: ["shinL", "footL", "toeL"])]
    l.on(&m)
    m.parts.append(Part(form: .box(V3(10, 17, 2.2)), at: V3(0, 0.3, -3.9), look: .frame))
    return m
  }
  /// Kneeling, and the whole body tips from the knees.
  static func nordic(_ w: inout Words) -> Move? {
    let back = w.has("back")
    let pose = { (lean: Float) -> Pose in
      var p = Pose.kneeling(knee: V3(1.2, -7.55, 0), lean: lean)
      p.arm =
        back
        ? ahead
        : Arm.near(
          V3(2, 5.4, 2.7), elbow: V3(0.8, -1, 0), grip: V3(0, 0.9, 0.4), palm: V3(0, -0.3, 1))
      p.fist = 0.05
      return p
    }
    var m = Move(
      name: "", from: pose(0), to: pose(back ? -38 : 56), main: [back ? "quadriceps" : "hamstring"],
      helps: back ? ["abs"] : ["gluteal", "calves"], turn: 1.2, lower: 2.6, lift: 1.8)
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    m.leans = V3(0, -7.55, 0)
    m.parts = [Room.mat(-7, 9)]
    if !back {
      m.parts += [
        Part(form: .roll(0.45, 5), at: V3(0, -6.45, -3.75)),
        Room.beam(V3(2.4, -6.45, -3.75), V3(2.4, Room.low, -3.75), pair: true),
        Room.beam(V3(2.4, Room.low, -5), V3(2.4, Room.low, -2.5), pair: true),
      ]
    }
    return m
  }
  /// On the back with the hips up, and the heels roll in and out.
  static func slide(_ w: inout Words) -> Move? {
    let ball = w.has("ball")
    let straps = w.has("straps")
    if straps { return nil }
    let pose = { (z: Float, lean: Float, hips: Float) -> Pose in
      var p = onBack(knees: true)
      p.rests = nil
      p.lean = lean
      p.hips = V3(0, hips, 0)
      p.head = 26
      if ball { p.rests = (Room.floor, on: [""]) }
      p.foot = V3(1.2, ball ? -2.05 : -7.35, z)
      p.toe = ball ? -40 : -24
      p.arm = Arm(
        upper: V3(0.6, -0.12, 1), fore: V3(0.2, -0.05, 1), elbow: V3(1, 0, 0), grip: V3(0.1, 0, 1),
        palm: V3(0, -1, 0))
      p.fist = 0
      return p
    }
    var m = Move(
      name: "", from: ball ? pose(7.6, -113, -5.5) : pose(8, -100, -6.7),
      to: ball ? pose(4.6, -128, -4.5) : pose(4.2, -122, -5.4), main: ["hamstring"],
      helps: ["gluteal", "calves"], turn: 1, lower: 1.6, lift: 2.2)
    m.more = [Side(turn: 1.55)]
    m.parts = [Room.mat(-9, 10)]
    if ball {
      m.parts.append(Part(form: .ball(2.75), on: .joint("foot"), at: V3(0, -3.4, 0), look: .pad))
    }
    return m
  }

  /// Walking with something heavy. The floor is imagined to move.
  static func walk(_ w: inout Words) -> Move? {
    var l = load(&w)
    let single = w.has("alone") || l.kit == .kettlebell || l.kit == .dumbbell
    if l.kit == .none { l.top = hanging }
    let pose = { () -> Pose in
      var p = Pose()
      p.hips.y = -0.4
      p.lean = 3
      p.foot = V3(1.1, -7.4, 2.4)
      p.toe = -14
      p.ball = 0
      p.knee = V3(0.08, 0, 1)
      p.arm = l.top
      p.twist = -4
      p.other {
        ($0.foot, $0.toe, $0.ball) = step(1.1, -3, tip: 30)
      }
      return p
    }
    var a = pose()
    a.fist = l.kit == .none ? 0.3 : 1
    a.right[0].fist = a.fist
    var m = Move(
      name: "", from: a, to: a.mirrored, main: ["forearm", "trapezius"],
      helps: ["abs", "obliques", "gluteal"], turn: 0.7, lower: 0.62, lift: 0.62)
    // The leg behind swings past the one that stands.
    let pass = { (left: Bool) -> Pose in
      var p = a
      p.hips.y = -0.12
      p.twist = 0
      p.foot = V3(1.1, -7.46, -0.2)
      p.toe = 0
      p.other {
        $0.foot = V3(1.1, -6.7, -0.9)
        $0.toe = 22
        $0.ball = 0
      }
      return left ? p : p.mirrored
    }
    m.keys = [(0.5, pass(true))]
    m.stay = 0
    m.loops = !single
    m.kit = l.kit
    m.weight = l.kit == .trap ? 100 : 24
    m.parts = l.parts
    m.more = [Side(turn: 1.55), Side(turn: 2.5)]
    if single {
      // A weight on one side only, so the side of the trunk holds the body up.
      (m.main, m.helps) = (["obliques", "abs"], ["forearm", "trapezius", "gluteal"])
      m.kit = m.kit == .kettlebells || m.kit == .kettlebell ? .kettlebell : .dumbbell
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.arm = hanging
        p.fist = 1
        p.right[0].arm = .loose
        p.right[0].fist = 0.3
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.keys[0].1.right[0].arm = .loose
      m.keys[0].1.right[0].fist = 0.3
      // The weight stays in the same hand on the next step.
      var next = pass(false)
      (next.arm, next.fist) = (m.keys[0].1.arm, 1)
      (next.right[0].arm, next.right[0].fist) = (.loose, 0.3)
      m.back = [(0.5, next)]
    }
    return m
  }
}
