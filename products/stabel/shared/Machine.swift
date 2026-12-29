import SceneKit
import simd

/// One piece of a machine. Lengths are decimetres.
struct Part {
  enum Form {
    case box(V3)
    /// Round, lying across.
    case roll(Float, Float)
    /// From one place to another, as a lever or a cable. A thin one is a cable.
    case stick(Float, to: Spot, V3)
    /// A square steel tube from one place in the room to another.
    case beam(Float, to: V3)
    /// A wheel that a cable runs over.
    case wheel(Float, Float)
    case ball(Float)
    /// Weights on a machine. As many as the load asks for are lifted this far, or with a minus
    /// let down this far.
    case stack(Float)
  }
  /// What it follows.
  indirect enum Spot {
    case room
    /// Between the hands, or in each of them.
    case hands, hand
    /// Out of the end of each fist: x is how far, and with a minus on the side of the thumb.
    case fist
    /// Turns with the bone.
    case limb(String)
    /// Goes where the bone begins, but keeps its own angle.
    case joint(String)
    /// The top of the weights that are lifted.
    case weight
    /// An arm of a machine: it turns about an axle at this point and follows a place on the body.
    /// Forward in the arm is from the axle towards that place, and nothing in it can stretch.
    case arm(V3, about: Axle, to: Spot, V3)
    /// Where the two ends of a rope meet: this far from the end of each fist, towards the pulley.
    case knot(end: Float, long: Float, V3)
    /// A long beam under that place, which rolls on its far end: how high it rolls, and how far
    /// back. Forward in it is from the roller.
    case rolls(Spot, V3, y: Float, back: Float)
    /// A step of stairs that go down for ever. The foot that stands takes them with it. One foot is
    /// here when the other has gone up a step.
    case tread(V3, step: V3)
  }
  enum Axle { case across, upright }
  enum Look { case pad, dark, frame, moves, steel, band, cloth, white, yellow }
  var form: Form, on = Spot.room, at: V3, tilt: Float = 0, look = Look.pad
  /// One on each side. Otherwise one in the middle.
  var pair = false
  /// The body carries it, as a weight on the hips. Nothing else has to hold it up.
  var rests = false
  /// How the weights follow a cable: how long it is when they are down, and their share of what is
  /// pulled out. Without it they follow the movement.
  var pull: (slack: Float, share: Float)?
  /// How high the rails of the weights go.
  var rails: Float = 0
  /// Something turns about it, so it may go through it.
  var axle = false
  /// Has the mark in front, and is only there during a session.
  var signed = false
  /// Turned about what is upright, in degrees.
  var yaw: Float = 0
  /// Stands so far out that the picture is not made larger for it.
  var far = false
}

/// Everything in the room that is not in the hands.
final class Machine {
  let root = SCNNode()
  private var pieces: [(part: Part, side: Float, node: SCNNode)] = []
  private var weights: [SCNNode] = [], lifted = 1

  /// Marks what stands too far out to make the picture larger.
  static let far = 1 << 8
  /// Where the mark goes, on a node with this name. What it is on is hidden until it is there.
  static let sign = "sign"
  private static let each = 5.0, tall: Float = 0.24, count = 20

