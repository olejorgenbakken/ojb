import SceneKit
import simd

/// Where one arm is: on its way to a point, or along two directions.
struct Arm {
  var hand: V3?  // the middle of what it holds, in the room
  var onChest = false  // the point follows the chest instead
  var upper = V3(0.2, -1, 0), fore = V3(0.1, -1, 0.15)
  var elbow = V3(0, 0, -1)  // the way the elbow points
  /// The hand turns about what it holds so the wrist is straight. These say which way round.
  var grip = V3(0, -1, 0), palm = V3(-1, 0, 0)
  /// What it holds lies this way, when that is given.
  var along: V3?
  static let across = V3(1, 0, 0)
  /// Every direction above is seen from the chest, and turns with it.
  var near = false
  /// How far from the middle of a bar it holds, so the hand never slides along it.
  var wide: Float?
  /// How much the bar rises there, towards the palm.
  var slope: Float = 0
  /// How far the wrist bends, towards the palm.
  var wrist: Float = 0
}
/// How a hand closes around something round, solved against the skin so the palm, the fingers and
/// the thumb all touch and nothing goes through. Everything that is held has this thickness.
enum Grip {
  static let radius: Float = 0.15
  /// From the wrist to the middle of what is held, along the hand and out of the palm.
  static let out: Float = 0.82, down: Float = 0.408
  /// The knuckles sit nearer the thumb than the wrist does.
  static let aside: Float = 0.194
  /// The thumb of a fist around nothing: it folds over the fingers.
  static let closed: [Turn] = [
    Turn(ix: 0.1197, iy: -0.1328, iz: -0.0822, r: 0.9804),
    Turn(ix: 0.3612, iy: -0.2714, iz: 0.0591, r: 0.8902),
    Turn(ix: 0.2931, iy: -0.3355, iz: -0.0258, r: 0.8949),
  ]
  /// Each joint from the thumb to the little finger, in the hand's own directions: along the
  /// hand, out of the palm, and towards the little finger. A joint turns with the one before it.
  static let fingers: [[Turn]] = [
    [
      Turn(ix: 0.067, iy: -0.0193, iz: 0.0392, r: 0.9968),
      Turn(ix: 0.0299, iy: 0, iz: 0.0224, r: 0.9993),
      Turn(ix: 0.0072, iy: 0, iz: 0.0054, r: 1),
    ],
    [
      Turn(ix: 0.0878, iy: -0.1188, iz: 0.5878, r: 0.7954),
      Turn(ix: 0.252, iy: -0.1802, iz: 0.7734, r: 0.5531),
      Turn(ix: 0.0889, iy: -0.2466, iz: 0.3274, r: 0.9078),
    ],
    [
      Turn(ix: 0.031, iy: -0.0406, iz: 0.6056, r: 0.7942),
      Turn(ix: 0.0913, iy: -0.0653, iz: 0.8083, r: 0.578),
      Turn(ix: 0.0293, iy: -0.0829, iz: 0.3316, r: 0.9393),
    ],
    [
      Turn(ix: -0.0107, iy: 0.0138, iz: 0.6128, r: 0.79), Turn(ix: 0, iy: 0, iz: 0.7509, r: 0.6604),
      Turn(ix: 0, iy: 0, iz: 0.3303, r: 0.9439),
    ],
    [
      Turn(ix: -0.0424, iy: 0.0582, iz: 0.5878, r: 0.8058),
      Turn(ix: -0.0889, iy: 0.0828, iz: 0.7265, r: 0.6764),
      Turn(ix: -0.043, iy: 0.1191, iz: 0.3367, r: 0.9331),
    ],
  ]
}
/// Where one leg is, as the angles of its joints seen from the hips, in degrees.
struct Leg {
  /// Forward, out to the side, and turned so the knee points out.
  var flex: Float = 0, out: Float = 0, turn: Float = 0
  var knee: Float = 0
  /// The toes away from the shin.
  var ankle: Float = 0
}
/// One place in a movement. Lengths are decimetres, angles degrees, left side; the right is mirrored
/// unless it has its own.
struct Pose {
  var hips = V3(0, 0, 0), lean: Float = 0, bend: Float = 0, head: Float = 0
  var arm = Arm()
  var fist: Float = 1
  /// Toe tips the whole foot, and ball bends the toes back.
  var foot = V3(1.5, -7.46, 0.1), knee = V3(0.25, 0, 1), toe: Float = 0, ball: Float = 0
  /// How far the toes point out.
  var out: Float = 0
  /// Instead of a place for the foot, when it is not what carries the body.
  var leg: Leg?
  /// The trunk turned and bent to the left, over the length of the spine.
  var twist: Float = 0, side: Float = 0
  /// The whole body turned about what is upright, and rolled onto its right side.
  var yaw: Float = 0, roll: Float = 0
  /// The head turned to the left.
  var look: Float = 0
  /// The head leaned to the left.
  var tilt: Float = 0
  /// How far the shoulders are lifted, and how far they reach forward.
  var shrug: Float = 0, reach: Float = 0
  /// The arm and the leg of the right side, when they do something else. It is still seen as a
  /// left side.
  var right: [Pose] = []
  /// The hips go to where the body and this load, as a share of its weight, are over the feet.
  var load: Float?
  /// Where on the foot that is, from the ankle to the ball. A squat has it over the middle of the
  /// whole foot, doi 10.3390/s22186999.
  var over: Float = 2 / 3
  /// The hips go to the height where the lowest of these bones rests on this.
  var rests: (Float, on: [String])?
  /// What is held, and how thick it is. It goes around the legs and the head, never through
  /// them.
  var clear: (kit: Kit, size: Float)?
}
/// A side the exercise is shown from. Close names the bones that have to be seen well.
struct Side {
  static let tilt: Float = 0.13
  var turn: Float, tilt = Side.tilt
  var close: [String] = [], air: Float = 1.7
  static let arms = ["armL", "armR", "foreL", "foreR", "handL", "handR"]
}
enum Kit {
  case none, barbell, curved, sled, dumbbells
  /// In the left hand.
  case dumbbell, kettlebell
  case kettlebells
  /// Between both hands: a dumbbell or a kettlebell held upright, a bell held by its handle, a
  /// plate, a ball and a light stick.
  case goblet, bell, plate, ball, stick
  /// A bar with one end on the floor, and one that goes around the body.
  case landmine, trap
  var isBar: Bool { [.barbell, .curved, .stick].contains(self) }
}
struct Move {
  var name: String, from: Pose, to: Pose, kit: Kit = .none
  var bench: Float?  // the slope of the back rest
  var main: [String], helps: [String]
  var turn: Float = 0.7, tilt = Side.tilt
  var lower = 2.2, lift = 1.2  // seconds
  /// Where else to look from to see good technique, one for each repetition after the first.
  var more: [Side] = []
  /// What the body sits on, pulls and pushes, apart from what lies in the hands.
  var parts: [Part] = []
  var pieces: [Part] { (bench.map { Room.bench($0) } ?? []) + parts }
  /// Where the plates of a sled are, from the balls of the feet.
  var pegs = V3(0, 1.2, 1.5)
  /// A hand or foot on a lever goes in an arc about this point.
  var round: V3?
  /// The feet go about this point instead, when the hands have their own.
  var tips: V3?
  var carries = false  // the bar rests on the body all the way
  /// Places it goes through on the way, and when.
  var keys: [(Float, Pose)] = []
  /// How long it stays at the turn.
  var stay = Move.hold
  /// The feet leave the floor.
  var flies = false
  /// The point the back turns about when it leans on something.
  var leans: V3?
  /// Left and right take turns and it never goes backwards, as in walking. One turn takes `lower`.
  var loops = false
  /// Another way back than the way there, from 0 at the turn to 1 at the start.
  var back: [(Float, Pose)] = []
  /// The places follow a clock of their own, as in a lift with a slow and a quick part.
  var timed = false
  /// Z rises from the head.
  var sleeps = false
  /// Times go to 1 at the turn, and on to 2 when the way back is another.
  var last: Float { back.isEmpty ? 1 : 2 }
  var sides: [Side] { [Side(turn: turn, tilt: tilt)] + more }
  /// The camera moves while the body rests between two repetitions.
  static let hold = 0.35
  var rest: Double { more.isEmpty ? Self.hold : 1.2 }
  var whole: Double {
    loops ? lower * 2 * max(1, (2 / lower).rounded()) : lower + stay + lift + rest
  }
  /// What the example lifts, when the name does not say.
  var weight: Double?
  /// What to lift today.
  var kg: Double {
    if let weight { return weight }
    return switch name {
    case "Bench press": 82.5
    case "Incline press": 32
    case "Dumbbell bench press": 36
    case "Curl": 14
    case "Hammer curl": 16
    case "Lateral raise": 10
    case "Triceps pushdown": 35
    case "Squat": 110
    case "Romanian deadlift": 90
    case "EZ bar skullcrusher", "Preacher curl": 30
    case "Overhead rope extension", "Rope pushdown": 25
    case "Cable fly", "Reverse fly": 15
    case "Leg press", "Leg press calf raise": 160
    case "Hip thrust": 100
    default: 70
    }
  }
}

