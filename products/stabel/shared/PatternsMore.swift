import simd

/// The last ones: small changes to a movement that is already right.
extension Patterns {
  static func freeMore(_ name: String, _ w: inout Words) -> Move? {
    let made =
      morePush(name, &w) ?? morePull(name, &w) ?? moreLegs(name, &w) ?? moreLoose(name, &w)
    let other =
      made ?? oneHand(name) ?? otherGrip(name) ?? moreHips(name, &w) ?? moreTrunk(name)
    let last =
      lastArms(name) ?? lastBars(name) ?? lastLegs(name, &w) ?? lastTrunk(name)
      ?? necks(name)
    return other ?? last ?? barsAgain(name, &w) ?? cablesAgain(name) ?? handsAgain(name, &w)
      ?? legsAgain(name, &w) ?? looseAgain(name)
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
        V3(1, 0.12, -0.12), V3(-0.35, 0.55, 0.8), elbow: V3(1, 0, -0.2), palm: V3(0, -0.8, 0.5))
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
    default: return nil
    }
  }

  // MARK: Arms

  private static func lastArms(_ name: String) -> Move? {
    switch name {
    case "isorow":
      guard var m = Patterns.move("row seated machine") else { return nil }
      let rest = m.from.arm
      each(&m) { $0.other { $0.arm = rest } }
      m.weight = 25
      return m
    case "tricepsmachine":
      // The arms on the pad of a curl machine, and the other way.
      guard var m = Patterns.move("curl preacher machine") else { return nil }
      (m.from, m.to) = (m.to, m.from)
      each(&m) { $0.arm.palm = -$0.arm.palm }
      (m.main, m.helps) = (["triceps"], [])
      return m
    case "cableconcentration":
      guard var m = Patterns.move("curl concentration") else { return nil }
      let (parts, end) = Room.tower(ahead: 11, y: -7)
      (m.kit, m.weight) = (.none, 10)
      m.parts += parts + Room.held("one", to: end)
      m.turn = 1.4
      return m
    case "lyingcablecurl":
      var p = onBack(knees: false)
      let arm = { (fore: V3, palm: V3) -> Arm in
        var arm = along(V3(0.1, -1, 0.12), fore, elbow: V3(0.3, 0, -1), palm: palm)
        (arm.along, arm.wide) = (Arm.across, 2.2)
        return arm
      }
      p.arm = arm(V3(0.02, -1, 0.42), V3(0, 0.42, 1))
      var up = p
      up.arm = arm(V3(-0.02, 0.6, 0.9), V3(0, 0.9, -0.6))
      let (parts, end) = Room.tower(ahead: 15, y: -6.6)
      var m = Move(name: "", from: p, to: up, main: ["biceps"], helps: ["forearm"], turn: 1)
      m.weight = 25
      m.parts = [Room.mat(-9, 9)] + parts + Room.held("bar", to: end)
      m.more = [Side(turn: 1.5)]
      return m
    case "inclinepushdown":
      var b = lying(40)
      let at = { (deg: Float) -> Pose in
        let a = deg * .pi / 180
        let way = V3(0.02, -cos(a), sin(a))
        var p = b.pose
        p.arm = along(way, way + V3(0, 0, 0.08), elbow: V3(1, 0, 0), palm: V3(0, -sin(a), -cos(a)))
        (p.arm.along, p.arm.wide) = (Arm.across, 2.1)
        return p
      }
      b.turn = 1
      var m = b.move(at(150), at(28), ["triceps", "upper-back"], ["deltoids"])
      m.keys = [(0.5, at(89))]
      let (parts, end) = Room.tower(ahead: -14, y: 10)
      m.parts += parts + Room.held("bar", to: end)
      (m.weight, m.lower, m.lift) = (25, 1.4, 2)
      return m
    case "crosspull":
      let b = standing()
      let from = Arm(
        upper: V3(0.05, 0.8, 0.7), fore: V3(-0.6, 0.75, 0.35), elbow: V3(0.8, -0.6, 0),
        grip: V3(-0.6, 0.75, 0.35), palm: V3(-0.6, -0.7, 0))
      let to = Arm(
        upper: V3(0.4, -1, -0.2), fore: V3(-0.45, 0.5, 0.8), elbow: V3(0.5, -0.4, -1),
        grip: V3(-0.45, 0.5, 0.8), palm: V3(-0.7, -0.7, 0))
      var m = b.move(from, to, ["upper-back"], ["biceps", "deltoids"])
      let (parts, end) = Room.tower(left: -7.5, y: 11.5)
      m.parts = shifted(parts + Room.held("one", to: end), V3(0, 0, 2.6))
      var words = Words("one")
      share(&m, &words)
      (m.weight, m.turn, m.more) = (20, 0.35, [Side(turn: 1.2)])
      return m
    case "drivers":
      // A plate held out in front, turned like a wheel.
      let b = standing()
      let at = { (deg: Float) -> Pose in
        let a = deg * .pi / 180
        var p = b.pose
        let hand = { (side: Float) -> Arm in
          .near(
            V3(1.75 * cos(a), 5.5 + side * 1.75 * sin(a), 5.2), elbow: V3(0.7, -1, 0),
            grip: V3(-0.2, 0.1, 1), palm: V3(-cos(a), -side * sin(a), 0))
        }
        p.fist = 0.52
        p.arm = hand(1)
        p.other { $0.arm = hand(-1) }
        return p
      }
      var like = b.move(.loose, .loose, ["deltoids"], ["trapezius", "forearm"])
      like.weight = 10
      like.parts = [
        Part(form: .wheel(1.6, 0.3), on: .hands, at: .zero, look: .dark, rests: true, yaw: 90)
      ]
      return there(at(0), [(0.8, at(50)), (1.4, at(-50)), (0.8, at(0))], like: like)
    default: return nil
    }
  }

  // MARK: Bars and weights on the floor

  /// Straight from the toes to shoulders this high over the floor, with the hands under them.
  private static func raised(_ m: inout Move, by rise: Float, x: Float? = nil) {
    each(&m) {
      let toes = V3($0.foot.x, -6.36, -6.4)
      let old = point($0, V3(0, 5.8, 0))
      let q = Pose.plank(
        ankle: toes, lean: acos((min(old.y + rise, toes.y + 13.2) - toes.y) / 13.29) * 180 / .pi)
      ($0.hips, $0.lean, $0.knee) = (q.hips, q.lean, q.knee)
      let shift = V3(0, rise, point($0, V3(0, 5.8, 0)).z - old.z)
      let move = { (p: inout Pose) in
        if p.arm.hand != nil, !p.arm.onChest, !p.arm.near { p.arm.hand! += shift }
        if let x, p.arm.hand != nil { p.arm.hand!.x = x }
      }
      move(&$0)
      for i in $0.right.indices { move(&$0.right[i]) }
    }
  }
  private static func lastBars(_ name: String) -> Move? {
    switch name {
    case "renegade":
      guard var m = Patterns.move("pushup dumbbells row") else { return nil }
      raised(&m, by: 1.72)
      (m.kit, m.weight) = (.kettlebells, 12)
      return m
    case "closebell":
      guard var m = Patterns.move("pushup narrow") else { return nil }
      raised(&m, by: 2, x: 0.52)
      let z = m.from.arm.hand!.z + 0.3
      each(&m) { $0.arm.elbow = V3(1, 0.3, -0.5) }
      let piece = { (thick: Float, from: Float, to: Float, look: Part.Look) in
        Part(
          form: .stick(thick, to: .room, V3(0, Room.floor + to, z)),
          at: V3(0, Room.floor + from, z), look: look)
      }
      m.parts += [
        piece(0.16, 0.6, 1.4, .steel), piece(0.85, 0, 0.75, .dark), piece(0.85, 1.25, 2, .dark),
      ]
      return m
    case "pseudoplanche":
      guard var m = Patterns.move("pushup") else { return nil }
      each(&m) {
        $0.arm.hand!.z -= 1
        $0.arm.grip = V3(1, 0, 0.2)
        $0.arm.elbow = V3(0.4, 0.3, -1)
      }
      (m.main, m.helps) = (["deltoids", "chest"], ["triceps", "abs"])
      return m
    case "commando":
      guard var m = Patterns.move("pullup neutral") else { return nil }
      let hand = { (z: Float) -> Arm in
        .at(
          V3(0, 12.9, z), elbow: V3(1, -0.8, 0.2), grip: V3(0, 1, 0), palm: V3(-1, 0, 0),
          along: V3(0, 0, 1))
      }
      each(&m) {
        $0.arm = hand(1)
        $0.other { $0.arm = hand(-0.4) }
        $0.leg = Leg(flex: -4, out: 0, knee: 40, ankle: 30)
      }
      m.from.hips = V3(0, 1.3, -0.3)
      m.to.hips = V3(1.6, 5.2, -0.4)
      m.parts = Room.aside(Room.rig(12.9))
      m.more = [Side(turn: 0.4)]
      m.turn = 1.3
      return m
    case "onehang":
      // One hand holds the bar, and the feet carry the rest.
      guard var m = Patterns.move("free onechin") else { return nil }
      each(&m) {
        $0.leg = nil
        ($0.foot, $0.knee) = (V3(0.4, -6.86, 0.2), V3(0.1, 0, 1))
        $0.other {
          $0.leg = nil
          $0.foot = V3(2.2, -6.86, 0.2)
        }
      }
      m.to = m.from
      m.from.hips.y = 0.45
      m.to.hips = V3(-1.1, 0.2, -0.3)
      (m.keys, m.flies) = ([], false)
      m.parts.append(Room.box(V3(5, 0.6, 3.2), V3(-0.9, 0, 0.6)))
      (m.main, m.helps, m.lower, m.lift, m.stay) = (["upper-back"], ["forearm"], 2, 2, 1)
      return m
    case "muscleup":
      guard var m = Patterns.move("pullup") else { return nil }
      let bar = m.from.arm.hand!
      let over = { (y: Float, z: Float, lean: Float, elbow: V3) -> Pose in
        var p = m.from
        (p.hips, p.lean) = (V3(0, y, z), lean)
        p.arm = .at(
          bar, elbow: elbow, grip: V3(0, 0.2, 1), palm: V3(0, -1, 0.2), along: Arm.across)
        return p
      }
      var high = m.to
      high.hips = V3(0, 7, -3)
      high.lean = -6
      let turn = over(10, -3.7, 46, V3(0.6, 0.5, -1))
      let top = over(13.1, -1.5, 8, V3(0.6, 0.1, -1))
      m = there(m.from, [(0.9, high), (0.6, turn), (1, top)], like: m)
      m.flies = true
      (m.main, m.helps) = (["upper-back", "chest", "triceps"], ["biceps", "deltoids"])
      return m
    default: return nil
    }
  }

  // MARK: Legs

  private static func lastLegs(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "zercher":
      // The bar lies in the bend of the elbows, close to the body.
      guard var m = Patterns.move("squat barbell front") else { return nil }
      let arm = along(
        V3(0.22, -1, 0.42), V3(-0.28, 0.7, 0.8), elbow: V3(0.2, -1, -0.4), palm: V3(-0.6, 0.6, -0.6)
      )
      each(&m) {
        $0.arm = arm
        $0.fist = 0.9
      }
      (m.kit, m.weight) = (.none, 50)
      let on = Part.Spot.limb("chest")
      let at = V3(0, -0.25, 2.45)
      m.parts += [
        Part(form: .roll(0.15, 14), on: on, at: at, look: .steel, rests: true),
        Part(
          form: .wheel(1.9, 0.5), on: on, at: at + V3(5.6, 0, 0), look: .dark, pair: true,
          rests: true),
      ]
      return m
    case "sidesquat":
      guard var m = Patterns.move("sidelunge dumbbells") else { return nil }
      let (foot, still) = (m.to.foot, m.to.right.first?.foot ?? m.to.foot)
      m.from.foot = foot
      m.from.out = m.to.out
      m.from.other { $0.foot = still }
      m.from.hips = V3((foot.x - still.x) / 2, -1.1, -0.2)
      m.keys = []
      return m
    case "curtsygoblet":
      guard var m = Patterns.move("curtsy goblet") else { return nil }
      m.to.hips = V3(0.5, -3.5, -1.3)
      m.to.other {
        ($0.foot, $0.toe, $0.ball) = step(-2.6, -6, tip: 58)
        $0.knee = V3(-0.15, -0.6, 1)
      }
      return m
    case "sissy":
      guard var m = Patterns.move("squat plate sissy") else { return nil }
      each(&m) {
        $0.arm = Arm(
          upper: V3(0.24, -1, 0.1), fore: V3(0.1, -1, 0.3), elbow: V3(0.3, 0, -1),
          grip: V3(0, -1, 0.1), palm: V3(-1, 0, 0))
        $0.fist = 0.3
        $0.other {
          $0.arm = .at(
            V3(3.4, 2.4, 1.4), elbow: V3(0.6, -0.6, -1), grip: V3(0.4, 0, 1), palm: V3(-1, 0, 0.4),
            along: V3(0, 1, 0))
          $0.fist = 1
        }
      }
      (m.kit, m.weight) = (.none, nil)
      m.parts += [
        Room.beam(V3(-3.4, Room.low, 1.4), V3(-3.4, 6, 1.4), 0.32),
        Room.beam(V3(-4.8, Room.low, 1.4), V3(-2, Room.low, 1.4)),
        Room.beam(V3(-3.4, Room.low, 0), V3(-3.4, Room.low, 2.8)),
      ]
      return m
    case "smithpistol":
      guard var m = Patterns.move("squat smith") else { return nil }
      each(&m) {
        $0.foot.x = 0.5
        $0.out = 4
        $0.knee = V3(0.15, 0, 1)
      }
      m.from.other { $0.leg = Leg(flex: 30, out: 2, knee: 8, ankle: 0) }
      m.to.other { $0.leg = Leg(flex: 92, out: 2, knee: 10, ankle: 0) }
      m.weight = 20
      return m
    case "smithshin":
      guard var m = Patterns.move("squat smith") else { return nil }
      let pose = { (tip: Float) -> Pose in
        var p = m.from
        p.foot = V3(1.4, -6.56, 0.1)
        (p.toe, p.out, p.lean, p.knee) = (tip, 0, 0, V3(0.1, 0, 1))
        p.hips = V3(0, 0.8, p.hips.z)
        return p
      }
      m = Move(
        name: "", from: pose(14), to: pose(-20), kit: .barbell, main: ["tibialis"], helps: [],
        turn: 0.9, lower: 1.1, lift: 1.9)
      guard let guides = Patterns.move("squat smith") else { return nil }
      m.weight = 30
      m.parts = guides.parts + [Room.box(V3(5, 0.9, 1.6), V3(0, 0, -0.4))]
      m.more = [Side(turn: 1.55, close: ["shinL", "footL", "toeL"])]
      return m
    case "crossrdl":
      // The weight is in one hand, and the other leg carries.
      guard var m = Patterns.move("singlehinge dumbbells one") else { return nil }
      each(&m) {
        var q = $0.mirrored
        (q.arm, q.fist) = ($0.arm, $0.fist)
        if let r = $0.right.first {
          q.other {
            $0.arm = r.arm
            $0.fist = r.fist
          }
        }
        $0 = q
      }
      m.to.arm.upper.x = -0.12
      m.to.arm.fore.x = -0.3
      return m
    case "getup":
      let kit: Kit = w.has("dumbbell") ? .dumbbell : .kettlebell
      let up = Arm(
        upper: V3(0.12, 1, 0), fore: V3(0, 1, 0), elbow: V3(1, 0, 0), grip: V3(0, 1, 0),
        palm: V3(-0.5, 0, 0.8))
      let front = V3(1.6, -7.46, 5.4)
      let ahead = V3(0.2, 1, 0.3)
      // The other side has a place for its hand and its foot all the way, or they would stay behind.
      let other = { (p: inout Pose, hand: V3, foot: V3, toe: Float, knee: V3) in
        let isDown = hand.y < -3
        p.other {
          $0.arm = .at(
            hand, elbow: V3(0.4, 0.2, -1), grip: isDown ? V3(1, 0, -0.5) : V3(0.1, -1, 0.1),
            palm: isDown ? V3(0, -1, 0) : V3(-1, 0, 0))
          $0.fist = isDown ? -1 : 0.3
          ($0.foot, $0.toe, $0.ball, $0.knee) = (foot, toe, 0, knee)
        }
      }
      let floor = Room.floor + 0.36
      var lie = onBack(knees: false)
      (lie.leg, lie.foot, lie.knee, lie.arm, lie.head) = (nil, front, ahead, up, 10)
      other(&lie, V3(7, floor, -3), V3(3.4, -7.45, 8), -72, ahead)
      var sit = lie
      (sit.lean, sit.hips, sit.head) = (-34, V3(0, -8.3, 0), 4)
      sit.rests = (Room.floor, on: ["hips", "thigh"])
      other(&sit, V3(4.6, floor, -3.6), V3(3.4, -7.4, 8), -72, ahead)
      // The shoulder is over the hand while the leg goes back, round the side.
      var sweep = sit
      (sweep.rests, sweep.lean, sweep.side, sweep.hips) = (nil, -24, -44, V3(-0.4, -5.9, 0.9))
      other(&sweep, V3(4.4, floor, -2), V3(3.5, -6.4, 3.2), 10, V3(0.5, 0.4, 1))
      var under = sweep
      (under.lean, under.side, under.hips) = (-18, -60, V3(-0.4, -6.25, 1))
      other(&under, V3(4.7, floor, -1.6), V3(3.2, -5.5, -1.2), 128, V3(0.8, -0.3, 1))
      var high = under
      (high.lean, high.side, high.hips) = (-9, -56, V3(-0.4, -5.8, 1.2))
      other(&high, V3(4.8, floor, -0.9), V3(1.3, -7.67, -2.9), 172, V3(0.3, 0.1, 1))
      var lift = high
      (lift.lean, lift.side, lift.hips) = (2, -14, V3(0, -2.75, 0.8))
      other(&lift, V3(4, -3.2, 0.9), V3(1.3, -7.67, -2.9), 172, V3(0.05, -0.2, 1))
      var kneel = Pose.kneeling(knee: V3(1.2, -7.55, 1.3), lean: 0)
      let shin = kneel.foot
      (kneel.foot, kneel.knee, kneel.toe, kneel.arm) = (front, V3(0.15, 0.3, 1), 0, up)
      other(&kneel, V3(3.4, -2.6, 1.9), shin, 172, V3(0.05, -0.2, 1))
      kneel.hips.y += 0.12
      var rise = kneel
      (rise.hips, rise.lean) = (V3(0, -2.4, 2.8), 10)
      other(&rise, V3(3.4, -1.7, 4), V3(1.3, -4.6, 1.8), 40, V3(0.1, -0.5, 1))
      var stand = Pose()
      (stand.hips, stand.foot, stand.arm) = (V3(0, -0.05, 5.4), front, up)
      other(&stand, V3(3.1, 0.8, 5.8), front, 0, V3(0.2, 0, 1))
      let like = Move(
        name: "", from: lie, to: stand, kit: kit, main: ["deltoids", "abs", "gluteal"],
        helps: ["quadriceps", "triceps", "obliques"], turn: 0.9)
      var m = there(
        lie,
        [
          (1.4, sit), (0.8, sweep), (0.8, under), (0.7, high), (0.5, lift), (0.8, kneel),
          (0.9, rise), (0.8, stand),
        ], like: like)
      (m.weight, m.parts) = (12, [Room.mat(-9, 11)])
      m.more = [Side(turn: 1.5)]
      return m
    case "legbehind", "legturned":
      // The leg is straight all the way, so the foot goes in a part of a circle about the hip.
      guard var m = Patterns.move("stretch legswing") else { return nil }
      let turned = name == "legturned"
      let at = { (deg: Float, out: Float) -> Pose in
        var p = m.from
        let hip = p.hips + V3(1.05, 0.95, 0)
        let a = deg * .pi / 180
        p.leg = nil
        p.foot = hip + V3(0.45 + out / 40, -cos(a), sin(a)) * V3(1, 8.3, 8.3)
        (p.toe, p.out, p.knee) = (deg < 0 ? -deg : -deg * 0.8, out, V3(0.25 + out / 60, 0.2, 1))
        return p
      }
      let far: Float = turned ? 46 : -24
      (m.from, m.to) = (at(0, turned ? 30 : 0), at(far, turned ? 30 : 0))
      m.keys = [(0.5, at(far / 2, turned ? 30 : 0))]
      m.back = []
      (m.main, m.helps) = (["gluteal"], turned ? ["quadriceps", "adductors"] : ["hamstring"])
      (m.lower, m.lift, m.stay, m.timed) = (1.4, 1.8, 0.4, false)
      return m
    case "pronekick":
      guard var m = Patterns.move("free flutterprone") else { return nil }
      let flat = Leg(flex: 0, out: 2, knee: 3, ankle: 40)
      m.from.leg = flat
      m.from.other { $0.leg = flat }
      m.to = m.from
      m.to.leg = Leg(flex: -16, out: 2, knee: 3, ankle: 40)
      (m.lower, m.lift, m.stay) = (1.2, 1.6, 0.5)
      return m
    case "ballthrust":
      guard var m = Patterns.move("thrust") else { return nil }
      m.parts = [
        Part(form: .ball(2), at: V3(0, Room.floor + 2, -5.1), look: .pad)
      ]
      return m
    case "stepjack":
      var p = Pose()
      p.foot.x = 1.1
      p.arm = .loose
      p.fist = 0.3
      p.other { _ in }
      var out = p
      out.foot.x = 3.6
      out.hips = V3(0.9, -0.35, 0)
      let high = Arm(
        upper: V3(0.6, 1, 0.05), fore: V3(0.35, 1, 0.1), elbow: V3(1, -0.5, 0),
        grip: V3(0.3, 1, 0), palm: V3(1, -0.3, 0))
      out.arm = high
      out.other { $0.arm = high }
      var half = p
      half.foot.x = 2.2
      half.hips = V3(0.4, -0.2, 0)
      let side = Arm(
        upper: V3(1, -0.1, 0.1), fore: V3(1, 0, 0.15), elbow: V3(0, -1, -0.3),
        grip: V3(1, 0, 0.1), palm: V3(0, -1, 0))
      half.arm = side
      half.other { $0.arm = side }
      let like = Move(
        name: "", from: p, to: out, main: ["quadriceps"], helps: ["deltoids", "calves"], turn: 0.3)
      return there(
        p,
        [
          (0.3, half), (0.3, out), (0.3, half), (0.3, p), (0.3, half.mirrored),
          (0.3, out.mirrored), (0.3, half.mirrored),
        ], like: like)
    case "bandpoint":
      guard var m = Patterns.move("stretch calfpull") else { return nil }
      (m.from, m.to) = (m.to, m.from)
      m.to.leg?.ankle = 24
      (m.main, m.helps, m.lower, m.lift, m.stay) = (["calves"], [], 1.3, 1.6, 0.4)
      return m
    default: return nil
    }
  }

  // MARK: Trunk and mobility

  private static func lastTrunk(_ name: String) -> Move? {
    switch name {
    case "copenhagen":
      guard var m = Patterns.move("sideplank hold") else { return nil }
      each(&m) {
        $0.leg = Leg(flex: 0, out: 2, knee: 3, ankle: 12)
        $0.other { $0.leg = Leg(flex: 0, out: 0, knee: 3, ankle: 12) }
      }
      let up = about(V3(0, 0, 1), m.to.roll)
      let hip = V3(0, 1.31, 0.07)
      let foot = m.to.hips + hip + up.act(V3(1.5, -6.6, 0.1) - hip)
      let top = foot.y - 1
      m.parts += [
        Part(form: .box(V3(3, 0.6, 6)), at: V3(foot.x + 0.3, top - 0.3, 1)),
        Room.beam(V3(foot.x + 0.3, top - 0.6, 3), V3(foot.x + 0.3, Room.low, 3), 0.44),
        Room.beam(V3(foot.x + 0.3, top - 0.6, -1), V3(foot.x + 0.3, Room.low, -1), 0.44),
      ]
      (m.main, m.helps) = (["adductors", "obliques"], ["abs", "gluteal"])
      return m
    case "touchers":
      guard var m = Patterns.move("crunch up reach") else { return nil }
      each(&m) { $0.leg = Leg(flex: 88, out: 1, knee: 14, ankle: 5) }
      m.from.arm = along(
        V3(0.14, 0.05, 1), V3(0.06, 0.05, 1), elbow: V3(1, 0, 0), palm: V3(-1, 0, 0))
      m.to.arm = along(V3(0.14, 0, 1), V3(0.06, -0.02, 1), elbow: V3(1, 0, 0), palm: V3(-1, 0, 0))
      return m
    case "bodysaw":
      guard var m = Patterns.move("trx plank"), let low = Patterns.move("plank hold") else {
        return nil
      }
      let pose = { (back: Float) -> Pose in
        let foot = V3(0.9, -4.4, -7.6 - back)
        let shoulder = Room.floor + 3.3 - back * 0.12
        var p = Pose.plank(ankle: foot, lean: acos((shoulder - foot.y) / 13.29) * 180 / .pi)
        (p.toe, p.head, p.fist) = (84, -14, 0.7)
        p.arm = low.from.arm
        p.arm.upper = V3(0, -1, 0.06 + back * 0.32)
        return p
      }
      (m.from, m.to) = (pose(0), pose(1.3))
      (m.main, m.helps, m.lower, m.lift) = (["abs"], ["deltoids", "obliques"], 1.8, 1.8)
      return m
    case "ballpull":
      guard var m = Patterns.move("free ball") else { return nil }
      var tuck = m.from
      tuck.hips = V3(0, -3.75, 0.1)
      tuck.lean = 90
      tuck.foot = V3(1.1, m.from.foot.y, -4.2)
      tuck.knee = V3(0.05, -1, 1)
      tuck.toe = 84
      m.to = tuck
      m.keys = []
      m.parts = m.parts.filter { if case .ball = $0.form { false } else { true } }
      m.parts.append(
        Part(form: .ball(1.9), on: .joint("footL"), at: V3(-1.1, -3.69, -0.3), look: .pad))
      (m.main, m.helps, m.lower, m.lift) = (["abs"], ["quadriceps", "deltoids"], 1.4, 1.6)
      return m
    case "declineraise":
      let slope: Float = -66
      let turn = about(V3(1, 0, 0), slope)
      let pose = { (flex: Float, curl: Float) -> Pose in
        var p = Pose()
        (p.lean, p.bend) = (slope, 0)
        p.hips = V3(0, -3.9, 0)
        // The shoulders stay where they are, and the hips come off the pad.
        let shoulder = point(p, V3(0, 5.8, 0))
        p.lean -= curl * 20
        p.hips += shoulder - point(p, V3(0, 5.8, 0))
        p.head = 4 + curl * 20
        p.leg = Leg(flex: flex, out: 2, knee: 84, ankle: 15)
        p.arm = .near(
          V3(1.5, 10.2, 0.2), elbow: V3(1, 0, 0.6), grip: V3(-0.2, 0.4, -1), palm: V3(-1, 0, 0),
          along: V3(0, 1, 0))
        return p
      }
      var m = Move(
        name: "", from: pose(56, 0), to: pose(124, 1), main: ["abs"], helps: ["obliques"],
        turn: 1.1,
        lower: 1.3, lift: 2)
      m.keys = [(0.6, pose(100, 0))]
      m.more = [Side(turn: 1.55)]
      let middle = V3(0, -3.9, 0) + V3(0, 1.31, 0.07) + turn.act(V3(0, 3.2, -1.42))
      let (a, b) = (middle + turn.act(V3(0, -4, -0.4)), middle + turn.act(V3(0, 4, -0.4)))
      m.parts = [
        Part(form: .box(V3(2.8, 9.6, 0.7)), at: middle, tilt: slope),
        Room.beam(a, V3(0, Room.low, a.z), 0.44), Room.beam(b, V3(0, Room.low, b.z), 0.44),
        Room.foot(a.z), Room.foot(b.z), Room.rail(b.z, a.z),
      ]
      return m
    case "updown":
      // One hand is put down and then the other, and back the same way.
      guard let m = Patterns.move("plank updown") else { return nil }
      var low = m.from
      low.arm.hand!.y += 0.25
      let high = m.to
      var half = low
      half.lean = (low.lean + high.lean) / 2
      half.hips = (low.hips + high.hips) / 2
      half.roll = 9
      half.arm = high.arm
      half.fist = high.fist
      half.other {
        $0.arm = low.arm
        $0.fist = low.fist
      }
      // The other hand goes first the next time.
      var n = chain(both(low), [(1, half), (1, both(high)), (1, half), (1, both(low))])
      (n.main, n.helps, n.parts, n.turn, n.more) = (m.main, m.helps, m.parts, m.turn, m.more)
      (n.loops, n.timed, n.stay) = (true, false, 0)
      return n
    default: return nil
    }
  }

  // MARK: The neck

  private static func necks(_ name: String) -> Move? {
    var sit = Room.sitting(2)
    sit.arm = .at(
      V3(1.75, -1.7, 2.7), elbow: V3(0.6, -0.4, -1), grip: V3(-0.15, -0.1, 1), palm: V3(0, -1, 0))
    sit.fist = 0
    let shown = { (from: Pose, to: Pose) -> Move in
      var m = Move(
        name: "", from: from, to: to, main: ["neck"], helps: ["trapezius"], turn: 0.9, lower: 1.8,
        lift: 1.8)
      (m.stay, m.parts, m.more) = (0.6, Room.chair(), [Side(turn: 1.5)])
      return m
    }
    switch name {
    case "neckback":
      var back = sit
      back.head = -30
      return shown(sit, back)
    case "neckfront", "neckside":
      let side = name == "neckside"
      var p = sit
      p.arm =
        side
        ? .near(
          V3(1.45, 7.9, 0.3), elbow: V3(1, -0.3, 0), grip: V3(-0.3, 1, 0), palm: V3(-1, -0.2, 0))
        : .near(
          V3(0.7, 8, 1.85), elbow: V3(1, -0.4, 0.3), grip: V3(-0.6, 0.8, 0), palm: V3(0, 0, -1))
      if side { p.other { $0.arm = sit.arm } }
      var push = p
      if side { push.tilt = 2 } else { push.head = 2 }
      return shown(p, push)
    default: return nil
    }
  }

  // MARK: Bars and weights, once more

  /// A weight that lies across the hips, with a hand on each end.
  private static func onHips(_ m: inout Move, bell: Bool = false) {
    let hold = Arm.near(
      V3(bell ? 1.15 : 1.95, 2.9, bell ? 2.5 : 2.05), elbow: V3(1, -0.2, -0.6),
      grip: V3(-0.1, -1, 0.2), palm: V3(-1, 0, 0))
    each(&m) {
      $0.arm = hold
      $0.fist = -0.2
      for i in $0.right.indices { ($0.right[i].arm, $0.right[i].fist) = (hold, -0.2) }
    }
    m.from.arm.hand!.y += 0.75
    for i in m.from.right.indices { m.from.right[i].arm.hand!.y += 0.75 }
    let on = Part.Spot.limb("hips")
    if bell {
      m.parts += [
        Part(form: .ball(0.78), on: on, at: V3(0, 1.4, 2.1), look: .dark, rests: true),
        Part(form: .roll(0.16, 1), on: on, at: V3(0, 2.6, 2.2), look: .steel, rests: true),
      ]
      m.weight = 24
      return
    }
    m.parts += [
      Part(form: .roll(0.16, 1.2), on: on, at: V3(0, 1.4, 1.95), look: .steel, rests: true),
      Part(
        form: .wheel(0.7, 0.6), on: on, at: V3(0.6, 1.4, 1.95), look: .dark, pair: true,
        rests: true),
    ]
    m.weight = 24
  }
  /// A bar in one hand that points forward and back.
  private static func lengthwise(_ on: Part.Spot) -> [Part] {
    [
      Part(form: .roll(0.15, 14), on: on, at: V3(0, -0.85, 0), look: .steel, rests: true, yaw: 90),
      Part(
        form: .wheel(1.9, 0.5), on: on, at: V3(0, -0.85, 5.6), look: .dark, rests: true, yaw: 90),
      Part(
        form: .wheel(1.9, 0.5), on: on, at: V3(0, -0.85, -5.6), look: .dark, rests: true, yaw: 90),
    ]
  }

  private static func barsAgain(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "ezupright":
      guard var m = Patterns.move("upright ez") else { return nil }
      each(&m) {
        $0.arm.upper.z += 0.12
        $0.arm.fore.z += 0.12
      }
      m.to.arm.upper = V3(0.8, -0.47, 0.75)
      return m
    case "sumopull":
      // Up from the floor between wide feet, and on up to the chest.
      guard var m = Patterns.move("hinge sumo bell") else { return nil }
      let (low, stand) = (m.to, m.from)
      var high = stand
      high.arm = Arm(
        upper: V3(0.5, 0.08, 0.85), fore: V3(-0.86, -0.2, 0.42), elbow: V3(1, 0.4, 0),
        grip: V3(-0.6, -0.7, 0.4), palm: V3(-0.6, 0.6, -0.3))
      m = there(low, [(0.8, stand), (0.5, high)], like: m)
      (m.main, m.helps) = (["trapezius", "gluteal"], ["deltoids", "quadriceps", "adductors"])
      (m.weight, m.stay) = (20, 0.2)
      return m
    case "raisepull":
      // From the thighs, over the chest and down behind the head in one arc.
      let bar = w.one(of: ["barbell", "dumbbells"], or: "barbell") == "barbell"
      guard var m = Patterns.move("pullover flat barbell") else { return nil }
      if !bar {
        each(&m) {
          ($0.arm.along, $0.arm.wide) = (nil, nil)
          $0.arm.upper.x = 0.2
          $0.arm.fore.x = 0.1
        }
      }
      var low = m.from
      low.arm.upper = V3(low.arm.upper.x + 0.1, 0.3, 0.95)
      low.arm.fore = V3(low.arm.fore.x, 0.3, 0.95)
      low.arm.grip = V3(-0.1, 0.3, 0.95)
      low.arm.palm = V3(0, -0.95, 0.3)
      let (high, back) = (m.from, m.to)
      m = there(low, [(1.1, high), (1.1, back)], like: m)
      (m.kit, m.weight) = (bar ? .barbell : .dumbbells, bar ? 25 : 8)
      (m.main, m.helps) = (["chest", "upper-back"], ["deltoids", "triceps"])
      return m
    case "feetbridge":
      guard var m = Patterns.move("bridge") else { return nil }
      each(&m) { $0.foot = V3(1.4, -3.7, 5.9) }
      m.from.hips.z += 0.5
      m.from.rests = (Room.floor, on: ["hips", "chest", "spine"])
      m.to.lean = -122
      m.to.hips = V3(0, -5.68, 0.3)
      m.to.head += 8
      m.parts.append(Room.box(V3(5, 3.7, 3), V3(0, 0, 6.4)))
      onHips(&m)
      return m
    case "feetthrust":
      guard var m = Patterns.move("thrust") else { return nil }
      let z = m.from.foot.z
      each(&m) {
        $0.foot = V3($0.foot.x, -5.3, z + 0.7)
        for i in $0.right.indices { $0.right[i].foot = $0.foot }
      }
      m.parts.append(Room.box(V3(5, 2.1, 3), V3(0, 0, z + 1.2)))
      onHips(&m)
      m.from.arm.hand!.y += 1.05
      for i in m.from.right.indices { m.from.right[i].arm.hand!.y += 1.05 }
      m.helps = ["hamstring"]
      return m
    case "bellthrust":
      guard var m = Patterns.move("thrust") else { return nil }
      onHips(&m, bell: true)
      return m
    case "bridgepress":
      guard let press = Patterns.move("press floor dumbbells one"), let up = Patterns.move("bridge")
      else { return nil }
      // The hips go up with the weight, and down with it.
      var m = press
      let on = { (p: inout Pose, body: Pose) in
        (p.lean, p.hips, p.head) = (body.lean, body.hips, body.head)
        (p.foot, p.knee, p.rests) = (body.foot, body.knee, nil)
      }
      on(&m.from, up.to)
      on(&m.to, up.from)
      (m.main, m.helps) = (["chest"], ["triceps", "deltoids", "gluteal", "hamstring"])
      return m
    case "inclinecurl":
      guard var m = Patterns.move("curl incline barbell") else { return nil }
      let upper = V3(0.16, -0.62, 0.78)
      (m.from.arm.upper, m.to.arm.upper) = (upper, upper)
      m.from.arm.fore = V3(0.08, 0.06, 1)
      m.from.arm.grip = m.from.arm.fore
      m.from.arm.palm = V3(0, 1, 0.25)
      m.to.arm.fore = V3(0.02, 1, -0.15)
      m.to.arm.grip = m.to.arm.fore
      m.to.arm.palm = V3(0, -0.15, -1)
      m.keys = []
      return m
    case "altclean":
      // One comes up while the other hangs, and then the other.
      guard let m = Patterns.move("clean kettlebells hang power") else { return nil }
      let hang = Arm(
        upper: V3(0.34, -1, 0.1), fore: V3(0.3, -1, 0.14), elbow: V3(0.3, 0, -1),
        grip: V3(0, -1, 0), palm: V3(-1, 0, 0))
      let still = { (p: Pose) -> Pose in
        var q = p
        q.other {
          $0.arm = hang
          $0.fist = 1
        }
        return q
      }
      let low = still(m.from)
      let top = still(m.to)
      // Most of the time goes to where the bell turns over the hand.
      let slow = { (t: Float) -> Float in
        t < 0.3 ? t * 0.4 : t < 0.42 ? 0.12 + (t - 0.3) * 4.8 : 0.696 + (t - 0.42) * 0.524
      }
      let ways = m.keys.map { (slow($0.0), still($0.1)) }
      var n = m
      (n.from, n.to, n.back) = (top, top.mirrored, [])
      n.keys = ways.reversed().map { ((1 - $0.0) / 2, $0.1) } + [(0.5, low)]
      n.keys += ways.map { (0.5 + $0.0 / 2, $0.1.mirrored) }
      (n.loops, n.timed, n.stay, n.lower, n.lift) = (true, false, 0, 1.9, 1.9)
      return n
    case "sidelift":
      // A bar beside the body, held in the middle with one hand.
      guard var m = Patterns.move("hinge floor trap") else { return nil }
      each(&m) {
        $0.other {
          $0.arm = .loose
          $0.arm.upper.x = 0.6
          $0.fist = 0.3
        }
      }
      m.kit = .none
      m.parts = lengthwise(.joint("handL"))
      (m.main, m.helps, m.weight) = (
        ["quadriceps", "gluteal"], ["hamstring", "obliques", "forearm"], 40
      )
      return m
    case "haloextend":
      guard var m = Patterns.move("free halo") else { return nil }
      let front = m.from
      var back = front
      back.arm.hand = V3(0.55, 9.9, -2.5)
      let behind = back.arm
      back.other { $0.arm = behind }
      var up = back
      up.arm = Arm.near(
        V3(0.55, 12.6, -0.5), elbow: V3(1, 0, 0.6), grip: V3(0, 1, 0), palm: V3(-1, 0, 0))
      let top = up.arm
      up.other { $0.arm = top }
      let side = m.keys.isEmpty ? [] : Array(m.keys.prefix(2)).map { $0.1 }
      guard side.count == 2 else { return nil }
      m = there(
        front, [(0.7, side[0]), (0.7, side[1]), (0.6, back), (0.8, up)], like: m)
      (m.main, m.helps) = (["deltoids", "triceps"], ["trapezius", "abs"])
      return m
    case "widepull":
      var words = Words("decline")
      var b = base(&words)
      b.bench = -14
      let at = { (upper: V3, fore: V3, palm: V3) -> Arm in
        var arm = along(upper, fore, elbow: V3(1, -0.1, 0.2), palm: palm)
        (arm.along, arm.wide) = (Arm.across, 3.6)
        return arm
      }
      var m = b.move(
        at(V3(0.35, 0, 1), V3(0.12, 0, 1), V3(0, -1, 0.1)),
        at(V3(0.4, 1, -0.1), V3(0.12, 1, -0.05), V3(0, 0.1, 1)), ["chest", "upper-back"],
        ["deltoids", "triceps"])
      (m.kit, m.weight) = (.barbell, 30)
      return m
    case "presscrush":
      // The same bar all the way, so every place is a place for the hand.
      guard let press = Patterns.move("press decline barbell narrow") else { return nil }
      let (up, down) = (press.from, press.to)
      let bent = { (y: Float, z: Float, grip: V3, palm: V3) -> Pose in
        var p = up
        p.arm = .near(
          V3(up.arm.hand!.x, y, z), elbow: V3(0.1, -0.3, 1), grip: grip, palm: palm,
          along: Arm.across)
        return p
      }
      return there(
        up,
        [
          (1.2, down), (1.1, up), (0.8, bent(8.4, 4.2, V3(0, 0.8, 0.6), V3(0, -0.6, 0.8))),
          (0.8, bent(9.1, 1.2, V3(0, 1, -0.3), V3(0, 0.3, 1))),
        ], like: press)
    default: return nil
    }
  }

  // MARK: Cables and bands, once more

  private static func cablesAgain(_ name: String) -> Move? {
    switch name {
    case "cablereverse":
      guard var m = Patterns.move("hipraise") else { return nil }
      m.from.leg = Leg(flex: 62, out: 1, knee: 84, ankle: 5)
      let (parts, end) = Room.tower(ahead: 13, y: -7)
      m.parts +=
        parts + [
          Part(
            form: .stick(0.05, to: .room, end), on: .joint("footL"), at: V3(0, 0.6, 0.3),
            look: .steel, pair: true)
        ]
      m.weight = 15
      return m
    case "cabletwist":
      guard var m = Patterns.move("twist") else { return nil }
      m.from.twist = 12
      m.to.twist = -34
      each(&m) {
        $0.arm.hand!.z = 4.7
        for i in $0.right.indices { $0.right[i].arm.hand!.z = 4.7 }
      }
      let (parts, end) = Room.tower(left: 9, y: -1.4)
      m.parts += shifted(parts + Room.held("one", to: end), V3(0, 0, 5))
      (m.weight, m.lower, m.lift, m.stay) = (12, 1.6, 1.6, 0.3)
      return m
    case "seatcrunch":
      let pose = { (lean: Float, bend: Float) -> Pose in
        var p = Room.sitting(lean)
        (p.bend, p.head) = (bend, bend * 0.3)
        p.arm = Arm.near(
          V3(1.35, 8.2, 1.2), elbow: V3(0.5, -1, 0.4), grip: V3(0, 1, -0.1), palm: V3(-1, 0, 0))
        return p
      }
      let (parts, end) = Room.tower(ahead: -7.5, y: 12)
      var m = Move(
        name: "", from: pose(0, 0), to: pose(16, 36), main: ["abs"], helps: ["obliques"],
        turn: 1.1, lower: 1.4, lift: 2)
      m.weight = 25
      m.parts = Room.chair() + parts + Room.held("handles", to: end)
      m.more = [Side(turn: 1.55)]
      return m
    case "kneeband":
      // The band pulls the knee forward, and the thigh straightens it.
      let pose = { (bent: Float) -> Pose in
        var p = Pose()
        p.hips = V3(0, -0.12 - 0.8 * bent, 0.1 - 0.3 * bent)
        p.foot = V3(1.4, -7.46, 0.5)
        p.knee = V3(0.1, 0, 1)
        p.arm = waist
        p.fist = 0
        p.other {
          ($0.foot, $0.toe, $0.ball) = step(1.4, -1.3, tip: 14)
          $0.arm = waist
        }
        return p
      }
      let (parts, end) = Room.post(ahead: 9, y: -3.6)
      var m = Move(
        name: "", from: pose(1), to: pose(0), main: ["quadriceps"], helps: [], turn: 0.9,
        lower: 1.2, lift: 1.6)
      m.parts =
        shifted(parts, V3(1.4, 0, 0)) + [
          Part(
            form: .stick(0.09, to: .room, end + V3(1.4, 0, 0)), on: .joint("shinL"),
            at: V3(0.72, 0.1, 0), look: .band),
          Part(
            form: .stick(0.09, to: .room, end + V3(1.4, 0, 0)), on: .joint("shinL"),
            at: V3(-0.72, 0.1, 0), look: .band),
        ]
      (m.stay, m.more) = (0.5, [Side(turn: 1.55)])
      return m
    case "bandtoes":
      guard var m = Patterns.move("free bandpoint") else { return nil }
      (m.from, m.to) = (m.to, m.from)
      each(&m) {
        $0.arm = flat(2.6, -1.9, back: true)
        $0.fist = -1
        $0.lean = -14
        for i in $0.right.indices { ($0.right[i].arm, $0.right[i].fist) = ($0.arm, -1) }
      }
      m.from.leg?.ankle = 32
      m.to.leg?.ankle = -12
      let (parts, end) = Room.post(ahead: 13, y: -6.6)
      m.parts =
        [Room.mat(-6, 10)] + parts + [
          Part(
            form: .stick(0.09, to: .room, end), on: .joint("toeL"), at: V3(0, 0.3, 0.1),
            look: .band)
        ]
      (m.main, m.helps, m.lower, m.lift, m.stay) = (["tibialis"], [], 1, 2.6, 0.4)
      return m
    case "highcurl":
      let b = lying(0)
      let arm = { (fore: V3, palm: V3) -> Arm in
        var arm = along(V3(0.1, 0.06, 1), fore, elbow: V3(0.3, -1, 0), palm: palm)
        (arm.along, arm.wide) = (Arm.across, 1.2)
        return arm
      }
      var m = b.move(
        arm(V3(-0.12, 0.12, 1), V3(0, 1, -0.1)), arm(V3(-0.12, 0.95, -0.12), V3(0, -0.1, -1)),
        ["biceps"], ["forearm"])
      let (parts, end) = Room.tower(ahead: -12, y: 11.5)
      m.parts += parts + Room.held("bar", to: end)
      (m.weight, m.lower, m.lift, m.turn) = (20, 1.4, 2, 1)
      m.more = [Side(turn: 1.5)]
      return m
    case "sidecable":
      guard var m = Patterns.move("sidebend") else { return nil }
      each(&m) {
        $0.arm = Arm.near(
          V3(2.7, 6.3, 1), elbow: V3(0.6, -1, 0), grip: V3(0.2, 1, 0), palm: V3(-0.8, 0, -0.6))
        $0.fist = 1
        $0.other {
          $0.arm = waist
          $0.fist = 0
        }
      }
      m.from.side = 0
      m.to.side = abs(m.to.side)
      let (parts, end) = Room.tower(left: 6.5, y: 12)
      m.parts += parts + Room.held("one", to: end)
      (m.weight, m.main, m.helps) = (15, ["obliques"], ["abs"])
      return m
    case "seatshrug":
      // Only the shoulder blades move, with the arms straight.
      guard var m = Patterns.move("row seated cable") else { return nil }
      m.keys = []
      m.to = m.from
      each(&m) { $0.lean = 4 }
      (m.from.reach, m.to.reach) = (0.8, -0.6)
      m.from.arm.hand!.z = 7.6
      m.to.arm.hand!.z = 5.5
      (m.main, m.helps, m.lower, m.lift, m.stay) = (["trapezius"], ["upper-back"], 1.3, 1.6, 0.6)
      return m
    default: return nil
    }
  }

  // MARK: The body on the hands, once more

  private static func handsAgain(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "turnpushup":
      // Up from the floor, and round on one hand with the other to the ceiling.
      guard var m = Patterns.move("pushup") else { return nil }
      let (up, down) = (both(m.from), both(m.to))
      let turned = { (deg: Float, hand: V3, grip: V3) -> Pose in
        var p = up
        // The shoulder that carries goes down as the trunk turns, so the body is lifted.
        let toes = V3(1.1, -6.36, -6.4)
        let old = point(up, V3(0, 5.8, 0)).y + deg / 40
        let q = Pose.plank(ankle: toes, lean: acos((old - toes.y) / 13.29) * 180 / .pi)
        (p.hips, p.lean, p.knee) = (q.hips, q.lean, q.knee)
        (p.twist, p.look) = (deg, deg * 0.3)
        p.hips.x = -deg / 50
        p.arm = .at(
          hand + V3(0, 0, up.arm.hand!.z), elbow: V3(0.6, 0.2, -1), grip: grip, palm: V3(0, 0, 1))
        p.fist = 0
        return p
      }
      m = there(
        up,
        [
          (1, down), (0.9, up), (0.7, turned(28, V3(5.2, -3.4, 0), V3(1, 0, 0.1))),
          (0.7, turned(56, V3(1.3, 5.7, -0.7), V3(0.2, 1, 0))),
        ], like: m)
      m.helps = ["triceps", "deltoids", "obliques"]
      return m
    case "floordip":
      let pose = { (y: Float) -> Pose in
        var p = Pose()
        p.lean = -45 - (-7.3 - y) * 11
        p.hips = V3(0, y, 0.9)
        p.foot = V3(1.4, -7.46, 5.2)
        p.knee = V3(0.1, 1, 0.3)
        p.head = 30
        p.fist = -1
        p.arm = .at(
          V3(2.3, Room.floor + 0.36, -2.9), elbow: V3(0.2, 0.3, -1), grip: V3(0.1, 0, 1),
          palm: V3(0, -1, 0))
        return p
      }
      var m = Move(
        name: "", from: pose(-7.3), to: pose(-7.9), main: ["triceps"],
        helps: ["deltoids", "chest"], turn: 1.1, lower: 1.4, lift: 1.4)
      m.parts = [Room.mat(-6, 8)]
      m.more = [Side(turn: 1.55), Side(turn: 2.4)]
      return m
    case "pike":
      guard var m = Patterns.move("pushup pike") else { return nil }
      m.to = m.from
      m.to.bend -= 1
      (m.main, m.helps, m.lower, m.lift) = (["deltoids"], ["abs", "triceps"], 2, 2.4)
      return m
    case "bodytriceps":
      let bar = V3(1.5, 2.6, 7.3)
      let pose = { (lean: Float, elbow: V3) -> Pose in
        var p = Pose.plank(ankle: V3(1.1, -6.36, -5.4), lean: lean)
        (p.toe, p.ball, p.head) = (62, -58, -2)
        p.arm = .at(bar, elbow: elbow, grip: V3(0, 0.1, 1), palm: V3(0, -1, 0), along: Arm.across)
        return p
      }
      var m = Move(
        name: "", from: pose(31.2, V3(0.2, -1, 0)), to: pose(49, V3(0.15, -1, 0.2)),
        main: ["triceps"], helps: ["deltoids", "abs"], turn: 1.1, lower: 1.5, lift: 1.5)
      m.parts = [
        Part(
          form: .stick(Grip.radius, to: .room, V3(-3.4, bar.y, bar.z)), at: V3(3.4, bar.y, bar.z),
          look: .steel),
        Room.beam(V3(3.4, bar.y, bar.z), V3(3.4, Room.low, bar.z), pair: true),
        Room.beam(V3(3.4, Room.low, bar.z - 1.4), V3(3.4, Room.low, bar.z + 1.4), pair: true),
      ]
      m.more = [Side(turn: 1.55)]
      return m
    case "tuckplanche":
      guard var m = Patterns.move("free planchehold") else { return nil }
      each(&m) {
        let shoulder = point($0, V3(0, 5.8, 0))
        $0.lean = 98
        $0.hips += shoulder - point($0, V3(0, 5.8, 0))
        $0.leg = Leg(flex: 128, out: 3, knee: 136, ankle: 40)
        $0.arm.hand!.z += 0.3
      }
      m.flies = true
      (m.main, m.helps) = (["deltoids", "abs"], ["chest", "triceps"])
      return m
    case "towel":
      // A hand on each end of a towel that hangs over the bar.
      let hang = w.has("hang")
      guard var m = Patterns.move("pullup neutral") else { return nil }
      each(&m) {
        $0.arm = .at(
          V3(0.95, 12.3, 0.1), elbow: V3(1, -0.7, 0.3), grip: V3(0, 0.6, 0.8), palm: V3(-1, 0, 0),
          along: V3(0, 1, 0))
        $0.hips.y -= 0.6
      }
      m.to.hips += V3(0, -1.1, -0.9)
      m.parts =
        Room.rig(13.6) + [
          Part(
            form: .stick(0.16, to: .room, V3(0.95, 13.6, 0.1)), on: .hand, at: V3(0, -0.9, 0),
            look: .pad, pair: true)
        ]
      if hang {
        m.from.hips.y -= 0.5
        m.to = m.from
        m.to.shrug = -0.1
        (m.keys, m.main, m.helps, m.lower, m.lift, m.stay) = (
          [], ["forearm"], ["upper-back"], 2, 2, 1
        )
      }
      return m
    case "barlegs":
      guard var m = Patterns.move("hangraise straight bars") else { return nil }
      m.parts += [
        Part(
          form: .roll(0.16, 0.9), on: .joint("footL"), at: V3(-1.05, -0.5, 0.5), look: .steel,
          rests: true),
        Part(
          form: .wheel(0.55, 0.4), on: .joint("footL"), at: V3(-1.05, -1, 0.5), look: .dark,
          rests: true),
      ]
      m.weight = 6
      return m
    case "chairside":
      guard var m = Patterns.move("hangraise side chair") else { return nil }
      m.to = m.from
      each(&m) {
        $0.side = 12
        $0.leg = Leg(flex: 88, out: 7.5, knee: 105, ankle: 15)
        $0.other { $0.leg = Leg(flex: 88, out: -7.5, knee: 105, ankle: 15) }
      }
      m.to = m.to.mirrored
      if let rest = Patterns.move("hangraise knees chair")?.from { m.keys = [(0.5, both(rest))] }
      return m
    default: return nil
    }
  }

  // MARK: Legs, once more

  private static func legsAgain(_ name: String, _ w: inout Words) -> Move? {
    switch name {
    case "shrimp":
      guard var m = Patterns.move("squat pistol") else { return nil }
      m.from.other { $0.leg = Leg(flex: -4, out: 1, knee: 92, ankle: 30) }
      m.to.other { $0.leg = Leg(flex: 12, out: 1, knee: 118, ankle: 30) }
      m.to.hips = V3(m.to.hips.x, -3.7, -1.9)
      m.to.lean = 38
      each(&m) {
        $0.arm = ahead
        for i in $0.right.indices { $0.right[i].arm = ahead }
      }
      m.keys = []
      (m.main, m.helps) = (["quadriceps", "gluteal"], ["hamstring", "calves"])
      return m
    case "donkeybell":
      guard var m = Patterns.move("legback fours bent") else { return nil }
      m.from.leg = Leg(flex: 82, out: 0, knee: 92, ankle: 60)
      m.parts += [
        Part(
          form: .roll(0.16, 1.2), on: .limb("shinL"), at: V3(0, -1.35, -1.2), look: .steel,
          rests: true),
        Part(
          form: .wheel(0.5, 0.5), on: .limb("shinL"), at: V3(0.75, -1.35, -1.2), look: .dark,
          rests: true),
        Part(
          form: .wheel(0.5, 0.5), on: .limb("shinL"), at: V3(-0.75, -1.35, -1.2), look: .dark,
          rests: true),
      ]
      m.weight = 5
      return m
    case "slidelunge":
      var low = Pose()
      low.hips = V3(0, -0.14, 0)
      low.foot.x = 1.4
      low.arm = atChest
      low.fist = 0
      low.other { _ in }
      var out = low
      out.hips = V3(-1.3, -3, -1.7)
      out.lean = 34
      out.head = -10
      out.foot = V3(5.6, -7.36, 0.1)
      out.knee = V3(0.2, 0, 1)
      var m = Move(
        name: "", from: low, to: out, main: ["quadriceps", "gluteal"],
        helps: ["adductors", "hamstring"], turn: 0.35, lower: 1.8, lift: 1.6)
      m.parts = [
        Part(
          form: .box(V3(1.7, 0.1, 3)), on: .joint("footL"), at: V3(0, -0.7, 0.6), look: .dark,
          rests: true)
      ]
      m.more = [Side(turn: 1.2)]
      return m
    case "onebutt":
      guard var m = Patterns.move("jump one") else { return nil }
      let heel = { (p: inout Pose) in
        (p.foot, p.toe, p.ball) = (V3(0.7, p.foot.y + 2.1, -2.6), 82, 0)
        p.knee = V3(0.05, -1, 0.3)
      }
      heel(&m.to)
      m.main = ["quadriceps", "calves"]
      return m
    case "onesidehop":
      // Over a line and back again on the same foot.
      let arm = swung(V3(0.45, -1, 0), V3(0.2, -0.5, 0.9))
      let at = { (x: Float, y: Float, lean: Float, tip: Float, up: Float) -> Pose in
        var p = feet(V3(x - 0.45, y, -lean * 0.035), lean, x: x, tip: tip, y: up, arm: arm)
        p.other {
          $0.foot = V3(1.5 - x, -5.4 + up * 0.5, -2.2)
          ($0.toe, $0.ball) = (55, 0)
        }
        return p
      }
      var m = chain(
        at(2.1, -1.2, 20, 0, 0),
        [
          (0.2, at(2, 0.1, 4, 34, 0)), (0.18, at(0.5, 1.3, 4, 26, 1.4)),
          (0.18, at(-1, 0.1, 4, 34, 0)), (0.2, at(-1.1, -1.2, 20, 0, 0)),
        ])
      (m.flies, m.stay, m.turn) = (true, 0.1, 0.5)
      m.lift = m.lower
      m.more = [Side(turn: 1.2)]
      (m.main, m.helps) = (["quadriceps", "calves"], ["gluteal", "adductors"])
      return m
    case "skip":
      // A hop on one foot with the other knee high, and then the other side.
      guard let run = Patterns.move("run high") else { return nil }
      let land = both(run.from)
      var air = land
      air.hips.y += 1
      (air.foot, air.toe, air.ball) = (V3(0.95, -6.35, -0.1), 38, 0)
      air.right[0].foot.y += 1.2
      var low = land
      low.hips.y -= 0.3
      (low.foot, low.toe, low.ball) = step(0.95, 0)
      low.right[0].foot = V3(0.95, -5.4, 0.6)
      low.right[0].toe = 20
      var m = chain(
        low, [(0.14, land), (0.18, air), (0.18, land), (0.12, low), (0.16, low.mirrored)])
      (m.loops, m.flies, m.stay, m.turn) = (true, true, 0, 1)
      m.more = run.more
      (m.main, m.helps) = (["quadriceps", "calves"], ["gluteal", "abs"])
      return m
    case "retro":
      // Walking the other way: every place is the same, in the opposite order.
      guard var m = Patterns.move("run walk tread") else { return nil }
      m.keys = m.keys.reversed().map { (1 - $0.0, $0.1.mirrored) }
      let rail = Arm.at(
        V3(2.9, 2.1, 1.4), elbow: V3(0.6, 0, -1), grip: V3(0, -0.2, 1), palm: V3(0, -1, 0),
        along: V3(0, 0, 1))
      each(&m) {
        $0.arm = rail
        $0.fist = 1
        for i in $0.right.indices { ($0.right[i].arm, $0.right[i].fist) = (rail, 1) }
      }
      m.parts = [
        Part(form: .box(V3(4.6, 0.5, 13)), at: V3(0, Room.floor + 0.3, -0.6), look: .frame),
        Room.beam(V3(2.9, Room.low, -6.4), V3(2.9, 2.2, -7.4), pair: true),
        Room.beam(V3(2.9, 2.2, -7.4), V3(2.9, 2, 2.4), 0.3, pair: true),
        Room.beam(V3(-2.9, Room.low, -6.4), V3(2.9, Room.low, -6.4)),
        Room.beam(V3(2.5, Room.low, 5.7), V3(2.5, Room.low, -6.4), pair: true),
        Part(form: .box(V3(5.6, 1.6, 0.4)), at: V3(0, 2.6, -7.5), tilt: 20, look: .frame),
      ]
      (m.main, m.helps) = (["quadriceps", "calves"], ["gluteal", "hamstring"])
      return m
    default: return nil
    }
  }

  // MARK: Loosening up, once more

  private static func looseAgain(_ name: String) -> Move? {
    switch name {
    case "stickover", "bandover":
      // Over the head and down behind with straight arms.
      let band = name == "bandover"
      let at = { (deg: Float, x: Float) -> Pose in
        let a = deg * .pi / 180
        let way = V3(x, -cos(a), sin(a))
        var p = standing().pose
        p.arm = along(way, way, elbow: V3(1, 0, 0), palm: V3(0, -sin(a), -cos(a)))
        p.arm.along = Arm.across
        return p
      }
      var m = there(
        at(24, 0.62),
        [(0.9, at(95, 0.7)), (0.9, at(165, 0.8)), (0.7, at(205, 0.95)), (0.8, at(248, 1))],
        like: standing().move(.loose, .loose, ["deltoids"], ["chest", "upper-back"]))
      if band {
        m.parts = [
          Part(
            form: .stick(0.1, to: .joint("handR"), .zero), on: .joint("handL"), at: .zero,
            look: .band)
        ]
      } else {
        m.kit = .stick
      }
      (m.weight, m.stay, m.turn, m.more) = (nil, 0.5, 0.6, [Side(turn: 1.5)])
      return m
    case "needle":
      let pose = { (t: Float) -> Pose in
        var p = allFours
        p.lean = 80 + 18 * t
        p.twist = -34 * t
        p.look = -20 * t
        p.arm = .at(
          V3(1.9 - 3.6 * t, Room.floor + 0.42, 5.1 - 1.2 * t), elbow: V3(0.6, 0.1, -0.6),
          grip: V3(-t, 0, 1 - 0.8 * t), palm: V3(0, -1, 0))
        p.other {
          $0.arm = allFours.arm
          $0.arm.hand!.x -= 0.7 * t
          $0.fist = -1
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["upper-back"], ["deltoids", "obliques"], turn: 0.6,
        sides: [Side(turn: 1.55)], parts: [Room.mat(-8, 9)])
    case "seatturn":
      // The foot stands outside the other thigh, and the trunk turns towards the knee.
      guard var m = Patterns.move("stretch seattwist") else { return nil }
      each(&m) {
        $0.foot = V3(-3.4, -7.4, 3.4)
        for i in $0.right.indices {
          $0.right[i].arm.hand! += V3(-0.1, 0.4, -0.35)
          $0.right[i].leg = Leg(flex: 70, out: 2, knee: 4, ankle: 5)
        }
      }
      return m
    case "runner":
      // From a long lunge, the hips go up until the front leg is almost straight.
      let pose = { (hips: V3, lean: Float) -> Pose in
        var p = Pose()
        (p.hips, p.lean, p.head) = (hips, lean, -16)
        (p.foot, p.knee) = (V3(1.1, -7.46, 3.5), V3(0.1, 0.2, 1))
        p.arm = .at(
          V3(2.7, Room.floor + 0.36, 3.9), elbow: V3(0.5, 0.2, -1), grip: V3(0.1, 0, 1),
          palm: V3(0, -1, 0))
        p.fist = -1
        let arm = p.arm
        p.other {
          ($0.foot, $0.toe, $0.ball) = step(1.1, -4.6, tip: 52)
          $0.knee = V3(0.05, -0.5, 1)
          $0.arm = arm
        }
        return p
      }
      return eased(
        pose(V3(0, -4.7, -0.3), 86), pose(V3(0, -1.95, -1), 117), ["hamstring"], ["calves"],
        turn: 1.2, sides: [Side(turn: 1.55)])
    case "groiner":
      // From the push-up to both feet outside the hands.
      guard var m = Patterns.move("pushup") else { return nil }
      let up = m.from
      let z = up.arm.hand!.z
      var low = up
      low.lean = 62
      (low.foot, low.toe, low.ball) = (V3(4.4, -7.46, z - 1.9), 0, 0)
      low.out = 18
      low.knee = V3(0.9, 0.3, 1)
      low.head = -20
      low.hips += V3(0, Room.floor + 5.1, z - 0.5) - point(low, V3(0, 5.8, 0))
      m.to = low
      var air = up
      air.lean = 82
      let shoulder = point(up, V3(0, 5.8, 0))
      air.hips += shoulder - point(air, V3(0, 5.8, 0))
      (air.foot, air.toe, air.ball) = (V3(2.6, -6, (up.foot.z + low.foot.z) / 2), 40, -10)
      air.knee = V3(0.5, -0.4, 1)
      m.keys = [(0.5, air)]
      m.flies = true
      (m.main, m.helps, m.lower, m.lift, m.stay) = (
        ["adductors"], ["gluteal", "abs"], 0.6, 0.6, 1.4
      )
      return m
    default: return nil
    }
  }
}
