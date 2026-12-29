import simd

/// Exercises that start as another one and are done in their own way.
extension Patterns {
  static let variants: [String: Make] = [
    "free": { w in
      let name = w.first()
      return freeArms(name, &w) ?? freePush(name, &w) ?? freeTrunk(name, &w) ?? freeLegs(name, &w)
        ?? freeMore(name, &w)
    }
  ]

  /// An arm in the directions of the chest: x out, y towards the head, z ahead.
  static func along(
    _ upper: V3, _ fore: V3, elbow: V3 = V3(0, 0, -1), palm: V3 = V3(-1, 0, 0)
  ) -> Arm {
    Arm(upper: upper, fore: fore, elbow: elbow, grip: fore, palm: palm, near: true)
  }
  static func each(_ m: inout Move, _ change: (inout Pose) -> Void) {
    change(&m.from)
    change(&m.to)
    for i in m.keys.indices { change(&m.keys[i].1) }
    for i in m.back.indices { change(&m.back[i].1) }
  }
  /// The same way back, at the same pace.
  static func there(_ first: Pose, _ rest: [(Double, Pose)], like m: Move) -> Move {
    var n = chain(first, rest)
    n.timed = false
    n.lift = n.lower
    (n.main, n.helps, n.kit, n.weight) = (m.main, m.helps, m.kit, m.weight)
    (n.parts, n.bench, n.turn, n.more, n.stay) = (m.parts, m.bench, m.turn, m.more, m.stay)
    return n
  }

  // MARK: Shoulders and arms

