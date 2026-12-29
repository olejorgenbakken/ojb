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
  /// how far in it is from where its muscle ends: twenty points in all, and four of them are outside.
  static let swell = [UInt8](data("swell"))
  static let half = 1024

  /// The skin that is drawn. Every body has the same one.
  private static var fine: Fine?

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
  private(set) var places: [SIMD2<Float>] = []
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
    let fine = Self.fine ?? Fine(self)
    Self.fine = fine
    let skin = SCNGeometry(sources: fine.shape, elements: [fine.faces])
    material.lightingModel = .physicallyBased
    // The skin is as rough everywhere and is not metal, so these two hold where each muscle ends and
    // which of them are marked. Neither is changed as a colour would be.
    material.roughness.contents = Self.ends
    material.roughness.mipFilter = .linear
    material.metalness.mipFilter = .linear
    material.isDoubleSided = true
    material.normal.contents = Self.relief
    material.normal.mipFilter = .linear
    material.ambientOcclusion.contents = Self.furrows
    material.diffuse.mipFilter = .linear
    // The skin does not shine, so the place for that holds the colours it had before.
    material.emission.mipFilter = .linear
    material.shaderModifiers = [.surface: Self.ink]
    material.setValue(Self.light(0.72), forKey: "bare")
    skin.materials = [material]
    let node = SCNNode(geometry: skin)
    node.name = "skin"
    node.skinner = bind(skin, fine.weights, fine.indices)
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

  /// How much light a grey gives, which a shader works with.
  private static func light(_ grey: Float) -> Float { pow((grey + 0.055) / 1.055, 2.4) }
  /// Finds the edges for each point of the screen and not in a picture, so they are as sharp from
  /// close by. The colour reaches almost to the edge of each muscle, and a line goes around those
  /// that are chosen.
  private static let ink = """
    #pragma arguments
    float left;
    float bare;
    float line;
    #pragma body
    float deep = _surface.roughness * 20.0;
    float soft = max(fwidth(deep), 0.001);
    float3 ink = mix(_surface.diffuse.rgb, _surface.emission.rgb, left);
    float mark = _surface.metalness * 3.0;
    float across = (_surface.diffuseTexcoord.x + _surface.diffuseTexcoord.y) * 1024.0 / 7.0;
    float stripe = saturate((abs(fract(across * 0.5) - 0.5) * 2.0 - 0.5) / max(fwidth(across), 0.001) + 0.5);
    if (mark > 1.5) { ink *= mix(float3(1.0), float3(0.24, 0.12, 0.13), stripe); }
    ink = mix(float3(bare), ink, saturate((deep - 6.4) / soft + 0.5));
    float seam = (1.0 - _surface.ambientOcclusion) / 0.3;
    ink *= pow(1.0 - 0.34 * seam, 2.2);
    if (mark > 0.5 && (mark < 1.5 || mark > 2.5)) {
      ink = mix(ink, float3(line), saturate((deep - 6.2) / soft + 0.5) * saturate((10.6 - deep) / soft + 0.5));
    }
    _surface.diffuse = float4(ink, 1.0);
    _surface.emission = float4(0.0);
    _surface.roughness = 0.85;
    _surface.metalness = 0.0;
    """

  /// Colours the muscles on the skin itself. Those in `edge` get a line around them, and those in
  /// `hurt` get stripes.
  func paint(
    _ colours: [String: Ink], edge: Swift.Set<String> = [], hurt: Swift.Set<String> = [],
    dark: Bool = true
  ) {
    // The low bits say which muscle, bit 6 says the left side.
    let names = (0..<128).map { i -> [String] in
      guard i & 63 < Self.muscles.count else { return [] }
      let name = Self.muscles[i & 63]
      return [name, (i & 64 > 0 ? "left " : "right ") + name]
    }
    let inks = names.map { both -> UInt32 in
      let c = (both.lazy.compactMap { colours[$0] }.first?.parts ?? V3(repeating: 0.72)) * 255
      return UInt32(c.x) | UInt32(c.y) << 8 | UInt32(c.z) << 16 | 0xff00_0000
    }
    let marks = names.map { both -> UInt8 in
      (both.contains(where: edge.contains) ? 85 : 0)
        + (both.contains(where: hurt.contains) ? 170 : 0)
    }
    material.diffuse.contents = Self.picture(Self.spots.map { inks[Int($0)] })
    material.metalness.contents =
      marks.allSatisfy { $0 == 0 } ? 0.0 : Self.field(Self.spots.map { marks[Int($0)] })
    material.setValue(dark ? 1 : Self.light(0.08), forKey: "line")
  }

  /// Remembers the colours it has, before it gets new ones. Halfway it keeps those seen the most.
  func keep() {
    if left < 0.5 { material.emission.contents = material.diffuse.contents }
  }
  /// How much is left of the colours it had before.
  func fade(_ left: Float) {
    self.left = left
    material.setValue(left, forKey: "left")
  }

  /// Which muscle every point of the pictures belongs to.
  private static let spots = (0..<half * half).map {
    map[$0 / half * 2 * side + $0 % half * 2]
  }
  private static let ends = field(Array(swell[(half * half)...]))
  private static func picture(_ pixels: [UInt32]) -> CGImage {
    image(pixels.withUnsafeBytes { Data($0) }, 4, CGColorSpace.sRGB, .noneSkipLast)
  }
  /// Numbers and not colours. The space is linear, so they come out as they went in.
  private static func field(_ numbers: [UInt8]) -> CGImage {
    image(Data(numbers), 1, CGColorSpace.linearGray, .none)
  }
  private static func image(
    _ data: Data, _ bytes: Int, _ space: CFString, _ alpha: CGImageAlphaInfo
  ) -> CGImage {
    CGImage(
      width: half, height: half, bitsPerComponent: 8, bitsPerPixel: bytes * 8,
      bytesPerRow: half * bytes, space: CGColorSpace(name: space)!,
      bitmapInfo: CGBitmapInfo(rawValue: alpha.rawValue),
      provider: CGDataProvider(data: data as CFData)!, decode: nil, shouldInterpolate: true,
      intent: .defaultIntent)!
  }
  /// The slopes of every muscle, so light falls on them as on something modelled.
  private static let relief = picture(
    (0..<half * half).map { at in
      let (y, x) = at.quotientAndRemainder(dividingBy: half)
      guard x > 1, y > 1, x < half - 2, y < half - 2 else { return 0xffff_8080 }
      let h = { (i: Int, j: Int) in Float(swell[at + i + j * half]) / 255 }
      let across = h(2, 0) + h(1, 0) - h(-1, 0) - h(-2, 0)
      let down = h(0, 2) + h(0, 1) - h(0, -1) - h(0, -2)
      let n = simd_normalize(V3(-across * 2, down * 2, 1))
      let c = (n * 0.5 + 0.5) * 255
      return UInt32(c.x) | UInt32(c.y) << 8 | UInt32(c.z) << 16 | 0xff00_0000
    })
  /// How near the border between two muscles. It is narrow, so the border is a line and not a shadow.
  private static func seam(_ deep: Float) -> Float {
    let x = max(0, 1 - deep / 0.3)
    return x * x * (3 - 2 * x)
  }
  private static let furrows = field(
    swell[..<(half * half)].map { UInt8(255 * (1 - 0.3 * seam(Float($0) / 255))) })

  /// Where points of the skin are now, with the bones where they are.
  private func skinned(_ chosen: some Sequence<Int>, bones place: (SCNNode) -> simd_float4x4)
    -> [V3]
  {
    let moved = order.map { name -> simd_float4x4 in
      var back = matrix_identity_float4x4
      back.columns.3 = SIMD4(-rest[name]!, 1)
      return place(bones[name]!) * back
    }
    return chosen.map { i -> V3 in
      var sum = SIMD4<Float>.zero
      for k in 0..<4 where pulls[i][k] > 0 {
        sum += pulls[i][k] * (moved[Int(pullers[i][k])] * SIMD4(points[i], 1))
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

  /// Which muscle each point of the skin belongs to.
  private(set) lazy var flesh: [String] = places.map { place in
    let x = min(Self.side - 1, max(0, Int(place.x * Float(Self.side))))
    let y = min(Self.side - 1, max(0, Int(place.y * Float(Self.side))))
    return Self.muscles[Int(Self.map[(y * Self.side + x)]) & 63]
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
