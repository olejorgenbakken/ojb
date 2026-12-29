import simd

/// Jumps and throws. In the air the body goes up in the time it takes to fall the same height.
extension Patterns {
  static let jumps: [String: Make] = [
    "jump": jump, "bound": bound, "slam": slam, "wallball": wallball, "toss": toss,
  ]

  /// The elbow points away from where the arm goes, down when it is straight ahead.
  static func swung(_ upper: V3, _ fore: V3) -> Arm {
    let u = simd_normalize(upper)
    return Arm(
      upper: upper, fore: fore, elbow: V3(0.3, -u.z - 0.1, u.y), grip: fore, palm: V3(-1, 0, 0))
  }
  private static let behind = swung(V3(0.3, -0.75, -0.7), V3(0.1, -0.95, -0.25))
  private static let reaching = swung(V3(0.35, 0.85, 0.5), V3(0.05, 1, 0.25))
  private static let rising = swung(V3(0.3, -0.05, 1), V3(0.05, 0.35, 1))
  private static let landing = swung(V3(0.25, -0.6, 0.75), V3(0, -0.2, 1))

  /// Standing on both feet, up on the balls of them, or that high above the floor.
  static func feet(
    _ hips: V3, _ lean: Float, x: Float = 1.2, z: Float = 0, tip: Float = 0,
    y: Float = 0, arm: Arm = .loose
  ) -> Pose {
    var p = Pose()
    (p.hips, p.lean, p.arm, p.fist) = (hips, lean, arm, 0.35)
    (p.foot, p.toe, p.ball) = step(x, z, tip: tip, y: y)
    if y > 0 { p.ball = 0 }
    p.knee = V3(0.2, 0, 1)
    p.head = -lean * 0.35
    return p
  }
  private static func fall(_ height: Float) -> Double {
    (2 * Double(height) / 98.1).squareRoot()
  }

  static func jump(_ w: inout Words) -> Move? {
    let how = w.one(
      of: ["tuck", "star", "box", "broad", "butt", "frog", "pogo", "side", "snap", "split"],
      or: "")
    if how == "split" { return splitJump() }
    if how == "side" { return sideHop() }
    let one = w.has("one")
    let wide: Float = how == "frog" ? 2.2 : 1.2
    let deep: Float = how == "frog" ? 1.7 : 1
    let stand = feet(V3(0, -0.12, 0), 0, x: wide)
    var low = feet(V3(0, -2.6 * deep, -1.45), 40, x: wide, arm: behind)
    var off = feet(V3(0, 0.45, 0.45), 4, x: wide, tip: 36, arm: rising)
    if how == "frog" { low.arm = swung(V3(0.65, -0.7, -0.6), V3(0.35, -0.95, -0.2)) }
    var m: Move
    if how == "snap" {
      off.hips.y = 0.3
      m = chain(off, [(0.28, feet(V3(0, -2.4, -1.4), 38, arm: behind))])
      wayBack(&m, [(0.8, stand)], last: 0.6)
      (m.stay, m.main, m.helps) = (0.6, ["quadriceps", "gluteal"], ["hamstring", "calves"])
      return shown(&m)
    }
    if how == "pogo" {
      let arm = swung(V3(0.3, -1, 0), V3(0.1, -0.5, 0.9))
      var down = feet(V3(0, -0.25, 0.1), 3, tip: 12, arm: arm)
      let up = feet(V3(0, 0.3, 0.2), 2, tip: 34, arm: arm)
      let air = feet(V3(0, 1.4, 0.2), 2, tip: 30, y: 1.1, arm: arm)
      down.knee = V3(0.1, 0, 1)
      m = chain(down, [(0.1, up), (0.16, air)])
      wayBack(&m, [(0.16, up)], last: 0.1)
      (m.stay, m.main, m.helps) = (0, ["calves"], ["quadriceps"])
      return shown(&m)
    }
    if how == "box" { return boxJump(stand, low, off) }
    if how == "broad" { return broadJump(stand, low) }
    if one {
      let lift = { (p: inout Pose) in
        p.other {
          $0.foot = V3(1.1, $0.foot.y + 1.9, $0.foot.z - 2.4)
          $0.toe = 55
          $0.ball = 0
        }
      }
      low = feet(V3(0.7, -1.5, -0.9), 26, x: 0.7, arm: behind)
      off = feet(V3(0.7, 0.35, 0.4), 4, x: 0.7, tip: 34, arm: rising)
      var up = feet(V3(0.7, 1.9, 0.4), 3, x: 0.7, tip: 34, y: 1.5, arm: reaching)
      lift(&low)
      lift(&off)
      lift(&up)
      m = chain(low, [(0.28, off), (fall(1.5), up)])
      wayBack(&m, [(fall(1.5), off)], last: 0.3)
      (m.stay, m.main, m.helps) = (0, ["quadriceps", "gluteal", "calves"], ["hamstring"])
      return shown(&m)
    }
    let high: Float = 3.2
    var air = feet(V3(0, high + 0.4, 0.4), 2, tip: 38, y: high, arm: reaching)
    switch how {
    case "tuck":
      air.lean = 18
      air.bend = 12
      (air.foot, air.toe) = (V3(1.3, high - 3.4, 1.5), 30)
      air.knee = V3(0.2, 0, 1)
      air.arm = swung(V3(0.45, -0.75, 0.6), V3(0.15, -0.5, 0.85))
    case "star":
      air.foot = V3(4, high - 6.2, 0.2)
      air.out = 22
      air.arm = swung(V3(1, 0.75, 0), V3(0.9, 0.9, 0))
    case "butt":
      (air.foot, air.toe) = (V3(1.2, high - 4, -3.3), 80)
      air.knee = V3(0.1, -1, 0.3)
      air.arm = swung(V3(0.3, -1, 0), V3(0.1, -0.5, 0.9))
    default: break
    }
    m = chain(stand, [(0.55, low), (0.28, off), (fall(high), air)])
    wayBack(&m, [(fall(high), off), (0.28, low)], last: 0.8)
    m.stay = 0
    (m.main, m.helps) = (
      how == "star" ? ["quadriceps", "gluteal", "deltoids"] : ["quadriceps", "gluteal"],
      ["calves", "hamstring"] + (how == "tuck" ? ["abs"] : [])
    )
    return shown(&m)
  }
  private static func shown(_ m: inout Move) -> Move {
    m.flies = true
    m.turn = 0.9
    m.more = [Side(turn: 1.55), Side(turn: 0.15)]
    return m
  }

