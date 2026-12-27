import SceneKit
import simd

#if canImport(UIKit)
  import UIKit
  typealias Ink = UIColor
#else
  import AppKit
  typealias Ink = NSColor
#endif

typealias V3 = SIMD3<Float>
typealias Turn = simd_quatf

/// The one body in the app: a skin, the bones that move it, and a map of which muscle is where.
/// Mesh, bones and weights are from MakeHuman, CC0.
final class Body {
  static let muscles = text("muscles").split(separator: "\n").map(String.init)
  static let map = [UInt8](data("muscles"))
  static let side = 2048

  let root = SCNNode()
  private(set) var bones: [String: SCNNode] = [:]
  private(set) var rest: [String: V3] = [:]
  private(set) var parent: [String: String] = [:]
  private(set) var order: [String] = []
  private let material = SCNMaterial()
  private var points: [V3] = [], places: [SIMD2<Float>] = [], pulls: [SIMD4<Float>] = [],
    pullers: [SIMD4<UInt8>] = [], faces: [UInt32] = []

  static func data(_ name: String) -> Data {
    try! Data(contentsOf: Bundle.main.url(forResource: name, withExtension: "bin")!)
  }
  static func text(_ name: String) -> String {
    try! String(
      contentsOf: Bundle.main.url(forResource: name, withExtension: "txt")!, encoding: .utf8)
  }

  init() {
    for line in Self.text("bones").split(separator: "\n") {
      let bits = line.split(separator: " ").map(String.init)
      let node = SCNNode()
      node.name = bits[0]
      let place = V3(Float(bits[2])!, Float(bits[3])!, Float(bits[4])!)
      node.simdPosition = place - (rest[bits[1]] ?? .zero)
      (bones[bits[1]] ?? root).addChildNode(node)
      bones[bits[0]] = node
      rest[bits[0]] = place
      order.append(bits[0])
      if bits[1] != "-" { parent[bits[0]] = bits[1] }
    }
    let all = Self.data("body")
    let (count, corners) = all.withUnsafeBytes {
      (Int($0.load(as: Int32.self)), Int($0.load(fromByteOffset: 4, as: Int32.self)))
    }
    all.withUnsafeBytes { raw in
      func f(_ i: Int) -> Float { raw.loadUnaligned(fromByteOffset: 8 + i * 4, as: Float.self) }
      for i in 0..<count {
        points.append(V3(f(i * 3), f(i * 3 + 1), f(i * 3 + 2)))
        places.append(.init(f(count * 6 + i * 2), f(count * 6 + i * 2 + 1)))
        let w = count * 8 + i * 4
        pulls.append(.init(f(w), f(w + 1), f(w + 2), f(w + 3)))
        pullers.append(
          raw.loadUnaligned(fromByteOffset: 8 + count * 48 + i * 4, as: SIMD4<UInt8>.self))
      }
      let first = (8 + count * 52 + 3) / 4 * 4
      faces = (0..<corners).map {
        raw.loadUnaligned(fromByteOffset: first + $0 * 4, as: UInt32.self)
      }
    }
    var at = 8
    func take(_ bytes: Int) -> Data {
      defer { at += bytes }
      return all.subdata(in: at..<at + bytes)
    }
    func source(_ semantic: SCNGeometrySource.Semantic, _ parts: Int, float: Bool = true)
      -> SCNGeometrySource
    {
      let size = float ? 4 : 1
      return SCNGeometrySource(
        data: take(count * parts * size), semantic: semantic, vectorCount: count,
        usesFloatComponents: float, componentsPerVector: parts, bytesPerComponent: size,
        dataOffset: 0, dataStride: parts * size)
    }
    let shape = [source(.vertex, 3), source(.normal, 3), source(.texcoord, 2)]
    let weights = source(.boneWeights, 4)
    let indices = source(.boneIndices, 4, float: false)
    at = (at + 3) / 4 * 4
    let skin = SCNGeometry(
      sources: shape,
      elements: [
        SCNGeometryElement(
          data: take(corners * 4), primitiveType: .triangles, primitiveCount: corners / 3,
          bytesPerIndex: 4)
      ])
    material.lightingModel = .physicallyBased
    material.roughness.contents = 0.62
    material.metalness.contents = 0.0
    material.isDoubleSided = true
    material.diffuse.mipFilter = .linear
    skin.materials = [material]
    let node = SCNNode(geometry: skin)
    node.name = "skin"
    node.skinner = SCNSkinner(
      baseGeometry: skin, bones: order.map { bones[$0]! },
      boneInverseBindTransforms: order.map {
        let place = rest[$0]!
        return NSValue(
          scnMatrix4: SCNMatrix4MakeTranslation(.init(-place.x), .init(-place.y), .init(-place.z)))
      }, boneWeights: weights, boneIndices: indices)
    node.skinner!.skeleton = bones["hips"]
    root.addChildNode(node)
    paint([:])
  }