  private static func freeArms(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "ytw", "tyi", "retract", "angel":
      return letters(name, &w)
    case "leaning": return leaning(&w)
    case "sidefront", "frontside":
      guard let side = Patterns.move("raise side dumbbells"),
        let front = Patterns.move("raise front dumbbells")
      else { return nil }
      let (low, out, ahead) = (side.from, side.to, front.to)
      let m =
        name == "sidefront"
        ? there(low, [(1.3, out), (1.5, low), (1.3, ahead)], like: side)
        : there(low, [(1.3, out), (1.1, ahead)], like: side)
      return m
    case "cuban":
      let palms = V3(0, 0, -1)
      let hang = Arm(
        upper: V3(0.3, -1, 0.1), fore: V3(0.1, -1, 0.15), elbow: V3(1, 0, -0.3),
        grip: V3(0.1, -1, 0.1), palm: palms)
      let high = Arm(
        upper: V3(1, -0.05, 0.1), fore: V3(0.02, -1, 0.2), elbow: V3(1, 0, -0.2),
        grip: V3(0, -1, 0.2), palm: palms)
      let half = Arm(
        upper: V3(1, -0.03, 0.12), fore: V3(0.02, -0.1, 1), elbow: V3(1, 0, -0.2),
        grip: V3(0, -0.1, 1), palm: V3(0, -1, -0.1))
      let up = Arm(
        upper: V3(1, 0, 0.12), fore: V3(-0.02, 1, 0.12), elbow: V3(1, -0.3, 0),
        grip: V3(0, 1, 0.1), palm: V3(0, -0.1, 1))
      let top = Arm(
        upper: V3(0.4, 1, 0.1), fore: V3(0, 1, 0), elbow: V3(1, 0, 0),
        grip: V3(0, 1, 0), palm: V3(0, 0, 1))
      let b = standing()
      let at = { (arm: Arm) -> Pose in
        var p = b.pose
        p.arm = arm
        return p
      }
      var like = b.move(hang, top, ["deltoids"], ["trapezius", "triceps"])
      (like.kit, like.weight) = (.dumbbells, 6)
      return there(
        at(hang), [(0.9, at(high)), (0.5, at(half)), (0.5, at(up)), (0.9, at(top))], like: like)
    case "bradford":
      let bells = w.has("dumbbells")
      let tool = bells ? "dumbbells" : "barbell"
      guard let ahead = Patterns.move("overhead " + tool),
        let behind = Patterns.move("overhead behind barbell")
      else { return nil }
      var m = ahead
      var over = ahead.to
      over.arm.hand!.y = 10.4
      if bells {
        m.to.arm = Arm.at(
          V3(3.6, 7.4, -1.1), elbow: V3(0.6, -1, -0.2), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
      } else {
        m.to = behind.from
        m.from.arm.hand!.x = m.to.arm.hand!.x
        over.arm.hand!.x = m.to.arm.hand!.x
      }
      m.keys = [(0.5, over)]
      (m.main, m.helps, m.lower, m.lift) = (["deltoids"], ["triceps", "trapezius"], 2, 2)
      return m
    case "openers":
      var m = standing().move(
        along(V3(0.15, -1, 0), V3(-0.15, 0.05, 1), elbow: V3(0, -1, -0.2), palm: V3(0, 1, 0)),
        along(V3(0.2, -1, -0.12), V3(0.95, 0.05, 0.6), elbow: V3(0, -1, -0.2), palm: V3(0, 1, 0)),
        ["deltoids"], ["trapezius", "upper-back"])
      m.parts = [
        Room.handles,
        Part(
          form: .stick(0.09, to: .hands, .zero), on: .hand, at: .zero, look: .band, pair: true),
      ]
      (m.lower, m.lift, m.turn) = (1.2, 2, 0.5)
      return m
    case "worlds":
      guard var m = Patterns.move("fly dumbbells flat") else { return nil }
      let sweep = { (deg: Float) -> Arm in
        let a = deg * .pi / 180
        let way = V3(sin(a), -cos(a), 0.12)
        return along(
          way, way + V3(0, 0, 0.14), elbow: V3(cos(a), sin(a), -0.6), palm: V3(-0.02, 0, 1))
      }
      var p = m.from
      m.keys = [Float(50), 90, 125].enumerated().map { i, deg in
        p.arm = sweep(deg)
        return (Float(i + 1) / 4, p)
      }
      m.from.arm = sweep(14)
      m.to.arm = sweep(160)
      (m.weight, m.lower, m.lift) = (6, 2.6, 2.6)
      (m.main, m.helps) = (["chest"], ["deltoids", "upper-back"])
      return m
    case "zottman": return zottman(&w)
    case "curlpress":
      guard let curl = Patterns.move("curl dumbbells") else { return nil }
      let at = { (upper: V3, fore: V3, palm: V3) -> Pose in
        var p = curl.from
        p.arm = Arm(
          upper: upper, fore: fore, elbow: upper.y < 0 ? V3(0.2, 0, -1) : V3(1, -0.4, 0),
          grip: fore, palm: palm)
        return p
      }
      let rack = at(V3(0.3, -1, 0.3), V3(0.1, 1, 0.35), V3(-0.8, 0.2, -0.6))
      let bend = at(V3(0.26, -1, 0.12), V3(0.16, 0.05, 1), V3(-0.4, 1, 0))
      let half = at(V3(0.95, 0.05, 0.4), V3(-0.05, 1, 0.05), V3(-1, 0, 0.3))
      let top = at(V3(0.35, 1, 0.1), V3(0, 1, 0), V3(-1, 0, 0.3))
      var low = curl.from
      low.arm = at(V3(0.22, -1, 0.05), V3(0.15, -1, 0.2), V3(-0.3, 0, 1)).arm
      var m = there(low, [(0.8, bend), (0.8, rack), (0.5, half), (0.7, top)], like: curl)
      (m.main, m.helps) = (["biceps", "deltoids"], ["triceps", "forearm"])
      return m
    case "dropcurl":
      guard var m = Patterns.move("curl dumbbells") else { return nil }
      let (low, top) = (m.from, m.to)
      m.from = low
      m.from.other { $0.arm = top.arm }
      m.to = m.from.mirrored
      var still = top
      still.other { _ in }
      m.keys = [(0.5, still)]
      (m.lower, m.lift) = (3, 3)
      return m
    case "lyingcurl":
      guard var m = Patterns.move("press flat dumbbells") else { return nil }
      m.from.arm = Arm(
        upper: V3(0.42, -0.9, 0.5), fore: V3(0.1, -0.3, 1), elbow: V3(0.2, -1, -0.4),
        grip: V3(0.1, -0.3, 1), palm: V3(0, 1, 0.3))
      m.to.arm = Arm(
        upper: V3(0.42, -0.9, 0.42), fore: V3(0, 1, 0.12), elbow: V3(0.2, -1, -0.4),
        grip: V3(0, 1, 0.12), palm: V3(0, 0.12, -1))
      (m.main, m.helps, m.weight, m.lower, m.lift) = (["biceps"], ["forearm"], 9, 1.2, 2.2)
      return m
    case "pronated":
      guard var m = Patterns.move("extension flat dumbbells") else { return nil }
      each(&m) {
        let along = $0.arm.grip
        $0.arm.palm = V3(0, -along.z, along.y)
        $0.arm.upper.x += 0.14
      }
      return m
    case "pulldownback":
      // Bent over, the weights go along the body to the hips.
      guard var m = Patterns.move("row bent dumbbells") else { return nil }
      m.from.arm = Arm(
        upper: V3(0.12, -1, 0.35), fore: V3(0.06, -1, 0.45), elbow: V3(0.3, 0, -1),
        grip: V3(0, -1, 0.4), palm: V3(-1, 0, 0))
      m.to.arm = Arm(
        upper: V3(0.3, -0.6, -0.8), fore: V3(0.12, -0.75, -0.65), elbow: V3(0.3, 0.6, -0.7),
        grip: V3(0, -0.75, -0.65), palm: V3(-1, 0, 0))
      (m.main, m.helps, m.weight) = (["upper-back"], ["deltoids", "triceps"], 10)
      return m
    case "backshrug":
      guard var m = Patterns.move("row prone dumbbells") else { return nil }
      m.to = m.from
      (m.from.reach, m.to.reach) = (0.7, -0.15)
      (m.main, m.helps) = (["upper-back", "trapezius"], [])
      (m.lower, m.lift) = (1.2, 2)
      return m
    case "snatchshrug":
      guard var m = Patterns.move("shrug barbell") else { return nil }
      each(&m) {
        $0.arm.wide = 4.9
        $0.arm.upper.x = 0.75
        $0.arm.fore.x = 0.75
        $0.arm.fore.z += 0.06
      }
      return m
    default: return nil
    }
  }