  /// Up on a box with both feet, and down again one foot at a time.
  private static func boxJump(_ stand: Pose, _ low: Pose, _ off: Pose) -> Move {
    let (rise, z): (Float, Float) = (4.4, 4.2)
    var air = feet(V3(0, rise + 0.9, 2.6), 26, z: 2.2, tip: 6, y: rise + 1.1, arm: landing)
    air.foot.y += 0.2
    var over = feet(V3(0, 3.7, 0.2), 22, z: -1.3, y: rise + 2.2, arm: rising)
    over.toe = 10
    let land = feet(V3(0, rise - 2.7, z - 1.5), 38, z: z, y: rise, arm: landing)
    var top = feet(V3(0, rise - 0.12, z), 0, z: z, y: rise)
    top.fist = 0.35
    var reach = feet(V3(0, rise - 1.1, z - 1.5), 22, z: z, y: rise)
    reach.other {
      $0.foot = V3(1.2, rise - 6.7, 0.1)
      $0.toe = 24
    }
    var down = feet(V3(0, -0.9, 1.1), 20, z: z, y: rise)
    down.arm = swung(V3(0.5, -1, 0.1), V3(0.4, -0.9, 0.4))
    down.other { ($0.foot, $0.toe, $0.ball) = step(1.2, 0, tip: 16) }
    var lift = feet(V3(0, -0.4, 0.4), 12, z: 0)
    (lift.foot, lift.toe) = (V3(1.2, rise - 6.3, 0.9), 12)
    lift.other { ($0.foot, $0.toe, $0.ball) = step(1.2, 0) }
    var last = feet(V3(0, -0.2, 0.1), 5, z: 0)
    last.foot = V3(1.2, -5, -0.4)
    last.toe = 24
    last.arm = swung(V3(0.5, -1, 0.05), V3(0.35, -1, 0.25))
    lift.arm = last.arm
    last.other { ($0.foot, $0.toe, $0.ball) = step(1.2, 0) }
    var m = chain(
      both(stand),
      [
        (0.5, both(low)), (0.26, both(off)), (0.2, both(over)), (0.16, both(air)),
        (0.2, both(land)), (0.6, both(top)),
      ])
    wayBack(&m, [(0.5, reach), (0.6, down), (0.4, lift), (0.3, last)], last: 0.25)
    m.parts = [Room.box(V3(6, rise, 5.2), V3(0, 0, z + 0.7))]
    (m.stay, m.main, m.helps) = (0.3, ["quadriceps", "gluteal"], ["calves", "hamstring"])
    return shown(&m)
  }
  /// Both feet get places of their own, the same as they had.
  static func both(_ pose: Pose) -> Pose {
    var p = pose
    if p.right.isEmpty { p.other { _ in } }
    return p
  }
  /// As far forward as it goes, and back to the start in two steps.
  private static func broadJump(_ stand: Pose, _ low: Pose) -> Move {
    let far: Float = 8
    let off = feet(V3(0, 0, 2.4), 32, tip: 48, arm: rising)
    var air = feet(V3(0, 1, 5), 24, arm: landing)
    (air.foot, air.toe) = (V3(1.2, -4.4, 5.8), -8)
    let land = feet(V3(0, -3, far - 1.7), 42, z: far, arm: landing)
    let end = feet(V3(0, -0.12, far), 0, z: far)
    var one = feet(V3(0, -0.7, 5.9), 4, z: 4)
    one.other { ($0.foot, $0.toe, $0.ball) = step(1.2, far, tip: 6) }
    var two = feet(V3(0, -0.7, 1.9), 4, z: 4, tip: 6)
    two.other { ($0.foot, $0.toe, $0.ball) = step(1.2, 0) }
    var pass = feet(V3(0, -0.12, 4), 3, z: 4)
    pass.other { $0.foot = V3(1.2, -6.7, 3.4) }
    var m = chain(
      both(stand),
      [(0.55, both(low)), (0.32, off), (0.26, air), (0.24, land), (0.7, end)].map {
        ($0.0, both($0.1))
      })
    wayBack(&m, [(0.6, one), (0.35, pass), (0.35, two)], last: 0.6)
    (m.stay, m.main, m.helps) = (0.3, ["quadriceps", "gluteal"], ["hamstring", "calves"])
    return shown(&m)
  }

