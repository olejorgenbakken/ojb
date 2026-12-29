import SceneKit
import simd

/// What the body can have on. Everything soft is the skin itself, lifted out and smoothed, so it
/// follows the bones as the skin does.
enum Wear: String, CaseIterable {
  case shorts, swimShorts, trousers, pyjamaTrousers
  case tee, tank, sweater, shirt, pyjamaShirt, raincoat, tie, scarf
  case shoes, headband, beanie, cap, nightcap, rainHat, sunglasses
}

/// One point of the skin at rest, and how far along the arm it is.
private struct Patch {
  var at: V3, out: V3, along: Float
  /// One on the arm and zero on the body.
  var arm: Float
  var isFront: Bool { out.z > 0.1 }
}

/// How something soft is cut. The cut is how far inside the edge a point is, and less than zero
/// outside it.
private struct Cloth {
  var ink: Ink, trim: Ink? = nil, wide: Float = 0.2, stripe: Ink? = nil
  var smooth = 60
  /// Tops hang from the chest.
  var isLoose: Bool { smooth >= 200 }
  /// How far out it is where it lies closest.
  var close: Float = 0.09
  var out: (Patch) -> Float = { _ in 0.12 }
  var cut: (Patch) -> Float
}

private let (white, light, grey, dark) = (
  Ink(white: 0.93, alpha: 1), Ink(white: 0.7, alpha: 1), Ink(white: 0.42, alpha: 1),
  Ink(white: 0.16, alpha: 1)
)
private let yellow = Ink(red: 0.98, green: 0.93, blue: 0.1, alpha: 1)

extension Wear {
  private static func ramp(_ x: Float, _ from: Float, _ to: Float) -> Float {
    let t = max(0, min(1, (x - from) / (to - from)))
    return t * t * (3 - 2 * t)
  }
  /// The neck is how wide the opening around it is.
  private static func top(sleeve: Float, hem: Float, neck: Float = 1.25) -> (Patch) -> Float {
    { p in
      let body = min(
        p.at.y - hem, simd_distance(p.at, V3(0, 7, 0.2)) - neck,
        4 * (6.95 - p.at.y - 0.3 * max(0, p.at.z - 0.5)))
      return simd_mix(body, min(body + 3, sleeve - p.along), p.arm)
    }
  }
  private static func legs(to end: Float, waist: Float) -> (Patch) -> Float {
    { p in min(waist - p.at.y, p.at.y - end) - p.arm * 9 }
  }
  /// Falls from the chest instead of following the stomach.
  private static func loose(_ out: Float) -> (Patch) -> Float {
    { p in
      let from = V3(p.at.x / 2.05, 0, (p.at.z - 0.15) / 1.55)
      let isOutside = simd_dot(simd_normalize(V3(p.at.x, 0, p.at.z - 0.15)), p.out) > 0.4
      let falls = isOutside ? max(0, 1 - simd_length(from)) * 1.7 : 0
      return out + falls * (1 - ramp(p.at.y, 3, 4.6)) * (1 - p.arm)
    }
  }
  /// Wider towards the end of the leg.
  private static func hang(_ end: Float, by more: Float) -> (Patch) -> Float {
    { p in 0.1 + more * (1 - ramp(p.at.y, end, 0.6)) }
  }
  private static func hat(_ low: Float) -> (Patch) -> Float {
    { p in p.at.y - low - 0.12 * (p.at.z - 0.5) }
  }

