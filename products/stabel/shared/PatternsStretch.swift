import simd

/// Stretches and mobility drills: slow, from a mild position into the full one and out again.
extension Patterns {
  static let stretches: [String: Make] = ["stretch": stretch]

  static func stretch(_ w: inout Words) -> Move? {
    let name = w.first()
    return
      (floorStretches[name] ?? kneelingStretches[name] ?? seatedStretches[name]
      ?? standingStretches[name] ?? rolled[name])?(&w)
  }

  /// There and back slowly, with a rest at the end of the movement.
  static func eased(
    _ from: Pose, _ to: Pose, _ main: [String], _ helps: [String] = [], turn: Float = 0.9,
    sides: [Side] = [Side(turn: 1.55), Side(turn: 0.4, tilt: 0.6)], parts: [Part] = []
  ) -> Move {
    var m = Move(
      name: "", from: from, to: to, main: main, helps: helps, turn: turn, lower: 2.4, lift: 2.4)
    (m.stay, m.more, m.parts) = (1.2, sides, parts)
    return m
  }

  // MARK: Arms

  /// Out to the sides, for somebody on their back or their front.
  static let spread = Arm(
    upper: V3(1, 0.02, 0.05), fore: V3(1, 0.02, 0), elbow: V3(0, 0, 1), grip: V3(1, 0, 0),
    palm: V3(0, 1, 0))
  /// The hands on the waist.
  static let waist = Arm.near(
    V3(2.4, 3.2, 0.1), elbow: V3(1, 0, -0.5), grip: V3(-0.35, -0.35, 0.87),
    palm: V3(-0.9, 0.25, -0.3))
  /// A hand on the shin or behind the thigh of the left leg, as the leg is bent from the hips.
  static func holding(_ leg: Leg, shin: Float? = nil, thigh: Float = 0, x: Float) -> Arm {
    let (a, b) = (leg.flex * .pi / 180, (leg.flex - leg.knee) * .pi / 180)
    let hip = V3(1.05, 0.95, 0)
    let (down, below) = (V3(0, -cos(a), sin(a)), V3(0, -cos(b), sin(b)))
    if let shin {
      let front = V3(0, sin(b), cos(b))
      let at = hip + down * Room.thigh + below * shin + front * 1.12
      return .near(
        at + V3(x, 0, 0), elbow: V3(x > 0 ? 1 : 0.7, -0.2, -0.3), grip: V3(-1, 0, 0.2),
        palm: -front)
    }
    let back = V3(0, -sin(a), -cos(a))
    return .near(
      hip + down * thigh + back * 1.35 + V3(x, 0, 0), elbow: V3(1, 0.5, -0.2),
      grip: V3(-1, 0, 0.3), palm: -back)
  }

  // MARK: On the floor

