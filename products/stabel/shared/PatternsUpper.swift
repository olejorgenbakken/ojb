import simd

/// Pushing, pulling and everything else the arms do.
extension Patterns {
  static let upper: [String: Make] = [
    "press": press, "overhead": overhead, "pushup": pushup, "dip": dip, "row": row,
    "bodyrow": bodyrow, "pulldown": pulldown, "pullup": pullup, "fly": fly, "curl": curl,
    "extension": extend, "pushdown": pushdown, "kickback": kickback, "raise": raise,
    "upright": upright, "shrug": shrug, "pullover": pullover, "rotate": rotate,
    "facepull": facepull,
  ]

  // MARK: Where the body is

  static func standing(lean: Float = 0, split: Bool = false) -> Base {
    var b = Base()
    b.pose.lean = lean
    b.pose.hips.y = -0.14
    b.pose.foot = V3(1.5, -7.46, 0.1)
    if split {
      b.pose.hips.y = -0.5
      b.pose.foot = V3(1.3, -7.46, 1.7)
      b.pose.other {
        $0.foot = V3(1.3, -6.95, -2)
        $0.toe = 24
        $0.ball = -22
      }
    }
    return b
  }
  /// Standing unless a word says something else.
  static func base(_ w: inout Words, lean: Float = 0) -> Base {
    var b = Base()
    switch w.one(
      of: [
        "flat", "incline", "high", "decline", "floor", "seated", "stool", "sit", "kneel", "half",
        "bent", "prone", "split", "bridge",
      ], or: "stand")
    {
    case "flat": return lying(0)
    case "incline": return lying(32)
    case "high": return lying(58)
    case "decline":
      b = lying(-14)
      b.pose.lean += 6
      b.pose.hips.y += 0.02
      b.pose.foot = V3(1.5, -5.4, 4.6)
      b.pose.knee = V3(0.2, 1, 0.3)
      b.parts = [
        Part(form: .roll(0.45, 4.4), at: V3(0, -4.48, 5.1)),
        Room.beam(V3(0, -4.48, 5.1), V3(0, -4.8, 1.6)),
      ]
    case "floor":
      b.pose = onBack(knees: true)
      b.parts = [Room.mat(-9, 6)]
      (b.turn, b.sides) = (0.8, [Side(turn: 1.4), Side(turn: .pi, tilt: 0.9, close: Side.arms)])
    case "bridge":
      b.pose = onBack(knees: true)
      b.pose.lean = -118
      b.pose.hips = V3(0, -6.55, -0.2)
      b.pose.head = 24
      b.parts = [Room.mat(-9, 6)]
      b.turn = 0.8
    case "seated":
      b.pose = Room.sitting(-8)
      b.pose.head = 4
      b.parts = Room.chair(back: -8, rise: 0.1)
    case "stool":
      b.pose = Room.sitting(lean)
      b.parts = Room.chair()
    case "sit":
      b.pose.lean = -4
      b.pose.rests = (Room.floor, on: ["hips", "thigh"])
      b.pose.hips = V3(0, -8.3, 0)
      b.pose.leg = Leg(flex: 90.5, out: 16, knee: 8)
      b.parts = [Room.mat(-4, 10)]
    case "kneel":
      b.pose = .kneeling(knee: V3(1.4, -7.55, 0), lean: lean)
      b.parts = [Room.mat(-7, 4)]
    case "half":
      b.pose = .kneeling(knee: V3(1.2, -7.55, 0), lean: lean)
      b.pose.other { _ in }
      b.pose.foot = V3(1.4, -7.46, 4.1)
      b.pose.knee = V3(0.15, 0.3, 1)
      b.pose.toe = 0
      b.parts = [Room.mat(-7, 6)]
    case "bent":
      b.pose.lean = 58
      b.pose.hips.y = -0.95
      b.pose.head = -18
      b.pose.foot = V3(1.6, -7.46, 0)
      b.pose.load = 0.2
      (b.turn, b.sides) = (1.1, [Side(turn: 1.55), Side(turn: 2.6)])
    case "prone": return onPad()
    case "split": return standing(lean: lean, split: true)
    default: return standing(lean: lean)
    }
    return b
  }
  static func lying(_ slope: Float) -> Base {
    var b = Base()
    b.pose = Move.lying(slope)
    if slope > 0 { b.pose.hips.y += 0.03 }
    if slope > 50 { b.pose.hips += V3(0, 0.12, 0.1) }
    b.bench = slope
    (b.turn, b.sides) = (0.75, [Side(turn: 1.35), Side(turn: .pi, tilt: 0.9, close: Side.arms)])
    return b
  }
  /// Flat on the back on the floor.
  static func onBack(knees: Bool) -> Pose {
    var p = Pose()
    p.lean = -90
    p.hips = V3(0, -8.56, 0)
    p.rests = (Room.floor, on: ["hips", "chest", "spine"])
    p.head = 6
    if knees {
      p.foot = V3(1.6, -7.46, 5.6)
      p.knee = V3(0.2, 1, 0.3)
    } else {
      p.leg = Leg(flex: 1, out: 3, knee: 3, ankle: 20)
    }
    return p
  }
  /// The chest against a slanting pad, with the feet on the floor behind.
  static func onPad(_ lean: Float = 52) -> Base {
    var b = Base()
    b.pose.lean = lean
    b.pose.foot = V3(1.7, -7.05, -3.4)
    b.pose.toe = 24
    b.pose.ball = -22
    b.pose.hips = V3(0, -1.45, -1.2)
    b.pose.knee = V3(0.3, 0, 1)
    b.pose.head = -16
    let turn = about(V3(1, 0, 0), lean)
    let hip = b.pose.hips + V3(0, 1.31, 0.07)
    let at = { (y: Float, z: Float) in hip + turn.act(V3(0, y - 1.31, z - 0.07)) }
    let (low, high) = (at(2.2, 2.5), at(5, 2.5))
    b.parts = [
      Part(form: .box(V3(2.4, 4, 0.7)), at: at(3.8, 1.98), tilt: lean),
      Room.beam(low, high, 0.44),
      Room.beam(low, V3(0, Room.low, low.z), 0.44),
      Room.beam(high, V3(0, Room.low, high.z), 0.44),
      Room.rail(low.z, high.z + 1), Room.foot(low.z), Room.foot(high.z + 1),
    ]
    (b.turn, b.sides) = (0.9, [Side(turn: 1.55), Side(turn: 2.6)])
    return b
  }

  // MARK: One arm, or one after the other

  /// Which arms work. What is written for the left arm goes for both, for it alone, or for each in
  /// turn.
  static func share(_ m: inout Move, _ w: inout Words, rest: Arm = .loose) {
    if w.has("alt") {
      let (start, turn) = (m.from, m.to)
      m.from = turn
      m.from.other { $0.arm = start.arm }
      m.to = m.from.mirrored
      (m.lower, m.lift) = (1.7, 1.7)
    } else if w.has("one") {
      m.from.other {
        $0.arm = rest
        $0.fist = 0.25
      }
      m.to.other {
        $0.arm = rest
        $0.fist = 0.25
      }
      m.kit = m.kit == .dumbbells ? .dumbbell : m.kit == .kettlebells ? .kettlebell : m.kit
    }
  }
  static let free = [
    "barbell", "ez", "dumbbells", "kettlebells", "goblet", "bell", "plate", "ball", "stick",
    "smith",
    "cable", "band", "machine", "straps", "landmine",
  ]
  static func kit(_ word: String) -> Kit {
    switch word {
    case "barbell", "smith": .barbell
    case "ez": .curved
    case "dumbbells": .dumbbells
    case "kettlebells": .kettlebells
    case "goblet": .goblet
    case "bell": .bell
    case "plate": .plate
    case "ball": .ball
    case "stick": .stick
    case "landmine": .landmine
    default: .none
    }
  }
  static func kilos(_ kit: Kit, _ arms: Double = 1) -> Double {
    switch kit {
    case .barbell: 60 * arms
    case .curved: 30
    case .trap: 100
    case .landmine: 40
    case .dumbbells, .dumbbell: 14 * arms
    case .goblet, .bell, .kettlebell, .kettlebells: 16
    case .plate: 15
    case .ball: 6
    default: 40
    }
  }
  /// A lever for each hand that turns about an axle, and the frame that holds it. The axle lies
  /// square to the middle of the way the hands go, this far off, so nothing has to stretch.
  /// The weights stand behind the post, and travel is how far they are lifted, or let down with a minus.
  static func lever(
    _ m: inout Move, _ from: V3, _ to: V3, off: Float, post: Float, travel: Float
  ) {
    let line = to - from
    let square = unit(simd_cross(V3(1, 0, 0), line))
    let axle = (from + to) / 2 + square * off
    m.round = V3(from.x, axle.y, axle.z)
    let x: Float = max(from.x, to.x) + 1.9
    let reach = simd_length(V3(0, from.y - axle.y, from.z - axle.z))
    let (hub, arm) = (
      V3(x, axle.y, axle.z), Part.Spot.arm(V3(x, axle.y, axle.z), about: .across, to: .hand, .zero)
    )
    var wheel = Part(form: .wheel(0.45, 0.5), at: hub, look: .steel, pair: true)
    wheel.axle = true
    m.parts += [
      Part(
        form: .stick(Grip.radius, to: arm, V3(0, 0, reach)), on: .fist, at: V3(-0.8, 0, 0),
        look: .frame, pair: true),
      Part(
        form: .box(V3(0.34, 0.34, reach + 0.17)), on: arm, at: V3(0, 0, reach / 2), look: .frame,
        pair: true),
      wheel, Room.beam(V3(-x, axle.y, axle.z), hub, axle: true),
      Room.beam(V3(0, axle.y, axle.z), V3(0, axle.y, post)),
      Room.beam(V3(0, axle.y, post), V3(0, Room.low, post)),
      Room.foot(post), Room.rail(post, post + 2),
    ]
    let out: Float = post < 0 ? 1 : -1
    m.parts += Room.column(post - out * 2.4, travel: travel, out: out)
  }
  static func point(_ pose: Pose, _ near: V3) -> V3 {
    let hip = pose.hips + V3(0, 1.31, 0.07)
    return hip + about(V3(1, 0, 0), pose.lean).act(near - V3(0, 1.31, 0.07))
  }

  // MARK: Pushing

