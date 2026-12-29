import SceneKit
import simd

/// The exercises before and after the one that is shown. They stand whole and still in a ring
/// behind it, and the ring turns when the exercise changes, so nothing is taken apart.
final class Ring {
  /// One that waits: what it does, how much it lifts, and the colours of its muscles.
  struct Figure {
    var move: Move, kg: Double, colours: [String: Ink]
    fileprivate var key: String { "\(move.name) \(kg)" }
  }
  /// Those on each side. Without them the ring still turns, with nobody waiting.
  struct Around {
    var next: Figure?, last: Figure?
  }
  let root = SCNNode()
  /// Two stand behind, a third of the way round on each side.
  private static let radius: Float = 13, step: Float = 2 * .pi / 3, seconds: Float = 1.4

  private struct Statue {
    var key: String, node: SCNNode, side: Float
  }
  private struct Way {
    var statue: Statue, from: Float, to: Float
    /// One takes the place of another behind the others: false comes, and true goes.
    var goes: Bool?
  }
  private var next: Statue?, last: Statue?
  private var ways: [Way] = [], clock: Float = 0, sign: Float = 1
  /// How far round the one in front is from its place.
  private(set) var left: Float = 0
  var isTurning: Bool { !ways.isEmpty || left != 0 }
  var isEmpty: Bool { root.childNodes.isEmpty }

  static func place(_ angle: Float) -> V3 {
    V3(radius * sin(angle), 0, radius * (cos(angle) - 1))
  }

  /// Someone who waits, before the first repetition. The body has to be put back afterwards.
  private func waits(_ figure: Figure, _ body: Body) -> Statue {
    let gear = Gear(figure.move, kg: figure.kg)
    body.stand(figure.move, at: 0, gear: gear)
    return statue(
      figure.key, body, gear, side: figure.move.sides[0].turn, middle: nil, figure.colours)
  }
  /// The one in front, as it stands now, with the equipment it has.
  private func statue(
    _ key: String, _ body: Body, _ gear: Gear, side: Float, middle: Float?,
    _ colours: [String: Ink]? = nil
  ) -> Statue {
    let node = SCNNode()
    node.addChildNode(body.cast(in: body.root, colours))
    node.addChildNode(gear.root)
    // It turns about its own middle, as the one in front does.
    let deep = (body.outline(in: body.root) + gear.outline(in: node)).map(\.z)
    node.simdPivot.columns.3 = SIMD4(0, 0, middle ?? (deep.min()! + deep.max()!) / 2, 1)
    return Statue(key: key, node: node, side: side)
  }

  /// Puts the right ones on each side at once. True when the body was used to make one.
  func settle(_ around: Around, _ body: Body) -> Bool {
    guard !isTurning else { return false }
    let old = [next, last]
    let new = [around.next, around.last]
    guard zip(old, new).contains(where: { $0?.key != $1?.key }) else { return false }
    let made = new.map { figure in
      figure.map { one in old.compactMap { $0 }.first { $0.key == one.key } ?? waits(one, body) }
    }
    root.childNodes.forEach { $0.removeFromParentNode() }
    (next, last) = (made[0], made[1])
    for (one, angle) in [(next, Self.step), (last, -Self.step)] { one.map { put($0, angle) } }
    return true
  }

  /// The one in front goes, and another comes from the side it waited on.
  func turn(
    from key: (move: Move, kg: Double), _ body: Body, _ gear: Gear, side: Float, middle: Float,
    to move: Move, _ around: Around
  ) {
    finish()
    let goes = statue(
      Figure(move: key.move, kg: key.kg, colours: [:]).key, body, gear, side: side, middle: middle)
    let isBack = last?.key.hasPrefix(move.name + " ") == true && around.last?.key != goes.key
    sign = isBack ? -1 : 1
    // Who waited behind on the way round, and who is wanted there when it is done.
    let behind = isBack ? next : last
    let (wantsNear, wantsFar) = isBack ? (around.next, around.last) : (around.last, around.next)
    root.childNodes.forEach { $0.removeFromParentNode() }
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
    let near = add(0, goes, wantsNear)
    let far = add(-sign * Self.step, behind, wantsFar)
    (next, last) = isBack ? (near, far) : (far, near)
    clock = 0
    go(on: 0)
  }
  private func put(_ one: Statue, _ angle: Float) {
    one.node.simdPosition = Self.place(angle)
    one.node.simdEulerAngles.y = angle - one.side
    if one.node.parent == nil { root.addChildNode(one.node) }
  }
  private func finish() {
    guard isTurning else { return }
    clock = Self.seconds
    go(on: 0)
  }
  func go(on seconds: Float) {
    clock += seconds
    let x = min(1, clock / Self.seconds)
    let t = x * x * x * (10 - 15 * x + 6 * x * x)
    left = sign * Self.step * (1 - t)
    for way in ways {
      put(way.statue, way.from + (way.to - way.from) * t)
      guard let goes = way.goes else { continue }
      let part = CGFloat(max(0, min(1, (t - 0.35) / 0.3)))
      way.statue.node.opacity = goes ? 1 - part : part
    }
    guard x == 1 else { return }
    for way in ways where way.goes == true { way.statue.node.removeFromParentNode() }
    (ways, left) = ([], 0)
  }
}
