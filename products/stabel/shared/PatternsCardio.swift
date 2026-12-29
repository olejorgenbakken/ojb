import simd

/// Running, machines that go round, and the rest that is done for the heart. Most of them are one
/// step that repeats on the other side.
extension Patterns {
  static let cardio: [String: Make] = [
    "run": run, "bike": bike, "rower": rower, "skierg": skierg, "elliptical": elliptical,
    "stairs": stairs, "ropes": ropes, "jack": jack, "burpee": burpee, "crawl": crawl,
    "punch": punch, "sled": sled, "wrist": wrist,
  ]

  /// The same half again on the other side, given all the way through it.
  private static func half(_ n: Int, _ seconds: Double, _ pose: (Float) -> Pose) -> Move {
    let from = pose(0)
    var m = Move(name: "", from: from, to: from.mirrored, main: [], helps: [])
    m.keys = (1..<n).map { (Float($0) / Float(n), pose(Float($0) / Float(n))) }
    (m.lower, m.lift, m.stay, m.loops) = (seconds, seconds, 0, true)
    m.turn = 1
    m.more = [Side(turn: 1.55), Side(turn: 2.5)]
    return m
  }
  private static func foot(_ p: inout Pose, _ at: V3, _ toe: Float, _ ball: Float = 0) {
    (p.foot, p.toe, p.ball) = (at, toe, ball)
  }
  /// Everything this much higher.
  private static func raised(_ move: Move, _ by: Float) -> Move {
    func up(_ pose: Pose) -> Pose {
      var p = pose
      p.hips.y += by
      p.foot.y += by
      if !p.right.isEmpty { p.right[0].foot.y += by }
      return p
    }
    var m = move
    (m.from, m.to) = (up(m.from), up(m.to))
    m.keys = m.keys.map { ($0.0, up($0.1)) }
    m.back = m.back.map { ($0.0, up($0.1)) }
    return m
  }

  // MARK: Running

  static func run(_ w: inout Words) -> Move? {
    let how = w.one(of: ["high", "butt", "bound", "march", "walk"], or: "")
    let onBelt = w.has("tread")
    var m: Move
    if how == "walk" {
      var none = Words("alone")
      _ = none.first()
      guard let steps = walk(&none) else { return nil }
      m = steps
      (m.main, m.helps) = (["gluteal", "calves"], ["quadriceps", "hamstring"])
      // The arm swings against the leg on its own side.
      let arms = { (t: Float) in
        { (p: Pose) -> Pose in
          var p = p
          let reach = { (z: Float) in
            swung(V3(0.24, -1, 0.42 * z - 0.05), V3(0.12, -1, 0.42 * z + 0.32))
          }
          if p.right.isEmpty { p.other { _ in } }
          (p.arm, p.fist) = (reach(-t), 0.45)
          (p.right[0].arm, p.right[0].fist) = (reach(t), 0.45)
          return p
        }
      }
      m.from = arms(1)(m.from)
      m.to = arms(-1)(m.to)
      m.keys = m.keys.map { ($0.0, arms(cos($0.0 * .pi))($0.1)) }
    } else {
      m = strides(how)
    }
    guard onBelt else { return m }
    m = raised(m, 0.6)
    m.parts =
      [
        Part(form: .box(V3(4.6, 0.5, 13)), at: V3(0, Room.floor + 0.3, 0.6), look: .frame),
        Room.beam(V3(2.7, Room.low, 6.4), V3(2.7, 2.2, 7.4), pair: true),
        Room.beam(V3(2.7, 2.2, 7.4), V3(2.7, 1.9, 3.6), 0.3, pair: true),
        Room.beam(V3(-2.7, Room.low, 6.4), V3(2.7, Room.low, 6.4)),
        Room.beam(V3(2.5, Room.low, -5.7), V3(2.5, Room.low, 6.4), pair: true),
        Part(form: .box(V3(5.6, 1.6, 0.4)), at: V3(0, 2.6, 7.5), tilt: -20, look: .frame),
      ]
    return m
  }
  private static func strides(_ how: String) -> Move {
    let back = swung(V3(0.35, -0.75, -0.75), V3(0.1, -0.55, 0.8))
    let front = swung(V3(0.25, -0.95, 0.3), V3(-0.3, 0.5, 0.8))
    let level = swung(V3(0.35, -1, -0.2), V3(-0.1, -0.05, 1))
    func pose(
      _ hips: V3, _ lean: Float, _ twist: Float, left: (V3, Float, Float),
      right: (V3, Float, Float),
      _ arms: (Arm, Arm)
    ) -> Pose {
      var p = Pose()
      (p.hips, p.lean, p.twist, p.fist) = (hips, lean, twist, 0.6)
      p.knee = V3(0.05, 0, 1)
      p.head = -lean * 0.4
      foot(&p, left.0, left.1, left.2)
      p.arm = arms.0
      p.other {
        foot(&$0, right.0, right.1, right.2)
        $0.arm = arms.1
      }
      return p
    }
    var m: Move
    switch how {
    case "high", "march", "butt":
      let up: (V3, Float, Float) =
        how == "butt" ? (V3(0.95, -3.4, -3.2), 85, 0) : (V3(0.95, -3.5, 2.9), 12, 0)
      let lean: Float = how == "butt" ? 5 : 1
      let hop: Float = how == "march" ? 0 : 0.7
      let from = pose(
        V3(0, -0.15, 0.1), lean, 6, left: step(0.95, 0, tip: how == "march" ? 0 : 14), right: up,
        (front, back))
      let ball = step(0.95, how == "butt" ? -0.5 : 0.1, tip: 34, y: hop * 0.7)
      let low = (ball.0, ball.1, hop > 0 ? 0 : ball.2)
      let mid = pose(
        V3(0, hop > 0 ? hop : -0.12, 0.2), lean, 0,
        left: how == "march" ? step(0.95, 0) : low,
        right: how == "march" ? (V3(0.95, -6.5, 0.9), 14, 0) : low, (level, level))
      m = chain(
        from, [(how == "march" ? 0.32 : 0.15, mid), (how == "march" ? 0.32 : 0.15, from.mirrored)])
    default:
      let far: Float = how == "bound" ? 1.4 : 1
      let high: Float = how == "bound" ? 0.8 : 0.2
      let touch = pose(
        V3(0, -0.5, 0), 8, -8, left: (V3(0.9, -7.42, 1.7 * far), -5, 0),
        right: (V3(0.9, -4.4, -2.6), 70, 0), (back, front))
      let stand = pose(
        V3(0, -0.75, 0), 9, -2, left: (V3(0.9, -7.46, -0.2), 0, 0),
        right: (V3(0.9, -4.3, -0.9), 42, 0), (level, level))
      let push = pose(
        V3(0, -0.2, 0), 10, 8, left: step(0.9, -3.2 * far, tip: 46),
        right: (V3(0.9, -4.9, 1.4 * far), 14, 0), (front, back))
      let air = pose(
        V3(0, high, 0), 9, 9, left: (V3(0.9, -5.7, -3.7 * far), 64, 0),
        right: (V3(0.9, -6, 2.4 * far), 2, 0), (front, back))
      let slow = how == "bound" ? 1.5 : 1.0
      m = chain(
        touch,
        [
          (0.09 * slow, stand), (0.13 * slow, push), (0.06 * slow, air),
          (0.08 * slow, touch.mirrored),
        ])
    }
    (m.loops, m.flies, m.stay, m.turn) = (true, true, 0, 1)
    m.more = [Side(turn: 1.55), Side(turn: 2.5)]
    (m.main, m.helps) =
      how == "butt"
      ? (["hamstring", "calves"], ["quadriceps", "gluteal"])
      : (["quadriceps", "hamstring", "calves"], ["gluteal", "abs"])
    return m
  }

