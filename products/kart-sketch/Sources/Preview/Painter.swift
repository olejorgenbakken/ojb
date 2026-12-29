import Foundation
import Shapes
import Sky
import World

/// Draws a frame with a depth buffer, one light and one shadow map.
struct Painter {
  let width: Int
  let height: Int
  let frame: Frame
  let meshes: [Mesh]
  private var eye: SIMD3<Float>
  private var right: SIMD3<Float>
  private var up: SIMD3<Float>
  private var forward: SIMD3<Float>
  private var pixels: [SIMD3<Float>]
  private var depths: [Float]

  private static let shadowSize = 2048
  private static let shadowReach: Float = 90
  private var shadow: [Float]
  private var shadowRight = SIMD3<Float>(1, 0, 0)
  private var shadowUp = SIMD3<Float>(0, 1, 0)
  private var shadowMiddle = SIMD3<Float>.zero

  init(width: Int, height: Int, frame: Frame, meshes: [Mesh]) {
    (self.width, self.height, self.frame, self.meshes) = (width, height, frame, meshes)
    (eye, right, up, forward) = (frame.camera.eye, frame.camera.right, frame.camera.up, frame.camera.forward)
    pixels = Array(repeating: .zero, count: width * height)
    depths = Array(repeating: .infinity, count: width * height)
    shadow = Array(repeating: .infinity, count: Self.shadowSize * Self.shadowSize)
  }

  mutating func look(from eye: SIMD3<Float>, at target: SIMD3<Float>) {
    self.eye = eye
    forward = (target - eye).normalized
    right = SIMD3(0, 1, 0).cross(forward).normalized
    up = forward.cross(right)
  }

  mutating func paint() {
    paintSky()
    let hasSun = frame.light.sun.x > 0 && frame.sun.y > 0
    if hasSun { paintShadows() }
    let half = frame.camera.half
    for batch in frame.batches {
      let mesh = meshes[batch.mesh]
      for instance in batch.instances {
        let seen = placed(mesh, instance)
        for index in stride(from: 0, to: mesh.indices.count, by: 3) {
          let corners = (0..<3).map { seen[Int(mesh.indices[index + $0])] }
          paint(corners, instance.look, half, hasSun)
        }
      }
    }
  }

  private func placed(_ mesh: Mesh, _ instance: Instance) -> [Vertex] {
    var one = Mesh()
    one.add(mesh, at: instance.transform)
    return one.vertices
  }

  private func sky(_ ray: SIMD3<Float>) -> SIMD3<Float> {
    let height = ray.dot(frame.worldUp)
    let light = frame.light
    var colour = light.horizon + (light.zenith - light.horizon) * max(0, height).squareRoot()
    colour *= 1 - 0.4 * min(1, max(0, -height * 1.5))
    let near = max(0, ray.dot(frame.sun))
    colour += light.sun * pow(near, 60) * 0.4
    if near > 0.9992, height > 0 { colour += light.sun * 4 }
    return colour
  }

  private mutating func paintSky() {
    let half = frame.camera.half
    for y in 0..<height {
      for x in 0..<width {
        let u = (Float(x) + 0.5) / Float(width) * 2 - 1
        let v = 1 - (Float(y) + 0.5) / Float(height) * 2
        pixels[y * width + x] = sky((forward + right * u * half.x + up * v * half.y).normalized)
      }
    }
  }

  private mutating func paintShadows() {
    let sun = frame.sun
    shadowRight = SIMD3(0, 0, 1).cross(sun).normalized
    shadowUp = sun.cross(shadowRight)
    shadowMiddle = eye + forward * 50
    let size = Float(Self.shadowSize)
    for batch in frame.batches {
      let mesh = meshes[batch.mesh]
      for instance in batch.instances where instance.look.w > 0 {
        let points = placed(mesh, instance).map { vertex -> SIMD3<Float> in
          let from = vertex.position - shadowMiddle
          return [
            (from.dot(shadowRight) / Self.shadowReach + 1) / 2 * size,
            (from.dot(shadowUp) / Self.shadowReach + 1) / 2 * size, -from.dot(sun),
          ]
        }
        for index in stride(from: 0, to: mesh.indices.count, by: 3) {
          let (a, b, c) = (
            points[Int(mesh.indices[index])], points[Int(mesh.indices[index + 1])],
            points[Int(mesh.indices[index + 2])]
          )
          Self.cover(a, b, c, Self.shadowSize, Self.shadowSize) { x, y, one, two, three in
            let depth = a.z * one + b.z * two + c.z * three
            let at = y * Self.shadowSize + x
            if depth < shadow[at] { shadow[at] = depth }
          }
        }
      }
    }
  }

  private func isShaded(_ place: SIMD3<Float>) -> Bool {
    let from = place - shadowMiddle
    let size = Float(Self.shadowSize)
    let x = (from.dot(shadowRight) / Self.shadowReach + 1) / 2 * size
    let y = (from.dot(shadowUp) / Self.shadowReach + 1) / 2 * size
    guard x >= 0, y >= 0, x < size, y < size else { return false }
    return -from.dot(frame.sun) > shadow[Int(y) * Self.shadowSize + Int(x)] + 0.15
  }

