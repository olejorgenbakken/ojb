import simd

/// Machines that carry the body or follow one joint. The parts that move sit on the bone they
/// push, and turn about an axle that stands still.
extension Patterns {
  static let gym: [String: Make] = ["gym": machine]

  static func machine(_ w: inout Words) -> Move? {
    let name = w.first()
    switch name {
    case "hack": return hack(&w)
    case "calves": return standingCalf()
    case "belt": return beltSquat()
    case "abduction", "adduction": return thighs(out: name == "abduction")
    case "extension", "curl", "lyingcurl": return oneLeg(name)
    case "standcurl": return standingCurl()
    case "back": return trunk()
    case "crunch": return crunchMachine()
    case "thrust": return hipThrust()
    case "kickback": return kickback()
    case "reversehyper": return reverseHyper()
    case "assisted": return assistedDip()
    case "dip", "decline", "highrow", "press": return hands(name, one: w.has("one"))
    case "pullover": return pullover()
    default: return nil
    }
  }

  // MARK: A sledge on the back

  /// What the back lies against, with pads over the shoulders and rods to hold.
  private static func carriage(ahead: Bool = false) -> [Part] {
    let d: Float = ahead ? 1 : -1
    let on = Part.Spot.limb("chest")
    let deep = d * (ahead ? 2.65 : 1.68)
    let parts = [
      Part(
        form: .box(V3(2.6, ahead ? 5 : 6.4, 0.6)), on: on,
        at: V3(0, ahead ? 0 : 0.4, ahead ? 2.12 : -1.16)),
      Part(form: .box(V3(1.5, 0.5, 1.9)), on: on, at: V3(1.85, 3.78, -0.25), pair: true),
      Part(
        form: .stick(Grip.radius, to: on, V3(2.35, 3.78, 3)), on: on, at: V3(2.35, 3.78, 0.2),
        look: .frame, pair: true),
      Part(
        form: .box(V3(6, 0.5, 0.4)), on: on, at: V3(0, 3.78, ahead ? 3 : -1.85), look: .frame),
      Part(form: .box(V3(0.5, 7, 0.4)), on: on, at: V3(0, 0.6, deep), look: .frame),
      Part(form: .box(V3(6, 0.5, 0.4)), on: on, at: V3(0, -1.6, deep), look: .frame),
      Part(form: .box(V3(0.5, 0.5, 1.1)), on: on, at: V3(0, 3.78, d * 2.2), look: .frame),
      // The weight is plates on each side.
      Part(form: .roll(0.2, 10), on: on, at: V3(0, -1.6, deep), look: .steel),
      Part(form: .wheel(1.9, 0.5), on: on, at: V3(4.4, -1.6, deep), look: .dark, pair: true),
    ]
    guard ahead else { return parts }
    return parts + [
      Part(
        form: .box(V3(0.4, 0.4, 3.8)), on: on, at: V3(1.75, 3.78, 1.3), look: .frame, pair: true)
    ]
  }
  /// The rails it runs on, in line with the back: between the legs when they are behind.
  private static func track(_ m: Move, ahead: Bool = false) -> [Part] {
    let d: Float = ahead ? 1 : -1
    let x: Float = ahead ? 0.75 : 2.95
    let along = about(V3(1, 0, 0), m.from.lean).act(V3(0, 1, 0))
    let top = point(m.from, V3(0, 9.4, d * (ahead ? 2.65 : 1.75)))
    let foot = top - along * ((top.y - Room.low) / along.y)
    let (a, b) = (V3(x, foot.y, foot.z), V3(x, top.y, top.z))
    let post = b.z + d * 1.2
    return [
      Room.beam(a, b, 0.4, pair: true, axle: true),
      Room.beam(V3(-x, b.y, b.z), b, axle: true),
      Room.beam(b, V3(x, b.y, post), pair: true),
      Room.beam(V3(x, b.y, post), V3(x, Room.low, post), pair: true),
      Room.beam(
        V3(x, Room.low, min(a.z, post) - 0.6), V3(x, Room.low, max(a.z, post) + 0.6), pair: true),
      Room.beam(V3(-2.95, Room.low, post), V3(2.95, Room.low, post)),
    ]
  }
  /// The hands round rods that stick out from the shoulder pads.
  private static let holding = Arm.near(
    V3(2.35, 7.18, 2), elbow: V3(0.7, -1, 0), grip: V3(0, 1, 0.1), palm: V3(-1, 0, 0),
    along: V3(0, 0, 1))
  private static func hack(_ w: inout Words) -> Move? {
    let ahead = w.has("reverse")
    let calves = w.has("calf")
    let how = w.one(of: ["narrow", "single"], or: "")
    let slope: Float = ahead ? 24 : -36
    let tilt: Float = ahead ? 14 : -22
    let turn = about(V3(1, 0, 0), slope)
    let x: Float = how == "narrow" ? 1.2 : how == "single" ? 0.9 : 2
    let ankle = V3(x, -6, ahead ? -2.6 : 3)
    let pose = { (deep: Float) -> Pose in
      var p = Pose()
      p.lean = slope
      p.foot = ankle
      p.toe = tilt
      let leg = turn.act(V3(0, -deep, ahead ? 0.1 : 2.3))
      p.hips = V3(0, ankle.y, ankle.z) - leg - V3(0, 1.31, 0.07)
      p.knee = V3(how == "narrow" ? 0.1 : 0.4, 0.3, 1)
      p.out = how.isEmpty ? 12 : 2
      p.arm = holding
      p.head = ahead ? -10 : 8
      if how == "single" {
        p.other {
          $0.leg = Leg(flex: deep > 6 ? 55 : 78, out: 4, knee: deep > 6 ? 62 : 45, ankle: 0)
        }
      }
      return p
    }
    var m = Move(
      name: "", from: pose(7.7), to: pose(ahead ? 4.5 : 4), main: ["quadriceps", "gluteal"],
      helps: ["hamstring", "adductors"], turn: ahead ? 2.3 : 0.95)
    if calves {
      let ball = ankle - about(V3(1, 0, 0), tilt).act(V3(0.285, 0.382, -1.426))
      let stand = { (tip: Float) -> Pose in
        var p = pose(7.7)
        p.toe = tilt + tip
        p.ball = -tip
        p.foot = ball + about(V3(1, 0, 0), tilt + tip).act(V3(0.285, 0.382, -1.426))
        let up = p.foot - ankle
        let along = turn.act(V3(0, 1, 0))
        p.hips += along * simd_dot(up, along)
        p.out = 0
        p.knee.x = 0.1
        return p
      }
      m = Move(
        name: "", from: stand(-8), to: stand(32), main: ["calves"], helps: [],
        turn: ahead ? 2.3 : 0.95,
        lower: 1.4, lift: 2)
    }
    m.more = [Side(turn: 1.55), Side(turn: ahead ? 0.5 : 0.1, tilt: 0.4)]
    m.weight = calves ? 60 : 80
    let plate =
      V3(0, ankle.y, ankle.z) + about(V3(1, 0, 0), tilt).act(V3(0, -0.94, calves ? 1.9 : 0.6))
    let long: Float = calves ? 1.6 : 4.2
    m.parts =
      carriage(ahead: ahead) + track(m, ahead: ahead) + [
        Part(form: .box(V3(6, 0.34, long)), at: plate, tilt: tilt, look: .frame),
        Room.beam(plate, V3(0, Room.low, plate.z), 0.6),
        Room.beam(V3(-2.3, Room.low, plate.z), V3(2.3, Room.low, plate.z)),
        Room.beam(
          V3(2.3, Room.low, min(plate.z, m.from.hips.z)),
          V3(2.3, Room.low, max(plate.z, m.from.hips.z)), pair: true),
      ]
    return m
  }
  private static func standingCalf() -> Move? {
    var w = Words("")
    guard var m = calf(&w) else { return nil }
    m.from.arm = holding
    m.to.arm = holding
    (m.from.fist, m.to.fist) = (1, 1)
    // The pad is behind the seat, which is full when the body stands.
    var pads = carriage()
    pads[0].at.z -= 0.08
    m.parts += pads + track(m) + [Room.rail(m.from.hips.z - 1, m.from.foot.z + 2)]
    m.weight = 60
    m.turn = 0.8
    return m
  }
  private static func beltSquat() -> Move? {
    var w = Words("")
    guard var m = squat(&w) else { return nil }
    let bar = V3(1.9, 1.6, 3.9)
    let arm = Arm.at(
      bar, elbow: V3(0.5, -1, -0.3), grip: V3(0, 0.1, 1), palm: V3(0, -1, 0), along: Arm.across)
    (m.from.arm, m.to.arm, m.from.fist, m.to.fist) = (arm, arm, 1, 1)
    m.weight = 60
    m.parts += [
      Part(
        form: .stick(Grip.radius, to: .room, V3(-4.8, bar.y, bar.z)), at: V3(4.8, bar.y, bar.z),
        look: .steel),
      Room.beam(V3(4.8, bar.y, bar.z), V3(4.8, Room.low, bar.z), pair: true),
      Room.beam(V3(4.8, Room.low, -3), V3(4.8, Room.low, 5), pair: true),
      Room.beam(V3(-4.8, Room.low, 5), V3(4.8, Room.low, 5)),
      Part(
        form: .stick(0.09, to: .joint("hips"), V3(0, -2.6, 2.4)), on: .joint("hips"),
        at: V3(0.35, 0, 1.5), look: .band, pair: true),
      Part(
        form: .stick(0.05, to: .room, V3(0, Room.low, 0.6)), on: .joint("hips"),
        at: V3(0, -2.6, 2.4), look: .steel),
      Room.beam(V3(0, Room.low, 0.3), V3(0, Room.low, 5)),
    ]
    return m
  }