  static let floorStretches: [String: Make] = [
    // Knees to the chest, one or both.
    "knee": { w in
      let both = w.has("both")
      let pose = { (flex: Float, knee: Float) -> Pose in
        var p = Patterns.onBack(knees: false)
        p.rests = (Room.floor, on: [""])
        let leg = Leg(flex: flex, out: 2, knee: knee, ankle: 20)
        p.leg = leg
        p.fist = 0.3
        p.reach = 1
        p.arm = holding(leg, shin: both ? 0.7 : 1.2, x: both ? 0.6 : 0.9)
        if !both {
          p.other {
            $0.leg = Leg(flex: 2, out: 3, knee: 4, ankle: 20)
            // Written for the left side, so the other leg lies at −x.
            $0.arm = holding(leg, shin: 0.4, x: -1.45)
          }
        }
        return p
      }
      return eased(
        pose(122, 132), pose(133, 145), ["gluteal", "lower-back"], ["hamstring"],
        parts: [Room.mat(-10, 10)])
    },
    // One straight leg pulled towards the head.
    "hamstring": { w in
      let free = w.has("free")
      let pose = { (flex: Float, knee: Float) -> Pose in
        var p = Patterns.onBack(knees: false)
        p.rests = (Room.floor, on: [""])
        let leg = Leg(flex: flex, out: 1, knee: knee, ankle: 0)
        p.leg = leg
        p.fist = 0.3
        p.reach = 1
        p.arm = free ? beside : holding(leg, thigh: 2.85, x: 0.55)
        if free { p.fist = 0 }
        p.other {
          $0.leg = Leg(flex: 2, out: 3, knee: 4, ankle: 20)
          if !free { $0.arm = holding(leg, thigh: 3.05, x: -1.3) }
        }
        return p
      }
      return eased(
        free ? pose(20, 6) : pose(121, 34), free ? pose(88, 6) : pose(121, 20), ["hamstring"],
        ["calves"], parts: [Room.mat(-10, 10)])
    },
    // An ankle on the other knee.
    "figure": { w in
      let pose = { (up: Bool) -> Pose in
        var p = Patterns.onBack(knees: true)
        p.arm = beside
        p.fist = 0
        p.other {
          $0.foot = up ? V3(1.3, -3.7, 3.4) : V3(1.5, -7.46, 5.2)
          $0.toe = up ? -20 : 0
        }
        p.foot = up ? V3(-1.2, -3, -1.6) : V3(-1.1, -2.9, 1)
        p.knee = V3(1, 0.45, 0.3)
        p.toe = -60
        return p
      }
      return eased(
        pose(false), pose(true), ["gluteal"], ["lower-back"], turn: 0.7,
        sides: [Side(turn: 1.1, tilt: 0.45), Side(turn: 1.55)], parts: [Room.mat(-10, 7)])
    },
    // One leg across the body to the floor on the other side.
    "across": { w in
      let long = w.has("straight")
      let pose = { (down: Float) -> Pose in
        var p = Patterns.onBack(knees: false)
        p.rests = (Room.floor, on: [""])
        p.roll = 80 * down
        p.twist = 68 * down
        p.look = 25 * down
        p.arm = spread
        p.fist = 0
        p.leg =
          long
          ? Leg(flex: 10 + 88 * down, out: -19 * down, knee: 4, ankle: 10)
          : Leg(flex: 60 + 42 * down, out: -21 * down, knee: 80 + 6 * down, ankle: 20)
        p.other { $0.leg = Leg(flex: 2, out: 2 - 8 * down, knee: 4, ankle: 20) }
        return p
      }
      var m = eased(
        pose(0), pose(1), ["gluteal", "lower-back"], ["obliques"], turn: 0.5,
        sides: [Side(turn: 0.1, tilt: 0.7), Side(turn: -1.2, tilt: 0.4)],
        parts: [Part(form: .box(V3(12, 0.08, 20)), at: V3(0, Room.floor - 0.02, 0))])
      // The seat is round, so it rolls over it.
      m.keys = [(0.5, pose(0.5))]
      return m
    },
    // The soles together and the knees falling out.
    "open": { w in
      let pose = { (out: Float) -> Pose in
        var p = Patterns.onBack(knees: true)
        p.arm = spread
        p.fist = 0
        p.foot = V3(0.75, -7.3 + 0.25 * out, 3.6)
        p.knee = V3(0.3 + out * 1.4, 1 - out * 0.75, 0.2)
        p.toe = 10
        p.out = 20 * out
        return p
      }
      return eased(
        pose(0), pose(1), ["adductors"], turn: 0.5,
        sides: [Side(turn: 0.05, tilt: 0.5), Side(turn: 1.3)], parts: [Room.mat(-10, 6)])
    },
    // Both legs up and apart.
    "wide": { w in
      let pose = { (out: Float) -> Pose in
        var p = Patterns.onBack(knees: false)
        p.rests = (Room.floor, on: [""])
        p.arm = beside
        p.fist = 0
        p.leg = Leg(flex: 88, out: out, knee: 5, ankle: 10)
        return p
      }
      return eased(
        pose(6), pose(42), ["adductors"], ["hamstring"], turn: 0.5,
        sides: [Side(turn: 0.05), Side(turn: 0.8, tilt: 0.5)], parts: [Room.mat(-10, 4)])
    },
    // One straight leg out along the floor.
    "aside": { w in
      let pose = { (out: Float) -> Pose in
        var p = Patterns.onBack(knees: false)
        p.rests = (Room.floor, on: [""])
        p.arm = spread
        p.fist = 0
        p.leg = Leg(flex: 4, out: out, knee: 3, ankle: 5)
        p.other { $0.leg = Leg(flex: 1, out: 3, knee: 3, ankle: 20) }
        return p
      }
      return eased(
        pose(4), pose(48), ["adductors"], ["hamstring"], turn: 0.4,
        sides: [Side(turn: 0.05, tilt: 1), Side(turn: 1.2, tilt: 0.7)],
        parts: [Part(form: .box(V3(16, 0.08, 20)), at: V3(2, Room.floor - 0.02, 0))])
    },
    // The arms from the ceiling to the floor behind the head.
    "arms": { w in
      let pose = { (up: Float) -> Pose in
        var p = Patterns.onBack(knees: true)
        p.fist = 0
        let a = up * .pi / 180
        p.arm = Arm(
          upper: V3(0.08, sin(a), -cos(a)), fore: V3(0.02, sin(a), -cos(a)), elbow: V3(1, 0, 0),
          grip: V3(0, sin(a), -cos(a)), palm: V3(-1, 0, 0))
        return p
      }
      var m = eased(
        pose(28), pose(-1), ["upper-back"], ["deltoids", "chest"], parts: [Room.mat(-14, 6)])
      m.from = pose(88)
      return m
    },
    // On the front, the chest pressed up while the hips stay down.
    "cobra": { w in
      let pose = { (up: Float) -> Pose in
        var p = Pose()
        p.lean = 90 - 24 * up
        p.bend = -38 * up
        p.head = -8 - 14 * up
        p.hips = V3(0, -7.35, 0)
        p.rests = (Room.floor, on: ["hips", "thigh", "shin"])
        p.leg = Leg(flex: -24 * up, out: 4, knee: 3, ankle: 42)
        p.fist = -1
        p.arm = .at(
          V3(2.5, Room.floor + 0.36, 5.2 - 0.3 * up), elbow: V3(0.5, 0.6, -1), grip: V3(0, 0, 1),
          palm: V3(0, -1, 0))
        return p
      }
      return eased(
        pose(0.1), pose(1), ["abs", "lower-back"], turn: 1.1,
        sides: [Side(turn: 1.55), Side(turn: 0.5)], parts: [Room.mat(-10, 9)])
    },
    // On the front, one heel pulled to the seat.
    "quad": { w in
      let pose = { (knee: Float, lift: Float) -> Pose in
        var p = Pose()
        p.lean = 90
        p.hips = V3(0, -7.35, 0)
        p.rests = (Room.floor, on: [""])
        p.head = -6
        p.bend = -10 * lift
        p.leg = Leg(flex: -6 - 8 * lift, out: 2, knee: knee, ankle: 45)
        p.fist = 0
        p.arm = .near(
          V3(3.1, 1.6 + (knee - 144) * 0.04, -3.15 + (knee - 144) * 0.04), elbow: V3(1, 0, -0.6),
          grip: V3(-0.6, -0.5, -0.5), palm: V3(-0.5, 0.1, 0.8)
        )
        p.other {
          $0.leg = Leg(flex: 0, out: 3, knee: 3, ankle: 42)
          $0.fist = 0
          $0.arm = .near(
            V3(1.5, 8.2, 1.9), elbow: V3(1, 0.4, 0), grip: V3(-1, 0.1, 0), palm: V3(0, 0, 1))
        }
        return p
      }
      return eased(
        pose(145, 0), pose(149, w.has("lift") ? 1.6 : 0.3), ["quadriceps"], turn: 1.2,
        sides: [Side(turn: 1.9), Side(turn: 2.6, tilt: 0.5)], parts: [Room.mat(-10, 13)])
    },
    // The same on one side.
    "sidequad": { w in
      let pose = { (knee: Float, flex: Float) -> Pose in
        var p = onSide
        p.side = 0
        p.leg = Leg(flex: flex, out: 0, knee: knee, ankle: 45)
        p.fist = 0
        p.arm = .near(
          V3(3.1, 1.6 + (knee - 144) * 0.04, -3.15 + (knee - 144) * 0.04), elbow: V3(1, 0, -0.6),
          grip: V3(-0.6, -0.5, -0.5), palm: V3(-0.5, 0.1, 0.8)
        )
        p.other {
          $0.leg = Leg(flex: 18, out: 0, knee: 30, ankle: 20)
          $0.arm = underHead
          $0.fist = 0
        }
        return p
      }
      return eased(
        pose(145, 4), pose(150, -10), ["quadriceps"], turn: -1.2,
        sides: [Side(turn: 1.9), Side(turn: -1.55, tilt: 0.6)],
        parts: [Part(form: .box(V3(8, 0.08, 22)), at: V3(0, Room.floor - 0.02, 0))])
    },
    // On one side with bent knees, the upper arm opens like the cover of a book.
    "book": { w in
      let pose = { (open: Float) -> Pose in
        var p = onSide
        p.side = 0
        p.twist = 74 * open
        p.look = 25 * open
        p.leg = Leg(flex: 86, out: 0, knee: 86, ankle: 20)
        p.fist = 0
        let a = (-8 + 98 * open) * .pi / 180
        p.arm = .near(
          V3(2, 5.8, 0) + V3(sin(a), 0, cos(a)) * 5.2, elbow: V3(cos(a), -0.3, -sin(a)),
          grip: V3(sin(a), 0, cos(a)), palm: V3(-cos(a), 0, sin(a)))
        p.other {
          $0.leg = Leg(flex: 86, out: 0, knee: 86, ankle: 20)
          let b = 74 * open * .pi / 180
          $0.arm = .near(
            V3(2, 5.8, 0) + V3(sin(b), -0.1, cos(b)) * 5.2, elbow: V3(cos(b), 0, -sin(b)),
            grip: V3(sin(b), 0, cos(b)), palm: V3(-cos(b), 0, sin(b)))
        }
        return p
      }
      var m = eased(
        pose(0), pose(1), ["upper-back", "chest"], ["obliques"], turn: -1.1,
        sides: [Side(turn: -1.55, tilt: 0.8), Side(turn: 1.4)],
        parts: [Part(form: .box(V3(16, 0.08, 18)), at: V3(0, Room.floor - 0.02, -1))])
      m.keys = [0.2, 0.4, 0.6, 0.8].map { ($0, pose($0)) }
      return m
    },
  ]