  fileprivate var cloth: Cloth? {
    switch self {
    case .shorts:
      Cloth(
        ink: dark, trim: grey, out: Self.hang(-2.4, by: 0.22), cut: Self.legs(to: -2.4, waist: 1.95)
      )
    case .swimShorts:
      Cloth(
        ink: yellow, trim: white, out: Self.hang(-1.5, by: 0.24),
        cut: Self.legs(to: -1.5, waist: 1.8))
    case .trousers:
      Cloth(
        ink: dark, trim: grey, out: Self.hang(-7, by: 0.4), cut: Self.legs(to: -7.1, waist: 1.95))
    case .pyjamaTrousers:
      Cloth(
        ink: white, trim: light, stripe: light, out: Self.hang(-7, by: 0.3),
        cut: Self.legs(to: -7, waist: 1.9))
    case .tee:
      Cloth(
        ink: white, trim: light, smooth: 200, close: 0.12, out: Self.loose(0.2),
        cut: Self.top(sleeve: 1.9, hem: 0.5))
    case .tank:
      Cloth(
        ink: yellow, trim: white, wide: 0.12, smooth: 200, out: Self.loose(0.15),
        cut: { p in
          let x = abs(p.at.x)
          let scoop = p.at.z > 0.1 ? 5 + 2.6 * max(0, x - 0.3) : 5.6 + 2 * max(0, x - 0.3)
          return min(p.at.y - 0.5, scoop - p.at.y, 1.65 - x + max(0, 4.6 - p.at.y))
            - 4 * max(0, p.arm - 0.75)
        })
    case .sweater:
      Cloth(
        ink: light, trim: white, wide: 0.25, smooth: 200, close: 0.2, out: Self.loose(0.3),
        cut: Self.top(sleeve: 5.2, hem: 0.7, neck: 1.05))
    case .shirt:
      Cloth(
        ink: white, trim: light, wide: 0.3, smooth: 200, out: { _ in 0.14 },
        cut: Self.top(sleeve: 5.3, hem: 1.4, neck: 1.05))
    case .pyjamaShirt:
      Cloth(
        ink: white, trim: light, stripe: light, smooth: 200, close: 0.15, out: Self.loose(0.24),
        cut: Self.top(sleeve: 5.4, hem: 0.2))
    case .raincoat:
      Cloth(
        ink: yellow, trim: white, wide: 0.15, smooth: 200, close: 0.2, out: Self.loose(0.34),
        cut: Self.top(sleeve: 5.4, hem: -0.1, neck: 1.05))
    case .tie:
      Cloth(
        ink: yellow, out: { _ in 0.17 },
        cut: { p in
          guard p.isFront, p.arm < 0.5 else { return -1 }
          let half = p.at.y > 5.9 ? 0.26 : 0.16 + 0.04 * (5.9 - p.at.y)
          return min(half - abs(p.at.x), p.at.y - 2.4 - abs(p.at.x), 6.4 - p.at.y)
        })
    case .scarf:
      Cloth(
        ink: yellow, trim: white, wide: 0.1, out: { _ in 0.2 },
        cut: { p in
          p.isFront && p.arm < 0.5
            ? min(0.38 - abs(p.at.x - 0.55), p.at.y - 3.4, 6.6 - p.at.y) : -1
        })
    case .headband:
      Cloth(ink: white, out: { _ in 0.08 }, cut: { p in 0.2 - abs(Self.hat(8.6)(p)) })
    case .beanie:
      Cloth(
        ink: grey, trim: yellow, wide: 0.36, out: { p in 0.15 + 0.2 * Self.ramp(p.at.y, 8.6, 9.2) },
        cut: Self.hat(8.45))
    case .cap, .rainHat:
      Cloth(
        ink: yellow, out: { p in 0.14 + 0.16 * Self.ramp(p.at.y, 8.6, 9.2) }, cut: Self.hat(8.55))
    case .nightcap:
      Cloth(
        ink: white, trim: light, wide: 0.3, stripe: light, smooth: 30,
        out: { p in 0.14 + 0.2 * Self.ramp(p.at.y, 8.6, 9.2) }, cut: Self.hat(8.5))
    case .shoes, .sunglasses: nil
    }
  }

