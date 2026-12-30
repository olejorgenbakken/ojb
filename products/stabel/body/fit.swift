import AppKit
import SceneKit
import simd

/// Measures every point of the skin against every piece of equipment and against the body itself,
/// all the way through each movement. Fails when something goes through the body, when a hand
/// slides along or misses what it holds, or when a pad or a foot does not touch.
@main struct Measure {
  /// How deep a point may be. Flesh and pads give way, a cable and a bar do not.
  /// What is put together from words is drawn small and changes often, so it gets a centimetre more.
  /// Nothing hard goes into the head, however the movement is made.
  static func limit(_ key: String, _ move: Move, whole: Bool) -> Float {
    let soft = move.pieces.indices.contains {
      move.pieces[$0].look == .pad && key.hasPrefix("part \($0) ")
    }
    if !soft, key.hasSuffix(" head") { return 0.03 }
    guard whole else {
      // Fingers close around what they hold up in both hands, and these have no handle to close on.
      let grasped =
        key.hasPrefix("gear")
        && key.range(of: "× (finger|hand|twist)", options: .regularExpression) != nil
      return grasped && [.goblet, .ball, .plate, .bell].contains(move.kit) ? 0.45 : 0.16
    }
    return key.hasPrefix("rope")
      ? 0.05 : soft ? 0.16 : move.carries ? 0.08 : 0.06
  }
  static let touch: Float = 0.16, slip: Float = 0.06, miss: Float = 0.05
  static let roll: Float = 0.2
  /// How deep one part of the body may be in another.
  static func selfLimit(_ a: String, _ b: String, whole: Bool) -> Float {
    let both = [a, b].allSatisfy { $0.hasPrefix("hand") || $0.hasPrefix("finger") }
    return whole ? 0.05 : both ? 0.25 : 0.15
  }

  /// How far a point is from the surface of a shape. Below zero is inside.
  static func distance(_ p: V3, _ shape: SCNGeometry, _ scale: V3) -> Float {
    func round(_ r: Float, _ half: Float) -> Float {
      let d = SIMD2(simd_length(SIMD2(p.x, p.z)) - r, abs(p.y) - half)
      return min(max(d.x, d.y), 0) + simd_length(simd_max(d, .zero))
    }
    switch shape {
    case let box as SCNBox:
      let soft = Float(box.chamferRadius)
      let q = simd_abs(p) - V3(Float(box.width), Float(box.height), Float(box.length)) / 2 + soft
      return simd_length(simd_max(q, .zero)) + min(q.max(), 0) - soft
    case let capsule as SCNCapsule:
      let half = Float(capsule.height / 2 - capsule.capRadius)
      return simd_length(p - V3(0, max(-half, min(half, p.y)), 0)) - Float(capsule.capRadius)
    case let ball as SCNSphere: return simd_length(p) - Float(ball.radius) * scale.x
    case let rod as SCNCylinder:
      return round(Float(rod.radius) * scale.x, Float(rod.height) / 2 * scale.y)
    case let ring as SCNTube: return round(Float(ring.outerRadius), Float(ring.height) / 2)
    default: return .infinity
    }
  }

