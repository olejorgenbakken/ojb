import SceneKit
import simd

/// Where one arm is: on its way to a point, or along two directions.
struct Arm {
  var hand: V3?  // the wrist, in the room
  var onChest = false  // the point follows the chest instead
  var upper = V3(0.2, -1, 0), fore = V3(0.1, -1, 0.15)
  var elbow = V3(0, 0, -1)  // the way the elbow points
  var grip = V3(0, -1, 0), palm = V3(-1, 0, 0)
}
/// One end of a movement. Lengths are decimetres, angles degrees, left side; the right is mirrored.
struct Pose {
  var hips = V3(0, 0, 0), lean: Float = 0, bend: Float = 0, head: Float = 0
  var arm = Arm()
  var fist: Float = 1
  var foot = V3(1.96, -7.46, 0.19), knee = V3(0.25, 0, 1), toe: Float = 0
}
enum Kit { case none, barbell, dumbbells, cable }
struct Move {
  var name: String, from: Pose, to: Pose, kit: Kit = .none
  var bench: Float?  // the slope of the back rest
  var main: [String], helps: [String]
  var turn: Float = 0.7
  var lower = 2.2, lift = 1.2  // seconds
  /// What to lift today.
  var kg: Double {
    switch name {
    case "Bench press": 82.5
    case "Incline press": 32
    case "Dumbbell bench press": 36
    case "Curl": 14
    case "Hammer curl": 16
    case "Lateral raise": 10
    case "Triceps pushdown": 35
    case "Squat": 110
    case "Romanian deadlift": 90
    default: 70
    }
  }
}