  /// What is stiff, in the place it has when the body stands at rest.
  fileprivate var stiff: [(bone: String, node: SCNNode)] {
    var all: [(String, SCNNode)] = []
    func add(
      _ shape: SCNGeometry, _ ink: Ink, _ at: V3, turned: V3 = .zero, scale: V3 = V3(1, 1, 1),
      on bone: String = "head"
    ) {
      let part = Gear.shape(shape, ink, plain: true)
      if ink != dark { shape.firstMaterial!.roughness.contents = 0.95 }
      (part.simdPosition, part.simdEulerAngles, part.simdScale) = (at, turned, scale)
      all.append((bone, part))
    }
    switch self {
    case .sunglasses:
      for side in [Float(-1), 1] {
        add(
          SCNCapsule(capRadius: 0.22, height: 0.56), dark, V3(0.31 * side, 8.12, 1.4),
          turned: V3(0, 0.2 * side, .pi / 2), scale: V3(1, 1, 0.35))
        add(
          SCNBox(width: 0.06, height: 0.07, length: 1.1, chamferRadius: 0.02), dark,
          V3(0.7 * side, 8.16, 0.85))
      }
      add(
        SCNBox(width: 0.24, height: 0.07, length: 0.07, chamferRadius: 0.02), dark, V3(0, 8.17, 1.5)
      )
    case .cap:
      add(
        SCNCylinder(radius: 0.72, height: 0.07), yellow, V3(0, 8.66, 1.3), turned: V3(0.2, 0, 0),
        scale: V3(1, 1, 1.05))
    case .beanie: add(SCNSphere(radius: 0.32), white, V3(0, 9.6, 0.3))
    case .rainHat:
      add(
        SCNCone(topRadius: 0.85, bottomRadius: 1.5, height: 0.3), yellow, V3(0, 8.55, 0.42),
        turned: V3(-0.12, 0, 0))
    case .nightcap:
      let bend: [V3] = [
        V3(0, 9.3, 0.3), V3(0.35, 9.75, 0.15), V3(0.85, 9.85, 0), V3(1.25, 9.5, -0.05),
        V3(1.4, 8.95, -0.05), V3(1.42, 8.45, 0),
      ]
      for i in 0..<25 {
        let (at, rest) = (i / 5, Float(i % 5) / 5)
        add(
          SCNSphere(radius: CGFloat(0.58 - 0.018 * Float(i))), white,
          simd_mix(bend[at], bend[at + 1], V3(repeating: rest)))
      }
      add(SCNSphere(radius: 0.26), yellow, bend.last!)
    case .scarf:
      for (y, wide, turn) in [(Float(6.75), Float(0.95), Float(0.12)), (7.15, 0.8, 0.2)] {
        add(
          SCNTorus(ringRadius: CGFloat(wide), pipeRadius: 0.32), yellow, V3(0, y, 0.38),
          turned: V3(turn, 0, 0.06), on: "neck")
      }
    case .shoes:
      for side in ["L", "R"] {
        let x: Float = side == "L" ? 2.02 : -2.02
        let bone = "foot" + side
        add(
          SCNCapsule(capRadius: 0.62, height: 3.3), white, V3(x, -8.1, 0.98),
          turned: V3(.pi / 2, 0, 0), scale: V3(1, 1, 0.24), on: bone)
        add(SCNSphere(radius: 1), grey, V3(x, -7.96, 0.98), scale: V3(0.59, 0.6, 1.55), on: bone)
        add(
          SCNCapsule(capRadius: 0.55, height: 1.5), grey, V3(x, -7.55, -0.02), on: bone)
      }
    default: break
    }
    return all
  }
}

/// What the body has on now. It draws back from its edges when it is taken off.
final class Clothes {
  private(set) var on: Float = 1
  private var parts: [(node: SCNNode, material: SCNMaterial?, deep: Float)] = []

  init(_ wear: [Wear], on body: Body) {
    guard !wear.isEmpty else { return }
    var skin = Skin(body)
    for one in wear {
      if let cloth = one.cloth, let part = skin.cut(cloth) {
        body.root.addChildNode(part.node)
        parts.append(part)
      }
      for (bone, part) in one.stiff {
        let holder = SCNNode()
        holder.addChildNode(part)
        part.simdPosition -= body.rest[bone]!
        body.bones[bone]!.addChildNode(holder)
        parts.append((holder, nil, 0))
      }
    }
  }
  /// One is all on and zero is off.
  func put(on t: Float) {
    guard t != on else { return }
    on = t
    for part in parts {
      part.node.isHidden = t <= 0
      part.material?.setValue((1 - t) * part.deep, forKey: "gone")
      if part.material == nil { part.node.simdScale = V3(repeating: max(0.001, t)) }
    }
  }
  func remove() { parts.forEach { $0.node.removeFromParentNode() } }
}