  /// How deep one part of the body is in another: each arm in the trunk, the legs and the other
  /// arm, and each leg in the other leg. Neighbours that bend together are left out.
  struct Flesh {
    let isArm: [Bool]
    private let owners: [String]
    private let faces: [(Int, Int, Int)]
    /// The faces that meet in each point.
    private let around: [[(Int, Int, Int)]]
    private var pairs: [(points: [Int], skin: [Int], faces: [(Int, Int, Int)])] = []
    init(_ body: Body, _ owners: [String]) {
      self.owners = owners
      let has = { (i: Int, parts: [String]) in parts.contains { owners[i].hasPrefix($0) } }
      let hand = ["fore", "twist", "hand", "finger"]
      let leg = ["thigh", "shin", "foot", "toe"]
      let trunk = ["hips", "spine", "chest", "neck", "head"]
      let all = owners.indices
      isArm = all.map { has($0, hand + ["arm"]) }
      let faces = stride(from: 0, to: body.faces.count, by: 3).map { i in
        (Int(body.faces[i]), Int(body.faces[i + 1]), Int(body.faces[i + 2]))
      }
      self.faces = faces
      around = faces.reduce(into: Array(repeating: [], count: owners.count)) { all, face in
        for i in [face.0, face.1, face.2] { all[i].append(face) }
      }
      func add(_ points: [Int], _ skin: [Int]) {
        let inside = Swift.Set(skin)
        pairs.append(
          (
            points, skin,
            faces.filter { inside.contains($0.0) && inside.contains($0.1) && inside.contains($0.2) }
          ))
      }
      for side in ["L", "R"] {
        let mine = all.filter { owners[$0].hasSuffix(side) }
        let others = all.filter { owners[$0].hasSuffix(side == "L" ? "R" : "L") }
        add(mine.filter { has($0, hand) }, all.filter { has($0, trunk + leg) })
        add(mine.filter { has($0, hand) }, others.filter { has($0, hand + ["arm"]) })
        add(mine.filter { has($0, leg) }, others.filter { has($0, leg) })
      }
    }
    /// True when most of the view all around is skin seen from the inside.
    private func encloses(_ p: V3, _ skin: [V3], _ faces: [(Int, Int, Int)]) -> Bool {
      var angle: Float = 0
      for (a, b, c) in faces {
        let (u, v, w) = (skin[a] - p, skin[b] - p, skin[c] - p)
        let (l, m, n) = (simd_length(u), simd_length(v), simd_length(w))
        angle +=
          2
          * atan2(
            simd_dot(u, simd_cross(v, w)),
            l * m * n + simd_dot(u, v) * n + simd_dot(v, w) * l + simd_dot(w, u) * m)
      }
      return abs(angle) > 2 * .pi
    }
    /// How far the middle of something thin is inside the body, and where. Below zero is outside.
    /// No point of the skin is ever deep in a cable, so the cable is looked for in the body.
    func depth(of p: V3, _ skin: [V3]) -> (depth: Float, point: Int) {
      var near = Float.infinity
      var at = 0
      for i in skin.indices where !around[i].isEmpty {
        let d = simd_length_squared(skin[i] - p)
        if d < near { (near, at) = (d, i) }
      }
      let far = around[at].map { Self.distance(p, skin[$0.0], skin[$0.1], skin[$0.2]) }.min()!
      // Well in front of every face that meets there it is outside, and the rest is looked at.
      let isOut = around[at].allSatisfy { a, b, c in
        let n = unit(simd_cross(skin[b] - skin[a], skin[c] - skin[a]))
        return simd_dot(p - skin[at], n) > 0.5 * near.squareRoot()
      }
      return (isOut || !encloses(p, skin, faces) ? -far : far, at)
    }
    /// From a point to the nearest place on a triangle.
    private static func distance(_ p: V3, _ a: V3, _ b: V3, _ c: V3) -> Float {
      let n = simd_cross(b - a, c - a)
      let sides = [(a, b), (b, c), (c, a)]
      if simd_length_squared(n) > 0,
        sides.allSatisfy({ simd_dot(simd_cross($0.1 - $0.0, p - $0.0), n) >= 0 })
      {
        return abs(simd_dot(p - a, simd_normalize(n)))
      }
      return sides.map { from, to in
        let line = to - from
        let t = simd_dot(p - from, line) / max(1e-9, simd_length_squared(line))
        return simd_length(p - from - line * max(0, min(1, t)))
      }.min()!
    }
    /// The deepest place that is deeper than it may be, so one that is allowed hides no other.
    func deepest(_ skin: [V3], whole: Bool) -> (depth: Float, point: Int, other: Int) {
      var normals = [V3](repeating: .zero, count: skin.count)
      for (a, b, c) in faces {
        let n = simd_cross(skin[b] - skin[a], skin[c] - skin[a])
        normals[a] += n
        normals[b] += n
        normals[c] += n
      }
      normals = normals.map { simd_length($0) > 0 ? simd_normalize($0) : $0 }
      var found: [(depth: Float, point: Int, other: Int, faces: [(Int, Int, Int)])] = []
      for pair in pairs where !pair.skin.isEmpty {
        // What is outside the box around the skin is not in it.
        let hides = pair.skin.map { skin[$0] }
        let (low, high) = hides.reduce((hides[0], hides[0])) {
          (simd_min($0.0, $1), simd_max($0.1, $1))
        }
        for i in pair.points {
          let p = skin[i]
          guard simd_clamp(p, low, high) == p else { continue }
          var near = Float.infinity
          var at = 0
          for j in hides.indices {
            let d = simd_length_squared(hides[j] - p)
            if d < near { (near, at) = (d, pair.skin[j]) }
          }
          // Straight in from the skin, so the spacing between the points is not counted.
          let depth = simd_dot(skin[at] - p, normals[at])
          guard depth < 2.5, depth > selfLimit(owners[i], owners[at], whole: whole) else {
            continue
          }
          found.append((depth, i, at, pair.faces))
        }
      }
      // To ask if a point is inside is slow, so the deepest is asked first.
      let worst = found.sorted { $0.depth > $1.depth }.first {
        encloses(skin[$0.point], skin, $0.faces)
      }
      return worst.map { ($0.depth, $0.point, $0.other) } ?? (0, 0, 0)
    }
  }