private func about(_ x: V3, _ degrees: Float) -> Turn { Turn(angle: degrees * .pi / 180, axis: x) }
private func unit(_ v: V3) -> V3 { simd_length(v) < 1e-5 ? V3(0, 1, 0) : simd_normalize(v) }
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
  struct Set { var hips: V3, turns: [String: Turn], grips: [V3], bars: [Turn] }

  /// Works out every joint for one pose.
  func solve(_ pose: Pose) -> Set {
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
    let hips = about(x, pose.lean)
    put("hips", hips)
    put("spine", about(x, pose.lean + pose.bend * 0.5))
    put("chest", about(x, pose.lean + pose.bend))
    put("neck", about(x, pose.lean + pose.bend + pose.head * 0.4))
    put("head", about(x, pose.lean + pose.bend + pose.head))
    let chest = world["chest"]!
    var grips: [V3] = []
    var bars: [Turn] = []
    for (s, k) in [("L", Float(1)), ("R", Float(-1))] {
      func flip(_ v: V3) -> V3 { V3(v.x * k, v.y, v.z) }
      let arm = pose.arm
      put("clav" + s, chest)
      put("arm" + s, chest)
      let a = rest["arm" + s]!
      let e = rest["fore" + s]!
      let w = rest["hand" + s]!
      let long = simd_length(e - a)
      let short = simd_length(w - e)
      var up = unit(flip(arm.upper))
      var fore = unit(flip(arm.fore))
      func reach() {
        guard let hand = arm.hand else { return }
        let goal =
          arm.onChest ? place["chest"]! + chest.act(flip(hand) - rest["chest"]!) : flip(hand)
        let from = place["arm" + s]!
        let line = goal - from
        let d = min(simd_length(line), (long + short) * 0.998)
        let way = unit(line)
        let pole = arm.onChest ? chest.act(flip(arm.elbow)) : flip(arm.elbow)
        let out = unit(pole - way * simd_dot(pole, way))
        let along = (long * long - short * short + d * d) / (2 * d)
        let elbow = from + way * along + out * max(0, long * long - along * along).squareRoot()
        up = unit(elbow - from)
        fore = unit(from + way * d - elbow)
      }
      reach()
      // The shoulder blade follows an arm that rises.
      let raised = max(0, simd_dot(chest.inverse.act(up), V3(0, 1, 0)) + 0.1)
      put("clav" + s, chest * about(V3(0, 0, 1), k * raised * 26))
      put("arm" + s, chest)
      reach()
      let restUp = unit(e - a)
      let restFore = unit(w - e)
      var front = fore - up * simd_dot(fore, up)
      if simd_length(front) < 0.08 {
        let pole = flip(arm.elbow)
        front = -(pole - up * simd_dot(pole, up))
      }
      let turnUp = turn(restUp, restFore, to: up, front)
      put("arm" + s, turnUp)
      let hinge = simd_cross(up, front)
      let restHinge = simd_cross(restUp, restFore)
      let turnFore = turn(restFore, restHinge, to: fore, hinge)
      put("fore" + s, turnFore)
      // In rest the fingers follow the forearm and the palm faces down and in.
      let restGrip = unit(rest["f1" + s]! - w)
      let across = rest["thumb" + s]! - rest["f1" + s]!
      let restPalm = unit(simd_cross(restGrip, across)) * k
      let grip = unit(flip(arm.grip))
      let palm = unit(flip(arm.palm))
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
      let curl = unit(simd_cross(grip, palm))
      put("f1" + s, Turn(angle: 1.25 * pose.fist, axis: curl) * turnHand)
      put("f2" + s, Turn(angle: 2.75 * pose.fist, axis: curl) * turnHand)
      put("thumb" + s, Turn(angle: 0.7 * pose.fist, axis: curl) * turnHand)
      grips.append(place["hand" + s]! + grip * 0.72 + palm * 0.34)
      bars.append(Turn(from: V3(0, 1, 0), to: curl * (curl.x + curl.z < 0 ? -1 : 1)))

      put("thigh" + s, hips)
      let h = place["thigh" + s]!
      let kr = rest["shin" + s]!
      let fr = rest["foot" + s]!
      let hr = rest["thigh" + s]!
      let l1 = simd_length(kr - hr)
      let l2 = simd_length(fr - kr)
      let line = flip(pose.foot) - h
      let d = min(simd_length(line), (l1 + l2) * 0.9995)
      let way = unit(line)
      let pole = flip(pose.knee)
      let out = unit(pole - way * simd_dot(pole, way))
      let along = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
      let knee = h + way * along + out * max(0, l1 * l1 - along * along).squareRoot()
      let z = V3(0, 0, 1)
      put("thigh" + s, turn(kr - hr, z, to: knee - h, out))
      put("shin" + s, turn(fr - kr, z, to: h + way * d - knee, out))
      put("foot" + s, about(x, pose.toe))
      put("toe" + s, about(x, 0))
    }
    var turns: [String: Turn] = [:]
    for name in order {
      turns[name] = parent[name].map { world[$0]!.inverse * world[name]! } ?? world[name]!
    }
    return Set(hips: place["hips"]!, turns: turns, grips: grips, bars: bars)
  }
  private func wrap(_ a: Float) -> Float { a > .pi ? a - 2 * .pi : a < -.pi ? a + 2 * .pi : a }

  private func mix(_ a: Pose, _ b: Pose, _ t: Float) -> Pose {
    func m(_ x: V3, _ y: V3) -> V3 { simd_mix(x, y, V3(repeating: t)) }
    func arc(_ x: V3, _ y: V3) -> V3 {
      Turn(ix: 0, iy: 0, iz: 0, r: 1).act(
        unit(Turn(from: unit(x), to: unit(y)).slerp(t).act(unit(x))))
    }
    var p = a
    p.hips = m(a.hips, b.hips)
    p.lean += (b.lean - a.lean) * t
    p.bend += (b.bend - a.bend) * t
    p.head += (b.head - a.head) * t
    p.toe += (b.toe - a.toe) * t
    p.foot = m(a.foot, b.foot)
    p.knee = m(a.knee, b.knee)
    p.arm.hand = a.arm.hand.map { m($0, b.arm.hand!) }
    p.arm.upper = arc(a.arm.upper, b.arm.upper)
    p.arm.fore = arc(a.arm.fore, b.arm.fore)
    p.arm.elbow = m(a.arm.elbow, b.arm.elbow)
    p.arm.grip = arc(a.arm.grip, b.arm.grip)
    p.arm.palm = arc(a.arm.palm, b.arm.palm)
    return p
  }

  /// Stands in one place of the movement, 0 at the start and 1 at the turn.
  @discardableResult func stand(_ move: Move, at t: Float, gear: Gear? = nil) -> Set {
    let set = solve(mix(move.from, move.to, t))
    bones["hips"]!.simdPosition = set.hips
    for (name, turn) in set.turns { bones[name]!.simdOrientation = turn }
    gear?.follow(set)
    return set
  }

  /// Where the movement is after so many seconds, for the watch, which has no keyframes.
  func stand(_ move: Move, after seconds: Double, gear: Gear) {
    let still = 0.35
    let t = seconds.truncatingRemainder(dividingBy: move.lower + move.lift + still * 2)
    func ease(_ x: Double) -> Float {
      let x = max(0, min(1, x))
      return Float(x * x * (3 - 2 * x))
    }
    stand(
      move,
      at: t < move.lower + still
        ? ease(t / move.lower) : 1 - ease((t - move.lower - still) / move.lift), gear: gear)
  }
  #if !os(watchOS)
    /// Plays the movement again and again: slowly with the weight, faster against it.
    func play(_ move: Move, gear: Gear) {
      let steps = 24
      let still = 0.35
      let whole = move.lower + move.lift + still * 2
      var times: [NSNumber] = []
      var sets: [Set] = []
      func add(_ time: Double, _ t: Float) {
        times.append(NSNumber(value: time / whole))
        sets.append(solve(mix(move.from, move.to, t)))
      }
      func ease(_ x: Float) -> Float { x * x * (3 - 2 * x) }
      for i in 0...steps {
        let x = Float(i) / Float(steps)
        add(move.lower * Double(x), ease(x))
      }
      for i in 0...steps {
        let x = Float(i) / Float(steps)
        add(move.lower + still + move.lift * Double(x), 1 - ease(x))
      }
      add(whole, 0)
      func run(_ node: SCNNode, _ path: String, _ values: [Any]) {
        let a = CAKeyframeAnimation(keyPath: path)
        a.values = values
        a.keyTimes = times
        a.duration = whole
        a.repeatCount = .infinity
        a.calculationMode = .linear
        node.addAnimation(SCNAnimation(caAnimation: a), forKey: path)
      }
      func vector(_ v: V3) -> NSValue { NSValue(scnVector3: SCNVector3(v)) }
      func vector(_ q: Turn) -> NSValue {
        NSValue(scnVector4: SCNVector4(q.imag.x, q.imag.y, q.imag.z, q.real))
      }
      run(bones["hips"]!, "position", sets.map { vector($0.hips) })
      for name in order {
        var last = sets[0].turns[name]!
        run(
          bones[name]!, "orientation",
          sets.map { set in
            var q = set.turns[name]!
            if simd_dot(q.vector, last.vector) < 0 { q = Turn(vector: -q.vector) }
            last = q
            return vector(q)
          })
      }
      for (node, spots) in gear.paths(sets.map(\.grips)) {
        run(node, "position", spots.map(vector))
      }
      if gear.nodes.count == 2 {
        for (i, node) in gear.nodes.enumerated() {
          var last = sets[0].bars[i]
          run(
            node, "orientation",
            sets.map { set in
              var q = set.bars[i]
              if simd_dot(q.vector, last.vector) < 0 { q = Turn(vector: -q.vector) }
              last = q
              return vector(q)
            })
        }
      }
    }
  #endif
  func stop(_ gear: Gear) {
    for node in Array(bones.values) + gear.nodes { node.removeAllAnimations() }
  }
}
extension Turn {
  fileprivate func slerp(_ t: Float) -> Turn {
    simd_slerp(Turn(ix: 0, iy: 0, iz: 0, r: 1), self, t)
  }
}

