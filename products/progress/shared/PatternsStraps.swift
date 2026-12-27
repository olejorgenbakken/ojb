import simd

/// Two straps from a bar overhead, with the hands in the handles or the feet in the loops.
extension Patterns {
  static let straps: [String: Make] = ["trx": trx]

  static func trx(_ w: inout Words) -> Move? {
    let name = w.first()
    return leaned(name, &w) ?? helped(name, &w) ?? footed(name)
  }

  // MARK: Hands in the handles, the body leaning

  /// Leaning back from the straps, or forward into them.
  private static func lean(_ degrees: Float) -> Pose {
    let back = degrees < 0
    var p = Pose.plank(ankle: V3(1.25, back ? -7.3 : -7.05, back ? 5 : -5), lean: degrees)
    (p.toe, p.ball) = back ? (-24, 0) : (22, -20)
    p.head = back ? 6 : -8
    return p
  }
  /// An arm that points somewhere in the chest's own directions.
  private static func arm(_ upper: V3, _ fore: V3, palm: V3, elbow: V3 = V3(0.3, -1, 0)) -> Arm {
    Arm(upper: upper, fore: fore, elbow: elbow, grip: fore, palm: palm, near: true)
  }
  private static func ahead(_ palm: V3) -> Arm {
    arm(V3(0, 0.08, 1), V3(-0.03, 0.14, 1), palm: palm)
  }

