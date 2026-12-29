import SceneKit
import simd

/// The equipment of `Spot.kit` alone, for the pictures that a place is put together from. Most of it
/// is what an exercise has in it, without the body. What cannot be told from something else when it
/// is small is made here, and so is what no exercise has.
enum Things {
  static let all: [(name: String, make: (Body) -> SCNNode)] = [
    ("dumbbell", { _ in dumbbells() }),
    ("barbell", { _ in held(.barbell, 70) }),
    ("ez-bar", { _ in held(.curved, 30) }),
    ("kettlebell", { _ in kettlebell() }),
    ("trap-bar", { _ in tipped(held(.trap, 75)) }),
    ("plate", { _ in plate(V3(0, 2.25, 0)) }),
    ("medicine-ball", { _ in medicineBall() }),
    ("landmine", { _ in landmine() }),
    ("sled", { _ in sled() }),
    ("bench", { _ in bench() }),
    ("adjustable-bench", { room("press incline dumbbells", $0) }),
    ("preacher-bench", { room("curl preacher barbell", $0) }),
    ("back-extension-bench", { room("backext", $0) }),
    ("squat-rack", { _ in rack() }),
    ("pull-up-bar", { room("pullup", $0) }),
    ("dip-bars", { _ in dipBars() }),
    ("box", { _ in box() }),
    ("cable", { cables($0) }),
    ("smith", { smith($0) }),
    ("Leg press", { whole("Leg press", $0) }),
    ("Hack squat", { whole("gym hack", $0) }),
    ("Leg extension", { room("Leg extension", $0) }),
    ("Leg curl", { behind(room("Lying leg curl", $0)) }),
    ("Calf raise", { room("gym calves", $0) }),
    ("Hip machine", { room("gym abduction", $0) }),
    ("Hip thrust", { room("gym thrust", $0) }),
    ("Glute machine", { behind(room("gym kickback", $0)) }),
    ("Chest press", { room("press seated machine", $0) }),
    ("Fly", { room("Machine fly", $0) }),
    ("Shoulder press", { room("overhead seated machine", $0, ended: true) }),
    ("Lateral raise", { room("raise side seated machine", $0) }),
    ("Row", { behind(room("row seated machine", $0)) }),
    ("Pulldown", { behind(whole("pulldown wide", $0)) }),
    ("Assisted pull-up", { assisted($0) }),
    ("Arm curl", { room("curl preacher machine", $0) }),
    ("Triceps machine", { tricepsMachine($0) }),
    ("Back extension", { room("gym back", $0, ended: true) }),
    ("Ab machine", { room("gym crunch", $0, ended: true) }),
    ("Treadmill", { room("run tread", $0) }),
    ("Exercise bike", { room("bike", $0) }),
    ("Air bike", { room("bike air", $0) }),
    ("Rowing machine", { room("rower", $0) }),
    ("Elliptical", { room("elliptical", $0) }),
    ("Stair climber", { behind(room("stairs", $0)) }),
    ("Ski erg", { behind(room("skierg", $0)) }),
    ("band", { _ in tipped(band()) }),
    ("suspension", { _ in suspension() }),
    ("ball", { _ in ball() }),
    ("foam-roller", { _ in foamRoller() }),
    ("slider", { _ in sliders() }),
    ("ropes", { _ in ropes() }),
    ("jump-rope", { _ in jumpRope() }),
    ("ab-wheel", { _ in abWheel() }),
  ]

  /// The name of its picture.
  static func file(_ name: String) -> String {
    "kit-" + name.lowercased().replacingOccurrences(of: " ", with: "-")
  }