func about(_ x: V3, _ degrees: Float) -> Turn { Turn(angle: degrees * .pi / 180, axis: x) }
func unit(_ v: V3) -> V3 { simd_length(v) < 1e-5 ? V3(0, 1, 0) : simd_normalize(v) }
/// The turn that takes one pair of directions to another.
private func turn(_ a: V3, _ side: V3, to b: V3, _ other: V3) -> Turn {
  func frame(_ a: V3, _ s: V3) -> simd_float3x3 {
    let x = unit(a)
    let z = unit(simd_cross(x, s))
    return simd_float3x3(x, simd_cross(z, x), z)
  }
  return Turn(frame(b, other) * frame(a, side).transpose)
}

extension Body {
  struct Set {
    var hips: V3, turns: [String: Turn], grips: [V3], bars: [Turn]
    /// Out of each fist, on the side of the little finger.
    var ends: [V3]
    /// The way each hand points, and the way its palm faces.
    var hands: [V3], palms: [V3]
    var place: [String: V3], world: [String: Turn]
    /// How far a hand or foot is from where it should be.
    var miss: Float
  }

  /// How far the seat is drawn in when the hip is bent all the way.
  private static let seat = V3(0, 0, 1.5)

  /// Works out every joint for one pose.
  func solve(_ pose: Pose) -> Set {
    let other = pose.right.first ?? pose
    var world: [String: Turn] = [:]
    var place: [String: V3] = [:]
    let x = V3(1, 0, 0)
    func put(_ name: String, _ turn: Turn) {
      if let up = parent[name] {
        place[name] = place[up]! + world[up]!.act(rest[name]! - rest[up]!)
      } else {
        place[name] = rest[name]! + pose.hips
      }
      world[name] = turn
    }
    let (y, z) = (V3(0, 1, 0), V3(0, 0, 1))
    let hips = about(y, pose.yaw) * about(z, pose.roll) * about(x, pose.lean)
    func spine(_ t: Float) -> Turn {
      hips * about(z, -pose.side * t) * about(y, pose.twist * t) * about(x, pose.bend * t)
    }
    let chest = spine(1)
    put("hips", hips)
    put("spine", spine(0.5))
    put("chest", chest)
    put(
      "neck",
      chest * about(z, -pose.tilt * 0.5) * about(y, pose.look * 0.4) * about(x, pose.head * 0.4))
    put("head", chest * about(z, -pose.tilt) * about(y, pose.look) * about(x, pose.head))
    var grips: [V3] = []
    var bars: [Turn] = []
    var ends: [V3] = []
    var hands: [V3] = []
    var palms: [V3] = []
    var miss: Float = 0
    for (s, k) in [("L", Float(1)), ("R", Float(-1))] {
      func flip(_ v: V3) -> V3 { V3(v.x * k, v.y, v.z) }
      let own = k > 0 ? pose : other
      put("thigh" + s, hips)
      let h = place["thigh" + s]!
      let kr = rest["shin" + s]!
      let fr = rest["foot" + s]!
      let hr = rest["thigh" + s]!
      let l1 = simd_length(kr - hr)
      let l2 = simd_length(fr - kr)
      func bones(_ thigh: V3, _ shin: V3, _ front: V3, _ calf: V3) {
        put("thigh" + s, turn(kr - hr, z, to: thigh, front))
        put("shin" + s, turn(fr - kr, z, to: shin, calf))
      }
      if let leg = own.leg {
        let thigh =
          hips * about(x, -leg.flex) * about(z, k * leg.out) * about(y, k * leg.turn)
        let shin = thigh * about(x, leg.knee)
        bones(thigh.act(-y), shin.act(-y), thigh.act(z), shin.act(z))
        put("foot" + s, shin * about(x, leg.ankle))
      } else {
        let line = flip(own.foot) - h
        let d = min(simd_length(line), (l1 + l2) * 0.9995)
        let way = unit(line)
        let pole = flip(own.knee)
        let out = unit(pole - way * simd_dot(pole, way))
        let along = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
        let knee = h + way * along + out * max(0, l1 * l1 - along * along).squareRoot()
        bones(knee - h, h + way * d - knee, out, out)
        put("foot" + s, about(y, k * own.out) * about(x, own.toe))
        miss = max(miss, simd_length(place["foot" + s]! - flip(own.foot)))
      }
      put("toe" + s, world["foot" + s]! * about(x, own.ball))
    }
    for (s, k) in [("L", Float(1)), ("R", Float(-1))] {
      func flip(_ v: V3) -> V3 { V3(v.x * k, v.y, v.z) }
      let own = k > 0 ? pose : other
      let arm = own.arm
      func aim(_ v: V3) -> V3 { arm.near ? chest.act(flip(v)) : flip(v) }
      // The whole shoulder, up or down, forward or back.
      func shoulder() {
        put("arm" + s, chest)
        place["arm" + s]! += chest.act(V3(-0.12 * k * own.shrug, own.shrug, own.reach))
      }
      put("clav" + s, chest)
      shoulder()
      let a = rest["arm" + s]!
      let e = rest["fore" + s]!
      let w = rest["hand" + s]!
      let long = simd_length(e - a)
      let short = simd_length(w - e)
      var up = unit(aim(arm.upper))
      var fore = unit(aim(arm.fore))
      var grip = unit(aim(arm.grip))
      var palm = unit(aim(arm.palm))
      var curl = unit(simd_cross(grip, palm))
      if let along = arm.along {
        let way = unit(aim(along))
        curl = simd_dot(way, curl) < 0 ? -way : way
      }
      func straighten() {
        guard own.fist > 0.5 else { return }
        if arm.slope != 0 {
          let way = unit(V3(k, 0, 0) + unit(V3(0, palm.y, palm.z)) * arm.slope)
          curl = simd_dot(way, curl) < 0 ? -way : way
        }
        grip = unit(fore - curl * simd_dot(fore, curl))
        palm = simd_cross(curl, grip)
        if arm.wrist != 0 {
          let bent = Turn(
            angle: arm.wrist / 180 * .pi,
            axis: curl * (simd_dot(simd_cross(grip, palm), curl) < 0 ? -1 : 1))
          (grip, palm) = (bent.act(grip), bent.act(palm))
        }
      }
      var clear: V3?
      var bent: V3?
      func reach() {
        guard let hand = arm.hand ?? clear else {
          straighten()
          guard let wide = arm.wide else { return }
          let elbow = place["arm" + s]! + up * long
          for _ in 0..<12 {
            let x =
              (elbow + fore * short + grip * Grip.out + palm * Grip.down - curl * k * Grip.aside).x
            let side = max(
              -0.9, min(0.9, fore.x + (place["chest"]!.x + wide * k - x) / (short + Grip.out)))
            let rest = unit(V3(0, fore.y, fore.z)) * (1 - side * side).squareRoot()
            fore = V3(side, rest.y, rest.z)
            straighten()
          }
          return
        }
        let held =
          clear
          ?? (arm.onChest ? place["chest"]! + chest.act(flip(hand) - rest["chest"]!) : flip(hand))
        // The hand turns with the forearm, and the forearm goes where the hand is.
        var last: V3?
        for _ in 0..<24 {
          var wrist =
            held
            - (own.fist > 0.5
              ? grip * Grip.out + palm * Grip.down - curl * k * Grip.aside
              : .zero)
          // Halfway each time, or a folded arm swings between two answers.
          if let last {
            if simd_length(wrist - last) < 0.002 { break }
            wrist = (wrist + last) / 2
          }
          last = wrist
          bend(to: wrist)
          straighten()
        }
      }
      func bend(to goal: V3) {
        let from = place["arm" + s]!
        let line = goal - from
        let d = min(simd_length(line), (long + short) * 0.998)
        let way = unit(line)
        let pole =
          bent ?? (arm.onChest || arm.near ? chest.act(flip(arm.elbow)) : flip(arm.elbow))
        let out = unit(pole - way * simd_dot(pole, way))
        let along = (long * long - short * short + d * d) / (2 * d)
        let elbow = from + way * along + out * max(0, long * long - along * along).squareRoot()
        up = unit(elbow - from)
        fore = unit(from + way * d - elbow)
      }
      reach()
      // The shoulder blade follows an arm that rises.
      let raised = max(0, simd_dot(chest.inverse.act(up), V3(0, 1, 0)) + 0.1)
      put(
        "clav" + s,
        chest * about(V3(0, 1, 0), -k * own.reach * 18)
          * about(V3(0, 0, 1), k * (raised * 26 + own.shrug * 22)))
      shoulder()
      reach()
      if own.clear != nil, own.fist > 0.5 {
        if arm.hand == nil { bent = up * long + unit(aim(arm.elbow)) * 1.4 }
        for _ in 0..<4 {
          let held =
            place["arm" + s]! + up * long + fore * short + grip * Grip.out + palm * Grip.down
            - curl * k * Grip.aside
          let away = push(own.clear!, held, curl, world, place)
          guard simd_length(away) > 0.005 else { break }
          clear = (clear ?? held) + away
          reach()
        }
      }
      let restUp = unit(e - a)
      let restFore = unit(w - e)
      var front = fore - up * simd_dot(fore, up)
      // An arm that is nearly straight says little about where its elbow points.
      let doubt = max(0, 1 - simd_length(front) / 0.35)
      if doubt > 0 {
        let pole = aim(arm.elbow)
        front -= unit(pole - up * simd_dot(pole, up)) * 0.35 * doubt * doubt
      }
      let turnUp = turn(restUp, restFore, to: up, front)
      world["arm" + s] = turnUp
      let hinge = simd_cross(up, front)
      let restHinge = simd_cross(restUp, restFore)
      let turnFore = turn(restFore, restHinge, to: fore, hinge)
      put("fore" + s, turnFore)
      // What is held lies along the knuckles, so all the fingers close around it alike.
      let knuckles = unit(rest["finger51" + s]! - rest["finger21" + s]!)
      let reach = rest["finger31" + s]! - w
      let restGrip = unit(reach - knuckles * simd_dot(reach, knuckles))
      let restPalm = simd_cross(knuckles, restGrip) * k
      let turnHand = turn(restGrip, restPalm, to: grip, palm)
      let twist = simd_slerp(
        turnFore,
        turn(
          restFore, turnFore.inverse.act(turnHand.act(turnHand.inverse.act(hinge))), to: fore, hinge
        ), 0)
      // Half of the turn of the hand happens in the forearm.
      let rel = turnHand * turnFore.inverse
      let part = simd_dot(rel.imag, fore)
      let roll = 2 * atan2(part, rel.real)
      put("twist" + s, Turn(angle: wrap(roll) * 0.5, axis: fore) * twist)
      put("hand" + s, turnHand)
      let frame = Turn(simd_float3x3(grip, palm, curl))
      let fist = own.fist
      for (finger, joints) in Grip.fingers.enumerated() {
        var bent = Turn(ix: 0, iy: 0, iz: 0, r: 1)
        // On a flat hand the thumb lies in the plane of the palm.
        if finger == 0, own.fist < 0 { bent = about(V3(1, 0, 0), 24 * own.fist * k) }
        for (joint, bend) in joints.enumerated() {
          let flipped = { (turn: Turn) in
            Turn(ix: turn.imag.x * k, iy: turn.imag.y * k, iz: turn.imag.z, r: turn.real)
          }
          bent *=
            finger == 0 && fist > 1
            ? simd_slerp(flipped(bend), flipped(Grip.closed[joint]), min(1, fist - 1))
            : simd_slerp(Turn(ix: 0, iy: 0, iz: 0, r: 1), flipped(bend), max(0, min(1, fist)))
          put("finger\(finger + 1)\(joint + 1)" + s, frame * bent * frame.inverse * turnHand)
        }
      }
      grips.append(
        place["hand" + s]! + grip * Grip.out + palm * Grip.down - curl * k * Grip.aside)
      ends.append(curl * k)
      hands.append(grip)
      palms.append(palm)
      if let hand = arm.hand, clear == nil {
        let held =
          arm.onChest ? place["chest"]! + chest.act(flip(hand) - rest["chest"]!) : flip(hand)
        miss = max(miss, simd_length((own.fist > 0.5 ? grips.last! : place["hand" + s]!) - held))
      }
      bars.append(Turn(from: V3(0, 1, 0), to: curl * (curl.x + curl.z < 0 ? -1 : 1)))
    }
    // The upper arm turns about its own length little by little on the way down to the elbow.
    var plain: [String: Turn] = [:]
    for s in ["L", "R"] {
      let up = world["clav" + s]!
      let (all, along) = (
        up.inverse * world["arm" + s]!, unit(rest["fore" + s]! - rest["arm" + s]!)
      )
      let roll = wrap(2 * atan2(simd_dot(all.imag, along), all.real))
      let straight = up * all * Turn(angle: -roll, axis: along)
      plain["arm" + s] = straight
      put("armRoll" + s, straight * Turn(angle: roll / 3, axis: along))
    }
    // Half a joint turns half as far.
    for name in order where name.contains("Half") {
      let bone = name.replacing("Half", with: "")
      put(name, simd_slerp(world[parent[bone]!]!, plain[bone] ?? world[bone]!, 0.5))
      if bone.hasPrefix("arm") {
        // The shoulder gathers above the joint when the arm lifts.
        let up = world[bone]!.act(simd_normalize(rest["fore" + bone.suffix(1)]! - rest[bone]!))
        let t = max(0, min(1, (up.y + 0.6) / 1.1))
        place[name]! += V3(0, 0.3 * t * t * (3 - 2 * t), 0)
      }
    }
    // The seat turns half as far as the thigh, and is stretched flat when the hip bends.
    for s in ["L", "R"] {
      let (hips, thigh) = (world["hips"]!, world["thigh" + s]!)
      let down = (hips.inverse * thigh).act(V3(0, -1, 0))
      let bent = max(0, min(1, atan2(down.z, -down.y) / 1.3))
      let half = simd_slerp(hips, thigh, 0.5)
      put("hipsSeat" + s, half)
      place["hipsSeat" + s]! += half.act(Self.seat * bent * bent * (3 - 2 * bent))
    }
    var turns: [String: Turn] = [:]
    for name in order {
      turns[name] = parent[name].map { world[$0]!.inverse * world[name]! } ?? world[name]!
    }
    return Set(
      hips: place["hips"]!, turns: turns, grips: grips, bars: bars, ends: ends, hands: hands,
      palms: palms, place: place, world: world, miss: miss)
  }
  /// How far what is held has to move to lie beside the legs, and a bar to pass the head.
  private func push(
    _ held: (kit: Kit, size: Float), _ grip: V3, _ along: V3, _ world: [String: Turn],
    _ place: [String: V3]
  ) -> V3 {
    let fingers: Float = 0.46
    var points = [(grip, fingers)]
    switch held.kit {
    case .barbell, .curved, .stick:
      let middle = V3(0, grip.y, grip.z)
      for t in [Float(0.2), 0.4, 0.6, 0.8, 1] {
        points.append((simd_mix(grip, middle, V3(repeating: t)), 0.17))
      }
    case .dumbbell, .dumbbells:
      for t in [Float(-1), -0.6, 0.6, 1] { points.append((grip + along * t * 1.25, held.size)) }
    case .kettlebell, .kettlebells:
      points.append((grip - V3(0, held.size + 0.72, 0), held.size))
    default: break
    }
    var most = V3.zero
    for (point, thick) in points {
      for (s, k) in [("L", Float(1)), ("R", Float(-1))] {
        for (bone, next) in [("thigh", "shin"), ("shin", "foot")] {
          let line = rest[next + s]! - rest[bone + s]!
          let turn = world[bone + s]!
          let at = turn.inverse.act(point - place[bone + s]!)
          let t = simd_dot(at, line) / simd_length_squared(line)
          guard t > -0.12, t < 1.05 else { continue }
          let away = at - line * t
          let far = simd_length(away)
          let rings = girth[bone + "L"]!
          let ring = max(0, min(7, t * 8 - 0.5))
          let turned = (atan2(away.x * k, away.z) / (2 * .pi) + 1) * 16
          func skin(_ i: Int, _ j: Int) -> Float { rings[min(7, i) * 16 + j % 16] }
          func around(_ i: Int) -> Float {
            let part = turned - turned.rounded(.down)
            return skin(i, Int(turned)) * (1 - part) + skin(i, Int(turned) + 1) * part
          }
          let part = ring - ring.rounded(.down)
          let deep = around(Int(ring)) * (1 - part) + around(Int(ring) + 1) * part + thick - far
          guard deep > 0, far > 0.05 else { continue }
          var way = turn.act(away / far)
          if held.kit.isBar {
            // Both hands are on it, so it only goes forward or up.
            way = V3(0, way.y, way.z)
            let part = max(0.35, simd_length(way))
            way /= part * part
          }
          if deep * simd_length(way) > simd_length(most) { most = way * deep }
        }
      }
    }
    return held.kit.isBar
      ? most + past(V3(0, grip.y, grip.z), world["head"]!, place["head"]!) : most
  }
  /// How far a bar has to move to pass in front of the face or behind the head.
  private func past(_ bar: V3, _ turn: Turn, _ head: V3) -> V3 {
    let at = turn.inverse.act(bar - head)
    let room = Grip.radius + 0.08
    var (front, back) = (-Float.infinity, Float.infinity)
    for (i, row) in face.enumerated() where row.front >= row.back {
      // It leaves its way before it is level with the chin, so it goes around in a curve.
      let off = max(0, abs(at.y - Self.chin - Float(i) * Self.row) - room)
      front = max(front, row.front + room - off)
      back = min(back, row.back - room + off)
    }
    guard at.z < front, at.z > back else { return .zero }
    let away = turn.act(V3(0, 0, at.z > (front + back) / 2 ? front - at.z : back - at.z))
    return V3(0, away.y, away.z)
  }
  private func wrap(_ a: Float) -> Float { a > .pi ? a - 2 * .pi : a < -.pi ? a + 2 * .pi : a }

