import Dispatch
import Foundation
import Shapes
import Sky
import World

/// Draws a frame with a depth buffer, one light and one shadow map. What each function gives is the same
/// as the one with the same name in the app's shader, so change both together.
struct Painter {
  /// Of the picture, and how many times finer it is drawn, so that edges are smooth.
  let width: Int
  let height: Int
  let fine: Int
  let frame: Frame
  let meshes: [Mesh]
  /// Fills each mesh with black or white instead, to judge the outlines.
  var isBlack: ((Int) -> Bool)?
  /// Off to look at one thing by itself, or a tall one would be gone.
  var hasHaze = true
  private var eye: SIMD3<Float>
  private var right: SIMD3<Float>
  private var up: SIMD3<Float>
  private var forward: SIMD3<Float>
  private var half: SIMD2<Float>

  /// What is seen in each fine pixel. It gets its colour last, so that nothing hidden costs time.
  private struct Seen {
    var depth = Float.infinity
    var triangle = 0
  }
  private var seen: [Seen]
  private var pixels: [SIMD3<Float>]
  private var vertices: [Vertex] = []
  private var triangles: [Triangle] = []

  private static let shadowSize = ShadowView.size
  private var shadow: [Float]
  private let shadowView: ShadowView

  init(width: Int, height: Int, fine: Int, frame: Frame, meshes: [Mesh]) {
    (self.width, self.height, self.fine) = (width, height, fine)
    (self.frame, self.meshes) = (frame, meshes)
    (eye, right, up, forward) = (frame.camera.eye, frame.camera.right, frame.camera.up, frame.camera.forward)
    half = frame.camera.half
    seen = Array(repeating: Seen(), count: width * height * fine * fine)
    pixels = Array(repeating: .zero, count: width * height)
    shadow = Array(repeating: .infinity, count: Self.shadowSize * Self.shadowSize)
    shadowView = ShadowView(frame)
  }

  /// `reach` is how much is seen to each side, one metre away.
  mutating func look(from eye: SIMD3<Float>, at target: SIMD3<Float>, reach: Float? = nil) {
    self.eye = eye
    forward = (target - eye).normalized
    right = SIMD3(0, 1, 0).cross(forward).normalized
    up = forward.cross(right)
    if let reach { half = [reach, reach * Float(height) / Float(width)] }
  }

  mutating func paint() {
    place()
    if frame.hasShadows, isBlack == nil { paintShadows(vertices, triangles) }
    paint(vertices, triangles)
    let painter = self
    inBands(&pixels, width: width, height: height) { pixels, rows in
      for y in rows {
        for x in 0..<painter.width { pixels[y * painter.width + x] = painter.pixel(x, y) }
      }
    }
  }

  private struct Triangle {
    var corners: SIMD3<UInt32>
    var look: SIMD4<Float>
    var mesh: Int
  }

  /// Every triangle of every instance, in its place in the world and in its own paint.
  private mutating func place() {
    var all = Mesh()
    for batch in frame.batches {
      let bounds = meshes[batch.mesh].bounds
      for var instance in batch.instances {
        if !shadowView.reaches(bounds, at: instance.transform) { instance.look.z = 0 }
        let (first, start) = (all.indices.count, all.vertices.count)
        all.add(meshes[batch.mesh], at: instance.transform)
        for index in start..<all.vertices.count where all.vertices[index].paint.base.w == 0 {
          all.vertices[index].paint = instance.paint
        }
        for index in stride(from: first, to: all.indices.count, by: 3) {
          triangles.append(
            Triangle(
              corners: [all.indices[index], all.indices[index + 1], all.indices[index + 2]],
              look: instance.look, mesh: batch.mesh))
        }
      }
    }
    vertices = all.vertices
  }

  /// Fills rows at the same time on all cores. No two touch the same row.
  private func inBands<Value>(
    _ values: inout [Value], width: Int, height: Int,
    _ fill: (UnsafeMutableBufferPointer<Value>, Range<Int>) -> Void
  ) {
    let bands = 16
    values.withUnsafeMutableBufferPointer { values in
      nonisolated(unsafe) let (values, fill) = (values, fill)
      DispatchQueue.concurrentPerform(iterations: bands) { band in
        fill(values, (height * band / bands)..<(height * (band + 1) / bands))
      }
    }
  }