  /// From one split to the other, where the feet change places in the air.
  private static func splitJump() -> Move {
    var low = feet(V3(0, -3.4, 0), 6, arm: swung(V3(0.3, -0.8, -0.6), V3(0, -0.6, 0.8)))
    low.foot = V3(1.2, -7.46, 3.5)
    low.other {
      ($0.foot, $0.toe, $0.ball) = step(1.2, -4.2, tip: 58)
      $0.arm = swung(V3(0.25, -0.9, 0.45), V3(-0.2, 0.4, 0.9))
    }
    var off = low
    off.hips.y = -1
    off.lean = 3
    (off.foot, off.toe, off.ball) = step(1.2, 2.9, tip: 24)
    off.other { ($0.foot, $0.toe, $0.ball) = step(1.2, -3.4, tip: 60) }
    var air = feet(V3(0, 0.9, 0), 2, tip: 34, y: 1.2)
    air.arm = swung(V3(0.35, -0.9, 0.2), V3(0, -0.3, 0.9))
    air = both(air)
    var land = off
    land.foot = off.foot
    var m = chain(low, [(0.25, off), (0.2, air), (0.2, land.mirrored), (0.35, low.mirrored)])
    m.loops = true
    (m.main, m.helps) = (["quadriceps", "gluteal"], ["calves", "hamstring", "adductors"])
    return shown(&m)
  }
  /// Over a line and back with the feet together.
  private static func sideHop() -> Move {
    let arm = swung(V3(0.45, -1, 0), V3(0.2, -0.5, 0.9))
    func at(_ x: Float, _ p: Pose) -> Pose {
      var p = both(p)
      p.hips.x += x
      p.foot.x += x
      p.other { $0.foot.x -= x }
      return p
    }
    let low = at(1.9, feet(V3(-0.35, -1.3, -0.7), 20, x: 0.8, arm: arm))
    let off = at(1.8, feet(V3(-0.7, 0.1, 0.3), 4, x: 0.8, tip: 34, arm: arm))
    let air = at(0, feet(V3(0, 1.4, 0.2), 4, x: 0.8, tip: 24, y: 1.6, arm: arm))
    var m = chain(low, [(0.2, off), (0.18, air), (0.18, off.mirrored), (0.2, low.mirrored)])
    m.loops = true
    (m.main, m.helps) = (["calves", "quadriceps"], ["gluteal", "adductors"])
    return shown(&m)
  }