  /// Where the body is at one time, through every place on the way, without corners.
  func pose(_ move: Move, _ t: Float) -> Pose {
    let move = settled(move)
    guard !move.keys.isEmpty || t > 1 else { return mix(move, move.from, move.to, t) }
    let returns = t > 1 && !move.loops
    let t = returns ? t - 1 : t
    let stops =
      returns
      ? [(0, move.to)] + move.back + [(1, move.from)]
      : [(0, move.from)] + move.keys + [(1, move.to)]
    func at(_ t: Float) -> Pose {
      let i = min(stops.count - 1, stops.firstIndex { $0.0 > t } ?? stops.count - 1)
      let (a, b) = (stops[i - 1], stops[i])
      return mix(move, a.1, b.1, (t - a.0) / (b.0 - a.0))
    }
    if move.loops {
      let step = { (t: Float) -> Pose in
        let turn = Int(t.rounded(.down))
        let pose = at(t - Float(turn))
        guard turn % 2 != 0 else { return pose }
        var other = pose.mirrored
        if [.dumbbell, .kettlebell].contains(move.kit) {
          // What is carried in one hand stays there.
          let right = pose.right.first ?? pose
          (other.arm, other.fist) = (pose.arm, pose.fist)
          other.other { ($0.arm, $0.fist) = (right.arm, right.fist) }
        }
        return other
      }
      return mix(move, step(t - 0.09), step(t + 0.09), 0.5)
    }
    let near = min(0.07, t, 1 - t)
    return near < 0.001 ? at(t) : mix(move, at(t - near), at(t + near), 0.5)
  }
  /// The same movement with the hips where they have to be to stand in balance or to lie on
  /// something. It is worked out once.
  private func settled(_ move: Move) -> Move {
    let all = [move.from, move.to] + (move.keys + move.back).map(\.1)
    guard all.contains(where: { $0.load != nil || $0.rests != nil }) else { return move }
    if let done, done.name == move.name { return done }
    var new = move
    new.from = settled(move.from)
    new.to = settled(move.to)
    new.keys = move.keys.map { ($0.0, settled($0.1)) }
    new.back = move.back.map { ($0.0, settled($0.1)) }
    done = new
    return new
  }
  func settled(_ pose: Pose) -> Pose {
    var pose = pose
    for _ in 0..<(pose.rests == nil ? 0 : 3) {
      guard let (height, names) = pose.rests else { break }
      let low = lowest(solve(pose), names)
      pose.hips.y += height - low
    }
    for _ in 0..<(pose.load == nil ? 0 : 8) {
      let set = solve(pose)
      let feet = ["L", "R"].filter { side in
        let own = side == "L" ? pose : pose.right.first ?? pose
        return own.leg == nil && own.foot.y < -6.5
      }
      guard !feet.isEmpty else { break }
      let under = feet.reduce(Float(0)) {
        $0 + simd_mix(set.place["foot" + $1]!.z, set.place["toe" + $1]!.z, pose.over)
      }
      pose.hips.z += (under / Float(feet.count) - weight(set, pose.load!)) * 0.9
    }
    return pose
  }
  /// Where the weight is, forward: each part of the body with its share, de Leva 1996.
  private func weight(_ set: Set, _ load: Float) -> Float {
    var sum = load * (set.grips[0].z + set.grips[1].z) / 2
    var all = load
    func add(_ share: Float, _ from: String, _ to: String, _ t: Float) {
      sum += share * (set.place[from]!.z * (1 - t) + set.place[to]!.z * t)
      all += share
    }
    add(0.0694, "head", "head", 0)
    add(0.4346, "hips", "neck", 0.55)
    for s in ["L", "R"] {
      add(0.0271, "arm" + s, "fore" + s, 0.58)
      add(0.0223, "fore" + s, "hand" + s, 0.6)
      add(0.1416, "thigh" + s, "shin" + s, 0.41)
      add(0.0433, "shin" + s, "foot" + s, 0.44)
      add(0.0137, "foot" + s, "toe" + s, 0.5)
    }
    return sum / all
  }

