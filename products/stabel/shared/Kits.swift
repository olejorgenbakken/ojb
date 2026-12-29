import SceneKit
import simd

/// Everything else a hand can hold.
extension Gear {
  private static func rod(_ from: V3, _ to: V3, _ radius: Float = Grip.radius) -> SCNNode {
    let node = shape(
      SCNCylinder(radius: CGFloat(radius), height: CGFloat(simd_length(to - from))), steel,
      metal: true)
    node.simdPosition = (from + to) / 2
    node.simdOrientation = Turn(from: V3(0, 1, 0), to: unit(to - from))
    return node
  }
  /// The handle lies across at the origin and the bell hangs down from it. It grows with the load.
  private func kettlebell(wide: Float) -> SCNNode {
    let node = SCNNode()
    node.addChildNode(Self.rod(V3(-wide, 0, 0), V3(wide, 0, 0)))
    for side in [Float(-1), 1] {
      node.addChildNode(Self.rod(V3(wide * side, 0.06, 0), V3(0.52 * side, -0.95, 0), 0.13))
    }
    let bell = Self.shape(SCNSphere(radius: 1), Self.rubber)
    (bell.geometry as! SCNSphere).segmentCount = 48
    heads.append(bell)
    node.addChildNode(bell)
    return node
  }

  func hold(_ kit: Kit) -> [SCNNode] {
    let node = SCNNode()
    switch kit {
    case .dumbbell, .goblet: return [Self.dumbbell(&heads)]
    case .kettlebell: return [kettlebell(wide: 0.64)]
    case .kettlebells: return [kettlebell(wide: 0.64), kettlebell(wide: 0.64)]
    case .bell: return [kettlebell(wide: 0.95)]
    case .plate:
      let disc = Self.shape(
        SCNCylinder(radius: CGFloat(Self.disc), height: 0.36), Ink(white: 0.3, alpha: 1))
      (disc.geometry as! SCNCylinder).radialSegmentCount = 72
      heads = [disc]
      node.addChildNode(disc)
    case .ball:
      let ball = Self.shape(SCNSphere(radius: CGFloat(Self.ball)), Ink(white: 0.26, alpha: 1))
      (ball.geometry as! SCNSphere).segmentCount = 60
      node.addChildNode(ball)
    case .stick: node.addChildNode(Self.rod(V3(-6, 0, 0), V3(6, 0, 0)))
    case .landmine:
      node.addChildNode(Self.rod(V3(-Self.long, 0, 0), V3(1.2, 0, 0)))
      for (radius, x) in [(Float(1.65), Float(-1.5)), (0.4, -1.25)] {
        let plate = Self.shape(
          SCNCylinder(radius: CGFloat(radius), height: radius > 1 ? 0.4 : 0.2),
          radius > 1 ? Ink(white: 0.3, alpha: 1) : Self.steel)
        plate.simdOrientation = about(V3(0, 0, 1), 90)
        plate.simdPosition.x = x
        node.addChildNode(plate)
      }
    case .trap:
      let corners = [
        V3(5.4, 0, 0), V3(2.7, 0, 3.6), V3(-2.7, 0, 3.6), V3(-5.4, 0, 0), V3(-2.7, 0, -3.6),
        V3(2.7, 0, -3.6),
      ]
      for (i, corner) in corners.enumerated() {
        node.addChildNode(Self.rod(corner, corners[(i + 1) % 6]))
      }
      for side in [Float(-1), 1] {
        node.addChildNode(Self.rod(V3(3.2 * side, 0, -2.93), V3(3.2 * side, 0, 2.93)))
        node.addChildNode(Self.rod(V3(5.4 * side, 0, 0), V3(10 * side, 0, 0), 0.25))
      }
    default: break
    }
    return [node]
  }
  static let disc: Float = 1.65, ball: Float = 1.35
  /// How long a bar is from the hands to the floor at its other end.
  static let long: Float = 17.5

  func grow(_ kit: Kit, _ kg: Double) {
    for head in heads {
      switch kit {
      case .kettlebell, .kettlebells, .bell:
        let size = 0.95 * Float(cbrt(max(kg, 4) / 16))
        head.simdScale = V3(repeating: size)
        head.simdPosition.y = -size - 0.72
      case .plate: head.simdScale.y = Float(max(0.6, min(2, kg / 12)))
      default: break
      }
    }
  }

  /// Puts what is held where the hands are. False when it goes with the bars.
  func carry(_ kit: Kit, _ set: Body.Set) -> Bool {
    // With the hands far apart only the left one holds it.
    let one =
      [.bell, .goblet, .plate, .ball].contains(kit)
      && simd_length(set.grips[0] - set.grips[1]) > 3
      || kit == .landmine && simd_length(set.grips[0] - set.grips[1]) > 1.8
    let middle = one ? set.grips[0] : (set.grips[0] + set.grips[1]) / 2
    let across = one ? set.bars[0].act(V3(0, 1, 0)) : unit(set.grips[0] - set.grips[1])
    let down = V3(0, -1, 0)
    func ease(_ x: Float, _ a: Float, _ b: Float) -> Float {
      let t = max(0, min(1, (x - a) / (b - a)))
      return t * t * (3 - 2 * t)
    }
    /// Across is where the handle lies, and the bell hangs this way.
    func hang(_ node: SCNNode, _ at: V3, _ across: V3, _ way: V3) {
      let y = unit(-(way - across * simd_dot(way, across)))
      node.simdPosition = at
      node.simdOrientation = Turn(simd_float3x3(across, y, simd_cross(across, y)))
    }
    switch kit {
    case .dumbbell:
      nodes[0].simdPosition = set.grips[0]
      nodes[0].simdOrientation = set.bars[0]
    case .kettlebell, .kettlebells:
      for (i, node) in nodes.enumerated() {
        // It hangs from a hand that points down, and rests on the forearm of one that points up.
        let up = ease(set.hands[i].y, 0.25, 0.8)
        let way = set.hands[i] * (1 - up) - set.palms[i] * up
        hang(node, set.grips[i], set.ends[i], way)
      }
    case .bell:
      let hand = unit(set.hands[0] + set.hands[1])
      let up = ease(hand.y, 0.2, 0.7)
      hang(nodes[0], middle, across, hand * (1 - up) + down * up)
    case .goblet:
      // It hangs from the hands, and lies along the chest of someone who lies down.
      let up = set.world["chest"]!.act(-down)
      let lies = ease(set.world["chest"]!.act(V3(0, 0, 1)).y, 0.05, 0.3)
      let isClose = 1 - ease(simd_length(middle - set.place["chest"]!), 3.5, 5)
      let way = unit(simd_mix(down, -up, V3(repeating: lies * isClose)))
      nodes[0].simdPosition = middle + way * 0.8
      nodes[0].simdOrientation = Turn(from: down, to: way)
    case .plate:
      let hand = unit(set.hands[0] + set.hands[1])
      hang(nodes[0], middle, across, unit(simd_cross(across, hand)))
    case .ball: nodes[0].simdPosition = middle
    case .barbell, .stick, .trap:
      nodes[0].simdPosition = middle
      nodes[0].simdOrientation = Turn(from: V3(1, 0, 0), to: across)
    case .landmine:
      // The other end stays in its corner.
      nodes[0].simdPosition = middle
      let corner = V3(
        0, Room.low, middle.z + (Self.long * Self.long - pow(middle.y - Room.low, 2)).squareRoot())
      nodes[0].simdOrientation = Turn(from: V3(-1, 0, 0), to: unit(corner - middle))
    default: return false
    }
    return true
  }
}