  /// From one leg to the other, sideways like a skater.
  static func bound(_ w: inout Words) -> Move? {
    let low = {
      var p = feet(V3(2.9, -2.5, -1.2), 34, x: 3.4)
      p.arm = swung(V3(0.35, -0.8, -0.6), V3(0, -0.9, 0.3))
      p.other {
        $0.foot = V3(-1.6, -6.2, -2.6)
        ($0.toe, $0.ball) = (45, 0)
        $0.arm = swung(V3(-0.1, -0.8, 0.6), V3(-0.4, -0.6, 0.6))
      }
      return p
    }()
    let off = {
      var p = feet(V3(1.4, -0.2, 0.2), 14, x: 3.4, tip: 38)
      p.arm = swung(V3(0.5, -0.85, 0), V3(0.1, -0.6, 0.8))
      p.other {
        $0.foot = V3(1.5, -6, -0.8)
        ($0.toe, $0.ball) = (30, 0)
      }
      return p
    }()
    let air = {
      var p = feet(V3(0, 0.7, 0.2), 12, x: 2.4, tip: 26, y: 0.9)
      p.arm = swung(V3(0.6, -0.85, 0.1), V3(0.2, -0.6, 0.8))
      p.other { _ in }
      return p
    }()
    var m = chain(low, [(0.32, off), (0.2, air), (0.2, off.mirrored), (0.4, low.mirrored)])
    m.loops = true
    (m.main, m.helps) = (["gluteal", "quadriceps"], ["calves", "adductors", "hamstring"])
    _ = shown(&m)
    m.turn = 0.2
    m.more = [Side(turn: 1.2)]
    return m
  }

  // MARK: Throws, where the ball stays in the hands until it would leave them