  /// How deep what is held is in the other hand's weight or in what stands in the room.
  static func crossings(_ gear: Gear) -> [(String, Float)] {
    var held: [(top: SCNNode, node: SCNNode)] = []
    var all: [(top: SCNNode, node: SCNNode)] = []
    for top in gear.root.childNodes {
      top.enumerateHierarchy { node, _ in
        guard node.geometry != nil else { return }
        all.append((top, node))
        if node.title == "gear" { held.append((top, node)) }
      }
    }
    return held.flatMap { mine in
      let shape = mine.node.geometry!
      var (radius, half): (Float, Float) = (0, 0)
      switch shape {
      case let rod as SCNCylinder: (radius, half) = (Float(rod.radius), Float(rod.height) / 2)
      case let ring as SCNTube: (radius, half) = (Float(ring.outerRadius), Float(ring.height) / 2)
      default: return [(String, Float)]()
      }
      let points = stride(from: Float(-1), through: 1, by: 0.05).flatMap { y in
        (0..<48).map { i -> V3 in
          let angle = Float(i) / 48 * 2 * .pi
          return mine.node.simdConvertPosition(
            V3(radius * cos(angle), y * half, radius * sin(angle)), to: nil)
        }
      }
      return all.filter { $0.top !== mine.top }.map { other in
        var turn = other.node.simdWorldTransform
        let scale = V3(
          simd_length(turn.columns.0), simd_length(turn.columns.1), simd_length(turn.columns.2))
        for i in 0..<3 { turn[i] /= scale[i] }
        let back = turn.inverse
        let least = points.map { point -> Float in
          let p = back * SIMD4(point, 1)
          return distance(V3(p.x, p.y, p.z), other.node.geometry!, scale)
        }.min()!
        return ("\(mine.node.title) × \(other.node.title)", -least)
      }
    }
  }

  /// Points along the middle of a bar or a cable, and how thick it is. Nothing for what is wide.
  static func core(_ node: SCNNode) -> (points: [V3], radius: Float) {
    let (radius, high): (Float, Float)
    switch node.geometry {
    case let rod as SCNCylinder: (radius, high) = (Float(rod.radius), Float(rod.height))
    case let capsule as SCNCapsule:
      (radius, high) = (Float(capsule.capRadius), Float(capsule.height))
    default: return ([], 0)
    }
    let turn = node.simdWorldTransform
    let long = high * simd_length(turn.columns.1)
    guard radius < 0.3, long > radius * 4 else { return ([], 0) }
    let count = max(2, Int(long / 0.1))
    return (
      (0...count).map {
        node.simdConvertPosition(V3(0, high * (Float($0) / Float(count) - 0.5), 0), to: nil)
      }, radius * simd_length(turn.columns.0)
    )
  }

  /// Points all over a piece, close enough together that nothing thin gets between them.
  static func skin(_ node: SCNNode) -> [V3] {
    var all: [V3] = []
    node.enumerateHierarchy { piece, _ in
      guard let shape = piece.geometry else { return }
      var points: [V3] = []
      let (low, high) = (V3(shape.boundingBox.min), V3(shape.boundingBox.max))
      let long = (high.y - low.y) * simd_length(piece.simdWorldTransform.columns.1)
      let rows = max(6, Int(long / 0.12))
      for row in 0...rows {
        let y = low.y + (high.y - low.y) * Float(row) / Float(rows)
        if shape is SCNBox {
          let (across, deep) = (max(2, Int(high.x / 0.12)), max(2, Int(high.z / 0.12)))
          for i in 0...across {
            for j in 0...deep
            where [0, rows].contains(row) || [0, across].contains(i) || [0, deep].contains(j) {
              let (u, v) = (Float(i) / Float(across), Float(j) / Float(deep))
              points.append(V3(low.x + (high.x - low.x) * u, y, low.z + (high.z - low.z) * v))
            }
          }
        } else {
          for i in 0..<12 {
            let angle = Float(i) * .pi / 6
            let ends = [0, rows].contains(row)
            for r in ends ? [0, 0.5, 1] : [Float(1)] {
              points.append(V3(cos(angle) * high.x * r, y, sin(angle) * high.z * r))
            }
          }
        }
      }
      all += points.map { piece.simdConvertPosition($0, to: nil) }
    }
    return all
  }
  /// The least distance from these points to a piece.
  static func gap(_ points: [V3], _ node: SCNNode) -> Float {
    var least = Float.infinity
    node.enumerateHierarchy { piece, _ in
      guard let shape = piece.geometry else { return }
      var turn = piece.simdWorldTransform
      let scale = V3(
        simd_length(turn.columns.0), simd_length(turn.columns.1), simd_length(turn.columns.2))
      for i in 0..<3 { turn[i] /= scale[i] }
      let back = turn.inverse
      for point in points {
        let p = back * SIMD4(point, 1)
        least = min(least, distance(V3(p.x, p.y, p.z), shape, scale))
      }
    }
    return least
  }