  /// Letters made with the arms, chest down on a pad, on the floor or standing.
  private static func letters(_ name: String, _ w: inout Words) -> Move? {
    let bells = w.has("dumbbells")
    let y = along(
      V3(0.62, 1, -0.1), V3(0.55, 1, -0.05), elbow: V3(1, -0.6, -0.2), palm: V3(-1, 0.6, 0))
    let t = along(V3(1, 0.02, -0.14), V3(1, 0.05, -0.05), elbow: V3(0, -1, -0.3), palm: V3(0, 1, 0))
    let bent = along(
      V3(1, -0.5, -0.2), V3(0.25, 1, -0.12), elbow: V3(0.6, -1, 0), palm: V3(-1, 0.25, 0))
    if name == "tyi" {
      let b = standing()
      let at = { (arm: Arm) -> Pose in
        var p = b.pose
        (p.arm, p.fist) = (arm, 0)
        return p
      }
      let down = at(along(V3(0.25, -1, 0), V3(0.15, -1, 0.1), palm: V3(-1, 0, 0)))
      let out = along(
        V3(1, 0.02, 0.06), V3(1, 0.05, 0.12), elbow: V3(0, -1, -0.3), palm: V3(-0.1, 0, 1))
      let wide = along(
        V3(0.62, 1, 0.05), V3(0.55, 1, 0.1), elbow: V3(1, -0.6, 0), palm: V3(-0.6, 0.35, 0.7))
      let high = along(
        V3(0.22, 1, 0.05), V3(0.1, 1, 0.1), elbow: V3(1, 0, 0), palm: V3(-1, 0.1, 0.2))
      let like = b.move(.loose, .loose, ["deltoids", "trapezius"], ["upper-back"])
      return there(
        down, [(1.3, at(out)), (0.9, at(wide)), (0.8, at(high))], like: like)
    }
    if name == "ytw" {
      guard var m = Patterns.move(bells ? "raise y prone dumbbells" : "raise y prone") else {
        return nil
      }
      var hang = m.from
      hang.arm = along(V3(0.12, -0.62, 0.79), V3(0.02, -0.55, 0.84), elbow: V3(1, 0, -0.3))
      let at = { (arm: Arm) -> Pose in
        var p = hang
        p.arm = arm
        return p
      }
      let parts = m.parts
      m = there(
        hang, [(1.4, at(y)), (1.1, at(t)), (1.1, at(bent))], like: m)
      m.parts = parts
      (m.main, m.helps) = (["trapezius", "deltoids"], ["upper-back"])
      return m
    }
    guard var m = Patterns.move("superman arms") else { return nil }
    let low = m.from
    if name == "retract" {
      each(&m) {
        $0.leg = low.leg
        $0.bend = 0
        $0.head = -8
        $0.arm = along(V3(1, 0, -0.02), V3(1, 0, -0.02), elbow: V3(0, -1, 0), palm: V3(0, 0, 1))
      }
      m.from.reach = 0.3
      m.to.arm = along(
        V3(1, 0.02, -0.14), V3(1, 0.02, -0.12), elbow: V3(0, -1, 0), palm: V3(0, 0, 1))
      m.to.reach = -0.3
      (m.main, m.helps) = (["trapezius"], ["upper-back", "deltoids"])
    } else {
      let sweep = { (deg: Float) -> Pose in
        var p = low
        (p.bend, p.head) = (-10, -14)
        let a = deg * .pi / 180
        let way = V3(sin(a), -cos(a), -0.2)
        p.arm = along(
          way, way + V3(0, 0, 0.06), elbow: V3(cos(a), sin(a), -0.6), palm: V3(-0.02, 0, 1))
        return p
      }
      (m.from, m.to) = (sweep(18), sweep(158))
      m.keys = [(0.25, sweep(52)), (0.5, sweep(88)), (0.75, sweep(122))]
      (m.main, m.helps) = (["upper-back", "deltoids"], ["trapezius", "lower-back"])
      (m.lower, m.lift) = (2.4, 2.4)
    }
    m.parts = [Part(form: .box(V3(14, 0.08, 20)), at: V3(0, Room.floor - 0.02, 0))]
    return m
  }

  /// Holding on to a post and leaning out to the side.
  private static func leaning(_ w: inout Words) -> Move? {
    guard var m = Patterns.move("raise side dumbbells one") else { return nil }
    each(&m) {
      $0.roll = -14
      $0.hips = V3(1.7, -0.6, 0)
      $0.load = nil
      $0.other {
        $0.arm = .at(
          V3(3.3, 4.9, 0.55), elbow: V3(0, -1, -0.3), grip: V3(0.8, 0, 0.6),
          palm: V3(0.6, 0, -0.8),
          along: V3(0, 1, 0))
        $0.fist = 1
      }
    }
    m.parts = [
      Room.beam(V3(-3.3, Room.low, 0.55), V3(-3.3, 9, 0.55), 0.34),
      Room.beam(V3(-3.3, Room.low, -2), V3(-3.3, Room.low, 3)),
      Room.beam(V3(-5, Room.low, 0.55), V3(-3, Room.low, 0.55)),
    ]
    return m
  }

  /// Up with the palms up, down with the palms down.
  private static func zottman(_ w: inout Words) -> Move? {
    guard var m = Patterns.move(w.has("preacher") ? "curl preacher dumbbells" : "curl dumbbells")
    else { return nil }
    let turned = { (p: Pose, way: Float) -> Pose in
      var p = p
      let inward = V3(-1, 0, 0)
      p.arm.palm = way == 0.5 ? inward : -p.arm.palm
      return p
    }
    let (low, top) = (m.from, m.to)
    m.lift = 1.2
    m.lower = 1.2
    m.back = [
      (0.14, turned(top, 0.5)), (0.28, turned(top, 1)), (0.8, turned(low, 1)),
      (0.9, turned(low, 0.5)),
    ]
    m.lift = 3.6
    m.helps = ["forearm"]
    return m
  }

  // MARK: Pushing and pulling one's own weight

  private static let palmAt = Room.floor + 0.36
  private static func plank(_ shoulder: Float, toes: V3 = V3(1.1, -6.36, -6.4)) -> Pose {
    var p = Pose.plank(ankle: toes, lean: acos((shoulder - toes.y) / 13.29) * 180 / .pi)
    (p.toe, p.ball, p.fist, p.head) = (72, -68, -1, -14)
    return p
  }