  private func mix(_ move: Move, _ a: Pose, _ b: Pose, _ t: Float) -> Pose {
    func m(_ x: V3, _ y: V3) -> V3 { simd_mix(x, y, V3(repeating: t)) }
    func arc(_ x: V3, _ y: V3) -> V3 {
      Turn(ix: 0, iy: 0, iz: 0, r: 1).act(
        unit(Turn(from: unit(x), to: unit(y)).slerp(t).act(unit(x))))
    }
    func swing(_ x: V3, _ y: V3, _ middle: V3?) -> V3 {
      guard let middle, x != y else { return m(x, y) }
      let (from, to) = (x - middle, y - middle)
      let long = simd_length(from) * (1 - t) + simd_length(to) * t
      return middle + arc(from, to) * long
    }
    var p = a
    let root = rest["hips"]!
    p.hips = swing(a.hips + root, b.hips + root, move.leans) - root
    p.lean += (b.lean - a.lean) * t
    p.bend += (b.bend - a.bend) * t
    p.head += (b.head - a.head) * t
    p.toe += (b.toe - a.toe) * t
    p.ball += (b.ball - a.ball) * t
    p.out += (b.out - a.out) * t
    p.twist += (b.twist - a.twist) * t
    p.side += (b.side - a.side) * t
    p.yaw += (b.yaw - a.yaw) * t
    p.roll += (b.roll - a.roll) * t
    p.look += (b.look - a.look) * t
    p.tilt += (b.tilt - a.tilt) * t
    p.shrug += (b.shrug - a.shrug) * t
    p.reach += (b.reach - a.reach) * t
    p.fist += (b.fist - a.fist) * t
    if let old = a.leg, let new = b.leg {
      let (x, y) = (
        [old.flex, old.out, old.turn, old.knee, old.ankle],
        [
          new.flex, new.out, new.turn, new.knee, new.ankle,
        ]
      )
      let v = zip(x, y).map { $0 + ($1 - $0) * t }
      p.leg = Leg(flex: v[0], out: v[1], turn: v[2], knee: v[3], ankle: v[4])
    }
    if !a.right.isEmpty || !b.right.isEmpty {
      p.right = [mix(move, a.right.first ?? a, b.right.first ?? b, t)]
    }
    p.foot = swing(a.foot, b.foot, move.tips ?? move.round)
    p.knee = m(a.knee, b.knee)
    p.arm.hand = a.arm.hand.map { swing($0, b.arm.hand ?? $0, move.round) }
    p.arm.upper = arc(a.arm.upper, b.arm.upper)
    p.arm.fore = arc(a.arm.fore, b.arm.fore)
    p.arm.elbow = m(a.arm.elbow, b.arm.elbow)
    p.arm.grip = arc(a.arm.grip, b.arm.grip)
    p.arm.palm = arc(a.arm.palm, b.arm.palm)
    p.arm.wrist += (b.arm.wrist - a.arm.wrist) * t
    p.arm.along = a.arm.along.map { arc($0, b.arm.along ?? $0) }
    return p
  }