  init(_ parts: [Part]) {
    for (i, part) in parts.enumerated() {
      // What moves is lighter, so that it is told from the frame behind it.
      var part = part
      if case .room = part.on {} else if part.look == .frame { part.look = .moves }
      for side in part.pair ? [Float(1), -1] : [1] {
        let node = SCNNode()
        node.name = "part \(i)"
        switch part.form {
        case .box(let size):
          let least = CGFloat(size.min())
          node.addChildNode(
            Self.shape(
              SCNBox(
                width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z),
                chamferRadius: least * (part.look == .pad ? 0.42 : 0.2)), part.look))
        case .roll(let radius, let long):
          let roll = Self.shape(
            SCNCapsule(capRadius: CGFloat(radius), height: CGFloat(long)), part.look)
          roll.simdOrientation = about(V3(0, 0, 1), 90)
          node.addChildNode(roll)
        case .stick(let radius, _, _):
          let stick = Self.shape(SCNCylinder(radius: CGFloat(radius), height: 1), part.look)
          if radius < 0.1 { stick.name = "rope" }
          node.addChildNode(stick)
        case .beam(let thick, let end):
          node.addChildNode(
            Self.shape(
              SCNBox(
                width: CGFloat(thick), height: CGFloat(simd_length(end - part.at) + thick * 0.6),
                length: CGFloat(thick), chamferRadius: CGFloat(thick) * 0.16), part.look))
        case .wheel(let radius, let thick):
          let wheel = Self.shape(
            SCNCylinder(radius: CGFloat(radius), height: CGFloat(thick)), part.look)
          wheel.simdOrientation = about(V3(0, 0, 1), 90)
          node.addChildNode(wheel)
        case .ball(let radius):
          let ball = SCNSphere(radius: CGFloat(radius))
          ball.segmentCount = 72
          node.addChildNode(Self.shape(ball, part.look))
        case .stack(let travel):
          let high = max(part.rails, Float(Self.count) * Self.tall + abs(travel))
          for x in [Float(-0.5), 0.5] {
            let rail = Self.shape(SCNCylinder(radius: 0.06, height: CGFloat(high)), .steel)
            rail.simdPosition = V3(x, high / 2, 0)
            node.addChildNode(rail)
          }
          weights += (0..<Self.count).map { _ in
            let weight = Self.shape(
              SCNBox(
                width: 1.8, height: CGFloat(Self.tall) * 0.84, length: 1, chamferRadius: 0.04),
              .steel)
            node.addChildNode(weight)
            return weight
          }
        }
        if part.signed, case .box(let size) = part.form {
          let sign = SCNNode()
          sign.name = Self.sign
          sign.simdPosition.z = size.z / 2 + 0.01
          node.addChildNode(sign)
          node.isHidden = true
        }
        if part.far { node.enumerateChildNodes { piece, _ in piece.categoryBitMask |= Self.far } }
        root.addChildNode(node)
        pieces.append((part, side, node))
      }
    }
  }
  private static func shape(_ geometry: SCNGeometry, _ look: Part.Look) -> SCNNode {
    switch look {
    case .pad, .dark: Gear.shape(geometry, Ink(white: 0.2, alpha: 1))
    case .cloth: Gear.shape(geometry, Ink(white: 0.62, alpha: 1))
    case .frame: Gear.shape(geometry, Ink(white: 0.34, alpha: 1))
    case .moves: Gear.shape(geometry, Ink(white: 0.56, alpha: 1))
    case .white: Gear.shape(geometry, Ink(white: 0.92, alpha: 1))
    case .yellow: Gear.shape(geometry, Ink(red: 0.98, green: 0.93, blue: 0.1, alpha: 1))
    case .band: Gear.shape(geometry, Ink(red: 0.62, green: 0.5, blue: 0.36, alpha: 1))
    case .steel: Gear.shape(geometry, Gear.steel, metal: true)
    }
  }

  /// The pin goes under as many weights as the load asks for. The others stay down, and darker.
  func load(_ kg: Double) {
    lifted = min(Self.count, max(1, Int((kg / Self.each).rounded())))
    for (i, weight) in weights.enumerated() {
      let ink = Ink(white: i % Self.count < lifted ? 0.72 : 0.26, alpha: 1)
      weight.geometry!.firstMaterial!.diffuse.contents = ink
    }
  }

  private func place(_ spot: Part.Spot, _ at: V3, _ side: Float, _ pair: Bool, _ set: Body.Set)
    -> (V3, Turn)
  {
    let still = Turn(ix: 0, iy: 0, iz: 0, r: 1)
    let at = V3(at.x * side, at.y, at.z)
    let s = side > 0 ? "L" : "R"
    func joint(_ name: String) -> V3 {
      if let one = set.place[name] { return one }
      return pair ? set.place[name + s]! : (set.place[name + "L"]! + set.place[name + "R"]!) / 2
    }
    switch spot {
    case .room: return (at, still)
    case .weight: return (V3(top.x * side, top.y, top.z) + at, still)
    case .arm(let axle, let way, let inner, let point):
      let axle = V3(axle.x * side, axle.y, axle.z)
      let line = place(inner, point, side, pair, set).0 - axle
      let (x, y): (V3, V3)
      let z: V3
      switch way {
      case .across:
        z = unit(V3(0, line.y, line.z))
        (x, y) = (V3(1, 0, 0), simd_cross(z, V3(1, 0, 0)))
      case .upright:
        z = unit(V3(line.x, 0, line.z))
        (x, y) = (simd_cross(V3(0, 1, 0), z), V3(0, 1, 0))
      }
      let turn = Turn(simd_float3x3(x, y, z))
      return (axle + turn.act(at), turn)
    case .knot(let end, let long, let pulley):
      let ends = [0, 1].map { set.grips[$0] + set.ends[$0] * end }
      let middle = (ends[0] + ends[1]) / 2
      let half = simd_length(ends[0] - ends[1]) / 2
      let out = max(0, long * long - half * half).squareRoot()
      return (middle + unit(pulley - middle) * out + V3(0, at.y, at.z), still)
    case .rolls(let inner, let point, let y, let back):
      let foot = place(inner, point, side, pair, set).0
      let up = foot.y - y
      let end = V3(foot.x, y, foot.z - (back * back - up * up).squareRoot())
      let z = unit(foot - end)
      let turn = Turn(simd_float3x3(V3(1, 0, 0), simd_cross(z, V3(1, 0, 0)), z))
      return (end + turn.act(at), turn)
    case .tread(let low, let step):
      let steps = ["footL", "footR"].map { name -> (over: Float, done: Float) in
        let from = set.place[name]! - low
        let done = from.z / step.z
        return (from.y - done * step.y, done)
      }
      // Each foot counts for as much as the other is off its step, so the stairs do not jump when
      // one takes over from the other.
      let near = steps[0].done + (steps[1].done - steps[0].done).rounded()
      let (one, two) = (steps[0].over * steps[0].over, steps[1].over * steps[1].over)
      let done = near + (steps[1].done - near) * one / max(one + two, 1e-6)
      return (step * (done - done.rounded(.down)) + at, still)
    case .hands: return ((set.grips[0] + set.grips[1]) / 2 + at, still)
    case .hand:
      let i = side > 0 ? 0 : 1
      return (set.grips[i] + at, set.bars[i] * about(V3(0, 0, 1), 90))
    case .fist:
      let i = side > 0 ? 0 : 1
      return (set.grips[i] + set.ends[i] * at.x * side, still)
    case .limb(let name):
      let turn =
        set.world[name]
        ?? (pair
          ? set.world[name + s]! : simd_slerp(set.world[name + "L"]!, set.world[name + "R"]!, 0.5))
      return (joint(name) + turn.act(at), turn)
    case .joint(let name): return (joint(name) + at, still)
    }
  }
  /// Which part each piece is, and how far from the start the weights are.
  var all: [(part: Part, node: SCNNode)] { pieces.map { ($0.part, $0.node) } }
  private(set) var risen: Float = 0
  private var top = V3.zero

  /// How long the cable is with the weights down, when the parts do not say: as it is at the start.
  private var slack: Float?
  var isLoose: Bool {
    slack == nil && pieces.contains { $0.part.pull.map { $0.slack < 0 } ?? false }
  }
  func fasten(_ start: Body.Set) { slack = drawn(start) }
  private func drawn(_ set: Body.Set) -> Float {
    var drawn: Float = 0
    for (part, side, _) in pieces {
      guard case .stick(let radius, .room, let end) = part.form, radius < 0.1 else { continue }
      switch part.on {
      case .room, .weight: continue
      default:
        drawn = simd_length(
          place(part.on, part.at, side, part.pair, set).0 - V3(end.x * side, end.y, end.z))
      }
    }
    return drawn
  }

  func follow(_ set: Body.Set, at t: Float) {
    let drawn = drawn(set)
    for (part, _, _) in pieces {
      guard case .stack(let travel) = part.form else { continue }
      risen =
        part.pull.map { (drawn - ($0.slack < 0 ? slack ?? drawn : $0.slack)) * $0.share }
        ?? (travel > 0 ? t * travel : (t - 1) * travel)
      top = part.at + V3(0, Float(Self.count) * Self.tall + risen, 0)
    }
    var hung = 0
    for (part, side, node) in pieces {
      let (at, turn) = place(part.on, part.at, side, part.pair, set)
      switch part.form {
      case .stick(_, let spot, let end):
        let end = place(spot, end, side, part.pair, set).0
        node.simdPosition = (at + end) / 2
        node.simdOrientation = Turn(from: V3(0, 1, 0), to: unit(end - at))
        node.simdScale = V3(1, simd_length(end - at), 1)
      case .stack:
        node.simdPosition = at
        node.simdOrientation = about(V3(0, 1, 0), part.yaw * side)
        for (i, weight) in weights[hung..<hung + Self.count].enumerated() {
          let up = (Float(Self.count - i) - 0.5) * Self.tall
          weight.simdPosition.y = up + (i < lifted ? risen : 0)
        }
        hung += Self.count
      case .beam(_, let end):
        let end = V3(end.x * side, end.y, end.z)
        node.simdPosition = (at + end) / 2
        node.simdOrientation = Turn(from: V3(0, 1, 0), to: unit(end - at))
      default:
        node.simdPosition = at
        node.simdOrientation =
          turn * about(V3(0, 1, 0), part.yaw * side) * about(V3(1, 0, 0), part.tilt)
      }
    }
  }
}
