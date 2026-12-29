import simd

/// Movements where the speed does the work: the olympic lifts, jumps and throws.
extension Patterns {
  static let power: [String: Make] = [
    "clean": { clean(&$0, "clean") }, "snatch": { clean(&$0, "snatch") },
    "pull": { clean(&$0, "pull") }, "jerk": { jerk(&$0, dips: false) },
    "jerkdip": { jerk(&$0, dips: true) }, "thruster": thruster, "dropsnatch": dropsnatch,
  ]

  /// Places one after another, each with the seconds it takes to get there.
  static func chain(_ first: Pose, _ rest: [(Double, Pose)]) -> Move {
    var m = Move(name: "", from: first, to: rest.last!.1, main: [], helps: [])
    m.lower = rest.map(\.0).reduce(0, +)
    m.timed = true
    var at = 0.0
    for (seconds, pose) in rest.dropLast() {
      at += seconds
      m.keys.append((Float(at / m.lower), pose))
    }
    return m
  }
  static func wayBack(_ m: inout Move, _ rest: [(Double, Pose)], last: Double) {
    m.lift = rest.map(\.0).reduce(0, +) + last
    var at = 0.0
    for (seconds, pose) in rest {
      at += seconds
      m.back.append((Float(at / m.lift), pose))
    }
  }

  // MARK: Olympic lifts

  /// Where the hands are on the way up, the same for every lift with this tool.
  private struct Way {
    var kit = Kit.barbell, x: Float = 3.1
    var isOne = false, stance: Float = 1.7, out: Float = 6
    var isBar: Bool { kit == .barbell }
    var low: Float { isBell ? (isOne ? 0.6 : 3) : isBar ? x : 3.25 }
    var isBell: Bool { kit == .kettlebell || kit == .kettlebells }