  /// Stands in one place of the movement, 0 at the start and 1 at the turn.
  @discardableResult func stand(_ move: Move, at t: Float, gear: Gear? = nil) -> Set {
    let set = solve(pose(move, t))
    bones["hips"]!.simdPosition = set.hips
    for (name, turn) in set.turns {
      bones[name]!.simdOrientation = turn
      if name.hasPrefix("arm") || name.contains("Half") || name.contains("Seat"),
        let up = parent[name]
      {
        bones[name]!.simdPosition = set.world[up]!.inverse.act(set.place[name]! - set.place[up]!)
      }
    }
    if let gear, gear.machine.isLoose { gear.machine.fasten(solve(pose(move, 0))) }
    gear?.follow(set, at: t)
    return set
  }

  /// Where the movement is after so many seconds: slowly with the weight, faster against it.
  func stand(_ move: Move, after seconds: Double, gear: Gear) {
    if move.loops {
      let t = (seconds / move.lower).truncatingRemainder(dividingBy: 2)
      stand(move, at: Float(t), gear: gear)
      return
    }
    let t = seconds.truncatingRemainder(dividingBy: move.whole)
    // As smooth as people move: Flash and Hogan 1985, doi 10.1523/JNEUROSCI.05-07-01688.1985.
    func ease(_ x: Double, timed: Bool = false) -> Float {
      let x = max(0, min(1, x))
      if timed {
        // Its places have their own times, so only the start and the stop are soft.
        let soft = 0.12
        let top = 1 / (1 - soft)
        if x < soft { return Float(top * x * x / (2 * soft)) }
        if x > 1 - soft { return Float(1 - top * (1 - x) * (1 - x) / (2 * soft)) }
        return Float(top * (x - soft / 2))
      }
      return Float(x * x * x * (10 - 15 * x + 6 * x * x))
    }
    /// Against the weight it slows a little on the way, about 40 percent up: doi 10.3389/fspor.2020.604177.
    func strain(_ x: Float) -> Float {
      move.kg > 0 && !move.timed ? x + 0.03 * sin(2 * .pi * x) * (1.2 - x) : x
    }
    let turned = move.lower + move.stay
    let gone = ease((t - turned) / move.lift, timed: move.timed && !move.back.isEmpty)
    // The quick half is the one against the weight.
    let isLast = move.lift < move.lower
    let there = ease(t / move.lower, timed: move.timed)
    let back = isLast ? strain(gone) : gone
    stand(
      move,
      at: t < turned
        ? isLast ? there : strain(there) : move.back.isEmpty ? 1 - back : 1 + back,
      gear: gear)
  }
}
extension Turn {
  fileprivate func slerp(_ t: Float) -> Turn {
    simd_slerp(Turn(ix: 0, iy: 0, iz: 0, r: 1), self, t)
  }
}

/// A plate as in competitions: the colour says the weight, and so does the size.
struct Plate: Equatable {
  var kg: Double, radius: CGFloat, thick: CGFloat, ink: Ink
  static let all = [
    Plate(
      kg: 25, radius: 2.25, thick: 0.62, ink: Ink(red: 0.72, green: 0.16, blue: 0.15, alpha: 1)),
    Plate(
      kg: 20, radius: 2.25, thick: 0.52, ink: Ink(red: 0.13, green: 0.32, blue: 0.68, alpha: 1)),
    Plate(kg: 15, radius: 2.0, thick: 0.44, ink: Ink(red: 0.86, green: 0.63, blue: 0.10, alpha: 1)),
    Plate(
      kg: 10, radius: 1.65, thick: 0.38, ink: Ink(red: 0.14, green: 0.45, blue: 0.29, alpha: 1)),
    Plate(kg: 5, radius: 1.2, thick: 0.32, ink: Ink(white: 0.82, alpha: 1)),
    Plate(
      kg: 2.5, radius: 0.95, thick: 0.26, ink: Ink(red: 0.72, green: 0.16, blue: 0.15, alpha: 1)),
    Plate(kg: 1.25, radius: 0.75, thick: 0.2, ink: Ink(white: 0.6, alpha: 1)),
  ]
  /// What goes on each side of a bar with its own weight, heaviest first.
  static func each(side total: Double, bar: Double) -> [Plate] {
    var left = max(0, total - bar) / 2
    var plates: [Plate] = []
    for plate in all {
      while left >= plate.kg, plates.count < 7 {
        plates.append(plate)
        left -= plate.kg
      }
    }
    return plates
  }
}

/// What is held and what is leaned on.
final class Gear {
  let root = SCNNode()
  private(set) var nodes: [SCNNode] = []
  private let kit: Kit
  let machine: Machine
  /// Where the plates begin, and what the bar weighs by itself.
  private let collar: Float, own: Double
  private var plates: [Plate] = [], rings: [[SCNNode]] = []
  var heads: [SCNNode] = []
  /// What is outside the hands on each side of a bar.
  private var ends: [[SCNNode]] = [[], []]
  private var opened: [SCNNode: Float] = [:]

  /// Plain is what is not equipment, such as clothes.
  static func shape(_ g: SCNGeometry, _ ink: Ink, metal: Bool = false, plain: Bool = false)
    -> SCNNode
  {
    let m = plain ? SCNMaterial() : Finish.material
    m.lightingModel = .physicallyBased
    m.diffuse.contents = ink
    m.roughness.contents = metal ? 0.32 : 0.5
    m.metalness.contents = metal ? 0.7 : 0
    if !plain { Finish(g, ink.parts, metal: metal).put(on: m, g) }
    g.materials = [m]
    return SCNNode(geometry: g)
  }
  /// Something round with soft edges. Two pieces cross each other, and a ring lies in each corner
  /// between them, so all of it keeps inside the shape it had with sharp edges.
  private static func rounded(
    from inner: CGFloat, to outer: CGFloat, height: CGFloat, _ ink: Ink
  ) -> [SCNNode] {
    let soft = min(0.09, height * 0.24)
    let pieces = [(outer, height - 2 * soft), (outer - soft, height)].map { radius, height in
      let shape: SCNGeometry
      if inner > 0 {
        let tube = SCNTube(innerRadius: inner, outerRadius: radius, height: height)
        tube.radialSegmentCount = 72
        shape = tube
      } else {
        let rod = SCNCylinder(radius: radius, height: height)
        rod.radialSegmentCount = 72
        shape = rod
      }
      return Self.shape(shape, ink)
    }
    let corners = [Float(-1), 1].map { side in
      let ring = SCNTorus(ringRadius: outer - soft, pipeRadius: soft)
      (ring.ringSegmentCount, ring.pipeSegmentCount) = (72, 12)
      let node = Self.shape(ring, ink)
      node.simdPosition.y = side * Float(height / 2 - soft)
      return node
    }
    return pieces + corners
  }
  fileprivate static func lying(_ node: SCNNode, _ x: Float) -> SCNNode {
    node.simdOrientation = about(V3(0, 0, 1), 90)
    node.simdPosition.x = x
    return node
  }
  static let steel = Ink(white: 0.82, alpha: 1), rubber = Ink(white: 0.2, alpha: 1)