  // MARK: One joint at a time

  private static func seatHold(_ p: inout Pose) {
    p.arm = .at(
      V3(3.45, -2.7, 0.8), elbow: V3(0.5, 0, -1), grip: V3(0, -0.8, 0.6), palm: V3(-1, 0, 0),
      along: V3(0, 0, 1))
  }
  private static let seatHandles = [
    Part(
      form: .stick(Grip.radius, to: .room, V3(3.45, -2.7, -0.4)), at: V3(3.45, -2.7, 1.8),
      look: .frame, pair: true),
    Room.beam(V3(3.45, -2.7, -0.4), V3(3.45, -4.86, -0.6), 0.26, pair: true),
    Room.beam(V3(-3.45, -4.86, -0.6), V3(3.45, -4.86, -0.6)),
  ]
  private static func thighs(out: Bool) -> Move? {
    let pose = { (wide: Float) -> Pose in
      var p = Room.sitting(-14)
      p.head = 8
      p.leg = Leg(flex: 78, out: wide, knee: 84, ankle: 4)
      seatHold(&p)
      return p
    }
    let (shut, open) = (pose(4), pose(34))
    var m = Move(
      name: "", from: out ? shut : open, to: out ? open : shut,
      main: out ? ["gluteal"] : ["adductors"], helps: [], turn: 0.5, lower: 1.4, lift: 2.2)
    m.more = [Side(turn: 0, tilt: 0.5, close: ["thighL", "thighR"]), Side(turn: 1.2)]
    m.weight = 40
    let x: Float = out ? 1.42 : -1.12
    let hub = V3(1.05, Room.seat - 1.35, 0)
    var wheel = Part(form: .wheel(0.5, 0.5), at: hub, look: .steel, pair: true)
    (wheel.axle, wheel.yaw) = (true, 0)
    var link = Part(
      form: .stick(0.15, to: .joint("foot"), V3(0, -0.88, -0.6)), on: .limb("thigh"),
      at: V3(x / 2, -3.3, -2.4), look: .frame, pair: true)
    link.axle = true
    m.parts =
      Room.chair(back: -14, long: 2.6) + seatHandles + [
        Part(form: .box(V3(0.5, 1.8, 1.5)), on: .limb("thigh"), at: V3(x, -3.3, 0), pair: true),
        Part(
          form: .box(V3(0.3, 0.3, 2.6)), on: .limb("thigh"),
          at: V3(x + (out ? 0.3 : -0.1), -3.3, -1.3), look: .frame, pair: true),
        Part(
          form: .box(V3(abs(x) + 0.6, 0.3, 0.3)), on: .limb("thigh"), at: V3(x / 2, -3.3, -2.4),
          look: .frame, pair: true),
        Part(
          form: .box(V3(0.34, 3.6, 0.34)), on: .limb("thigh"), at: V3(0, -1.6, -2.4), look: .frame,
          pair: true),
        // The feet stand on a step that goes out with the leg.
        Part(
          form: .box(V3(1.7, 0.2, 2.6)), on: .joint("foot"), at: V3(0, -0.88, 0.6), look: .frame,
          pair: true),
        link, wheel, Room.beam(V3(-1.05, hub.y, hub.z), hub, axle: true),
        Room.beam(V3(-1.8, Room.low, 2.2), V3(1.8, Room.low, 2.2)), Room.rail(1, 2.2),
      ] + Room.column(-6.6, travel: 2, out: 1)
    return m
  }
  /// The machines for both legs with one of them at rest.
  private static func oneLeg(_ name: String) -> Move? {
    let known = [
      "extension": "Leg extension", "curl": "Seated leg curl", "lyingcurl": "Lying leg curl",
    ]
    guard var m = Move.all.first(where: { $0.name == known[name] }) else { return nil }
    let still = name == "curl" ? m.to : m.from
    let rest = (still.foot, still.toe, still.ball)
    if name == "curl" { return nil }
    m.from.other { _ in }
    m.to.other { ($0.foot, $0.toe, $0.ball) = rest }
    m.parts = m.parts.compactMap { part in
      guard case .limb("shin") = part.on else { return part }
      var part = part
      part.on = .limb("shinL")
      if case .roll(let radius, _) = part.form {
        part.form = .roll(radius, 2.2)
        part.at.x = 0.35
        return part
      }
      if part.at.x < 0 { return nil }
      part.at.x -= 1.5
      return part
    }
    m.weight = 20
    return m
  }
  /// The hands on a bar in front, one leg working.
  private static let braced: Pose = {
    var p = Pose()
    p.lean = 20
    p.hips = V3(-0.7, -0.25, -0.6)
    p.head = -10
    p.arm = .at(
      V3(1.6, 2.2, 4.9), elbow: V3(1, -0.6, 0), grip: V3(0, 0, 1), palm: V3(0, -1, 0),
      along: Arm.across)
    p.other {
      $0.foot = V3(1.4, -7.46, 0)
      $0.knee = V3(0.1, 0, 1)
      $0.leg = nil
    }
    return p
  }()
  private static let rail: [Part] = [
    Part(
      form: .stick(Grip.radius, to: .room, V3(-3.2, 2.2, 4.9)), at: V3(3.2, 2.2, 4.9), look: .frame),
    Room.beam(V3(3.2, 2.2, 4.9), V3(3.2, Room.low, 4.9), pair: true),
    Room.beam(V3(3.2, Room.low, -3), V3(3.2, Room.low, 6), pair: true),
    Room.beam(V3(-3.2, Room.low, 6), V3(3.2, Room.low, 6)),
  ]
  private static func standingCurl() -> Move? {
    var low = braced
    low.hips.y += 0.5
    low.other { $0.foot.y += 0.5 }
    low.leg = Leg(flex: 20, out: 0, knee: 8, ankle: -16)
    var top = low
    top.leg = Leg(flex: 20, out: 0, knee: 108, ankle: -10)
    var m = Move(
      name: "", from: low, to: top, main: ["hamstring"], helps: ["calves"], turn: 2, lower: 1.4,
      lift: 2.2)
    m.more = [Side(turn: 1.55), Side(turn: 2.8)]
    m.weight = 20
    // The knee stays where it is, so that is where the arm turns.
    let hip = Room.hip(low.lean, low.hips)
    let knee = V3(hip.x, hip.y - Room.thigh, hip.z)
    let x = hip.x + 1.5
    var hub = Part(form: .wheel(0.42, 0.4), at: V3(x, knee.y, knee.z), look: .steel)
    hub.axle = true
    m.parts =
      rail + [
        Part(form: .roll(0.45, 1.9), on: .limb("shinL"), at: V3(0.3, -3.5, -1)),
        Part(
          form: .box(V3(0.3, 3.64, 0.4)), on: .limb("shinL"), at: V3(1.25, -1.75, -0.5), tilt: 16,
          look: .frame),
        hub, Room.beam(V3(x + 0.35, knee.y, knee.z), V3(3, knee.y, knee.z), axle: true),
        Room.beam(V3(3, knee.y, knee.z), V3(3, Room.low, knee.z)),
        Room.box(V3(2, 0.5, 4), V3(-1.5, 0, 0.6)),
      ]
    return m
  }
  /// The chest on a pad, and one foot against a plate at the end of a lever.
  private static func kickback() -> Move? {
    // The knee keeps its angle, so the foot goes in a circle about the hip.
    var low = braced
    low.leg = Leg(flex: 72, out: 0, knee: 66, ankle: 0)
    var top = low
    top.leg = Leg(flex: -4, out: 0, knee: 66, ankle: 0)
    var m = Move(
      name: "", from: low, to: top, main: ["gluteal"], helps: ["hamstring"], turn: 2, lower: 1.4,
      lift: 2.1)
    m.more = [Side(turn: 1.55), Side(turn: 2.8)]
    m.weight = 30
    let hip = Room.hip(low.lean, low.hips)
    let hub = V3(hip.x + 2, hip.y, hip.z)
    let sole = V3(0, -1.05, 0.3)
    let arm = Part.Spot.arm(hub, about: .across, to: .limb("footL"), sole)
    let leg: Float = 8
    var wheel = Part(form: .wheel(0.42, 0.4), at: hub, look: .steel)
    wheel.axle = true
    let chest = point(low, V3(0, 3.6, 2.02))
    m.parts =
      rail + [
        Part(
          form: .box(V3(3.1, 0.3, 1.9)), on: .limb("footL"), at: V3(1.05, -1.05, 0.3), look: .frame),
        Part(form: .box(V3(0.34, 0.34, leg)), on: arm, at: V3(0, 0, leg / 2), look: .frame),
        wheel, Room.beam(hub + V3(0.3, 0, 0), hub + V3(1.5, 0, 0), axle: true),
        Room.beam(hub + V3(1.5, 0, 0), V3(hub.x + 1.5, Room.low, hub.z)),
        Room.beam(V3(2.9, Room.low, hub.z), V3(hub.x + 1.5, Room.low, hub.z)),
        Part(form: .box(V3(2.4, 3.4, 0.6)), at: chest, tilt: 20),
        Room.beam(chest + V3(0, -0.2, 0.3), V3(0, chest.y - 1, 4.9), 0.4),
        Room.beam(V3(0, 2.2, 4.9), V3(0, Room.low, 4.9), 0.4),
      ] + Room.column(8.4, travel: 2, out: -1)
    return m
  }