    func arm(_ hand: V3, _ elbow: V3, _ grip: V3, _ palm: V3) -> Arm {
      .at(
        hand, elbow: elbow, grip: grip, palm: isBar ? palm : V3(-1, 0, 0),
        along: isBar ? Arm.across : nil)
    }
    func pose(_ hips: V3, _ lean: Float, tip: Float = 0, head: Float = 0) -> Pose {
      var p = Pose()
      (p.hips, p.lean, p.head) = (hips, lean, head)
      (p.foot, p.toe, p.ball) = step(stance, 0, tip: tip)
      p.out = out
      p.knee = V3(0.45, 0, 1)
      return p
    }
    /// On the floor or hanging above the knees.
    func start(hang: Bool) -> Pose {
      var p =
        hang
        ? pose(V3(0, -1.5, -1.5), 46, head: -8)
        : pose(V3(0, x > 3.5 ? -3.4 : -3.05, -2.35), x > 3.5 ? 64 : 62, head: -18)
      let at: V3 =
        hang
        ? V3(low + (isBell && !isOne ? 0.4 : 0), -2.5, isBell ? 2 : 1.7)
        : V3(low, isBar ? -5.89 : isBell ? -5.1 : -5.6, isBar ? 1.8 : 2.6)
      p.arm = arm(at, V3(0.3, 0, -1), V3(0, -1, 0), V3(0, 0, -1))
      return p
    }
    func knee() -> Pose {
      var p = pose(V3(0, -1.4, -1.6), 48, head: -8)
      p.arm = arm(
        V3(low + (isBar || isOne && isBell ? 0 : isBell ? 0.35 : 0.6), -2.4, isBar ? 2 : 2.7),
        V3(0.3, 0, -1), V3(0, -1, 0), V3(0, 0, -1))
      return p
    }
    /// Tall on the toes, with the arms still long.
    func tall() -> Pose {
      var p = pose(V3(0, 0.55, 0.45), -5, tip: 30)
      p.shrug = 0.5
      p.arm = arm(
        V3(isBell ? (isOne ? 1.3 : 2.7) : isBar ? x : 3, x > 3.5 ? 1.6 : 1.3, isBar ? 1.8 : 2.4),
        V3(0.6, 0, -1), V3(0, -1, 0.1),
        V3(0, -0.1, -1))
      return p
    }
    func high() -> Pose {
      var p = pose(V3(0, 0.4, 0.35), -2, tip: 24)
      p.shrug = 0.7
      p.arm = arm(
        V3(isBell ? 2 : x, x > 3.5 ? 4.6 : 3.5, isBar ? 2 : 2.4), V3(1, 0.35, -0.3),
        V3(0, -0.8, 0.6), V3(0, -0.6, -0.8))
      return p
    }
    /// How deep the lift is caught: a full squat, a little bend, or none.
    func catching(_ deep: Float, _ held: V3, split: Bool = false) -> Pose {
      if split {
        var p = pose(V3(0, -2.3, 0.1), 0)
        p.foot = V3(1.3, -7.46, 3.3)
        p.knee = V3(0.1, 0, 1)
        p.other {
          ($0.foot, $0.toe, $0.ball) = step(1.3, -4, tip: 46)
        }
        return p
      }
      let over = held.y > 9
      let z: Float = over ? 0.42 - 1.39 * deep : -0.06 - 1.33 * deep
      // A wide stance stands lower.
      let wide: Float = isOne && isBell ? 0.35 * (1 - deep) : 0
      var p = pose(V3(0, -0.14 - 4.46 * deep - wide, z), 3 + (over ? 19 : 23) * deep)
      p.foot.x = stance + (deep > 0 ? 0.4 : 0)
      return p
    }
    func rack(_ deep: Float, split: Bool = false) -> Pose {
      var p = catching(deep, .zero, split: split)
      let at = isBar ? V3(x, 6.05, 1.85) : isBell ? V3(1.75, 6.05, 1.75) : V3(2.5, 7, 2.45)
      let elbow = isBar ? V3(0.3, -1, 0.8) : V3(0.45, -1, 0.4)
      p.arm = arm(
        point(p, at), about(V3(1, 0, 0), p.lean).act(elbow),
        isBar ? V3(0, 0.7, -0.7) : V3(0, 1, 0), V3(0, 0.7, 0.7))
      if split { p.right[0].arm = p.arm }
      return p
    }
    /// Under the bar, on the way round.
    func turn(_ up: Bool) -> Pose {
      var p = pose(V3(0, -0.5, -0.2), 5, tip: 6)
      p.arm =
        up
        ? arm(V3(x, 8.4, 2.2), V3(1, 0, 0.3), V3(0, 0.8, 0.6), V3(0, -0.6, 0.8))
        : arm(V3(isBell ? 1.75 : x, 5, 2.9), V3(1, -0.6, 0.1), V3(0, 0.2, 1), V3(0, -1, 0.2))
      return p
    }
    func over(_ deep: Float, split: Bool = false) -> Pose {
      var p = catching(deep, V3(0, 12, 0), split: split)
      let shoulder = point(p, V3(2, 5.83, 0.21))
      let up = split || deep == 0 ? Float(5.75) : 5.7
      let hand = V3(
        isBar ? x : 2.4, shoulder.y + up - (x > 3.5 ? 0.35 : 0), 0.45 + shoulder.z * 0.7)
      p.arm = arm(hand, V3(1, 0, 0.2), V3(0, 1, 0), V3(0, 0, 1))
      if split { p.right[0].arm = p.arm }
      return p
    }
  }
  private static func way(_ w: inout Words, or tool: String = "barbell", wide: Bool = false)
    -> Way
  {
    let tool = w.one(of: ["barbell", "dumbbells", "kettlebells"], or: tool)
    let one = w.has("one")
    var way = Way()
    way.isOne = one
    way.x = wide ? 3.9 : 3.1
    switch tool {
    case "dumbbells":
      (way.kit, way.x) = (one ? .dumbbell : .dumbbells, 2.75)
    case "kettlebells":
      (way.kit, way.x) = (one ? .kettlebell : .kettlebells, 1.75)
      (way.stance, way.out) = one ? (3.3, 28) : (1.5, 4)
    default: break
    }
    return way
  }
  private static func finish(_ m: inout Move, _ way: Way, _ kg: Double) -> Move {
    m.kit = way.kit
    m.weight = kg * (way.isBar ? 1 : 0.35)
    if way.isOne {
      let free = { (p: inout Pose) in
        p.other {
          $0.arm = .loose
          $0.arm.upper = V3(0.55, -1, 0.05)
          $0.arm.fore = V3(0.3, -1, 0.35)
          $0.fist = 0.25
        }
      }
      free(&m.from)
      free(&m.to)
      for i in m.keys.indices { free(&m.keys[i].1) }
      for i in m.back.indices { free(&m.back[i].1) }
    } else if m.keys.contains(where: { !$0.1.right.isEmpty }) {
      // Every place needs both feet of its own when one of them has.
      let both = { (p: inout Pose) in if p.right.isEmpty { p.other { _ in } } }
      both(&m.from)
      both(&m.to)
      for i in m.keys.indices { both(&m.keys[i].1) }
    }
    m.turn = 0.8
    m.more = [Side(turn: 1.55), Side(turn: 0.15)]
    return m
  }