  private mutating func paint(
    _ corners: [Vertex], _ look: SIMD4<Float>, _ half: SIMD2<Float>, _ hasSun: Bool
  ) {
    let near: Float = 0.1
    var shape = corners.map { vertex -> (Vertex, Float) in
      (vertex, (vertex.position - eye).dot(forward))
    }
    if shape.allSatisfy({ $0.1 < near }) { return }
    if shape.contains(where: { $0.1 < near }) {
      var cut: [(Vertex, Float)] = []
      for index in shape.indices {
        let (one, two) = (shape[index], shape[(index + 1) % shape.count])
        if one.1 >= near { cut.append(one) }
        if (one.1 >= near) != (two.1 >= near) {
          let share = (near - one.1) / (two.1 - one.1)
          cut.append(
            (
              Vertex(
                one.0.position + (two.0.position - one.0.position) * share,
                one.0.normal + (two.0.normal - one.0.normal) * share), near
            ))
        }
      }
      shape = cut
    }
    guard shape.count > 2 else { return }
    let points = shape.map { vertex, depth -> SIMD3<Float> in
      let from = vertex.position - eye
      return [
        (from.dot(right) / (depth * half.x) + 1) / 2 * Float(width),
        (1 - from.dot(up) / (depth * half.y)) / 2 * Float(height), 1 / depth,
      ]
    }
    for index in 1..<(shape.count - 1) {
      let (a, b, c) = (points[0], points[index], points[index + 1])
      let (va, vb, vc) = (shape[0].0, shape[index].0, shape[index + 1].0)
      Self.cover(a, b, c, width, height) { x, y, one, two, three in
        let inverse = a.z * one + b.z * two + c.z * three
        let depth = 1 / inverse
        let at = y * width + x
        guard depth < depths[at] else { return }
        depths[at] = depth
        let (sa, sb, sc) = (a.z * one * depth, b.z * two * depth, c.z * three * depth)
        let place = va.position * sa + vb.position * sb + vc.position * sc
        let normal = (va.normal * sa + vb.normal * sb + vc.normal * sc).normalized
        pixels[at] = colour(place, normal, look, hasSun)
      }
    }
  }

  private func colour(
    _ place: SIMD3<Float>, _ normal: SIMD3<Float>, _ look: SIMD4<Float>, _ hasSun: Bool
  ) -> SIMD3<Float> {
    var light = frame.light.ambient * (0.7 + 0.3 * normal.y)
    let facing = normal.dot(frame.sun)
    if hasSun, facing > 0, !isShaded(place + normal * 0.05) {
      light += frame.light.sun * facing.squareRoot()
    }
    let own = look.x * light + look.y
    let away = place - eye
    let far = max(0, min(1, away.length / (900 - 700 * frame.haze)))
    let haze = sky(away.normalized)
    return own + (haze - own) * far * far
  }

  /// Every pixel in a triangle, with how much of each corner it is.
  private static func cover(
    _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ width: Int, _ height: Int,
    _ body: (Int, Int, Float, Float, Float) -> Void
  ) {
    let area = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
    guard abs(area) > 1e-9 else { return }
    let low = SIMD2(min(a.x, min(b.x, c.x)), min(a.y, min(b.y, c.y)))
    let high = SIMD2(max(a.x, max(b.x, c.x)), max(a.y, max(b.y, c.y)))
    guard high.x >= 0, high.y >= 0, low.x < Float(width), low.y < Float(height) else { return }
    let xs = Int(max(0, low.x))...Int(min(Float(width - 1), high.x))
    for y in Int(max(0, low.y))...Int(min(Float(height - 1), high.y)) {
      for x in xs {
        let (px, py) = (Float(x) + 0.5, Float(y) + 0.5)
        let two = ((px - a.x) * (c.y - a.y) - (c.x - a.x) * (py - a.y)) / area
        let three = ((b.x - a.x) * (py - a.y) - (px - a.x) * (b.y - a.y)) / area
        let one = 1 - two - three
        if one >= 0, two >= 0, three >= 0 { body(x, y, one, two, three) }
      }
    }
  }

  /// A PNG without compression.
  func png() -> Data {
    var raw: [UInt8] = []
    raw.reserveCapacity(height * (width * 3 + 1))
    for y in 0..<height {
      raw.append(0)
      for x in 0..<width {
        let colour = pixels[y * width + x]
        for channel in 0..<3 {
          let value = max(0, min(1, colour[channel]))
          let shown = value < 0.0031308 ? value * 12.92 : 1.055 * pow(value, 1 / 2.4) - 0.055
          raw.append(UInt8(shown * 255 + 0.5))
        }
      }
    }
    func big(_ value: UInt32) -> [UInt8] { (0..<4).map { UInt8(truncatingIfNeeded: value >> (24 - 8 * $0)) } }
    let table = (0..<256).map { start -> UInt32 in
      (0..<8).reduce(UInt32(start)) { value, _ in value & 1 == 1 ? 0xEDB8_8320 ^ (value >> 1) : value >> 1 }
    }
    func chunk(_ name: String, _ body: [UInt8]) -> [UInt8] {
      let all = Array(name.utf8) + body
      let check = all.reduce(UInt32.max) { table[Int(($0 ^ UInt32($1)) & 255)] ^ ($0 >> 8) }
      return big(UInt32(body.count)) + all + big(~check)
    }
    var packed: [UInt8] = [0x78, 1]
    var at = 0
    while at < raw.count {
      let count = min(65535, raw.count - at)
      let isLast: UInt8 = at + count == raw.count ? 1 : 0
      packed += [isLast, UInt8(count & 255), UInt8(count >> 8), UInt8(~count & 255), UInt8((~count >> 8) & 255)]
      packed += raw[at..<(at + count)]
      at += count
    }
    var (one, two) = (UInt32(1), UInt32(0))
    for byte in raw {
      one = (one + UInt32(byte)) % 65521
      two = (two + one) % 65521
    }
    packed += big(two << 16 | one)
    return Data(
      [137, 80, 78, 71, 13, 10, 26, 10]
        + chunk("IHDR", big(UInt32(width)) + big(UInt32(height)) + [8, 2, 0, 0, 0])
        + chunk("IDAT", packed) + chunk("IEND", []))
  }
}