  // MARK: The trunk

  private static func trunk() -> Move? {
    let pose = { (lean: Float) -> Pose in
      var p = Room.sitting(lean)
      p.foot = V3(1.8, -7.2, 4)
      p.head = -lean * 0.2
      p.arm = crossed
      p.fist = 0.2
      return p
    }
    var m = Move(
      name: "", from: pose(34), to: pose(-16), main: ["lower-back"], helps: ["gluteal"], turn: 1.2,
      lower: 1.5, lift: 2.2)
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    m.weight = 40
    // Everything on the chest turns about the hips, so the axle is beside them.
    let hub = point(m.from, V3(0, 1.31, 0.07))
    let (x, pad): (Float, V3) = (4.3, V3(0, 2, -1.35))
    let root = V3(0, -2.09, 0.31)
    let arm = pad - root
    var wheel = Part(form: .wheel(0.45, 0.4), at: V3(x, hub.y, hub.z), look: .steel, pair: true)
    wheel.axle = true
    m.parts =
      Room.chair(long: 3) + [
        Part(
          form: .roll(0.6, 5), on: .limb("chest"), at: pad),
        Part(
          form: .box(V3(0.34, simd_length(arm), 0.4)), on: .limb("chest"),
          at: V3(x, 0, 0) + (root + pad) / 2, tilt: atan2(arm.z, arm.y) * 180 / .pi, look: .frame,
          pair: true),
        Part(form: .roll(0.2, 8.8), on: .limb("chest"), at: pad, look: .frame),
        wheel,
        Room.beam(
          V3(x + 0.35, hub.y, hub.z), V3(x + 0.35, Room.low, hub.z), pair: true, axle: true),
        Room.beam(V3(-x - 0.35, Room.low, hub.z), V3(x + 0.35, Room.low, hub.z)),
        Part(form: .box(V3(5, 0.3, 2.6)), at: V3(0, -8.09, 4.6), look: .frame), Room.rail(1, 5),
      ] + Room.column(-4.8, travel: 2, out: 1)
    return m
  }
  /// The back rounds while the hips stay on the seat. The handles turn about an axle beside the waist.
  private static func crunchMachine() -> Move? {
    let hub = V3(4.1, 1.6, 0.4)
    let start = V3(2.3, 5.6, 3.2)
    let pose = { (lean: Float, bend: Float, turned: Float) -> Pose in
      var p = Room.sitting(lean)
      p.foot = V3(1.8, -7.2, 4)
      (p.bend, p.head) = (bend, 6 + bend * 0.2)
      let turn = about(V3(1, 0, 0), turned)
      p.arm = .at(
        V3(start.x, hub.y, hub.z) + turn.act(start - V3(start.x, hub.y, hub.z)),
        elbow: turn.act(V3(0.4, -1, 0.3)), grip: turn.act(V3(-0.2, 1, 0.1)),
        palm: turn.act(V3(0, 0, -1)), along: Arm.across)
      return p
    }
    var m = Move(
      name: "", from: pose(-6, 0, 0), to: pose(-2, 52, 46), main: ["abs"],
      helps: ["obliques"], turn: 1.2, lower: 1.5, lift: 2.2)
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    m.weight = 40
    m.round = V3(start.x, hub.y, hub.z)
    let reach = simd_length(start - V3(start.x, hub.y, hub.z))
    let arm = Part.Spot.arm(hub, about: .across, to: .hand, .zero)
    var wheel = Part(form: .wheel(0.45, 0.4), at: hub, look: .steel, pair: true)
    wheel.axle = true
    m.parts =
      Room.chair(back: -6, long: 3) + [
        Part(form: .roll(0.42, 5.8), at: V3(0, -6.1, 4.95), look: .dark),
        Room.beam(V3(2.9, -6.1, 4.95), V3(2.9, Room.low, 4.95), 0.3, pair: true),
        Room.beam(V3(-2.9, Room.low, 4.95), V3(2.9, Room.low, 4.95), 0.3),
        Part(
          form: .stick(Grip.radius, to: arm, V3(0, 0, reach)), on: .fist, at: V3(0.8, 0, 0),
          look: .frame, pair: true),
        Part(
          form: .box(V3(0.34, 0.34, reach + 0.17)), on: arm, at: V3(0, 0, reach / 2), look: .frame,
          pair: true),
        wheel,
        Room.beam(
          V3(hub.x + 0.35, hub.y, hub.z), V3(hub.x + 0.35, Room.low, hub.z), pair: true, axle: true),
        Room.beam(V3(-hub.x - 0.35, Room.low, hub.z), V3(hub.x + 0.35, Room.low, hub.z)),
        Part(form: .box(V3(5, 0.3, 2.6)), at: V3(0, -8.09, 4.6), look: .frame), Room.rail(1, 5),
      ] + Room.column(-4.8, travel: 2, out: 1)
    return m
  }
  private static func hipThrust() -> Move? {
    var w = Words("")
    guard var m = thrust(&w) else { return nil }
    let edge = V3(4.4, 1, -0.68)
    let pad = V3(4.4, -0.75, 2.05)
    let arm = pad - edge
    var hub = Part(form: .wheel(0.45, 0.5), at: V3(4.4, -4.3, -4.2), look: .steel, pair: true)
    hub.axle = true
    m.parts += [
      Part(form: .roll(0.4, 4.4), on: .limb("chest"), at: V3(0, pad.y, pad.z)),
      Part(form: .roll(0.2, 9), on: .limb("chest"), at: V3(0, pad.y, pad.z), look: .frame),
      Part(
        form: .box(V3(0.34, simd_length(arm), 0.4)), on: .limb("chest"), at: (edge + pad) / 2,
        tilt: atan2(arm.z, arm.y) * 180 / .pi, look: .frame, pair: true),
      hub, Room.beam(V3(4.75, -4.3, -4.2), V3(4.75, Room.low, -4.2), pair: true, axle: true),
      Room.beam(V3(-4.75, Room.low, -4.2), V3(4.75, Room.low, -4.2)),
    ]
    m.parts += [
      Part(
        form: .wheel(1.9, 0.5), on: .limb("chest"), at: V3(4.85, pad.y, pad.z), look: .dark,
        pair: true),
      Part(
        form: .box(V3(6, 0.1, 4)), at: V3(0, Room.floor + 0.03, m.from.foot.z + 0.6), look: .frame),
      Room.rail(-4.2, m.from.foot.z - 1),
    ]
    m.weight = 60
    return m
  }
  private static func reverseHyper() -> Move? {
    let y: Float = 0.3
    var low = Pose()
    low.lean = 90
    low.hips = V3(0, y, -0.57)
    low.head = -10
    low.arm = .at(
      V3(2.2, y - 1.35, 5.5), elbow: V3(1, 0.2, 0), grip: V3(-0.2, -0.6, 0.8),
      palm: V3(0, -0.8, -0.6),
      along: Arm.across)
    low.leg = Leg(flex: 78, out: 2, knee: 4, ankle: 10)
    var top = low
    top.leg = Leg(flex: -6, out: 4, knee: 3, ankle: 26)
    var m = Move(
      name: "", from: low, to: top, main: ["gluteal", "lower-back"], helps: ["hamstring"],
      turn: 1.9,
      lower: 1.3, lift: 2)
    m.more = [Side(turn: 1.55), Side(turn: 2.7)]
    m.flies = true
    let under = y - 0.9
    m.parts = [
      Part(form: .box(V3(3, 0.6, 5.8)), at: V3(0, y - 0.42, 3.15)),
      Room.beam(V3(0, under, 0.4), V3(0, under, 5.5), 0.44),
      Part(
        form: .stick(Grip.radius, to: .room, V3(-3, y - 1.35, 5.5)), at: V3(3, y - 1.35, 5.5),
        look: .frame),
      Room.beam(V3(0, under, 5.5), V3(0, Room.low, 5.5), 0.5),
      Room.beam(V3(0, under, 2.2), V3(0, Room.low, 2.2), 0.5),
      Room.rail(1, 7), Room.foot(2.2, 2.4), Room.foot(7, 2.4),
    ]
    return m
  }