  private static func leaned(_ name: String, _ w: inout Words) -> Move? {
    let one = name != "hinge" && w.has("one")
    var (a, c) = (lean(-42), lean(-30))
    var (main, helps) = (["deltoids", "upper-back"], ["trapezius"])
    let front = V3(0, 0, 1)
    switch name {
    case "t":
      a.arm = ahead(V3(-1, 0, 0))
      c.arm = arm(V3(1, 0, 0.08), V3(1, 0, 0.12), palm: front)
    case "y":
      a.arm = ahead(V3(0, -1, 0))
      c.arm = arm(V3(0.6, 0.85, 0.1), V3(0.55, 0.9, 0.15), palm: front)
    case "i":
      a.arm = ahead(V3(0, -1, 0))
      c.arm = arm(V3(0.12, 1, 0.12), V3(0.02, 1, 0.2), palm: front)
    case "w":
      a.arm = ahead(V3(0, -1, 0))
      c.arm = arm(V3(0.95, -0.35, -0.1), V3(0.3, 0.9, 0.35), palm: front)
    case "split":
      a.arm = ahead(V3(0, -1, 0))
      c.arm = arm(V3(0.45, 0.9, 0.1), V3(0.4, 0.95, 0.15), palm: front)
      var down = c
      down.arm = arm(V3(0.45, -0.95, 0.12), V3(0.35, -1, 0.2), palm: V3(0, 0, -1))
      a.other { _ in }
      c.other { $0.arm = down.arm }
    case "scarecrow":
      a.arm = ahead(V3(0, -1, 0))
      c.arm = arm(V3(1, 0.02, 0), V3(0.1, 1, 0.2), palm: front)
    case "face":
      a.arm = ahead(V3(0, -1, 0))
      c.arm = arm(V3(1, 0.15, 0), V3(-0.45, 0.5, 0.8), palm: V3(-0.6, -0.7, 0))
    case "row":
      (main, helps) = (["upper-back"], ["biceps", "trapezius"])
      a.arm = ahead(V3(-1, 0, 0))
      c.arm = arm(V3(0.25, -0.75, -0.7), V3(-0.05, 0.25, 1), palm: V3(-1, 0, 0))
    case "curl", "reverse", "hammer":
      (main, helps) = (["biceps"], ["forearm"])
      let palm = ["curl": V3(0, 1, 0), "reverse": V3(0, -1, 0)][name] ?? V3(-1, 0, 0)
      let end = ["curl": V3(0, -0.4, -1), "reverse": V3(0, 0.4, 1)][name] ?? V3(-1, 0, 0)
      a.arm = ahead(palm)
      c.arm = arm(V3(0, 0.1, 1), V3(-0.05, 1, -0.35), palm: end, elbow: V3(0.2, -1, 0.2))
    case "fly":
      (a, c) = (lean(56), lean(46))
      (main, helps) = (["chest"], ["deltoids"])
      a.arm = arm(V3(1, -0.05, 0.3), V3(0.85, -0.05, 0.6), palm: V3(-0.4, 0, 1))
      c.arm = ahead(V3(-1, 0, 0))
    case "press":
      (a, c) = (lean(56), lean(46))
      (main, helps) = (["chest"], ["triceps", "deltoids"])
      a.arm = arm(V3(0.8, -0.55, -0.35), V3(-0.1, 0.05, 1), palm: V3(0, -1, 0))
      c.arm = ahead(V3(0, -1, 0))
      if w.has("leg") {
        for i in [0, 1] {
          var p = i == 0 ? a : c
          p.other { $0.leg = Leg(flex: -14, out: 0, knee: 4, ankle: 20) }
          if i == 0 { a = p } else { c = p }
        }
      }
    case "clock":
      (a, c) = (lean(56), lean(46))
      (main, helps) = (["chest"], ["triceps", "deltoids"])
      a.arm = arm(V3(0.8, -0.55, -0.35), V3(-0.1, 0.05, 1), palm: V3(0, -1, 0))
      c.arm = ahead(V3(0, -1, 0))
      a.other { $0.arm = arm(V3(1, 0, 0.3), V3(0.9, 0, 0.45), palm: V3(0, -1, 0)) }
      c.other { _ in }
    case "fallout":
      (a, c) = (lean(36), lean(58))
      (main, helps) = (["abs"], ["deltoids", "upper-back"])
      a.arm = arm(V3(0, -0.5, 1), V3(0, -0.4, 1), palm: V3(0, -1, 0))
      c.arm = arm(V3(0.08, 0.7, 1), V3(0.02, 0.8, 1), palm: V3(0, -1, 0))
    case "rollout", "triceps":
      let knee = V3(1.3, -7.5, -3)
      let out = name == "rollout"
      (a, c) = (Pose.kneeling(knee: knee, lean: 22), Pose.kneeling(knee: knee, lean: 52))
      if out {
        (main, helps) = (["abs"], ["deltoids", "upper-back"])
        a.arm = arm(V3(0, -0.4, 1), V3(0, -0.3, 1), palm: V3(0, -1, 0))
        c.arm = arm(V3(0.08, 0.8, 1), V3(0.02, 0.9, 1), palm: V3(0, -1, 0))
      } else {
        (main, helps) = (["triceps"], ["abs"])
        (a, c) = (c, a)
        a.arm = arm(
          V3(0, 0.35, 1), V3(-0.05, 1, -0.1), palm: V3(0, 0.1, 1), elbow: V3(0.2, -1, 0.2))
        c.arm = arm(V3(0, 0.1, 1), V3(-0.03, 0.15, 1), palm: V3(0, -1, 0))
      }
    default: return nil
    }
    if one {
      for i in [0, 1] {
        var p = i == 0 ? a : c
        p.other {
          $0.arm = Arm(
            upper: V3(0.3, -1, 0.1), fore: V3(-0.75, -0.35, 0.75), elbow: V3(1, 0, -0.5),
            grip: V3(-1, 0, 0.2), palm: V3(-0.1, 0, -1), near: true)
          $0.fist = 0.2
        }
        if i == 0 { a = p } else { c = p }
      }
    }
    let kneels = name == "rollout" || name == "triceps"
    var m = Move(name: "", from: a, to: c, main: main, helps: helps, turn: 0.9)
    m.more = [Side(turn: 1.55), Side(turn: 2.5)]
    (m.lower, m.lift) = (1.6, 1.5)
    let far =
      point(a, V3(0, 5.8, 5.4)).z
      + (a.lean < 0 ? 1.4 : name == "fly" || name == "clock" ? -3 : -0.6)
    m.parts = cords(far, one: one) + (kneels ? [Room.mat(-9, 3)] : [])
    return m
  }
  /// The straps down to the hands, or to the left one.
  private static func cords(_ z: Float, one: Bool = false) -> [Part] {
    one ? Room.held("one", to: V3(0.35, 13, z), band: true) + Room.rig(13, z: z) : Room.straps(z)
  }

  // MARK: The hands only help

