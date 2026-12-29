import SceneKit
import simd

/// The exercises before and after the one that is shown. They stand whole and still far behind it.
/// When the exercise changes the ring draws in, turns and goes out again, so the camera can stand
/// where it is and nothing is taken apart.
final class Ring {
  /// One that waits, and how much it lifts.
  struct Figure {
    var move: Move, kg: Double
    fileprivate var key: String { move.name }
  }
  /// Those on each side. Without them the ring still turns, with nobody waiting.
  struct Around {
    var next: Figure?, last: Figure?
  }
  let root = SCNNode()
  /// Two stand behind, a third of the way round on each side.
  private static let step: Float = 2 * .pi / 3, seconds: Float = 1.6
  /// How wide and how deep it is: while an exercise is shown, and in the middle of a turn.
  private static let far = SIMD2<Float>(17, 47), near = SIMD2<Float>(11, 28)
  /// How much further out the ring goes in a turn, so that wide machines do not meet.
  private var wider: Float = 0
  /// How far ahead the one that comes is, so that there is always a whole one to look at.
  private static let ahead: Float = 0.02
  /// Each stands on a round platform of rubber, this wide and this high.
  static let wide: Float = 8.6, high: Float = 0.3

  /// A body with its equipment, and how much is left of its colours.
  private final class Statue {
    let key: String, node = SCNNode(), side: Float, reach: Float
    /// Where it stands on the floor, before the camera has moved.
    var at = V3.zero
    /// How much of it is seen, where another takes its place.
    var seen: Float = 1
    private let skin: SCNMaterial, tools: Colours
    init(_ key: String, _ body: Body, _ gear: Gear, side: Float, middle: Float?) {
      (self.key, self.side) = (key, side)
      node.name = key
      let cast = body.cast(in: body.root)
      skin = cast.geometry!.firstMaterial!
      tools = Colours(gear.root)
      let stand = SCNNode()
      stand.addChildNode(cast)
      stand.addChildNode(gear.root)
      // It turns about its own middle, as the one in front does.
      let skinned = body.outline(in: body.root)
      let deep = (skinned + gear.outline(in: stand)).map(\.z)
      let center = middle ?? (deep.min()! + deep.max()!) / 2
      reach = Ring.reach(skinned, gear, in: stand, middle: center)
      stand.simdPosition.z = -center
      stand.simdPosition = Turn(angle: -side, axis: V3(0, 1, 0)).act(stand.simdPosition)
      stand.simdEulerAngles.y = -side
      node.addChildNode(stand)
      node.addChildNode(Ring.platform())
    }
    func pale(_ much: Float) {
      skin.setValue(much, forKey: "left")
      tools.pale(much)
    }
  }
  /// The colours of the equipment, which only the one in front has.
  final class Colours {
    private let all: [(material: SCNMaterial, ink: V3)]
    init(_ root: SCNNode) {
      var found: [(SCNMaterial, V3)] = []
      root.enumerateHierarchy { node, _ in
        if let material = node.geometry?.firstMaterial, let ink = material.diffuse.contents as? Ink
        {
          found.append((material, ink.parts))
        }
      }
      all = found
    }
    func pale(_ much: Float) {
      for (material, ink) in all {
        let grey = V3(repeating: simd_dot(ink, V3(0.3, 0.59, 0.11)))
        material.diffuse.contents = Space.ink(simd_mix(ink, grey, V3(repeating: much)))
      }
    }
  }
  private struct Way {
    var statue: Statue, from: Float, to: Float
    /// One takes the place of another behind the others: false comes, and true goes.
    var goes: Bool?
  }
  private var next: Statue?, last: Statue?, left: Statue?
  private var ways: [Way] = [], clock: Float = 0, sign: Float = 1
  private var comes: Colours?
  /// Under the one in front.
  let floor = Ring.platform()
  /// How far round the one in front is from its place, and how much of its colour it lacks.
  private(set) var angle: Float = 0, pale: Float = 0
  private(set) var isTurning = false
  var isOn: Bool { floor.parent != nil }
  /// How much of a turn is done.
  var done: Float { isTurning ? min(1, clock / Self.seconds) : 1 }
  static func ease(_ x: Float) -> Float {
    let x = max(0, min(1, x))
    return x * x * x * (10 - 15 * x + 6 * x * x)
  }