  /// Colours the muscles on the skin itself.
  func paint(
    _ colours: [String: Ink], skin: Ink = Ink(white: 0.62, alpha: 1),
    muscle: Ink = Ink(white: 0.47, alpha: 1), edge: Swift.Set<String> = []
  ) {
    func bytes(_ ink: Ink) -> UInt32 {
      var r: CGFloat = 0
      var g: CGFloat = 0
      var b: CGFloat = 0
      var a: CGFloat = 0
      #if canImport(UIKit)
        ink.getRed(&r, green: &g, blue: &b, alpha: &a)
      #else
        ink.usingColorSpace(.sRGB)!.getRed(&r, green: &g, blue: &b, alpha: &a)
      #endif
      func byte(_ x: CGFloat) -> UInt32 { UInt32(max(0, min(255, x * 255))) }
      return byte(r) | byte(g) << 8 | byte(b) << 16 | 0xff00_0000
    }
    // The low bits say which muscle, bit 6 says the left side.
    let table = (0..<128).map { i -> UInt32 in
      guard i & 63 < Self.muscles.count else { return 0 }
      let name = Self.muscles[i & 63]
      return bytes(
        name == "none"
          ? skin
          : colours[name] ?? (i & 64 > 0 ? colours["left " + name] : colours["right " + name])
            ?? muscle)
    }
    let edges = (0..<128).map {
      $0 & 63 < Self.muscles.count && edge.contains(Self.muscles[$0 & 63])
    }
    #if os(watchOS)
      let step = 2
    #else
      let step = 1
    #endif
    let side = Self.side / step
    let white = bytes(Ink(white: 1, alpha: 1))
    let reach = 7
    var pixels = [UInt32](repeating: 0, count: side * side)
    Self.map.withUnsafeBufferPointer { map in
      pixels.withUnsafeMutableBufferPointer { out in
        for y in 0..<side {
          for x in 0..<side {
            let at = y * step * Self.side + x * step
            let i = Int(map[at])
            var ink = table[i]
            if edges[i], x > reach, y > reach, x < side - reach, y < side - reach,
              Int(map[at - reach]) & 63 != i & 63 || Int(map[at + reach]) & 63 != i & 63
                || Int(map[at - reach * Self.side]) & 63 != i & 63
                || Int(map[at + reach * Self.side]) & 63 != i & 63
            {
              ink = white
            }
            out[y * side + x] = ink
          }
        }
      }
    }
    let image = pixels.withUnsafeBytes { raw in
      CGImage(
        width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
        provider: CGDataProvider(data: Data(raw) as CFData)!, decode: nil, shouldInterpolate: true,
        intent: .defaultIntent)!
    }
    material.diffuse.contents = image
  }

  /// The muscle a line through the room meets first, and whether it is on the left.
  func hit(from: V3, to: V3) -> (String, Bool)? {
    let moved = order.map { name -> simd_float4x4 in
      var back = matrix_identity_float4x4
      back.columns.3 = SIMD4(-rest[name]!, 1)
      return bones[name]!.presentation.simdWorldTransform * back
    }
    let now = points.indices.map { i -> V3 in
      var sum = SIMD4<Float>.zero
      for k in 0..<4 where pulls[i][k] > 0 {
        sum += pulls[i][k] * (moved[Int(pullers[i][k])] * SIMD4(points[i], 1))
      }
      return V3(sum.x, sum.y, sum.z)
    }
    let ray = to - from
    var near = Float.infinity
    var found: (String, Bool)?
    for f in stride(from: 0, to: faces.count, by: 3) {
      let (i, j, k) = (Int(faces[f]), Int(faces[f + 1]), Int(faces[f + 2]))
      let e1 = now[j] - now[i]
      let e2 = now[k] - now[i]
      let h = simd_cross(ray, e2)
      let a = simd_dot(e1, h)
      guard abs(a) > 1e-9 else { continue }
      let s = from - now[i]
      let u = simd_dot(s, h) / a
      let q = simd_cross(s, e1)
      let v = simd_dot(ray, q) / a
      let t = simd_dot(e2, q) / a
      guard u >= 0, v >= 0, u + v <= 1, t > 0, t < near else { continue }
      near = t
      let uv = places[i] * (1 - u - v) + places[j] * u + places[k] * v
      let x = min(Self.side - 1, max(0, Int(uv.x * Float(Self.side))))
      let y = min(Self.side - 1, max(0, Int(uv.y * Float(Self.side))))
      let index = Int(Self.map[y * Self.side + x])
      let name = Self.muscles[index & 63]
      found = name == "none" ? nil : (name, index & 64 > 0)
    }
    return found
  }

  /// Soft light from above and a rim from behind, so the shape reads on dark and on light.
  static func light(_ scene: SCNScene) {
    func lamp(_ type: SCNLight.LightType, _ power: CGFloat, _ from: V3) {
      let node = SCNNode()
      node.light = SCNLight()
      node.light!.type = type
      node.light!.intensity = power
      node.simdPosition = from
      if type == .directional { node.simdLook(at: .zero) }
      scene.rootNode.addChildNode(node)
    }
    lamp(.ambient, 260, .zero)
    lamp(.directional, 900, V3(-6, 14, 12))
    lamp(.directional, 420, V3(12, 4, 6))
    lamp(.directional, 700, V3(3, 8, -14))
  }
}