  private static func freePush(_ name: String, _ w: inout Words) -> Move? {
    guard var m = Patterns.move("pushup") else { return nil }
    let (up, down) = (m.from, m.to)
    let z = up.arm.hand!.z
    switch name {
    case "deficit":
      let rise: Float = 1.3
      let bars = w.has("bars")
      (m.from, m.to) = (plank(palmAt + rise + 5), plank(palmAt + rise + 0.75))
      each(&m) {
        $0.arm = up.arm
        $0.arm.hand = V3(3.3, palmAt + rise, z)
        if bars {
          $0.arm = .at(
            V3(3.3, Room.floor + rise + 0.2, z), elbow: V3(0.6, 0.3, -1), grip: V3(0, -1, 0),
            palm: V3(-1, 0, 0), along: V3(0, 0, 1))
          $0.fist = 1
        }
      }
      if bars {
        let y = Room.floor + rise + 0.2
        m.parts += [
          Part(
            form: .stick(Grip.radius, to: .room, V3(3.3, y, z + 1.3)), at: V3(3.3, y, z - 1.3),
            look: .steel, pair: true),
          Room.beam(V3(2.1, Room.low, z - 1.3), V3(4.5, Room.low, z - 1.3), 0.3, pair: true),
          Room.beam(V3(2.1, Room.low, z + 1.3), V3(4.5, Room.low, z + 1.3), 0.3, pair: true),
          Room.beam(V3(3.3, Room.low, z - 1.3), V3(3.3, y, z - 1.3), 0.3, pair: true),
          Room.beam(V3(3.3, Room.low, z + 1.3), V3(3.3, y, z + 1.3), 0.3, pair: true),
        ]
      } else {
        m.parts.append(
          Part(
            form: .box(V3(2, rise, 3)), at: V3(3.5, Room.floor + rise / 2, z + 0.6), pair: true))
      }
    case "archer":
      let wide: Float = 4.6
      let low = { () -> Pose in
        var p = plank(palmAt + 2.2)
        p.hips.x = 1.15
        p.yaw = 3
        p.arm = up.arm
        p.arm.hand = V3(wide, palmAt, z)
        p.other { $0.arm.elbow = V3(0.2, 0.6, -1) }
        return p
      }()
      var mid = plank(palmAt + 3.95)
      mid.arm = low.arm
      mid.other { $0.arm = low.right[0].arm }
      (m.from, m.to, m.keys) = (low, low.mirrored, [(0.5, mid)])
      (m.lower, m.lift, m.stay) = (2.6, 2.6, 0.25)
      m.more = [Side(turn: 0.35, tilt: 0.45), Side(turn: 1.55)]
    case "onearm":
      each(&m) {
        $0.arm.hand!.x = 1.3
        $0.arm.elbow = V3(0.5, 0.3, -1)
        $0.foot.x = 2.6
        $0.other {
          $0.arm = Arm.near(
            V3(0.4, 2.4, -1.9), elbow: V3(1, -0.2, -0.3), grip: V3(-1, 0.2, 0), palm: V3(0, 0, -1))
          $0.fist = 0.2
        }
      }
      m.to.twist = 6
      m.main = ["chest", "triceps"]
    case "oneleg":
      each(&m) {
        let flex = $0.lean
        $0.other { $0.leg = Leg(flex: flex > 0 ? -9 : 0, out: 2, knee: 2, ankle: 30) }
      }
    case "ball":
      let toes = V3(1.1, -6.36 + 3.75, -6.4)
      (m.from, m.to) = (plank(palmAt + 5, toes: toes), plank(palmAt + 1.75, toes: toes))
      each(&m) { $0.arm = up.arm }
      let at = point(m.to, V3(0, 5, 0)).z
      each(&m) { $0.arm.hand!.z = at }
      m.parts.append(
        Part(form: .ball(1.9), at: V3(0, Room.floor + 1.9, -6.7), look: .pad))
    case "handstand", "boxhandstand":
      let box = name == "boxhandstand"
      let pose = { (drop: Float) -> Pose in
        var p = Pose()
        (p.lean, p.hips, p.fist, p.head) = (180, V3(0, 0.9 - drop, 0), -1, -10)
        p.leg = Leg(flex: -2, out: 2, knee: 3, ankle: 35)
        p.arm = .at(
          V3(2.4, palmAt, 0.55), elbow: V3(0.8, 0.2, -1), grip: V3(0, 0, 1), palm: V3(0, -1, 0))
        if box {
          p.lean = 172
          p.leg = nil
          p.hips.z = -0.6
          p.foot = V3(1.2, -1.3, -7.9)
          (p.toe, p.ball) = (62, -50)
          p.knee = V3(0, -1, 0.3)
        }
        return p
      }
      (m.from, m.to) = (pose(0), pose(1.35))
      m.main = ["deltoids"]
      m.helps = ["triceps", "trapezius"]
      m.flies = !box
      m.turn = 2.2
      if box {
        m.parts.append(Room.box(V3(5, 5.0, 3), V3(0, 0, -8.4)))
      } else if w.has("free") {
        m.to = pose(0)
        m.to.shrug = 0.3
        m.from.shrug = 0
        m.helps = ["abs", "trapezius"]
      }
    case "hindu":
      guard let pike = Patterns.move("pushup pike") else { return nil }
      var low = down
      low.hips.y += 0.1
      var arch = Pose()
      arch.lean = 78
      arch.bend = -30
      arch.hips = V3(0, -7.15, low.hips.z - 0.05)
      (arch.foot, arch.toe, arch.ball) = (up.foot, 80, -76)
      arch.knee = V3(0, -1, 0)
      (arch.fist, arch.head) = (-1, -16)
      var first = pike.from
      (first.foot, first.toe, first.ball) = (up.foot, 44, -40)
      first.hips = V3(0, -1.3, -1.2)
      first.lean = 138
      let hand = V3(2.7, palmAt, z)
      first.arm.hand = hand
      low.arm.hand = hand
      arch.arm = low.arm
      let n = there(first, [(1.4, low), (1.1, arch)], like: m)
      m = n
      (m.main, m.helps) = (["chest", "deltoids"], ["triceps", "lower-back"])
    default: return pulling(name, &w)
    }
    return m
  }