  /// The ball between both hands at this place in the room.
  private static func ball(_ at: V3, _ grip: V3, elbow: V3 = V3(1, -0.6, 0)) -> Arm {
    .at(V3(1.75, at.y, at.z), elbow: elbow, grip: grip, palm: V3(-1, 0, 0))
  }
  private static func thrown(_ m: inout Move, _ kg: Double = 6) -> Move {
    (m.kit, m.weight) = (.ball, kg)
    m.turn = 0.9
    m.more = [Side(turn: 1.55), Side(turn: 0.15)]
    return m
  }
  private static func holding(_ p: Pose, _ arm: Arm) -> Pose {
    var p = p
    (p.arm, p.fist) = (arm, 0.3)
    return p
  }
  /// From high over the head hard into the floor, and up again from a squat.
  static func slam(_ w: inout Words) -> Move? {
    let high = holding(
      feet(V3(0, 0.3, 0.45), -3, x: 1.7, tip: 26),
      ball(V3(0, 12, 0.5), V3(0, 1, 0), elbow: V3(1, 0, 0.3)))
    let front = holding(
      feet(V3(0, -0.7, -0.5), 22, x: 1.7), ball(V3(0, 7.2, 5.6), V3(0, 0.2, 1)))
    let low = holding(
      feet(V3(0, -3.5, -2), 66, x: 1.7), ball(V3(0, -5.3, 3.3), V3(0, -1, 0.3)))
    let lift = holding(
      feet(V3(0, -1.4, -1.2), 34, x: 1.7), ball(V3(0, -0.6, 3.6), V3(0, -0.5, 1)))
    let chest = holding(
      feet(V3(0, -0.2, 0), 2, x: 1.7), ball(V3(0, 5.2, 2.9), V3(0, 1, 0.3)))
    let past = holding(
      feet(V3(0, 0, 0.2), -1, x: 1.7, tip: 10), ball(V3(0, 9.4, 4.2), V3(0, 1, 0.4)))
    var m = chain(high, [(0.18, front), (0.24, low)])
    wayBack(&m, [(0.6, lift), (0.4, chest), (0.3, past)], last: 0.3)
    (m.stay, m.main, m.helps) = (0.3, ["abs", "upper-back"], ["triceps", "gluteal", "deltoids"])
    return thrown(&m, 8)
  }
  /// A front squat that goes on into a throw high up a wall.
  static func wallball(_ w: inout Words) -> Move? {
    let held = { (p: Pose) in
      holding(p, ball(point(p, V3(0, 5.2, 2.9)), V3(0, 1, 0.2), elbow: V3(0.6, -1, 0.2)))
    }
    let up = held(feet(V3(0, -0.14, 0), 1, x: 2))
    var low = held(feet(V3(0, -4.4, -1.4), 25, x: 2))
    low.knee = V3(0.45, 0, 1)
    let off = holding(
      feet(V3(0, 0.4, 0.4), 0, x: 2, tip: 26),
      ball(V3(0, 11.6, 2.2), V3(0, 1, 0.1), elbow: V3(1, 0, 0.3)))
    let past = holding(
      feet(V3(0, 0.1, 0.2), 0, x: 2, tip: 12), ball(V3(0, 8.6, 4.4), V3(0, 1, 0.2)))
    var m = chain(up, [(1, low), (0.7, up), (0.15, past), (0.17, off)])
    wayBack(&m, [(0.25, past), (0.25, up)], last: 0.15)
    (m.main, m.helps) = (["quadriceps", "deltoids"], ["gluteal", "triceps", "abs"])
    return thrown(&m, 6)
  }
  static func toss(_ w: inout Words) -> Move? {
    let how = w.one(of: ["chest", "over", "scoop", "back"], or: "chest")
    var m: Move
    switch how {
    case "chest":
      let stand = { (lean: Float, z: Float, tip: Float) -> Pose in
        var p = feet(V3(0, -0.6, z), lean, z: 1.6)
        p.other { ($0.foot, $0.toe, $0.ball) = step(1.2, -2.2, tip: tip) }
        return p
      }
      let from = holding(
        stand(-3, -0.5, 14), ball(V3(0, 4.9, 2.3), V3(0, 0.6, 1), elbow: V3(1, -0.5, -0.2)))
      let to = holding(
        stand(12, 0.7, 30), ball(V3(0, 5.8, 7.2), V3(0, 0.1, 1), elbow: V3(1, -0.5, 0)))
      m = Move(
        name: "", from: same(from), to: same(to), main: ["chest", "triceps"],
        helps: ["deltoids", "abs"])
      (m.lower, m.lift) = (0.4, 1.1)
    case "over":
      let stand = { (lean: Float, z: Float, tip: Float) -> Pose in
        var p = feet(V3(0, -0.6, z), lean, z: 1.6)
        p.other { ($0.foot, $0.toe, $0.ball) = step(1.2, -2.2, tip: tip) }
        return p
      }
      let from = holding(
        stand(-10, -0.4, 14), ball(V3(0, 9.6, -2.6), V3(0, 0.3, -1), elbow: V3(0.5, 1, 0.5)))
      let mid = holding(
        stand(0, 0.2, 22), ball(V3(0, 11.8, 1.8), V3(0, 1, 0.2), elbow: V3(1, 0.2, 0.3)))
      let to = holding(
        stand(18, 0.8, 34), ball(V3(0, 8.4, 6.4), V3(0, 0.4, 1), elbow: V3(1, 0, 0.3)))
      m = chain(same(from), [(0.25, same(mid)), (0.2, same(to))])
      wayBack(&m, [(0.6, same(mid))], last: 0.5)
      (m.main, m.helps) = (["upper-back", "triceps"], ["abs", "deltoids"])
    default:
      let low = holding(
        feet(V3(0, -2.5, -2), 52, x: 3.3),
        ball(V3(0, -3.6, 2.1), V3(0, -1, 0), elbow: V3(1, 0, -0.5)))
      let mid = holding(
        feet(V3(0, 0.2, 0.4), 0, x: 3.3, tip: 20),
        ball(V3(0, 3.6, 5.8), V3(0, 0, 1), elbow: V3(1, -0.4, 0)))
      let top = holding(
        feet(V3(0, 0.4, 0.5), how == "back" ? -12 : -4, x: 3.3, tip: 28),
        ball(V3(0, 11.6, how == "back" ? 0.4 : 2.4), V3(0, 1, 0), elbow: V3(1, 0, 0.3)))
      m = chain(low, [(0.3, mid), (0.25, top)])
      wayBack(&m, [(0.7, mid)], last: 0.7)
      (m.main, m.helps) = (["gluteal", "deltoids"], ["hamstring", "quadriceps", "lower-back"])
    }
    m.stay = 0.4
    return thrown(&m)
  }
  /// The right arm does what the left one does.
  static func same(_ pose: Pose) -> Pose {
    var p = pose
    p.other {
      $0.arm = pose.arm
      $0.fist = pose.fist
    }
    return p
  }
}