  /// Where on the ring this is now. The one in front is at zero.
  func place(_ angle: Float) -> V3 { place(angle, done, wider) }
  private func place(_ angle: Float, _ done: Float, _ wider: Float) -> V3 {
    let drawn = Self.ease(done / 0.35) * (1 - Self.ease((done - 0.55) / 0.45))
    // The one that leaves goes straight back, so the two are never beside each other.
    let left = -sign * angle / Self.step
    let deep = left <= 0 ? 1 : max(0, left - 1)
    let near =
      SIMD2(Self.near.x, Self.far.y + (Self.near.y - Self.far.y) * deep) + wider * SIMD2(1, 3)
    let size = Self.far + (near - Self.far) * drawn
    return V3(sin(angle) * size.x, 0, (cos(angle) - 1) * size.y)
  }
  /// How far round the one that comes and the one that leaves are.
  private static func round(_ done: Float) -> (first: Float, then: Float) {
    (ease(done / (1 - ahead)), ease((done - ahead) / (1 - ahead)))
  }
  /// Where a camera stands, and how far down it looks.
  struct View {
    var at: V3, tilt: Float
  }
  /// Keeps those that wait where they were in the picture when the camera moves, and on the floor.
  /// Seen from much higher up they have no such place, and fade out. Returns how much is seen.
  func hold(from home: View, to now: View) -> Float {
    let turn = Turn(angle: home.tilt - now.tilt, axis: V3(1, 0, 0))
    let floor = V3(0, Space.ground, 0)
    let on = 1 - simd_smoothstep(0.03, 0.12, abs(now.tilt - home.tilt))
    for one in isTurning ? ways.map(\.statue) : [next, last].compactMap({ $0 }) where one !== left {
      let way = turn.act(one.at + floor - home.at)
      let much = way.y < 0 ? (Space.ground - now.at.y) / way.y : 1
      one.node.simdPosition = now.at + way * much - floor * much
      one.node.simdScale = V3(repeating: much)
      one.node.opacity = CGFloat(one.seen * on)
    }
    return on
  }

  /// How far from its middle an exercise goes, with all of the machine.
  private static func reach(_ skin: [V3], _ gear: Gear, in node: SCNNode, middle: Float) -> Float {
    let all = skin + gear.outline(in: node, far: true)
    return all.map { simd_length(V3($0.x, 0, $0.z - middle)) }.max() ?? 0
  }
  /// The front edge, for the camera to keep in the picture with the mark on it.
  static func edge(_ turn: Float) -> V3 {
    Turn(angle: turn, axis: V3(0, 1, 0)).act(V3(0, Space.ground - high, wide))
  }

  // MARK: The platform

  private static let rubber = SCNMaterial(), mark = SCNMaterial()
  static func paint(dark: Bool) {
    for (one, light) in [(rubber, dark ? 0.17 : 0.66), (mark, dark ? 0.27 : 0.55)] {
      one.lightingModel = .physicallyBased
      one.roughness.contents = 1
      one.metalness.contents = 0
      one.diffuse.contents = Ink(white: light, alpha: 1)
    }
    mark.transparent.contents = drawn
    // Pressed into what it lies on, so it is never in front of anything.
    mark.writesToDepthBuffer = false
  }
  private static let drawn = Theatre.draw(512, 512) { context in
    context.translateBy(x: 0, y: 512)
    context.scaleBy(x: 1, y: -1)
    context.addPath(Logo().path(in: CGRect(x: 16, y: 16, width: 480, height: 480)).cgPath)
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.fillPath()
  }
  /// The mark, this wide, facing the way its node does.
  static func logo(_ wide: Float) -> SCNNode {
    let plane = SCNPlane(width: CGFloat(wide), height: CGFloat(wide))
    plane.materials = [mark]
    let node = SCNNode(geometry: plane)
    (node.name, node.castsShadow) = ("mark", false)
    return node
  }
  /// Shows the plate with the mark on the machines that have a place for it.
  static func sign(_ gear: Gear) {
    gear.root.enumerateHierarchy { node, _ in
      guard node.name == Machine.sign else { return }
      // As far out as the plate, so the picture is not made larger for it.
      let mark = logo(2)
      mark.categoryBitMask |= Machine.far
      node.addChildNode(mark)
      node.parent!.isHidden = false
    }
  }
  private static func platform() -> SCNNode {
    let disc = SCNCylinder(radius: CGFloat(wide), height: CGFloat(high))
    disc.radialSegmentCount = 96
    disc.materials = [rubber]
    let node = SCNNode(geometry: disc)
    node.simdPosition.y = Space.ground - high / 2
    let mark = logo(4)
    mark.simdEulerAngles.x = -.pi / 2
    mark.simdPosition = V3(0, high / 2 + 0.02, wide - 2.7)
    node.addChildNode(mark)
    return node
  }

  // MARK: Who stands where

  /// Someone who waits, before the first repetition. The body has to be put back afterwards.
  private func waits(_ figure: Figure, _ body: Body) -> Statue {
    let gear = Gear(figure.move, kg: figure.kg)
    Self.sign(gear)
    body.stand(figure.move, at: 0, gear: gear)
    let one = Statue(figure.key, body, gear, side: figure.move.sides[0].turn, middle: nil)
    one.pale(1)
    return one
  }

