import simd

/// Stretches and mobility drills on a chair, seated on the floor, standing, and over a roller.
extension Patterns {
  /// From one side to the other and back.
  private static func swayed(
    _ pose: (Float) -> Pose, _ main: [String], _ helps: [String] = [], turn: Float = 0.5,
    sides: [Side] = [Side(turn: 0), Side(turn: 1.2)], parts: [Part] = []
  ) -> Move {
    var m = eased(pose(-1), pose(1), main, helps, turn: turn, sides: sides, parts: parts)
    m.keys = [(0.5, pose(0))]
    m.stay = 0.6
    return m
  }
  /// Round in one direction, through four places.
  private static func round(
    _ poses: [Pose], seconds: Float, _ main: [String], _ helps: [String] = [], turn: Float = 0.7,
    sides: [Side] = [Side(turn: 0), Side(turn: 1.5)], parts: [Part] = []
  ) -> Move {
    var m = eased(poses[0], poses[2], main, helps, turn: turn, sides: sides, parts: parts)
    m.keys = [(0.5, poses[1])]
    m.back = [(0.5, poses[3])]
    (m.lower, m.lift) = (Double(seconds / 2), Double(seconds / 2))
    (m.stay, m.timed) = (0, true)
    return m
  }
  /// Straight from the shoulder in this direction, seen from the chest.
  private static func straight(_ to: V3, palm: V3, elbow: V3, long: Float = 5.2) -> Arm {
    let d = simd_normalize(to)
    return .near(V3(2, 5.8, 0) + d * long, elbow: elbow, grip: d, palm: palm)
  }
  /// A hand on the thigh of somebody on a chair.
  private static let onThigh = Arm.at(
    V3(1.75, -1.7, 2.7), elbow: V3(0.6, -0.4, -1), grip: V3(-0.15, -0.1, 1), palm: V3(0, -1, 0))
  private static func onChair(_ lean: Float = 0) -> Pose {
    var p = Room.sitting(lean)
    p.fist = 0
    p.arm = onThigh
    return p
  }
  /// On the floor with the legs out in front.
  private static func longSit(_ lean: Float = -4, out: Float = 6) -> Pose {
    var p = Pose()
    p.lean = lean
    p.hips = V3(0, -8.3, 0)
    p.rests = (Room.floor, on: ["hips", "thigh", "shin"])
    p.leg = Leg(flex: 88 + lean, out: out, knee: 5, ankle: 5)
    p.fist = 0
    return p
  }
  private static func flat(_ x: Float, _ z: Float, back: Bool = false) -> Arm {
    .at(
      V3(x, Room.floor + 0.36, z), elbow: V3(0.6, 0.3, -1), grip: V3(0.15, 0, back ? -1 : 1),
      palm: V3(0, -1, 0))
  }
  /// A wall in front, with its face here.
  private static func wall(_ z: Float) -> Part {
    Part(form: .box(V3(9, 19, 2.4)), at: V3(0, Room.floor + 9.5, z + 1.2), look: .frame)
  }
  private static func onWall(_ x: Float, _ y: Float, _ z: Float) -> Arm {
    .at(
      V3(x, y, z - 0.36), elbow: V3(0.5, -1, 0), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
  }
  /// A rail at the right hand to hold on to.
  private static let support: [Part] = [
    Part(
      form: .stick(Grip.radius, to: .room, V3(-4, 1.4, 3.2)), at: V3(-4, 1.4, -1.2), look: .steel),
    Room.beam(V3(-4, Room.low, 3), V3(-4, 1.4, 3), far: true),
    Room.beam(V3(-4, Room.low, -1), V3(-4, 1.4, -1), far: true),
    Room.beam(V3(-5.2, Room.low, 3), V3(-2.8, Room.low, 3), far: true),
    Room.beam(V3(-5.2, Room.low, -1), V3(-2.8, Room.low, -1), far: true),
  ]
  private static func supported(_ leg: Leg) -> Pose {
    var p = Pose()
    p.hips = V3(-0.7, -0.12, 0)
    p.leg = leg
    p.fist = 0
    p.arm = waist
    p.other {
      $0.leg = nil
      $0.foot = V3(1.2, -7.46, 0.1)
      $0.fist = 1
      $0.arm = .at(
        V3(4, 1.4, 1), elbow: V3(0.4, 0, -1), grip: V3(0.3, -0.5, 1), palm: V3(0, -1, -0.5),
        along: V3(0, 0, 1))
    }
    return p
  }

  // MARK: On a chair and seated on the floor

  static let seatedStretches: [String: Make] = [
    // The head to the side, down or round.
    "neck": { w in
      let way = w.one(of: ["down", "round"], or: "side")
      let pose = { (t: Float) -> Pose in
        var p = onChair()
        switch way {
        case "down":
          p.head = 42 * t
          p.bend = 6 * t
          p.arm = behindHead
        case "round": p.look = 62 * t
        default: p.tilt = 34 * t
        }
        return p
      }
      let sides = [Side(turn: way == "down" ? 1.5 : 0, close: ["neck", "head", "chest"])]
      if way == "down" {
        return eased(
          pose(0), pose(1), ["neck"], ["trapezius"], sides: sides, parts: Room.chair())
      }
      return swayed(pose, ["neck"], ["trapezius"], sides: sides, parts: Room.chair())
    },
    // One arm straight ahead, and the hand bends up or down.
    "wrist": { w in
      let down = w.one(of: ["down", "up"], or: "up") == "down"
      let pose = { (t: Float) -> Pose in
        var p = onChair()
        let a = 66 * t * .pi / 180
        let s: Float = down ? -1 : 1
        p.arm = .near(
          V3(1.9, 5.3, 5.1), elbow: V3(0.5, -1, 0), grip: V3(0, s * sin(a), cos(a)),
          palm: V3(0, -cos(a), s * sin(a)))
        p.other { $0.arm = onThigh }
        return p
      }
      return eased(
        pose(0), pose(1), ["forearm"], turn: 0.9,
        sides: [Side(turn: 1.5, close: ["foreL", "handL"]), Side(turn: 0.3)], parts: Room.chair())
    },
    // One foot off the floor, and the ankle turns.
    "ankle": { w in
      let pose = { (tip: Float, turn: Float) -> Pose in
        var p = onChair()
        p.leg = Leg(flex: 84, out: 2, turn: turn, knee: 42, ankle: tip)
        p.other {
          $0.leg = nil
          $0.foot = V3(2, -7.46, 3.9)
        }
        return p
      }
      return round(
        [pose(-12, 0), pose(14, 9), pose(38, 0), pose(14, -9)], seconds: 3, ["calves"],
        ["tibialis"], turn: 0.9,
        sides: [Side(turn: 1.5, close: ["shinL", "footL", "toeL"]), Side(turn: 0.2)],
        parts: Room.chair())
    },
    // The shin swings in and out under a still thigh.
    "hiprotation": { w in
      let pose = { (t: Float) -> Pose in
        var p = onChair()
        p.leg = Leg(flex: 90, out: 6, turn: 30 * t, knee: 82, ankle: 5)
        p.arm = .at(
          V3(2.2, -3.4, -0.4), elbow: V3(0.6, 0, -1), grip: V3(-0.1, -1, 0.2), palm: V3(-1, 0, 0))
        p.other {
          $0.leg = nil
          $0.foot = V3(2.6, -7.46, 3.9)
        }
        return p
      }
      return swayed(pose, ["gluteal"], turn: 0.4, parts: Room.chair())
    },
    // The pelvis tips forward and back, on a chair or standing.
    "pelvis": { w in
      let up = w.has("standing")
      let pose = { (t: Float) -> Pose in
        var p = up ? Pose() : onChair()
        p.lean = 9 * t
        p.bend = -17 * t
        p.head = 5 * t
        if up {
          p.hips = V3(0, -0.35, -0.35 * t)
          p.arm = waist
          p.fist = 0
        }
        return p
      }
      return swayed(
        pose, ["abs", "lower-back"], turn: 1.2, sides: [Side(turn: 1.55), Side(turn: 0.3)],
        parts: up ? [] : Room.chair())
    },
    // The shoulder blades together, with the elbows drawn back.
    "blades": { w in
      let pose = { (t: Float) -> Pose in
        var p = onChair()
        p.reach = 0.5 - 0.5 * t
        p.bend = 5 - 9 * t
        p.arm = Arm(
          upper: V3(0.3, -1, 0.35 - 0.95 * t), fore: V3(0.05, 0.05, 1), elbow: V3(0.2, -0.4, -1),
          grip: V3(0, 0, 1), palm: V3(-1, 0, 0))
        return p
      }
      return eased(
        pose(0), pose(1), ["trapezius", "upper-back"], turn: 2.3,
        sides: [Side(turn: 3), Side(turn: 1.5)], parts: Room.chair())
    },
    // The hands behind the head, the chest up and the elbows back.
    "chest": { w in
      let pose = { (t: Float) -> Pose in
        var p = onChair()
        p.bend = 8 - 28 * t
        p.head = -10 * t
        p.arm = behindHead
        return p
      }
      return eased(
        pose(0), pose(1), ["upper-back", "chest"], turn: 1,
        sides: [Side(turn: 1.55), Side(turn: 0.2)],
        parts: Room.chair())
    },
    // One straight leg lifted off the floor and out to the side.
    "legout": { w in
      let pose = { (out: Float, flex: Float) -> Pose in
        var p = onChair(-4)
        p.leg = Leg(flex: flex, out: out, knee: 6, ankle: -8)
        p.other {
          $0.leg = nil
          $0.foot = V3(2, -7.46, 3.9)
        }
        p.arm = .at(
          V3(2.2, -3.4, -0.4), elbow: V3(0.6, 0, -1), grip: V3(-0.1, -1, 0.2), palm: V3(-1, 0, 0))
        p.right[0].arm = p.arm
        return p
      }
      return eased(
        pose(2, 80), pose(34, 82), ["hamstring"], ["quadriceps", "gluteal"], turn: 0.6,
        sides: [Side(turn: 0), Side(turn: 1.4)], parts: Room.chair())
    },
    // An ankle over the other knee, and the chest forward.
    "glute": { w in
      let pose = { (t: Float) -> Pose in
        var p = onChair(2 + 32 * t)
        p.hips.y -= 0.3
        p.foot = V3(-1.75, -1.75, 3.1)
        p.knee = V3(1, 0.15, 0.55)
        p.toe = -10
        p.other { $0.foot = V3(1.7, -7.46, 3.9) }
        p.arm = .at(
          V3(3.2, -0.4, 2.3), elbow: V3(1, 0.3, -0.5), grip: V3(-0.6, -0.2, 0.8),
          palm: V3(-0.1, -1, 0))
        p.right[0].arm = onThigh
        p.right[0].arm.hand = V3(3.15, -1.2, 1.6)
        return p
      }
      return eased(
        pose(0), pose(1), ["gluteal"], ["lower-back"], turn: 0.7,
        sides: [Side(turn: 1.5), Side(turn: 0)], parts: Room.chair())
    },
    // Forward over straight legs, both or one.
    "fold": { w in
      let one = w.has("one")
      let pose = { (t: Float) -> Pose in
        var p = longSit(-4 + 36 * t)
        p.bend = 4 + 22 * t
        p.head = -6
        p.arm = .at(
          V3(1.75, -6.1 - 0.15 * t, 3.6 + 3.2 * t), elbow: V3(1, 0.3, -0.3),
          grip: V3(-0.1, -0.1, 1), palm: V3(-0.1, -1, 0))
        if one {
          p.other {
            $0.leg = nil
            $0.foot = V3(0.55, -7.3, 3.9)
            $0.knee = V3(1, 0.25, 0.1)
            ($0.out, $0.toe) = (60, 10)
            $0.arm.hand!.x = 0.4 - 1.0 * t
            $0.arm.hand!.z = 3.1 + 3.7 * t
          }
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["hamstring"], ["lower-back", "calves"], turn: 1.1,
        sides: [Side(turn: 1.55), Side(turn: 0.4, tilt: 0.6)], parts: [Room.mat(-4, 10)])
    },
    // The legs wide apart, and the hands walk forward between them.
    "straddle": { w in
      let pose = { (t: Float) -> Pose in
        var p = longSit(24 + 15 * t, out: 40)
        p.leg!.flex += 2
        p.rests = (Room.floor, on: ["hips", "thigh", "shin", "foot", "toe"])
        p.bend = 10 + 16 * t
        p.head = -8
        p.arm = flat(0.8, 3.2 + 3.2 * t)
        p.arm.elbow = V3(0.9, 0.6, -0.4)
        p.fist = -1
        return p
      }
      return eased(
        pose(0), pose(1), ["adductors", "hamstring"], ["lower-back"], turn: 0.7,
        sides: [Side(turn: 0, tilt: 0.4), Side(turn: 1.5)],
        parts: [Part(form: .box(V3(16, 0.08, 14)), at: V3(0, Room.floor - 0.02, 3))])
    },
    // The soles together, bent forward or with one arm over to the side.
    "butterfly": { w in
      let side = w.has("side")
      let pose = { (t: Float) -> Pose in
        var p = longSit(side ? 0 : -2 + 3 * t)
        p.rests = (Room.floor, on: ["hips", "thigh"])
        p.leg = nil
        p.foot = V3(0.95, -7.1, 4.4)
        p.knee = V3(1, 0.3, 0.1)
        (p.out, p.toe) = (45, 10)
        p.arm = behindHead
        if side {
          p.side = -11 - 17 * t
          p.other {
            $0.fist = -1
            $0.arm = flat(4.9, 0.3)
            $0.arm.grip = V3(1, 0, 0.2)
          }
        } else {
          p.bend = 4 + 38 * t
          p.head = 14 * t
        }
        return p
      }
      return eased(
        pose(0), pose(1), side ? ["obliques", "abs"] : ["adductors", "lower-back"],
        ["upper-back"], turn: 0.5, sides: [Side(turn: 0), Side(turn: 1.5)],
        parts: [Part(form: .box(V3(12, 0.08, 10)), at: V3(0, Room.floor - 0.02, 1))])
    },
    // One foot over the other leg, and the chest turns towards the raised knee.
    "seattwist": { w in
      let pose = { (t: Float) -> Pose in
        var p = longSit(-20)
        p.twist = 48 * t
        p.look = 28 * t
        p.leg = nil
        p.foot = V3(-2.9, -7.4, 4)
        p.knee = V3(-0.4, 1, 0.2)
        p.arm = flat(2.2 - 0.6 * t, -1.85 - 1.1 * t, back: true)
        p.arm.grip = V3(0.35, 0, 1)
        p.fist = -1
        p.other {
          $0.leg = Leg(flex: 70, out: 12, knee: 4, ankle: 5)
          $0.arm = .at(
            V3(-0.1, -3.4, 2.6), elbow: V3(0.6, -0.3, 0.6), grip: V3(-0.3, -0.5, 0.8),
            palm: V3(1, 0, 0.3))
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["lower-back", "obliques"], ["gluteal", "upper-back"], turn: 0.7,
        sides: [Side(turn: 0.1), Side(turn: -1.3)], parts: [Room.mat(-6, 10)])
    },
    // The hands on the floor behind, and the hips slide forward away from them.
    "behind": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = -26 - 16 * t
        p.hips = V3(0, -8.3, 0.4 + 2.2 * t)
        p.rests = (Room.floor, on: ["hips", "thigh"])
        p.foot = V3(1.6, -7.46, 6)
        p.knee = V3(0.1, 1, 0.3)
        p.fist = -1
        p.head = 8
        p.arm = flat(1.9, -2.25, back: true)
        return p
      }
      return eased(
        pose(0), pose(1), ["chest", "deltoids"], ["biceps"], turn: 1.1,
        sides: [Side(turn: 1.55), Side(turn: 0.3)], parts: [Room.mat(-6, 9)])
    },
    // An elastic round the ball of the foot pulls the toes back.
    "calfpull": { w in
      let pose = { (t: Float) -> Pose in
        var p = longSit(-2)
        p.leg = Leg(flex: 86, out: 3, knee: 3, ankle: 26 - 40 * t)
        p.fist = 0.85
        p.arm = .at(
          V3(1, -2.4 + 0.1 * t, 2.7 - 0.7 * t), elbow: V3(0.8, -0.2, -1),
          grip: V3(-0.1, -0.2, 1),
          palm: V3(-1, 0, 0))
        p.other {
          $0.leg = nil
          $0.foot = V3(2.6, -7.46, 3.6)
          $0.knee = V3(1.3, 1, 0.3)
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["calves"], ["hamstring"], turn: 1.2,
        sides: [Side(turn: 1.55, close: ["shinL", "footL"]), Side(turn: 0.4)],
        parts: [
          Room.mat(-4, 10),
          Part(
            form: .stick(0.09, to: .joint("footL"), V3(0.55, 0.9, 0.6)), on: .hand, at: .zero,
            look: .band, pair: true),
        ])
    },
  ]

  // MARK: Standing

  static let standingStretches: [String: Make] = [
    // Both hands to the ceiling.
    "overhead": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.shrug = t
        p.bend = -5 * t
        p.fist = 0
        p.arm = .near(
          V3(0.42, 10.3 + 0.95 * t, 0.35 - 0.35 * t), elbow: V3(1, 0, 0.3), grip: V3(0, 1, 0),
          palm: V3(-1, 0, 0))
        return p
      }
      return eased(pose(0), pose(1), ["deltoids", "upper-back"], ["abs"], turn: 0.5)
    },
    // Straight arms swing up in front, or open wide.
    "armswing": { w in
      let open = w.has("open")
      let pose = { (degrees: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        let a = degrees * .pi / 180
        p.arm =
          open
          ? straight(V3(sin(a), 0, cos(a)), palm: V3(-cos(a), 0, sin(a)), elbow: V3(0, -1, 0))
          : straight(
            V3(0.06, -cos(a), sin(a)), palm: V3(-1, 0, 0), elbow: V3(0.2, -sin(a), -cos(a)))
        return p
      }
      var m =
        open
        ? eased(pose(-14), pose(102), ["chest"], ["deltoids"], turn: 0.6)
        : eased(pose(8), pose(178), ["upper-back", "deltoids"], turn: 1.1)
      m.keys = [0.25, 0.5, 0.75].map { ($0, pose(open ? -14 + 116 * $0 : 8 + 170 * $0)) }
      (m.lower, m.lift, m.stay) = (1.1, 1.1, 0.1)
      return m
    },
    // Small circles with the arms straight out to the sides.
    "armcircle": { w in
      let pose = { (y: Float, z: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.arm = straight(V3(1, y, z), palm: V3(y, -1, 0), elbow: V3(0, 0, -1))
        return p
      }
      return round(
        [pose(0.22, 0.05), pose(0, 0.27), pose(-0.22, 0.05), pose(0, -0.17)], seconds: 1.8,
        ["deltoids"], ["trapezius"])
    },
    // The hands turn round at the wrists.
    "wristcircle": { w in
      let pose = { (y: Float, z: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.arm = straight(V3(1, 0, 0.05), palm: V3(y, -1, 0), elbow: V3(0, 0, -1))
        p.arm.grip = V3(1, y, z)
        return p
      }
      return round(
        [pose(0.8, 0), pose(0, 0.5), pose(-0.8, 0), pose(0, -0.5)], seconds: 1.8, ["forearm"],
        sides: [Side(turn: 0.4, close: ["foreL", "handL"]), Side(turn: 1.5)])
    },
    // The fingertips on the shoulders while the elbows go round.
    "elbowcircle": { w in
      let pose = { (y: Float, z: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.arm = .near(
          V3(2.25, 6.7, 1.65), elbow: V3(1, y, z), grip: V3(-0.6, 0.2, -0.75),
          palm: V3(0, -1, -0.2))
        return p
      }
      return round(
        [pose(0.4, 0), pose(0, 0.4), pose(-0.4, 0), pose(0, -0.35)], seconds: 2.4, ["deltoids"],
        ["trapezius", "upper-back"])
    },
    // The shoulders up, or round.
    "shoulders": { w in
      let circle = w.has("round")
      let pose = { (up: Float, ahead: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.arm = .loose
        (p.shrug, p.reach) = (up, ahead)
        return p
      }
      let sides = [Side(turn: 0.1, close: Side.arms), Side(turn: 1.5, close: Side.arms)]
      if circle {
        return round(
          [pose(0, 0.3), pose(0.35, 0.8), pose(0.65, 0.3), pose(0.35, 0)], seconds: 2.4,
          ["trapezius", "deltoids"], sides: sides)
      }
      return eased(pose(0, 0), pose(0.65, 0), ["trapezius"], ["deltoids"], sides: sides)
    },
    // One hand down the back, and the other pulls the elbow.
    "triceps": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.head = 4
        p.arm = Arm(
          upper: V3(0.02 - 0.06 * t, 1, 0.15 - 0.15 * t), fore: V3(-0.35, -1, -0.95),
          elbow: V3(0.1, 1, 0.3), grip: V3(-0.25, -1, -0.1), palm: V3(0, 0, 1))
        p.other {
          $0.fist = 0
          $0.arm = .near(
            V3(-1.1, 10.2, -0.5 - 0.6 * t), elbow: V3(0.6, 1, -0.4), grip: V3(-1, 0, 0.2),
            palm: V3(-0.2, -0.6, 1))
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["triceps"], ["upper-back"], turn: 2.6,
        sides: [Side(turn: 0.4), Side(turn: 1.6)])
    },
    // One straight arm across the chest, held by the other.
    "cross": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.reach = 0.6 * t
        let d = simd_normalize(V3(-0.5 - 0.22 * t, -0.03, 0.86 - 0.12 * t))
        p.arm = straight(d, palm: V3(-d.z, 0, d.x), elbow: V3(0, -1, 0))
        let at = V3(2, 5.8, 0) + d * 3.25
        p.other {
          $0.reach = 0
          $0.fist = 0.3
          $0.arm = .near(
            V3(-at.x + 0.8, at.y - 0.5, at.z + 2.2), elbow: V3(0.7, -1, 0.6),
            grip: V3(-0.5, 0.85, 0), palm: V3(0, 0, -1))
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["deltoids"], ["triceps", "upper-back"], turn: 0.4,
        sides: [Side(turn: 0), Side(turn: -1.1)])
    },
    // The hands clasped behind the back and lifted.
    "clasp": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.bend = -6 * t
        p.arm = .near(
          V3(0.55, 1.5 + 0.8 * t, -2.35 - 0.95 * t), elbow: V3(1, 0.2, -0.4),
          grip: V3(-0.1, -1, -0.35), palm: V3(-1, 0, 0))
        return p
      }
      return eased(
        pose(0), pose(1), ["biceps", "chest"], ["deltoids"], turn: 1.9,
        sides: [Side(turn: 1.5), Side(turn: 2.8)])
    },
    // The hands on the lower back, and the elbows towards each other.
    "elbowsback": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.bend = -7 * t
        p.arm = .near(
          V3(1.45, 2.4, -1.95), elbow: V3(1 - 0.5 * t, 0, -0.3 - 0.8 * t), grip: V3(-0.25, -1, 0.1),
          palm: V3(0, 0, 1))
        return p
      }
      return eased(
        pose(0), pose(1), ["chest"], ["deltoids", "upper-back"], turn: 2.2,
        sides: [Side(turn: 1.5), Side(turn: 3)])
    },
    // The hands clasped far in front, and the upper back rounded.
    "round": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.fist = 0
        p.reach = t
        p.bend = 20 * t
        p.head = 12 * t
        p.arm = .near(
          V3(0.45, 5.6, 4.5 + 0.55 * t), elbow: V3(1, -0.3, 0), grip: V3(0, 0, 1),
          palm: V3(-1, 0, 0))
        return p
      }
      return eased(
        pose(0), pose(1), ["upper-back"], ["trapezius"], turn: 2.2,
        sides: [Side(turn: 1.5), Side(turn: 3)])
    },
    // Over to one side, standing or on a chair.
    "side": { w in
      let chair = w.has("chair")
      let plain = w.has("plain")
      let pose = { (t: Float) -> Pose in
        var p = chair ? onChair() : Pose()
        p.side = -28 * t
        p.fist = 0
        if !chair { p.foot.x = 2.1 }
        let beside = Arm(
          upper: V3(0.5, -1, 0), fore: V3(0.38, -1, 0.15), grip: V3(0.1, -1, 0.1))
        p.arm = plain ? beside : behindHead
        p.other { $0.arm = chair ? onThigh : (plain ? beside : waist) }
        return p
      }
      return eased(
        pose(0), pose(1), ["obliques", "abs"], ["upper-back"], turn: 0.3,
        sides: [Side(turn: 0), Side(turn: 2.8)], parts: chair ? Room.chair() : [])
    },
    // The chest from side to side over still hips.
    "turn": { w in
      let (chair, ball, ahead) = (w.has("chair"), w.has("ball"), w.has("ahead"))
      let pose = { (t: Float) -> Pose in
        var p = chair ? onChair() : Pose()
        p.twist = 46 * t
        p.look = 10 * t
        p.fist = ball ? 0.3 : 0
        p.arm =
          ball
          ? .near(V3(1.75, 4.9, 4), elbow: V3(1, -0.6, 0), grip: V3(0, 0, 1), palm: V3(-1, 0, 0))
          : ahead
            ? straight(V3(0, -0.05, 1), palm: V3(-1, 0, 0), elbow: V3(0.3, -1, 0))
            : chair ? behindHead : waist
        return p
      }
      var m = swayed(
        pose, ["obliques", "upper-back"], ["lower-back"], parts: chair ? Room.chair() : [])
      if ball { m.kit = .ball }
      return m
    },
    // Down towards the toes with straight legs, or rolled down slowly with a weight.
    "toes": { w in
      let rolled = w.has("rolled")
      let kit = kit(w.one(of: ["barbell", "dumbbells", "bell"], or: ""))
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = (kit == .bell ? 46 : rolled ? 62 : 84) * t
        p.bend = (rolled ? 44 : 26) * t
        p.head = 16 * t
        p.hips = V3(0, -0.12 - 0.45 * t, -0.95 * t)
        p.fist = kit == .none ? 0 : 1
        let x: Float =
          kit == .bell ? -0.42 : (kit == .dumbbells ? 0.24 : kit == .none ? 0.16 - 0.14 * t : 0.1)
        let ahead = kit == .bell ? 0.75 - 0.5 * t : 0.42 - 0.34 * t
        p.arm = Arm(
          upper: V3(x, -1, ahead), fore: V3(x, -1, ahead), elbow: V3(0.6, 0, -1),
          grip: V3(x, -1, 0.1), palm: V3(0, 0, -1))
        return p
      }
      var m = eased(
        pose(0), pose(1), rolled ? ["lower-back"] : ["hamstring"], ["hamstring", "lower-back"],
        turn: 1.9)
      m.kit = kit
      m.keys = [0.25, 0.5, 0.75].map { ($0, pose($0)) }
      return m
    },
    // One foot on a bench behind.
    "quadstand": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = 4 - 8 * t
        p.hips = V3(0, -0.45, 0.2 + 0.5 * t)
        p.arm = waist
        p.fist = 0
        p.foot = V3(1.2, -3.92, -4.1)
        p.knee = V3(0.05, -1, 0.6)
        p.toe = 172
        p.other {
          $0.foot = V3(1.1, -7.46, 0.7)
          $0.knee = V3(0.25, 0, 1)
          $0.toe = 0
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["quadriceps"], ["abs"], turn: 1.2,
        sides: [Side(turn: 1.55), Side(turn: 2.4)],
        parts: [Room.box(V3(5, 3.85, 3), V3(0, 0, -5.9))])
    },
    // One heel on a box at hip height, and the chest forward.
    "hamstand": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = 2 + 24 * t
        p.bend = 10 * t
        p.hips = V3(0, -0.14, -0.5 * t)
        p.arm = waist
        p.arm.hand!.y += 0.45
        p.fist = 0
        p.leg = Leg(flex: 78 + 24 * t, out: 2, knee: 5, ankle: -6)
        p.other {
          $0.leg = nil
          $0.foot = V3(1.2, -7.46, 0.1)
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["hamstring"], ["calves", "gluteal"], turn: 1.2,
        sides: [Side(turn: 1.55), Side(turn: 0.5)],
        parts: [Room.box(V3(4, 5.85, 3), V3(0, 0, 8.6))])
    },
    // The hands or the forearms on a wall, one leg behind with the heel down.
    "calfwall": { w in
      let bent = w.has("bent")
      let elbows = w.has("elbows")
      let face: Float = elbows ? 4.2 : 5.6
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = bent ? 4 : 12 + 4 * t
        p.hips = bent ? V3(0, -1 - 0.5 * t, 0 + 0.7 * t) : V3(0, -0.85 - 0.3 * t, -0.9 + 0.8 * t)
        p.foot = V3(1.3, -7.46, bent ? -1.9 : -4)
        p.knee = V3(0.05, 0, 1)
        p.fist = -1
        p.arm = onWall(1.7, 5.6, face)
        if elbows {
          p.fist = 0
          p.arm = onWall(1.7, 7.6, face - 0.8)
        }
        p.other {
          $0.foot = V3(1.3, -7.46, 1.6)
          $0.knee = V3(0.05, 0.2, 1)
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["calves"], turn: 1.3,
        sides: [Side(turn: 1.55), Side(turn: 1.55, close: ["shinL", "footL", "toeL"])],
        parts: [wall(face)])
    },
    // The front knee to the wall with the heel down.
    "kneewall": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = 10
        p.hips = V3(0, -1.7 - 0.35 * t, -0.6 + 1.5 * t)
        p.foot = V3(1.3, -7.46, 1.7)
        p.knee = V3(0.05, 0.2, 1)
        p.fist = -1
        p.arm = onWall(1.8, 4.2, 5.2)
        p.other {
          ($0.foot, $0.toe, $0.ball) = step(1.3, -4.2, tip: 34)
          $0.knee = V3(0.05, 0, 1)
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["calves"], ["tibialis"], turn: 1.3,
        sides: [Side(turn: 1.55), Side(turn: 1.55, close: ["shinL", "footL", "toeL"])],
        parts: [wall(5.2)])
    },
    // The heels sink below the edge of a step.
    "calfstep": { w in
      let pose = { (tip: Float) -> Pose in
        var p = Pose()
        (p.foot, p.toe, p.ball) = step(1.3, 0, tip: tip, y: 1.1)
        p.hips = V3(0, p.foot.y + 7.36, p.foot.z + 0.5)
        p.arm = waist
        p.fist = 0
        return p
      }
      return eased(
        pose(0), pose(-20), ["calves"], turn: 2.3,
        sides: [
          Side(turn: 1.55, close: ["shinL", "footL", "toeL"]),
          Side(turn: 2.8, close: ["shinL", "shinR", "footL", "footR"]),
        ], parts: [Room.box(V3(5.4, 1.1, 2), V3(0, 0, 1.75))])
    },
    // A straight leg swings forward and back, or from side to side.
    "legswing": { w in
      let side = w.has("side")
      let pose = { (t: Float) -> Pose in
        var p = supported(
          side
            ? Leg(flex: 26 - 17 * t, out: 13 + 22 * t, knee: 6, ankle: 10)
            : Leg(
              flex: 18 + 40 * t + 14 * (1 - t * t), out: 2, knee: 18 + 42 * (1 - t * t),
              ankle: -10))
        if !side { p.lean = -3 - 3 * t }
        return p
      }
      var m = swayed(
        pose, side ? ["adductors", "gluteal"] : ["hamstring", "quadriceps"], ["gluteal"],
        turn: 1, sides: [Side(turn: side ? 0 : 1.55), Side(turn: 0.5)], parts: support)
      if !side { m.keys = [(0.25, pose(-0.5)), (0.5, pose(0)), (0.75, pose(0.5))] }
      (m.lower, m.lift, m.stay) = (0.9, 0.9, 0)
      return m
    },
    // One raised knee in a big circle.
    "kneeround": { w in
      let pose = { (flex: Float, out: Float) -> Pose in
        supported(Leg(flex: flex, out: out, knee: 88, ankle: 20))
      }
      return round(
        [pose(86, 0), pose(74, 42), pose(16, 30), pose(40, 4)], seconds: 3.6,
        ["gluteal", "adductors"], ["abs"], turn: 0.6, parts: support)
    },
    // One hand on a wall at the side while the body turns away.
    "wallchest": { w in
      let bent = w.has("bent")
      let face: Float = bent ? 4.3 : 6.7
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.yaw = -34 * t
        p.look = -8 * t
        p.foot.z = 0.1
        p.arm = .at(
          V3(face - (bent ? 0.6 : 0.36), bent ? 8 : 5.6, -1.2), elbow: V3(0, -1, -0.3),
          grip: bent ? V3(0, 1, 0) : V3(0, 0, -1), palm: V3(1, 0, 0))
        p.fist = bent ? 0 : -1
        p.other {
          $0.arm = .loose
          $0.fist = 0
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["chest", "deltoids"], ["biceps"], turn: -0.5,
        sides: [Side(turn: 0), Side(turn: -1.4)],
        parts: [
          Part(
            form: .box(V3(2.4, 19, 5)), at: V3(face + 1.2, Room.floor + 9.5, -2), look: .frame)
        ])
    },
    // The hands high on a wall, and the chest sinks.
    "wallflex": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = 30 + 20 * t
        p.bend = -8 * t
        p.head = 4
        p.hips = V3(0, -0.4 - 0.15 * t, -1.1 - 0.6 * t)
        p.fist = -1
        p.arm = onWall(1.8, 6.25, 6.1)
        return p
      }
      return eased(
        pose(0), pose(1), ["upper-back", "chest"], ["triceps", "deltoids"], turn: 1.3,
        sides: [Side(turn: 1.55), Side(turn: 2.5)], parts: [wall(6.1)])
    },
    // On one leg with the other knee pulled to the chest.
    "kneehug": { w in
      let pose = { (flex: Float, knee: Float) -> Pose in
        let leg = Leg(flex: flex, out: 2, knee: knee, ankle: 20)
        var p = Pose()
        p.hips = V3(-0.6, -0.12, 0)
        p.leg = leg
        p.fist = 0.3
        p.reach = 1
        p.arm = holding(leg, shin: 0.7, x: 0.75)
        p.other {
          $0.leg = nil
          $0.foot = V3(1.2, -7.46, 0.1)
          $0.arm = holding(leg, shin: 0.7, x: -1.3)
        }
        return p
      }
      return eased(
        pose(122, 132), pose(133, 145), ["gluteal"], ["hamstring"], turn: 1,
        sides: [Side(turn: 1.55), Side(turn: 0.2)])
    },
    // Still on one leg, or reaching out with the free foot.
    "balance": { w in
      let reach = w.has("reach")
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.hips = V3(-0.7, reach ? -0.12 - 1.2 * t : -0.2, reach ? -0.6 * t : 0)
        p.lean = reach ? 16 * t : 0
        p.leg =
          reach
          ? Leg(flex: 26 + 34 * t, out: 4, knee: 36 - 28 * t, ankle: 5 * t)
          : Leg(flex: 40 + 28 * t, out: 4, knee: 62 + 20 * t, ankle: 20)
        p.fist = 0
        p.arm = Arm(
          upper: V3(0.9, -0.55, 0.1), fore: V3(0.9, -0.3, 0.3), elbow: V3(0, 0, -1),
          grip: V3(0.9, -0.2, 0.3), palm: V3(0, -1, 0))
        p.other {
          $0.leg = nil
          $0.foot = V3(1.2, -7.46, 0.1)
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["gluteal", "quadriceps"], ["calves"], turn: 0.7,
        sides: [Side(turn: 0), Side(turn: 1.5)])
    },
    // One heel ahead, and the hands sweep along the floor past it.
    "sweep": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = 8 + 66 * t
        p.bend = 10 * t
        p.hips = V3(0, -0.4 - 0.5 * t, -0.2 - 1.2 * t)
        p.foot = V3(1.2, -7.2, 1.9)
        p.toe = -18
        p.fist = 0
        p.arm = Arm(
          upper: V3(0.3, -1, -0.35 + 0.5 * t), fore: V3(0.14, -1, -0.2 + 0.5 * t),
          elbow: V3(0.3, 0, -1), grip: V3(0, -1, 0.2), palm: V3(-1, 0, 0))
        p.other {
          $0.foot = V3(1.2, -7.46, -0.4)
          $0.toe = 0
          $0.knee = V3(0.1, 0, 1)
        }
        return p
      }
      return eased(
        pose(0), pose(1), ["hamstring"], ["gluteal", "calves"], turn: 1.2,
        sides: [Side(turn: 1.55), Side(turn: 0.5)])
    },
    // The hands at the toes, from straight legs down into a deep squat.
    "squatstand": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = 98 - 42 * t
        p.bend = 28 - 16 * t
        p.head = 4 - 14 * t
        p.hips = V3(0, -0.9 - 4.45 * t, -1.2 - 0.5 * t)
        p.foot = V3(2.1, -7.46, 0)
        p.knee = V3(0.6, 0, 1)
        p.out = 12
        p.fist = 0.3
        p.arm = .at(
          V3(0.4, -6.3, 2.5), elbow: V3(0.2, 0.4, -1), grip: V3(0.15, -1, 0.5),
          palm: V3(0, -0.4, -1))
        return p
      }
      return eased(
        pose(0), pose(1), ["hamstring", "adductors"], ["gluteal"], turn: 1.1,
        sides: [Side(turn: 1.55), Side(turn: 0.3)])
    },
    // Low in a squat, one arm opens to the sky.
    "skyreach": { w in
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.lean = 54
        p.head = -8
        p.hips = V3(0, -5.3, -1.6)
        p.foot = V3(2.2, -7.46, 0)
        p.knee = V3(0.6, 0, 1)
        p.out = 16
        p.twist = 50 * t
        p.look = 25 * t
        p.fist = 0
        let a = (20 + 76 * t) * .pi / 180
        p.arm = straight(
          V3(sin(a), 0, cos(a)), palm: V3(-cos(a), 0, sin(a)), elbow: V3(cos(a), -0.4, -sin(a)))
        p.other {
          $0.fist = 0
          $0.arm = .at(
            V3(0.55, -6.2, 2.5), elbow: V3(0.2, 0.4, -1), grip: V3(0.3, -1, 0.3),
            palm: V3(-0.2, -0.3, -1))
        }
        return p
      }
      var m = eased(
        pose(0), pose(1), ["upper-back", "obliques"], ["chest", "adductors"], turn: 0.6,
        sides: [Side(turn: 0), Side(turn: 1.4)])
      m.keys = [0.25, 0.5, 0.75].map { ($0, pose($0)) }
      return m
    },
    // A step back into a lunge, and the chest turns over the front leg.
    "lungeturn": { w in
      guard var m = move("lunge reverse") else { return nil }
      let arms = { (p: inout Pose) in
        p.arm = waist
        p.fist = 0
        if !p.right.isEmpty {
          p.right[0].arm = waist
          p.right[0].fist = 0
        }
      }
      arms(&m.from)
      arms(&m.to)
      for i in m.keys.indices { arms(&m.keys[i].1) }
      for i in m.back.indices { arms(&m.back[i].1) }
      m.to.twist = 38
      m.to.look = 10
      m.main = ["obliques", "lower-back"]
      m.helps = ["quadriceps", "gluteal"]
      return m
    },
    // A short stance, both knees bent, the back heel up or down.
    "stagger": { w in
      let heel = w.has("heel")
      let pose = { (t: Float) -> Pose in
        var p = Pose()
        p.hips = V3(0, -0.3 - (heel ? 1.1 : 0.7) * t, -0.6 + 0.9 * t)
        p.lean = heel ? 4 : 2 - 6 * t
        p.arm = waist
        p.fist = 0
        p.knee = V3(0.05, 0, 1)
        if heel {
          p.foot = V3(1.3, -7.46, -1.9)
        } else {
          (p.foot, p.toe, p.ball) = step(1.3, -2.2, tip: 26 * t)
        }
        p.other {
          $0.foot = V3(1.3, -7.46, 1.5)
          ($0.toe, $0.ball) = (0, 0)
        }
        return p
      }
      return eased(
        pose(0), pose(1), heel ? ["calves"] : ["quadriceps"], turn: 1.2,
        sides: [
          Side(turn: 1.55), heel ? Side(turn: 1.55, close: ["shinL", "footL"]) : Side(turn: 0.5),
        ])
    },
    // The heel slides towards the seat along the floor.
    "heelslide": { w in
      let pose = { (z: Float) -> Pose in
        var p = Patterns.onBack(knees: true)
        p.arm = beside
        p.fist = 0
        p.foot = V3(1.4, -7.46, z)
        p.toe = 0
        p.other { $0.leg = nil }
        p.right[0].foot = V3(1.5, -7.46, 5.2)
        return p
      }
      return eased(
        pose(7), pose(3.4), ["quadriceps", "hamstring"], turn: 1.1, parts: [Room.mat(-10, 10)])
    },
  ]

  // MARK: Over a roller

  private static let roller: Float = 1.5
  private static func roll(_ z: Float) -> Part {
    Part(form: .roll(roller / 2, 5), at: V3(0, Room.floor + roller / 2, z), look: .frame)
  }

  static let rolled: [String: Make] = [
    "roll": { w in
      let part = w.first()
      let top = Room.floor + roller
      let mat = Room.mat(-9, 10)
      switch part {
      case "calves", "hamstrings":
        let calves = part == "calves"
        let pose = { (z: Float) -> Pose in
          var p = Pose()
          p.lean = -57
          p.bend = 4
          p.head = 12
          p.hips = V3(0, -6.6, z)
          p.rests = (top, on: [calves ? "shin" : "thigh"])
          p.leg = Leg(flex: 33, out: 4, knee: 4, ankle: 25)
          p.fist = -1
          p.arm = flat(2, calves ? -3.9 : -3.6, back: true)
          p.arm.grip = V3(0.35, 0, 1)
          return p
        }
        return eased(
          pose(-0.9), pose(0.5), [calves ? "calves" : "hamstring"], turn: 1.1,
          sides: [Side(turn: 1.55), Side(turn: 0.4, tilt: 0.5)],
          parts: [mat, roll(calves ? 5.8 : 2.4)])
      case "glutes":
        let pose = { (z: Float) -> Pose in
          var p = Pose()
          p.lean = -50
          p.head = 10
          p.hips = V3(0, -6, z)
          p.rests = (top, on: ["hips"])
          p.foot = V3(1.6, -7.46, 4.6)
          p.knee = V3(0.1, 1, 0.4)
          p.fist = -1
          p.arm = flat(2, -3.6, back: true)
          p.arm.grip = V3(0.35, 0, 1)
          return p
        }
        return eased(
          pose(-0.5), pose(0.6), ["gluteal"], turn: 1.1,
          sides: [Side(turn: 1.55), Side(turn: 0.4)], parts: [mat, roll(-1.15)])
      case "quads":
        let pose = { (z: Float) -> Pose in
          var p = Pose()
          p.lean = 84
          p.head = -12
          p.bend = -10
          p.hips = V3(0, -6.4, z)
          p.rests = (top, on: ["thigh"])
          p.leg = Leg(flex: -4, out: 3, knee: 8, ankle: 40)
          p.fist = 0
          p.arm = .at(
            V3(1.7, Room.floor + 0.5, 6.6), elbow: V3(0.3, -1, -1), grip: V3(0, 0, 1),
            palm: V3(-0.6, -1, 0))
          return p
        }
        return eased(
          pose(-0.6), pose(0.6), ["quadriceps"], turn: 1.2,
          sides: [Side(turn: 1.55), Side(turn: 0.5)], parts: [mat, roll(-2.2)])
      case "upper", "lower":
        let upper = part == "upper"
        let pose = { (z: Float) -> Pose in
          var p = Pose()
          p.lean = upper ? -84 : -58
          p.head = 14
          p.bend = upper ? 0 : 14
          p.hips = V3(0, -6, z)
          p.rests = (top, on: [upper ? "chest" : "spine"])
          p.foot = V3(1.7, -7.46, 5)
          p.knee = V3(0.1, 1, 0.3)
          p.fist = 0
          p.arm = crossed
          return p
        }
        return eased(
          pose(-0.5), pose(0.6), [upper ? "upper-back" : "lower-back"], turn: 1.1,
          sides: [Side(turn: 1.55), Side(turn: 0.4, tilt: 0.5)],
          parts: [mat, roll(upper ? -4.4 : -2.2)])
      default: return nil
      }
    }
  ]
}