  private static func helped(_ name: String, _ w: inout Words) -> Move? {
    let hold = { (hand: V3) in
      Arm.at(hand, elbow: V3(0.5, -1, -0.3), grip: V3(0, 0.15, 1), palm: V3(-1, 0, 0))
    }
    var up = Pose()
    up.hips = V3(0, -0.14, -0.4)
    up.lean = -4
    up.foot = V3(1.6, -7.46, 0)
    up.knee = V3(0.3, 0, 1)
    up.arm = hold(V3(1.5, 3.4, 3.5))
    var low = up
    low.hips = V3(0, -4.7, -3)
    low.lean = 22
    low.head = -12
    low.out = 8
    low.arm = hold(V3(1.4, 1.6, 4.4))
    var m: Move
    var (main, helps) = (["quadriceps", "gluteal"], ["hamstring", "adductors"])
    var keys: [(Float, Pose)] = []
    var flies = false
    switch name {
    case "squat": break
    case "jump":
      var air = up
      air.hips.y = 1.9
      air.foot.y = -5.5
      (air.toe, air.arm) = (35, hold(V3(1.5, 4.4, 3.6)))
      var stand = up
      stand.hips.y = 0.7
      stand.foot = V3(1.6, -6.7, -0.3)
      stand.toe = 30
      keys = [(0.62, stand)]
      (up, low) = (low, air)
      keys = [(0.5, stand)]
      flies = true
      helps = ["calves", "hamstring"]
    case "pistol":
      up.foot.x = 0.9
      low.foot.x = 0.9
      low.hips.x = 0.3
      up.other { $0.leg = Leg(flex: 24, out: 0, knee: 6, ankle: 0) }
      low.other { $0.leg = Leg(flex: 98, out: 0, knee: 12, ankle: 0) }
    case "lunge":
      low.hips = V3(0, -4.3, -1.8)
      low.lean = 8
      low.head = -4
      low.out = 0
      low.other {
        ($0.foot, $0.toe, $0.ball) = step(1.3, -6.3, tip: 58)
        $0.knee = V3(0.1, -0.7, 1)
      }
      up.other { _ in }
    case "cross":
      low.hips = V3(0.5, -3.7, -1.6)
      low.lean = 12
      low.out = 4
      low.other {
        ($0.foot, $0.toe, $0.ball) = step(-0.7, -6.2, tip: 58)
        $0.knee = V3(-0.3, -0.6, 1)
        $0.out = -8
      }
      up.other { _ in }
    case "side":
      low.hips = V3(2, -4.2, -2.6)
      low.lean = 24
      low.foot = V3(2.4, -7.46, 0)
      low.out = 14
      up.foot = V3(2.4, -7.46, 0)
      up.hips.x = 0
      up.other { $0.foot = V3(4.2, -7.46, 0) }
      up.hips.y = -0.9
      low.other {
        $0.foot = V3(4.2, -7.46, 0)
        $0.out = 0
      }
      (low.arm, up.arm) = (hold(V3(2.6, 1.6, 4.4)), hold(V3(1.4, 2.6, 4)))
      low.other { $0.arm = hold(V3(0.2, 1.6, 4.4)) }
    case "hinge":
      (main, helps) = (["hamstring", "gluteal"], ["lower-back"])
      low.hips = V3(0, -0.9, -2.6)
      low.lean = 72
      low.out = 0
      low.head = -20
      low.arm = hold(V3(1.4, 2.6, 5.6))
      up.arm = hold(V3(1.4, 2.6, 4.2))
      if w.has("one") {
        up.foot.x = 0.8
        low.foot.x = 0.8
        up.other { $0.leg = Leg(flex: 48, out: 0, knee: 84, ankle: 10) }
        low.other { $0.leg = Leg(flex: -6, out: 0, knee: 18, ankle: 10) }
      }
    case "squatrow":
      (main, helps) = (["quadriceps", "upper-back"], ["gluteal", "biceps"])
      low.arm = hold(V3(1.3, 2.2, 4.8))
      up.lean = -14
      up.hips.z = 0.6
      up.arm = hold(V3(1.8, 3.2, 1.6))
    default: return nil
    }
    m = Move(name: "", from: up, to: low, main: main, helps: helps, turn: 0.95)
    m.keys = keys
    m.flies = flies
    if flies { (m.lower, m.lift, m.stay) = (0.55, 0.6, 0.05) } else { (m.lower, m.lift) = (2, 1.4) }
    m.more = [Side(turn: 1.55), Side(turn: 2.6)]
    m.parts = Room.straps(6.4)
    return m
  }

  // MARK: Feet in the loops