  /// Puts the right ones on each side at once, or takes the ring away. True when the body was used
  /// to make one.
  func settle(_ around: Around?, _ body: Body) -> Bool {
    guard let around else {
      if isOn {
        finish()
        root.childNodes.forEach { $0.removeFromParentNode() }
        (next, last) = (nil, nil)
      }
      return false
    }
    guard !isTurning else { return false }
    if !isOn { root.addChildNode(floor) }
    let (old, new) = ([next, last], [around.next, around.last])
    guard zip(old, new).contains(where: { $0?.key != $1?.key }) else { return false }
    // The same exercise can wait on both sides, and is then two.
    var free = old.compactMap { $0 }
    let made = new.map { figure in
      figure.map { one in
        free.firstIndex { $0.key == one.key }.map { free.remove(at: $0) } ?? waits(one, body)
      }
    }
    old.forEach { $0?.node.removeFromParentNode() }
    (next, last) = (made[0], made[1])
    if let next { put(next, Self.step) }
    if let last { put(last, -Self.step) }
    return true
  }

  /// The one in front goes, and another comes from the side it waited on.
  func turn(
    from old: Figure, _ body: Body, _ gear: Gear, side: Float, middle: Float, to move: Move,
    _ around: Around
  ) {
    finish()
    let goes = Statue(old.key, body, gear, side: side, middle: middle)
    let isBack = around.next?.key == goes.key && around.last?.key != goes.key
    sign = isBack ? -1 : 1
    // Who waited behind on the way round, and who is wanted there when it is done.
    let (behind, came) = isBack ? (next, last) : (last, next)
    let (near, far) = isBack ? (around.next, around.last) : (around.last, around.next)
    came?.node.removeFromParentNode()
    func add(_ from: Float, _ here: Statue?, _ wanted: Figure?) -> Statue? {
      let to = from - sign * Self.step
      guard here?.key != wanted?.key else {
        if let here { ways.append(Way(statue: here, from: from, to: to)) }
        return here
      }
      if let here { ways.append(Way(statue: here, from: from, to: to, goes: true)) }
      let new = wanted.map { waits($0, body) }
      if let new { ways.append(Way(statue: new, from: from, to: to, goes: false)) }
      return new
    }
    let first = add(0, goes, near)
    let second = add(-sign * Self.step, behind, far)
    (next, last) = isBack ? (first, second) : (second, first)
    (left, isTurning, clock) = (goes, true, 0)
  }
  /// The equipment of the one that comes, which gets its colours on the way.
  func brings(_ body: Body, _ gear: Gear, in holder: SCNNode, middle: Float) {
    comes = Colours(gear.root)
    let reach = Self.reach(body.outline(in: holder), gear, in: holder, middle: middle)
    let clear = { (wider: Float) in
      (0...40).allSatisfy { step in
        let done = Float(step) / 40
        let (first, then) = Self.round(done)
        let front = self.place(self.sign * Self.step * (1 - first), done, wider)
        let all = self.ways.map { way in
          (at: self.place(way.from + (way.to - way.from) * then, done, wider), way: way)
        }
        return all.allSatisfy { one in
          simd_distance(one.at, front) > one.way.statue.reach + reach + 0.6
            && all.allSatisfy { other in
              // Two that change places stand on the same spot.
              other.way.from == one.way.from
                || simd_distance(one.at, other.at)
                  > one.way.statue.reach + other.way.statue.reach + 0.6
            }
        }
      }
    }
    wider = 0
    while wider < 12, !clear(wider) { wider += 0.5 }
    go(on: 0)
  }
  /// Changes the weight. In a turn the equipment lacks some of its colours, so it gets them back
  /// first.
  func loads(_ gear: Gear, _ load: () -> Void) {
    comes?.pale(0)
    load()
    guard comes != nil else { return }
    comes = Colours(gear.root)
    comes?.pale(pale)
  }
  private func put(_ one: Statue, _ angle: Float) {
    one.at = place(angle)
    one.node.simdPosition = one.at
    one.node.simdEulerAngles.y = angle
    if one.node.parent == nil { root.addChildNode(one.node) }
  }
  private func finish() {
    guard isTurning else { return }
    clock = Self.seconds
    go(on: 0)
  }
  func go(on seconds: Float) {
    clock += seconds
    let x = clock / Self.seconds
    let ease = Self.ease
    let (first, then) = Self.round(min(1, x))
    angle = sign * Self.step * (1 - first)
    pale = 1 - ease(x * 2 - 1)
    comes?.pale(pale)
    left?.pale(ease(x * 2))
    floor.simdPosition = place(angle) + V3(0, Space.ground - Self.high / 2, 0)
    floor.simdEulerAngles.y = angle
    for way in ways {
      put(way.statue, way.from + (way.to - way.from) * then)
      guard let goes = way.goes else { continue }
      let part = max(0, min(1, (then - 0.35) / 0.3))
      way.statue.seen = goes ? 1 - part : part
    }
    guard x >= 1 else { return }
    for way in ways where way.goes == true { way.statue.node.removeFromParentNode() }
    (ways, comes, left, isTurning) = ([], nil, nil, false)
  }
}