  private func pixel(_ x: Int, _ y: Int) -> SIMD3<Float> {
    let step = SIMD2(half.x * 2 / Float(width * fine), half.y * 2 / Float(height * fine))
    var sum = SIMD3<Float>.zero
    for part in 0..<(fine * fine) {
      let (column, row) = (x * fine + part % fine, y * fine + part / fine)
      let (u, v) = ((Float(column) + 0.5) * step.x - half.x, half.y - (Float(row) + 0.5) * step.y)
      let ray = forward + right * u + up * v
      let here = seen[row * width * fine + column]
      if let isBlack {
        sum += here.depth < .infinity && isBlack(triangles[here.triangle].mesh) ? .zero : .one
        continue
      }
      var shown = here.depth < .infinity ? surface(here, ray, step) : sky(ray.normalized)
      shown = toned(shown)
      for lamp in frame.lamps { shown += glow(lamp, ray, here.depth) }
      sum += pointwiseMin(shown, .one)
    }
    return sum / Float(fine * fine)
  }

  /// What the graphics card finds between the corners of a triangle, where a ray meets it.
  private func surface(_ here: Seen, _ ray: SIMD3<Float>, _ step: SIMD2<Float>) -> SIMD3<Float> {
    let triangle = triangles[here.triangle]
    let corners = [triangle.corners.x, triangle.corners.y, triangle.corners.z].map { vertices[Int($0)] }
    let from = corners[0].position - eye
    let (one, two) = (corners[1].position - corners[0].position, corners[2].position - corners[0].position)
    let flat = one.cross(two)
    /// How much there is of each corner.
    func shares(_ ray: SIMD3<Float>) -> SIMD3<Float> {
      let place = ray * (from.dot(flat) / ray.dot(flat)) - from
      let all = max(flat.dot(flat), 1e-20)
      let (b, c) = (place.cross(two).dot(flat) / all, one.cross(place).dot(flat) / all)
      return [1 - b - c, b, c]
    }
    func uv(_ share: SIMD3<Float>) -> SIMD2<Float> {
      let near = corners[0].uv * share.x + corners[1].uv * share.y
      return near + corners[2].uv * share.z
    }
    let share = shares(ray)
    let at = uv(share)
    let brush = painting(
      corners[0].material, at, uv(shares(ray + right * step.x)) - at, uv(shares(ray - up * step.y)) - at)
    var (normal, value, own) = (SIMD3<Float>.zero, Float.zero, Float.zero)
    var paint = (base: SIMD3<Float>.zero, light: SIMD3<Float>.zero, shade: SIMD3<Float>.zero, spot: SIMD3<Float>.zero)
    for (index, corner) in corners.enumerated() {
      normal += corner.normal * share[index]
      value += corner.value * share[index]
      own += Float(corner.glow) / 255 * share[index]
      paint.base += linearBytes(corner.paint.base) * share[index]
      paint.light += linearBytes(corner.paint.light) * share[index]
      paint.shade += linearBytes(corner.paint.shade) * share[index]
      paint.spot += linearBytes(corner.paint.spot) * share[index]
    }
    return colour(
      eye + ray * here.depth, normal.normalized, here.depth, corners[0].material.finish, paint, brush,
      triangle.look, value, own)
  }

  /// Bright light is pressed together, so that lit snow is never quite white and keeps its shapes.
  private func toned(_ colour: SIMD3<Float>) -> SIMD3<Float> {
    let knee: Float = 0.9
    var shown = colour
    for channel in 0..<3 where colour[channel] > knee {
      shown[channel] = 1 - (1 - knee) * exp((knee - colour[channel]) / (1 - knee))
    }
    return shown
  }

  // MARK: Paintings