  /// Puts it on the floor, and says what to look at from this side and how much of it, so that all
  /// of them fill as much of the picture.
  static func place(_ thing: SCNNode, turn: Float, tilt: Float) -> (middle: V3, size: Float) {
    guard let up = thing.parent else { return (.zero, 1) }
    thing.simdPosition.y += Space.ground - outline(thing, in: up).map(\.y).min()!
    let (side, down) = (Turn(angle: -turn, axis: V3(0, 1, 0)), Turn(angle: tilt, axis: V3(1, 0, 0)))
    let seen = outline(thing, in: up).map { (down * side).act($0) }
    let low = seen.reduce(seen[0]) { simd_min($0, $1) }
    let high = seen.reduce(seen[0]) { simd_max($0, $1) }
    let wide = high - low
    return (
      (down * side).inverse.act((low + high) / 2), max(wide.x, wide.y) * 0.55 + wide.z * 0.15
    )
  }
  private static func outline(_ thing: SCNNode, in up: SCNNode) -> [V3] {
    var all: [V3] = []
    thing.enumerateHierarchy { node, _ in
      guard let shape = node.geometry else { return }
      let half = (V3(shape.boundingBox.max) - V3(shape.boundingBox.min)) / 2
      let points: [V3] =
        if shape is SCNBox {
          [-1, 1].flatMap { x in [-1, 1].flatMap { y in [-1, 1].map { V3(x, y, $0) } } }
        } else {
          (0..<12).flatMap { i -> [V3] in
            let angle = Float(i) * .pi / 6
            let ring = { (y: Float, r: Float) in V3(cos(angle) * r, y, sin(angle) * r) }
            return shape is SCNSphere
              ? [-1.4, -0.7, 0, 0.7, 1.4].map { ring(sin($0), cos($0)) }
              : [ring(-1, 1), ring(1, 1)]
          }
        }
      all += points.map { node.simdConvertPosition($0 * half, to: up) }
    }
    return all
  }

  // MARK: From an exercise

  /// Ended is where the movement ends, for a machine that is told by how it stands then. The
  /// weights are down all the same, since nobody is there.
  private static func gear(_ name: String, _ body: Body, ended: Bool = false) -> Gear {
    var move = Move.all.first { $0.name == name } ?? Patterns.move(name)!
    if ended { move.from = move.to }
    let gear = Gear(move, kg: move.kg)
    body.stand(move, at: 0, gear: gear)
    return gear
  }
  private static func whole(_ name: String, _ body: Body) -> SCNNode {
    thick(gear(name, body).root)
  }
  /// Without what is in the hands.
  private static func room(_ name: String, _ body: Body, ended: Bool = false) -> SCNNode {
    thick(gear(name, body, ended: ended).machine.root)
  }
  /// The other way round, where the weights would stand in front of the seat.
  private static func behind(_ all: SCNNode) -> SCNNode { group([all.turned(180, scale: 1)]) }
  /// The tubes, bars and cables of a frame are thicker than they are, or they are not seen when the
  /// picture is as small as a thumb.
  private static func thick(_ all: SCNNode) -> SCNNode {
    all.enumerateHierarchy { node, _ in
      switch node.geometry {
      case let tube as SCNBox where tube.width == tube.length && tube.width < 0.55:
        (tube.width, tube.length) = (tube.width * 1.5, tube.length * 1.5)
        Finish.measure(tube, tube.firstMaterial!)
      case let rod as SCNCylinder where rod.radius < 0.2 && rod.height > 0.6: rod.radius *= 1.6
      default: break
      }
    }
    return all
  }
  private static func held(_ kit: Kit, _ kg: Double) -> SCNNode {
    var move = Move.standing
    move.kit = kit
    let all = Gear(move, kg: kg).root
    return thick(all)
  }

  // MARK: Made here