  static func press(_ w: inout Words) -> Move? {
    let tool = w.one(of: free, or: "dumbbells")
    let grip = w.one(of: ["wide", "narrow", "neutral", "reverse", "hex"], or: "")
    let single = w.has("one")
    var b = base(&w, lean: tool == "straps" ? 0 : 4)
    let bar = ["barbell", "smith", "ez"].contains(tool)
    let neutral =
      ["neutral", "hex"].contains(grip) || ["landmine", "plate", "goblet"].contains(tool)
    var x: Float = grip == "wide" ? 3.9 : grip == "narrow" ? 1.9 : grip == "hex" ? 0.95 : 3.1
    if ["landmine", "plate", "goblet"].contains(tool) { x = 0.6 }
    let close = x < 2.2
    let palm = neutral ? V3(-1, 0, 0) : grip == "reverse" ? V3(0, 1, 0) : V3(0, -1, 0.12)
    let along = neutral ? nil : Arm.across
    let elbow = { (deep: Float) -> V3 in
      close || neutral || grip == "reverse" ? V3(0.55, -1, -deep) : V3(1, -0.55, -deep)
    }
    // On the floor the upper arms stop the way down.
    let depth: Float =
      b.pose.lean < -100
      ? 3.1
      : b.pose.rests != nil
        ? 2.85 : grip == "hex" ? 2.35 : tool == "goblet" ? 3.75 : tool == "plate" ? 2.7 : 1.85
    let low = V3(bar && !close ? x : x + (close ? 0 : 0.45), close ? 3.6 : 4.25, depth)
    let far = V3(
      bar ? x : tool == "machine" ? x + 0.45 : grip == "hex" ? x : max(0.55, x - 0.9), 5.5, 6.1)
    var top = Arm.near(far, elbow: elbow(0.5), grip: V3(0, 0.1, 1), palm: palm, along: along)
    let down = Arm.near(low, elbow: elbow(1), grip: V3(0, 0.1, 1), palm: palm, along: along)
    if ["machine", "smith"].contains(tool) { top.hand!.x = down.hand!.x }
    var m = b.move(top, down, ["chest"], ["triceps", "deltoids"])
    m.kit = kit(tool)
    m.weight = kilos(m.kit, m.kit == .dumbbells ? 1.6 : 1)
    if close, grip != "hex" { (m.main, m.helps) = (["triceps", "chest"], ["deltoids"]) }
    // From 45 degrees the shoulder works as much as the chest.
    if b.bench ?? 0 > 45 { (m.main, m.helps) = (["chest", "deltoids"], ["triceps"]) }
    let isUp = b.bench == nil && b.pose.rests == nil
    if isUp { (m.from, m.to, m.lower, m.lift) = (m.to, m.from, 1.2, 2.2) }
    switch tool {
    case "smith":
      // The bar goes straight up and down over where it touches.
      let z = point(b.pose, down.hand!).z
      let height = point(b.pose, top.hand!).y
      let path = { (y: Float) -> Arm in
        var arm = down
        arm.onChest = false
        arm.near = false
        let turn = about(V3(1, 0, 0), b.pose.lean)
        arm.hand = V3(down.hand!.x, y, z)
        (arm.elbow, arm.grip, arm.palm) = (
          turn.act(down.elbow), turn.act(down.grip), turn.act(down.palm)
        )
        return arm
      }
      m.from.arm = path(height - 0.15)
      m.to.arm = path(point(b.pose, down.hand!).y)
      m.parts += Room.guides(z)
    case "machine":
      let (a, c) = (point(b.pose, m.from.arm.hand!), point(b.pose, m.to.arm.hand!))
      for i in [0, 1] {
        var arm = i == 0 ? m.from.arm : m.to.arm
        let turn = about(V3(1, 0, 0), b.pose.lean)
        (arm.onChest, arm.near, arm.hand) = (false, false, i == 0 ? a : c)
        (arm.elbow, arm.grip, arm.palm) = (
          turn.act(arm.elbow), turn.act(arm.grip), turn.act(arm.palm)
        )
        if i == 0 { m.from.arm = arm } else { m.to.arm = arm }
      }
      let up = (a + c) / 2
      let off = b.bench == nil ? Float(6.6) : -6.6
      lever(
        &m, a, c, off: a.z < c.z ? -off : off, post: b.bench == nil ? -4.4 : up.z - 9,
        travel: (c - a).sum() > 0 ? 2 : -2)
    case "cable", "band":
      let isBand = tool == "band"
      let height = point(b.pose, V3(3, 4.4, 0)).y
      if isUp {
        // One on each side, so nothing runs through the body.
        let end = V3(8.5, height, -3)
        m.parts += isBand ? Room.poles(end) : Room.flanks(x: end.x, z: end.z, y: height)
        m.parts += Room.held(single ? "one" : "handles", to: end, band: isBand)
      } else {
        for part in Room.sides(x: 8.6, z: point(b.pose, V3(0, 4.4, 0)).z, top: -2.4, slack: -1) {
          m.parts.append(part)
        }
        m.parts.append(Room.handles)
      }
    case "straps":
      m = strapPress(m)
    case "landmine":
      m.pegs = .zero
    default: break
    }
    if single {
      var words = Words("one")
      share(&m, &words, rest: b.bench != nil || b.pose.rests != nil ? onBelly : .loose)
    } else {
      share(&m, &w)
    }
    if b.pose.lean < -100 { m.helps.append("gluteal") }
    b.parts = []
    return m
  }
  static let onBelly = Arm(
    upper: V3(0.5, -1, 0.45), fore: V3(-0.85, -0.5, 0.5), elbow: V3(1, 0, -0.3),
    grip: V3(-1, -0.2, 0.05), palm: V3(-0.1, -0.1, -1), near: true)
  /// Leaning into two straps, straight from the feet to the head.
  private static func strapPress(_ old: Move) -> Move {
    var m = old
    let pose = { (lean: Float, arm: Arm) -> Pose in
      var p = Pose.plank(ankle: V3(1.3, -7.05, -5), lean: lean)
      p.toe = 24
      p.ball = -22
      p.arm = arm
      return p
    }
    m.from = pose(44, old.to.arm)
    m.to = pose(58, old.from.arm)
    m.kit = .none
    m.parts = Room.straps(5, x: 6)
    (m.lower, m.lift, m.turn, m.more) = (2.2, 1.2, 1.1, [Side(turn: 1.55), Side(turn: 0.3)])
    return m
  }

  static func overhead(_ w: inout Words) -> Move? {
    let tool = w.one(of: free, or: "dumbbells")
    let grip = w.one(of: ["neutral", "arnold", "behind", "wide", "side"], or: "")
    let push = w.has("push")
    var b = base(&w)
    if ["barbell", "smith", "ez"].contains(tool), grip != "behind" { b.pose.head = -4 }
    let bar = ["barbell", "smith", "ez"].contains(tool)
    let neutral =
      grip == "neutral" || ["kettlebells", "goblet", "bell", "landmine", "plate"].contains(tool)
    let palm = neutral ? V3(-1, 0, 0) : V3(0, 0, 1)
    let along = neutral ? nil : Arm.across
    let x: Float = bar ? (grip == "wide" || grip == "behind" ? 3.6 : 2.7) : 3
    var low = Arm.near(
      V3(bar ? x : 3.3, bar ? 6.1 : tool == "machine" ? 6.1 : 7.1, bar ? 1.95 : 1.1),
      elbow: V3(0.55, -1, bar ? 0.4 : 0.1),
      grip: V3(0, 1, 0), palm: palm, along: along)
    var top = Arm.near(
      V3(bar ? x : 2.3, 11.6, 0.3), elbow: V3(1, -0.1, 0.4), grip: V3(0, 1, 0), palm: palm,
      along: along)
    switch grip {
    case "arnold":
      low = .near(
        V3(1.5, 6, 2.3), elbow: V3(0.3, -1, 0.5), grip: V3(0, 1, 0), palm: V3(0, 0, -1))
    case "behind":
      low.hand = V3(3.6, 7.5, -0.95)
      low.elbow = V3(1, -1, -0.3)
      top.hand!.z = -0.1
      b.pose.head = 8
    default: break
    }
    if tool == "kettlebells" {
      low = .near(
        V3(1.75, 6.05, 1.75), elbow: V3(0.45, -1, 0.35), grip: V3(-0.1, 1, 0),
        palm: V3(-1, 0, 0.35))
    }
    if ["goblet", "bell", "plate"].contains(tool) {
      low = .near(V3(0.6, 5.5, 2.4), elbow: V3(0.6, -1, 0), grip: V3(0, 1, 0), palm: V3(-1, 0, 0))
      top = .near(V3(0.72, 11.3, 0.5), elbow: V3(1, 0, 0.3), grip: V3(0, 1, 0), palm: V3(-1, 0, 0))
    }
    if tool == "landmine" {
      low = .near(
        V3(0.5, 5.6, 2.6), elbow: V3(0.6, -1, 0), grip: V3(0, 0.8, 0.6), palm: V3(-1, 0, 0))
      top = .near(
        V3(0.5, 9.4, 5), elbow: V3(1, -0.6, 0), grip: V3(0, 0.8, 0.6), palm: V3(-1, 0, 0))
    }
    if tool == "ez" {
      (low.hand, top.hand!.x) = (V3(1.35, 6.4, 2.2), 1.35)
      low.onCurved()
      top.onCurved()
    }
    var m = b.move(low, top, ["deltoids"], ["triceps", "trapezius"])
    if grip == "arnold" {
      // The palms turn in on the way, not all at once.
      var half = b.pose
      half.arm = .near(
        V3(2.9, 7.6, 1.6), elbow: V3(0.8, -1, 0.3), grip: V3(0, 1, 0), palm: V3(-1, 0, 0))
      m.keys = [(0.42, half)]
    }
    m.kit = kit(tool)
    m.weight = kilos(m.kit, 0.7)
    (m.lower, m.lift) = (1.3, 2.2)
    switch tool {
    case "smith", "machine":
      let turn = about(V3(1, 0, 0), b.pose.lean)
      let z = point(b.pose, V3(0, 6, 1.75)).z
      let fix = { (arm: Arm) -> Arm in
        var arm = arm
        let at = point(b.pose, arm.hand!)
        (arm.onChest, arm.near) = (false, false)
        arm.hand = V3(tool == "smith" ? 2.9 : 3, at.y + (at.y > 8 ? -0.7 : 0.2), z)
        (arm.elbow, arm.grip, arm.palm) = (
          turn.act(arm.elbow), turn.act(arm.grip), turn.act(arm.palm)
        )
        return arm
      }
      m.from.arm = fix(low)
      m.to.arm = fix(top)
      if tool == "smith" {
        m.parts += Room.guides(z)
      } else {
        lever(&m, m.from.arm.hand!, m.to.arm.hand!, off: -6.4, post: -5, travel: 2)
      }
    case "cable":
      m.parts += Room.flanks(x: 7.5, z: -6, y: -7)
      m.parts += [
        Room.handles,
        Part(
          form: .stick(0.05, to: .room, V3(7.4, -7, -6)), on: .hand, at: .zero, look: .steel,
          pair: true),
      ]
    case "band": m.parts += underfoot(0.5, 2.4)
    default: break
    }
    var aside = Arm.loose
    if push { aside.upper.x = 0.5 }
    share(&m, &w, rest: aside)
    if push {
      // The legs start it.
      var dip = m.from
      dip.hips.y -= 1.1
      dip.load = 0.2
      m.keys = [(0.3, dip), (0.52, m.from)]
      m.helps.append("quadriceps")
      m.lower = 1.5
    }
    return m
  }
  /// An elastic from under each foot to each hand.
  static func underfoot(_ x: Float = 0.8, _ z: Float = 0.5) -> [Part] {
    [
      Room.handles,
      Part(
        form: .stick(0.09, to: .joint("foot"), V3(x, -0.6, z)), on: .hand, at: .zero, look: .band,
        pair: true),
    ]
  }