  /// The strokes of a material: from -1 for shade to 1 for light, and how much of its spot. `x` and `y`
  /// are how far it is in the painting to the next pixels. Up to four samples where it is seen from the
  /// side, as the graphics card does.
  private func painting(
    _ material: Material, _ uv: SIMD2<Float>, _ x: SIMD2<Float>, _ y: SIMD2<Float>
  ) -> SIMD2<Float> {
    let levels = Painting.all[Int(material.rawValue)].levels
    let (wide, high) = ((x * x).sum().squareRoot(), (y * y).sum().squareRoot())
    let (long, short, way) = wide > high ? (wide, high, x) : (high, wide, y)
    let count = max(1, min(4, (long / max(short, 1e-9)).rounded(.up)))
    let level = max(0, min(Float(levels.count - 1), log2(max(long / count * Float(Painting.size), 1e-9))))
    let (first, share) = (Int(level), level - level.rounded(.down))
    var sum = SIMD2<Float>.zero
    for index in 0..<Int(count) {
      let at = uv + way * ((Float(index) + 0.5) / count - 0.5)
      sum += sample(levels[first], at) * (1 - share)
      if share > 0 { sum += sample(levels[first + 1], at) * share }
    }
    return sum / count * [2, 1] - [1, 0]
  }

  private func sample(_ level: [SIMD2<UInt8>], _ uv: SIMD2<Float>) -> SIMD2<Float> {
    let size = Int(Float(level.count).squareRoot())
    let at = (uv - uv.rounded(.down)) * Float(size) - 0.5
    let corner = at.rounded(.down)
    let share = at - corner
    let (x, y) = ((Int(corner.x) + size) % size, (Int(corner.y) + size) % size)
    let (right, up) = ((x + 1) % size, (y + 1) % size)
    let low = SIMD2<Float>(level[y * size + x]) * (1 - share.x) + SIMD2<Float>(level[y * size + right]) * share.x
    let high = SIMD2<Float>(level[up * size + x]) * (1 - share.x) + SIMD2<Float>(level[up * size + right]) * share.x
    return (low * (1 - share.y) + high * share.y) / 255
  }

  // MARK: Sky

  private func sky(_ ray: SIMD3<Float>) -> SIMD3<Float> {
    let light = frame.light
    let height = ray.dot(frame.worldUp)
    var colour = mix(light.horizon, light.zenith, smoothstep(-0.05, 0.17, height))
    // A few wide strokes of what is above in what is below, and the other way round.
    let around = SIMD2(atan2(ray.x, ray.z) * 1.1, height * 3)
    let stroke = sample(Painting.all[Int(Material.air.rawValue)].levels[0], around).x * 2 - 1
    colour = mix(
      colour, stroke > 0 ? light.horizon : light.zenith, abs(stroke) * 0.22 * saturate(height * 12))
    // The valley below, in haze.
    colour = mix(colour, light.haze, smoothstep(0.02, -0.04, height))
    let near = ray.dot(frame.sun)
    let day = 1 - light.dark
    let warm = mix(light.horizon, SIMD3(1, 0.93, 0.75), 0.6)
    colour = mix(colour, warm, day * (0.35 * pow(saturate(near), 14) + 0.4 * pow(saturate(near), 160)))
    // Large, with a clear edge.
    return mix(
      colour, SIMD3(1, 0.96, 0.82), day * smoothstep(0.9986, 0.9988, near) * smoothstep(-0.01, 0.01, height))
  }

  // MARK: Surfaces

