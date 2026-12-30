import AppKit
import SceneKit
import simd

/// Writes a body and its equipment as shapes, for body/draw.html to draw on Linux, where there is no
/// SceneKit: Draw <folder> "Squat:1" "Rest". The number is how far into the movement it is.
@main struct Draw {
  static func main() throws {
    let asked = CommandLine.arguments.dropFirst(2)
    let folder = URL(filePath: CommandLine.arguments[1])
    for one in asked {
      let bits = one.split(separator: ":").map(String.init)
      let body = Body()
      let scene = SCNNode()
      scene.addChildNode(body.root)
      var things: [[String: Any]] = []
      var (main, helps, turn): ([String], [String], Float) = ([], [], 0)
      if bits[0] != "Bones" {
        let move = bits[0] == "Rest" ? .standing : Move.all.first { $0.name == bits[0] } ?? Patterns.move(bits[0])!
        (main, helps, turn) = (move.main, move.helps, move.turn)
        let gear = Gear(move, kg: move.kg)
        scene.addChildNode(gear.root)
        _ = body.stand(move, at: 0, gear: gear)
        _ = body.stand(move, at: bits.count > 1 ? Float(bits[1])! : 0, gear: gear)
        gear.root.enumerateHierarchy { node, _ in
          guard let shape = node.geometry, !node.isHidden else { return }
          things.append(thing(node, shape))
        }
      }
      let places = body.order.map { name in
        body.bones[name]!.simdWorldTransform
      }
      var (points, normals): ([Float], [Float]) = ([], [])
      for i in body.points.indices {
        var (at, way): (V3, V3) = (.zero, .zero)
        for k in 0..<4 where body.pulls[i][k] > 0 {
          let bone = Int(body.pullers[i][k])
          let near = body.points[i] - body.rest[body.order[bone]]!
          let (p, n) = (places[bone] * SIMD4(near, 1), places[bone] * SIMD4(body.normals[i], 0))
          at += body.pulls[i][k] * V3(p.x, p.y, p.z)
          way += body.pulls[i][k] * V3(n.x, n.y, n.z)
        }
        points += [at.x, at.y, at.z]
        normals += [way.x, way.y, way.z]
      }
      let out: [String: Any] = [
        "points": points.map { Int($0 * 10000) }, "normals": normals.map { Int($0 * 1000) },
        "places": body.places.flatMap { [Int($0.x * 100000), Int($0.y * 100000)] },
        "faces": body.faces.map(Int.init), "things": things,
        "main": main, "helps": helps, "turn": Double(turn),
      ]
      try JSONSerialization.data(withJSONObject: out).write(
        to: folder.appending(path: bits[0].lowercased().replacing(" ", with: "-") + ".json"))
    }
  }
  static func thing(_ node: SCNNode, _ shape: SCNGeometry) -> [String: Any] {
    let m = node.simdWorldTransform
    let ink = (shape.firstMaterial?.diffuse.contents as? Ink)?.parts ?? V3(1, 0, 1)
    let (kind, size): (String, [CGFloat]) =
      switch shape {
      case let s as SCNBox: ("box", [s.width, s.height, s.length, s.chamferRadius])
      case let s as SCNSphere: ("sphere", [s.radius])
      case let s as SCNCylinder: ("rod", [s.radius, s.height])
      case let s as SCNCapsule: ("capsule", [s.capRadius, s.height])
      case let s as SCNTube: ("tube", [s.innerRadius, s.outerRadius, s.height])
      case let s as SCNTorus: ("ring", [s.ringRadius, s.pipeRadius])
      default: ("unknown", [])
      }
    return [
      "kind": kind, "size": size.map(Double.init),
      "at": (0..<4).flatMap { c in (0..<4).map { Double(m[c][$0]) } },
      "ink": [ink.x, ink.y, ink.z].map(Double.init),
      "metal": shape.firstMaterial?.metalness.contents as? Double ?? 0 > 0,
    ]
  }
}
