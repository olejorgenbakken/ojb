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
  private var eye: SIMD3<Float>
  private var right: SIMD3<Float>
  private var up: SIMD3<Float>
  private var forward: SIMD3<Float>

  /// What is seen in each fine pixel. It gets its colour last, so that nothing hidden costs time.
  private struct Seen {
    var depth = Float.infinity
    var normal = SIMD3<Float>.zero
    var look = SIMD4<Float>.zero
    var colour = SIMD4<Float>.one
  }
  private var seen: [Seen]
  private(set) var pixels: [SIMD3<Float>]
  var boards: [Board] = []
  var isClear = false
  var picture: Page?
  private(set) var covers: [Float] = []

  private static let shadowSize = ShadowView.size
  private var shadow: [Float]
  private let shadowView: ShadowView

  init(width: Int, height: Int, fine: Int, frame: Frame, meshes: [Mesh]) {
    (self.width, self.height, self.fine) = (width, height, fine)
    (self.frame, self.meshes) = (frame, meshes)
    (eye, right, up, forward) = (frame.camera.eye, frame.camera.right, frame.camera.up, frame.camera.forward)
    seen = Array(repeating: Seen(), count: width * height * fine * fine)
    pixels = Array(repeating: .zero, count: width * height)
    shadow = Array(repeating: .infinity, count: Self.shadowSize * Self.shadowSize)
    shadowView = ShadowView(frame)
  }

  mutating func look(from eye: SIMD3<Float>, at target: SIMD3<Float>) {
    self.eye = eye
    forward = (target - eye).normalized
    right = SIMD3(0, 1, 0).cross(forward).normalized
    up = forward.cross(right)
  }

  mutating func paint() {
    let (vertices, triangles) = placed()
    if frame.hasSun { paintShadows(vertices, triangles) }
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
    var colour: SIMD4<Float>
  }

  /// Every triangle of every instance, in its place in the world.
  private func placed() -> ([Vertex], [Triangle]) {
    var all = Mesh()
    var triangles: [Triangle] = []
    for batch in frame.batches {
      let bounds = meshes[batch.mesh].bounds
      for var instance in batch.instances {
        if !shadowView.reaches(bounds, at: instance.transform) { instance.look.w = 0 }
        let first = all.indices.count
        all.add(meshes[batch.mesh], at: instance.transform)
        for index in stride(from: first, to: all.indices.count, by: 3) {
          triangles.append(
            Triangle(
              corners: [all.indices[index], all.indices[index + 1], all.indices[index + 2]],
              look: instance.look, colour: instance.colour))
        }
      }
    }
    return (all.vertices, triangles)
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
    let (half, shift) = (frame.camera.half, frame.camera.shift)
    var sum = SIMD3<Float>.zero
    for part in 0..<(fine * fine) {
      let (column, row) = (x * fine + part % fine, y * fine + part / fine)
      let u = (Float(column) + 0.5) / Float(width * fine) * 2 - 1
      let v = 1 - (Float(row) + 0.5) / Float(height * fine) * 2
      let ray = forward + right * (u - shift.x) * half.x + up * (v - shift.y) * half.y
      let here = seen[row * width * fine + column]
      var close: (depth: Float, colour: SIMD3<Float>)?
      for board in boards { if let hit = hit(board, ray), hit.depth < close?.depth ?? .infinity { close = hit } }
      if let close, close.depth < here.depth { sum += close.colour; continue }
      let colour =
        here.depth < .infinity
        ? colour(eye + ray * here.depth, here.normal, here.look, here.colour, here.depth)
        : isClear ? .zero : fogged(sky(ray.normalized), ray.normalized, 900)
      sum += toned(colour)
    }
    return sum / Float(fine * fine)
  }

  /// Bright light is pressed together, so that lit snow is never quite white and keeps its shapes.
  private func toned(_ colour: SIMD3<Float>) -> SIMD3<Float> {
    let knee: Float = 0.5
    var shown = colour
    for channel in 0..<3 where colour[channel] > knee {
      shown[channel] = 1 - (1 - knee) * exp((knee - colour[channel]) / (1 - knee))
    }
    return shown
  }

  // MARK: Sky

  /// Soft lumps from 0 to 1, one for each square metre.
  private func lumps(_ at: SIMD2<Float>) -> Float {
    let share = at - at.rounded(.down)
    let soft = share * share * (3 - 2 * share)
    let near = scatter(at).x + (scatter(at + [1, 0]).x - scatter(at).x) * soft.x
    let far = scatter(at + [0, 1]).x + (scatter(at + [1, 1]).x - scatter(at + [0, 1]).x) * soft.x
    return near + (far - near) * soft.y
  }

  /// How much of a cloud is there: few and large, with clear edges.
  private func clouds(_ ray: SIMD3<Float>, _ height: Float) -> Float {
    guard frame.clouds.x > 0, height > 0 else { return 0 }
    let across = ray - frame.worldUp * height
    let at = SIMD2(across.x, across.z) / (height + 0.12) * 0.9 + [frame.clouds.y, 0]
    let thick = 0.7 * lumps(at) + 0.3 * lumps(at * 2.7 + 9)
    return smoothstep(0, 0.06, thick - 0.75 + 0.35 * frame.clouds.x) * smoothstep(0.02, 0.06, height)
  }

  private func air(_ ray: SIMD3<Float>) -> SIMD3<Float> {
    let height = ray.dot(frame.worldUp)
    let light = frame.light
    var colour = mix(light.horizon, light.zenith, max(0, height).squareRoot())
    // The water far away, from where the world that is drawn ends.
    colour = mix(colour, frame.water, smoothstep(0.02, 0.3, -ray.y))
    return colour + light.sun * pow(saturate(ray.dot(frame.sun)), 60) * 0.4
  }

  /// Two curtains of northern lights, low between the mountains and gone further up, where the numbers are. They
  /// move slowly and never blink.
  private func aurora(_ ray: SIMD3<Float>, _ height: Float) -> SIMD3<Float> {
    guard frame.aurora.x > 0 else { return .zero }
    let across = ray - frame.worldUp * height
    let turn = across.x / across.length
    var colour = SIMD3<Float>.zero
    for curtain in 0..<2 {
      let one = Float(curtain)
      let time = frame.clock * (0.05 + 0.02 * one) + one * 4
      let wide: Float = 0.02 * sin(turn * 4 + time)
      let low: Float = frame.aurora.y - 0.06 + 0.03 * one + wide + 0.008 * sin(turn * 11 - time * 1.6)
      let over = height - low
      let folds = 0.4 + 0.6 * lumps([turn * 26 + time, one * 7])
      let far = smoothstep(0.25, 0.75, lumps([turn * 2.5 - time * 0.5, one * 7 + 3]))
      let much = smoothstep(-0.005, 0.01, over) * exp(-max(0, over) * 38) * folds * far
      colour += mix([0.1, 0.62, 0.36], [0.36, 0.2, 0.6], saturate(over * 14)) * much * (1 - 0.4 * one)
    }
    return colour * frame.aurora.x * 0.45
  }

  private func sky(_ ray: SIMD3<Float>) -> SIMD3<Float> {
    let height = ray.dot(frame.worldUp)
    let cloud = clouds(ray, height)
    // Dark with rain in them, and otherwise a little lighter than the sky.
    var colour = air(ray) * (1 + cloud * (0.2 - 0.5 * frame.rain))
    // Neither the sun nor a star is seen through clouds or dust.
    let open = (1 - cloud) * (1 - frame.rain) * saturate(1.3 - 1.6 * frame.haze)
    colour +=
      frame.light.sun * smoothstep(0.9965, 0.9968, ray.dot(frame.sun)) * 1.5
      * smoothstep(-0.01, 0.01, height) * open
    let night = saturate(1 - frame.light.zenith.z / 0.12) * saturate(height * 4) * open
    if night > 0 {
      let across = ray - frame.worldUp * height
      let at = SIMD2(across.x, across.z) / (1 + height) * 60
      let star = scatter(at)
      if star.z > 0.88 {
        let away = (at - at.rounded(.down) - 0.3 - 0.4 * SIMD2(star.x, star.y))
        colour += night * smoothstep(0.1, 0.03, (away * away).sum().squareRoot()) * (star.z - 0.86) * 7
      }
    }
    return colour + aurora(ray, height) * open
  }

  // MARK: Surfaces

  private func colour(
    _ place: SIMD3<Float>, _ flat: SIMD3<Float>, _ look: SIMD4<Float>, _ tint: SIMD4<Float>, _ depth: Float
  ) -> SIMD3<Float> {
    let light = frame.light
    let away = place - eye
    let ray = away.normalized
    // Below -1 it is metal, and tells how rough.
    if look.z < -1 {
      let open = frame.hasSun ? openness(place, flat, max(0.05, flat.dot(frame.sun)), 1) : 0
      let seen = Alloy.reflected(flat, ray, rough: -look.z - 1, colour: tint.xyz, glow: look.y, open: open, in: frame.shine)
      return fogged(mix(seen, air(ray), haze(place, away.length, tint.w)), ray, away.length)
    }
    let snow = max(0, look.z)
    let wet = flat.y > 0.9 ? max(0, -look.z) : 0
    // Sides have neither waves nor glitter, since the light only brushes them.
    let ground = snow * max(0, flat.y)
    let on = SIMD2(place.x + place.y * 0.7, place.z + place.y * 0.4)
    // How much of the world a pixel covers. What is smaller than that would only flicker.
    let footprint = depth * frame.camera.half.y * 2 / 1800

    var normal = flat
    if ground > 0 {
      // The small waves lie across the large ones, so that no pattern is seen in them.
      let across = SIMD2(on.x * 0.8 - on.y * 0.6, on.x * 0.6 + on.y * 0.8)
      let small = waves(across * 1.3) * saturate(1.5 - footprint * 12)
      let slope = waves(on * 0.37) * 0.07 + SIMD2(
        small.x * 0.8 + small.y * 0.6, small.y * 0.8 - small.x * 0.6) * 0.04
      normal = (flat - SIMD3(slope.x, 0, slope.y) * ground).normalized
    }

    var lit = light.ambient * (0.7 + 0.3 * normal.y)
    let facing = normal.dot(frame.sun)
    if frame.hasSun, facing > 0 {
      let open = openness(place, flat, facing, 1 + snow)
      // A low sun still has to light the floor enough to see where it ends.
      lit += light.sun * facing.squareRoot() * open
      if ground > 0 { lit += light.sun * glitter(on, ray, footprint) * ground * open }
    }
    lit += SIMD3<Float>(1, 0.86, 0.62) * (headlight(place, normal) * 0.4)
    // The sky on what turns away from the eye, so that dark things look round.
    let rim = pow(1 - abs(normal.dot(ray)), 3) * (1 - max(0, normal.y)) * (1 - snow)
    // At night there is little colour in what has no light of its own. That is weaker below, or a thing that shines would be flat.
    let pale = mix(tint.xyz, SIMD3(repeating: tint.xyz.dot([0.2126, 0.7152, 0.0722])), look.y > 0 ? 0 : frame.dark)
    var own = pale * look.x * lit + tint.xyz * look.y * (0.65 + 0.35 * normal.y) + light.horizon * rim * 0.16
    if wet > 0 {
      // The sky in it, and most of it far ahead where the eye only brushes it. A dark one leaves the road as pale as it needs to be.
      let share = wet * (0.25 + 0.6 * pow(1 + min(0, ray.y), 4))
      let sky = air([ray.x, abs(ray.y), ray.z]) * 1.15
      own = mix(own, pointwiseMax(own * 0.85, sky), share) * (1 + 0.25 * ripples(on, footprint))
    }
    return fogged(mix(own, air(ray), haze(place, away.length, tint.w)), ray, away.length)
  }

  /// The light of the car, from 0 to 1. It is lit from low down, so a road gets as much as what stands across it, and it falls
  /// slower than a real one would.
  private func headlight(_ place: SIMD3<Float>, _ normal: SIMD3<Float>) -> Float {
    let (beam, way) = (frame.beam, frame.beamWay.xyz)
    guard beam.w > 0 else { return 0 }
    let to = place - beam.xyz
    let ahead = to.dot(way)
    let aside = (to - way * ahead).length
    let wide: Float = 2.7 + 0.13 * max(0, ahead)
    let reach: Float = 1 - smoothstep(0.55 * beam.w, beam.w, ahead)
    let across: Float = 1 - smoothstep(0.7 * wide, 1.25 * wide, aside)
    let facing: Float = max(normal.y, max(0, -normal.dot(to / max(to.length, 0.01))))
    return frame.beamWay.w * smoothstep(-1, 5, ahead) * reach * across * (0.3 + 0.7 * facing)
  }

  /// A layer of fog that ends at one height, with nothing in the air above it. `far` is where the ray ends.
  private func fogged(_ colour: SIMD3<Float>, _ ray: SIMD3<Float>, _ far: Float) -> SIMD3<Float> {
    guard frame.fog.y > 0, ray.y < 0 else { return colour }
    let first = max(0, (frame.fog.x - eye.y) / ray.y)
    let on = eye + ray * first
    let wide: Float = 1.4 * sin(on.x * 0.11 + on.z * 0.05) * sin(on.z * 0.07)
    let wave: Float = wide + 0.6 * sin(on.x * 0.31 - on.z * 0.19)
    let into = far - first - max(0, wave) * 1.5
    guard into > 0 else { return colour }
    let bright = frame.light.horizon * (0.8 + 0.03 * wave) + frame.light.sun * 0.1
    let seen = mix(bright, air(ray), saturate(first / 500) * 0.6)
    return mix(colour, seen, frame.fog.y * (1 - exp(-into * 0.16)))
  }

  private func haze(_ place: SIMD3<Float>, _ far: Float, _ there: Float) -> Float {
    let thick = max(there, frame.haze)
    let ahead = far / (420 - 300 * thick)
    let below = max(0, eye.y - 12 - place.y) / 30
    // The mountains far away are never quite gone in clear weather.
    return saturate(0.75 + 0.25 * thick) * (1 - exp(-ahead * ahead) * (0.5 + 0.5 * exp(-below)))
  }

  /// Rings that spread where drops fall, one at a time in each small square.
  private func ripples(_ on: SIMD2<Float>, _ footprint: Float) -> Float {
    let at = on * 1.4
    let cell = at.rounded(.down)
    let age = frame.clock * 1.5 + scatter(cell).z * 7
    let share = age - age.rounded(.down)
    let chance = scatter(cell + age.rounded(.down) * 13)
    let from = at - cell - 0.3 - 0.4 * SIMD2(chance.x, chance.y)
    let away = abs((from * from).sum().squareRoot() - 0.3 * share)
    return frame.rain * (1 - share) * (1 - smoothstep(0.02, 0.05 + footprint * 1.4, away)) * saturate(1.5 - footprint * 20)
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
        let point = middle + SIMD2(Float(x), Float(y)) * softness * 0.7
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

  /// How steep soft, random waves are, across and along.
  private func waves(_ at: SIMD2<Float>) -> SIMD2<Float> {
    let share = at - at.rounded(.down)
    let soft = share * share * (3 - 2 * share)
    let steep = 6 * share * (1 - share)
    let a = scatter(at).x
    let b = scatter(at + [1, 0]).x
    let c = scatter(at + [0, 1]).x
    let d = scatter(at + [1, 1]).x
    return [
      steep.x * ((b - a) * (1 - soft.y) + (d - c) * soft.y),
      steep.y * ((c - a) * (1 - soft.x) + (d - b) * soft.x),
    ]
  }

  /// Few grains, each a mirror that catches the sun for a moment as the eye passes.
  private func glitter(_ on: SIMD2<Float>, _ ray: SIMD3<Float>, _ footprint: Float) -> Float {
    let size: Float = 0.16
    let grain = scatter(on / size)
    let turn = grain.z * 7 + ray.dot([23, 17, 19])
    let shine = smoothstep(0.9, 1, abs(turn - turn.rounded(.down) - 0.5) * 2)
    let share = on / size - (on / size).rounded(.down)
    let away = share - 0.25 - 0.5 * SIMD2(grain.x, grain.y)
    let radius = max(0.1, footprint / size)
    let spot = smoothstep(radius, radius * 0.4, (away * away).sum().squareRoot())
    return 2.5 * shine * spot * saturate(1.5 - footprint / size * 3)
  }

  // MARK: Triangles

  private mutating func paintShadows(_ vertices: [Vertex], _ triangles: [Triangle]) {
    let size = Self.shadowSize
    let matrix = shadowView.matrix
    let points = vertices.map { vertex -> SIMD3<Float> in
      let at = matrix * SIMD4(vertex.position, 1)
      return [(at.x + 1) / 2 * Float(size), (1 - at.y) / 2 * Float(size), max(0, at.z)]
    }
    let casting = triangles.filter { $0.look.w > 0 }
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
    let (eye, right, up, forward) = (eye, right, up, forward)
    let (half, shift) = (frame.camera.half, frame.camera.shift)
    let (width, height) = (width * fine, height * fine)
    /// Where it is in the picture, and one divided by its depth.
    func point(_ place: SIMD3<Float>, _ depth: Float) -> SIMD3<Float> {
      let from = place - eye
      return [
        (from.dot(right) / (depth * half.x) + 1 + shift.x) / 2 * Float(width),
        (1 - from.dot(up) / (depth * half.y) - shift.y) / 2 * Float(height), 1 / depth,
      ]
    }
    let depths = vertices.map { ($0.position - eye).dot(forward) }
    let points = zip(vertices, depths).map { point($0.position, $1) }
    let near = Camera.near

    inBands(&seen, width: width, height: height) { seen, rows in
      func paint(
        _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ na: SIMD3<Float>,
        _ nb: SIMD3<Float>, _ nc: SIMD3<Float>, _ look: SIMD4<Float>, _ colour: SIMD4<Float>
      ) {
        Self.cover(a, b, c, width, rows) { x, y, one, two, three in
          let nearness: Float = a.z * one + b.z * two + c.z * three
          let depth = 1 / nearness
          let at = y * width + x
          guard depth < seen[at].depth else { return }
          var normal: SIMD3<Float> = na * (a.z * one)
          normal += nb * (b.z * two)
          normal += nc * (c.z * three)
          seen[at] = Seen(depth: depth, normal: normal.normalized, look: look, colour: colour)
        }
      }
      for triangle in triangles {
        let corners = (0..<3).lazy.map { Int(triangle.corners[$0]) }
        let hidden = corners.count { depths[$0] < near }
        if hidden == 0 {
          let (a, b, c) = (corners[0], corners[1], corners[2])
          paint(
            points[a], points[b], points[c], vertices[a].normal, vertices[b].normal,
            vertices[c].normal, triangle.look, triangle.colour)
        } else if hidden < 3 {
          // It goes past the camera, so what is behind is cut off.
          var cut: [(SIMD3<Float>, SIMD3<Float>)] = []
          for index in 0..<3 {
            let (one, two) = (corners[index], corners[(index + 1) % 3])
            if depths[one] >= near { cut.append((points[one], vertices[one].normal)) }
            guard (depths[one] >= near) != (depths[two] >= near) else { continue }
            let share = (near - depths[one]) / (depths[two] - depths[one])
            let (from, to) = (vertices[one], vertices[two])
            cut.append(
              (
                point(from.position + (to.position - from.position) * share, near),
                from.normal + (to.normal - from.normal) * share
              ))
          }
          for index in 1..<(cut.count - 1) {
            paint(
              cut[0].0, cut[index].0, cut[index + 1].0, cut[0].1, cut[index].1, cut[index + 1].1,
              triangle.look, triangle.colour)
          }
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

  func hit(_ board: Board, _ ray: SIMD3<Float>) -> (depth: Float, colour: SIMD3<Float>)? {
    let (r, u) = (board.transform.x.xyz, board.transform.y.xyz), out = r.cross(u).normalized, from = board.transform.w.xyz - eye
    let depth = from.dot(out) / ray.dot(out)
    guard depth > 0.1 else { return nil }
    let at = ray * depth - from
    let on = SIMD2(at.dot(r) / r.dot(r), at.dot(u) / u.dot(u))
    guard abs(on.x) <= 0.5, abs(on.y) <= 0.5, let picture else { return nil }
    let share = board.picture.low + board.picture.size * SIMD2(on.x + 0.5, 0.5 - on.y)
    let (x, y) = (min(picture.width - 1, Int(share.x * Float(picture.width))), min(picture.height - 1, Int(share.y * Float(picture.height))))
    return (depth, picture.pixels[max(0, y) * picture.width + max(0, x)] * board.shade)
  }
  /// How much of each pixel there is something in.
  func cover(_ x: Int, _ y: Int) -> Float {
    let half = frame.camera.half
    var count = 0
    for part in 0..<(fine * fine) {
      let (column, row) = (x * fine + part % fine, y * fine + part / fine)
      let u = (Float(column) + 0.5) / Float(width * fine) * 2 - 1, v = 1 - (Float(row) + 0.5) / Float(height * fine) * 2
      if seen[row * width * fine + column].depth < .infinity || boards.contains(where: { hit($0, forward + right * u * half.x + up * v * half.y) != nil }) { count += 1 }
    }
    return Float(count) / Float(fine * fine)
  }
  struct Page { let width: Int, height: Int; var pixels: [SIMD3<Float>] }
  static func draw(_ layers: [Layer], width: Int, height: Int, fine: Int, picture: Page?) -> Page {
    var page = Page(width: width, height: height, pixels: Array(repeating: .zero, count: width * height))
    for layer in layers {
      var painter = Painter(width: width, height: height, fine: fine, frame: layer.frame, meshes: World.meshes)
      (painter.boards, painter.isClear, painter.picture) = (layer.boards, layer.isClear, picture)
      painter.paint()
      let (low, high) = (layer.window.low * [Float(width), Float(height)], layer.window.high * [Float(width), Float(height)])
      for y in 0..<height where Float(y) + 0.5 > low.y && Float(y) + 0.5 < high.y {
        for x in 0..<width where Float(x) + 0.5 > low.x && Float(x) + 0.5 < high.x {
          let i = y * width + x, share = layer.isClear ? painter.cover(x, y) : 1
          page.pixels[i] = page.pixels[i] * (1 - share) + (layer.isClear ? painter.pixels[i] : painter.pixels[i] * share)
        }
      }
    }
    return page
  }
  mutating func take(_ page: Page) { pixels = page.pixels }

  /// A PNG without compression.
  func png() -> Data {
    var shown = [UInt8](repeating: 0, count: width * height * 3)
    for index in 0..<(width * height) {
      for channel in 0..<3 {
        let value = max(0, min(1, pixels[index][channel]))
        let one = value < 0.0031308 ? value * 12.92 : 1.055 * pow(value, 1 / 2.4) - 0.055
        shown[index * 3 + channel] = UInt8(one * 255 + 0.5)
      }
    }
    var raw: [UInt8] = []
    raw.reserveCapacity(height * (width * 3 + 1))
    for y in 0..<height {
      raw.append(0)
      raw += shown[(y * width * 3)..<((y + 1) * width * 3)]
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

private func saturate(_ value: Float) -> Float { max(0, min(1, value)) }

private func smoothstep(_ from: Float, _ to: Float, _ value: Float) -> Float {
  let share = saturate((value - from) / (to - from))
  return share * share * (3 - 2 * share)
}

private func mix(_ from: SIMD3<Float>, _ to: SIMD3<Float>, _ share: Float) -> SIMD3<Float> {
  from + (to - from) * share
}