  /// Hanging from a bar.
  private static func pulling(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "mixedgrip":
      guard var m = Patterns.move("pullup under") else { return nil }
      each(&m) { $0.other { $0.arm.palm = V3(0, 0, 1) } }
      return m
    case "sidetoside", "archerpull":
      guard var m = Patterns.move("pullup wide") else { return nil }
      var top = m.to
      let low = m.from
      top.hips.x = 1.7
      top.other { $0.arm.elbow = V3(0.2, -1, 0.3) }
      top.hips.y -= 0.35
      var mid = name == "archerpull" ? low : m.to
      mid.hips.y -= name == "archerpull" ? 0 : 0.25
      mid.other { _ in }
      (m.from, m.to, m.keys) = (top, top.mirrored, [(0.5, mid)])
      (m.lower, m.lift) = name == "archerpull" ? (3.6, 3.6) : (2, 2)
      return m
    case "gorilla":
      guard var m = Patterns.move("pullup under") else { return nil }
      m.from.leg = Leg(flex: 4, out: 0, knee: 12, ankle: 25)
      m.to.leg = Leg(flex: 112, out: 0, knee: 112, ankle: 20)
      m.to.bend = 12
      m.to.lean = -20
      (m.main, m.helps) = (["upper-back", "abs"], ["biceps", "forearm"])
      return m
    case "gironda":
      guard var m = Patterns.move("pullup under") else { return nil }
      m.to.lean = -44
      m.to.bend = -10
      m.to.hips = V3(0, 6.3, 1.1)
      m.to.head = -10
      m.to.leg = Leg(flex: 6, out: 0, knee: 40, ankle: 30)
      m.keys = []
      return m
    case "lever":
      guard var m = Patterns.move("pullup") else { return nil }
      let tuck = w.has("tuck")
      let pull = w.has("pull")
      let pose = { (rise: Float) -> Pose in
        var p = m.from
        p.lean = -90
        p.hips = V3(0, 7.6 + rise, 3.2)
        p.head = 8
        p.leg =
          tuck ? Leg(flex: 100, out: 0, knee: 118, ankle: 25) : Leg(flex: 2, knee: 2, ankle: 40)
        p.arm.hand!.x = 2.6
        p.arm.elbow = V3(1, -0.4, 0)
        return p
      }
      (m.from, m.to) = (pose(0), pose(pull ? 2.1 : 0.1))
      if !pull { (m.lower, m.lift) = (1.7, 2) }
      (m.main, m.helps) = (["upper-back"], ["abs", "triceps"])
      m.more = [Side(turn: 0.6)]
      m.turn = 1.5
      return m
    default: return nil
    }
  }

  // MARK: Trunk

  private static func freeTrunk(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "heeltouch":
      guard var m = Patterns.move("crunch") else { return nil }
      let pose = { (side: Float) -> Pose in
        var p = m.to
        p.bend = 26
        p.side = side
        p.arm = Arm.near(
          V3(2.9, 0.9, 0.9), elbow: V3(0.5, 0, -1), grip: V3(-0.1, -1, 0.1), palm: V3(-1, 0, 0))
        return p
      }
      (m.from, m.to) = (pose(15), pose(-15))
      m.keys = []
      (m.main, m.helps) = (["obliques"], ["abs"])
      (m.lower, m.lift, m.stay) = (1.1, 1.1, 0.15)
      return m
    case "wipers":
      guard var m = Patterns.move("hipraise straight") else { return nil }
      let pose = { (way: Float) -> Pose in
        var p = m.from
        p.hips.y = m.from.hips.y
        p.rests = (Room.floor, on: [""])
        p.arm = along(V3(1, 0.05, -0.02), V3(1, 0.05, 0), elbow: V3(0, -1, 0), palm: V3(0, 0, -1))
        p.fist = -0.2
        p.leg = Leg(flex: 88, out: 0, knee: 8, ankle: 25)
        (p.roll, p.twist) = (way, way)
        return p
      }
      let mid = pose(0)
      (m.from, m.to, m.keys) = (pose(30), pose(-30), [(0.5, mid)])
      (m.main, m.helps) = (["obliques", "abs"], [])
      (m.lower, m.lift, m.stay) = (2.4, 2.4, 0.2)
      m.turn = 0.4
      return m
    case "dragonflag":
      let s = V3(0, -1.75, -4.75)
      let pose = { (lean: Float) -> Pose in
        var p = Pose()
        let a = lean * .pi / 180
        p.lean = lean
        p.hips = s - 4.5 * V3(0, cos(a), sin(a)) - V3(0, 1.31, 0.07)
        p.leg = Leg(flex: 3, out: 0, knee: 4, ankle: 40)
        p.arm = .at(
          V3(1.05, -2.7, -8.6), elbow: V3(1, 0.6, 0), grip: V3(0, -0.4, -1), palm: V3(-1, 0, 0))
        p.fist = 0.3
        p.head = (-90 - lean) * 0.8
        return p
      }
      var m = Move(
        name: "", from: pose(-97), to: pose(-130), main: ["abs"],
        helps: ["obliques", "upper-back", "gluteal"], turn: 1.45, lower: 1.6, lift: 3)
      m.keys = [(0.5, pose(-113))]
      m.more = [Side(turn: 0.7)]
      m.parts = [
        Part(form: .box(V3(2.2, 0.6, 9)), at: V3(0, -3.75, -4.2)),
        Room.beam(V3(0, Room.low, -7), V3(0, -4, -7), 0.5),
        Room.beam(V3(0, Room.low, -1.4), V3(0, -4, -1.4), 0.5),
        Room.beam(V3(-1.6, Room.low, -7), V3(1.6, Room.low, -7)),
        Room.beam(V3(-1.6, Room.low, -1.4), V3(1.6, Room.low, -1.4)),
      ]
      return m
    case "toetap":
      guard let base = Patterns.move("crunch") else { return nil }
      var m = base
      var both = base.from
      both.bend = 0
      both.head = 0
      both.fist = -0.2
      both.arm = Arm(
        upper: V3(0.3, -0.05, 1), fore: V3(0.15, -0.02, 1), elbow: V3(1, 0, 0),
        grip: V3(0.05, 0, 1),
        palm: V3(0, -1, 0))
      both.leg = Leg(flex: 90, out: 3, knee: 90, ankle: 20)
      var tap = both
      tap.leg = Leg(flex: 42, out: 3, knee: 90, ankle: 10)
      tap.other { $0.leg = both.leg }
      both.other { _ in }
      (m.from, m.to, m.keys) = (tap, tap.mirrored, [(0.5, both)])
      (m.main, m.helps) = (["abs"], ["quadriceps"])
      (m.lower, m.lift, m.stay) = (2.4, 2.4, 0.15)
      return m
    case "legpress":
      guard var m = Patterns.move("crunch") else { return nil }
      each(&m) {
        $0.leg = Leg(flex: 90, out: 2, knee: 90, ankle: 10)
        $0.fist = -0.2
        $0.arm = Arm.near(
          V3(1.6, 2.4, 3.9), elbow: V3(1, 0, -0.4), grip: V3(-0.05, 0.4, 1), palm: V3(0, -1, 0.4))
      }
      m.from.bend = 6
      m.to.bend = 9
      m.helps = ["quadriceps"]
      return m
    case "tilt":
      guard var m = Patterns.move("bridge") else { return nil }
      m.to = m.from
      m.to.lean -= 5
      m.to.hips.y += 0.14
      (m.main, m.helps) = (["abs"], ["gluteal", "obliques"])
      (m.lower, m.lift, m.stay) = (1.5, 1.5, 1.2)
      return m
    case "torsotwist":
      let bar = w.has("barbell")
      var p = bar ? Room.sitting() : Pose()
      if bar { p.foot.x = 2.6 }
      p.arm = bar ? onBack : crossed
      p.fist = bar ? 1 : 0.2
      p.twist = 34
      p.look = -26
      var m = Move(
        name: "", from: p, to: p.mirrored, kit: bar ? .barbell : .none, main: ["obliques", "abs"],
        helps: ["lower-back"], turn: 0.4, lower: 1.9, lift: 1.9)
      if bar {
        m.weight = 20
        m.parts = Room.chair()
      }
      m.stay = 0.15
      return m
    case "superman":
      guard var m = Patterns.move("superman") else { return nil }
      if w.has("dumbbells") {
        (m.kit, m.weight) = (.dumbbells, 2)
        each(&m) {
          $0.fist = 1
          $0.arm.hand!.z += 0.35
        }
      }
      return m
    case "raisedplank":
      guard var m = Patterns.move("sideplank") else { return nil }
      let hold = w.has("hold")
      m.to = m.from
      m.kit = .dumbbell
      m.weight = 5
      each(&m) { $0.fist = 1 }
      m.from.arm = along(V3(0.25, -0.75, 0.75), V3(0.1, -0.7, 0.8), elbow: V3(1, 0, -0.3))
      m.to.arm = along(
        V3(1, 0.05, 0.12), V3(1, 0.05, 0.12), elbow: V3(0, -1, -0.3), palm: V3(0, -1, 0))
      if hold { m.from.arm = m.to.arm }
      m.main = hold ? ["obliques", "abs"] : ["deltoids"]
      m.helps = hold ? ["deltoids", "gluteal"] : ["abs", "obliques", "gluteal"]
      return m
    default: return nil
    }
  }

  /// Lying with the head past the end of the bench.

  // MARK: Legs and hips

  private static func freeLegs(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "windmill":
      let two = w.has("two")
      let kit = w.one(of: ["dumbbell", "kettlebell"], or: "kettlebell")
      let pose = { (deep: Float) -> Pose in
        var p = Pose()
        p.foot = V3(2, -7.46, 0.4)
        p.out = 18
        p.knee = V3(0.3, 0, 1)
        p.lean = deep * 62
        p.twist = deep * 52
        p.side = deep * -14
        p.hips = V3(deep * 0.9, -0.2 - deep * 0.55, 0)
        p.look = deep * 30
        p.load = 0.15
        p.arm = Arm(
          upper: V3(0.15, 1, 0), fore: V3(0.02, 1, 0), elbow: V3(1, 0, 0), grip: V3(0, 1, 0),
          palm: V3(-0.6, 0, 1))
        p.other {
          $0.arm =
            two
            ? Arm(
              upper: V3(0.42, -1, 0.05), fore: V3(0.35, -1, 0.1), elbow: V3(0.6, 0, -1),
              grip: V3(0, -1, 0), palm: V3(-1, 0, 0))
            : Arm(
              upper: V3(0.35, -1, 0.1), fore: V3(0.25, -1, 0.14), elbow: V3(0.6, 0, -1),
              grip: V3(0, -1, 0.1), palm: V3(-1, 0, 0))
          $0.fist = two ? 1 : 0.1
        }
        return p
      }
      var m = Move(
        name: "", from: pose(0), to: pose(1),
        kit: two ? .kettlebells : kit == "dumbbell" ? .dumbbell : .kettlebell,
        main: ["obliques", "gluteal"], helps: ["hamstring", "deltoids", "abs"], turn: 0.3,
        lower: 2.6,
        lift: 2)
      m.weight = 12
      m.more = [Side(turn: 1.4)]
      return m
    case "swing":
      guard var m = Patterns.move("swing bell") else { return nil }
      m.kit = .kettlebell
      m.weight = 16
      let backs = [
        swung(V3(0.75, -0.8, -0.35), V3(0.5, -0.9, -0.3)),
        swung(V3(0.3, -0.75, 0.65), V3(0.1, -0.5, 0.9)),
      ]
      m.from.arm.upper.x = -0.16
      m.to.arm.upper.x = -0.08
      m.from.out = 27
      m.to.out = 27
      m.from.foot.x = 3.3
      m.to.foot.x = 3.3
      m.from.other { ($0.arm, $0.fist) = (backs[0], 0.25) }
      m.to.other { ($0.arm, $0.fist) = (backs[1], 0.25) }
      return m
    case "morning":
      guard var m = Patterns.move("hinge morning barbell") else { return nil }
      switch w.one(of: ["dumbbells", "band", "body", "seated"], or: "") {
      case "dumbbells":
        var words = Words("dumbbells front")
        let l = load(&words)
        (m.kit, m.weight) = (.dumbbells, 12)
        each(&m) { $0.arm = l.top }
      case "band":
        (m.kit, m.weight) = (.none, nil)
        var words = Words("band")
        let l = load(&words)
        each(&m) { ($0.arm, $0.fist) = (l.top, 1) }
        m.parts += l.parts
      case "body":
        (m.kit, m.weight) = (.none, nil)
        let wide = w.has("wide")
        each(&m) {
          ($0.arm, $0.fist, $0.head) = (behindHead, 0, 4)
          if wide {
            $0.foot.x = 4.2
            $0.out = 24
            $0.hips.y -= 1.05
            $0.load = $0.load.map { _ in 0 }
          }
        }
      case "seated":
        let pose = { (lean: Float) -> Pose in
          var p = Room.sitting(lean, foot: V3(3.4, -7.46, 3.4))
          p.out = 28
          p.knee = V3(0.6, 1, 0.6)
          p.arm = onBack
          p.head = lean * -0.3
          p.hips.y -= lean * 0.0045
          return p
        }
        (m.from, m.to) = (pose(4), pose(48))
        m.keys = []
        m.weight = 30
        m.parts = Room.chair()
        (m.main, m.helps) = (["lower-back", "gluteal"], ["hamstring"])
      default: return nil
      }
      return m
    case "toetouch":
      guard var m = Patterns.move("hinge floor") else { return nil }
      m.keys = []
      m.from.foot.x = 0.9
      m.to = m.from
      m.to.lean = 82
      m.to.bend = 33
      m.to.head = 10
      m.to.hips.y = -0.55
      m.to.fist = 0
      m.from.fist = 0
      m.to.arm = Arm(
        upper: V3(0.05, -1, 0.05), fore: V3(-0.05, -1, 0.05), elbow: V3(0.5, 0, -1),
        grip: V3(0, -1, 0.1),
        palm: V3(-1, 0, 0))
      (m.main, m.helps, m.lower, m.lift) = (["hamstring"], ["gluteal", "calves"], 2.2, 2)
      return m
    case "seatedcalf":
      return seatedCalf(&w)
    case "kneelsquat":
      let pose = { (deep: Float) -> Pose in
        var p = Pose()
        p.hips = V3(0, -4.42 - deep * 1.35, -0.35 - deep * 2.35)
        p.lean = deep * 24
        p.foot = V3(1.5, -7.8, -4.2)
        p.knee = V3(0.1, -0.3, 1)
        p.toe = 172
        p.arm = onBack
        return p
      }
      var m = Move(
        name: "", from: pose(0), to: pose(1), kit: .barbell, main: ["gluteal"],
        helps: ["quadriceps", "lower-back"], turn: 0.9)
      m.keys = [
        (
          0.5,
          { () -> Pose in
            var p = pose(0.5)
            p.hips = V3(0, -4.87, -1.9)
            p.toe = 172
            return p
          }()
        )
      ]
      m.more = [Side(turn: 1.5)]
      m.weight = 50
      m.parts = [Room.mat(-7, 3)]
      return m
    case "jumpsquat":
      guard var m = Patterns.move("jump") else { return nil }
      each(&m) {
        $0.right = []
        ($0.arm, $0.fist) = (onBack, 1)
        $0.head = -4
      }
      (m.kit, m.weight) = (.barbell, 30)
      return m
    case "legcurl": return legCurl(&w)
    case "kneeraise":
      var stand = Pose()
      stand.hips.x = -0.7
      stand.foot = V3(1.0, -7.3, -0.4)
      stand.other { $0.foot = V3(1.5, -7.46, 0.1) }
      stand.arm = .loose
      var up = stand
      up.foot = V3(0.9, -3.2, 3.2)
      up.knee = V3(0.1, 0.6, 1)
      up.toe = 6
      var m = Move(
        name: "", from: stand, to: up, main: ["quadriceps"], helps: ["abs"], turn: 1.2, lower: 1.1,
        lift: 1.8)
      m.stay = 0.8
      let post = V3(1, -7.2, -9)
      each(&m) {
        $0.fist = 0.25
        $0.arm = swung(V3(0.5, -1, -0.1), V3(0.3, -1, 0.25))
      }
      m.parts = [
        Part(
          form: .stick(0.09, to: .room, post), on: .joint("footL"), at: V3(0, 0.6, -0.2),
          look: .band),
        Room.beam(V3(1, Room.low, -9), V3(1, -2, -9), 0.5),
        Room.beam(V3(-1, Room.low, -9), V3(3, Room.low, -9)),
        Room.beam(V3(1, Room.low, -11), V3(1, Room.low, -7.5)),
      ]
      return m
    case "wallslide":
      let arms = { (up: Float) -> Arm in
        up == 0
          ? along(V3(0.9, -0.5, -0.1), V3(0.12, 1, -0.16), elbow: V3(1, -0.6, 0), palm: V3(0, 0, 1))
          : along(V3(0.6, 0.95, -0.12), V3(0.1, 1, -0.14), elbow: V3(1, -0.4, 0), palm: V3(0, 0, 1))
      }
      var b = standing()
      b.pose.fist = -0.2
      b.pose.foot.z = 0.5
      var m = b.move(arms(0), arms(1), ["trapezius"], ["deltoids", "upper-back"])
      (m.lower, m.lift, m.turn, m.more) = (2.2, 2.2, 0.35, [Side(turn: 1.3)])
      m.parts = [
        Part(form: .box(V3(14, 21, 2.4)), at: V3(0, Room.floor + 10.5, -3), look: .frame)
      ]
      return m
    case "donkeycalf":
      guard var m = Patterns.move("calf") else { return nil }
      each(&m) {
        $0.lean = 82
        $0.head = -10
        $0.fist = -1
        $0.hips.z = $0.foot.z - 0.1
        $0.hips.y -= 0.9
        $0.arm = .at(
          V3(2.2, -2.6, 5.2), elbow: V3(0.8, 0.2, -1), grip: V3(0, 0, 1), palm: V3(0, -1, 0))
      }
      m.parts.append(Room.box(V3(6, 5.24, 3), V3(0, 0, 6.7)))
      return m
    default: return nil
    }
  }

  private static func seatedCalf(_ w: inout Words) -> Move? {
    let one = w.has("one")
    let tool = w.one(of: ["barbell", "dumbbells"], or: "barbell")
    let hip = V3(0, Room.seat - 0.1, 0) + V3(0, 0.95, 0)
    let pose = { (tip: Float) -> Pose in
      var p = Room.sitting(4)
      (p.foot, p.toe, p.ball) = step(1.5, 3.6, tip: tip, y: 1.1)
      p.knee = V3(0.05, 1, 0.4)
      // The knee is where the thigh and the shin meet.
      let (dy, dz) = (p.foot.y - hip.y, p.foot.z - hip.z)
      let d = (dy * dy + dz * dz).squareRoot()
      let (a, b) = (Room.thigh, Room.shin)
      let along = (a * a - b * b + d * d) / (2 * d)
      let off = max(0, a * a - along * along).squareRoot()
      let knee = V3(
        1.4, hip.y + dy / d * along - dz / d * -off, hip.z + dz / d * along + dy / d * -off)
      let thigh = simd_normalize(V3(0, knee.y - hip.y, knee.z - hip.z))
      let up = V3(0, thigh.z, -thigh.y)
      let rest = knee - thigh * 1.1 + up * (tool == "barbell" ? 1.05 : 1.25)
      p.arm = .at(
        V3(tool == "barbell" ? 3 : one ? 1.4 : 1.75, rest.y, rest.z), elbow: V3(1, -0.4, -1),
        grip: V3(0, -0.6, 1),
        palm: V3(0, -1, -0.6), along: tool == "barbell" ? Arm.across : nil)
      if one {
        p.other {
          $0.arm = Arm.loose
          $0.fist = 0.25
          ($0.foot, $0.toe, $0.ball) = (V3(2.2, -7.46, 2.4), 0, 0)
        }
      }
      return p
    }
    var m = Move(
      name: "", from: pose(-16), to: pose(30),
      kit: tool == "barbell" ? .barbell : one ? .dumbbell : .dumbbells,
      main: ["calves"], helps: [], turn: 1, lower: 1.2, lift: 2.2)
    m.weight = tool == "barbell" ? 40 : 16
    m.parts = Room.chair() + [Room.box(V3(5.4, 1.1, 2), V3(0, 0, 5.35))]
    m.more = [Side(turn: 1.5, close: ["shinL", "footL", "toeL"])]
    return m
  }

  private static func legCurl(_ w: inout Words) -> Move? {
    let band = w.has("band")
    if w.has("seated") {
      let pose = { (z: Float, y: Float) -> Pose in
        var p = Room.sitting(-6, foot: V3(1.4, y, z))
        p.toe = z > 5 ? -20 : 0
        p.knee = V3(0.1, 1, 0.4)
        p.arm = Arm(
          upper: V3(0.4, -1, -0.25), fore: V3(0.15, -1, 0.05), elbow: V3(0.5, 0, -1),
          grip: V3(0, -1, 0.1), palm: V3(-1, 0, 0))
        p.fist = 0.3
        return p
      }
      var m = Move(
        name: "", from: pose(7.3, -5), to: pose(1.6, -7), main: ["hamstring"], helps: ["calves"],
        turn: 1.4, lower: 1.4, lift: 2.4)
      m.tips = nil
      m.more = [Side(turn: 0.6)]
      let post = V3(0, -6, 14)
      m.parts =
        Room.chair() + [
          Part(
            form: .stick(0.09, to: .room, post), on: .joint("foot"), at: V3(0, 0.45, -0.3),
            look: .band,
            pair: true),
          Room.beam(V3(0, Room.low, 14), V3(0, 0, 14), 0.5),
          Room.beam(V3(-2, Room.low, 14), V3(2, Room.low, 14)),
          Room.beam(V3(0, Room.low, 12.5), V3(0, Room.low, 15.5)),
        ]
      return m
    }
    guard var m = Patterns.move("superman arms") else { return nil }
    let low = m.from
    let pose = { (bend: Float) -> Pose in
      var p = low
      p.head = -4
      p.leg = Leg(flex: 0, out: 1, knee: bend, ankle: 5)
      return p
    }
    (m.from, m.to) = (pose(band ? 8 : 14), pose(band ? 104 : 72))
    (m.main, m.helps, m.turn, m.lower, m.lift) = (["hamstring"], ["calves"], 1.3, 1.3, 2.4)
    m.more = [Side(turn: 2)]
    if band {
      let post = V3(2, Room.low, -16)
      m.parts += [
        Part(
          form: .stick(0.09, to: .room, post), on: .joint("foot"), at: V3(0.75, 0, 0), look: .band,
          pair: true),
        Room.beam(V3(0, Room.low, -16), V3(0, -3, -16), 0.5),
        Room.beam(V3(-2, Room.low, -16), V3(2, Room.low, -16)),
        Room.beam(V3(0, Room.low, -17.5), V3(0, Room.low, -14.5)),
      ]
    } else if w.has("dumbbell") {
      // Its handle between the feet, with the soles under its upper head. The shins stop before
      // they are upright, or it would tip towards the back.
      each(&m) { $0.leg?.out = -2.5 }
      let end = { (y: Float) in V3(-0.55, y, 0.5) }
      let piece = { (thick: Float, from: Float, to: Float, look: Part.Look) in
        Part(
          form: .stick(thick, to: .limb("footL"), end(to)), on: .limb("footL"), at: end(from),
          look: look, rests: true)
      }
      m.parts += [
        piece(0.15, -1.1, 0.7, .steel), piece(0.6, -1.83, -0.93, .dark),
        piece(0.6, 0.6, 1.5, .dark),
      ]
    } else {
      return nil
    }
    return m
  }
}