/// The skin with the points that lie in the same place as one, so nothing opens where the map of
/// the muscles is cut.
private struct Skin {
  let body: Body
  /// The outside of what is on so far, which the next one lies over.
  var top: [V3]
  var places: [Patch] = [], same: [Int] = [], near: [[Int]] = []

  init(_ body: Body) {
    self.body = body
    top = body.points
    var seen: [V3: Int] = [:]
    for (i, at) in body.points.enumerated() {
      same.append(seen[at] ?? i)
      if seen[at] == nil { seen[at] = i }
    }
    let arms = body.order.map { name in
      ["arm", "fore", "twist", "hand", "fing"].contains(where: name.hasPrefix)
    }
    for (i, at) in body.points.enumerated() {
      let arm = (0..<4).reduce(Float(0)) {
        $0 + (arms[Int(body.pullers[i][$1])] ? body.pulls[i][$1] : 0)
      }
      places.append(Patch(at: at, out: body.normals[i], along: along(at), arm: arm))
    }
    var near = [Swift.Set<Int>](repeating: [], count: places.count)
    for f in stride(from: 0, to: body.faces.count, by: 3) {
      let corner = (0..<3).map { same[Int(body.faces[f + $0])] }
      for k in 0..<3 { near[corner[k]].formUnion([corner[(k + 1) % 3], corner[(k + 2) % 3]]) }
    }
    self.near = near.map(Array.init)
  }
  private func along(_ at: V3) -> Float {
    let (root, elbow, hand) = (body.rest["armL"]!, body.rest["foreL"]!, body.rest["handL"]!)
    let (p, upper) = (V3(abs(at.x), at.y, at.z), simd_length(elbow - root))
    let past = simd_dot(p - elbow, simd_normalize(hand - elbow))
    return past > 0 ? upper + past : min(simd_dot(p - root, simd_normalize(elbow - root)), upper)
  }

  /// Which way hanging cloth faces, so that the navel and the hips are not drawn through it.
  private func round(_ i: Int, _ at: V3, _ cloth: Cloth) -> V3 {
    guard cloth.isLoose else { return .zero }
    let much = max(0, min(1, (5 - at.y) / 1.6)) * (1 - places[i].arm)
    return simd_normalize(V3(at.x / 4.2, 0.02, (at.z - 0.15) / 2.4)) * much * 6
  }

