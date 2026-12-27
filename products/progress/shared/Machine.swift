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
    /// Weights on a machine. As many as the load asks for are lifted this far, or with a minus
    /// let down this far.
    case stack(Float)
  }
  /// What it follows.
  enum Spot {
    case room
    /// Between the hands, or in each of them.
    case hands, hand
    /// Out of the end of each fist: x is how far, and with a minus on the side of the thumb.
    case fist
    /// Turns with the bone.
    case limb(String)
    /// Goes where the bone begins, but keeps its own angle.
    case joint(String)
  }
  enum Look { case pad, frame, steel }
  var form: Form, on = Spot.room, at: V3, tilt: Float = 0, look = Look.pad
  /// One on each side. Otherwise one in the middle.
  var pair = false
}

/// Everything in the room that is not in the hands.
final class Machine {
  let root = SCNNode()
  private var pieces: [(part: Part, side: Float, node: SCNNode)] = []
  private var weights: [SCNNode] = [], lifted = 1

  private static let each = 5.0, tall: Float = 0.24, count = 20

  init(_ parts: [Part]) {
    for (i, part) in parts.enumerated() {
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
        case .stack(let travel):
          for x in [Float(-0.5), 0.5] {
            let rail = Self.shape(
              SCNCylinder(
                radius: 0.06, height: CGFloat(Float(Self.count) * Self.tall + abs(travel))),
              .steel)
            rail.simdPosition = V3(x, (Float(Self.count) * Self.tall + abs(travel)) / 2, 0)
            node.addChildNode(rail)
          }
          weights = (0..<Self.count).map { _ in
            let weight = Self.shape(
              SCNBox(
                width: 1.8, height: CGFloat(Self.tall) * 0.84, length: 1, chamferRadius: 0.04),
              .steel)
            node.addChildNode(weight)
            return weight
          }
        }
        root.addChildNode(node)
        pieces.append((part, side, node))
      }
    }
  }
  private static func shape(_ geometry: SCNGeometry, _ look: Part.Look) -> SCNNode {
    switch look {
    case .pad: Gear.shape(geometry, Ink(white: 0.2, alpha: 1))
    case .frame: Gear.shape(geometry, Ink(white: 0.34, alpha: 1))
    case .steel: Gear.shape(geometry, Gear.steel, metal: true)
    }
  }

  /// The pin goes under as many weights as the load asks for. The others stay down, and darker.
  func load(_ kg: Double) {
    lifted = min(Self.count, max(1, Int((kg / Self.each).rounded())))
    for (i, weight) in weights.enumerated() {
      let ink = Ink(white: i < lifted ? 0.72 : 0.26, alpha: 1)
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
  func follow(_ set: Body.Set, at t: Float) {
    for (part, side, node) in pieces {
      let (at, turn) = place(part.on, part.at, side, part.pair, set)
      switch part.form {
      case .stick(_, let spot, let end):
        let end = place(spot, end, side, part.pair, set).0
        node.simdPosition = (at + end) / 2
        node.simdOrientation = Turn(from: V3(0, 1, 0), to: unit(end - at))
        node.simdScale = V3(1, simd_length(end - at), 1)
      case .stack(let travel):
        node.simdPosition = at
        let height = travel > 0 ? t * travel : (t - 1) * travel
        for (i, weight) in weights.enumerated() {
          let up = (Float(Self.count - i) - 0.5) * Self.tall
          weight.simdPosition.y = up + (i < lifted ? height : 0)
        }
      default:
        node.simdPosition = at
        node.simdOrientation = turn * about(V3(1, 0, 0), part.tilt)
      }
    }
  }
}