  init(_ move: Move, kg: Double) {
    kit = move.kit
    machine = Machine(move.pieces)
    pegs = move.pegs
    (collar, own) =
      switch kit {
      case .curved: (3.4, 10)
      case .sled: (3, 0)
      case .trap: (6.5, 25)
      default: (6.5, 20)
      }
    root.addChildNode(machine.root)
    switch kit {
    case .none: break
    case .dumbbell, .kettlebell, .kettlebells, .goblet, .bell, .plate, .ball, .stick, .landmine,
      .trap:
      nodes = hold(kit)
    case .curved:
      let bar = SCNNode()
      let bends = [V3(0, 0, 0), V3(0.5, 0, 0), V3(0.75, -0.17, 0), V3(1.9, 0.17, 0), V3(2.4, 0, 0)]
      for side in [Float(-1), 1] {
        let points = (bends + [V3(collar, 0, 0)]).map { V3($0.x * side, $0.y, 0) }
        for (a, b) in zip(points, points.dropFirst()) {
          let rod = Self.shape(
            SCNCapsule(capRadius: CGFloat(Grip.radius), height: 1), Self.steel, metal: true)
          (rod.geometry as! SCNCapsule).height = CGFloat(simd_length(b - a)) + 0.24
          rod.simdPosition = (a + b) / 2
          rod.simdOrientation = Turn(from: V3(0, 1, 0), to: unit(b - a))
          bar.addChildNode(rod)
        }
        let sleeve = SCNCylinder(radius: 0.25, height: 1.8)
        ends[side > 0 ? 1 : 0].append(
          Self.lying(
            Self.opens(Self.shape(sleeve, Self.steel, metal: true), 0), side * (collar + 0.9)))
        let stop = SCNCylinder(radius: 0.4, height: 0.2)
        ends[side > 0 ? 1 : 0].append(
          Self.lying(Self.opens(Self.shape(stop, Self.steel, metal: true), 0.4), side * collar))
        ends[side > 0 ? 1 : 0].forEach(bar.addChildNode)
      }
      nodes = [bar]
    case .sled:
      let sled = SCNNode()
      for side in [Float(-1), 1] {
        let peg = SCNCylinder(radius: 0.22, height: 2.6)
        ends[side > 0 ? 1 : 0] = [
          Self.lying(Self.opens(Self.shape(peg, Self.steel, metal: true), 0), side * (collar + 1.2))
        ]
        ends[side > 0 ? 1 : 0].forEach(sled.addChildNode)
      }
      nodes = [sled]
    case .barbell:
      let bar = SCNNode()
      bar.addChildNode(
        Self.lying(
          Self.shape(
            SCNCylinder(radius: CGFloat(Grip.radius), height: 13), Self.steel, metal: true), 0))
      for side in [Float(-1), 1] {
        let sleeve = SCNCylinder(radius: 0.25, height: 4)
        ends[side > 0 ? 1 : 0].append(
          Self.lying(Self.opens(Self.shape(sleeve, Self.steel, metal: true), 0), side * 8.5))
        let stop = SCNCylinder(radius: 0.4, height: 0.2)
        ends[side > 0 ? 1 : 0].append(
          Self.lying(Self.opens(Self.shape(stop, Self.steel, metal: true), 0.4), side * 6.5))
        ends[side > 0 ? 1 : 0].forEach(bar.addChildNode)
      }
      nodes = [bar]
    case .dumbbells:
      nodes = [0, 1].map { _ in Self.dumbbell(&heads) }
    }
    load(kg)
    nodes.forEach(root.addChildNode)
  }
  static func dumbbell(_ heads: inout [SCNNode]) -> SCNNode {
    let dumbbell = SCNNode()
    dumbbell.addChildNode(
      Self.shape(
        SCNCylinder(radius: CGFloat(Grip.radius), height: 1.8), Self.steel, metal: true))
    for side in [Float(-1), 1] {
      let head = SCNNode()
      let cap = Self.opens(
        Self.shape(SCNCylinder(radius: 0.62, height: 0.04), Self.steel, metal: true), 1)
      cap.simdPosition.y = side * 1.0
      for part in rounded(from: 0, to: 1, height: 1, rubber) {
        part.simdPosition.y += side * 0.5
        head.addChildNode(opens(part, 1))
      }
      head.addChildNode(cap)
      head.simdPosition.y = side * 0.8
      heads.append(head)
      dumbbell.addChildNode(head)
    }
    return dumbbell
  }
  /// Puts on what the weight asks for. What is already right stays, and the rest slides off and on.
  func load(_ kg: Double, over seconds: Double = 0) {
    machine.load(kg)
    if [.dumbbells, .dumbbell, .goblet].contains(kit) {
      let size = Float(cbrt(max(kg, 1) / 36))
      slide(seconds) {
        for head in heads { head.simdScale = V3(0.86 * size, 1.05 * size, 0.86 * size) }
      }
      return
    }
    if [.kettlebell, .kettlebells, .bell, .plate, .ball].contains(kit) {
      slide(seconds) { grow(kit, kg) }
      return
    }
    guard takesPlates, let bar = nodes.first else { return }
    let wanted = Plate.each(side: kg, bar: own)
    var same = 0
    while same < min(plates.count, wanted.count), plates[same] == wanted[same] { same += 1 }
    for pair in rings[same...] {
      slide(seconds * 0.6) {
        for ring in pair {
          ring.simdPosition.x += ring.simdPosition.x > 0 ? 3 : -3
          ring.opacity = 0
        }
      } then: {
        pair.forEach { $0.removeFromParentNode() }
      }
    }
    rings.removeLast(rings.count - same)
    var out = collar + 0.12 + wanted[..<same].reduce(0) { $0 + Float($1.thick) + 0.03 }
    for plate in wanted[same...] {
      let place = out + Float(plate.thick) / 2
      let pair = [Float(-1), 1].map { side -> SCNNode in
        let ring = SCNNode()
        let disc = SCNTube(innerRadius: 0.26, outerRadius: plate.radius, height: plate.thick * 0.8)
        disc.radialSegmentCount = 72
        let hub = SCNTube(innerRadius: 0.26, outerRadius: 0.5, height: plate.thick * 1.02)
        ring.addChildNode(Self.opens(Self.shape(disc, plate.ink), plate.radius))
        for part in Self.rounded(
          from: plate.radius * 0.82, to: plate.radius, height: plate.thick, plate.ink)
        { ring.addChildNode(Self.opens(part, plate.radius)) }
        ring.addChildNode(Self.opens(Self.shape(hub, Self.steel, metal: true), plate.radius))
        bar.addChildNode(Self.lying(ring, side * (seconds > 0 ? place + 3 : place)))
        if seconds > 0 { ring.opacity = 0 }
        return ring
      }
      if seconds > 0 {
        SCNTransaction.flush()
        slide(seconds) {
          for (side, ring) in zip([Float(-1), 1], pair) {
            ring.simdPosition.x = side * place
            ring.opacity = 1
          }
        }
      }
      rings.append(pair)
      out += Float(plate.thick) + 0.03
    }
    plates = wanted
  }
  private func slide(
    _ seconds: Double, _ change: () -> Void, then: (@Sendable @MainActor () -> Void)? = nil
  ) {
    SCNTransaction.begin()
    SCNTransaction.animationDuration = seconds
    if let then { SCNTransaction.completionBlock = { @Sendable in Task { @MainActor in then() } } }
    change()
    SCNTransaction.commit()
  }

  /// Seen along the bar, the weights hide the exercise. They open from the middle like a shutter
  /// until only the edge is left. Nothing lies over the muscles, so their colour stays clean.
  /// Seconds is how long it is since the last time, and nil goes straight there. True while it moves.
  @discardableResult func clear(from camera: V3, after seconds: Float? = nil) -> Bool {
    let share = seconds.map { 1 - exp(-5 * $0) } ?? 1
    var moves = false
    let open = { (node: SCNNode, axis: V3) -> Float in
      let along = simd_dot(
        unit(node.simdConvertVector(axis, to: nil)), unit(camera - node.simdWorldPosition))
      let t = max(0, min(1, (abs(along) - 0.82) / 0.14))
      let left = t * t * (3 - 2 * t) - (self.opened[node] ?? 0)
      let step = abs(left) < 0.004 ? left : left * share
      moves = moves || step != left
      self.opened[node, default: 0] += step
      return (along < 0 ? -1 : 1) * self.opened[node]!
    }
    if takesPlates, let bar = nodes.first {
      let seen = open(bar, V3(1, 0, 0))
      for (side, end) in zip([Float(-1), 1], ends) {
        // The end of the bar lies over the nearest weights, and the stop lies under them.
        for (i, part) in end.enumerated() {
          Self.open(part, abs(seen), order: seen * side > 0 && i == 0 ? 150 : 1)
        }
      }
      for (i, pair) in rings.enumerated() {
        for (side, ring) in zip([Float(-1), 1], pair) {
          // The nearest is drawn first, so its edge is never crossed by the ones behind it.
          ring.childNodes.forEach {
            Self.open($0, abs(seen), order: seen * side > 0 ? 100 - i : 200 + i)
          }
        }
      }
    }
    for i in stride(from: 0, to: heads.count - 1, by: 2) {
      let seen = open(heads[i].parent!, V3(0, 1, 0))
      for (side, head) in zip([Float(-1), 1], heads[i...]) {
        head.childNodes.forEach { Self.open($0, abs(seen), order: seen * side > 0 ? 100 : 200) }
      }
    }
    return moves
  }
  private static func open(_ node: SCNNode, _ amount: Float, order: Int) {
    node.geometry!.firstMaterial!.setValue(amount, forKey: "open")
    node.renderingOrder = amount > 0 ? order : 0
  }
  /// Lets a round part open. Reach is where its edge is, and zero makes all of it go away.
  private static func opens(_ node: SCNNode, _ reach: CGFloat) -> SCNNode {
    let (old, new) = (node.geometry!.firstMaterial!, opening.copy() as! SCNMaterial)
    new.diffuse.contents = old.diffuse.contents
    new.roughness.contents = old.roughness.contents
    new.metalness.contents = old.metalness.contents
    for key in Finish.keys { new.setValue(old.value(forKey: key), forKey: key) }
    new.setValue(Float(0), forKey: "open")
    new.setValue(Float(reach), forKey: "reach")
    node.geometry!.materials = [new]
    return node
  }
  /// Made once, as `Finish.material` is.
  private static let opening: SCNMaterial = {
    let material = Finish.material
    material.shaderModifiers!.merge([
      .geometry: """
      #pragma varyings
      float3 local;
      #pragma body
      out.local = _geometry.position.xyz;
      """,
      .fragment: """
      #pragma arguments
      float open;
      float reach;
      #pragma transparent
      #pragma body
      float from = reach > 0 ? length(in.local.xz) / reach : 0;
      float soft = 0.12 + 0.1 * open;
      float left = smoothstep(open - soft, open, from);
      left = open > 0 ? mix(left, left * left, open) : 1;
      if (left < 0.004) discard_fragment();
      _output.color *= left;
      """,
    ]) { $1 }
    return material
  }()

