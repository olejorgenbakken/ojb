import simd

/// The last ones: small changes to a movement that is already right.
extension Patterns {
  static func freeMore(_ name: String, _ w: inout Words) -> Move? {
    morePush(name, &w) ?? morePull(name, &w) ?? moreLegs(name, &w) ?? moreLoose(name, &w)
      ?? oneHand(name) ?? otherGrip(name) ?? moreHips(name, &w) ?? moreTrunk(name)
  }
  private static func named(_ name: String) -> Move? { Move.all.first { $0.name == name } }

  // MARK: Pressing

  private static func morePush(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "neckpress":
      guard var m = Patterns.move("press flat barbell wide") else { return nil }
      m.to.arm.hand!.y = 5.9
      m.to.arm.hand!.z += 0.25
      m.to.arm.elbow = V3(1, -0.1, -0.8)
      (m.main, m.helps) = (["chest"], ["deltoids", "triceps"])
      return m
    case "jm":
      guard var m = Patterns.move("press flat barbell narrow") else { return nil }
      m.to.arm.hand = V3(1.9, 6.6, 3.3)
      m.to.arm.elbow = V3(0.45, -1, 0.1)
      m.to.arm.grip = V3(0, 0.45, 1)
      m.to.arm.palm = V3(0, -1, 0.45)
      (m.main, m.helps, m.weight) = (["triceps"], ["chest", "deltoids"], 30)
      return m
    case "shoulderraise":
      let slope = w.one(of: ["flat", "incline"], or: "incline")
      let tool = w.one(of: ["barbell", "dumbbells", "smith"], or: "barbell")
      guard var m = Patterns.move("press \(slope) \(tool)") else { return nil }
      m.to = m.from
      m.keys = []
      if tool == "smith" {
        m.to.arm.hand!.y -= 0.62
      } else {
        m.to.arm.hand!.z -= 0.62
      }
      (m.main, m.helps) = (["deltoids"], ["chest", "trapezius"])
      (m.lower, m.lift, m.stay) = (1.3, 1.3, 0.4)
      return m
    case "bandbench":
      guard var m = Patterns.move("press flat barbell") else { return nil }
      let z = point(m.from, V3(0, 4.9, 0)).z
      m.parts.append(
        Part(
          form: .stick(0.1, to: .room, V3(5.4, 12, z)), on: .hand, at: V3(1.6, 0, 0), look: .band,
          pair: true))
      m.parts += [
        Room.beam(V3(6, Room.low, z), V3(6, 12.4, z), 0.5, pair: true, far: true),
        Room.beam(V3(6, Room.low, z - 2), V3(6, Room.low, z + 2), pair: true, far: true),
        Room.beam(V3(-6, 12.2, z), V3(6, 12.2, z), 0.4, far: true),
      ]
      return m
    case "svend":
      let b = standing()
      let arm = { (z: Float, y: Float) -> Arm in
        Arm.near(
          V3(0.42, y, z), elbow: V3(1, -0.35, 0), grip: V3(0, 0.15, 1), palm: V3(-1, 0, 0))
      }
      var m = b.move(arm(2.7, 4.9), arm(5.9, 5.2), ["chest"], ["deltoids", "triceps"])
      (m.kit, m.weight, m.lower, m.lift) = (.plate, 5, 1.8, 1.8)
      (m.turn, m.more) = (0.9, [Side(turn: 1.5)])
      return m
    default: return nil
    }
  }

  // MARK: Cables, bars and what hangs

  private static func morePull(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "standcrunch":
      let (parts, end) = Room.tower(ahead: -7, y: 12)
      let pose = { (lean: Float, bend: Float) -> Pose in
        var p = Pose()
        p.foot = V3(1.5, -7.46, 0.6)
        p.knee = V3(0.15, 0, 1)
        (p.lean, p.bend, p.head) = (lean, bend, bend * 0.3)
        p.hips = V3(0, -0.3, -0.2 - lean * 0.03)
        p.arm = Arm.near(
          V3(1.35, 8.2, 1.2), elbow: V3(0.5, -1, 0.4), grip: V3(0, 1, -0.1), palm: V3(-1, 0, 0))
        return p
      }
      var m = Move(
        name: "", from: pose(2, 0), to: pose(26, 34), main: ["abs"], helps: ["obliques"],
        turn: 1.1, lower: 1.4, lift: 2)
      m.weight = 25
      m.parts = parts + Room.held("handles", to: end)
      m.more = [Side(turn: 1.55)]
      return m
    case "twistcrunch":
      guard var m = named("Kneeling cable crunch") else { return nil }
      m.to.twist = 14
      let up = m.from
      let left = m.to
      m = there(up, [(1.5, left), (1.5, up), (1.5, left.mirrored)], like: m)
      (m.main, m.helps) = (["obliques", "abs"], [])
      return m
    case "backraise":
      guard var m = Patterns.move("raise side cable one") else { return nil }
      m.from.arm.upper = V3(0.16, -1, -0.46)
      m.from.arm.fore = V3(-0.3, -1, -0.62)
      m.from.arm.elbow = V3(0.6, 0, -1)
      m.parts = shifted(m.parts, V3(0, 0, -6))
      return m
    case "highraise":
      guard var m = Patterns.move("raise side cable one") else { return nil }
      let (parts, end) = Room.tower(left: -7, y: -1.5)
      m.parts = shifted(parts + Room.held("one", to: end), V3(0, 0, 1.6))
      m.from.arm.upper = V3(0.1, -1, 0.4)
      m.from.arm.fore = V3(-0.5, -1, 0.7)
      return m
    case "cablewrist":
      guard var m = Patterns.move("wrist barbell") else { return nil }
      let (parts, end) = Room.tower(ahead: 11, y: -7)
      (m.kit, m.weight) = (.none, 15)
      m.parts += parts + Room.held("bar", to: end)
      return m
    default: return nil
    }
  }

  // MARK: Legs

  private static func moreLegs(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "squatcalf":
      guard var m = Patterns.move("squat") else { return nil }
      var up = feet(V3(0, 0.7, 0.5), 0, x: 2.1, tip: 38)
      up.out = 12
      up.knee = m.from.knee
      up.arm = m.from.arm
      up.fist = m.from.fist
      m = there(m.to, [(1.4, m.from), (0.7, up)], like: m)
      (m.main, m.helps, m.stay) = (["quadriceps", "gluteal", "calves"], ["hamstring"], 0.3)
      return m
    case "highsplit":
      guard var m = Patterns.move("lunge split") else { return nil }
      each(&m) {
        $0.foot.y += 1.2
        $0.hips.y += 0.25
      }
      m.parts.append(Room.box(V3(4.4, 1.2, 4), V3(0, 0, m.from.foot.z + 0.7)))
      return m
    case "onebox":
      guard var m = Patterns.move("squat pistol half") else { return nil }
      m.to.hips = V3(0, -3.75, -3.1)
      m.to.lean = 36
      m.to.arm = ahead
      m.to.other { $0.arm = ahead }
      m.stay = 0.6
      m.parts.append(Room.box(V3(4.4, 3.8, 3.2), V3(0, 0, -3.9)))
      return m
    case "sumosmith":
      guard var m = Patterns.move("hinge stiff smith") else { return nil }
      each(&m) {
        $0.foot.x = 3.6
        $0.knee.x = 0.7
        $0.out = 30
        $0.hips.y -= 0.6
        if $0.arm.hand != nil { $0.arm.hand!.y -= 0.45 }
        if $0.arm.hand != nil { $0.arm.hand!.x += 0.7 }
      }
      (m.main, m.helps) = (["gluteal", "hamstring"], ["adductors", "lower-back"])
      return m
    case "clamreverse":
      guard var m = Patterns.move("clamshell") else { return nil }
      m.to = m.from
      m.to.leg = Leg(flex: 44, out: 8, turn: -38, knee: 88, ankle: 0)
      return m
    case "backabduct":
      var p = onBack(knees: false)
      p.rests = (Room.floor, on: [""])
      (p.arm, p.fist) = (spread, 0)
      p.leg = Leg(flex: 2, out: 3, knee: 3, ankle: 10)
      p.other { _ in }
      var out = p
      out.leg = Leg(flex: 4, out: 38, knee: 3, ankle: 10)
      var m = Move(
        name: "", from: p, to: out, main: ["gluteal"], helps: [], turn: 0.5, lower: 1.4, lift: 1.6)
      m.more = [Side(turn: 0.15, tilt: 0.7)]
      m.parts = [Room.mat(-9, 9)]
      return m
    default: return nil
    }
  }

  // MARK: Loosening up

  private static func moreLoose(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "sphinx":
      let pose = { (up: Float) -> Pose in
        var p = Pose()
        p.lean = 90 - 15 * up
        p.bend = -24 * up
        p.head = -6 - 10 * up
        p.hips = V3(0, -7.35, 0)
        p.rests = (Room.floor, on: ["hips", "thigh", "shin"])
        p.leg = Leg(flex: -15 * up, out: 4, knee: 3, ankle: 42)
        p.fist = -1
        p.arm = .at(
          V3(2.1, Room.floor + 0.36, 8.4), elbow: V3(0.4, -1, -0.4), grip: V3(0, 0, 1),
          palm: V3(0, -1, 0))
        return p
      }
      return eased(
        pose(0.75), pose(1), ["abs"], turn: 1.1, sides: [Side(turn: 1.55), Side(turn: 0.5)],
        parts: [Room.mat(-10, 10)])
    case "pancake":
      guard var m = Patterns.move("stretch straddle") else { return nil }
      each(&m) { ($0.arm, $0.fist) = (behindHead, 0) }
      (m.main, m.helps) = (["hamstring", "adductors"], ["lower-back"])
      return m
    default: return nil
    }
  }

  // MARK: One side of what both do

  /// The arm that does not work hangs, or lies where it is out of the way.
  private static func oneHand(_ name: String) -> Move? {
    switch name {
    case "onechin":
      guard var m = Patterns.move("pullup under") else { return nil }
      each(&m) {
        $0.arm.hand!.x = 0.7
        $0.hips.x = -0.9
        $0.other {
          $0.arm = .loose
          $0.fist = 0.3
        }
      }
      m.to.hips.y -= 0.35
      return m
    case "onereverse":
      guard var m = named("Reverse fly") else { return nil }
      let rest = m.from.arm
      each(&m) { $0.other { $0.arm = rest } }
      return m
    case "onelegpress":
      guard var m = named("Leg press") else { return nil }
      each(&m) { $0.other { $0.leg = Leg(flex: 62, out: 6, knee: 78, ankle: 0) } }
      return m
    case "onehang":
      guard var m = Patterns.move("free onechin") else { return nil }
      m.to = m.from
      m.from.hips.y -= 0.85
      m.to.hips.y -= 0.95
      m.keys = []
      (m.main, m.helps, m.lower, m.lift) = (["forearm", "upper-back"], [], 1.6, 2)
      return m
    case "crossdown":
      // The far hand holds the handle, so the cable goes across the body.
      guard var m = Patterns.move("pushdown one") else { return nil }
      let (parts, end) = Room.tower(left: -7, y: 11.5)
      m.parts = shifted(parts + Room.held("one", to: end), V3(0, 0, 2.6))
      m.from.arm = Arm(
        upper: V3(0.3, -1, 0.42), fore: V3(-0.95, 0.35, 0.5), elbow: V3(0.5, -0.4, -1),
        grip: V3(-0.95, 0.35, 0.5), palm: V3(-0.4, -0.9, -0.2))
      m.to.arm = Arm(
        upper: V3(0.3, -1, 0.3), fore: V3(0.12, -1, 0.42), elbow: V3(0.5, -0.4, -1),
        grip: V3(0.12, -1, 0.42), palm: V3(-0.2, -0.3, -1))
      (m.turn, m.more) = (0.35, [Side(turn: 1.2)])
      return m
    case "leancable":
      guard var m = Patterns.move("free leaning") else { return nil }
      let (parts, end) = Room.tower(left: -6.2, y: -6.8)
      m.parts += shifted(parts + Room.held("one", to: end), V3(0, 0, 1.9))
      (m.kit, m.weight) = (.none, 8)
      m.from.arm.upper = V3(0.16, -1, 0.4)
      m.from.arm.fore = V3(-0.1, -1, 0.6)
      return m
    default: return nil
    }
  }

  // MARK: Another grip, or another thing to hold

  private static func otherGrip(_ name: String) -> Move? {
    switch name {
    case "snatchgrip":
      guard var m = Patterns.move("hinge floor barbell") else { return nil }
      each(&m) {
        $0.arm.wide = 4.7
        $0.arm.upper.x = 0.72
        $0.arm.fore.x = 0.72
        $0.hips.y -= 0.3
        $0.lean += 3
      }
      return m
    case "rings":
      guard var m = Patterns.move("dip") else { return nil }
      m.parts = Room.straps(1.5, x: 3.6)
      m.helps = ["chest", "deltoids", "abs"]
      return m
    case "twistfly":
      guard var m = Patterns.move("fly incline dumbbells") else { return nil }
      m.to.arm.palm = V3(0, -0.3, 1)
      m.from.arm.palm = V3(-1, 0, 0)
      return m
    case "support":
      // Held at the top of a dip.
      guard var m = Patterns.move("dip") else { return nil }
      m.to = m.from
      m.to.shrug = -0.12
      (m.keys, m.lower, m.lift) = ([], 1.6, 2)
      (m.main, m.helps) = (["triceps"], ["chest", "deltoids", "abs"])
      return m
    case "crosscables":
      guard var m = Patterns.move("pushdown cross") else { return nil }
      m.from.arm.upper.z = 0.6
      m.to.arm.upper.z = 0.6
      m.to.arm.fore.z = 0.5
      return m
    case "shrugcables":
      guard var m = Patterns.move("shrug dumbbells") else { return nil }
      each(&m) {
        $0.arm.upper.x = 0.42
        $0.arm.fore.x = 0.36
      }
      (m.kit, m.weight) = (.none, 30)
      m.parts =
        Room.flanks(x: 8, z: 0.4, y: -7) + [
          Room.handles,
          Part(
            form: .stick(0.05, to: .room, V3(7.9, -7, 0.4)), on: .hand, at: .zero, look: .steel,
            pair: true),
        ]
      return m
    case "ironcables":
      let at = { (deg: Float) -> Arm in
        let a = deg * .pi / 180
        let way = V3(sin(a), -cos(a), 0.12)
        return along(way, way, elbow: V3(0, 0, -1), palm: V3(-cos(a), -sin(a), 0))
      }
      var m = standing().move(at(88), at(16), ["upper-back", "chest"], ["deltoids"])
      m.weight = 12
      m.parts =
        Room.flanks(x: 9.5, z: 0.4, y: 11) + [
          Room.handles,
          Part(
            form: .stick(0.05, to: .room, V3(9.4, 11, 0.4)), on: .hand, at: .zero, look: .steel,
            pair: true),
        ]
      (m.turn, m.more) = (0.35, [Side(turn: 2.7)])
      return m
    case "turnedfly":
      guard var m = Patterns.move("raise rear bent dumbbells") else { return nil }
      m.to.arm.palm = V3(0, 0, 1)
      return m
    case "highrow":
      guard var m = Patterns.move("row bent dumbbells wide") else { return nil }
      m.to.arm = along(
        V3(1, 0.12, -0.12), V3(-0.35, 0.55, 0.8), elbow: V3(1, 0, -0.5), palm: V3(0, -0.8, 0.5))
      (m.main, m.helps, m.weight) = (["deltoids", "upper-back"], ["trapezius", "biceps"], 9)
      return m
    case "chairsmith":
      guard var m = Patterns.move("squat smith") else { return nil }
      each(&m) {
        $0.foot.z += 1.4
        $0.lean *= 0.4
      }
      return m
    case "dumbbellswing":
      guard var m = Patterns.move("swing bell") else { return nil }
      (m.kit, m.weight) = (.goblet, 14)
      return m
    case "squeeze":
      guard var m = Patterns.move("free svend") else { return nil }
      each(&m) {
        $0.arm.hand!.x = 0.2
        $0.arm.grip = V3(0, 0.8, 0.6)
        $0.fist = -0.3
      }
      m.to = m.from
      m.to.arm.hand!.z += 0.1
      (m.kit, m.weight) = (.none, nil)
      return m
    case "tate":
      guard var m = Patterns.move("press flat dumbbells") else { return nil }
      m.from.arm = along(
        V3(0.2, 0, 1), V3(0, 0, 1), elbow: V3(1, 0, 0), palm: V3(0, -1, 0))
      m.to.arm = along(
        V3(1, 0.1, 0.75), V3(-0.75, 0, 0.42), elbow: V3(1, 0, 0.4), palm: V3(0, -1, 0))
      (m.main, m.helps, m.weight) = (["triceps"], ["chest"], 9)
      return m
    case "behindwrist":
      guard var m = Patterns.move("shrug barbell behind") else { return nil }
      (m.from.shrug, m.to.shrug) = (0, 0)
      m.to.arm.grip = V3(0, -0.72, -0.7)
      m.to.arm.palm = V3(0, 0.7, -0.72)
      (m.main, m.helps, m.weight, m.stay) = (["forearm"], [], 25, 0.4)
      return m
    default: return nil
    }
  }

  // MARK: Hips

  private static func moreHips(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "hipbell":
      // A dumbbell across the hips, with a hand on each end.
      guard var m = Patterns.move(w.has("one") ? "thrust one" : "thrust") else { return nil }
      let hold = Arm.near(
        V3(1.95, 2.9, 2.05), elbow: V3(1, -0.2, -0.6), grip: V3(-0.1, -1, 0.2),
        palm: V3(-1, 0, 0))
      each(&m) {
        $0.arm = hold
        $0.fist = -0.2
        for i in $0.right.indices { ($0.right[i].arm, $0.right[i].fist) = (hold, -0.2) }
      }
      // The thighs come up towards the hands at the bottom.
      m.from.arm.hand!.y += 0.75
      for i in m.from.right.indices { m.from.right[i].arm.hand!.y += 0.75 }
      let on = Part.Spot.limb("hips")
      m.parts += [
        Part(form: .roll(0.16, 1.2), on: on, at: V3(0, 1.4, 1.95), look: .steel, rests: true),
        Part(
          form: .wheel(0.7, 0.6), on: on, at: V3(0.6, 1.4, 1.95), look: .dark, pair: true,
          rests: true),
      ]
      m.weight = 24
      return m
    case "gorillarow":
      // Wide over two weights on the floor, and one at a time is pulled to the hip.
      let kettles = w.has("kettlebells")
      var low = Pose()
      (low.foot, low.out, low.knee) = (V3(4.1, -7.46, 0), 32, V3(0.9, 0, 1))
      (low.lean, low.head, low.load) = (80, -26, 0.2)
      low.hips = V3(0, kettles ? -2.7 : -3.3, 0)
      low.bend = kettles ? 4 : 10
      let high = Room.floor + (kettles ? 3.1 : 0.9)
      let z = point(low, V3(0, 5.8, 0)).z
      low.arm = .at(
        V3(kettles ? 1.75 : 1.4, high, z + 0.3), elbow: V3(0.6, 0.1, -1), grip: V3(0, -1, 0),
        palm: V3(-1, 0, 0),
        along: V3(0, 0, 1))
      low.other { _ in }
      var up = low
      let shoulder = point(low, V3(0, 5.8, 0))
      up.arm.hand = V3(kettles ? 1.75 : 1.4, shoulder.y - 2.9, shoulder.z - 1.1)
      up.arm.elbow = V3(0.3, 0.8, -1)
      up.twist = 5
      var like = Move(
        name: "", from: low, to: up, main: ["upper-back"],
        helps: ["biceps", "trapezius", "gluteal"], turn: 0.8)
      (like.kit, like.weight) = (kettles ? .kettlebells : .dumbbells, 20)
      like.more = [Side(turn: 1.5)]
      return there(low, [(1.1, up), (1.3, low), (1.1, up.mirrored)], like: like)
    case "legcurlbench":
      guard var m = Patterns.move("free legcurl dumbbell") else { return nil }
      let top: Float = -4.4
      each(&m) {
        $0.rests = (top, on: ["hips", "spine", "chest", "thigh"])
        let z = $0.hips.z + 5.8
        $0.arm = .at(
          V3(2.15, top - 0.35, z + 0.6), elbow: V3(1, 0.3, -0.3), grip: V3(-0.3, -0.5, 0.8),
          palm: V3(-1, 0, 0.2), along: V3(0, 0, 1))
        $0.fist = 0.15
      }
      m.parts.removeFirst()
      let (a, b): (Float, Float) = (-4.2, 8.4)
      m.parts += [
        Part(form: .box(V3(2.6, 0.7, b - a)), at: V3(0, top - 0.36, (a + b) / 2)),
        Room.beam(V3(0, top - 0.7, a + 1.4), V3(0, Room.low, a + 1.4), 0.5),
        Room.beam(V3(0, top - 0.7, b - 1.4), V3(0, Room.low, b - 1.4), 0.5),
        Room.beam(V3(-1.6, Room.low, a + 1.4), V3(1.6, Room.low, a + 1.4)),
        Room.beam(V3(-1.6, Room.low, b - 1.4), V3(1.6, Room.low, b - 1.4)),
        Room.beam(V3(0, Room.low, a + 1.4), V3(0, Room.low, b - 1.4)),
      ]
      return m
    case "flutterprone":
      guard var m = Patterns.move("superman arms") else { return nil }
      var up = m.from
      up.arm = along(
        V3(0.9, 0.62, 0.02), V3(-0.95, 0.5, 0.16), elbow: V3(1, 0.4, -0.2), palm: V3(0, 0, 1))
      up.fist = -0.2
      up.leg = Leg(flex: -14, out: 2, knee: 4, ankle: 40)
      up.head = -4
      up.other { $0.leg = Leg(flex: -2, out: 2, knee: 4, ankle: 40) }
      (m.from, m.to, m.keys) = (up, up.mirrored, [])
      (m.main, m.helps) = (["gluteal"], ["hamstring", "lower-back"])
      (m.lower, m.lift, m.stay, m.turn) = (0.6, 0.6, 0.05, 1.5)
      return m
    case "straplunge":
      guard var m = Patterns.move("lunge bulgarian") else { return nil }
      m.parts =
        Room.rig(13, z: -4.9) + [
          Part(
            form: .stick(0.09, to: .room, V3(-1.3, 13, -4.9)), on: .joint("footR"),
            at: V3(0, 0.35, 0.1), look: .band)
        ]
      m.helps = ["hamstring", "adductors", "abs"]
      return m
    case "siderotate":
      guard var m = Patterns.move("clamshell") else { return nil }
      m.to = m.from
      let arm = { (fore: V3, palm: V3) -> Arm in
        along(V3(0.22, -1, 0.02), fore, elbow: V3(0, -1, -0.3), palm: palm)
      }
      m.from.arm = arm(V3(-0.42, -0.05, 1), V3(-1, 0, -0.42))
      m.to.arm = arm(V3(0.85, -0.05, 0.55), V3(-0.55, 0, 0.85))
      (m.from.fist, m.to.fist) = (1, 1)
      (m.kit, m.weight, m.main, m.helps) = (.dumbbell, 3, ["deltoids"], ["upper-back"])
      (m.turn, m.more) = (1.1, [Side(turn: 1.5)])
      return m
    case "hack":
      // The bar comes up behind the legs, so the hips go straight down and not back.
      guard var m = Patterns.move("shrug barbell behind") else { return nil }
      (m.from.shrug, m.to.shrug) = (0, 0)
      var low = m.from
      low.lean = 34
      low.head = -14
      low.hips = V3(0, -4.3, -0.4)
      low.load = 0.5
      low.foot = V3(1.7, -7.46, 0)
      (low.toe, low.out, low.knee) = (0, 12, V3(0.35, 0, 1))
      m.from.foot = low.foot
      m.from.out = 12
      m.from.knee = low.knee
      m.from.load = 0.5
      low.arm.upper = V3(0.24, -1, -0.16)
      low.arm.fore = V3(0.12, -1, -0.24)
      m.to = m.from
      m.from = low
      (m.main, m.helps, m.weight) = (["quadriceps", "gluteal"], ["hamstring", "forearm"], 60)
      (m.lower, m.lift, m.turn, m.stay) = (1.4, 2, 1, Move.hold)
      m.more = [Side(turn: 1.55), Side(turn: 2.5)]
      return m
    case "lungetwist":
      guard var m = Patterns.move("lunge forward") else { return nil }
      let hold = Arm.near(
        V3(0.5, 4.4, 2.9), elbow: V3(1, -0.4, -0.2), grip: V3(-0.8, 0.3, 0.5), palm: V3(-0.5, 0, -1)
      )
      each(&m) { ($0.arm, $0.fist) = (hold, 0.6) }
      each(&m) { if !$0.right.isEmpty { ($0.right[0].arm, $0.right[0].fist) = (hold, 0.6) } }
      m.to.twist = 34
      (m.main, m.helps) = (["quadriceps", "gluteal"], ["obliques", "hamstring", "adductors"])
      return m
    case "hipcircles":
      let at = { (x: Float, z: Float) -> Pose in
        var p = Pose()
        (p.foot.x, p.knee) = (2, V3(0.3, 0, 1))
        p.hips = V3(x, -0.35, z)
        p.lean = z * -9
        p.roll = x * 6
        p.side = x * -5
        p.arm = Arm.near(
          V3(2.5, 3.2, 0.3), elbow: V3(1, 0, -0.6), grip: V3(-0.5, -0.6, 0.5),
          palm: V3(-0.9, 0.2, -0.3))
        p.fist = -0.1
        return p
      }
      var like = Move(
        name: "", from: at(0, 1), to: at(0, 1), main: ["gluteal"], helps: ["obliques"], turn: 0.5)
      like.stay = 0
      return there(
        at(0, 0.9),
        [
          (0.7, at(0.8, 0.5)), (0.6, at(1.05, -0.2)), (0.7, at(0.6, -0.9)), (0.6, at(-0.6, -0.9)),
          (0.7, at(-1.05, -0.2)), (0.6, at(-0.8, 0.5)),
        ], like: like)
    case "monster":
      var wide = Pose()
      wide.foot = V3(2, -7.46, 0.1)
      wide.hips.y = -0.9
      wide.lean = 16
      wide.knee = V3(0.35, 0, 1)
      wide.arm = along(V3(0.3, -1, 0.5), V3(-0.5, 0.35, 1), elbow: V3(0.6, -0.6, -0.6))
      wide.fist = 0.4
      var out = wide
      out.foot.x = 3.3
      out.hips.x = 0.9
      out.other { $0.foot.x = 2 }
      var m = Move(
        name: "", from: wide, to: out, main: ["gluteal"], helps: ["quadriceps"], turn: 0.4,
        lower: 0.8, lift: 1)
      m.parts = loop
      m.more = [Side(turn: 1.4)]
      return m
    default: return nil
    }
  }

  // MARK: Trunk

  private static func moreTrunk(_ name: String) -> Move? {
    switch name {
    case "situpbell":
      guard var m = Patterns.move("situp goblet") else { return nil }
      each(&m) { $0.arm.hand? += V3(0, 0.6, 0.05) }
      m.to.lean = -36
      return m
    case "touchers":
      guard var m = Patterns.move("crunch up reach") else { return nil }
      m.to.bend *= 0.8
      m.to.arm.fore.y -= 0.12
      return m
    case "buttup":
      guard var m = Patterns.move("plank hold") else { return nil }
      let flat = m.from
      let elbow = point(flat, V3(0, 5.8, 0))
      var up = flat
      up.lean = 107
      let shoulder = V3(0, elbow.y + 0.1, elbow.z - 0.7)
      up.hips = shoulder - about(V3(1, 0, 0), up.lean).act(V3(0, 4.5, -0.07)) - V3(0, 1.31, 0.07)
      up.toe = 58
      up.ball = -54
      up.knee = V3(0, -1, 0.6)
      up.head = -4
      m.from = flat
      m.to = up
      (m.main, m.helps, m.lower, m.lift, m.stay) = (
        ["abs"], ["deltoids", "obliques"], 1.6, 1.8, 0.4
      )
      return m
    case "planchehold":
      guard var m = Patterns.move("pushup") else { return nil }
      each(&m) {
        $0.arm.hand!.z -= 1.3
        $0.arm.hand!.x = 2.5
        $0.arm.grip = V3(1, 0, 0.3)
        $0.arm.elbow = V3(0.4, 0.3, -1)
      }
      m.to = m.from
      m.to.bend -= 1
      (m.main, m.helps) = (["deltoids", "chest"], ["triceps", "abs"])
      return m
    case "halo":
      // The bell goes around the head, close to it, with the elbows bent.
      let b = standing()
      let at = { (x: Float, y: Float, z: Float) -> Pose in
        var p = b.pose
        p.arm = Arm.near(
          V3(0.55, y, z), elbow: V3(1, -0.4, 0.2), grip: V3(0, 1, 0), palm: V3(-1, 0, 0))
        p.arm.hand!.x += x
        p.other { $0.arm.hand!.x -= 2 * x }
        return p
      }
      var like = b.move(.loose, .loose, ["deltoids"], ["trapezius", "abs"])
      (like.kit, like.weight) = (.goblet, 8)
      return there(
        at(0, 7.4, 3.6),
        [
          (0.7, at(2.6, 9, 1.9)), (0.7, at(2.2, 10, -1.2)), (0.6, at(0, 9.9, -2.5)),
          (0.6, at(-2.2, 10, -1.2)), (0.7, at(-2.6, 9, 1.9)),
        ], like: like)
    case "wraise":
      guard var m = Patterns.move("superman arms") else { return nil }
      var low = m.from
      low.head = -8
      low.arm = along(
        V3(0.85, -0.5, 0.02), V3(0.3, 1, 0.06), elbow: V3(1, -0.6, 0), palm: V3(-0.2, 0, 1))
      var up = low
      up.arm = along(
        V3(0.85, -0.5, -0.3), V3(0.3, 1, -0.2), elbow: V3(1, -0.6, -0.2), palm: V3(-0.2, 0, 1))
      (up.bend, up.reach) = (-7, -0.3)
      (m.from, m.to, m.keys) = (low, up, [])
      (m.main, m.helps, m.stay) = (["trapezius", "deltoids"], ["upper-back"], 0.8)
      return m
    default: return nil
    }
  }
}