  /// Equipment has to hold together: every piece reaches the floor through others it touches, no
  /// cable ends in the air, no bar grows, and what moves never goes through what stands still.
  static func build(_ move: Move, _ body: Body, whole: Bool) -> [String] {
    let gear = Gear(move, kg: move.kg)
    let floor: Float = -8.2
    let joint: Float = 0.05
    var wrong: [String: Float] = [:]
    var lengths: [Int: (Float, Float)] = [:]
    var cable: [Float] = []
    var weights: [Float] = []
    func worn(_ part: Part) -> Bool {
      if part.rests { return true }
      guard part.look == .band, case .stick(_, let to, _) = part.form else { return false }
      switch to {
      case .joint, .limb, .hand, .hands: return true
      default: return false
      }
    }
    func fault(_ text: String, _ size: Float) { wrong[text] = max(wrong[text] ?? 0, size) }
    for step in 0...8 {
      let set = body.stand(move, at: Float(step) / 8 * move.last, gear: gear)
      let all = gear.machine.all
      let sled = move.kit == .sled ? gear.nodes : []
      let nodes = all.map(\.node) + sled
      let points = nodes.map(skin)
      let name = { (i: Int) in i < all.count ? nodes[i].name! : "the sled" }
      var touches = nodes.map { _ in [Int]() }
      for i in nodes.indices {
        for j in nodes.indices where i < j {
          guard min(gap(points[i], nodes[j]), gap(points[j], nodes[i])) < joint else { continue }
          touches[i].append(j)
          touches[j].append(i)
        }
      }
      let lowest = points.map { $0.map(\.y).min()! }
      for i in nodes.indices where lowest[i] < floor - 0.06 {
        fault("\(name(i)) goes through the floor", floor - lowest[i])
      }
      var found = Swift.Set(nodes.indices.filter { lowest[$0] < floor + joint })
      // What only one foot of the frame carries falls over.
      var left = found
      while let first = left.first {
        var group = Swift.Set([first])
        var next = [first]
        while let i = next.popLast() {
          for j in touches[i] where group.insert(j).inserted { next.append(j) }
        }
        let feet = group.flatMap { points[$0] }.filter { $0.y < floor + joint }
        // What is held in the hands does not have to stand alone.
        let held = { (i: Int) -> Bool in
          guard i < all.count, case .hands = all[i].part.on else { return false }
          return true
        }
        if group.allSatisfy(held) {
          left.subtract(group)
          found.formUnion(group)
          continue
        }
        let wide = feet.map(\.x).max()! - feet.map(\.x).min()!
        let deep = feet.map(\.z).max()! - feet.map(\.z).min()!
        // What is low stands on less, and nothing as low as a dumbbell falls over.
        let high = group.flatMap { points[$0] }.map { $0.y - floor }.max()!
        let least = high < 1.5 ? 0 : min(2, high / 3)
        if wide < least || deep < least {
          fault("what stands on \(name(first)) has a foot of only \(wide) by \(deep)", 0)
        }
        left.subtract(group)
        found.formUnion(group)
      }
      // An elastic is held by the body itself.
      var next = all.indices.filter { worn(all[$0].part) && !found.contains($0) }
      found.formUnion(next)
      while let i = next.popLast() {
        for j in touches[i] where found.insert(j).inserted { next.append(j) }
      }
      for i in nodes.indices where !found.contains(i) {
        let near = nodes.indices.filter(found.contains).map {
          min(gap(points[i], nodes[$0]), gap(points[$0], nodes[i]))
        }.min()
        fault("\(name(i)) is not joined to anything that stands", near ?? 9)
      }
      var pulled: Float = 0
      for (i, (part, node)) in all.enumerated() {
        guard case .stick(let radius, let spot, _) = part.form else { continue }
        let ends = [Float(-0.5), 0.5].map { node.simdConvertPosition(V3(0, $0, 0), to: nil) }
        let long = simd_length(ends[0] - ends[1])
        let old = lengths[i] ?? (long, long)
        lengths[i] = (min(old.0, long), max(old.1, long))
        if radius < 0.1 {
          for end in ends where !worn(part) {
            let near = nodes.indices.filter { $0 != i }.map { gap([end], nodes[$0]) }.min() ?? 9
            // A cuff around the ankle or wrist holds the end.
            let cuffed: Bool
            switch part.on {
            case .joint, .limb: cuffed = set.place.values.contains { simd_length($0 - end) < 1 }
            default: cuffed = false
            }
            if near > joint, !cuffed { fault("\(name(i)) is a cable that ends in the air", near) }
          }
          if case .room = spot {
            switch part.on {
            case .room, .weight: break
            default: pulled = long
            }
          }
        }
        // It turns about its end, so only the rest of it has to keep clear.
        if case .room = spot { if case .room = part.on { continue } }
      }
      cable.append(pulled)
      weights.append(gear.machine.risen)
      for (i, (part, node)) in all.enumerated() {
        if case .room = part.on { continue }
        if case .weight = part.on { continue }
        var mine = points[i]
        if case .stick(_, .room, _) = part.form {
          let end = node.simdConvertPosition(V3(0, 0.5, 0), to: nil)
          mine = mine.filter { simd_length($0 - end) > 0.8 }
        }
        for (j, (other, fixed)) in all.enumerated() {
          guard case .room = other.on, !other.axle, !mine.isEmpty else { continue }
          let depth = -gap(mine, fixed)
          if depth > 0.06 { fault("\(name(i)) goes through \(name(j))", depth) }
        }
      }
    }
    for (i, long) in lengths where long.1 - long.0 > (whole ? 0.08 : 0.18) {
      // Elastic is there to be stretched.
      let part = gear.machine.all[i].part
      guard case .stick(let radius, _, _) = part.form, radius >= 0.1, part.look != .band else {
        continue
      }
      fault("\(gear.machine.all[i].node.name!) is a bar that grows", long.1 - long.0)
    }
    if move.pieces.contains(where: { if case .stack = $0.form { true } else { false } }),
      cable.contains(where: { $0 > 0 })
    {
      if weights.map(abs).min()! > 0.15 {
        fault("the weights never come down, the cable is \(cable.min()!) at its shortest", 0)
      }
      let (drawn, lifted) = (cable.last! - cable[0], weights.last! - weights[0])
      if [1, 0.5].allSatisfy({ abs(drawn * $0 - lifted) > 0.15 }) {
        fault("the cable moves \(drawn) and the weights \(lifted)", abs(drawn - lifted))
      }
    }
    return wrong.map { "\($0.key): \(String(format: "%.2f", $0.value))" }
  }