  /// From the floor or a hang to the shoulders, or all the way up, with more after it.
  static func clean(_ w: inout Words, _ kind: String) -> Move? {
    let pulls = kind == "pull"
    let up = kind == "snatch"
    let wide = w.has("wide") || up
    let way = way(&w, wide: wide)
    let hang = w.has("hang")
    let style = w.one(of: ["power", "squat", "split", "muscle"], or: "power")
    var rest: [(Double, Pose)] = []
    let from = way.start(hang: hang)
    if !hang { rest.append((0.7, way.knee())) }
    rest.append((hang ? 0.45 : 0.3, way.tall()))
    if pulls {
      if w.has("high") { rest.append((0.28, way.high())) }
      var m = chain(from, rest)
      (m.main, m.helps) = (
        ["gluteal", "hamstring", "trapezius"], ["quadriceps", "lower-back", "deltoids", "calves"]
      )
      (m.lift, m.stay) = (1.5, 0.1)
      return finish(&m, way, 90)
    }
    rest.append((0.2, way.high()))
    rest.append((way.isBar ? 0.17 : 0.2, way.turn(up)))
    let deep: Float = style == "squat" ? 1 : style == "power" ? 0.4 : 0
    if style != "muscle" {
      let split = style == "split"
      rest.append(
        (deep == 1 ? 0.24 : 0.2, up ? way.over(deep, split: split) : way.rack(deep, split: split)))
    }
    rest.append((deep == 1 ? 1.1 : 0.7, up ? way.over(0) : way.rack(0)))
    let after = w.one(of: ["press", "jerk", "splitjerk"], or: "")
    if after == "press" {
      rest.append((0.35, way.rack(0)))
      rest.append((1.1, way.over(0)))
    } else if !after.isEmpty {
      rest.append((0.3, way.rack(0)))
      rest += drive(way, split: after == "splitjerk", squat: false)
    }
    var m = chain(from, rest)
    (m.main, m.helps) = (
      ["gluteal", "quadriceps", "hamstring", "trapezius"],
      ["deltoids", "lower-back", "calves"] + (up || !after.isEmpty ? ["triceps"] : [])
    )
    m.lift = after.isEmpty ? 2 : 2.8
    return finish(&m, way, up ? 50 : 70)
  }

  /// A short dip, a push with the legs, and under it again.
  private static func drive(_ way: Way, split: Bool, squat: Bool) -> [(Double, Pose)] {
    var dip = way.rack(0.22)
    dip.foot.x = way.stance
    var off = way.over(0)
    (off.foot, off.toe, off.ball) = step(way.stance, 0, tip: 22)
    off.hips.y = 0.3
    off.arm.hand!.y -= 2.4
    off.arm.hand!.z += 0.5
    return [
      (0.32, dip), (0.24, off), (0.2, way.over(split ? 0 : squat ? 1 : 0.25, split: split)),
      (squat ? 1.1 : 0.7, way.over(0)),
    ]
  }
  static func jerk(_ w: inout Words, dips: Bool) -> Move? {
    let way = way(&w)
    let style = w.one(of: ["push", "split", "squat"], or: "push")
    if dips {
      var low = way.rack(0.24)
      low.foot.x = way.stance
      var m = Move(
        name: "", from: way.rack(0), to: low, main: ["quadriceps"], helps: ["gluteal", "abs"])
      (m.lower, m.lift) = (0.8, 0.5)
      return finish(&m, way, 90)
    }
    var m = chain(way.rack(0), drive(way, split: style == "split", squat: style == "squat"))
    (m.main, m.helps) = (
      ["deltoids", "quadriceps"], ["triceps", "gluteal", "trapezius", "calves"]
    )
    m.lift = 1.6
    return finish(&m, way, 60)
  }
  /// A front squat that goes on into a press.
  static func thruster(_ w: inout Words) -> Move? {
    let way = way(&w, or: "dumbbells")
    var (up, off) = (way.rack(0), way.over(0))
    off.arm.hand!.y -= 2.4
    off.arm.hand!.z += 0.5
    up.foot.x = way.stance + 0.4
    off.foot.x = up.foot.x
    var top = way.over(0)
    top.foot.x = up.foot.x
    var m = chain(up, [(1.4, way.rack(1)), (0.85, up), (0.25, off), (0.5, top)])
    (m.main, m.helps) = (["quadriceps", "deltoids"], ["gluteal", "triceps", "abs"])
    wayBack(&m, [(0.6, off)], last: 0.5)
    return finish(&m, way, 40)
  }
  /// From the back of the shoulders and quickly down under the bar.
  static func dropsnatch(_ w: inout Words) -> Move? {
    let way = way(&w, wide: true)
    var up = way.rack(0)
    up.arm = way.arm(
      point(up, V3(3.9, 6.6, -0.75)), V3(0.35, -1, -0.5), V3(0, 1, -0.2), V3(0, 0.1, 1))
    var dip = up
    dip.hips.y -= 1
    dip.arm.hand!.y -= 1
    let low = way.over(1)
    var m = chain(up, [(0.4, dip), (0.25, up), (0.4, low)])
    (m.main, m.helps) = (["quadriceps", "deltoids"], ["gluteal", "trapezius", "triceps", "abs"])
    wayBack(&m, [(1.2, way.over(0)), (0.4, way.over(0))], last: 1)
    return finish(&m, way, 40)
  }
}