  /// What a surface looks like in the light: see "Places and light" and "Materials" in `STYLE.md`.
  private func colour(
    _ place: SIMD3<Float>, _ normal: SIMD3<Float>, _ depth: Float, _ finish: Finish,
    _ paint: (base: SIMD3<Float>, light: SIMD3<Float>, shade: SIMD3<Float>, spot: SIMD3<Float>),
    _ brush: SIMD2<Float>, _ look: SIMD4<Float>, _ painted: Float, _ own: Float
  ) -> SIMD3<Float> {
    let light = frame.light
    let away = place - eye
    let ray = away.normalized
    // How much of the world a pixel covers. What is smaller than that would only flicker.
    let footprint = depth * frame.camera.half.y * 2 / 1800

    // A flat floor in the sun always gets all of the light, however low the sun is.
    let facing = normal.dot(frame.shine)
    let share = max(0, facing / frame.shine.y)
    let strong = share < 1 ? share.squareRoot() : 1.15 - 0.15 / share
    var open: Float = 1
    if light.direct > 0, facing > 0 { open = openness(place, normal, facing, 0.7 + 0.35 * finish.softness) }
    let sunny = 1 - light.direct + light.direct * strong * open

    // Where the paint goes: above 0 towards its light, and below towards its shade.
    var value = painted + look.y + brush.x
    // Brass mirrors a light sky, a dark line where the mountain begins, and light snow.
    let mirrored = (ray - normal * 2 * ray.dot(normal)).dot(frame.worldUp)
    value += finish.mirror
      * (0.7 * smoothstep(0.05, 0.12, mirrored) - 1.1 * smoothstep(0.35, 0.1, abs(mirrored + 0.2)))
    // What is not lit goes towards its own shade colour and is not only darker. What keeps its own colours
    // has a light that follows the camera instead, so it always has a side in light and one in shade.
    let side = normal.dot(right * -0.44 + up * 0.75 - forward * 0.5)
    let lightness = mix(min(sunny, 1), saturate(0.55 + 0.55 * side), look.x)
    value += (1 - finish.softness) * (1 - own) * (0.5 * lightness - 0.4)
    value = max(-1, min(1, value))

    // On snow, shade is the sunlight that does not get there.
    let sun = light.sun * sunny * (1 - finish.softness * max(0, -value))
    let floor = (light.ambient + light.sun) * 0.15 * (0.5 - 0.5 * normal.y)
    let lit = light.ambient * (0.8 + 0.2 * normal.y) + sun + floor
    // Only what is pale takes all of the colour of the light, or turquoise would be grey at sunset. And
    // the pale would be grey in shade without it.
    let strength = lit.dot([0.2126, 0.7152, 0.0722])
    let pale = paint.base.min() / max(paint.base.max(), 0.001)
    var shown = mix(SIMD3(repeating: strength), lit, max(finish.tint, pale))
    shown = mix(shown, SIMD3(repeating: 0.8 + 0.25 * side), look.x)
    shown = mix(shown, .one, own)

    var colour = value > 0 ? mix(paint.base, paint.light, value) : mix(paint.base, paint.shade, -value)
    colour = mix(colour, paint.spot, brush.y) * shown
    for lamp in frame.lamps.prefix(Frame.lit) {
      let to = lamp.place.xyz - place
      let far = to.length
      let near = saturate(1 - far / lamp.light.w)
      colour += paint.base * lamp.light.xyz * (light.dark * near * near * (0.6 + 0.6 * max(0, normal.dot(to) / far)))
    }

    // A highlight has an edge, and snow has single grains of it when the sun is low.
    let middle = (frame.shine - ray).normalized
    let shine = finish.gloss * smoothstep(finish.size, finish.size + finish.blur, normal.dot(middle))
    colour = mix(colour, paint.light * max(strength, look.x), shine * light.direct * open)
    if finish.softness > 0, light.direct > 0 {
      let low = smoothstep(0.5, 0.25, frame.shine.y) * light.direct * open
      colour += light.sun * glitter(SIMD2(place.x, place.z), ray, footprint) * low * max(0, normal.y)
    }
    let edge = pow(saturate(1 - abs(normal.dot(ray))), 3) * (1 - max(0, normal.y))
    colour = mix(colour, light.horizon, edge * finish.rim * (1 - own))
    // What shines is seen through it.
    return mix(colour, light.haze, haze(place, away.length) * (1 - max(own, look.x)))
  }

  /// None on the next two floors, and never so much that the mountains far away are gone.
  private func haze(_ place: SIMD3<Float>, _ far: Float) -> Float {
    guard hasHaze else { return 0 }
    let ahead = max(0, far - 45) / (260 - 170 * frame.haze)
    let below = max(0, eye.y - 14 - place.y) / 30
    return (0.33 + 0.5 * frame.haze) * (1 - exp(-ahead * ahead - below))
  }

  /// The soft light around a lamp, on top of all else.
  private func glow(_ lamp: Lamp, _ ray: SIMD3<Float>, _ depth: Float) -> SIMD3<Float> {
    let from = lamp.place.xyz - eye
    let far = from.dot(forward) - lamp.place.w
    guard far > 0.1, depth > far else { return .zero }
    let away = ray * far - from * (far / (far + lamp.place.w))
    let out = SIMD2(away.dot(right), away.dot(up)) / (3 * lamp.place.w)
    let near = saturate(1 - (out * out).sum().squareRoot())
    return lamp.light.xyz * (0.3 * near * near * (1 - haze(lamp.place.xyz, from.length)))
  }