  static func pushup(_ w: inout Words) -> Move? {
    let hands = w.one(of: ["wide", "narrow"], or: "")
    let place = w.one(of: ["knees", "incline", "decline", "wall", "pike", "ball"], or: "")
    let style = w.one(of: ["clap", "row", "tap", "side", "archer"], or: "")
    let bells = w.has("dumbbells")
    let x: Float = hands == "wide" ? 4.1 : hands == "narrow" ? 1.0 : 3
    let stage: Float = place == "incline" ? 3.4 : place == "wall" ? 11 : 0
    let palmAt = Room.floor + stage + 0.36
    var parts = place == "wall" ? [] : [Room.mat(-8, 9)]
    let toes = V3(1.1, -6.36 + (place == "decline" ? 3.6 : 0), -6.4)
    let pose = { (shoulder: Float) -> Pose in
      var p: Pose
      if place == "knees" {
        let lean = acos((shoulder + 7.55) / 9.2) * 180 / .pi
        p = .kneeling(knee: V3(1.1, -7.55, -2.6), lean: lean)
      } else {
        let lean = acos((shoulder - toes.y) / 13.29) * 180 / .pi
        p = .plank(ankle: toes, lean: lean)
        p.toe = 72
        p.ball = -68
      }
      p.fist = -1
      p.head = -14
      return p
    }
    var (up, down) = (
      pose(palmAt + (hands == "wide" ? 4.75 : 5)),
      pose(palmAt + (place == "knees" ? 2.45 : hands == "narrow" && !place.isEmpty ? 2.05 : 1.75))
    )
    let at = V3(x, palmAt, point(down, V3(0, 5, 0)).z)
    let arm = Arm.at(
      at, elbow: hands == "narrow" ? V3(0.35, 0.3, -1) : V3(0.8, 0.3, -1),
      grip: V3(hands == "narrow" ? -0.4 : 0, 0, 1), palm: V3(0, -1, 0))
    up.arm = arm
    down.arm = arm
    if place == "incline" { parts += [Room.box(V3(8, stage, 2.6), V3(0, 0, at.z + 0.75))] }
    if place == "decline" { parts += [Room.box(V3(5, 3.6, 3), V3(0, 0, -5.4))] }
    var m = Move(
      name: "", from: up, to: down,
      main: hands == "narrow" ? ["triceps", "chest"] : ["chest"],
      helps: hands == "narrow" ? ["deltoids", "abs"] : ["triceps", "deltoids", "abs"], turn: 1.1)
    m.more = [Side(turn: 1.55), Side(turn: 0.35, tilt: 0.45)]
    if place == "pike" {
      let pike = { (deep: Bool) -> Pose in
        var p = Pose()
        p.lean = deep ? 128 : 134
        p.hips = V3(0, deep ? -1.2 : -0.1, deep ? -1 : -1.7)
        p.foot = V3(1.2, -6.7, -3.6)
        p.toe = 40
        p.ball = -36
        p.knee = V3(0, 0, 1)
        p.fist = -1
        p.head = deep ? 6 : 16
        p.arm = .at(
          V3(2.6, palmAt, 3.1), elbow: V3(1, 0.4, 0.1), grip: V3(0, 0, 1), palm: V3(0, -1, 0))
        return p
      }
      (m.from, m.to) = (pike(false), pike(true))
      (m.main, m.helps) = (["deltoids"], ["triceps", "chest"])
    }
    if place == "wall" {
      let wall = { (lean: Float) -> Pose in
        var p = Pose.plank(ankle: V3(1.2, -7.46, -4.4), lean: lean)
        p.fist = -1
        p.arm = .at(
          V3(2.7, 5, 3.1), elbow: V3(0.8, -0.6, -0.4), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
        return p
      }
      (m.from, m.to) = (wall(10), wall(17))
      (m.turn, m.more) = (1.6, [Side(turn: 2.5)])
      parts = [
        Part(form: .box(V3(12, 18, 0.6)), at: V3(0, 0.8, 3.86), look: .frame),
        Part(form: .box(V3(12, 0.3, 2.4)), at: V3(0, Room.floor + 0.15, 4.8), look: .frame),
      ]
    }
    m.parts = parts
    if bells {
      m.kit = .dumbbells
      m.weight = 12
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.arm = .at(
          V3(x, Room.floor + 0.85, at.z), elbow: V3(0.6, 0.3, -1), grip: V3(0, -1, 0),
          palm: V3(-1, 0, 0))
        p.fist = 1
        if i == 0 { m.from = p } else { m.to = p }
      }
    }
    switch style {
    case "clap":
      var air = up
      air.hips.y += 0.45
      air.fist = 0
      air.arm.hand = V3(0.62, palmAt + 1.3, at.z)
      air.arm.grip = V3(-0.3, -0.5, 1)
      air.arm.palm = V3(-1, -0.3, 0)
      m.from = air
      m.keys = [(0.35, up)]
      (m.lower, m.lift, m.stay) = (1, 0.7, 0.1)
    case "row":
      var pull = up
      pull.twist = -8
      pull.arm = Arm(
        hand: point(up, V3(2.7, 2.9, 1.6)), elbow: V3(0.2, 1, -0.5), grip: V3(0, -1, 0),
        palm: V3(-1, 0, 0))
      pull.other { $0.arm = m.from.arm }
      pull.right[0].fist = 1
      pull.fist = 1
      if !bells { return nil }
      var still = m.from
      still.other { _ in }
      m.keys = [(0.5, still)]
      m.from = pull
      m.to = pull.mirrored
      (m.main, m.helps) = (["upper-back", "abs"], ["biceps", "chest"])
      (m.lower, m.lift, m.stay) = (2.4, 2.4, 0.2)
    case "tap":
      var tap = up
      tap.arm = .at(
        point(up, V3(-0.4, 5.1, 2.6)), elbow: V3(0.8, -0.5, -0.5), grip: V3(-1, 0.1, 0.1),
        palm: V3(0, 1, 0.3))
      tap.other { $0.arm = up.arm }
      var still = up
      still.other { _ in }
      var way = up
      way.arm = .at(
        V3(1.7, palmAt + 1.7, at.z), elbow: V3(0.8, 0.1, -0.8), grip: V3(-0.6, -0.4, 0.6),
        palm: V3(-0.8, 0, -0.6))
      way.other { $0.arm = up.arm }
      m.keys = [(0.26, way), (0.5, still), (0.74, way.mirrored)]
      (m.from, m.to) = (tap, tap.mirrored)
      (m.main, m.helps) = (["abs", "obliques"], ["deltoids", "chest"])
      (m.lower, m.lift, m.stay) = (1.6, 1.6, 0.1)
    case "side", "archer":
      return nil
    default: break
    }
    return m
  }

  static func dip(_ w: inout Words) -> Move? {
    let bench = w.has("bench")
    let forward = w.has("chest")
    if bench {
      let pose = { (y: Float) -> Pose in
        var p = Pose()
        p.lean = 4
        p.hips = V3(0, y, 1.35)
        p.foot = V3(1.3, -7.38, 8.4)
        p.toe = -38
        p.knee = V3(0, 1, 0)
        p.fist = 0.3
        p.arm = .at(
          V3(2.45, -3.65, 0.15), elbow: V3(0.15, 0.1, -1), grip: V3(0, -0.5, 0.86),
          palm: V3(0, -0.86, -0.5))
        return p
      }
      var m = Move(
        name: "", from: pose(-4.4), to: pose(-6.2), main: ["triceps"],
        helps: ["chest", "deltoids"], turn: 1.1)
      m.more = [Side(turn: 1.55), Side(turn: 2.5)]
      m.parts = [
        Part(form: .box(V3(8, 0.7, 2.6)), at: V3(0, -4.4, -0.9)),
        Room.beam(V3(3, -4.8, -0.9), V3(3, Room.low, -0.9), 0.44, pair: true),
        Room.beam(V3(3, Room.low, -2.2), V3(3, Room.low, 0.4), pair: true),
      ]
      return m
    }
    let pose = { (y: Float, lean: Float) -> Pose in
      var p = Pose()
      p.lean = lean
      p.hips = V3(0, y, -lean * 0.055)
      p.leg = Leg(flex: -6, out: 0, knee: 70, ankle: 30)
      p.arm = .at(
        V3(2.75, 1.5, 0.35), elbow: V3(0.2, 0.2, -1), grip: V3(0, -1, 0), palm: V3(-1, 0, 0),
        along: V3(0, 0, 1))
      return p
    }
    var m = Move(
      name: "", from: pose(1.95, 5), to: pose(-0.9, forward ? 32 : 16),
      main: forward ? ["chest", "triceps"] : ["triceps"],
      helps: forward ? ["deltoids"] : ["chest", "deltoids"], turn: 0.8)
    m.flies = true
    m.more = [Side(turn: 1.55), Side(turn: 2.6)]
    m.parts = [
      Part(
        form: .stick(Grip.radius, to: .room, V3(2.75, 1.5, 2.6)), at: V3(2.75, 1.5, -2.6),
        look: .steel, pair: true),
      Room.beam(V3(2.75, 1.5, -2.6), V3(2.75, Room.low, -2.6), 0.3, pair: true),
      Room.beam(V3(2.75, 1.5, 2.6), V3(2.75, Room.low, 2.6), 0.3, pair: true),
      Room.beam(V3(2.75, Room.low, -3.4), V3(2.75, Room.low, 3.4), pair: true),
      Room.beam(V3(-2.75, Room.low, -3.2), V3(2.75, Room.low, -3.2)),
    ]
    return m
  }

  // MARK: Pulling