  // MARK: Machines

  static func bike(_ w: inout Words) -> Move? {
    let how = w.one(of: ["recumbent", "spin", "air"], or: "")
    if how == "recumbent" { return recumbent() }
    let hub = V3(0, -5.2, 1.5)
    let long: Float = 1.7
    let lean: Float = how == "spin" ? 42 : how == "air" ? 14 : 26
    let hand =
      how == "spin" ? V3(1.9, 1.3, 6.4) : how == "air" ? V3(2.3, 3.6, 5.2) : V3(2.1, 2.4, 5.9)
    var m = half(6, how == "spin" ? 0.34 : 0.42) { t in
      var p = Pose()
      (p.hips, p.lean, p.head) = (V3(0, 0.86, 0), lean, -lean * 0.5)
      p.knee = V3(0.02, 0.3, 1)
      let push = how == "air" ? 1.1 * cos(t * .pi) : 0
      let reach = { (z: Float) in
        Arm.at(
          hand + V3(0, 0, z), elbow: V3(0.5, -1, -0.2), grip: V3(0, -0.25, 1),
          palm: V3(0, -1, -0.25), along: Arm.across)
      }
      p.arm = reach(push)
      let at = { (turn: Float) in
        V3(1.35, hub.y + long * cos(turn) + 0.86, hub.z + long * sin(turn) - 1)
      }
      foot(&p, at(t * .pi), 6 - 8 * cos(t * .pi))
      p.other {
        foot(&$0, at(t * .pi + .pi), 6 + 8 * cos(t * .pi))
        $0.arm = reach(-push)
      }
      return p
    }
    m.parts =
      pedals(hub, long) + [
        Part(form: .box(V3(1.7, 0.5, 1.7)), at: V3(0, how == "spin" ? 0.36 : 0.3, -0.85)),
        Room.beam(V3(0, 0, -0.2), V3(0, Room.low, -0.9), 0.44),
        Room.beam(V3(0, Room.low, hub.z), hub, 0.44, axle: true),
        Room.rail(-3, 6.4), Room.foot(-3, 1.8), Room.foot(6.4, 1.8),
        Room.beam(V3(0, Room.low, 5.6), V3(0, hand.y, hand.z), 0.44),
        Part(form: .wheel(1.7, 0.6), at: V3(0, -5.6, 5.4), look: .steel),
        // The cover on the crank and what drives the wheel.
        Part(form: .box(V3(0.9, 1.9, 5)), at: V3(0, -5.35, 3), look: .frame),
      ]
    if how == "air" {
      // Each handle goes with an arm that turns low down on the frame.
      let axle = V3(2.3, -4.6, 6.8)
      m.parts[11] = Part(form: .box(V3(0.9, 1.9, 2.6)), at: V3(0, -5.35, 1.8), look: .frame)
      m.parts[10] = Part(form: .wheel(0.9, 1.7), at: V3(0, -4.6, 6.8), look: .steel)
      m.parts += fan(V3(0, -4.6, 6.8), 3.4)
      let spot = Part.Spot.arm(axle, about: .across, to: .hand, .zero)
      let up = simd_length(V3(0, hand.y - axle.y, hand.z - axle.z))
      m.parts[9] = Room.beam(V3(1.2, Room.low, 6.8), V3(1.2, -4.6, 6.8), 0.4, pair: true)
      m.parts += [
        Room.handles, Room.beam(V3(-2.3, axle.y, axle.z), axle, 0.3, axle: true),
        Part(
          form: .box(V3(0.3, 0.3, up)), on: spot, at: V3(0, 0, up / 2 + 0.1), look: .frame,
          pair: true),
      ]
    } else {
      m.parts.append(Part(form: .roll(Grip.radius, 5.4), at: hand * V3(0, 1, 1), look: .steel))
    }
    (m.main, m.helps) = (["quadriceps", "gluteal"], ["hamstring", "calves"])
    return m
  }
  /// The pedals follow the feet, and the cranks go from them to the hub.
  private static func pedals(_ hub: V3, _ long: Float, drop: V3 = V3(0, -0.86, 1)) -> [Part] {
    var axle = Part(form: .roll(0.5, 1.5), at: hub, look: .steel)
    axle.axle = true
    return [
      axle,
      Part(
        form: .stick(0.14, to: .room, V3(0.68, hub.y, hub.z)), on: .joint("foot"),
        at: V3(-0.67, drop.y, drop.z), look: .steel, pair: true),
      Part(
        form: .box(V3(1.5, 0.2, 1)), on: .joint("foot"), at: V3(-0.05, drop.y, drop.z),
        look: .frame, pair: true),
    ]
  }
  /// Blades that push the air, in a cage.
  private static func fan(_ hub: V3, _ wide: Float) -> [Part] {
    let count = 14
    let rim = { (i: Int, x: Float) -> V3 in
      let angle = Float(i) / Float(count) * 2 * .pi
      return hub + V3(x, sin(angle) * wide, cos(angle) * wide)
    }
    return (0..<count).flatMap { i in
      [
        Room.beam(rim(i, 0.75), rim(i + 1, 0.75), 0.2, pair: true),
        Room.beam(hub + V3(0.75, 0, 0), rim(i, 0.75), 0.1, pair: true),
        Part(
          form: .box(V3(0.9, 0.14, 2.3)), at: hub + (rim(i, 0) - hub) * 0.56,
          tilt: -360 * Float(i) / Float(count), look: .steel),
      ]
    }
  }
  private static func recumbent() -> Move {
    let hub = V3(0, -4.7, 6.1)
    let long: Float = 1.6
    var m = half(6, 0.42) { t in
      var p = Room.sitting(-14)
      p.head = 8
      p.knee = V3(0.02, 1, 0.3)
      p.arm = .at(
        V3(2.3, -3.2, 1.2), elbow: V3(0.6, 0, -1), grip: V3(0, -0.8, 0.6), palm: V3(-1, 0, 0))
      let at = { (turn: Float) in
        V3(1.35, hub.y + long * cos(turn) + 0.35, hub.z + long * sin(turn) - 1.25)
      }
      foot(&p, at(t * .pi), -50)
      p.other { foot(&$0, at(t * .pi + .pi), -50) }
      return p
    }
    m.parts =
      Room.chair(back: -14)
      + pedals(hub, long, drop: V3(0, -0.35, 1.25)) + [
        Room.beam(V3(0, Room.low, hub.z), hub, 0.44, axle: true),
        Room.rail(1.4, 8.6), Room.foot(8.6, 1.8),
        Part(form: .wheel(1.4, 0.6), at: V3(0, -6, 7.6), look: .steel),
        Part(form: .roll(Grip.radius, 1.6), at: V3(2.3, -3.2, 1.2), look: .steel, pair: true),
        Room.beam(V3(1.2, -4.5, 1.2), V3(2.3, -3.3, 1.2), 0.24, pair: true),
      ]
    (m.main, m.helps) = (["quadriceps", "gluteal"], ["hamstring", "calves"])
    return m
  }