  /// How much room it takes. The rope goes up out of the picture and does not count.
  func outline(in node: SCNNode, far: Bool = false) -> [V3] {
    var all: [V3] = []
    // Room for the largest plates, so the camera stays where it is when the weight changes.
    if takesPlates, let bar = nodes.first {
      for step in 0..<12 {
        let angle = Float(step) * .pi / 6
        for x in [-collar - 1.5, collar + 1.5] {
          all.append(
            node.simdConvertPosition(V3(x, cos(angle) * 2.25, sin(angle) * 2.25), from: bar))
        }
      }
    }
    root.enumerateChildNodes { part, _ in
      guard let shape = part.geometry, part.name != "rope",
        far || part.categoryBitMask & Machine.far == 0
      else { return }
      let (low, high) = (V3(shape.boundingBox.min), V3(shape.boundingBox.max))
      let round = !(shape is SCNBox)
      let corner = Float(2).squareRoot()
      for step in 0..<(round ? 12 : 4) {
        let angle = Float(step) * 2 * .pi / (round ? 12 : 4) + (round ? 0 : .pi / 4)
        let reach = round ? 1 : corner
        for y in [low.y, high.y] {
          all.append(
            node.simdConvertPosition(
              V3(cos(angle) * high.x * reach, y, sin(angle) * high.z * reach), from: part))
        }
      }
    }
    return all
  }
  private let pegs: V3
  private var takesPlates: Bool { [.barbell, .curved, .sled, .trap].contains(kit) }
  func follow(_ set: Body.Set, at t: Float) {
    machine.follow(set, at: t)
    if kit == .sled {
      nodes[0].simdPosition = (set.place["toeL"]! + set.place["toeR"]!) / 2 + pegs
      return
    }
    if carry(kit, set) { return }
    guard nodes.count == 2 else {
      nodes.first?.simdPosition = (set.grips[0] + set.grips[1]) / 2
      // The bends of the bar lie in the hands.
      if kit == .curved {
        let along = set.bars[0].act(V3(0, 1, 0))
        let turn = about(V3(1, 0, 0), atan2(along.z, along.y) * 180 / .pi)
        let out = abs(set.grips[0].x - set.grips[1].x) / 2
        nodes[0].simdOrientation = turn
        nodes[0].simdPosition -= turn.act(V3(0, (out - 0.75) / 1.15 * 0.34 - 0.17, 0))
      }
      return
    }
    for (i, node) in nodes.enumerated() {
      node.simdPosition = set.grips[i]
      node.simdOrientation = set.bars[i]
    }
  }
}

extension Move {
  static let all: [Move] =
    [
      bench, incline, curl, pushdown, raise, hammer, squat, hinge, row, dumbbells,
    ] + onMachines
  static let today: [Move] = [bench, incline, curl, pushdown, raise, hammer]
  /// The movement with this name, or put together from the words in it.
  static func named(_ name: String) -> Move {
    (all + idle).first { $0.name == name } ?? Patterns.move(name) ?? standing
  }
  /// At ease, so the arms do not take the width.
  static let standing: Move = {
    var p = Pose()
    p.fist = 0.22
    p.arm = Arm(
      upper: V3(0.3, -1, -0.04), fore: V3(0.17, -1, 0.2), elbow: V3(0.3, 0, -1),
      grip: V3(0.04, -1, 0.14), palm: V3(-1, -0.1, -0.1))
    return Move(name: "Body", from: p, to: p, main: [], helps: [])
  }()
  /// How it stands after so many seconds when it does nothing: it breathes, puts its weight on one
  /// leg and then the other, looks to the side now and then, and stretches its back. Asleep, from
  /// nought to one, it only breathes, and slower, with its head down.
  static func alone(after seconds: Double, asleep: Float = 0) -> Move {
    var move = standing
    // From none to all and back, over a while that comes again.
    func now(_ from: Double, _ long: Double, every whole: Double) -> Float {
      let x = (seconds.truncatingRemainder(dividingBy: whole) - from) / long
      guard x > 0, x < 1 else { return 0 }
      let edge = Float(min(1, min(x, 1 - x) * 3.2))
      return edge * edge * (3 - 2 * edge)
    }
    let awake = 1 - asleep
    let breathe = { (whole: Double) in Float(1 - cos(seconds * 2 * .pi / whole)) / 2 }
    let breath = breathe(4.4) * awake + breathe(6.6) * 1.4 * asleep
    let sway = (now(5, 9, every: 34) - now(20, 9, every: 34)) * awake
    let glance = (now(9, 3.4, every: 27) - now(21, 3, every: 27) * 0.7) * awake
    let stretch = now(38, 5.5, every: 61) * awake
    var p = move.from
    p.hips.x = 0.2 * sway
    p.side = -2.2 * sway
    p.look = 24 * glance
    p.head = 1.5 * abs(glance) - 7 * stretch + (24 - 1.5 * breath) * asleep
    p.reach = 0.05 * breath - 0.3 * stretch
    p.shrug = 0.04 * breath + 0.22 * stretch
    p.bend = -0.6 * breath - 6 * stretch + 3 * asleep
    (move.from, move.to) = (p, p)
    return move
  }
  /// What the body goes through on its way down to the floor and up from it.
  static let crouching: Move = {
    var p = Pose()
    (p.foot, p.hips, p.knee) = (V3(2.4, -7.46, 0.2), V3(0, -4.3, -1.7), V3(0.9, 0, 1))
    (p.lean, p.head, p.fist) = (32, -14, 0.2)
    p.arm = .near(
      V3(4.4, 2.6, 5), elbow: V3(1, -0.4, 0), grip: V3(-0.1, 0.1, 1), palm: V3(-0.5, -1, 0))
    return Move(name: "Crouching", from: p, to: p, main: [], helps: [])
  }()
  static let dumbbells: Move = {
    var m = bench
    m.name = "Dumbbell bench press"
    m.kit = .dumbbells
    m.from.arm.hand = V3(2.1, 3.35, -4.15)
    m.from.arm.along = nil
    m.to.arm.hand = V3(3.9, -0.74, -3.15)
    m.to.arm.along = nil
    return m
  }()
  static let hammer: Move = {
    var m = curl
    m.name = "Hammer curl"
    m.main = ["biceps", "forearm"]
    m.helps = []
    m.turn = 1.0
    m.more = [Side(turn: 0, close: Side.arms)]
    m.from.arm.palm = V3(-1, 0, 0)
    m.to.arm.palm = V3(-1, 0, 0)
    m.to.arm.fore = V3(0.12, 0.72, 0.62)
    m.to.arm.grip = V3(0.06, 0.66, 0.6)
    return m
  }()