  private static let (black, dark, grey, light, cord) = (
    Ink(white: 0.2, alpha: 1), Ink(white: 0.34, alpha: 1), Ink(white: 0.5, alpha: 1),
    Ink(white: 0.66, alpha: 1), Ink(red: 0.62, green: 0.5, blue: 0.36, alpha: 1)
  )
  private static func group(_ parts: [SCNNode]) -> SCNNode {
    let all = SCNNode()
    parts.forEach(all.addChildNode)
    return all
  }
  private static func rod(
    _ from: V3, _ to: V3, _ radius: Float, _ ink: Ink = Gear.steel, metal: Bool = false
  ) -> SCNNode {
    let node = Gear.shape(
      SCNCapsule(
        capRadius: CGFloat(radius), height: CGFloat(simd_length(to - from) + 2 * radius)), ink,
      metal: metal)
    node.simdPosition = (from + to) / 2
    node.simdOrientation = Turn(from: V3(0, 1, 0), to: unit(to - from))
    return node
  }
  private static func bar(_ size: V3, _ at: V3, _ ink: Ink = dark, soft: CGFloat = 0.08) -> SCNNode
  {
    let node = Gear.shape(
      SCNBox(
        width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z),
        chamferRadius: soft), ink)
    node.simdPosition = at
    return node
  }
  /// Round, with its axle across.
  private static func disc(
    _ radius: CGFloat, _ wide: CGFloat, _ at: V3, _ ink: Ink, hole: CGFloat = 0
  ) -> SCNNode {
    let shape: SCNGeometry
    if hole > 0 {
      let tube = SCNTube(innerRadius: hole, outerRadius: radius, height: wide)
      tube.radialSegmentCount = 72
      shape = tube
    } else {
      let rod = SCNCylinder(radius: radius, height: wide)
      rod.radialSegmentCount = 72
      shape = rod
    }
    let node = Gear.shape(shape, ink)
    node.simdPosition = at
    node.simdOrientation = about(V3(0, 0, 1), 90)
    return node
  }
  private static func loop(_ radius: CGFloat, _ thick: CGFloat, _ ink: Ink) -> SCNNode {
    let ring = SCNTorus(ringRadius: radius, pipeRadius: thick)
    (ring.ringSegmentCount, ring.pipeSegmentCount) = (96, 16)
    return Gear.shape(ring, ink)
  }

  private static func dumbbells() -> SCNNode {
    group(
      [Float(-1), 1].map { side in
        var heads: [SCNNode] = []
        let one = Gear.dumbbell(&heads)
        for head in heads { head.simdScale = V3(0.72, 0.9, 0.72) }
        one.simdOrientation = about(V3(0, 1, 0), 12 * side) * about(V3(0, 0, 1), 90)
        one.simdPosition = V3(0.35 * side, 0.72, 0.95 * side)
        return one
      })
  }
  private static func kettlebell() -> SCNNode {
    let bell = Gear.shape(SCNSphere(radius: 1.15), black)
    (bell.geometry as! SCNSphere).segmentCount = 60
    bell.simdPosition.y = 1.08
    let foot = Gear.shape(SCNCylinder(radius: 0.84, height: 0.5), black)
    (foot.geometry as! SCNCylinder).radialSegmentCount = 60
    foot.simdPosition.y = 0.2
    let top: [V3] = [V3(0.62, 1.9, 0), V3(0.74, 2.6, 0), V3(0.5, 3, 0)]
    let handle = zip(top, top.dropFirst()).flatMap { a, b in
      [rod(a, b, 0.19, black), rod(V3(-a.x, a.y, 0), V3(-b.x, b.y, 0), 0.19, black)]
    }
    return group([bell, foot, rod(V3(-0.5, 3, 0), V3(0.5, 3, 0), 0.19, black)] + handle)
  }
  /// Stands on its edge, with the hole for the bar.
  private static func plate(_ at: V3) -> SCNNode {
    let rim = [Float(-1), 1].map { side -> SCNNode in
      let ring = loop(2.05, 0.2, black)
      ring.simdOrientation = about(V3(0, 0, 1), 90)
      ring.simdPosition = at + V3(0.14 * side, 0, 0)
      return ring
    }
    return group(
      rim + [
        disc(2.05, 0.34, at, dark, hole: 0.5),
        disc(0.62, 0.56, at, Gear.steel, hole: 0.28),
      ])
  }
  private static func medicineBall() -> SCNNode {
    let ball = Gear.shape(SCNSphere(radius: 1.35), black)
    (ball.geometry as! SCNSphere).segmentCount = 72
    // A broad belt and a lid at each end, and no lines that cross as on a ball to play with.
    let belt = Gear.shape(SCNCylinder(radius: 1.375, height: 0.62), light)
    let lids = [Float(-1), 1].map { side -> SCNNode in
      let lid = Gear.shape(SCNCylinder(radius: 0.5, height: 0.1), light)
      lid.simdPosition.y = 1.29 * side
      return lid
    }
    for node in [belt] + lids { (node.geometry as! SCNCylinder).radialSegmentCount = 72 }
    let all = group([ball, belt] + lids)
    all.simdOrientation = about(V3(1, 0, 0), 24) * about(V3(0, 0, 1), 20)
    all.simdPosition.y = 1.35
    return group([all])
  }
  private static func ball() -> SCNNode {
    let ball = Gear.shape(SCNSphere(radius: 3.2), light)
    (ball.geometry as! SCNSphere).segmentCount = 96
    let ribs = stride(from: Float(-60), through: 60, by: 20).map { degrees -> SCNNode in
      let up = degrees * .pi / 180
      let rib = loop(CGFloat(3.2 * cos(up)), 0.035, grey)
      rib.simdPosition.y = 3.2 * sin(up)
      return rib
    }
    let all = group([ball] + ribs)
    all.simdPosition.y = 3.2
    return group([all])
  }
  /// One end of a bar in a foot on the floor, and a plate on the other.
  private static func landmine() -> SCNNode {
    let (low, high) = (V3(0, 0.45, -10.4), V3(0, 7, 10.4))
    let way = unit(high - low)
    let plate = Gear.shape(SCNCylinder(radius: 2.25, height: 0.6), black)
    (plate.geometry as! SCNCylinder).radialSegmentCount = 72
    plate.simdPosition = high - way * 3.6
    plate.simdOrientation = Turn(from: V3(0, 1, 0), to: way)
    return group([
      bar(V3(3.4, 0.24, 3.4), V3(0, 0.12, -10.4)),
      rod(V3(0, 0.3, -10.4), V3(0, 0.75, -10.4), 0.4, dark),
      rod(low, low + way * 3, 0.4, dark), rod(low, high, 0.22, metal: true),
      rod(high - way * 4.2, high, 0.32, metal: true), plate,
    ])
  }
  /// Two runners, two posts to push and a plate between them.
  private static func sled() -> SCNNode {
    var parts = [bar(V3(4.2, 0.3, 3.4), V3(0, 0.75, 0))]
    for x in [Float(-2), 2] {
      parts += [
        bar(V3(0.5, 0.5, 7), V3(x, 0.3, 0)),
        rod(V3(x, 0.4, 3.4), V3(x, 1.2, 4.3), 0.25, dark),
        rod(V3(x, 0.5, -2.6), V3(x, 8, -2.6), 0.24, metal: true),
      ]
    }
    parts.append(rod(V3(0, 0.9, 0), V3(0, 3, 0), 0.25, metal: true))
    for y in [Float(1.2), 1.75] {
      let plate = Gear.shape(SCNCylinder(radius: 1.75, height: 0.46), black)
      (plate.geometry as! SCNCylinder).radialSegmentCount = 72
      plate.simdPosition = V3(0, y, 0)
      parts.append(plate)
    }
    return group(parts)
  }
  /// One flat pad on two legs.
  private static func bench() -> SCNNode {
    group([
      bar(V3(3, 0.8, 12.4), V3(0, 4.1, 0), black, soft: 0.25),
      bar(V3(0.55, 0.55, 10), V3(0, 3.45, 0)), bar(V3(0.55, 3.2, 0.55), V3(0, 1.7, 4)),
      bar(V3(0.55, 3.2, 0.55), V3(0, 1.7, -4)), bar(V3(4.6, 0.5, 0.55), V3(0, 0.25, 4)),
      bar(V3(3.4, 0.5, 0.55), V3(0, 0.25, -4)), bar(V3(0.55, 0.5, 8), V3(0, 0.25, 0)),
    ])
  }
  /// Two rods at the height of the ribs, on a deep foot.
  private static func dipBars() -> SCNNode {
    group(
      [Float(-1), 1].flatMap { side -> [SCNNode] in
        let x = 2.75 * side
        return [
          bar(V3(0.55, 0.55, 9.4), V3(x, 0.28, 0)), bar(V3(0.55, 13, 0.55), V3(x, 6.5, -3.4)),
          rod(V3(x, 13.2, -3.6), V3(x, 13.2, 3.2), 0.28, metal: true),
          rod(V3(x, 0.5, 2.8), V3(x, 13, 2.4), 0.24, dark),
        ]
      } + [bar(V3(5.5, 0.55, 0.55), V3(0, 0.28, -4.4)), bar(V3(5.5, 0.55, 0.55), V3(0, 8, -3.4))])
  }
  /// Bars to hang from and to press on, a pad for the knees and weights that push it up.
  private static func assisted(_ body: Body) -> SCNNode {
    var move = Move.standing
    move.parts = Room.column(-6.6, travel: 1, out: 1)
    let gear = Gear(move, kg: 40)
    body.stand(move, at: 0, gear: gear)
    let floor = Space.ground
    let y = { (up: Float) in floor + up }
    var parts = [
      bar(V3(4.4, 0.7, 2.8), V3(0, y(7), -0.6), black, soft: 0.25),
      bar(V3(0.6, 0.5, 4.6), V3(0, y(6.4), -2.8)), bar(V3(7, 0.55, 0.55), V3(0, y(21.6), -3.4)),
      bar(V3(7, 0.55, 0.55), V3(0, y(0.28), -3.4)), bar(V3(7, 0.55, 0.55), V3(0, y(0.28), 4)),
      bar(V3(4, 0.4, 2), V3(0, y(2.4), 2.6)),
    ]
    for side in [Float(-1), 1] {
      let x = 3.4 * side
      parts += [
        bar(V3(0.6, 21.6, 0.6), V3(x, y(10.8), -3.4)), bar(V3(0.6, 0.55, 8), V3(x, y(0.28), 0.2)),
        rod(V3(x, y(12.6), -3.4), V3(x, y(12.6), 1.4), 0.3, black),
        rod(V3(x, y(21.6), -3.4), V3(x, y(21.6), 0.4), 0.28, dark),
        rod(V3(x, y(21.6), 0.4), V3(x * 1.35, y(21), 0.4), 0.3, black),
        rod(V3(1.2 * side, y(21.6), -3.4), V3(1.2 * side, y(21.6), 0.6), 0.3, black),
        bar(V3(0.4, 2.4, 0.4), V3(1.9 * side, y(1.2), 2.6)),
      ]
    }
    let all = thick(gear.root)
    parts.forEach(all.addChildNode)
    return all
  }
  /// One soft block with a hole to lift it by.
  private static func box() -> SCNNode {
    group([
      bar(V3(6, 5.1, 5), V3(0, 2.55, 0), dark, soft: 0.3),
      rod(V3(-0.6, 3.6, 2.3), V3(0.6, 3.6, 2.3), 0.3, black),
    ])
  }
  /// With hooks on the bar, and a stop on each rod that catches it.
  private static func smith(_ body: Body) -> SCNNode {
    let all = whole("squat smith", body)
    let seen = outline(all, in: group([all]))
    let ends = seen.filter { abs($0.x) > 7 }.map(\.y)
    let y = ends.reduce(0, +) / Float(max(1, ends.count))
    let rods = seen.filter { abs(abs($0.x) - 5.6) < 0.3 && $0.y > 12 }
    let z = rods.map(\.z).max() ?? 0
    for x in [Float(-4.9), 4.9] {
      all.addChildNode(bar(V3(0.34, 1.3, 1.5), V3(x, y, z - 0.4), black))
    }
    for x in [Float(-5.6), 5.6] {
      all.addChildNode(disc(0.4, 0.7, V3(x, -2.6, z), black))
      all.addChildNode(bar(V3(0.9, 0.9, 0.9), V3(x, -2.6, z), black))
      // Pegs just behind the rod, where a hook on the bar takes hold.
      all.addChildNode(bar(V3(0.4, 20.6, 0.3), V3(x, 2.4, z - 1.3), dark))
      for i in 0..<8 {
        let up = -5.4 + Float(i) * 2.2
        all.addChildNode(
          rod(V3(x, up, z - 1.3), V3(x, up, z - 0.6), 0.14, metal: true))
      }
    }
    return all
  }
  /// Tipped towards the one who looks, so the frame around the legs is seen.
  private static func tipped(_ all: SCNNode) -> SCNNode {
    let inner = group([all])
    inner.simdOrientation = about(V3(1, 0, 0), 42)
    return group([inner])
  }
  /// A tower with weights on each side, a beam between them and a handle on each cable.
  private static func cables(_ body: Body) -> SCNNode {
    let (x, top): (Float, Float) = (7.6, 15.4)
    var move = Move.standing
    move.parts  // No cable is measured here, so the weights are down.
    =
      Room.sides(x: x, z: 0, top: top, slack: 0).dropLast() + [
        Room.beam(V3(-x, top, 0), V3(x, top, 0), 0.5)
      ]
    let gear = Gear(move, kg: 40)
    body.stand(move, at: 0, gear: gear)
    let all = thick(gear.root)
    for side in [Float(-1), 1] {
      let (from, to) = (V3((x - 1) * side, 5.4, 0), V3((x - 1.5) * side, 2.6, 0))
      let ends = [to + V3(-0.8, -1.3, 0), to + V3(0.8, -1.3, 0)]
      all.addChildNode(rod(from, to, 0.09))
      // The wheel sits on a sledge that is set at any height.
      all.addChildNode(bar(V3(0.9, 1.7, 2.6), V3((x - 0.3) * side, 5.6, 0), grey))
      let wheel = disc(0.62, 0.3, V3((x - 1) * side, 5.7, 0), Gear.steel)
      wheel.simdOrientation = about(V3(0, 1, 0), 90) * about(V3(0, 0, 1), 90)
      all.addChildNode(wheel)
      for end in ends { all.addChildNode(rod(to, end, 0.12, black)) }
      all.addChildNode(rod(ends[0], ends[1], 0.27, black))
    }
    return all
  }
  /// The seat with a slanted pad in front of it, and an arm that is pressed down from an axle beside
  /// the elbows. The weights stand behind the back.
  private static func tricepsMachine(_ body: Body) -> SCNNode {
    let hub = V3(2.3, -1, 3.6)
    let hand = V3(1.7, 1.5, 6)
    var pads = Part(form: .box(V3(3.4, 0.6, 2.8)), at: V3(0, -0.9, 3.5))
    pads.tilt = -28
    var turns = Part(form: .wheel(0.42, 0.4), at: hub, look: .steel, pair: true)
    turns.axle = true
    // The arms stick out in front of the pad, with a grip that stands up on each.
    var arms = [
      Room.beam(hub, V3(2.3, hand.y - 0.9, hand.z), 0.34, pair: true),
      Room.beam(V3(-2.3, hand.y - 0.9, hand.z), V3(2.3, hand.y - 0.9, hand.z), 0.34),
    ]
    for i in arms.indices { arms[i].look = .moves }
    var move = Move.standing
    move.parts =
      Room.chair(back: -6) + Room.column(-4.6, travel: 1, out: 1) + arms + [
        pads, turns, Room.beam(V3(0, Room.low, 3.5), V3(0, -1.4, 3.5), 0.5), Room.foot(3.5, 1.8),
        Room.rail(1.2, 3.5),
        Room.beam(V3(-2.3, hub.y, hub.z), hub, axle: true),
        Part(
          form: .stick(0.24, to: .room, hand + V3(0, 0.9, 0.3)), at: hand - V3(0, 0.9, 0),
          look: .dark, pair: true),
      ]
    let gear = Gear(move, kg: 40)
    body.stand(move, at: 0, gear: gear)
    return thick(gear.root)
  }
  /// A flat, wide loop that lies on its edge in a soft fold.
  private static func band() -> SCNNode {
    let at = { (i: Int) -> V3 in
      let angle = Float(i) / 72 * 2 * .pi
      let fold = 1.5 - 0.75 * cos(2 * angle) * cos(angle)
      return V3(3 * cos(angle), 0.3, fold * sin(angle) + 0.45 * sin(2 * angle))
    }
    return group(
      (0..<72).map { i in
        let (from, to) = (at(i), at(i + 1))
        let piece = bar(
          V3(0.09, 0.62, simd_length(to - from) * 1.12), (from + to) / 2, cord, soft: 0.02)
        piece.simdOrientation = Turn(from: V3(0, 0, 1), to: unit(to - from))
        // It is one band, so where two pieces meet is not an edge.
        Finish.measure(SCNSphere(radius: 1), piece.geometry!.firstMaterial!)
        return piece
      })
  }
  /// Two straps from one place above, with a handle and a loop for the foot on each.
  private static func suspension() -> SCNNode {
    let top = V3(0, 9, 0)
    var parts = [rod(top, top + V3(0, 1.2, 0), 0.16, black), disc(0.4, 0.3, top, Gear.steel)]
    for side in [Float(-1), 1] {
      let end = V3(1.7 * side, 2.6, 0)
      let (left, right) = (end + V3(-0.75, -1.5, 0), end + V3(0.75, -1.5, 0))
      parts += [
        rod(top, end, 0.13, black), rod(end, left, 0.08, black), rod(end, right, 0.08, black),
        rod(left, right, 0.22, grey),
      ]
    }
    return group(parts)
  }
  private static func foamRoller() -> SCNNode {
    // Broad flat rings with narrow grooves between them, on a hard tube.
    let rings = [Float(-1.74), -0.58, 0.58, 1.74].map {
      disc(0.86, 1.04, V3($0, 0.86, 0), black, hole: 0.55)
    }
    return group(
      [
        disc(0.8, 4.5, V3(0, 0.86, 0), dark, hole: 0.55),
        disc(0.57, 4.7, V3(0, 0.86, 0), light, hole: 0.47),
      ] + rings)
  }
  private static func sliders() -> SCNNode {
    // Long and thin with a soft top, so they are not taken for plates. One leans on the other.
    let one = { (at: V3, tilt: Float) -> SCNNode in
      let parts = [(Float(1), Float(0), Float(0.09), black), (0.86, 0.08, 0.1, light)].map {
        size, up, high, ink -> SCNNode in
        let node = Gear.shape(SCNCylinder(radius: CGFloat(size), height: CGFloat(high)), ink)
        (node.geometry as! SCNCylinder).radialSegmentCount = 72
        node.simdPosition.y = up
        return node
      }
      let all = group(parts)
      all.simdScale = V3(1.5, 1, 0.85)
      all.simdPosition = at
      all.simdOrientation = about(V3(0, 1, 0), 20) * about(V3(1, 0, 0), tilt)
      return all
    }
    return group([one(V3(0.2, 0.05, 0.7), 0), one(V3(-0.3, 0.62, -0.62), 52)])
  }
  /// Two thick ones from a post, on their way up and down.
  private static func ropes() -> SCNNode {
    var parts = [
      rod(V3(0, 0.3, -6), V3(0, 2, -6), 0.35, dark), bar(V3(2.4, 0.3, 2.4), V3(0, 0.15, -6)),
    ]
    for side in [Float(-1), 1] {
      let line = (0...36).map { i -> V3 in
        let t = Float(i) / 36
        let wave = sin(t * 4 * .pi + (side > 0 ? 0 : .pi)) * 1.1 * min(1, t * 3)
        return V3(side * (0.3 + 1.6 * t), 1.4 + wave, -6 + 12 * t)
      }
      parts += zip(line, line.dropFirst()).map { rod($0, $1, 0.24, cord) }
      let end = line.last!
      parts.append(rod(end, end + V3(0.06 * side, 0.2, 1), 0.3, black))
    }
    return group(parts)
  }
  /// Four posts, a bar on two hooks and arms that catch it.
  private static func rack() -> SCNNode {
    let weight = held(.barbell, 70)
    let seen = outline(weight, in: group([weight]))
    let middle = seen.reduce(V3.zero, +) / Float(seen.count)
    let (x, z): (Float, Float) = (5.4, 5.6)
    var parts = [weight]
    for side in [Float(-1), 1] {
      for end in [Float(-1), 1] {
        parts.append(bar(V3(0.6, 22, 0.6), V3(x * side, 11, z * end)))
        parts.append(
          bar(V3(2 * x, 0.6, 0.6), V3(0, side > 0 ? 21.7 : 0.3, z * end * (side > 0 ? 1 : -1))))
      }
      parts += [
        bar(V3(0.6, 0.6, 2 * z), V3(x * side, 0.3, 0)),
        bar(V3(0.6, 0.6, 2 * z), V3(x * side, 21.7, 0)),
        bar(V3(0.5, 0.5, 2 * z), V3(x * side, 6.5, 0), black),
        bar(V3(0.5, 0.4, 1.4), V3(x * side, 13, z + 0.9), black),
        bar(V3(0.5, 1.3, 0.3), V3(x * side, 13.5, z + 1.5), black),
      ]
    }
    weight.simdPosition += V3(0, 13.45, z + 0.9) - middle
    return group(parts)
  }
  /// A cord in a loose loop between two handles.
  private static func jumpRope() -> SCNNode {
    // Long enough to jump over, so it lies in more than one round.
    let line = (0...150).map { i -> V3 in
      let t = Float(i) / 150
      let angle = 0.35 + t * (4 * .pi - 0.7)
      let wide = 2.5 + 0.35 * sin(t * 2 * .pi)
      return V3(wide * sin(angle), 0.12 + 0.12 * sin(t * .pi), 1.7 * cos(angle) - 0.4 + 0.3 * t)
    }
    var parts = zip(line, line.dropFirst()).map { rod($0, $1, 0.075, cord) }
    for (end, side) in [(line[0], Float(1)), (line.last!, -1)] {
      let grip = end + V3(0.5 * side, 0.12, 1.7)
      parts += [
        rod(end, end + V3(0.06 * side, 0.06, 0.3), 0.075, cord),
        rod(end + V3(0.06 * side, 0.06, 0.3), grip, 0.17, black),
      ]
    }
    return group(parts)
  }
  /// One wheel with a handle on each side.
  private static func abWheel() -> SCNNode {
    let y: Float = 0.95
    return group([
      disc(0.95, 0.5, V3(0, y, 0), black), disc(0.62, 0.56, V3(0, y, 0), grey),
      rod(V3(-2, y, 0), V3(2, y, 0), 0.13, metal: true),
      rod(V3(-2.1, y, 0), V3(-0.75, y, 0), 0.24, black),
      rod(V3(0.75, y, 0), V3(2.1, y, 0), 0.24, black),
    ])
  }
}

extension SCNNode {
  /// About what is upright, around its own middle.
  fileprivate func turned(_ degrees: Float, scale: Float) -> SCNNode {
    simdOrientation = about(V3(0, 1, 0), degrees)
    simdScale = V3(repeating: scale)
    return self
  }
}