  static func row(_ w: inout Words) -> Move? {
    let tool = w.one(of: free, or: "dumbbells")
    let grip = w.one(of: ["neutral", "under", "wide"], or: "")
    let single = w.has("one")
    let from = w.one(of: ["above", "below"], or: "")
    let up = w.has("up")  // standing or sitting, against a cable
    let palm = grip == "under" ? V3(0, 0, 1) : grip == "neutral" ? V3(-1, 0, 0) : V3(0, 0, -1)
    if ["cable", "band"].contains(tool) || up {
      return pulled(&w, tool, grip, single, from)
    }
    var b = base(&w)
    if b.pose.lean < 30 {
      var bent = Words("bent")
      b = base(&bent)
    }
    if tool == "landmine", b.pose.foot.z < -2 { return nil }
    if tool == "machine" { return grip == "neutral" || single ? nil : seatedRow(grip) }
    let bar = ["barbell", "smith", "ez", "landmine"].contains(tool)
    let x: Float =
      grip == "wide"
      ? 3.6 : tool == "landmine" ? 0.55 : bar ? (b.pose.foot.z < -2 ? 3.1 : 2.75) : 2.3
    var low = Arm(
      upper: V3(0.14, -1, -0.04), fore: V3(0.08, -1, 0.14), elbow: V3(0.5, 0.1, -1),
      grip: V3(0, -1, 0), palm: palm,
      along: grip == "neutral" || tool == "landmine" ? nil : Arm.across)
    var top = low
    let wide = grip == "wide"
    top.upper = wide ? V3(0.95, 0.12, -0.35) : V3(0.34, 0.12, -1)
    top.fore = wide ? V3(-0.12, -1, 0.05) : V3(-0.16, -1, 0.2)
    if tool == "landmine" {
      low = .near(
        V3(0.42, 2.7, 4.9), elbow: V3(0.6, -0.4, -1), grip: V3(0, -0.53, 0.85), palm: V3(-1, 0, 0))
      top = .near(
        V3(single ? 0 : 0.42, single ? 3 : 2.3, 2.6), elbow: V3(0.7, -0.4, -1),
        grip: V3(0, -0.53, 0.85), palm: V3(-1, 0, 0))
    } else if !bar, b.pose.lean < 70, b.parts.isEmpty {
      // Clear of the knees on the way down.
      low.upper = V3(0.34, -1, 0.1)
      low.fore = V3(0.2, -1, 0.26)
      top.fore.x = tool == "kettlebells" ? 0.14 : 0
    }
    if b.pose.foot.z < -2 {
      // The bench is in the way of a higher pull.
      top.upper = bar ? V3(0.5, -1, -0.45) : V3(0.75, 0, -1)
    }
    if bar, tool != "landmine" { (low.wide, top.wide) = (x, x) }
    var m = b.move(low, top, ["upper-back"], ["biceps", "trapezius", "lower-back"])
    m.kit = kit(tool)
    if wide { (m.main, m.helps) = (["upper-back", "deltoids"], ["biceps", "trapezius"]) }
    m.weight = kilos(m.kit, m.kit == .dumbbells ? 1.4 : 1)
    (m.lower, m.lift) = (1.2, 2)
    if tool == "smith" { m.parts += Room.guides(point(b.pose, V3(0, 5.8, 0.2)).z + 0.3) }
    if single {
      // The other hand on a bench.
      var words = Words("one")
      let rest = Arm.at(
        V3(1.7, -2.85, 3.4), elbow: V3(1, 0, -0.6), grip: V3(0, 0, 1), palm: V3(0, -1, 0))
      share(&m, &words, rest: rest)
      if b.parts.isEmpty {
        for i in [0, 1] {
          if i == 0 {
            m.from.lean += 8
            m.from.hips.y -= 0.35
          } else {
            m.to.lean += 8
            m.to.hips.y -= 0.35
          }
        }
        m.from.right[0].fist = 0
        m.to.right[0].fist = 0
        (m.from.foot, m.to.foot) = (V3(1.2, -7.46, -2.8), V3(1.2, -7.46, -2.8))
        m.to.twist = 5
        m.from.twist = -4
        m.from.hips.y -= 0.25
        m.from.arm.upper = V3(0.5, -1, 0.2)
        m.from.arm.fore = V3(0.3, -1, 0.3)
        m.to.arm.upper.x = 0.5
        m.to.arm.fore = V3(0.12, -1, 0.05)
        m.parts += [
          Part(form: .box(V3(2.6, 0.7, 8)), at: V3(-1.7, -3.75, 5.9)),
          Room.beam(V3(-1.7, -4.2, 3.3), V3(-1.7, Room.low, 3.3), 0.44),
          Room.beam(V3(-1.7, -4.2, 8.7), V3(-1.7, Room.low, 8.7), 0.44),
          Room.beam(V3(-3, Room.low, 3.3), V3(-0.4, Room.low, 3.3)),
          Room.beam(V3(-3, Room.low, 8.7), V3(-0.4, Room.low, 8.7)),
        ]
      }
    }
    share(&m, &w)
    return m
  }
  /// Sitting with the chest against a pad, and the arms of a machine out in front.
  private static func seatedRow(_ grip: String) -> Move? {
    var b = Base()
    b.pose = Room.sitting(2)
    let palm = grip == "under" ? V3(0, 1, 0) : V3(0, -1, 0)
    let x: Float = grip == "wide" ? 3.2 : grip == "under" ? 1.8 : 2.3
    let from = point(b.pose, V3(x, 4.6, 6.2))
    let to = point(b.pose, V3(x, 3.6, 2.6))
    let out = Arm.at(
      from, elbow: V3(0.6, -1, -0.3), grip: V3(0, -0.05, 1), palm: palm, along: Arm.across)
    let home = Arm.at(
      to, elbow: grip == "wide" ? V3(1, -0.2, -0.7) : V3(0.45, -0.7, -1),
      grip: V3(0, -0.05, 1), palm: palm, along: Arm.across)
    var m = b.move(out, home, ["upper-back"], ["biceps", "trapezius"])
    m.weight = 50
    (m.lower, m.lift, m.turn, m.more) = (1.2, 2.1, 2.2, [Side(turn: 1.5), Side(turn: 2.7)])
    let chest = point(b.pose, V3(0, 3.6, 2.02))
    m.parts =
      Room.chair() + [
        Part(form: .box(V3(2, 3.2, 0.6)), at: chest, tilt: 2),
        Room.beam(chest + V3(0, 0, 0.3), V3(0, chest.y, 9), 0.4),
        Room.rail(1.2, 9),
      ]
    lever(&m, from, to, off: 6.4, post: 9, travel: 2)
    return m
  }
  private static func pulled(
    _ w: inout Words, _ tool: String, _ grip: String, _ single: Bool, _ from: String
  ) -> Move? {
    let rope = w.has("rope")
    let alternates = w.has("alt")
    var b = base(&w)
    let sits = b.pose.foot.z > 3 && b.pose.leg == nil && b.pose.right.isEmpty
    if sits {
      b.pose = Room.sitting(6, foot: V3(1.7, -4.2, 7.3))
      b.pose.toe = -70
      b.pose.head = -4
      b.parts =
        Room.chair() + [
          Part(form: .box(V3(5, 2.6, 0.3)), at: V3(0, -4.4, 8.35), tilt: -18, look: .frame),
          Room.beam(V3(0, -5, 8.6), V3(0, Room.low, 8.6)), Room.rail(1, 9),
        ]
    } else if b.pose.foot.z > -3 {
      b.pose.hips.y -= 0.4
      b.pose.load = 0.05
    }
    (b.turn, b.sides) = (2.2, [Side(turn: 1.5), Side(turn: 2.7, close: Side.arms)])
    let wide = grip == "wide"
    let x: Float = single ? 1.4 : wide ? 2.4 : grip == "neutral" ? 0.65 : 1.7
    let palm = grip == "under" ? V3(0, 1, 0) : grip == "neutral" ? V3(-1, 0, 0) : V3(0, -1, 0)
    let height: Float = from == "above" ? 11 : from == "below" ? -7 : point(b.pose, V3(0, 3.4, 0)).y
    let slope: Float = from == "above" ? 0.75 : from == "below" ? -0.55 : -0.05
    let along = grip == "neutral" || single || rope || alternates ? nil : Arm.across
    let out = Arm.near(
      V3(x, 5.2 + slope * 3.6, from.isEmpty ? (wide ? 5.8 : 6) : 5.1), elbow: V3(0.6, -1, -0.3),
      grip: V3(0, slope, 1), palm: palm, along: along)
    let home = Arm.near(
      V3(x + 0.15, wide ? 4.4 : 3 + slope, wide ? 2.3 : 1.9),
      elbow: wide ? V3(1, -0.1, -0.6) : V3(0.45, -0.7, -1),
      grip: V3(0, slope, 1), palm: palm, along: along)
    var m = b.move(out, home, ["upper-back"], ["biceps", "trapezius"])
    if wide { (m.main, m.helps) = (["upper-back", "deltoids"], ["trapezius", "biceps"]) }
    if sits { m.to.lean = -4 }
    m.weight = 45
    (m.lower, m.lift) = (1.2, 2.1)
    let away: Float = sits ? 11 : 9
    let (parts, end) =
      tool == "band"
      ? Room.post(ahead: away, y: height) : Room.tower(ahead: away, y: height)
    let hold =
      single
      ? "one"
      : rope
        ? "rope" : grip == "neutral" ? "close" : tool == "band" || alternates ? "handles" : "bar"
    m.parts += parts + Room.held(hold, to: end, band: tool == "band")
    if single {
      var words = Words("one")
      share(&m, &words)
      (m.from.twist, m.to.twist) = (-8, 8)
    }
    if alternates {
      var words = Words("alt")
      share(&m, &words)
    }
    share(&m, &w)
    return m
  }

  /// Under a bar or two straps, pulling the chest up to them.
  static func bodyrow(_ w: inout Words) -> Move? {
    let straps = w.has("straps")
    let steep = w.has("easy")
    let under = w.has("under")
    let lean: (Float, Float) = steep ? (-38, -22) : (-76, -58)
    let pose = { (lean: Float) -> Pose in
      var p = Pose.plank(ankle: V3(1.2, -7.3, 6.5), lean: lean)
      p.toe = -30
      p.head = 6
      return p
    }
    var (low, top) = (pose(lean.0), pose(lean.1))
    let bar = point(top, V3(0, 4.6, 1.75))
    let palm = straps ? V3(-1, 0, 0) : under ? V3(0, 0.3, -1) : V3(0, -0.3, 1)
    let arm = Arm.at(
      V3(straps ? 1.9 : 2.8, bar.y, bar.z), elbow: V3(0.7, -0.6, -0.4), grip: V3(0, 1, 0.3),
      palm: palm, along: straps ? nil : Arm.across)
    low.arm = arm
    top.arm = arm
    var m = Move(
      name: "", from: low, to: top, main: ["upper-back"], helps: ["biceps", "trapezius", "abs"],
      turn: 1.0, lower: 1.3, lift: 2.1)
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    m.parts = straps ? Room.straps(bar.z) : Room.rig(bar.y, z: bar.z)
    return m
  }