  static func lying(_ slope: Float) -> Pose {
    var p = Pose()
    p.lean = -90 + slope
    p.hips = V3(0, -3.75 + 0.95 - 1.31, 0 - 0.07)
    p.head = 6
    p.foot = V3(2.3, -7.46, 3.3)
    p.knee = V3(0.5, 1, 0.6)
    return p
  }
  static let bench: Move = {
    var top = lying(0)
    var low = lying(0)
    top.arm = Arm(
      hand: V3(3.1, 3.25, -4.3), elbow: V3(1, -0.5, 0.45), grip: V3(0, 1, -0.12),
      palm: V3(0, 0.12, 1), along: Arm.across)
    low.arm = Arm(
      hand: V3(3.1, -1.04, -3), elbow: V3(0.9, -1, 0.55), grip: V3(0, 1, -0.12),
      palm: V3(0, 0.12, 1), along: Arm.across)
    return Move(
      name: "Bench press", from: top, to: low, kit: .barbell, bench: 0, main: ["chest"],
      helps: ["triceps", "deltoids"], turn: 0.75,
      more: [Side(turn: .pi, tilt: 0.95, close: Side.arms), Side(turn: 1.25)])
  }()
  static let incline: Move = {
    var top = lying(32)
    var low = lying(32)
    top.hips.y += 0.03
    low.hips.y += 0.03
    top.arm = Arm(
      hand: V3(1.9, 5.82, -3.26), elbow: V3(1, -0.4, 0.4), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
    low.arm = Arm(
      hand: V3(3.7, 1.67, -2.06), elbow: V3(1, -1, 0.3), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
    return Move(
      name: "Incline press", from: top, to: low, kit: .dumbbells, bench: 32, main: ["chest"],
      helps: ["triceps", "deltoids"], turn: 0.75,
      more: [Side(turn: .pi, tilt: 0.8, close: Side.arms), Side(turn: 1.45)])
  }()
  static let curl: Move = {
    var low = Pose()
    var top = Pose()
    low.arm = Arm(
      upper: V3(0.45, -1, 0.02), fore: V3(0.29, -1, 0.22), elbow: V3(0, 0, -1),
      grip: V3(0.1, -1, 0.2), palm: V3(0, 0.2, 1))
    top.arm = Arm(
      upper: V3(0.26, -1, 0.14), fore: V3(0.1, 0.86, 0.5), elbow: V3(0, 0, -1),
      grip: V3(0.05, 0.8, 0.45), palm: V3(0, 0.45, -0.8))
    return Move(
      name: "Curl", from: low, to: top, kit: .dumbbells, main: ["biceps"], helps: ["forearm"],
      turn: 0.6, lower: 1.3, lift: 2.2,
      more: [Side(turn: 1.45, close: ["armL", "foreL", "handL"])])
  }()
  static let pushdown: Move = {
    var top = Pose()
    var low = Pose()
    top.lean = 8
    low.lean = 8
    top.arm = Arm(
      upper: V3(0.05, -1, 0.16), fore: V3(-0.42, 0.35, 0.9), elbow: V3(0, 0, -1),
      grip: V3(-0.2, 0.25, 0.95), palm: V3(0, -1, 0.2), along: Arm.across)
    low.arm = Arm(
      upper: V3(0.05, -1, 0.1), fore: V3(-0.3, -1, 0.3), elbow: V3(0, 0, -1),
      grip: V3(-0.1, -0.85, 0.6), palm: V3(0, -0.6, -0.85), along: Arm.across)
    top.arm.wide = 1.3
    low.arm.wide = 1.3
    var m = Move(
      name: "Triceps pushdown", from: top, to: low, main: ["triceps"], helps: [],
      turn: 2.3, lower: 1.2, lift: 2.2,
      more: [Side(turn: 1.5, close: ["armL", "foreL", "handL"])])
    m.parts =
      Room.high(7.6, top: 12.5, over: 5, slack: 8) + [
        Part(form: .roll(Grip.radius, 5), on: .hands, at: .zero, look: .steel),
        Room.cable(to: Room.above(12.5, 5)),
      ]
    return m
  }()
  static let raise: Move = {
    var low = Pose()
    var top = Pose()
    low.arm = Arm(
      upper: V3(0.36, -1, 0.05), fore: V3(0.3, -1, 0.25), elbow: V3(0.2, 0, -1),
      grip: V3(0.1, -1, 0.15), palm: V3(-1, -0.1, 0))
    top.arm = Arm(
      upper: V3(1, -0.04, 0.2), fore: V3(1, -0.08, 0.42), elbow: V3(0, 0.3, -1),
      grip: V3(1, -0.1, 0.4), palm: V3(-0.1, -1, 0))
    return Move(
      name: "Lateral raise", from: low, to: top, kit: .dumbbells, main: ["deltoids"],
      helps: ["trapezius"], turn: 0.4, lower: 1.3, lift: 2.2,
      more: [Side(turn: 1.3), Side(turn: 2.7, close: Side.arms)])
  }()
  static let squat: Move = {
    var top = Pose()
    var low = Pose()
    top.foot = V3(2.1, -7.46, 0)
    top.knee = V3(0.45, 0, 1)
    low.foot = top.foot
    low.knee = top.knee
    top.lean = 5
    top.hips = V3(0, -0.12, 0)
    low.lean = 42
    low.hips = V3(0, -4.5, -2.3)
    low.bend = -6
    low.head = -22
    let arm = Arm(
      hand: V3(3, 6.49, -0.67), onChest: true, elbow: V3(0.35, -1, -0.5), grip: V3(0, 1, -0.2),
      palm: V3(0, 0.1, 1), along: Arm.across)
    // The bar weighs more than most who lift it.
    (top.load, low.load) = (1.375, 1.375)
    (top.over, low.over) = (0.5, 0.5)
    top.arm = arm
    low.arm = arm
    low.arm.grip = V3(0, 0.85, 0.5)
    low.arm.palm = V3(0, -0.5, 0.85)
    return Move(
      name: "Squat", from: top, to: low, kit: .barbell, main: ["quadriceps", "gluteal"],
      helps: ["hamstring", "adductors", "lower-back"], turn: 0.9,
      more: [
        Side(turn: 1.5), Side(turn: 0, close: ["shinL", "shinR", "footL", "footR"], air: 1.9),
      ])
  }()
  static let hinge: Move = {
    var top = Pose()
    var low = Pose()
    top.lean = 2
    low.lean = 72
    low.hips = V3(0, -0.75, -2.6)
    low.head = -20
    top.foot = V3(1.5, -7.46, 0)
    low.foot = top.foot
    top.arm = Arm(
      upper: V3(0.1, -1, 0.1), fore: V3(0.05, -1, 0.44), elbow: V3(0.3, 0, -1), grip: V3(0, -1, 0),
      palm: V3(0, 0, -1), along: Arm.across)
    low.arm = top.arm
    low.arm.upper = V3(0.1, -1, -0.26)
    low.arm.fore = V3(0.05, -1, -0.22)
    top.arm.wide = 2.75
    low.arm.wide = 2.75
    return Move(
      name: "Romanian deadlift", from: top, to: low, kit: .barbell, main: ["hamstring", "gluteal"],
      helps: ["lower-back", "trapezius", "forearm"], turn: 1.0,
      more: [Side(turn: 1.55), Side(turn: 2.6)])
  }()
  static let row: Move = {
    var low = Pose()
    var top = Pose()
    for p in [0, 1] {
      var q = Pose()
      q.lean = 55
      q.hips = V3(0, -0.85, -2.1)
      q.head = -18
      q.foot = V3(1.6, -7.46, 0)
      if p == 0 { low = q } else { top = q }
    }
    low.arm = Arm(
      hand: V3(2.75, -3.0, 1.5), elbow: V3(0.4, 0.1, -1), grip: V3(0, -1, 0),
      palm: V3(0, 0, -1), along: Arm.across)
    top.arm = Arm(
      hand: V3(2.75, 0.1, 0.9), elbow: V3(0.4, 0.4, -1), grip: V3(0, -1, 0),
      palm: V3(0, 0, -1), along: Arm.across)
    return Move(
      name: "Barbell row", from: low, to: top, kit: .barbell, main: ["upper-back"],
      helps: ["biceps", "trapezius", "lower-back"], turn: 2.2,
      lower: 1.2, lift: 2.0,
      more: [Side(turn: 1.5), Side(turn: 2.75, close: Side.arms)])
  }()
}