  // MARK: The hands

  private static func assistedDip() -> Move? {
    var w = Words("")
    guard var m = dip(&w) else { return nil }
    m.from.leg = Leg(flex: 6, out: 0, knee: 90, ankle: 40)
    m.to.leg = Leg(flex: 17, out: 0, knee: 90, ankle: 40)
    m.parts += [
      Part(form: .box(V3(4.4, 2.6, 0.7)), on: .limb("shin"), at: V3(0, -1.6, 1)),
      Part(
        form: .stick(0.2, to: .limb("shin"), V3(0, -9, 1.35)), on: .limb("shin"),
        at: V3(0, -1.5, 1.35), look: .steel),
      Room.beam(V3(0, Room.low, -7.4), V3(0, 4, -7.4), 0.5, axle: true),
      Room.foot(-7.4), Room.rail(-9, -3.2),
    ]
    return m
  }
  /// The hands on two levers, sitting. With one arm the other one waits where it starts.
  private static func hands(_ name: String, one: Bool) -> Move? {
    var b = Base()
    let rows = name == "highrow"
    b.pose = Room.sitting(rows ? 2 : -10)
    b.pose.head = rows ? -10 : 6
    let level = name == "dip"
    let (from, to, elbow, palm): (V3, V3, V3, V3) =
      switch name {
      case "dip": (V3(2.75, 3.5, 1.9), V3(2.75, 0.75, 1.7), V3(0.3, 0.1, -1), V3(-1, 0, 0))
      case "decline": (V3(2.7, 1.5, 4.35), V3(2.7, 3, 1.95), V3(0.9, -0.3, -0.7), V3(0, -1, 0))
      case "press": (V3(2.5, 6.4, 5), V3(2.5, 4.9, 2.1), V3(0.9, -0.7, -0.4), V3(0, -1, 0))
      default: (V3(2.3, 9.3, 4), V3(2.3, 5.2, 2.6), V3(0.6, -1, -0.5), V3(0, -0.5, 0.9))
      }
    let (a, c) = (point(b.pose, from), point(b.pose, to))
    let grip = level ? V3(0, -1, 0.1) : rows ? V3(0, 0.8, 0.6) : V3(0, 0.1, 1)
    let square = unit(simd_cross(V3(1, 0, 0), c - a))
    let middle = (a + c) * V3(0, 0.5, 0.5) + square * (square.z > 0 ? -7 : 7)
    let arm = { (at: V3) in
      Arm.at(
        at, elbow: elbow, grip: grip, palm: palm,
        along: level ? unit((at - middle) * V3(0, 1, 1)) : Arm.across)
    }
    var m = b.move(
      arm(a), arm(c), rows ? ["upper-back"] : level ? ["triceps"] : ["chest"],
      rows ? ["biceps", "trapezius"] : level ? ["chest", "deltoids"] : ["triceps", "deltoids"])
    if one {
      m.from.other { _ in }
      m.to.other { $0.arm = arm(a) }
    }
    (m.lower, m.lift) = rows || level ? (1.2, 2) : (1.8, 1.2)
    m.weight = one ? 20 : 45
    m.turn = rows ? 2.2 : 0.8
    m.more = [Side(turn: 1.55), Side(turn: rows ? 2.8 : 0.1, tilt: 0.4)]
    m.parts = Room.chair(back: rows ? nil : name == "decline" ? -11 : -10)
    if rows {
      let chest = point(b.pose, V3(0, 3.6, 2.02))
      m.parts += [
        Part(form: .box(V3(2, 3.2, 0.6)), at: chest, tilt: 2),
        Room.beam(chest + V3(0, 0, 0.3), V3(0, chest.y, 9), 0.4),
      ]
    }
    if level {
      // Rods to press down on, at the end of levers from behind.
      let axle = middle + V3(4.6, 0, 0)
      m.round = V3(a.x, axle.y, axle.z)
      let reach = simd_length(V3(0, a.y - axle.y, a.z - axle.z))
      let arm = Part.Spot.arm(axle, about: .across, to: .hand, .zero)
      var hub = Part(form: .wheel(0.45, 0.5), at: axle, look: .steel, pair: true)
      hub.axle = true
      m.parts += [
        Part(
          form: .stick(Grip.radius, to: arm, V3(-1.85, 0, reach - 1.6)), on: arm,
          at: V3(-1.85, 0, reach + 0.9), look: .frame, pair: true),
        Part(
          form: .box(V3(2.1, 0.34, 0.34)), on: arm, at: V3(-0.9, 0, reach - 1.6), look: .frame,
          pair: true),
        Part(
          form: .box(V3(0.34, 0.34, reach - 1.5)), on: arm, at: V3(0, 0, (reach - 1.5) / 2),
          look: .frame, pair: true),
        hub, Room.beam(V3(-4.6, axle.y, axle.z), axle, axle: true),
        Room.beam(V3(0, axle.y, axle.z), V3(0, Room.low, axle.z)),
        Room.foot(axle.z), Room.rail(axle.z, -2),
      ]
    } else {
      lever(
        &m, a, c, off: rows ? -5.6 : name == "press" ? 7 : -6.6, post: rows ? 9 : -5.4,
        travel: rows ? 2 : -2)
    }
    return m
  }
  private static func pullover() -> Move? {
    var b = Base()
    b.pose = Room.sitting(-12)
    let shoulder = point(b.pose, V3(2, 5.8, 0))
    let at = { (degrees: Float) -> V3 in
      let a = degrees * .pi / 180
      return V3(1.9, shoulder.y + cos(a) * 5.3, shoulder.z + sin(a) * 5.3)
    }
    let arm = { (degrees: Float) -> Arm in
      let a = degrees * .pi / 180
      return Arm.at(
        at(degrees), elbow: V3(1, 0, 0), grip: V3(0, cos(a), sin(a)), palm: V3(0, -sin(a), cos(a)),
        along: Arm.across)
    }
    var m = b.move(arm(2), arm(128), ["upper-back"], ["chest", "triceps"])
    m.keys = [
      (
        0.5,
        {
          var p = b.pose
          p.arm = arm(65)
          return p
        }()
      )
    ]
    (m.lower, m.lift) = (1.3, 2.1)
    m.turn = 0.9
    m.more = [Side(turn: 1.55), Side(turn: 2.4)]
    m.weight = 40
    let axle = V3(4.45, shoulder.y, shoulder.z)
    m.round = V3(1.9, axle.y, axle.z)
    let spot = Part.Spot.arm(axle, about: .across, to: .hand, .zero)
    var hub = Part(form: .wheel(0.5, 0.5), at: axle, look: .steel, pair: true)
    hub.axle = true
    m.parts =
      Room.chair(back: -12) + [
        Part(form: .roll(Grip.radius, 8.9), on: .hands, at: .zero, look: .steel),
        Part(
          form: .box(V3(0.34, 0.34, 5.5)), on: spot, at: V3(0, 0, 2.65), look: .frame, pair: true),
        hub, Room.beam(V3(4.8, axle.y, axle.z), V3(4.8, Room.low, axle.z), pair: true, axle: true),
        Room.beam(V3(-4.8, Room.low, axle.z), V3(4.8, Room.low, axle.z)),
      ]
    return m
  }
}