  static func pulldown(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["cable", "band", "machine"], or: "cable")
    let grip = w.one(of: ["wide", "under", "neutral", "close", "behind"], or: "")
    let single = w.has("one")
    let kneel = w.one(of: ["kneel", "half"], or: "")
    var b = Base()
    if kneel.isEmpty {
      b.pose = Room.sitting(-6)
      b.pose.foot.x = 2.1
      b.parts =
        Room.chair(rise: 0.12) + [
          Part(form: .roll(0.45, 4.6), at: V3(0, -1.55, 2.9)),
          Room.beam(V3(0, -1.55, 2.9), V3(0, -1.55, 4.4), 0.26),
          Room.beam(V3(0, -1.55, 4.4), V3(0, Room.low, 4.4), 0.36), Room.foot(4.4),
          Room.rail(1.2, 4.4),
        ]
    } else {
      var words = Words(kneel)
      b = base(&words)
    }
    (b.turn, b.sides) = (0.6, [Side(turn: 1.5), Side(turn: 2.7, close: Side.arms)])
    let shift = b.pose.hips - Room.sitting().hips
    let x: Float =
      switch grip {
      case "wide", "behind": 4.6
      case "under": 2.1
      case "neutral": 2.6
      case "close": 0.65
      default: single ? 2.1 : 3.7
      }
    let palm =
      grip == "under"
      ? V3(0, 0, -1) : ["neutral", "close"].contains(grip) || single ? V3(-1, 0, 0) : V3(0, 0, 1)
    let along = palm.x == 0 ? Arm.across : nil
    let at = { (y: Float, z: Float) -> Arm in
      .at(
        V3(x, y, z) + shift, elbow: V3(0.6, -1, grip == "behind" ? -0.4 : 0.1),
        grip: V3(0, 1, 0.05), palm: palm, along: along)
    }
    let behind = grip == "behind"
    var m = b.move(
      at(7.8 - max(0, x - 3) * 0.35, 0.7),
      at(behind ? 4.7 : x < 3 ? 2.4 : 2.9, behind ? -0.7 : 1.6), ["upper-back"],
      ["biceps", "trapezius"])
    m.to.lean = b.pose.lean + (behind ? 9 : -9)
    if behind { m.from.lean += 10 }
    m.weight = 50
    (m.lower, m.lift) = (1.2, 2.2)
    let (parts, end) =
      tool == "band"
      ? Room.post(ahead: 0.9, y: 12.5)
      : Room.tower(ahead: kneel == "half" ? 6.4 : 0.9, y: 13 + shift.y)
    if tool == "band" {
      m.parts += Room.rig(12.5, z: 1) + Room.held("handles", to: V3(0, 12.4, 1), band: true)
    } else {
      m.parts += parts
      if ["neutral", "close"].contains(grip) || single {
        m.parts += Room.held(single ? "one" : grip == "close" ? "close" : "handles", to: end)
      } else {
        m.parts += [
          Part(form: .roll(Grip.radius, 11), on: .hands, at: .zero, look: .steel),
          Room.cable(to: end),
        ]
      }
    }
    if single {
      var words = Words("one")
      share(&m, &words)
    }
    return m
  }

  static func pullup(_ w: inout Words) -> Move? {
    let grip = w.one(of: ["wide", "under", "neutral", "close"], or: "")
    let style = w.one(of: ["hang", "scap", "tuck", "jump", "muscle"], or: "")
    let help = w.one(of: ["band", "machine", "weighted"], or: "")
    let bar: Float = 12.9
    let x: Float =
      switch grip {
      case "wide": 4.7
      case "under": 2
      case "neutral": 2.3
      case "close": 0.8
      default: 3.3
      }
    let palm = grip == "under" ? V3(0, 0, -1) : grip == "neutral" ? V3(-1, 0, 0) : V3(0, 0, 1)
    let arm = Arm.at(
      V3(x, bar, 0), elbow: V3(0.8, -1, 0.15), grip: V3(0, 1, 0), palm: palm,
      along: grip == "neutral" ? V3(0, 0, 1) : Arm.across)
    let pose = { (y: Float, z: Float, lean: Float) -> Pose in
      var p = Pose()
      p.lean = lean
      p.hips = V3(0, y, z)
      p.arm = arm
      p.leg = Leg(flex: -4, out: 0, knee: 38, ankle: 30)
      p.head = -6
      return p
    }
    let drop = max(0, x - 2.5)
    let low = pose(1.35 + drop * 0.25, -0.35, 0)
    var top = grip == "neutral" ? pose(5.45, -0.35, 0) : pose(5.45, -1.75, -13)
    var m = Move(
      name: "", from: low, to: top, main: ["upper-back"],
      helps: grip == "under" ? ["biceps", "trapezius"] : ["biceps", "trapezius", "forearm"],
      turn: 2.4, lower: 1.4, lift: 2.4)
    if grip == "under" {
      m.main = ["upper-back", "biceps"]
      m.helps = ["trapezius", "forearm"]
    }
    m.flies = true
    m.more = [Side(turn: 1.5), Side(turn: 0.5)]
    m.parts = Room.rig(bar)
    if grip == "neutral" {
      m.parts =
        Room.rig(bar, z: 1.6) + Room.rig(bar, z: -1.6).prefix(1) + [
          Part(
            form: .stick(Grip.radius, to: .room, V3(x, bar, 1.6)), at: V3(x, bar, -1.6),
            look: .steel, pair: true)
        ]
    }
    switch style {
    case "hang", "scap":
      top = pose(
        style == "hang" ? low.hips.y - 0.12 : low.hips.y + 0.45, -0.45, style == "hang" ? 0 : -5)
      m.to = top
      (m.main, m.helps) =
        style == "hang"
        ? (["forearm"], ["upper-back"]) : (["trapezius", "upper-back"], ["forearm"])
      (m.lower, m.lift) = (1.6, 2)
    case "tuck":
      m.from.leg = Leg(flex: 86, knee: 8, ankle: 20)
      m.to.leg = m.from.leg
      m.helps.append("abs")
    case "jump":
      m.from.leg = Leg(flex: 10, knee: 30, ankle: -10)
      m.lower = 0.8
    case "muscle": return nil
    default: break
    }
    if help == "band" {
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.leg = Leg(flex: 30, out: -1, knee: 8, ankle: 10)
        if i == 0 { p.hips.z = -1.8 }
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.parts.append(
        Part(
          form: .stick(0.09, to: .joint("foot"), V3(-0.5, -0.6, 0.4)), at: V3(0.4, bar, 0),
          look: .band, pair: true))
    }
    if help == "machine" {
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.leg = Leg(flex: i == 0 ? 4 : -9, out: 0, knee: 88, ankle: 40)
        if i == 0 { m.from = p } else { m.to = p }
      }
      m.parts += [
        Part(form: .box(V3(4.4, 2.6, 0.7)), on: .limb("shin"), at: V3(0, -1.6, 1)),
        Part(
          form: .stick(0.2, to: .limb("shin"), V3(0, -10, 1.35)), on: .limb("shin"),
          at: V3(0, -1.5, 1.35), look: .steel),
        Room.beam(V3(0, Room.low, -7.4), V3(0, 6, -7.4), 0.5, axle: true),
        Room.foot(-7.4), Room.rail(-9, -5.6),
      ]
    }
    return m
  }

  // MARK: Arcs

  static func fly(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["dumbbells", "cable", "band"], or: "dumbbells")
    let way = w.one(of: ["up", "down"], or: "")
    let b = base(&w, lean: 12)
    let lies = b.bench != nil || b.pose.rests != nil
    let rise: Float = way == "up" ? 0.35 : way == "down" ? -0.55 : 0
    let open = Arm(
      upper: V3(1, -0.22 - max(0, rise), b.pose.rests != nil ? 0.05 : -0.1),
      fore: V3(0.8, -0.1 - rise * 0.6, 0.62),
      elbow: V3(0.2, -0.4, -1), grip: V3(0.75, -0.1, 0.7), palm: V3(-0.7, 0, 0.72), near: true)
    let shut = Arm(
      upper: V3(0.12, -0.2 + rise, 0.95), fore: V3(-0.42, -0.02 + rise, 0.9),
      elbow: V3(1, -0.4, 0), grip: V3(-0.3, rise, 0.92), palm: V3(-0.95, 0, -0.3), near: true)
    var m = b.move(open, shut, ["chest"], ["deltoids"])
    m.weight = 12
    if lies { (m.from, m.to) = (m.to, m.from) } else { (m.lower, m.lift) = (1.3, 2.2) }
    switch tool {
    case "dumbbells": m.kit = .dumbbells
    default:
      let y: Float = way == "up" ? -7 : way == "down" ? 10 : lies ? -6 : 4.5
      let z: Float = lies ? point(b.pose, V3(0, 5, 0)).z : way == "down" ? -3 : -1
      let one = w.has("one")
      var handles = Room.handles
      handles.pair = !one
      // The towers of a standing fly are in the picture, seen from the front: the height of the
      // pulleys and the way of the hands are what set one fly apart from another.
      let shows = !lies && tool == "cable"
      if shows { m.turn = 0.25 }
      m.parts +=
        Room.flanks(x: 10, z: z, y: y, one: one, far: !shows) + [
          handles,
          Part(
            form: .stick(tool == "band" ? 0.09 : 0.05, to: .room, V3(9.9, y, z)), on: .hand,
            at: .zero, look: tool == "band" ? .band : .steel, pair: !one),
        ]
      if one {
        var words = Words("one")
        share(&m, &words, rest: lies ? onBelly : .loose)
      }
    }
    share(&m, &w, rest: lies ? onBelly : .loose)
    return m
  }

  static func pullover(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["goblet", "barbell", "cable", "band", "rope"], or: "goblet")
    let b: Base
    if ["cable", "band", "rope"].contains(tool) {
      var base = standing(lean: 28)
      base.pose.hips = V3(0, -0.35, -1)
      base.pose.load = 0.04
      base.pose.head = -14
      let palm = tool == "rope" ? V3(-1, 0, 0) : V3(0, -1, 0)
      let along = tool == "rope" ? nil : Arm.across
      var high = Arm(
        upper: V3(0.12, 0.2, 1), fore: V3(-0.02, 0.35, 1), elbow: V3(0.5, -1, 0),
        grip: V3(0, 0.35, 1), palm: palm, along: along)
      var low = Arm(
        upper: V3(0.12, -1, -0.12), fore: V3(-0.02, -1, 0.1), elbow: V3(0.5, 0, -1),
        grip: V3(0, -1, 0.1), palm: tool == "rope" ? V3(-1, 0, 0) : V3(0, 0, -1), along: along)
      if tool != "rope" { (high.wide, low.wide) = (1.7, 1.7) }
      var m = base.move(high, low, ["upper-back"], ["triceps", "abs"])
      let (parts, end) =
        tool == "band" ? Room.post(ahead: 8.5, y: 9) : Room.tower(ahead: 7.5, y: 11)
      m.parts += parts + Room.held(tool == "rope" ? "rope" : "bar", to: end, band: tool == "band")
      m.weight = 30
      (m.lower, m.lift, m.turn, m.more) = (1.3, 2.2, 2.2, [Side(turn: 1.5)])
      return m
    }
    if w.has("decline") { return nil }
    _ = base(&w)
    b = lying(0)
    let goblet = tool == "goblet"
    let palm = goblet ? V3(-0.8, 0, 0.6) : V3(0, 0.2, 1)
    let along = goblet ? nil : Arm.across
    var high = Arm(
      upper: V3(0, 1, -0.06), fore: V3(goblet ? -0.24 : -0.32, 1, -0.02), elbow: V3(1, -0.2, 0.4),
      grip: V3(-0.2, 1, 0), palm: palm, along: along)
    var back = Arm(
      upper: V3(0.05, 0.1, -1), fore: V3(goblet ? -0.24 : -0.32, -0.05, -1), elbow: V3(1, 0.4, 0),
      grip: V3(-0.2, 0, -1), palm: goblet ? V3(-0.8, 0.6, 0) : V3(0, 1, 0.1), along: along)
    if !goblet { (high.wide, back.wide) = (1.9, 1.9) }
    var m = b.move(high, back, ["upper-back", "chest"], ["triceps", "abs"])
    m.kit = kit(tool)
    m.weight = goblet ? 20 : 30
    m.more = [Side(turn: 1.55)]
    return m
  }

  // MARK: Elbows

  static func curl(_ w: inout Words) -> Move? {
    let tool = w.one(of: free, or: "dumbbells")
    let grip = w.one(of: ["hammer", "reverse", "narrow", "wide", "drag", "cross"], or: "")
    let single = w.one(of: ["one", "alt"], or: "")
    let place = w.one(of: ["preacher", "spider", "high", "behind", "concentration"], or: "")
    var b = place == "spider" ? onPad(48) : base(&w)
    var middle: Pose?
    if place == "preacher" {
      b.pose = Room.sitting(14)
      b.parts =
        Room.chair() + [
          Part(form: .box(V3(5, 2.6, 0.5)), at: V3(0, -1.02, 2.85), tilt: -42),
          Room.beam(V3(0, -1.5, 2.9), V3(0, Room.low, 2.9), 0.36), Room.foot(2.9),
          Room.rail(1.2, 5), Room.foot(5),
        ]
    }
    if b.bench != nil {
      b.pose.head = 0
      b.sides = [Side(turn: 1.45)]
    }
    let bar =
      ["barbell", "ez", "cable", "band", "smith"].contains(tool) && grip != "hammer"
      && single.isEmpty
    let across = bar && place != "high" ? Arm.across : nil
    var low = Move.curl.from.arm
    var top = Move.curl.to.arm
    low.along = across
    top.along = across
    if grip == "hammer" {
      (low, top) = (Move.hammer.from.arm, Move.hammer.to.arm)
    }
    if grip == "reverse" {
      low.palm = V3(0, 0.2, -1)
      top.palm = V3(0, -0.45, 0.8)
      top.fore = V3(0.12, 0.7, 0.65)
    }
    if grip == "cross" {
      top.upper = V3(0.3, -1, 0.4)
      top.fore = V3(-0.75, 0.6, 0.8)
      low.upper.x = 0.34
      (low.palm, top.palm, top.grip) = (V3(-1, 0, 0), V3(-0.5, -0.7, -0.4), V3(-0.8, 0.5, 0.5))
    }
    if grip == "drag" {
      top.upper = V3(0.3, -0.75, -0.75)
      top.fore = V3(0.1, 0.05, 1)
      if !bar { (low.upper.x, top.upper.x, top.fore.x) = (0.5, 0.55, 0.3) }
    }
    if place.isEmpty, grip == "narrow" || tool == "ez" { low.upper = V3(0.36, -1, 0.26) }
    if place.isEmpty, grip == "narrow", tool == "barbell" { low.fore.z = 0.45 }
    if bar, b.bench != nil {
      low.upper = V3(0.3, -1, 0.42)
      low.fore = V3(0.1, -1, 0.7)
      top.upper = V3(0.26, -1, 0.4)
      if b.pose.lean < -20 { top.fore = V3(0.1, 0.75, 0.75) }
    }
    if place == "preacher" {
      for i in [0, 1] {
        var arm = i == 0 ? low : top
        arm.upper = V3(-0.12, -0.74, 0.67)
        arm.fore = i == 0 ? V3(-0.06, -0.66, 0.75) : V3(-0.08, 1, 0.34)
        arm.grip = arm.fore
        if grip != "hammer" {
          arm.palm = (i == 0 ? V3(0, 0.75, 0.66) : V3(0, 0.34, -1)) * (grip == "reverse" ? -1 : 1)
        }
        if tool == "dumbbells", single.isEmpty {
          arm.upper.x = 0.02
          arm.fore.x = 0.06
        }
        if i == 0 { low = arm } else { top = arm }
      }
    }
    if place == "spider" {
      low.upper = V3(0.05, -1, 0.04)
      low.fore = V3(0, -1, 0.12)
      top.upper = low.upper
      top.fore = V3(-0.05, 0.25, 1)
      top.grip = top.fore
      top.palm = grip == "hammer" ? V3(-1, 0, 0) : V3(0, 1, -0.25) * (grip == "reverse" ? -1 : 1)
    }
    if place == "high" {
      if tool != "cable" { return nil }
      (low.elbow, top.elbow) = (V3(0, -1, 0), V3(0, -1, 0))
      low.upper = V3(1, 0, 0.1)
      low.fore = V3(1, 0.16, 0.1)
      top.upper = low.upper
      top.fore = V3(-0.5, 0.85, 0.15)
      (low.grip, low.palm) = (low.fore, V3(0, 1, 0))
      (top.grip, top.palm) = (top.fore, V3(-0.75, -0.6, 0))
      var half = b.pose
      half.arm = low
      half.arm.fore = V3(0.35, 1, 0.2)
      (half.arm.grip, half.arm.palm) = (half.arm.fore, V3(-1, 0.35, 0))
      middle = half
    }
    if place == "concentration" {
      b.pose = Room.sitting(38, foot: V3(3, -7.46, 3.6))
      b.pose.knee = V3(0.8, 1, 0.6)
      b.pose.head = 6
      b.pose.hips.y -= 0.2
      b.parts = Room.chair(long: 2.6)
      low = Arm(
        upper: V3(-0.02, -1, 0.12), fore: V3(-0.12, -1, 0.05), elbow: V3(0, 0, -1),
        grip: V3(0, -1, 0.1), palm: V3(-0.3, 0, 1))
      top = low
      top.fore = V3(-0.55, 0.55, 0.7)
      (top.grip, top.palm) = (top.fore, V3(-0.4, 0.5, -0.7))
      (b.turn, b.sides) = (0.2, [Side(turn: 0.9)])
    }
    if place == "behind" {
      low.upper = V3(0.2, -1, -0.45)
      low.fore = V3(0.16, -1, -0.08)
      top.upper = V3(0.2, -1, -0.35)
      top.fore = V3(0.05, 0.5, 1)
      (top.grip, top.palm) = (top.fore, V3(0, 1, -0.5))
    }
    if place != "high", bar || tool == "smith" || tool == "machine" {
      let wide: Float =
        tool == "ez"
        ? 1.35
        : tool == "machine"
          ? 1.5 : grip == "wide" ? 3.4 : grip == "narrow" ? 1.6 : place == "preacher" ? 1.6 : 2.5
      (low.wide, top.wide) = (wide, wide)
      if tool == "ez" {
        low.onCurved()
        top.onCurved()
      }
    }
    if tool == "goblet" || tool == "bell" || tool == "plate" {
      low = Arm(
        upper: V3(0.16, -1, 0.05), fore: V3(-0.36, -0.85, 0.5), elbow: V3(0.4, 0, -1),
        grip: V3(-0.2, -1, 0.3), palm: V3(-1, 0.2, 0))
      top = Arm(
        upper: V3(0.16, -1, 0.15), fore: V3(-0.36, 0.7, 0.62), elbow: V3(0.4, 0, -1),
        grip: V3(-0.2, 0.8, 0.5), palm: V3(-1, -0.2, 0))
    }
    var m = b.move(low, top, ["biceps"], ["forearm"])
    if ["hammer", "reverse"].contains(grip) { (m.main, m.helps) = (["biceps", "forearm"], []) }
    m.kit = kit(tool)
    m.weight = m.kit == .barbell ? 30 : m.kit == .curved ? 25 : kilos(m.kit)
    if let middle { m.keys = [(0.45, middle)] }
    (m.lower, m.lift) = (1.3, 2.2)
    if tool == "cable" || tool == "band" {
      let isBand = tool == "band"
      if isBand, place.isEmpty {
        m.parts += underfoot()
        for i in [0, 1] { if i == 0 { m.from.arm.along = nil } else { m.to.arm.along = nil } }
        m.from.arm.wide = nil
        m.to.arm.wide = nil
      } else {
        let hold =
          !single.isEmpty ? "one" : grip == "hammer" ? "rope" : place == "high" ? "handles" : "bar"
        if place == "high" {
          m.parts +=
            Room.flanks(x: 10, z: 0, y: 6) + [
              Room.handles,
              Part(
                form: .stick(0.05, to: .room, V3(9.9, 6, 0)), on: .hand, at: .zero, look: .steel,
                pair: true),
            ]
        } else {
          let (parts, end) = Room.tower(
            ahead: place == "behind" ? -5.5 : place == "preacher" ? 9 : 5.5, y: -7, steep: false)
          m.parts += parts + Room.held(hold, to: end)
          if grip == "hammer" {
            for i in [0, 1] {
              var arm = i == 0 ? low : top
              arm.upper = V3(0.1, -1, i == 0 ? 0.16 : 0.18)
              arm.fore = i == 0 ? V3(-0.42, -1, 0.45) : V3(-0.42, 0.8, 0.6)
              arm.grip = arm.fore
              if i == 0 { m.from.arm = arm } else { m.to.arm = arm }
            }
          }
        }
      }
    }
    if tool == "machine" {
      guard place == "preacher" else { return nil }
      m.parts += machineCurl + Room.column(-4.6, travel: 2, out: 1)
    }
    if tool == "straps" { return strapArms(curl: true, m) }
    if place == "concentration" {
      m.kit = m.kit == .dumbbells ? .dumbbell : m.kit
      let rest = Arm.at(
        V3(2.6, -2.75, 3.1), elbow: V3(1, 0.4, -0.4), grip: V3(-0.2, -0.3, 1), palm: V3(0, -1, -0.2)
      )
      for i in [0, 1] {
        var p = i == 0 ? m.from : m.to
        p.other {
          $0.arm = rest
          $0.fist = 0.15
        }
        if i == 0 { m.from = p } else { m.to = p }
      }
      return m
    }
    var words = Words(single)
    share(&m, &words)
    return m
  }
  private static let machineCurl = [
    Part(form: .roll(Grip.radius, 4.4), on: .hands, at: .zero, look: .frame),
    Part(
      form: .stick(0.17, to: .room, V3(2.75, -0.27, 3.19)), on: .hands, at: V3(2.2, 0, 0),
      look: .frame, pair: true),
    Room.beam(V3(2.75, -0.27, 3.19), V3(2.75, -1.75, 2.9), 0.24, pair: true, axle: true),
    Room.beam(V3(-2.75, -1.75, 2.9), V3(2.75, -1.75, 2.9), 0.24),
  ]
  /// Leaning on straps with only the elbows working.
  private static func strapArms(curl: Bool, _ old: Move) -> Move {
    var m = old
    let ankle = V3(1.2, -7.3, curl ? 5 : -5)
    let pose = { (lean: Float) -> Pose in
      var p = Pose.plank(ankle: ankle + V3(0, curl ? 0 : 0.3, 0), lean: lean)
      p.toe = curl ? -24 : 20
      p.ball = curl ? 0 : -18
      return p
    }
    var (a, c) = (pose(curl ? -46 : 44), pose(curl ? -30 : 58))
    a.arm = .near(
      V3(curl ? 1.9 : 1.8, 5.6, curl ? 6 : 6), elbow: V3(0.3, -1, 0), grip: V3(0, 0.1, 1),
      palm: curl ? V3(0, 1, 0) : V3(0, -1, 0))
    c.arm = Arm(
      upper: V3(0, 0.1, 1), fore: curl ? V3(-0.05, 1, -0.45) : V3(-0.05, 1, -0.3),
      elbow: V3(0.2, -1, 0.2), grip: V3(0, 1, -0.4), palm: curl ? V3(0, -0.4, -1) : V3(0, 0.4, 1),
      near: true)
    a.arm.hand = nil
    a.arm.onChest = false
    a.arm.upper = V3(0, curl ? 0.1 : 0.1, 1)
    a.arm.fore = V3(-0.05, 0.15, 1)
    m.from = a
    m.to = c
    m.kit = .none
    m.parts = Room.straps(point(a, V3(0, 5.5, 6)).z)
    (m.turn, m.more) = (1.1, [Side(turn: 1.55)])
    return m
  }

  /// Straightening the elbows with the upper arms up, or while lying.
  static func extend(_ w: inout Words) -> Move? {
    let tool = w.one(of: free, or: "goblet")
    let rope = w.has("rope")
    let lies = w.one(of: ["flat", "incline", "decline", "floor"], or: "")
    let single = w.has("one")
    var seat = w.one(of: ["seated", "stool", "kneel"], or: "")
    // A back rest would stop what goes down behind the head.
    if seat == "seated", ["goblet", "bell"].contains(tool) { seat = "stool" }
    var words = Words(lies.isEmpty ? seat : lies)
    var b = base(&words)
    if tool == "straps" {
      return strapArms(curl: false, b.move(Arm(), Arm(), ["triceps"], ["abs"]))
    }
    let neutral = ["dumbbells", "kettlebells", "goblet", "bell"].contains(tool) || rope || single
    let along = neutral ? nil : Arm.across
    var (bent, straight): (Arm, Arm)
    if lies.isEmpty {
      bent = Arm(
        upper: V3(0.16, 1, 0.16), fore: V3(tool == "goblet" ? -0.44 : -0.15, -0.62, -0.8),
        elbow: V3(0.2, 1, 0.5), grip: V3(-0.1, -0.3, -0.95),
        palm: neutral ? V3(-1, 0, 0.1) : V3(0, 1, -0.3), along: along)
      straight = Arm(
        upper: V3(0.12, 1, 0.1), fore: V3(tool == "goblet" ? -0.32 : -0.1, 1, 0.04),
        elbow: V3(0.2, 0.3, 1),
        grip: V3(-0.02, 1, 0), palm: neutral ? V3(-1, 0, 0) : V3(0, 0, 1), along: along)
      b.pose.head = 6
      if b.parts.isEmpty { b.pose.lean = 5 }
      b.sides = [Side(turn: 1.5), Side(turn: 2.6)]
    } else {
      bent = Arm(
        upper: V3(-0.12, 1, -0.3), fore: V3(-0.05, -0.45, -1), elbow: V3(0.1, 1, 0.3),
        grip: V3(0, -0.4, -1), palm: neutral ? V3(-1, 0, 0) : V3(0, 1, -0.4), along: along)
      straight = Arm(
        upper: V3(-0.12, 1, -0.2), fore: V3(-0.05, 1, -0.18), elbow: V3(0.1, 0.3, 1),
        grip: V3(0, 1, 0), palm: neutral ? V3(-1, 0, 0) : V3(0, 0, 1), along: along)
    }
    if !neutral {
      let wide: Float = tool == "ez" ? 1.35 : 1.5
      (bent.wide, straight.wide) = (wide, wide)
      if tool == "ez" {
        bent.onCurved()
        straight.onCurved()
      }
    }
    var m = b.move(bent, straight, ["triceps"], lies.isEmpty ? ["abs"] : [])
    m.kit = kit(tool)
    m.weight = m.kit == .barbell ? 30 : m.kit == .curved ? 25 : tool == "goblet" ? 18 : 10
    if lies.isEmpty { (m.lower, m.lift) = (1.3, 2.2) } else { (m.from, m.to) = (m.to, m.from) }
    if ["cable", "band"].contains(tool) {
      let isBand = tool == "band"
      let away: Float = lies.isEmpty ? -6.5 : -13
      let (parts, end) =
        isBand ? Room.post(ahead: away, y: -6) : Room.tower(ahead: away, y: -7, steep: lies.isEmpty)
      m.parts +=
        parts
        + Room.held(
          single ? "one" : rope ? "rope" : isBand ? "handles" : "bar", to: end, band: isBand)
    }
    if single {
      var words = Words("one")
      share(&m, &words, rest: b.bench != nil ? onBelly : .loose)
    }
    return m
  }

  static func pushdown(_ w: inout Words) -> Move? {
    let grip = w.one(of: ["rope", "bar", "reverse", "one", "cross", "close"], or: "bar")
    let band = w.has("band")
    var m = Move.pushdown
    m.parts = []
    if ["rope", "one", "close"].contains(grip) {
      let rope = Move.all.first { $0.name == "Rope pushdown" }!
      (m.from.arm, m.to.arm) = (rope.from.arm, rope.to.arm)
      if grip == "one" {
        for i in [0, 1] {
          var arm = i == 0 ? m.from.arm : m.to.arm
          arm.fore = i == 0 ? V3(-0.1, 0.35, 0.95) : V3(0, -1, 0.14)
          if i == 0 { m.from.arm = arm } else { m.to.arm = arm }
        }
      }
      if grip == "close" { (m.from.arm.wide, m.to.arm.wide) = (0.75, 0.75) }
    }
    if grip == "reverse" {
      m.from.arm.palm = V3(0, 1, -0.2)
      m.to.arm.palm = V3(0, 0.6, 0.85)
    }
    var (parts, end) = band ? Room.post(ahead: 5.5, y: 11.5) : Room.tower(ahead: 5, y: 12)
    if grip == "cross" {
      for i in [0, 1] {
        var arm = i == 0 ? m.from.arm : m.to.arm
        arm.wide = nil
        arm.along = nil
        arm.upper = V3(0.5, -0.8, 0.35)
        arm.fore = i == 0 ? V3(-1, 0.3, 0.45) : V3(0.45, -1, 0.3)
        (arm.grip, arm.palm) = (arm.fore, i == 0 ? V3(0, -0.3, -1) : V3(0, 0.2, -1))
        if i == 0 { m.from.arm = arm } else { m.to.arm = arm }
      }
      m.parts =
        Room.flanks(x: 9, z: 1, y: 10) + [
          Room.handles,
          Part(
            form: .stick(0.05, to: .room, V3(-8.9, 10, 1)), on: .hand, at: .zero, look: .steel,
            pair: true),
        ]
      return m
    }
    parts += Room.held(
      grip == "reverse" ? "bar" : grip == "rope" ? "rope" : grip, to: end, band: band)
    m.parts = parts
    m.weight = 25
    if grip == "one" {
      var words = Words("one")
      share(&m, &words)
    }
    return m
  }

  static func kickback(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["dumbbells", "cable", "band"], or: "dumbbells")
    var b = base(&w)
    if b.pose.lean < 30 {
      var bent = Words("bent")
      b = base(&bent)
    }
    b.pose.lean += 8
    let low = Arm(
      upper: V3(0.16, 0.2, -1), fore: V3(0.02, -1, 0.14), elbow: V3(0, 1, -0.4),
      grip: V3(0, -1, 0), palm: V3(-1, 0, 0))
    var top = low
    top.fore = V3(0.1, 0.12, -1)
    top.grip = top.fore
    var m = b.move(low, top, ["triceps"], ["deltoids"])
    m.kit = kit(tool)
    m.weight = 8
    (m.lower, m.lift, m.turn, m.more) = (1.2, 2, 1.55, [Side(turn: 1.0)])
    let single = w.has("one")
    if tool != "dumbbells" {
      m.from.arm.upper.x = 0.3
      m.to.arm.upper.x = 0.3
      let (parts, end) = tool == "band" ? Room.post(ahead: 8, y: -2) : Room.tower(ahead: 8, y: -4)
      m.parts += parts + Room.held(single ? "one" : "handles", to: end, band: tool == "band")
    }
    if single {
      var words = Words("one")
      share(
        &m, &words,
        rest: Arm(
          upper: V3(0.35, -1, 0.35), fore: V3(-0.15, -0.8, -0.25), elbow: V3(1, 0, 0),
          grip: V3(0, -1, 0), palm: V3(-0.6, 0, -0.8)))
    }
    return m
  }

  // MARK: Shoulders

  static func raise(_ w: inout Words) -> Move? {
    let way = w.one(of: ["side", "front", "rear", "y", "scap", "lean"], or: "side")
    let tool = w.one(of: free, or: "dumbbells")
    let single = w.one(of: ["one", "alt"], or: "")
    let top = w.has("overhead")
    var b = base(&w)
    if way == "rear", b.pose.foot.z > 3 {
      // Folded over the thighs, the arms down beside the calves.
      b.pose = Room.sitting(58, foot: V3(1.2, -7.46, 3.6))
      b.pose.knee = V3(0.05, 1, 0.6)
      b.pose.head = -14
      b.pose.hips.y -= 0.3
      b.parts = Room.chair(long: 2.6)
    } else if way == "rear", b.pose.lean < 30 {
      var bent = Words("bent")
      b = base(&bent)
      b.pose.lean = 68
    }
    if b.bench != nil { b.pose.head = 0 }
    var low = Move.raise.from.arm
    var up = Move.raise.to.arm
    var (main, helps) = (["deltoids"], ["trapezius"])
    let two = ["barbell", "ez", "plate", "bell", "goblet", "stick"].contains(tool)
    switch way {
    case "front":
      let bar = ["barbell", "ez", "stick"].contains(tool)
      let palm = two && !bar ? V3(-1, 0, 0) : V3(0, 0, -1)
      low.upper = V3(0.16, -1, b.pose.lean > 30 ? 0.14 : 0.1)
      low.fore = V3(two && !bar ? -0.35 : 0.02, -1, 0.3)
      (low.grip, low.palm) = (V3(0, -1, 0.2), palm)
      up.upper = V3(0.1, top ? 1 : 0.06, top ? 0.25 : 1)
      up.fore = V3(two && !bar ? -0.35 : 0.02, top ? 1 : 0.12, top ? 0.2 : 1)
      (up.grip, up.palm) = (
        up.fore, two && !bar ? V3(-1, 0, 0) : top ? V3(0, -0.1, 1) : V3(0, -1, 0.1)
      )
      up.elbow = V3(0.6, -1, 0)
      if b.bench != nil {
        // Beside the bench, not into it.
        low.upper = V3(0.62, -1, 0.05)
        low.fore = V3(0.12, -1, 0.3)
      }
      if tool == "band" || tool == "plate" { (low.upper.z, low.fore.z) = (0.4, 0.4) }
      if bar || tool == "cable" {
        (low.along, up.along) = (Arm.across, Arm.across)
        (low.wide, up.wide) = (1.9, 1.9)
        if top { (low.upper.z, low.fore.z) = (0.3, 0.6) }
      }
      helps = ["trapezius", "chest"]
    case "rear", "y":
      low = Arm(
        upper: V3(0.1, -1, 0.04), fore: V3(-0.02, -1, 0.1), elbow: V3(0.8, 0, -1),
        grip: V3(0, -1, 0), palm: V3(-1, 0, 0))
      let turn = about(V3(1, 0, 0), b.pose.lean)
      if way == "rear" {
        up.upper = V3(1, -0.02, 0.05)
        up.fore = V3(1, -0.1, 0.12)
        (up.grip, up.palm) = (up.fore, V3(-0.05, -1, 0))
        up.elbow = V3(0, 1, -0.3)
        main = ["deltoids", "upper-back"]
      } else {
        up.upper = turn.act(V3(0.75, 1, 0.14))
        up.fore = turn.act(V3(0.55, 1, 0.2))
        (up.grip, up.palm) = (up.fore, V3(-1, -0.2, 0))
        up.elbow = turn.act(V3(1, 0, -0.6))
        main = ["trapezius", "deltoids"]
        helps = ["upper-back"]
      }
    case "scap":
      up.upper = V3(0.8, 0.02, 0.7)
      up.fore = V3(0.72, 0.05, 0.85)
      (up.grip, up.palm) = (up.fore, V3(-0.75, 0.2, 0.7))
    case "lean":
      b.pose.side = 0
    default: break
    }
    if top, way == "side" {
      up.upper = V3(0.42, 1, 0.12)
      up.fore = V3(0.12, 1, 0.12)
      (up.grip, up.palm) = (up.fore, V3(-0.2, 0, 1))
    }
    var m = b.move(low, up, main, helps)
    if way == "front", top, !(two && tool != "barbell" && tool != "ez") {
      var half = b.pose
      half.arm = up
      half.arm.upper = V3(0.1, 0.06, 1)
      half.arm.fore = V3(0.02, 0.12, 1)
      (half.arm.grip, half.arm.palm) = (half.arm.fore, V3(0, -1, 0.1))
      m.keys = [(0.44, half)]
    }
    m.kit = kit(tool)
    m.weight = m.kit == .barbell ? 25 : m.kit == .plate ? 10 : 8
    (m.lower, m.lift) = (1.3, 2.2)
    if b.parts.isEmpty, b.pose.lean < 30 {
      (m.turn, m.more) = (way == "front" ? 0.9 : 0.4, [Side(turn: 1.4)])
    }
    switch tool {
    case "machine":
      guard way == "side" else { return nil }
      return raiseMachine(m)
    case "cable", "band":
      let isBand = tool == "band"
      if way == "front" || way == "y" || way == "scap" {
        let ahead: Float = way == "front" ? -5 : 6
        if isBand {
          m.parts += underfoot()
        } else {
          let (parts, end) = Room.tower(ahead: ahead, y: -7)
          m.parts += parts + Room.held(way == "front" ? "bar" : "handles", to: end)
        }
      } else if !single.isEmpty {
        let height: Float = way == "rear" && b.pose.lean < 30 ? 5 : -7
        let (parts, end) = isBand ? Room.post(left: -7, y: height) : Room.tower(left: -7, y: height)
        for i in [0, 1] {
          var arm = i == 0 ? m.from.arm : m.to.arm
          if way == "side", i == 0 {
            arm.upper = V3(0.1, -1, 0.3)
            arm.fore = V3(-0.45, -1, 0.55)
          }
          if i == 0 { m.from.arm = arm } else { m.to.arm = arm }
        }
        m.parts += parts + Room.held("one", to: end + V3(0, 0, way == "side" ? 0 : 0), band: isBand)
        if way == "side" { m.parts = shifted(m.parts, V3(0, 0, 1.4)) }
      } else if isBand {
        m.parts += underfoot()
      } else {
        // Each hand takes the cable from the other side.
        if !b.parts.isEmpty, way == "side" { return nil }
        m.parts +=
          Room.flanks(x: 9, z: 1.6, y: way == "rear" ? -6.5 : -7) + [
            Room.handles,
            Part(
              form: .stick(0.05, to: .room, V3(-8.9, way == "rear" ? -6.5 : -7, 1.6)), on: .hand,
              at: .zero, look: .steel, pair: true),
          ]
        if way == "side" {
          m.from.arm.upper = V3(0.1, -1, 0.3)
          m.from.arm.fore = V3(-0.1, -1, 0.5)
        }
      }
    case "smith", "straps", "landmine": return nil
    default: break
    }
    var words = Words(single)
    share(&m, &words, rest: b.bench != nil ? onBelly : .loose)
    return m
  }
  static func shifted(_ parts: [Part], _ by: V3) -> [Part] {
    parts.map { part in
      var part = part
      if case .room = part.on { part.at += by }
      switch part.form {
      case .beam(let thick, let end): part.form = .beam(thick, to: end + by)
      case .stick(let thick, .room, let end): part.form = .stick(thick, to: .room, end + by)
      default: break
      }
      return part
    }
  }
  /// Pads on the outside of the arms that swing with them.
  private static func raiseMachine(_ old: Move) -> Move {
    var m = old
    (m.from.lean, m.to.lean) = (0, 0)
    m.from.arm = Arm(
      upper: V3(0.3, -1, 0.02), fore: V3(-0.05, 0.05, 1), elbow: V3(0, -1, 0), grip: V3(0, 0, 1),
      palm: V3(-1, 0, 0))
    m.to.arm = Arm(
      upper: V3(1, -0.03, 0.05), fore: V3(-0.05, 0.05, 1), elbow: V3(0.4, -1, 0), grip: V3(0, 0, 1),
      palm: V3(-0.05, -1, 0))
    m.parts +=
      [
        Part(
          form: .stick(0.4, to: .limb("arm"), V3(2.35, -1.1, 0)), on: .limb("arm"),
          at: V3(1.54, -0.2, 0), look: .pad, pair: true),
        Part(
          form: .stick(0.17, to: .room, V3(2.03, 2, -2.3)), on: .limb("arm"),
          at: V3(1.54, -0.2, 0), look: .steel, pair: true),
        Room.beam(V3(-2.4, 2, -2.4), V3(2.4, 2, -2.4), axle: true),
        Room.beam(V3(0, 2, -2.4), V3(0, Room.low, -2.4)), Room.rail(-2.4, 1), Room.foot(-2.4),
      ] + Room.column(-4.8, travel: 2, out: 1)
    return m
  }

  static func upright(_ w: inout Words) -> Move? {
    let tool = w.one(
      of: ["barbell", "ez", "dumbbells", "kettlebells", "bell", "cable", "band", "smith"],
      or: "barbell")
    let rope = w.has("rope")
    if tool == "smith", w.has("one") { return nil }
    let b = base(&w)
    let bar = ["barbell", "ez", "cable", "smith"].contains(tool) && !rope
    var low = Arm(
      upper: V3(0.3, -1, 0.14), fore: V3(-0.15, -1, 0.3), elbow: V3(1, 0, -0.4),
      grip: V3(0, -1, 0.1), palm: V3(0, 0, -1), along: Arm.across)
    var top = Arm(
      upper: V3(1, -0.02, 0.42), fore: V3(-0.62, -0.62, 0.5), elbow: V3(1, 0.6, 0),
      grip: V3(-0.2, -0.9, 0.3), palm: V3(0, -0.2, -1), along: Arm.across)
    if bar { (low.wide, top.wide) = (2.1, 2.1) }
    if bar { (low.upper.z, low.fore.z) = (0.32, 0.44) }
    if tool == "ez" {
      low.onCurved()
      top.onCurved()
      top.upper = V3(0.8, -0.2, 0.62)
      top.fore = V3(-0.8, -0.5, 0.75)
    }
    if tool == "band" { (low.upper.z, low.fore.z) = (0.42, 0.42) }
    if tool == "bell" || rope {
      low.upper.z = 0.4
      low.fore = V3(-0.45, -1, 0.45)
      top.fore = V3(-0.95, -0.4, 0.3)
    }
    var m = b.move(low, top, ["deltoids", "trapezius"], ["biceps"])
    m.kit = kit(tool)
    m.weight = m.kit == .barbell ? 35 : m.kit == .curved ? 30 : 12
    (m.lower, m.lift, m.turn, m.more) = (1.3, 2.1, 0.4, [Side(turn: 1.4)])
    switch tool {
    case "cable":
      let (parts, end) = Room.tower(ahead: 3.6, y: -7.2)
      m.parts += parts + Room.held(rope ? "rope" : "bar", to: end)
    case "band": m.parts += underfoot()
    case "smith": m.parts += Room.guides(1.6)
    default: break
    }
    share(&m, &w)
    return m
  }

  static func shrug(_ w: inout Words) -> Move? {
    let tool = w.one(
      of: [
        "barbell", "dumbbells", "kettlebells", "trap", "smith", "cable", "band", "plate", "none",
      ], or: "dumbbells")
    let behind = w.has("behind")
    let bent = w.has("bent")
    let b =
      bent
      ? {
        var words = Words("bent")
        return base(&words)
      }() : base(&w)
    let bar = ["barbell", "smith", "cable"].contains(tool)
    var arm = Arm(
      upper: V3(0.24, -1, behind ? -0.24 : 0.08), fore: V3(0.12, -1, behind ? -0.3 : 0.2),
      elbow: V3(0.3, 0, -1), grip: V3(0, -1, 0), palm: bar ? V3(0, 0, -1) : V3(-1, 0, 0),
      along: bar ? Arm.across : nil)
    if bar { arm.wide = tool == "cable" ? 2.5 : 2.9 }
    if tool == "trap" {
      arm.wide = 3.2
      arm.along = V3(0, 0, 1)
    }
    var m = b.move(arm, arm, ["trapezius"], ["forearm", "upper-back"])
    m.from.shrug = -0.1
    m.to.shrug = 0.45
    m.kit = tool == "trap" ? .trap : kit(tool)
    m.weight = m.kit == .barbell ? 90 : m.kit == .trap ? 105 : 26
    (m.lower, m.lift, m.stay, m.turn, m.more) = (
      1.1, 1.6, 0.7, 0.4, [Side(turn: 2.7), Side(turn: 1.5)]
    )
    switch tool {
    case "smith": m.parts += Room.guides(1.4)
    case "cable":
      let (parts, end) = Room.tower(ahead: 3.6, y: -7.2)
      m.parts += parts + Room.held("bar", to: end)
    case "band": m.parts += underfoot()
    default: break
    }
    return m
  }

  static func rotate(_ w: inout Words) -> Move? {
    let inward = w.has("in")
    let tool = w.one(of: ["cable", "band", "dumbbells"], or: "cable")
    let high = w.has("high")
    var b = base(&w)
    b.turn = 0.2
    b.sides = [Side(turn: 0.2, tilt: 0.7, close: Side.arms)]
    let upper = high ? V3(1, 0, 0.1) : V3(0.14, -1, 0.02)
    let turned = high ? V3(0.05, 1, 0.1) : V3(0.95, 0, 0.55)
    let across = high ? V3(0.05, -0.15, 1) : V3(-0.72, 0, 0.72)
    let arm = { (fore: V3) -> Arm in
      Arm(
        upper: upper, fore: fore, elbow: high ? V3(1, 0, 0) : V3(0, -1, -0.2), grip: fore,
        palm: high ? unit(simd_cross(V3(1, 0, 0), fore)) : unit(simd_cross(V3(0, 1, 0), fore)) * -1)
    }
    let (a, c) = inward ? (arm(turned), arm(across)) : (arm(across), arm(turned))
    var m = b.move(a, c, ["deltoids"], ["upper-back"])
    m.weight = 10
    (m.lower, m.lift) = (1.3, 2)
    if tool == "dumbbells" {
      m.kit = .dumbbells
      m.weight = 5
    } else if high {
      let (parts, end) = tool == "band" ? Room.post(ahead: 8, y: 4) : Room.tower(ahead: 8, y: 4)
      m.parts += parts + Room.held("one", to: end, band: tool == "band")
    } else {
      let left: Float = inward ? 7.5 : -7.5
      let (parts, end) =
        tool == "band" ? Room.post(left: left, y: 3.2) : Room.tower(left: left, y: 3.2)
      m.parts += shifted(parts + Room.held("one", to: end, band: tool == "band"), V3(0, 0, 2.2))
    }
    var words = Words("one")
    share(&m, &words)
    return m
  }

  static func facepull(_ w: inout Words) -> Move? {
    let tool = w.one(of: ["cable", "band", "apart"], or: "cable")
    var b = base(&w, lean: -3)
    b.turn = 2.5
    b.sides = [Side(turn: 1.4), Side(turn: 0.5)]
    if tool == "apart" {
      // An elastic between the hands.
      let start = Arm(
        upper: V3(0.05, 0, 1), fore: V3(0.02, 0.05, 1), elbow: V3(1, -0.4, 0), grip: V3(0, 0, 1),
        palm: V3(-0.2, -1, 0))
      let apart = Arm(
        upper: V3(1, 0, 0.12), fore: V3(1, 0.02, 0.24), elbow: V3(0, -0.5, -1), grip: V3(1, 0, 0.2),
        palm: V3(0, -1, 0))
      var m = b.move(start, apart, ["deltoids", "upper-back"], ["trapezius"])
      m.parts += [
        Room.handles,
        Part(form: .stick(0.09, to: .hands, .zero), on: .hand, at: .zero, look: .band, pair: true),
      ]
      (m.lower, m.lift, m.turn, m.more) = (1.2, 1.9, 0.5, [Side(turn: 2.5)])
      return m
    }
    let start = Arm(
      upper: V3(-0.02, 0.1, 1), fore: V3(-0.12, 0.2, 1), elbow: V3(1, -0.4, 0), grip: V3(0, 0.2, 1),
      palm: V3(-1, 0, 0))
    let face = Arm(
      upper: V3(1, 0.04, 0.02), fore: V3(-0.42, 0.55, 0.8), elbow: V3(1, 0, -0.5),
      grip: V3(-0.3, 0.6, 0.7), palm: V3(-0.8, 0.1, -0.4))
    var m = b.move(start, face, ["deltoids", "upper-back"], ["trapezius", "biceps"])
    let (parts, end) = tool == "band" ? Room.post(ahead: 10, y: 8.5) : Room.tower(ahead: 10, y: 9)
    m.parts += parts + Room.held(tool == "band" ? "handles" : "rope", to: end, band: tool == "band")
    if tool != "band" {
      let last = m.parts.count
      m.parts.replaceSubrange((last - 4)..., with: Room.rope(to: end, long: 3.7))
    }
    m.weight = 25
    (m.lower, m.lift) = (1.3, 2.1)
    return m
  }

}
