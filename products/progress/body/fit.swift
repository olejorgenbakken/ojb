import AppKit
import SceneKit
import simd

/// Measures every point of the skin against every piece of equipment and against the body itself,
/// all the way through each movement. Fails when something goes through the body, when a hand
/// slides along or misses what it holds, or when a pad or a foot does not touch.
@main struct Fit {
  /// How deep a point may be. Flesh and pads give way, a cable and a bar do not.
  static func limit(_ key: String, _ move: Move) -> Float {
    let soft = move.parts.indices.contains {
      move.parts[$0].look == .pad && key.hasPrefix("part \($0) ")
    }
    return key.hasPrefix("rope")
      ? 0.05 : soft || key.hasPrefix("gear Box") ? 0.16 : move.carries ? 0.12 : 0.08
  }
  static let selfLimit: Float = 0.3, touch: Float = 0.16, slip: Float = 0.06, miss: Float = 0.05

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
    case let rod as SCNCylinder:
      return round(Float(rod.radius) * scale.x, Float(rod.height) / 2 * scale.y)
    case let ring as SCNTube: return round(Float(ring.outerRadius), Float(ring.height) / 2)
    default: return .infinity
    }
  }

  /// How deep the arms are in the rest of the body.
  struct Flesh {
    let isArm: [Bool], arms: [Int], rest: [Int], faces: [(Int, Int, Int)]
    init(_ body: Body, _ owners: [String]) {
      let isArm = owners.map { name in
        ["arm", "fore", "twist", "hand", "finger"].contains { name.hasPrefix($0) }
      }
      let trunk = owners.map { name in
        ["hips", "spine", "chest", "neck", "head", "thigh", "shin"].contains { name.hasPrefix($0) }
      }
      self.isArm = isArm
      arms = owners.indices.filter { isArm[$0] && !owners[$0].hasPrefix("arm") && $0 % 5 == 0 }
      rest = owners.indices.filter { trunk[$0] }
      faces = stride(from: 0, to: body.faces.count, by: 3).compactMap { i in
        let (a, b, c) = (Int(body.faces[i]), Int(body.faces[i + 1]), Int(body.faces[i + 2]))
        return trunk[a] && trunk[b] && trunk[c] ? (a, b, c) : nil
      }
    }
    func deepest(_ skin: [V3]) -> (depth: Float, arm: Int, rest: Int) {
      var worst: (depth: Float, arm: Int, rest: Int) = (0, 0, 0)
      for i in arms {
        let p = skin[i]
        var near = Float.infinity
        var at = 0
        for j in rest {
          let d = simd_length_squared(skin[j] - p)
          if d < near { (near, at) = (d, j) }
        }
        let depth = near.squareRoot()
        guard depth > worst.depth, depth < 2.5 else { continue }
        // How much of the view all around is skin seen from the inside.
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
        if abs(angle) > 2.4 * .pi { worst = (depth, i, at) }
      }
      return worst
    }
  }

  static func main() {
    let arguments = CommandLine.arguments.dropFirst()
    let tells = arguments.contains("-all")
    let names = arguments.filter { $0 != "-all" }
    let body = Body()
    let owners = body.owners
    let flesh = Flesh(body, owners)
    let scene = SCNNode()
    scene.addChildNode(body.root)
    var faults = 0
    func say(_ number: Float) -> String { String(format: "%.2f", number) }
    for move in Move.all where names.isEmpty || names.contains(move.name) {
      var wrong: [String] = []
      let loads: [Double] =
        switch move.kit {
        case .none: [move.kg]
        case .dumbbells: [move.kg, 40]
        default: [move.kg, 180]
        }
      for kg in loads {
        let gear = Gear(move, kg: kg)
        var worst: [String: (Float, Float)] = [:]
        var near: [String: (Float, Float)] = [:]
        var floor: Float = 0
        var hold: [Float] = [0, 0]
        var miss: Float = 0
        var wide: (Float, Float) = (.infinity, 0)
        var bar: [Float] = []
        var feet: Float = 0
        var own: (Float, String, Float) = (0, "", 0)
        for step in 0...12 {
          let t = Float(step) / 12
          let set = body.stand(move, at: t, gear: gear)
          miss = max(miss, set.miss)
          wide = (min(wide.0, set.grips[0].x), max(wide.1, set.grips[0].x))
          let skin = body.outline(in: scene, every: 1)
          bar.append(
            skin.indices.filter { !flesh.isArm[$0] && abs(skin[$0].x) < 2 }.map {
              simd_length(SIMD2(skin[$0].y, skin[$0].z) - SIMD2(set.grips[0].y, set.grips[0].z))
                - Grip.radius
            }.min()!)
          floor = min(floor, skin.map(\.y).min()! + 8.2)
          if step % 3 == 0, kg == loads[0] {
            let deep = flesh.deepest(skin)
            if deep.depth > own.0 {
              own = (deep.depth, "\(owners[deep.arm]) × \(owners[deep.rest])", t)
            }
          }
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
            let old = near[label] ?? (.infinity, -.infinity)
            near[label] = (min(old.0, least), max(old.1, least))
          }
          for i in 0..<2 { hold[i] = max(hold[i], held[i]) }
          feet = max(feet, foot["L"]!, foot["R"]!)
        }
        let load = kg == loads[0] ? "" : " with \(Int(kg)) kg"
        for (key, value) in worst where value.0 < -limit(key, move) {
          wrong.append("\(key) is \(say(-value.0)) deep at \(say(value.1))\(load)")
        }
        guard kg == loads[0] else { continue }
        if move.carries, bar.max()! > touch {
          wrong.append("the bar is \(say(bar.max()!)) above the body that carries it")
        }
        if floor < -0.05 { wrong.append("the floor is \(say(-floor)) deep") }
        if own.0 > selfLimit { wrong.append("\(own.1) is \(say(own.0)) deep at \(say(own.2))") }
        if hold.max()! > Self.miss { wrong.append("a hand is \(say(hold.max()!)) from its grip") }
        if miss > Self.miss { wrong.append("a limb is \(say(miss)) short") }
        let holdsBar =
          [.barbell, .curved].contains(move.kit)
          || move.parts.contains { part in
            if case .hands = part.on, case .roll = part.form { true } else { false }
          }
        if holdsBar, wide.1 - wide.0 > slip {
          wrong.append("the hands slide \(say(wide.1 - wide.0)) along the bar")
        }
        for (i, part) in move.parts.enumerated() where part.look == .pad {
          guard let (_, most) = near.first(where: { $0.key.hasPrefix("part \(i) ") })?.value
          else { continue }
          if case .stack = part.form { continue }
          if most > touch { wrong.append("part \(i) is \(say(most)) away from the body") }
        }
        let hangs = move.parts.contains { part in
          if case .limb("shin") = part.on { true } else { false }
        }
        if !hangs, feet > touch { wrong.append("a foot is \(say(feet)) above what it stands on") }
        if tells {
          print("\(move.name): own \(own.1) \(say(own.0)), feet \(say(feet))")
          print("    bar", bar.map(say).joined(separator: " "))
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