  /// Joints bent further than people can, and bones that turn in a jump. Knees and elbows fold to
  /// about 150 degrees, a wrist to 80.
  static var wristLimit: Float = 82
  static func strain(_ set: Body.Set, _ before: Body.Set?) -> [(String, Float)] {
    func angle(_ a: V3, _ b: V3) -> Float {
      acos(max(-1, min(1, simd_dot(unit(a), unit(b))))) * 180 / .pi
    }
    let at = set.place
    var all: [(String, Float)] = []
    for (i, s) in ["L", "R"].enumerated() {
      let elbow = angle(at["fore" + s]! - at["arm" + s]!, at["hand" + s]! - at["fore" + s]!)
      let knee = angle(at["shin" + s]! - at["thigh" + s]!, at["foot" + s]! - at["shin" + s]!)
      let wrist = angle(at["hand" + s]! - at["fore" + s]!, set.hands[i])
      if elbow > 152 { all.append(("an elbow folds", elbow)) }
      if knee > 157 { all.append(("a knee folds", knee)) }
      if wrist > wristLimit { all.append(("a wrist bends", wrist)) }
      // The shin only folds back.
      let thigh = set.world["thigh" + s]!
      let fold = simd_dot(thigh.inverse.act(unit(at["foot" + s]! - at["shin" + s]!)), V3(0, 0, 1))
      if fold > 0.2 { all.append(("a knee bends the wrong way", fold)) }
    }
    if let before {
      for (name, turn) in set.world where !name.hasPrefix("finger") {
        let step = turn * before.world[name]!.inverse
        let size = 2 * acos(min(1, abs(step.real))) * 180 / .pi
        if size > 40 { all.append(("\(name) turns in a jump of", size)) }
      }
    }
    return all
  }

  /// Lengths between the joints as parts of the height: de Leva 1996, men, doi
  /// 10.1016/0021-9290(95)00178-6. Everyone differs a little, so 4 percent is allowed.
  static func proportions(_ body: Body, _ scene: SCNNode) -> [String] {
    body.stand(.standing, at: 0)
    let skin = body.outline(in: scene, every: 1)
    let height = skin.map(\.y).max()! - skin.map(\.y).min()!
    let bones: [(String, String, Float)] = [
      ("arm", "fore", 0.1618), ("fore", "hand", 0.1545), ("thigh", "shin", 0.2425),
      ("shin", "foot", 0.2493),
    ]
    return bones.compactMap { from, to, share in
      let long = simd_length(body.rest[from + "L"]! - body.rest[to + "L"]!) / height
      print(String(format: "     %@ %.4f of the height, people %.4f", from, long, share))
      return abs(long / share - 1) > 0.04 ? "\(from) is \(long) of the height, not \(share)" : nil
    }
  }

  static func main() {
    #if CHANGES
      changes()
    #else
      movements()
    #endif
  }

