import simd

extension Move {
  /// What the body does when nothing is asked of it. The name says what is seen, and is read aloud.
  static let idle = lively + restful
  private static let seldom: Set = [
    "Disco dancing", "Playing air guitar", "Taking a bow", "Showing its back", "Meditating",
    "Dozing off",
  ]

  // MARK: With rested muscles

  static let lively: [Move] = [
    {
      let up = Arm.near(
        V3(3.55, 8.35, 0.7), elbow: V3(1, -0.3, 0), grip: V3(-0.25, 1, 0), palm: V3(-1, 0, 0))
      let out = Arm.near(
        V3(5.6, 4.6, 1.6), elbow: V3(0.5, -0.4, -1), grip: V3(0.3, 0.3, 1), palm: V3(-0.8, 0.6, 0))
      var one = stand(shift: -0.35)
      (one.look, one.head, one.fist, one.arm) = (52, 6, 0.5, up)
      one.other { $0.arm = onHip }
      var both = stand()
      (both.fist, both.arm) = (0.5, up)
      var between = both
      (between.look, between.head) = (26, 3)
      between.other { $0.arm = out }
      var move = idle("Flexing its biceps", lower: 2.4, stay: 1, lift: 2.4) { (one, one.mirrored) }
      move.keys = [(0.25, between), (0.5, both), (0.75, between.mirrored)]
      move.parts = dumbbell(V3(4.2, 0, 1.6)) + dumbbell(V3(-4.2, 0, 0.6))
      return move
    }(),
    idle("Showing its back", turn: 2.75, lower: 1.4, stay: 1.2, lift: 1) {
      var a = stand()
      a.fist = 1
      a.arm = .near(
        V3(4.6, 7.9, 0.5), elbow: V3(1, -0.5, 0), grip: V3(-0.1, 1, 0), palm: V3(-1, 0, 0))
      var b = a
      a.look = -20
      b.arm = .near(
        V3(3.45, 8.25, 0.5), elbow: V3(1, -0.2, 0), grip: V3(-0.25, 1, 0), palm: V3(-1, 0, 0))
      (b.bend, b.look, b.twist) = (-6, 50, 8)
      return (a, b)
    },
    idle("Disco dancing", lower: 0.95, loops: true) {
      var p = stand(shift: -0.6, dip: 0.35)
      (p.side, p.look, p.head, p.fist) = (-8, 28, -14, 0.8)
      p.arm = .near(
        V3(4.5, 10.2, 0.9), elbow: V3(0.6, -0.4, -0.6), grip: V3(0.5, 1, 0), palm: V3(0, 0, 1))
      p.other {
        ($0.arm, $0.fist) = (onHip, 0.4)
        $0.arm.hand!.x += 0.12
      }
      return (p, p.mirrored)
    }.with(boombox(V3(-5.4, Room.floor, 0.2))),
    idle("Playing air guitar", lower: 0.42, stay: 0.02, lift: 0.42) {
      let pose = { (t: Float) -> Pose in
        var p = stand(wide: 2.5, dip: 1.15)
        (p.lean, p.bend, p.head, p.twist) = (-6, -4, -6 + 26 * t, -10)
        p.hips.z = 0.6
        p.fist = 0.75
        p.arm = .near(
          V3(5.3, 5, 2.3), elbow: V3(0.5, -1, -0.2), grip: V3(-0.2, 0.7, 0.7),
          palm: V3(-0.6, 0.4, -0.6))
        p.other {
          $0.fist = 0.55
          $0.arm = .near(
            V3(1.1, 2.9 - 1.1 * t, 2.35), elbow: V3(1, 0.1, -0.5), grip: V3(-0.8, -0.5, 0.1),
            palm: V3(0, -0.2, -1))
        }
        return p
      }
      return (pose(0), pose(1))
    },
    idle("Waving", turn: 0.2, lower: 0.36, stay: 0.02, lift: 0.36) {
      let pose = { (t: Float) -> Pose in
        var p = stand(shift: 0.4)
        (p.side, p.tilt, p.fist) = (-3, -8, -0.4)
        p.arm = .near(
          V3(3.5 + 1.2 * t, 8.4, 0.9), elbow: V3(0.6, -1, -0.2), grip: V3(-0.35 + 0.8 * t, 1, 0),
          palm: V3(0, 0, 1))
        p.other { ($0.arm, $0.fist) = (.loose, 0.22) }
        return p
      }
      return (pose(0), pose(1))
    },
    idle("Balancing on one leg", lower: 1.3, stay: 0.1, lift: 1.3) {
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.foot = V3(0.5, -7.46, 0.1)
        p.hips = V3(-0.1 + 0.3 * t, -0.15, 0)
        (p.side, p.tilt, p.fist) = (-9 + 18 * t, 7 - 14 * t, -0.3)
        let arm = { (up: Float) in
          Arm.near(
            V3(7, 5.9 + up, 0.5), elbow: V3(0, 0, -1), grip: V3(1, 0.2, 0), palm: V3(0, -1, 0))
        }
        p.arm = arm(1.4 - 2.4 * t)
        p.other {
          $0.leg = Leg(flex: 82, out: 8, knee: 95, ankle: 25)
          $0.arm = arm(-1 + 2.4 * t)
        }
        return p
      }
      return (pose(0), pose(1))
    },
    idle("Taking a bow", lower: 1.5, stay: 0.6, lift: 1.4) {
      let pose = { (t: Float) -> Pose in
        var p = stand(wide: 1.1)
        (p.lean, p.bend, p.head) = (46 * t, 16 * t, 14 * t)
        p.hips += V3(0, -0.35, -1.5) * t
        p.fist = 0
        p.arm = .near(
          V3(-0.6, 3.1, 1.9), elbow: V3(1, -0.2, 0.2), grip: V3(-1, 0.1, 0), palm: V3(0, 0, -1))
        p.other {
          $0.arm = .near(
            V3(4.6 + 1.2 * t, 2.4 + 3 * t, -0.2), elbow: V3(0, -0.3, -1),
            grip: V3(1, -0.4 + 0.4 * t, 0.2), palm: V3(0, 0.3, 1))
        }
        return p
      }
      return (pose(0), pose(1))
    },
    idle("Waiting for the next set", lower: 0.3, stay: 0.02, lift: 0.3) {
      let pose = { (t: Float) -> Pose in
        var p = stand(shift: -0.45)
        (p.head, p.look, p.fist) = (24, 14, 0.8)
        p.arm = .near(
          V3(0.9, 5, 3), elbow: V3(1, -0.6, 0), grip: V3(-1, 0.1, 0.1), palm: V3(0, -1, 0.1))
        (p.toe, p.ball) = (-16 * t, 0)
        p.other { ($0.arm, $0.fist, $0.toe) = (onHip, 0.4, 0) }
        return p
      }
      return (pose(0), pose(1))
    }.with(bottle(V3(4, Room.floor, 0.4)) + watch),
  ]

  // MARK: With tired muscles

  static let restful: [Move] = [
    idle("Meditating", lower: 2.6, stay: 0.5, lift: 2.6) {
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.hips = V3(0, -8.3, -0.2)
        p.rests = (Room.floor, on: ["hips", "thigh"])
        p.foot = V3(1.6, -7, 4.3)
        p.knee = V3(1, 0.4, 0.1)
        (p.out, p.toe, p.lean) = (64, 15, -6)
        (p.bend, p.head, p.shrug) = (5, 6 - 8 * t, 0.12 * t)
        p.fist = 0.3
        p.arm = .at(
          V3(3.6, -5.55, 2.4), elbow: V3(0.7, -0.4, -1), grip: V3(0.4, -0.15, 1),
          palm: V3(0, 1, 0.2))
        p.other { $0.foot = V3(0.9, -7, 3.1) }
        return p
      }
      return (pose(0), pose(1))
    }.with([Part(form: .box(V3(12, 0.08, 7)), at: V3(0, Room.floor - 0.02, 1.6), look: .frame)]),
    idle("Reading on its side", turn: 0.1, lower: 1.5, stay: 0.4, lift: 1.5) {
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        (p.roll, p.side, p.tilt) = (78, 34, 10)
        p.hips = V3(0, -7, 0)
        p.rests = (Room.floor, on: [""])
        p.leg = Leg(flex: 61 + 4 * t, out: 31 + 6 * t, turn: 30, knee: 100, ankle: 25)
        (p.arm, p.fist) = (onHip, 0.4)
        p.arm.hand = V3(3.05, 3.6, -0.1)
        p.other {
          $0.leg = Leg(flex: 6, out: -12, knee: 8, ankle: 25)
          $0.fist = 0.1
          $0.arm = .near(
            V3(1.75, 8.05, 0.6), elbow: V3(1, 0.3, 0), grip: V3(-0.6, 0.8, -0.1),
            palm: V3(-0.8, -0.6, 0))
        }
        return p
      }
      return (pose(0), pose(1))
    }.with(book(V3(-6.6, Room.floor, 4))),
    idle("Lying on its back", turn: 1.2, lower: 0.7, stay: 0.05, lift: 0.7) {
      let pose = { (t: Float) -> Pose in
        var p = Patterns.onBack(knees: true)
        (p.head, p.fist, p.arm) = (20, 0, Patterns.behindHead)
        p.foot = V3(1.1, -7.46, 4.6)
        p.other { $0.leg = Leg(flex: 90, out: 2, turn: 55, knee: 88 - 12 * t, ankle: 10 + 16 * t) }
        return p
      }
      return (pose(0), pose(1))
    }.with([Room.mat(-9, 7)]),
    idle("Stretching and yawning", lower: 2, stay: 0.9, lift: 1.5) {
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        (p.foot, p.toe, p.ball) = Patterns.step(1.3, 0, tip: 30 * t)
        p.knee = V3(0.1, 0, 1)
        p.hips = V3(0, p.foot.y + 7.46 - 0.12, p.foot.z + 0.2)
        (p.bend, p.head, p.fist) = (-10 * t, 6 - 26 * t, 1)
        p.arm = .near(
          V3(2.2 + 1.6 * t, 7.1 + 3.4 * t, 1.5 - 1.5 * t), elbow: V3(1, 0.1, -0.2),
          grip: V3(-0.3 + 0.5 * t, 1, 0.1),
          palm: V3(-0.4, 0, 1))
        return p
      }
      return (pose(0), pose(1))
    },
    idle("Dozing off", lower: 3.4, stay: 0.25, lift: 0.45) {
      let pose = { (t: Float) -> Pose in
        var p = stand(wide: 1.35, dip: 0.5 * t)
        (p.lean, p.bend, p.head) = (8 * t, 16 * t, -4 + 38 * t)
        (p.side, p.tilt, p.shrug) = (5 * t, 14 * t, 0.1 - 0.2 * t)
        p.hips.z = -0.3 * t
        (p.arm, p.fist) = (.loose, 0.22)
        return p
      }
      return (pose(0), pose(1))
    }.with([], sleeps: true),
    idle("Scratching its head", lower: 0.3, stay: 0.02, lift: 0.3) {
      let pose = { (t: Float) -> Pose in
        var p = stand(shift: -0.45)
        (p.tilt, p.look, p.head, p.fist) = (-12, -16, -4, 0.35)
        p.arm = .near(
          V3(1.9, 8.75 + 0.35 * t, 0.2), elbow: V3(1, 0.1, 0.2), grip: V3(-0.8, 0.55, 0),
          palm: V3(-0.5, -1, 0))
        p.other { ($0.arm, $0.fist) = (onHip, 0.4) }
        return p
      }
      return (pose(0), pose(1))
    },
  ]

  /// Another one than last, which mostly suits how rested the muscles are.
  static func idle(rested: Double, after last: String? = nil) -> Move {
    let suits = Double.random(in: 0..<1) < 0.75
    // A surprise is only one when it is seldom, and never two in a row.
    let surprises = last.map(seldom.contains) != true && Int.random(in: 0..<8) == 0
    return ((rested > 0.6) == suits ? lively : restful)
      .filter { $0.name != last && seldom.contains($0.name) == surprises }.randomElement()!
  }

  private static func idle(
    _ name: String, turn: Float = 0.35, lower: Double, stay: Double = 0, lift: Double = 0,
    loops: Bool = false, _ poses: () -> (Pose, Pose)
  ) -> Move {
    let (from, to) = poses()
    var move = Move(name: name, from: from, to: to, main: [], helps: [], turn: turn)
    (move.lower, move.stay, move.lift, move.loops) = (lower, stay, lift, loops)
    return move
  }
  private func with(_ parts: [Part], sleeps: Bool = false) -> Move {
    var move = self
    (move.parts, move.sleeps) = (parts, sleeps)
    return move
  }

  // MARK: What is around it

  /// Along the floor, from left to right.
  private static func dumbbell(_ at: V3) -> [Part] {
    let at = V3(at.x, Room.floor + 0.55, at.z)
    return [Part(form: .roll(0.15, 1.6), at: at, look: .steel)]
      + [-0.75, 0.75].map {
        Part(form: .wheel(0.55, 0.6), at: at + V3($0, 0, 0), look: .dark, rests: true)
      }
  }
  /// Round and upright.
  private static func post(_ radius: Float, _ at: V3, _ high: Float, _ look: Part.Look) -> Part {
    Part(form: .stick(radius, to: .room, at + V3(0, high, 0)), at: at, look: look)
  }
  private static func bottle(_ at: V3) -> [Part] {
    [post(0.42, at, 1.7, .white), post(0.24, at + V3(0, 1.7, 0), 0.35, .yellow)]
  }
  private static func boombox(_ at: V3) -> [Part] {
    let front = { (x: Float, y: Float, radius: Float, look: Part.Look) in
      Part(
        form: .stick(radius, to: .room, at + V3(x, y, 0.66)), at: at + V3(x, y, 0.5), look: look)
    }
    return [
      Part(form: .box(V3(3.8, 2, 1.1)), at: at + V3(0, 1, 0), look: .frame),
      front(-1.15, 0.9, 0.62, .white), front(1.15, 0.9, 0.62, .white),
      front(0, 1.35, 0.24, .yellow),
      Part(form: .roll(0.12, 2.8), at: at + V3(0, 2.5, 0), look: .steel),
    ] + [-1.25, 1.25].map { post(0.1, at + V3($0, 1.9, 0), 0.6, .steel) }
  }
  /// Open on the floor.
  private static func book(_ at: V3) -> [Part] {
    [Part(form: .box(V3(3.3, 0.1, 2.4)), at: at + V3(0, 0.05, 0), look: .yellow)]
      + [-0.77, 0.77].map {
        Part(form: .box(V3(1.45, 0.16, 2.15)), at: at + V3($0, 0.18, 0), look: .white)
      }
  }
  /// Around the left wrist.
  private static let watch: [Part] = {
    let arm = V3(1.3296, -1.2653, 1.876)
    return [
      Part(
        form: .stick(0.37, to: .limb("foreL"), arm * 0.93), on: .limb("foreL"), at: arm * 0.83,
        look: .yellow, rests: true)
    ]
  }()

  /// On both feet, with the weight to one side.
  private static func stand(shift: Float = 0, wide: Float = 1.5, dip: Float = 0) -> Pose {
    var p = Pose()
    p.foot.x = wide
    p.hips = V3(shift, -0.12 - abs(shift) * 0.15 - dip, 0)
    return p
  }
  private static let onHip = Arm.near(
    V3(2.82, 2.35, 0), elbow: V3(1, 0, -0.45), grip: V3(-0.45, -0.2, 0.9), palm: V3(-1, -0.2, -0.3))
}