/// What is held and what is leaned on.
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
  /// What goes on each side of a 20 kg bar, heaviest first.
  static func each(side total: Double) -> [Plate] {
    var left = max(0, total - 20) / 2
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

final class Gear {
  let root = SCNNode()
  private(set) var nodes: [SCNNode] = []
  private let kit: Kit
  private var plates: [Plate] = [], rings: [[SCNNode]] = [], heads: [SCNNode] = []

  private static func shape(_ g: SCNGeometry, _ ink: Ink, metal: Bool = false) -> SCNNode {
    let m = SCNMaterial()
    m.lightingModel = .physicallyBased
    m.diffuse.contents = ink
    m.roughness.contents = metal ? 0.32 : 0.5
    m.metalness.contents = metal ? 0.7 : 0
    g.materials = [m]
    return SCNNode(geometry: g)
  }
  private static func lying(_ node: SCNNode, _ x: Float) -> SCNNode {
    node.simdOrientation = about(V3(0, 0, 1), 90)
    node.simdPosition.x = x
    return node
  }
  private static let steel = Ink(white: 0.82, alpha: 1), rubber = Ink(white: 0.2, alpha: 1)

  init(_ move: Move, kg: Double) {
    kit = move.kit
    switch kit {
    case .none: break
    case .barbell:
      let bar = SCNNode()
      bar.addChildNode(
        Self.lying(Self.shape(SCNCylinder(radius: 0.14, height: 13), Self.steel, metal: true), 0))
      for side in [Float(-1), 1] {
        let sleeve = SCNCylinder(radius: 0.25, height: 4)
        bar.addChildNode(
          Self.lying(Self.shape(sleeve, Self.steel, metal: true), side * 8.5))
        let stop = SCNCylinder(radius: 0.4, height: 0.2)
        bar.addChildNode(Self.lying(Self.shape(stop, Self.steel, metal: true), side * 6.5))
      }
      nodes = [bar]
    case .dumbbells:
      nodes = [0, 1].map { _ in
        let dumbbell = SCNNode()
        dumbbell.addChildNode(
          Self.shape(SCNCylinder(radius: 0.16, height: 1.5), Self.steel, metal: true))
        for side in [Float(-1), 1] {
          let head = SCNNode()
          let block = SCNCylinder(radius: 1, height: 1)
          block.radialSegmentCount = 48
          let end = Self.shape(block, Self.rubber)
          end.simdPosition.y = side * 0.5
          let cap = Self.shape(
            SCNCylinder(radius: 0.62, height: 0.04), Self.steel, metal: true)
          cap.simdPosition.y = side * 1.0
          head.addChildNode(end)
          head.addChildNode(cap)
          head.simdPosition.y = side * 0.68
          heads.append(head)
          dumbbell.addChildNode(head)
        }
        return dumbbell
      }
    case .cable:
      let bar = SCNNode()
      bar.addChildNode(
        Self.lying(Self.shape(SCNCapsule(capRadius: 0.17, height: 5), Self.steel, metal: true), 0))
      let rope = Self.shape(SCNCylinder(radius: 0.06, height: 16), Ink(white: 0.6, alpha: 1))
      rope.simdPosition = V3(0, 8, 0)
      rope.name = "rope"
      bar.addChildNode(rope)
      nodes = [bar]
    }
    load(kg)
    nodes.forEach(root.addChildNode)
    if let slope = move.bench {
      func pad(_ long: CGFloat, _ at: V3, _ angle: Float) {
        let n = Self.shape(
          SCNBox(width: 2.8, height: 0.7, length: long, chamferRadius: 0.3), Self.rubber)
        n.simdPosition = at
        n.simdOrientation = about(V3(1, 0, 0), angle)
        root.addChildNode(n)
      }
      let top: Float = -3.75
      let back = about(V3(1, 0, 0), slope).act(V3(0, 0, -1))
      pad(3, V3(0, top - 0.35, 0.6), 0)
      pad(8, V3(0, top - 0.35, -0.9) + back * 4, slope)
      for z in [Float(0.8), -5.5] {
        let leg = Self.shape(
          SCNBox(width: 0.5, height: 3.9, length: 0.5, chamferRadius: 0.1),
          Ink(white: 0.34, alpha: 1))
        leg.simdPosition = V3(0, -6.2, z)
        root.addChildNode(leg)
      }
    }
  }
  /// Puts on what the weight asks for. What is already right stays, and the rest slides off and on.
  func load(_ kg: Double, over seconds: Double = 0) {
    if kit == .dumbbells {
      let size = Float(cbrt(max(kg, 1) / 36))
      slide(seconds) {
        for head in heads { head.simdScale = V3(0.86 * size, 1.05 * size, 0.86 * size) }
      }
      return
    }
    guard kit == .barbell, let bar = nodes.first else { return }
    let wanted = Plate.each(side: kg)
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
    var out = 6.62 + wanted[..<same].reduce(0) { $0 + Float($1.thick) + 0.03 }
    for plate in wanted[same...] {
      let place = out + Float(plate.thick) / 2
      let pair = [Float(-1), 1].map { side -> SCNNode in
        let ring = SCNNode()
        let disc = SCNTube(innerRadius: 0.26, outerRadius: plate.radius, height: plate.thick * 0.8)
        disc.radialSegmentCount = 72
        let rim = SCNTube(
          innerRadius: plate.radius * 0.82, outerRadius: plate.radius, height: plate.thick)
        rim.radialSegmentCount = 72
        let hub = SCNTube(innerRadius: 0.26, outerRadius: 0.5, height: plate.thick * 1.02)
        ring.addChildNode(Self.shape(disc, plate.ink))
        ring.addChildNode(Self.shape(rim, plate.ink))
        ring.addChildNode(Self.shape(hub, Self.steel, metal: true))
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
    if let then { SCNTransaction.completionBlock = { Task { @MainActor in then() } } }
    change()
    SCNTransaction.commit()
  }

  /// How much room it takes. The rope goes up out of the picture and does not count.
  func outline(in node: SCNNode) -> [V3] {
    var all: [V3] = []
    // Room for the largest plates, so the camera stays where it is when the weight changes.
    if kit == .barbell, let bar = nodes.first {
      for step in 0..<12 {
        let angle = Float(step) * .pi / 6
        for x in [Float(-8), 8] {
          all.append(
            node.simdConvertPosition(V3(x, cos(angle) * 2.25, sin(angle) * 2.25), from: bar))
        }
      }
    }
    root.enumerateChildNodes { part, _ in
      guard let shape = part.geometry, part.name != "rope" else { return }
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
  func paths(_ grips: [[V3]]) -> [(SCNNode, [V3])] {
    if nodes.count == 2 {
      return [(nodes[0], grips.map { $0[0] }), (nodes[1], grips.map { $0[1] })]
    }
    return nodes.map { ($0, grips.map { ($0[0] + $0[1]) / 2 }) }
  }
  func follow(_ set: Body.Set) {
    for (node, at) in paths([set.grips]) { node.simdPosition = at[0] }
    if nodes.count == 2 {
      for (i, node) in nodes.enumerated() { node.simdOrientation = set.bars[i] }
    }
  }
}

extension Move {
  static let all: [Move] = [
    bench, incline, curl, pushdown, raise, hammer, squat, hinge, row, dumbbells,
  ]
  static let today: [Move] = [bench, incline, curl, pushdown, raise, hammer]
  static func named(_ name: String) -> Move { all.first { $0.name == name } ?? bench }
  /// At ease, so the arms do not take the width.
  static let standing: Move = {
    var p = Pose()
    p.fist = 0.22
    p.arm = Arm(
      upper: V3(0.38, -1, -0.02), fore: V3(0.3, -1, 0.24), elbow: V3(0.3, 0, -1),
      grip: V3(0.12, -1, 0.2), palm: V3(-1, -0.1, -0.1))
    return Move(name: "Body", from: p, to: p, main: [], helps: [])
  }()
  static let dumbbells: Move = {
    var m = bench
    m.name = "Dumbbell bench press"
    m.kit = .dumbbells
    m.from.arm.hand = V3(2.1, 2.9, -4.4)
    m.to.arm.hand = V3(3.9, -1.5, -3.4)
    return m
  }()
  static let hammer: Move = {
    var m = curl
    m.name = "Hammer curl"
    m.main = ["biceps", "forearm"]
    m.helps = []
    m.turn = 1.0
    m.from.arm.palm = V3(-1, 0, 0)
    m.to.arm.palm = V3(-1, 0, 0)
    return m
  }()

  private static func lying(_ slope: Float) -> Pose {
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
      hand: V3(3.1, 2.75, -4.55), elbow: V3(1, -0.5, 0.45), grip: V3(0, 1, -0.12),
      palm: V3(0, 0.12, 1))
    low.arm = Arm(
      hand: V3(3.3, -1.8, -3.25), elbow: V3(0.9, -1, 0.55), grip: V3(0, 1, -0.12),
      palm: V3(0, 0.12, 1))
    return Move(
      name: "Bench press", from: top, to: low, kit: .barbell, bench: 0, main: ["chest"],
      helps: ["triceps", "deltoids"], turn: 0.75)
  }()
  static let incline: Move = {
    var top = lying(32)
    var low = lying(32)
    top.arm = Arm(
      hand: V3(1.9, 5.1, -3.6), elbow: V3(1, -0.4, 0.4), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
    low.arm = Arm(
      hand: V3(3.7, 0.95, -2.4), elbow: V3(1, -1, 0.3), grip: V3(0, 1, 0), palm: V3(0, 0, 1))
    return Move(
      name: "Incline press", from: top, to: low, kit: .dumbbells, bench: 32, main: ["chest"],
      helps: ["triceps", "deltoids"], turn: 0.75)
  }()
  static let curl: Move = {
    var low = Pose()
    var top = Pose()
    low.arm = Arm(
      upper: V3(0.16, -1, 0.02), fore: V3(0.12, -1, 0.22), elbow: V3(0, 0, -1),
      grip: V3(0.1, -1, 0.2), palm: V3(0, 0.2, 1))
    top.arm = Arm(
      upper: V3(0.16, -1, 0.14), fore: V3(0.1, 0.86, 0.5), elbow: V3(0, 0, -1),
      grip: V3(0.05, 0.8, 0.45), palm: V3(0, 0.45, -0.8))
    return Move(
      name: "Curl", from: low, to: top, kit: .dumbbells, main: ["biceps"], helps: ["forearm"],
      turn: 0.6, lower: 1.3, lift: 2.2)
  }()
  static let pushdown: Move = {
    var top = Pose()
    var low = Pose()
    top.lean = 8
    low.lean = 8
    top.arm = Arm(
      upper: V3(0.05, -1, 0.16), fore: V3(-0.42, 0.35, 0.9), elbow: V3(0, 0, -1),
      grip: V3(-0.2, 0.25, 0.95), palm: V3(0, -1, 0.2))
    low.arm = Arm(
      upper: V3(0.05, -1, 0.1), fore: V3(-0.3, -1, 0.3), elbow: V3(0, 0, -1),
      grip: V3(-0.1, -0.85, 0.6), palm: V3(0, -0.6, -0.85))
    return Move(
      name: "Triceps pushdown", from: top, to: low, kit: .cable, main: ["triceps"], helps: [],
      turn: 2.3, lower: 1.2, lift: 2.2)
  }()
  static let raise: Move = {
    var low = Pose()
    var top = Pose()
    low.arm = Arm(
      upper: V3(0.2, -1, 0.05), fore: V3(0.12, -1, 0.25), elbow: V3(0.2, 0, -1),
      grip: V3(0.1, -1, 0.15), palm: V3(-1, -0.1, 0))
    top.arm = Arm(
      upper: V3(1, -0.04, 0.2), fore: V3(1, -0.08, 0.42), elbow: V3(0, 0.3, -1),
      grip: V3(1, -0.1, 0.4), palm: V3(-0.1, -1, 0))
    return Move(
      name: "Lateral raise", from: low, to: top, kit: .dumbbells, main: ["deltoids"],
      helps: ["trapezius"], turn: 0.4, lower: 1.3, lift: 2.2)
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
      hand: V3(3.0, 5.75, -0.75), onChest: true, elbow: V3(0.35, -1, -0.5), grip: V3(0, 1, -0.2),
      palm: V3(0, 0.1, 1))
    top.arm = arm
    low.arm = arm
    low.arm.grip = V3(0, 0.85, 0.5)
    low.arm.palm = V3(0, -0.5, 0.85)
    return Move(
      name: "Squat", from: top, to: low, kit: .barbell, main: ["quadriceps", "gluteal"],
      helps: ["hamstring", "adductors", "lower-back"], turn: 0.9
    )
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
      upper: V3(0.1, -1, 0.1), fore: V3(0.05, -1, 0.16), elbow: V3(0.3, 0, -1), grip: V3(0, -1, 0),
      palm: V3(0, 0, -1))
    low.arm = top.arm
    low.arm.upper = V3(0.1, -1, -0.12)
    low.arm.fore = V3(0.05, -1, -0.08)
    return Move(
      name: "Romanian deadlift", from: top, to: low, kit: .barbell, main: ["hamstring", "gluteal"],
      helps: ["lower-back", "trapezius", "forearm"], turn: 1.0)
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
      upper: V3(0.12, -1, 0.0), fore: V3(0.08, -1, 0.06), elbow: V3(0.4, 0, -1), grip: V3(0, -1, 0),
      palm: V3(0, 0, -1))
    top.arm = Arm(
      upper: V3(0.42, -0.1, -1), fore: V3(0.0, -1, 0.12), elbow: V3(0.4, 0.4, -1),
      grip: V3(0, -1, 0), palm: V3(0, 0, -1))
    return Move(
      name: "Barbell row", from: low, to: top, kit: .barbell, main: ["upper-back"],
      helps: ["biceps", "trapezius", "lower-back"], turn: 2.2,
      lower: 1.2, lift: 2.0)
  }()
}