  /// How much of the sun reaches a place, from 0 to 1.
  private func openness(
    _ place: SIMD3<Float>, _ normal: SIMD3<Float>, _ facing: Float, _ softness: Float
  ) -> Float {
    // Looked up a little above the surface, or it would shade itself. More so when the light only
    // brushes it, since each point of the map then covers a long part of it.
    let above = 0.04 + 0.16 * (1 - facing * facing).squareRoot()
    let at = shadowView.matrix * SIMD4(place + normal * above, 1)
    let edge = max(abs(at.x), abs(at.y))
    guard edge < 1 else { return 1 }
    let size = Float(Self.shadowSize)
    let middle = SIMD2((at.x + 1) / 2, (1 - at.y) / 2) * size - 0.5
    var open: Float = 0
    for x in -1...1 {
      for y in -1...1 {
        let point = middle + SIMD2(Float(x), Float(y)) * softness
        let corner = point.rounded(.down)
        let share = point - corner
        func isOpen(_ dx: Int, _ dy: Int) -> Float {
          let (column, row) = (Int(corner.x) + dx, Int(corner.y) + dy)
          guard column >= 0, row >= 0, column < Self.shadowSize, row < Self.shadowSize else { return 1 }
          return at.z - 0.0002 <= shadow[row * Self.shadowSize + column] ? 1 : 0
        }
        let high = isOpen(0, 0) * (1 - share.x) + isOpen(1, 0) * share.x
        let low = isOpen(0, 1) * (1 - share.x) + isOpen(1, 1) * share.x
        open += (high * (1 - share.y) + low * share.y) / 9
      }
    }
    return open + (1 - open) * smoothstep(0.8, 1, edge)
  }

  /// Three numbers from 0 to 1 that are always the same for the same square metre.
  private func scatter(_ at: SIMD2<Float>) -> SIMD3<Float> {
    let cell = SIMD2<Int32>(at, rounding: .down)
    var mixed = UInt32(bitPattern: cell.x) &* 374_761_393 &+ UInt32(bitPattern: cell.y) &* 668_265_263
    mixed = (mixed ^ (mixed >> 13)) &* 1_274_126_177
    mixed ^= mixed >> 16
    return SIMD3(Float(mixed & 1023), Float((mixed >> 10) & 1023), Float((mixed >> 20) & 1023)) / 1023
  }

  /// Few grains, each a mirror that catches the sun for a moment as the eye passes.
  private func glitter(_ on: SIMD2<Float>, _ ray: SIMD3<Float>, _ footprint: Float) -> Float {
    let grain = scatter(on)
    let turn = grain.z * 7 + ray.dot([23, 17, 19])
    let shine = smoothstep(0.8, 1, abs(turn - turn.rounded(.down) - 0.5) * 2)
    let away = on - on.rounded(.down) - 0.1 - 0.8 * SIMD2(grain.x, grain.y)
    let radius = max(0.02, footprint)
    let spot = smoothstep(radius, radius * 0.4, (away * away).sum().squareRoot())
    return 1.5 * shine * spot * saturate(1.5 - footprint * 18)
  }

  // MARK: Triangles

  private mutating func paintShadows(_ vertices: [Vertex], _ triangles: [Triangle]) {
    let size = Self.shadowSize
    let matrix = shadowView.matrix
    let points = vertices.map { vertex -> SIMD3<Float> in
      let at = matrix * SIMD4(vertex.position, 1)
      return [(at.x + 1) / 2 * Float(size), (1 - at.y) / 2 * Float(size), max(0, at.z)]
    }
    let casting = triangles.filter { $0.look.z > 0 }
    inBands(&shadow, width: size, height: size) { shadow, rows in
      for triangle in casting {
        let (a, b, c) = (
          points[Int(triangle.corners.x)], points[Int(triangle.corners.y)],
          points[Int(triangle.corners.z)]
        )
        Self.cover(a, b, c, size, rows) { x, y, one, two, three in
          let depth = a.z * one + b.z * two + c.z * three
          let at = y * size + x
          if depth < shadow[at] { shadow[at] = depth }
        }
      }
    }
  }