  /// Legs, then the back, then the arms, and the other way around on the way in.
  static func rower(_ w: inout Words) -> Move? {
    let plate = V3(1.5, -4.6, 7)
    let pose = { (z: Float, lean: Float, hand: V3, elbow: V3) -> Pose in
      var p = Room.sitting(lean, foot: plate)
      p.hips.z = z
      p.toe = -52
      p.head = -lean * 0.4
      p.knee = V3(0.1, 1, 0.2)
      p.arm = .at(hand, elbow: elbow, grip: V3(0, 0, 1), palm: V3(0, -1, 0), along: Arm.across)
      return p
    }
    let catching = pose(3.2, 24, V3(1.6, -0.6, 10), V3(0.6, -1, 0))
    let legs = pose(-0.6, 20, V3(1.6, -0.6, 5.9), V3(0.6, -1, 0))
    let end = pose(-0.9, -20, V3(1.6, -0.7, 0.05), V3(0.8, -0.5, -1))
    var m = Move(
      name: "", from: catching, to: end, main: ["quadriceps", "upper-back"],
      helps: [
        "gluteal", "hamstring", "biceps", "lower-back",
      ])
    m.keys = [(0.5, legs)]
    (m.lower, m.lift, m.stay) = (0.85, 1.35, 0.05)
    m.turn = 1.2
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    let y = Room.seat - Room.give
    m.parts =
      [
        Part(
          form: .box(V3(2.4, 0.76, 2.2)), on: .joint("hips"),
          at: V3(0, y - 0.13 - (Room.seat - 0.1 + 1.31), 0.1)),
        Room.beam(V3(0, y - 0.72, -3.4), V3(0, y - 0.72, 11.6), 0.44),
        Room.beam(V3(0, y - 0.72, -3), V3(0, Room.low, -3.2)), Room.foot(-3.2, 1.8),
        Room.beam(V3(0, y - 0.72, 10.6), V3(0, Room.low, 10.8)), Room.foot(10.8, 2),
        Part(
          form: .box(V3(1.2, 3, 0.2)), at: plate + V3(0, -0.02, 1.05), tilt: 38, look: .frame,
          pair: true),
        Room.beam(V3(-1.5, y - 0.72, 7.9), V3(1.5, y - 0.72, 7.9), 0.3),
        Part(form: .wheel(1.9, 0.9), at: V3(0, -2.9, 12.2), look: .frame),
        Room.beam(V3(0, y - 0.72, 11.4), V3(0, -1, 11.4), 0.44),
      ] + Room.held("bar", to: V3(0, -1, 11.3))
    return m
  }
  static func skierg(_ w: inout Words) -> Move? {
    let pose = { (hips: V3, lean: Float, tip: Float, hand: V3, elbow: V3, grip: V3) -> Pose in
      var p = feet(hips, lean, x: 1.5, tip: tip)
      p.fist = 1
      p.arm = .at(
        hand, elbow: elbow, grip: grip, palm: V3(0, grip.z, -grip.y) * -1, along: Arm.across)
      return p
    }
    let high = pose(V3(0, 0, 0.3), 4, 16, V3(1.7, 8.8, 4), V3(1, -0.7, 0), V3(0, 0.6, 1))
    let mid = pose(V3(0, -0.8, -0.7), 24, 0, V3(1.9, 3, 4.4), V3(1, -0.7, -0.4), V3(0, -0.2, 1))
    let low = pose(V3(0, -1.9, -1.5), 40, 0, V3(2.95, -1.5, 0.7), V3(0.6, 0.3, -1), V3(0, -1, 0))
    var m = Move(
      name: "", from: high, to: low, main: ["upper-back", "triceps"],
      helps: ["abs", "gluteal", "quadriceps"])
    m.keys = [(0.5, mid)]
    (m.lower, m.lift, m.stay) = (0.75, 1.1, 0.05)
    m.turn = 1.1
    m.more = [Side(turn: 1.55), Side(turn: 2.5)]
    m.parts = [
      Room.beam(V3(0, Room.floor + 0.45, 7), V3(0, 9, 7), 0.9),
      Part(form: .box(V3(4.4, 4.6, 2)), at: V3(0, 10.9, 7.4), look: .frame),
      Part(form: .wheel(1.5, 0.3), at: V3(0, 10.9, 6.3), look: .steel),
      Part(form: .box(V3(1.8, 1.4, 0.3)), at: V3(0, 7.6, 6.2), tilt: -15, look: .dark),
      Room.mat(-3.4, 8.6), Room.foot(7, 2.6), Room.handles,
      Part(
        form: .stick(0.05, to: .room, V3(1.7, 10.5, 6.5)), on: .hand, at: .zero, look: .steel,
        pair: true),
    ]
    return m
  }
  /// Each foot on a long beam from a crank inside the wheel in front, which rolls on its far end.
  static func elliptical(_ w: inout Words) -> Move? {
    let (hub, crank, long, back) = (V3(1.35, -5, 6.6), Float(2), Float(11), Float(4.6))
    let y: Float = -7
    let axle = V3(2.6, -1.4, 5.6)
    let under = V3(0, -1.2, 0.7)
    var m = half(6, 0.6) { t in
      var p = Pose()
      (p.hips, p.lean, p.head) = (V3(0, 1.5, 0.3), 6, -3)
      p.knee = V3(0.05, 0, 1)
      let ride = { (p: inout Pose, turn: Float) in
        let pin = hub + V3(0, sin(turn), cos(turn)) * crank
        let up = pin.y - y
        let end = V3(hub.x, y, pin.z - (long * long - up * up).squareRoot())
        p.foot = end + (pin - end) * back / long - under
        p.toe = atan2(-up, long) * 90 / .pi
        let swung = about(V3(1, 0, 0), -14 * cos(turn)).act(V3(0, 5.5, -1.3))
        p.arm = .at(
          axle + V3(-0.27, 0, 0) + swung, elbow: V3(0.8, -1, -0.3), grip: V3(-0.2, -0.1, 1),
          palm: V3(-1, 0, -0.2), along: V3(0, 1, -0.2))
      }
      ride(&p, -t * .pi)
      p.twist = 4 * cos(t * .pi)
      p.other { ride(&$0, .pi - t * .pi) }
      return p
    }
    let beam = Part.Spot.rolls(.joint("foot"), under, y: y, back: back)
    let lever = Part.Spot.arm(axle, about: .across, to: .hand, V3(0.04, 0, 0))
    let high = simd_length(V3(0, 5.5, 1.3))
    var pivot = Part(form: .wheel(0.45, 0.5), at: axle, look: .steel, pair: true)
    pivot.axle = true
    // The cranks turn inside it.
    let cover = [(Float(2.9), Float(3.7), Part.Look.frame), (1.2, 3.9, .steel)].map {
      var part = Part(form: .wheel($0, $1), at: V3(0, hub.y, hub.z), look: $2)
      part.axle = true
      return part
    }
    m.parts =
      [
        Part(
          form: .box(V3(0.4, 0.44, long)), on: beam, at: V3(0, 0, long / 2), look: .frame,
          pair: true),
        Part(form: .wheel(0.42, 0.3), on: beam, at: .zero, look: .steel, pair: true),
        Part(
          form: .box(V3(1.9, 0.24, 3)), on: .joint("foot"), at: V3(0.1, -0.88, 0.6), look: .frame,
          pair: true),
        Room.beam(V3(1.35, y - 0.62, -7.2), V3(1.35, y - 0.62, -1), 0.4, pair: true),
        Room.beam(V3(-2.4, Room.low, -7.2), V3(2.4, Room.low, -7.2), 0.5),
        Room.rail(-7.2, 9), Room.foot(9, 2.4),
        Room.beam(V3(0, hub.y + 2.4, hub.z), V3(0, 4.6, 6.4), 0.6),
        Part(form: .box(V3(2.8, 1.9, 0.4)), at: V3(0, 5.4, 6.1), tilt: -22, look: .dark),
        pivot, Room.beam(V3(-axle.x, axle.y, axle.z), axle, axle: true),
        Room.beam(V3(0, axle.y, axle.z), V3(0, axle.y, 6.6), axle: true),
        Part(
          form: .box(V3(0.3, 0.3, high + 0.24)), on: lever, at: V3(0, 0, high / 2 + 0.12),
          look: .frame, pair: true),
        Room.handles,
      ] + cover
    (m.main, m.helps) = (["quadriceps", "gluteal"], ["hamstring", "calves", "upper-back"])
    return m
  }
  /// Stairs that go down as fast as they are climbed.
  static func stairs(_ w: inout Words) -> Move? {
    let (low, step) = (V3(1.3, -3.9, -1), V3(0, 2, 2.4))
    var m = half(8, 0.62) { t in
      var p = Pose()
      (p.hips, p.lean, p.head) = (V3(0, 3.25, 0.1), 10, -5)
      p.knee = V3(0.05, 0.2, 1)
      p.arm = .at(
        V3(2.95, 4.33, 2.6), elbow: V3(0.4, -0.2, -1), grip: V3(0, -0.812, 0.584),
        palm: V3(-1, 0, 0), along: V3(0, 0.584, 0.812))
      foot(&p, low + step * (1 - t), 0)
      p.other {
        // It leaves the step as fast as the step goes down, and lands the same way.
        let done = t * (t * t * (20 - 30 * t + 12 * t * t) - 1)
        let free = pow(sin(t * .pi), 3)
        foot(&$0, low + step * done + V3(0, 1.3, -1.7) * free, -8 * free)
      }
      return p
    }
    let slope = atan2(step.y, step.z) * 180 / .pi
    // The top step comes out from under it.
    var box = Part(form: .box(V3(6.2, 9.6, 2.8)), at: V3(0, -3.2, 7.1), look: .frame)
    box.axle = true
    m.parts =
      (-1...2).map { i -> Part in
        let high: Float = i < 0 ? 1.3 : 2
        let top = V3(0, low.y - 0.76, low.z + 1.05) + step * Float(i)
        return Part(
          form: .box(V3(5.4, high, 2.6)), on: .tread(low, step: step),
          at: top - V3(0, high / 2, 0), look: .dark)
      } + [
        Part(
          form: .box(V3(0.36, 2.2, 9.6)), at: V3(2.95, -4.3, 1.5), tilt: -slope, look: .frame,
          pair: true),
        Room.beam(V3(2.95, Room.low, -4.3), V3(2.95, Room.low, 7), 0.4, pair: true),
        Room.beam(V3(-2.95, Room.low, -4.3), V3(2.95, Room.low, -4.3), 0.4),
        box,
        Room.beam(V3(0, 1.6, 7), V3(0, 7.6, 6.6), 0.8),
        Part(form: .box(V3(3.6, 2.2, 0.4)), at: V3(0, 8.4, 6.2), tilt: -22, look: .dark),
        Part(
          form: .stick(Grip.radius, to: .room, V3(2.95, 6.2, 5.2)), at: V3(2.95, 1.6, -1.2),
          look: .steel, pair: true),
        Room.beam(V3(2.95, -6, -1.2), V3(2.95, 1.6, -1.2), 0.3, pair: true),
        Room.beam(V3(2.95, 6.2, 5.2), V3(2.95, 6.2, 6.8), 0.3, pair: true),
        Room.beam(V3(-2.95, 6.2, 6.8), V3(2.95, 6.2, 6.8), 0.3),
      ]
    (m.main, m.helps) = (["quadriceps", "gluteal"], ["calves", "hamstring"])
    return m
  }
  /// Waves in two heavy ropes, one hand up while the other goes down.
  static func ropes(_ w: inout Words) -> Move? {
    let both = w.has("both")
    let end = V3(0.5, Room.low, 13)
    let pose = { (up: Float, other: Float) -> Pose in
      var p = feet(V3(0, -1.9 + (both ? 0.35 * up : 0), -1.2), 28 - (both ? 5 * up : 0), x: 2.2)
      p.knee = V3(0.35, 0, 1)
      p.fist = 1
      let hand = { (up: Float) in
        Arm.at(
          V3(1.9, 1.5 + 2.4 * up, 5.2 - 0.5 * up * up), elbow: V3(0.7, -1, -0.4),
          grip: V3(0, 0.25 * up, 1), palm: V3(-1, 0, 0))
      }
      p.arm = hand(up)
      p.other { $0.arm = hand(other) }
      return p
    }
    var m: Move
    if both {
      m = Move(name: "", from: pose(-1, -1), to: pose(1, 1), main: [], helps: [])
      (m.lower, m.lift, m.stay) = (0.3, 0.25, 0)
      m.turn = 1
      m.more = [Side(turn: 1.55), Side(turn: 2.5)]
    } else {
      m = half(4, 0.27) { t in pose(cos(t * .pi), -cos(t * .pi)) }
    }
    m.parts = [
      Room.handles,
      Part(form: .stick(0.09, to: .room, end), on: .hand, at: .zero, look: .band, pair: true),
      Part(form: .box(V3(2.4, 0.7, 2.2)), at: V3(0, Room.floor + 0.35, 13.4), look: .frame),
    ]
    (m.main, m.helps) = (["deltoids", "forearm"], ["abs", "upper-back", "quadriceps"])
    return m
  }