  // MARK: On hands and knees

  static let kneelingStretches: [String: Make] = [
    // Back onto the heels, with the arms long.
    "child": { w in
      let wide = w.has("wide")
      let pose = { (back: Float) -> Pose in
        var p = allFours
        p.lean = 80 - 3 * back
        p.bend = 14 * back
        p.head = -14 + 14 * back
        p.hips = V3(0, -4.36 - 2.2 * back, 0.45 - 4 * back)
        p.foot = V3(wide ? 2 : 1.5, -7.67, -4.2)
        p.knee = V3(wide ? 1.1 : 0.35, -1, 0.2)
        p.arm.hand = V3(1.9, Room.floor + 0.36, 5.1)
        return p
      }
      return eased(
        pose(0), pose(1), wide ? ["adductors"] : ["lower-back", "upper-back"], ["gluteal"],
        turn: 1.1, sides: [Side(turn: 1.55), Side(turn: 0.5)], parts: [Room.mat(-8, 9)])
    },
    // A hand at the head, and the elbow turns up to the ceiling.
    "rotate": { w in
      let pose = { (t: Float) -> Pose in
        var p = allFours
        p.twist = -2 + 46 * t
        p.look = 20 * t
        p.arm = behindHead
        p.fist = 0
        p.other {
          $0.arm = allFours.arm
          $0.fist = -1
          $0.arm.hand!.x = 1.6
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["upper-back", "obliques"], ["deltoids"], turn: 0.7,
        sides: [Side(turn: 0.1), Side(turn: 1.4)], parts: [Room.mat(-8, 9)])
    },
    // One bent knee in a big circle.
    "hipcircle": { w in
      let pose = { (flex: Float, out: Float) -> Pose in
        var p = allFours
        p.leg = Leg(flex: flex, out: out, knee: 86, ankle: 60)
        p.other { $0.leg = Leg(flex: 80, out: 0, knee: 86, ankle: 60) }
        return p
      }
      var m = eased(
        pose(80, 0), pose(20, 40), ["gluteal"], ["lower-back", "obliques"], turn: 0.9,
        sides: [Side(turn: 2.4), Side(turn: 1.55)], parts: [Room.mat(-8, 9)])
      m.keys = [(0.45, pose(70, 48))]
      m.back = [(0.5, pose(40, 6))]
      (m.lower, m.lift, m.stay) = (2, 2, 0)
      return m
    },
    // The fingers point to the knees, and the weight goes back.
    "forearm": { w in
      let pose = { (t: Float) -> Pose in
        var p = allFours
        p.hips.z = 1.3 - 0.7 * t
        p.arm = .at(
          V3(1.9, Room.floor + 0.36, 4.9), elbow: V3(0.4, 0.1, -1), grip: V3(0.1, 0, -1),
          palm: V3(0, -1, 0))
        return p
      }
      return eased(
        pose(0), pose(1), ["forearm"], turn: 0.9, sides: [Side(turn: 1.55), Side(turn: 0.3)],
        parts: [Room.mat(-8, 9)])
    },
    // The elbows on a bench, and the chest sinks between them.
    "prayer": { w in
      let pose = { (t: Float) -> Pose in
        var p = allFours
        p.lean = 72 + 16 * t
        p.bend = -8 - 8 * t
        p.head = 12
        p.hips = V3(0, -4.4, 0.3 - 0.7 * t)
        p.fist = 0
        // The elbows stay where they are on the bench while the shoulders sink.
        let shoulder = point(p, V3(2.03, 5.83, 0.21))
        let rise: Float = -2.6 - shoulder.y
        let ahead = (2.83 * 2.83 - rise * rise).squareRoot()
        p.hips.z += 5.6 - (shoulder.z + ahead)
        p.arm = Arm(
          upper: V3(-0.02, rise, ahead), fore: V3(-0.14, 1, -0.4), elbow: V3(0.1, -1, 0.6),
          grip: V3(-0.14, 1, -0.4), palm: V3(-1, 0, 0))
        return p
      }
      return eased(
        pose(0), pose(1), ["upper-back"], ["triceps", "chest"], turn: 1.1,
        sides: [Side(turn: 1.55), Side(turn: 2.2)],
        parts: [Room.mat(-8, 4), Room.box(V3(9, 5.1, 2.6), V3(0, 0, 6))])
    },
    // Upright on the knees, leaning back to look at the ceiling.
    "camel": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose.kneeling(knee: V3(1.4, -7.55, 0), lean: 0)
        p.bend = -34 * t
        p.head = -8 - 22 * t
        p.lean = -12 * t
        let up = Pose.kneeling(knee: V3(1.4, -7.55, 0), lean: 0)
        p.hips = up.hips + V3(0, -0.05 * t, 0.9 * t)
        p.fist = 0
        p.arm = .near(
          V3(1.6, 2.2 + 1.7 * t, -2.2 - 0.2 * t), elbow: V3(0.9, 0, -1), grip: V3(-0.3, -1, 0.1),
          palm: V3(0, 0, 1))
        return p
      }
      return eased(
        pose(0), pose(1), ["quadriceps", "abs"], ["lower-back"], turn: 1.2,
        sides: [Side(turn: 1.55), Side(turn: 0.5)], parts: [Room.mat(-7, 4)])
    },
    // One knee down, and the hips forward over the other foot.
    "flexor": { w in
      let strap = w.has("arm")
      let pose = { (t: Float) -> Pose in
        var p = Pose.kneeling(knee: V3(1.2, -7.55, 0), lean: 0)
        let up = p.hips
        p.other { _ in }
        let a = (3 + 33 * t) * .pi / 180
        p.hips = up + V3(0, 0.05 - Room.thigh * (1 - cos(a)), Room.thigh * sin(a))
        p.lean = 2 - 4 * t
        p.foot = V3(1.4, -7.46, 4.6)
        p.knee = V3(0.12, 0.3, 1)
        p.toe = 0
        p.arm = waist
        p.fist = 0
        p.right[0].arm = waist
        p.right[0].fist = 0
        if strap {
          p.right[0].arm = Arm(
            upper: V3(0.1, 1, 0.05), fore: V3(-0.1, 1, 0), elbow: V3(1, 0, 0), grip: V3(0, 1, 0),
            palm: V3(-1, 0, 0))
          p.side = 8 * t
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["quadriceps", "gluteal"], ["abs"], turn: 1.1,
        sides: [Side(turn: 1.55), Side(turn: -1)], parts: [Room.mat(-7, 7)])
    },
    // A long low step, the back knee off or on the floor.
    "lunge": { w in
      let turning = w.has("turn")
      let hips = w.has("hips")
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        let up: Float = hips ? 1 - t : 0
        p.hips = V3(0, -4.75 + 2.35 * up - 0.3 * t, 0.9 - 1.6 * up)
        p.lean = 77 + 37 * up
        p.head = -14
        p.foot = V3(1.3, -7.46, 4.3)
        p.knee = V3(0.15, 0.4, 1)
        p.fist = -1
        p.reach = hips ? 1 : 0
        let hand = Arm.at(
          V3(hips ? 2.9 : 3.1, Room.floor + 0.36, 4.9 - 1.3 * up), elbow: V3(0.7, 0.4, -1),
          grip: V3(0, 0, 1),
          palm: V3(0, -1, 0))
        p.arm = hand
        p.other {
          let back = step(1.4, -6.3, tip: 62)
          ($0.foot, $0.toe, $0.ball) = back
          $0.knee = V3(0.05, -0.6, 1)
          $0.arm = hand
          $0.arm.hand!.x = turning ? 1.4 : 2.2
        }
        if turning {
          p.fist = 0
          p.twist = 56 * t
          p.look = 30 * t
          let a = (40 + 56 * t) * .pi / 180
          p.arm = .near(
            V3(2, 5.8, 0) + V3(sin(a), 0, cos(a)) * 5.2,
            elbow: V3(cos(a), -0.4, -sin(a)), grip: V3(sin(a), 0, cos(a)),
            palm: V3(-cos(a), 0, sin(a)))
        }
        return p
      }
      var m = eased(
        pose(0), pose(1), ["quadriceps", "gluteal"], ["hamstring", "adductors"], turn: 1.1,
        sides: [Side(turn: 1.55), Side(turn: 0.4)], parts: [Room.mat(-9, 8)])
      if turning { m.keys = [0.25, 0.5, 0.75].map { ($0, pose($0)) } }
      return m
    },
  ]
}