  #if CHANGES
    /// The body on its way from each movement to each other one. The first argument is which share
    /// of the pairs to take, and the second is how many shares there are.
    static func changes() {
      let (share, shares) = (Int(CommandLine.arguments[1])!, Int(CommandLine.arguments[2])!)
      // Hanging, on hands and knees, hands between the legs, behind the back and so on, which the
      // ones written out do not have.
      let more = [
        "pullup", "birddog", "sideplank hold", "deadbug", "swing bell", "backext", "stretch clasp",
      ].map { Patterns.move($0)! }
      let all = Move.all + more
      let pairs = all.flatMap { a in all.filter { $0.name != a.name }.map { (a, $0) } }
      let theatre = Theatre()
      let owners = theatre.body.owners
      let flesh = Flesh(theatre.body, owners)
      for (i, (a, b)) in pairs.enumerated() where i % shares == share {
        theatre.show(nil, still: 0, calm: true)
        theatre.show(a, still: nil, kg: 20, calm: true)
        theatre.show(b, still: nil, kg: 20)
        let whole = [a, b].allSatisfy { move in Move.all.contains { $0.name == move.name } }
        var wrong = ""
        var most: Float = 0
        // The body leaves after 0.4 seconds and has arrived after 1.3.
        for step in 1...64 {
          theatre.tick(0.02)
          guard step >= 24, step % 4 == 0 else { continue }
          let skin = theatre.body.outline(in: theatre.scene.rootNode, every: 1)
          let isWhole = skin.allSatisfy { $0.x.isFinite && $0.y.isFinite && $0.z.isFinite }
          let deep = isWhole ? flesh.deepest(skin, whole: whole) : (.infinity, 0, 0)
          let parts = "\(owners[deep.1]) × \(owners[deep.2])"
          guard deep.0 > most else { continue }
          most = deep.0
          wrong = String(
            format: ": \(parts) is %.2f deep after %.2f seconds", most, Double(step) * 0.02)
        }
        print("\(wrong.isEmpty ? "ok  " : "FAIL") \(a.name) to \(b.name)\(wrong)")
      }
    }
  #endif