  // MARK: Without anything

  static func jack(_ w: inout Words) -> Move? {
    let arm = { (upper: V3, fore: V3, palm: V3) in
      Arm(upper: upper, fore: fore, elbow: V3(0, 0, -1), grip: fore, palm: palm)
    }
    let low = feet(
      V3(0, -0.3, 0), 2, x: 0.75, tip: 10,
      arm: arm(V3(0.3, -1, 0), V3(0.12, -1, 0.1), V3(-0.8, 0, 0.6)))
    let mid = feet(
      V3(0, 0.5, 0.1), 1, x: 1.9, tip: 28, y: 0.35,
      arm: arm(V3(1, 0, 0.05), V3(1, 0.1, 0.1), V3(0, 0, 1)))
    var high = feet(
      V3(0, -0.65, 0), 2, x: 3.3, tip: 10,
      arm: arm(V3(0.65, 1, 0), V3(0.2, 1, 0.05), V3(-0.8, 0, 0.6)))
    high.out = 14
    var m = Move(
      name: "", from: low, to: high, main: ["calves", "deltoids"],
      helps: ["quadriceps", "adductors", "gluteal"])
    m.keys = [(0.5, mid)]
    (m.lower, m.lift, m.stay, m.flies, m.turn) = (0.42, 0.42, 0.02, true, 0.35)
    m.more = [Side(turn: 1.1), Side(turn: 2.8)]
    return m
  }
  static func burpee(_ w: inout Words) -> Move? {
    let jumps = !w.has("thrust")
    let hand = { (at: V3, elbow: V3, grip: V3, palm: V3) in
      Arm.at(at, elbow: elbow, grip: grip, palm: palm)
    }
    let side = hand(V3(2.8, 0.5, 0.9), V3(0.3, 0, -1), V3(0, -1, 0.1), V3(-1, 0, 0))
    let down = hand(V3(2.5, Room.floor + 0.36, 3.9), V3(0.8, 0.3, -1), V3(0, 0, 1), V3(0, -1, 0))
    func flat(_ p: Pose) -> Pose {
      var p = p
      (p.arm, p.fist) = (down, -1)
      return p
    }
    var stand = feet(V3(0, -0.12, 0), 0, x: 1.3)
    stand.arm = side
    var crouch = flat(feet(V3(0, -4.9, -0.9), 78, x: 1, z: -0.4, tip: 30))
    crouch.knee = V3(0.05, 0, 1)
    let long = Pose.plank(
      ankle: V3(1.1, -6.3, -8.9),
      lean: acos((Room.floor + 0.36 + 5 + 6.36) / 13.29) * 180 / .pi)
    var plank = flat(long)
    (plank.toe, plank.ball, plank.head) = (72, -68, -14)
    var hop = flat(Pose())
    hop.lean = 92
    hop.hips = V3(0, -4.1, -0.6)
    (hop.foot, hop.toe, hop.ball) = (V3(1.2, -6.2, -4.4), 55, -30)
    hop.knee = V3(0.05, -0.3, 1)
    hop.head = -14
    // The hands go down in front of the knees.
    var dip = feet(V3(0, -2.4, -0.9), 40, x: 1.3, tip: 16)
    dip.arm = hand(V3(2.4, -2, 3.7), V3(0.6, 0, -1), V3(0, -0.8, 0.6), V3(-1, 0, 0))
    dip.fist = 0
    var m: Move
    if jumps {
      var air = feet(V3(0, 2.4, 0.4), 2, x: 1.3, tip: 38, y: 2.3)
      air.arm = hand(V3(2.2, 14, 1.4), V3(0.8, 0, 1), V3(0, 1, 0), V3(-1, 0, 0))
      var off = feet(V3(0, 0.3, 0.4), 6, x: 1.3, tip: 20, y: 0.25)
      off.arm = hand(V3(2.2, 7.2, 5.6), V3(0.6, -1, 0), V3(0, 0.4, 1), V3(-1, 0, 0))
      m = chain(
        stand,
        [
          (0.32, dip), (0.28, crouch), (0.16, hop), (0.18, plank), (0.3, plank), (0.18, hop),
          (0.18, crouch), (0.22, dip), (0.24, off), (0.2, air),
        ])
      wayBack(&m, [(0.2, off)], last: 0.5)
      m.stay = 0
      m.flies = true
    } else {
      m = chain(stand, [(0.32, dip), (0.28, crouch), (0.16, hop), (0.18, plank)])
      wayBack(&m, [(0.18, hop), (0.18, crouch), (0.3, dip)], last: 0.4)
    }
    (m.main, m.helps) = (["quadriceps", "chest"], ["gluteal", "abs", "deltoids", "calves"])
    m.turn = 1.1
    m.more = [Side(turn: 1.55), Side(turn: 0.4)]
    return m
  }
  /// On hands and toes with the knees just off the floor.
  static func crawl(_ w: inout Words) -> Move? {
    var m = half(4, 0.55) { t in
      var p = Pose()
      (p.hips, p.lean, p.head, p.fist) = (V3(0, -3.95, 0.2), 88, -26, -1)
      p.knee = V3(0.15, -0.6, 1)
      let (go, lift) = (cos(t * .pi), sin(t * .pi))
      let hand = { (z: Float, y: Float) in
        Arm.at(
          V3(1.9, Room.floor + 0.36 + y, 4.7 + z), elbow: V3(0.8, 0.2, -1), grip: V3(0, 0, 1),
          palm: V3(0, -1, 0))
      }
      let toes = { (p: inout Pose, z: Float, y: Float) in
        (p.foot, p.toe, p.ball) = (V3(1.4, -6.4 + y, -3.3 + z), 64, -56)
      }
      // The hand comes forward together with the other foot.
      p.arm = hand(-0.9 * go, 0.7 * lift)
      toes(&p, 0.9 * go, 0)
      p.other {
        $0.arm = hand(0.9 * go, 0)
        toes(&$0, -0.9 * go, 0.5 * lift)
      }
      return p
    }
    (m.main, m.helps) = (["abs", "deltoids"], ["quadriceps", "triceps", "obliques"])
    m.flies = true
    return m
  }
  static func punch(_ w: inout Words) -> Move? {
    let fist = { (at: V3, turned: Float) in
      Arm.at(
        at, elbow: V3(0.35 + turned * 0.5, -1, 0), grip: V3(0, 0.7 * (1 - turned), 1),
        palm: V3(-1 + turned, -turned, 0))
    }
    let pose = { (twist: Float, z: Float, tip: Float, left: Arm, right: Arm) -> Pose in
      var p = Pose()
      (p.hips, p.lean, p.twist) = (V3(0, -0.85, z), 7, twist)
      p.look = -twist * 0.8
      p.fist = 2
      (p.foot, p.toe, p.ball) = (V3(1.3, -7.46, 1.9), 0, 0)
      p.knee = V3(0.1, 0, 1)
      p.arm = left
      p.other {
        ($0.foot, $0.toe, $0.ball) = step(1.6, -2.1, tip: tip)
        $0.out = 24
        $0.knee = V3(0.4, 0, 1)
        $0.arm = right
        $0.fist = 2
      }
      return p
    }
    let (l, r) = (fist(V3(0.95, 6.2, 3.9), 0), fist(V3(0.95, 6, 3.3), 0))
    let guarded = pose(-16, 0, 14, l, r)
    let jab = pose(-30, 0.3, 18, fist(V3(0.5, 5.5, 7.6), 1), r)
    let cross = pose(26, 0.5, 34, l, fist(V3(0.4, 5.5, 7.7), 1))
    var m = chain(guarded, [(0.16, jab)])
    wayBack(&m, [(0.2, guarded), (0.18, cross)], last: 0.45)
    m.stay = 0.02
    (m.main, m.helps) = (["deltoids", "triceps"], ["obliques", "chest", "calves"])
    m.turn = 0.8
    m.more = [Side(turn: 1.5), Side(turn: -0.6)]
    return m
  }
  /// Long steps with straight arms against the poles of a sled.
  static func sled(_ w: inout Words) -> Move? {
    var m = half(4, w.has("fast") ? 0.3 : 0.5) { t in
      var p = Pose()
      (p.hips, p.lean, p.head) = (V3(0, -1.5, -1.6), 50, -26)
      p.knee = V3(0.05, 0, 1)
      p.arm = .at(
        V3(1.7, 1.9, 6.1), elbow: V3(0.8, -1, 0), grip: V3(0, 0.1, 1), palm: V3(-1, 0, 0),
        along: V3(0, 1, 0))
      p.twist = 3 * cos(t * .pi)
      // One foot pushes back along the floor while the other swings forward.
      let back = step(1.15, -1.5 - 3.6 * t, tip: 12 + 34 * t)
      foot(&p, back.0, back.1, back.2)
      p.other {
        let lift = sin(t * .pi)
        let last = step(1.15, -5.1, tip: 46)
        let next = step(1.15, -1.5, tip: 12)
        foot(
          &$0, last.0 + (next.0 - last.0) * t + V3(0, 1.3 * lift, 0),
          last.1 + (next.1 - last.1) * t + 14 * lift,
          (last.2 + (next.2 - last.2) * t) * (1 - lift))
      }
      return p
    }
    m.parts = [
      Room.beam(V3(1.7, Room.floor + 0.3, 6.1), V3(1.7, 4, 6.1), 0.3, pair: true),
      Part(form: .box(V3(4.4, 0.5, 6)), at: V3(0, Room.floor + 0.25, 8), look: .frame),
      Room.beam(V3(-1.7, -3, 6.1), V3(1.7, -3, 6.1), 0.3),
      Part(form: .box(V3(3, 1.4, 3)), at: V3(0, Room.floor + 1.2, 8.4), look: .frame),
    ]
    (m.main, m.helps) = (["quadriceps", "gluteal"], ["calves", "hamstring", "deltoids"])
    return m
  }