  /// On the hands with the feet in the air: the shoulders this high over the floor.
  private static func hung(_ rise: Float, foot: Float = -4.4) -> Pose {
    let shoulder = Room.floor + rise
    let ankle = V3(0.9, foot, -7.6)
    var p = Pose.plank(ankle: ankle, lean: acos((shoulder - foot) / 13.29) * 180 / .pi)
    p.toe = 84
    p.head = -14
    p.fist = -1
    p.arm = .at(
      V3(2.6, Room.floor + 0.36, 5.4), elbow: V3(0.8, 0.3, -1), grip: V3(0, 0, 1),
      palm: V3(0, -1, 0))
    return p
  }
  private static func footed(_ name: String) -> Move? {
    let plank = hung(5.3)
    var tuck = plank
    tuck.hips = V3(0, -3.75, 0.5)
    tuck.lean = 88
    tuck.foot = V3(0.9, -4.5, -3.1)
    tuck.knee = V3(0.05, -1, 1)
    var m: Move
    switch name {
    case "pushup":
      m = Move(
        name: "", from: plank, to: hung(2), main: ["chest"], helps: ["triceps", "abs"], turn: 1.1)
      (m.lower, m.lift) = (1.6, 1.2)
    case "atomic":
      m = Move(
        name: "", from: hung(2), to: tuck, main: ["chest", "abs"], helps: ["triceps"], turn: 1.1)
      m.keys = [(0.5, plank)]
      (m.lower, m.lift) = (2, 2)
    case "plank":
      var sunk = plank
      sunk.bend = 3
      m = Move(
        name: "", from: plank, to: sunk, main: ["abs"], helps: ["deltoids", "gluteal"], turn: 1.1)
      (m.lower, m.lift) = (2.4, 2.4)
    case "tuck":
      m = Move(name: "", from: plank, to: tuck, main: ["abs"], helps: ["deltoids"], turn: 1.1)
      (m.lower, m.lift) = (1.3, 1.6)
    case "climber":
      var left = tuck
      left.hips = V3(0, -3.95, 0.3)
      left.lean = 86
      left.other {
        $0.foot = plank.foot
        $0.knee = plank.knee
      }
      m = Move(
        name: "", from: left, to: left.mirrored, main: ["abs"], helps: ["quadriceps", "deltoids"],
        turn: 1.1, lower: 0.6, lift: 0.6)
      m.stay = 0
    case "pike":
      var high = plank
      high.lean = 126
      high.hips = V3(0, -1.55, 1.5)
      high.foot = V3(0.9, -4.6, -5.4)
      high.knee = V3(0.05, -0.6, 1)
      high.toe = 60
      high.head = 10
      m = Move(name: "", from: plank, to: high, main: ["abs"], helps: ["deltoids"], turn: 1.1)
      (m.lower, m.lift) = (1.5, 1.9)
    case "legcurl", "hips":
      var (low, top) = (Pose(), Pose())
      let bent = name == "hips"
      low.lean = bent ? -90 : -108
      low.hips = V3(0, bent ? -7.05 : -6, -0.2)
      low.foot = bent ? V3(0.9, -3.4, 4.4) : V3(0.9, -4.4, 7.8)
      low.knee = V3(0.05, 1, 0.3)
      low.toe = bent ? -40 : -85
      low.head = bent ? 0 : 14
      low.arm = Arm(
        upper: V3(0.6, -0.12, 1), fore: V3(0.12, -0.1, 1), elbow: V3(1, 0, 0), grip: V3(0, 0, 1),
        palm: V3(0, -1, 0))
      low.fist = 0
      low.rests = (Room.floor, on: [""])
      top = low
      top.lean = -122
      top.hips = V3(0, -5.3, 0.1)
      top.head = 26
      top.foot = V3(0.9, -3.9, 3.6)
      top.toe = -40
      m = Move(
        name: "", from: low, to: top, main: bent ? ["gluteal"] : ["hamstring"],
        helps: bent ? ["hamstring"] : ["gluteal", "calves"], turn: 1.2)
      (m.lower, m.lift) = (1.3, 2)
      m.parts = [Room.mat(-9, 3)] + loops(5.4)
      m.more = [Side(turn: 1.55), Side(turn: 0.5)]
      return m
    default: return nil
    }
    m.more = [Side(turn: 1.55), Side(turn: 0.4)]
    m.parts = [Room.mat(-4, 9)] + loops(-6.2)
    return m
  }
  private static func loops(_ z: Float) -> [Part] {
    [
      Part(
        form: .stick(0.07, to: .room, V3(0.35, 13, z)), on: .joint("foot"), at: V3(0, 0.62, 0),
        look: .band, pair: true)
    ] + Room.rig(13, z: z)
  }
}
