import simd

/// The last ones: small changes to a movement that is already right.
extension Patterns {
  static func freeMore(_ name: String, _ w: inout Words) -> Move? {
    morePush(name, &w) ?? morePull(name, &w) ?? moreLegs(name, &w) ?? moreLoose(name, &w)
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
}
