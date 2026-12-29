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
extension Ink {
  /// Red, green and blue as seen, from none to all.
  var parts: V3 {
    var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
    #if canImport(UIKit)
      getRed(&r, green: &g, blue: &b, alpha: &a)
    #else
      usingColorSpace(.sRGB)!.getRed(&r, green: &g, blue: &b, alpha: &a)
    #endif
    return V3(Float(r), Float(g), Float(b))
  }
}
typealias Turn = simd_quatf

/// The one body in the app: a skin, the bones that move it, and a map of which muscle is where.
/// Mesh, bones and weights are from MakeHuman, CC0.
final class Body {
  static let muscles = text("muscles").split(separator: "\n").map(String.init)
  static let map = [UInt8](data("muscles"))
  static let side = 2048
  /// How far every point is from the nearest furrow, at half the size of the map. After that comes
  /// how far it is from where its muscle ends.
  static let swell = [UInt8](data("swell"))
  static let half = 1024

  let root = SCNNode()
  private(set) var bones: [String: SCNNode] = [:]
  private(set) var rest: [String: V3] = [:]
  private(set) var parent: [String: String] = [:]
  private(set) var order: [String] = []
  /// The last movement whose balance is worked out.
  var done: Move?
  private var owned: [String] = []
  private let material = SCNMaterial()
  private var left: Float = 0
  private(set) var points: [V3] = [], normals: [V3] = [], pulls: [SIMD4<Float>] = [],
    pullers: [SIMD4<UInt8>] = []
  private var places: [SIMD2<Float>] = []
  private(set) var faces: [UInt32] = []
  /// How thick the left leg is all the way around, from the line between its joints: eight rings
  /// from the top of the bone to its end, sixteen directions each, the first one straight ahead.
  private(set) lazy var girth: [String: [Float]] = {
    var all: [String: [Float]] = [:]
    for (bone, next) in [("thighL", "shinL"), ("shinL", "footL")] {
      let (from, line) = (rest[bone]!, rest[next]! - rest[bone]!)
      let mine = UInt8(order.firstIndex(of: bone)!)
      var rings = [Float](repeating: 0, count: 8 * 16)
      for (i, point) in points.enumerated() {
        let most = (0..<4).max { pulls[i][$0] < pulls[i][$1] }!
        guard pullers[i][most] == mine else { continue }
        let t = simd_dot(point - from, line) / simd_length_squared(line)
        let away = point - from - line * t
        let ring = max(0, min(7, Int(t * 8)))
        let turn = Int((atan2(away.x, away.z) / (2 * .pi) * 16).rounded() + 16) % 16
        rings[ring * 16 + turn] = max(rings[ring * 16 + turn], simd_length(away))
      }
      all[bone] = rings
    }
    return all
  }()
  /// How far the head reaches forward and back from its joint, in rows this far apart from below
  /// the chin and up.
  static let row: Float = 0.1, chin: Float = -1.5
  private(set) lazy var face: [(front: Float, back: Float)] = {
    var rows = [(front: Float, back: Float)](repeating: (-.infinity, .infinity), count: 50)
    let mine = UInt8(order.firstIndex(of: "head")!)
    for (i, point) in points.enumerated() {
      let most = (0..<4).max { pulls[i][$0] < pulls[i][$1] }!
      let at = point - rest["head"]!
      let row = Int(((at.y - Self.chin) / Self.row).rounded())
      guard pullers[i][most] == mine, rows.indices.contains(row) else { continue }
      rows[row] = (max(rows[row].front, at.z), min(rows[row].back, at.z))
    }
    return rows
  }()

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
        let n = count * 3 + i * 3
        normals.append(V3(f(n), f(n + 1), f(n + 2)))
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
    material.roughness.contents = 0.85
    material.metalness.contents = 0.0
    material.isDoubleSided = true
    material.normal.contents = Self.relief
    material.normal.mipFilter = .linear
    material.ambientOcclusion.contents = Self.furrows
    material.diffuse.mipFilter = .linear
    // The skin does not shine, so the place for that holds the colours it had before.
    material.emission.mipFilter = .linear
    material.shaderModifiers = [
      .surface: """
      #pragma arguments
      float left;
      #pragma body
      _surface.diffuse = mix(_surface.diffuse, _surface.emission, left);
      _surface.emission = float4(0);
      """
    ]
    skin.materials = [material]
    let node = SCNNode(geometry: skin)
    node.name = "skin"
    node.skinner = bind(skin, weights, indices)
    root.addChildNode(node)
    paint([:])
    fade(0)
  }

  /// Lets the bones move something that is shaped after the body.
  func bind(_ shape: SCNGeometry, _ weights: SCNGeometrySource, _ indices: SCNGeometrySource)
    -> SCNSkinner
  {
    let skinner = SCNSkinner(
      baseGeometry: shape, bones: order.map { bones[$0]! },
      boneInverseBindTransforms: order.map {
        let place = rest[$0]!
        return NSValue(
          scnMatrix4: SCNMatrix4MakeTranslation(.init(-place.x), .init(-place.y), .init(-place.z)))
      }, boneWeights: weights, boneIndices: indices)
    skinner.skeleton = bones["hips"]
    return skinner
  }

  /// Colours the muscles on the skin itself. The colour reaches almost to the edge of each muscle.
  func paint(_ colours: [String: Ink], edge: Swift.Set<String> = [], dark: Bool = true) {
    material.diffuse.contents = Self.painted(colours, edge: edge, dark: dark)
  }
  private static func painted(_ colours: [String: Ink], edge: Swift.Set<String>, dark: Bool)
    -> CGImage
  {
    let skin = Ink(white: 0.72, alpha: 1).parts * 255
    // The low bits say which muscle, bit 6 says the left side.
    let table = (0..<128).map { i -> V3? in
      guard i & 63 < Self.muscles.count else { return nil }
      let name = Self.muscles[i & 63]
      return (colours[name] ?? colours[(i & 64 > 0 ? "left " : "right ") + name]).map {
        $0.parts * 255
      }
    }
    let edges = (0..<128).map {
      $0 & 63 < Self.muscles.count && edge.contains(Self.muscles[$0 & 63])
    }
    let line = V3(repeating: dark ? 255 : 20)
    return picture { at, x, y in
      let i = Int(Self.map[(y * Self.side + x) * 2])
      let deep = Float(Self.swell[at]) / 255
      let inner = Float(Self.swell[at + Self.half * Self.half]) / 255
      var ink = skin
      if let colour = table[i] {
        ink = simd_mix(skin, colour, V3(repeating: min(1, max(0, inner - 0.12) * 7)))
      }
      if edges[i], inner < 0.42 { ink = line } else { ink *= 1 - 0.34 * Self.seam(deep) }
      return ink
    }
  }

  /// The body as it stands now, without bones, for a place where it only stands still. It can lose
  /// its colours, and keeps those it has until then.
  func cast(in node: SCNNode) -> SCNNode {
    let place = { (bone: SCNNode) in node.simdConvertTransform(bone.simdWorldTransform, from: nil) }
    let shape = SCNGeometry(
      sources: [
        SCNGeometrySource(
          vertices: skinned(points.indices, bones: place).map { SCNVector3($0) }),
        SCNGeometrySource(
          normals: skinned(points.indices, facing: true, bones: place).map { SCNVector3(unit($0)) }),
        SCNGeometrySource(
          textureCoordinates: places.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) }),
      ], elements: [SCNGeometryElement(indices: faces, primitiveType: .triangles)])
    let skin = material.copy() as! SCNMaterial
    skin.emission.contents = Self.plain
    skin.setValue(Float(0), forKey: "left")
    shape.materials = [skin]
    return SCNNode(geometry: shape)
  }

  private static let plain = painted([:], edge: [], dark: false)
  /// Starts without colours, and gets those it has with `fade`.
  func pale() { material.emission.contents = Self.plain }

  /// Remembers the colours it has, before it gets new ones. Halfway it keeps those seen the most.
  func keep() {
    if left < 0.5 { material.emission.contents = material.diffuse.contents }
  }
  /// How much is left of the colours it had before.
  func fade(_ left: Float) {
    self.left = left
    material.setValue(left, forKey: "left")
  }

  private static func picture(_ ink: (Int, Int, Int) -> V3) -> CGImage {
    var pixels = [UInt32](repeating: 0, count: half * half)
    for y in 0..<half {
      for x in 0..<half {
        let c = simd_clamp(ink(y * half + x, x, y), .zero, V3(repeating: 255))
        pixels[y * half + x] =
          UInt32(c.x) | UInt32(c.y) << 8 | UInt32(c.z) << 16 | 0xff00_0000
      }
    }
    let data = pixels.withUnsafeBytes { Data($0) }
    return CGImage(
      width: half, height: half, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: half * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
      provider: CGDataProvider(data: data as CFData)!, decode: nil, shouldInterpolate: true,
      intent: .defaultIntent)!
  }
  /// The slopes of every muscle, so light falls on them as on something modelled.
  private static let relief = picture { at, x, y in
    guard x > 1, y > 1, x < half - 2, y < half - 2 else { return V3(128, 128, 255) }
    let h = { (i: Int, j: Int) in Float(swell[at + i + j * half]) / 255 }
    let across = h(2, 0) + h(1, 0) - h(-1, 0) - h(-2, 0)
    let down = h(0, 2) + h(0, 1) - h(0, -1) - h(0, -2)
    let n = simd_normalize(V3(-across * 2, down * 2, 1))
    return (n * 0.5 + 0.5) * 255
  }
  /// How near the border between two muscles. It is narrow, so the border is a line and not a shadow.
  private static func seam(_ deep: Float) -> Float {
    let x = max(0, 1 - deep / 0.3)
    return x * x * (3 - 2 * x)
  }
  private static let furrows = picture { at, _, _ in
    V3(repeating: 255 * (1 - 0.3 * seam(Float(swell[at]) / 255)))
  }

  /// Where points of the skin are now, or which way they face, with the bones where they are.
  private func skinned(
    _ chosen: some Sequence<Int>, facing: Bool = false, bones place: (SCNNode) -> simd_float4x4
  ) -> [V3] {
    let start = facing ? normals : points
    let moved = order.map { name -> simd_float4x4 in
      var back = matrix_identity_float4x4
      back.columns.3 = SIMD4(-rest[name]!, 1)
      return place(bones[name]!) * back
    }
    return chosen.map { i -> V3 in
      var sum = SIMD4<Float>.zero
      for k in 0..<4 where pulls[i][k] > 0 {
        sum += pulls[i][k] * (moved[Int(pullers[i][k])] * SIMD4(start[i], facing ? 0 : 1))
      }
      return V3(sum.x, sum.y, sum.z)
    }
  }
  /// A thin spread of the skin, enough to know how much room the body takes.
  func outline(in node: SCNNode, every step: Int = 9) -> [V3] {
    skinned(stride(from: 0, to: points.count, by: step)) {
      node.simdConvertTransform($0.simdWorldTransform, from: nil)
    }
  }
  /// How low the skin on these bones comes in one pose, without moving the body.
  func lowest(_ set: Set, _ names: [String]) -> Float {
    if owned.isEmpty { owned = owners }
    var low = Float.infinity
    for i in stride(from: 0, to: points.count, by: 3)
    where names.contains(where: owned[i].hasPrefix) {
      var y: Float = 0
      for j in 0..<4 where pulls[i][j] > 0 {
        let name = order[Int(pullers[i][j])]
        y += pulls[i][j] * (set.place[name]! + set.world[name]!.act(points[i] - rest[name]!)).y
      }
      low = min(low, y)
    }
    return low
  }
  /// The bone that moves each point the most.
  var owners: [String] {
    points.indices.map { i in
      order[Int(pullers[i][(0..<4).max { pulls[i][$0] < pulls[i][$1] }!])]
    }
  }

  /// The muscle a line through the room meets first, and whether it is on the left.
  func hit(from: V3, to: V3) -> (String, Bool)? {
    let now = skinned(points.indices, bones: { $0.presentation.simdWorldTransform })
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
}