  mutating func cut(_ cloth: Cloth) -> (node: SCNNode, material: SCNMaterial?, deep: Float)? {
    let out = places.map(cloth.out)
    let used = places.indices.filter { same[$0] == $0 && cloth.cut(places[$0]) > -1 }
    var now = zip(top, zip(places, out)).map { $0 + $1.0.out * $1.1 }
    for _ in 0..<cloth.smooth {
      let old = now
      for i in used where !near[i].isEmpty {
        let middle = near[i].reduce(V3.zero) { $0 + old[$1] } / Float(near[i].count)
        let next = (old[i] + middle) / 2
        let lifted = simd_dot(next - top[i], places[i].out)
        now[i] = top[i] + places[i].out * max(min(out[i], cloth.close), lifted)
      }
    }
    // Measured where the cloth ended up, so that an edge is straight.
    let cover = places.indices.map { i in
      var place = places[same[i]]
      place.at = now[same[i]]
      place.along = along(place.at)
      return cloth.cut(place)
    }
    var up = [V3](repeating: .zero, count: now.count)
    var numbers: [Int: UInt32] = [:]
    var corners: [UInt32] = []
    var chosen: [Int] = []
    for f in stride(from: 0, to: body.faces.count, by: 3) {
      let three = (0..<3).map { same[Int(body.faces[f + $0])] }
      guard three.contains(where: { cover[$0] > 0 }) else { continue }
      let across = simd_cross(now[three[1]] - now[three[0]], now[three[2]] - now[three[0]])
      for i in three {
        up[i] += across
        if numbers[i] == nil {
          numbers[i] = UInt32(chosen.count)
          chosen.append(i)
        }
        corners.append(numbers[i]!)
      }
    }
    guard !chosen.isEmpty else { return nil }
    // Also the corners just outside the edge, which the faces at the edge reach.
    for i in places.indices where numbers[same[i]] != nil { top[i] = now[same[i]] }
    let source = { (semantic: SCNGeometrySource.Semantic, parts: Int, values: [Float]) in
      SCNGeometrySource(
        data: values.withUnsafeBytes { Data($0) }, semantic: semantic, vectorCount: chosen.count,
        usesFloatComponents: true, componentsPerVector: parts, bytesPerComponent: 4, dataOffset: 0,
        dataStride: parts * 4)
    }
    let shape = SCNGeometry(
      sources: [
        source(.vertex, 3, chosen.flatMap { [now[$0].x, now[$0].y, now[$0].z] }),
        source(
          .normal, 3,
          chosen.flatMap { i -> [Float] in
            let n = simd_normalize(simd_normalize(up[i]) + round(i, now[i], cloth))
            return [n.x, n.y, n.z]
          }),
        source(.texcoord, 2, chosen.flatMap { [cover[$0], places[$0].at.x] }),
      ], elements: [SCNGeometryElement(indices: corners, primitiveType: .triangles)])
    let material = SCNMaterial()
    material.lightingModel = .physicallyBased
    material.roughness.contents = 0.95
    material.metalness.contents = 0.0
    material.isDoubleSided = true
    material.diffuse.contents = cloth.ink
    material.shaderModifiers = [
      .geometry: """
      #pragma varyings
      float2 cover;
      #pragma body
      out.cover = _geometry.texcoords[0];
      """,
      .surface: """
      #pragma arguments
      float gone;
      float wide;
      float lines;
      float4 trim;
      float4 stripe;
      #pragma body
      if (in.cover.x < gone) discard_fragment();
      if (lines > 0.5 && fract(in.cover.y * 1.6 + 0.25) < 0.5) _surface.diffuse = stripe;
      if (in.cover.x < wide) _surface.diffuse = trim;
      if (wide > 0 && abs(in.cover.x - wide) < 0.018) _surface.diffuse.rgb *= 0.72;
      """,
    ]
    let ink = { (ink: Ink) -> SCNVector4 in
      // The shader counts in light, and the colours are given as seen.
      let c = ink.parts
      return SCNVector4(pow(c.x, 2.2), pow(c.y, 2.2), pow(c.z, 2.2), 1)
    }
    material.setValue(Float(0), forKey: "gone")
    material.setValue(cloth.trim == nil ? 0 : cloth.wide, forKey: "wide")
    material.setValue(Float(cloth.stripe == nil ? 0 : 1), forKey: "lines")
    material.setValue(NSValue(scnVector4: ink(cloth.trim ?? cloth.ink)), forKey: "trim")
    material.setValue(NSValue(scnVector4: ink(cloth.stripe ?? cloth.ink)), forKey: "stripe")
    shape.materials = [material]
    let node = SCNNode(geometry: shape)
    let weights = source(.boneWeights, 4, chosen.flatMap { i in (0..<4).map { body.pulls[i][$0] } })
    let indices = SCNGeometrySource(
      data: Data(chosen.flatMap { i in (0..<4).map { body.pullers[i][$0] } }),
      semantic: .boneIndices, vectorCount: chosen.count, usesFloatComponents: false,
      componentsPerVector: 4, bytesPerComponent: 1, dataOffset: 0, dataStride: 4)
    node.skinner = body.bind(shape, weights, indices)
    return (node, material, chosen.map { cover[$0] }.max()!)
  }
}
