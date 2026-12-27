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
      ? 0.05 : soft || key.hasPrefix("gear Box") ? 0.16 : move.carries ? 0.12 : 0.06
  }
  static let selfLimit: Float = 0.05, touch: Float = 0.16, slip: Float = 0.06, miss: Float = 0.05
  static let roll: Float = 0.2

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

  /// How deep one part of the body is in another: each arm in the trunk, the legs and the other
  /// arm, and each leg in the other leg. Neighbours that bend together are left out.
  struct Flesh {
    let isArm: [Bool]
    private var pairs: [(points: [Int], skin: [Int], faces: [(Int, Int, Int)])] = []
    init(_ body: Body, _ owners: [String]) {
      let has = { (i: Int, parts: [String]) in parts.contains { owners[i].hasPrefix($0) } }
      let hand = ["fore", "twist", "hand", "finger"]
      let leg = ["thigh", "shin", "foot", "toe"]
      let trunk = ["hips", "spine", "chest", "neck", "head"]
      let all = owners.indices
      isArm = all.map { has($0, hand + ["arm"]) }
      let faces = stride(from: 0, to: body.faces.count, by: 3).map { i in
        (Int(body.faces[i]), Int(body.faces[i + 1]), Int(body.faces[i + 2]))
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
    func deepest(_ skin: [V3], _ normals: [V3]) -> (depth: Float, point: Int, other: Int) {
      var worst: (depth: Float, point: Int, other: Int) = (0, 0, 0)
      for pair in pairs {
        guard !pair.skin.isEmpty else { continue }
        for i in pair.points {
          let p = skin[i]
          var near = Float.infinity
          var at = 0
          for j in pair.skin {
            let d = simd_length_squared(skin[j] - p)
            if d < near { (near, at) = (d, j) }
          }
          // Straight in from the skin, so the spacing between the points is not counted.
          let depth = simd_dot(skin[at] - p, normals[at])
          guard depth > worst.depth, depth < 2.5 else { continue }
          // How much of the view all around is skin seen from the inside.
          var angle: Float = 0
          for (a, b, c) in pair.faces {
            let (u, v, w) = (skin[a] - p, skin[b] - p, skin[c] - p)
            let (l, m, n) = (simd_length(u), simd_length(v), simd_length(w))
            angle +=
              2
              * atan2(
                simd_dot(u, simd_cross(v, w)),
                l * m * n + simd_dot(u, v) * n + simd_dot(v, w) * l + simd_dot(w, u) * m)
          }
          if abs(angle) > 2 * .pi { worst = (depth, i, at) }
        }
      }
      return worst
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

  static func main() {
    let arguments = CommandLine.arguments.dropFirst()
    let tells = arguments.contains("-all")
    let names = arguments.filter { $0 != "-all" }
    let body = Body()
    let owners = body.owners
    let flesh = Flesh(body, owners)
    let faces = stride(from: 0, to: body.faces.count, by: 3).map { i in
      (Int(body.faces[i]), Int(body.faces[i + 1]), Int(body.faces[i + 2]))
    }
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
        var crossed: [String: (Float, Float)] = [:]
        var miss: Float = 0
        var wide: (Float, Float) = (.infinity, 0)
        var bar: [Float] = []
        var crease: [Float] = []  // from the hip joint to the bar it carries
        var feet: Float = 0
        var own: (Float, String, Float) = (0, "", 0)
        for step in 0...24 {
          let t = Float(step) / 24
          let set = body.stand(move, at: t, gear: gear)
          miss = max(miss, set.miss)
          wide = (min(wide.0, set.grips[0].x), max(wide.1, set.grips[0].x))
          let skin = body.outline(in: scene, every: 1)
          let hip = set.grips[0] - set.place["thighL"]!
          crease.append(simd_length(V3(0, hip.y, hip.z)))
          bar.append(
            skin.indices.filter { !flesh.isArm[$0] && abs(skin[$0].x) < 2 }.map {
              simd_length(SIMD2(skin[$0].y, skin[$0].z) - SIMD2(set.grips[0].y, set.grips[0].z))
                - Grip.radius
            }.min()!)
          floor = min(floor, skin.map(\.y).min()! + 8.2)
          // A thin bar can pass between two points of the skin, but not past the middle of a face.
          let middles = faces.map { (skin[$0.0] + skin[$0.1] + skin[$0.2]) / 3 }
          if step % 3 == 0, kg == loads[0] {
            var normals = [V3](repeating: .zero, count: skin.count)
            for (a, b, c) in faces {
              let n = simd_cross(skin[b] - skin[a], skin[c] - skin[a])
              normals[a] += n
              normals[b] += n
              normals[c] += n
            }
            let deep = flesh.deepest(
              skin, normals.map { simd_length($0) > 0 ? simd_normalize($0) : $0 })
            if deep.depth > own.0 {
              own = (deep.depth, "\(owners[deep.point]) × \(owners[deep.other])", t)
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
            for (i, point) in middles.enumerated() {
              let p = back * SIMD4(point, 1)
              let d = distance(V3(p.x, p.y, p.z), shape, scale)
              if d < -0.02 {
                let key = "\(label) × \(owners[faces[i].0])"
                if d < worst[key]?.0 ?? 0 { worst[key] = (d, t) }
              }
            }
            let old = near[label] ?? (.infinity, -.infinity)
            near[label] = (min(old.0, least), max(old.1, least))
          }
          for i in 0..<2 { hold[i] = max(hold[i], held[i]) }
          for (key, depth) in crossings(gear) where depth > crossed[key]?.0 ?? 0 {
            crossed[key] = (depth, t)
          }
          feet = max(feet, foot["L"]!, foot["R"]!)
        }
        let load = kg == loads[0] ? "" : " with \(Int(kg)) kg"
        for (key, value) in worst where value.0 < -limit(key, move) {
          wrong.append("\(key) is \(say(-value.0)) deep at \(say(value.1))\(load)")
        }
        for (key, value) in crossed where value.0 > 0.05 {
          wrong.append("\(key) is \(say(value.0)) deep at \(say(value.1))\(load)")
        }
        guard kg == loads[0] else { continue }
        if move.carries, bar.max()! > touch {
          wrong.append("the bar is \(say(bar.max()!)) above the body that carries it")
        }
        if move.carries, crease.max()! - crease.min()! > roll {
          wrong.append("the bar rolls \(say(crease.max()! - crease.min()!)) along the body")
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