  private mutating func paint(_ vertices: [Vertex], _ triangles: [Triangle]) {
    let (eye, right, up, forward, half) = (eye, right, up, forward, half)
    let (width, height) = (width * fine, height * fine)
    /// Where it is in the picture, and one divided by its depth.
    func point(_ place: SIMD3<Float>, _ depth: Float) -> SIMD3<Float> {
      let from = place - eye
      return [
        (from.dot(right) / (depth * half.x) + 1) / 2 * Float(width),
        (1 - from.dot(up) / (depth * half.y)) / 2 * Float(height), 1 / depth,
      ]
    }
    let depths = vertices.map { ($0.position - eye).dot(forward) }
    let points = zip(vertices, depths).map { point($0.position, $1) }
    let near = Camera.near

    inBands(&seen, width: width, height: height) { seen, rows in
      for (number, triangle) in triangles.enumerated() {
        func paint(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>) {
          Self.cover(a, b, c, width, rows) { x, y, one, two, three in
            let depth = 1 / (a.z * one + b.z * two + c.z * three)
            let at = y * width + x
            if depth < seen[at].depth { seen[at] = Seen(depth: depth, triangle: number) }
          }
        }
        let corners = (0..<3).lazy.map { Int(triangle.corners[$0]) }
        let hidden = corners.count { depths[$0] < near }
        if hidden == 0 {
          paint(points[corners[0]], points[corners[1]], points[corners[2]])
        } else if hidden < 3 {
          // It goes past the camera, so what is behind is cut off.
          var cut: [SIMD3<Float>] = []
          for index in 0..<3 {
            let (one, two) = (corners[index], corners[(index + 1) % 3])
            if depths[one] >= near { cut.append(points[one]) }
            guard (depths[one] >= near) != (depths[two] >= near) else { continue }
            let share = (near - depths[one]) / (depths[two] - depths[one])
            let (from, to) = (vertices[one].position, vertices[two].position)
            cut.append(point(from + (to - from) * share, near))
          }
          for index in 1..<(cut.count - 1) { paint(cut[0], cut[index], cut[index + 1]) }
        }
      }
    }
  }

  /// Every pixel in a triangle, with how much of each corner it is.
  private static func cover(
    _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ width: Int, _ rows: Range<Int>,
    _ body: (Int, Int, Float, Float, Float) -> Void
  ) {
    let (top, bottom) = (min(a.y, min(b.y, c.y)), max(a.y, max(b.y, c.y)))
    guard bottom >= Float(rows.lowerBound), top < Float(rows.upperBound) else { return }
    let (first, last) = (min(a.x, min(b.x, c.x)), max(a.x, max(b.x, c.x)))
    let area = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
    guard last >= 0, first < Float(width), abs(area) > 1e-9 else { return }
    let xs = Int(max(0, first))...Int(min(Float(width - 1), last))
    for y in Int(max(Float(rows.lowerBound), top))...Int(min(Float(rows.upperBound - 1), bottom)) {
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
          raw.append(UInt8(shown(colour[channel]) * 255 + 0.5))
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

/// The sRGB bytes of a paint as light.
private let table = (0..<256).map { linear(UInt32($0)).z }
private func linearBytes(_ colour: SIMD4<UInt8>) -> SIMD3<Float> {
  [table[Int(colour.x)], table[Int(colour.y)], table[Int(colour.z)]]
}

private func mix(_ a: Float, _ b: Float, _ share: Float) -> Float { a + (b - a) * share }
private func saturate(_ value: Float) -> Float { max(0, min(1, value)) }

private func smoothstep(_ from: Float, _ to: Float, _ value: Float) -> Float {
  let share = saturate((value - from) / (to - from))
  return share * share * (3 - 2 * share)
}

private func mix(_ from: SIMD3<Float>, _ to: SIMD3<Float>, _ share: Float) -> SIMD3<Float> {
  from + (to - from) * share
}