  /// The forearms rest on the thighs, and only the hands move.
  static func wrist(_ w: inout Words) -> Move? {
    let down = w.has("down")
    _ = w.has("up")
    let tool = w.one(of: ["barbell", "dumbbells", "ez"], or: "barbell")
    let one = w.has("one")
    let bench = w.has("bench")
    var p = bench ? .kneeling(knee: V3(1.5, -7.7, -1.1), lean: 32) : Room.sitting(29)
    if !bench {
      p.hips.y -= 0.2
      p.foot = V3(1.9, -7.46, 3.6)
    }
    p.head = -10
    p.arm = Arm(
      upper: V3(0, -1, bench ? 0.35 : -0.12), fore: V3(0, -0.05, 1), elbow: V3(0.2, -1, -1),
      grip: V3(0, 0, 1),
      palm: V3(0, down ? -1 : 1, 0), along: Arm.across)
    var (a, b) = (p, p)
    a.arm.wrist = -42
    b.arm.wrist = down ? 38 : 48
    if down { (a.arm.wrist, b.arm.wrist) = (44, -40) }
    var m = Move(
      name: "", from: a, to: b,
      kit: tool == "dumbbells" ? .dumbbells : tool == "ez" ? .curved : .barbell, main: ["forearm"],
      helps: [])
    m.parts =
      bench
      ? [
        Part(form: .box(V3(7, 0.8, 2.2)), at: V3(0, -3.6, 5.9)),
        Room.beam(V3(2.6, Room.low, 5.9), V3(2.6, -3.9, 5.9), pair: true),
        Room.beam(V3(2.6, Room.low, 4.6), V3(2.6, Room.low, 7.2), pair: true),
      ] : Room.chair()
    m.weight = tool == "dumbbells" ? 16 : 20
    (m.lower, m.lift, m.turn) = (1.6, 1.1, 0.9)
    m.more = [Side(turn: 1.5), Side(turn: 0.3)]
    if one {
      m.from.other { ($0.arm.wrist, $0.fist) = (0, 0.4) }
      m.to.other { ($0.arm.wrist, $0.fist) = (0, 0.4) }
      m.kit = .dumbbell
    }
    return m
  }
}