  static func movements() {
    let arguments = CommandLine.arguments.dropFirst()
    let tells = arguments.contains("-all")
    let names = arguments.filter { $0 != "-all" }
    let written = Swift.Set(Move.all.map(\.name))
    let body = Body()
    let owners = body.owners
    let flesh = Flesh(body, owners)
    let faces = stride(from: 0, to: body.faces.count, by: 3).map { i in
      (Int(body.faces[i]), Int(body.faces[i + 1]), Int(body.faces[i + 2]))
    }
    let scene = SCNNode()
    scene.addChildNode(body.root)
    let shape = proportions(body, scene)
    shape.forEach { print("FAIL \($0)") }
    var faults = shape.count
    func say(_ number: Float) -> String { String(format: "%.2f", number) }
    // Looking to one side with the weight on that leg, the same on the other, a stretch, and asleep.
    let alone = [(10.5, 0), (24, 0), (40.7, 0), (3.3, 1)].map { seconds, asleep in
      var move = Move.alone(after: seconds, asleep: Float(asleep))
      move.name = "Alone after \(seconds)\(asleep == 1 ? " asleep" : "")"
      return move
    }
    let moves =
      names.isEmpty
      ? Move.all + alone
      : names.compactMap { name in
        let move =
          Move.all.first { $0.name == name } ?? Patterns.move(name)
        if move == nil {
          print("FAIL \(name)\n       there is no such movement")
          faults += 1
        }
        return move
      }
    for move in moves {
      // Written out one by one, with both hands and both feet at work.
      let whole = written.contains(move.name)
      var wrong = build(move, body, whole: whole)
      let ease: Float = whole ? 0 : 0.1
      wristLimit = whole ? 82 : 93
      let loads: [Double] =
        switch move.kit {
        case .none: [move.kg]
        case _ where !whole: [move.kg]
        case .dumbbells: [move.kg, 40]
        default: [move.kg, 180]
        }
      for kg in loads {
        let gear = Gear(move, kg: kg)
        var worst: [String: (Float, Float)] = [:]
        var near: [String: (Float, Float)] = [:]
        var through: [String: (Float, Float)] = [:]
        var floor: Float = 0
        var deepest = ""
        var hold: [Float] = [0, 0]
        var crossed: [String: (Float, Float)] = [:]
        var miss: Float = 0
        var missed: Float = 0
        var wide: (Float, Float) = (.infinity, 0)
        var bar: [Float] = []
        var crease: [Float] = []  // how far the bar is off the middle of the fold at the hip
        var feet: Float = 0
        var own: (Float, String, Float) = (0, "", 0)
        var (air, low): (Float, Float) = (0, 0)
        var joints: [String: (Float, Float)] = [:]
        var before: Body.Set?
        let grasps = move.kit != .none || move.pieces.contains { $0.on.isHeld }
        // A movement through many places is looked at more closely.
        // A quick turn of the arms is not a jump, so what is quick is looked at more often.
        let quick = move.timed ? Int((move.lower + move.lift * Double(move.last - 1)) * 40) : 0
        let steps = max(quick, (move.back.isEmpty ? 24 : 48) * max(1, (move.keys.count + 1) / 4))
        for step in 0...steps {
          let t = Float(step) / Float(steps) * move.last
          let set = body.stand(move, at: t, gear: gear)
          if set.miss > miss { (miss, missed) = (set.miss, t) }
          // The middle of the bar goes with the hands, so what counts is how far apart they are.
          let apart = simd_length(set.grips[0] - set.grips[1]) / 2
          wide = (min(wide.0, apart), max(wide.1, apart))
          let skin = body.outline(in: scene, every: 1)
          let (low3, high3) = skin.reduce((skin[0], skin[0])) {
            (simd_min($0.0, $1), simd_max($0.1, $1))
          }
          let hip = set.grips[0] - set.place["thighL"]!
          let front = set.world["chest"]!.act(V3(0, 0, 1))
          let thigh = set.place["shinL"]! - set.place["thighL"]!
          let over = unit(simd_cross(V3(0, thigh.y, thigh.z), V3(1, 0, 0)))
          let middle = unit(V3(0, front.y, front.z) + over)
          crease.append(hip.z * middle.y - hip.y * middle.z)
          bar.append(
            skin.indices.filter { !flesh.isArm[$0] && abs(skin[$0].x) < 2 }.map {
              simd_length(SIMD2(skin[$0].y, skin[$0].z) - SIMD2(set.grips[0].y, set.grips[0].z))
                - Grip.radius
            }.min()!)
          let lowest = skin.min { $0.y < $1.y }!
          if lowest.y + 8.2 < floor {
            floor = lowest.y + 8.2
            deepest = "\(say(t)) by (\(say(lowest.x)), \(say(lowest.z)))"
          }
          // A thin bar can pass between two points of the skin, but not past the middle of a face.
          let middles = faces.map { (skin[$0.0] + skin[$0.1] + skin[$0.2]) / 3 }
          if step % 3 == 0, kg == loads[0] {
            let deep = flesh.deepest(skin, whole: whole)
            if deep.depth > own.0 {
              own = (deep.depth, "\(owners[deep.point]) × \(owners[deep.other])", t)
            }
          }
          for (name, size) in strain(set, before) where size > joints[name]?.0 ?? 0 {
            joints[name] = (size, t)
          }
          before = set
          let pose = body.pose(move, t)
          let sides = [pose, pose.right.first ?? pose]
          let all = skin.indices.map { abs(skin[$0].y + 8.2) }.min()!
          var rests = all
          var held: [Float] = [.infinity, .infinity]
          var foot = skin.indices.reduce(into: ["L": Float.infinity, "R": .infinity]) { all, i in
            guard owners[i].hasPrefix("foot") || owners[i].hasPrefix("toe") else { return }
            let side = String(owners[i].last!)
            all[side] = min(all[side]!, abs(skin[i].y + 8.2))
          }
          gear.root.enumerateChildNodes { node, _ in
            guard let shape = node.geometry else { return }
            var turn = node.simdWorldTransform
            let scale = V3(
              simd_length(turn.columns.0), simd_length(turn.columns.1),
              simd_length(turn.columns.2))
            for i in 0..<3 { turn[i] /= scale[i] }
            let back = turn.inverse
            let label = "\(node.title) \(type(of: shape))"
              .replacingOccurrences(of: "SCN", with: "")
            for (i, grip) in set.grips.enumerated() {
              let p = back * SIMD4(grip, 1)
              held[i] = min(held[i], abs(distance(V3(p.x, p.y, p.z), shape, scale) + Grip.radius))
            }
            var least = Float.infinity
            for (i, point) in skin.enumerated() {
              let p = back * SIMD4(point, 1)
              let d = distance(V3(p.x, p.y, p.z), shape, scale)
              least = min(least, d)
              if owners[i].hasPrefix("foot") || owners[i].hasPrefix("toe") {
                let side = String(owners[i].last!)
                foot[side] = min(foot[side]!, abs(d))
              }
              if d < -0.02 {
                let key = "\(label) × \(owners[i])"
                if d < worst[key]?.0 ?? 0 { worst[key] = (d, t) }
              }
            }
            for (i, point) in middles.enumerated() {
              let p = back * SIMD4(point, 1)
              let d = distance(V3(p.x, p.y, p.z), shape, scale)
              if d < -0.02 {
                let key = "\(label) × \(owners[faces[i].0])"
                if d < worst[key]?.0 ?? 0 { worst[key] = (d, t) }
              }
            }
            let (core, radius) = core(node)
            // A strap closes around the ankle or the wrist it pulls.
            let straps = [core.first, core.last].compactMap { $0 }.filter { end in
              node.title == "rope" && set.place.values.contains { simd_length($0 - end) < 0.8 }
            }
            for p in core where simd_clamp(p, low3, high3) == p {
              if straps.contains(where: { simd_length($0 - p) < 1 }) { continue }
              let (deep, i) = flesh.depth(of: p, skin)
              // Hands and what they close around are measured above.
              guard owners[i].range(of: "^(hand|finger|twist)", options: .regularExpression) == nil
              else { continue }
              let key = "\(label) through \(owners[i])"
              // A cable keeps a centimetre away from the face, and does not only miss it.
              let room: Float = node.title == "rope" && owners[i] == "head" ? 0.1 : 0
              let far = -(deep + radius + room)
              if far < through[key]?.0 ?? 0 { through[key] = (far, t) }
            }
            if node.title == "gear" {
              low = min(low, Self.skin(node).map(\.y).min()! + 8.2)
            }
            rests = min(rests, abs(least))
            let old = near[label] ?? (.infinity, -.infinity)
            near[label] = (min(old.0, least), max(old.1, least))
          }
          if !move.flies { air = max(air, rests) }
          for i in 0..<2 where whole || grasps && sides[i].fist > 0.9 {
            hold[i] = max(hold[i], held[i])
          }
          for (key, depth) in crossings(gear) where depth > crossed[key]?.0 ?? 0 {
            crossed[key] = (depth, t)
          }
          for (i, side) in ["L", "R"].enumerated() {
            let own = sides[i]
            let stands =
              [0, 1].contains(t) && own.leg == nil && own.foot.y < -6.6 && !move.flies
            if whole || stands { feet = max(feet, foot[side]!) }
          }
        }
        // The hands press on the outside of these, they do not close around them.
        let grasped: Float = [.goblet, .ball, .plate, .landmine].contains(move.kit) ? 0.42 : 0.05
        let load = kg == loads[0] ? "" : " with \(Int(kg)) kg"
        for (key, value) in worst where value.0 < -limit(key, move, whole: whole) {
          wrong.append("\(key) is \(say(-value.0)) deep at \(say(value.1))\(load)")
        }
        for (key, value) in through where value.0 < -limit(key, move, whole: whole) {
          wrong.append("\(key) is \(say(-value.0)) deep at \(say(value.1))\(load)")
        }
        for (key, value) in crossed where value.0 > 0.05 + ease {
          wrong.append("\(key) is \(say(value.0)) deep at \(say(value.1))\(load)")
        }
        guard kg == loads[0] else { continue }
        if move.carries, bar.max()! > touch {
          wrong.append("the bar is \(say(bar.max()!)) above the body that carries it")
        }
        if move.carries, crease.max()! - crease.min()! > roll {
          wrong.append("the bar rolls \(say(crease.max()! - crease.min()!)) along the body")
        }
        if floor < -0.05 - ease { wrong.append("the floor is \(say(-floor)) deep at \(deepest)") }
        if own.0 > 0 {
          wrong.append("\(own.1) is \(say(own.0)) deep at \(say(own.2))")
        }
        if hold.max()! > Self.miss + (whole ? 0 : grasped) {
          wrong.append("a hand is \(say(hold.max()!)) from its grip")
        }
        if air > touch + ease { wrong.append("the body floats \(say(air)) above what carries it") }
        if low < -0.08 - ease { wrong.append("what is held is \(say(-low)) under the floor") }
        for (name, value) in joints {
          wrong.append("\(name) \(say(value.0)) at \(say(value.1))")
        }
        if miss > Self.miss + ease / 2 {
          wrong.append("a limb is \(say(miss)) short at \(say(missed))")
        }
        let holdsBar =
          [.barbell, .curved].contains(move.kit)
          || move.pieces.contains { part in
            if case .hands = part.on, case .roll = part.form { true } else { false }
          }
        if holdsBar, wide.1 - wide.0 > slip + ease {
          wrong.append("the hands slide \(say(wide.1 - wide.0)) along the bar")
        }
        for (i, part) in move.pieces.enumerated() {
          // Its ends are round, so SceneKit makes one that is too short thinner. It has to be a wheel.
          guard case .roll(let radius, let long) = part.form, long < radius * 2 else { continue }
          wrong.append("part \(i) is rounded and shorter than it is thick")
        }
        for (i, part) in move.pieces.enumerated() where part.look == .pad {
          guard let (_, most) = near.first(where: { $0.key.hasPrefix("part \(i) ") })?.value
          else { continue }
          if case .stack = part.form { continue }
          if most > touch + ease { wrong.append("part \(i) is \(say(most)) away from the body") }
        }
        let hangs = move.pieces.contains { part in
          if case .limb("shin") = part.on { true } else { false }
        }
        if !hangs, feet > touch + ease {
          wrong.append("a foot is \(say(feet)) above what it stands on")
        }
        if tells {
          print("\(move.name): own \(own.1) \(say(own.0)), feet \(say(feet))")
          print("    bar", bar.map(say).joined(separator: " "))
          if move.carries { print("    crease", crease.map(say).joined(separator: " ")) }
          for (key, value) in near.sorted(by: { $0.key < $1.key }) where value.1 < 1.5 {
            print("    \(key) \(say(value.0)) to \(say(value.1))")
          }
        }
      }
      faults += wrong.count
      print(wrong.isEmpty ? "ok   \(move.name)" : "FAIL \(move.name)")
      for line in wrong.sorted() { print("       \(line)") }
    }
    if faults > 0 { exit(1) }
  }
}
extension SCNNode {
  var title: String { name ?? parent?.title ?? "gear" }
}
extension Part.Spot {
  /// In the hands, so they have to close around it.
  var isHeld: Bool {
    switch self {
    case .hand, .hands, .fist: true
    default: false
    }
  }
}
