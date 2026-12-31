import Foundation
import Shapes

/// The shapes the car and what is on it are made of. Each is flat on every side and fills a box of one metre around 0, so that
/// its place is also the box it is in.
enum Form: Int, CaseIterable, Sendable {
  case box, cut, drum, hex, cone, gable, ramp, ring, arc, arch, tyre, slick, hub, nut, blade, feather, drop, flame, sack, pillow, bell
  // Those of one car only. They have a size of their own.
  case rallyTub, rallySkirt, rallyCab, rallyGlass
  case monsterTub, monsterSkirt, monsterCab, monsterGlass
  case soapboxTub, soapboxSkirt
  case trikeTub, trikeSkirt, trikeCab, trikeGlass
  case buggyTub, buggySkirt
  case busTub, busSkirt, busCab, busGlass
  case paperTub, paperSkirt, paperCab, paperGlass
  case commuterTub, commuterSkirt, commuterCab, commuterGlass
  case cartTub, cartSkirt
  case flash

  static let meshes: [Mesh] = allCases.map { built[$0]!.mesh }
  /// The box it is in on its own car.
  var own: (at: SIMD3<Float>, size: SIMD3<Float>) { (Self.built[self]!.at, Self.built[self]!.size) }

  private struct Built { var mesh: Mesh, at: SIMD3<Float>, size: SIMD3<Float> }

  private static let built: [Form: Built] = {
    var all: [Form: Built] = [:]
    for form in allCases {
      let mesh = form.shape
      var low = mesh.vertices[0].position, high = low
      for vertex in mesh.vertices { (low, high) = (pointwiseMin(low, vertex.position), pointwiseMax(high, vertex.position)) }
      let (at, size) = ((low + high) / 2, high - low)
      var unit = Mesh()
      unit.add(mesh, at: Transform(at: -at / size, scale: .one / size))
      all[form] = Built(mesh: unit, at: at, size: size)
    }
    return all
  }()

  private var shape: Mesh {
    switch self {
    case .box: .roundedBox(radius: 0, steps: 1)
    case .cut: .cut()
    case .drum: .spun([[0.5, -0.5], [0.5, 0.5]], sides: 10)
    case .hex: .spun([[0.5, -0.5], [0.5, 0.5]], sides: 6)
    case .cone: .spun([[0.5, -0.5], [0, 0.5]], sides: 8)
    case .gable: .prism([[-0.5, -0.5], [0.5, -0.5], [0, 0.5]])
    // Its long side goes down to the right.
    case .ramp: .prism([[-0.5, -0.5], [0.5, -0.5], [-0.5, 0.5]])
    case .ring: .bow(from: 0, to: 360, steps: 12, inner: 0.8, isWhole: true)
    case .arc: .bow(from: -50, to: 50, steps: 5, inner: 0.8)
    case .arch: .bow(from: 0, to: 180, steps: 6, inner: 0.84)
    case .tyre: .spun([[0.28, -0.5], [0.44, -0.5], [0.5, -0.36], [0.5, 0.36], [0.44, 0.5], [0.28, 0.5]], sides: 14, isOpen: true)
    case .slick: .spun([[0.43, -0.5], [0.5, 0], [0.43, 0.5]], sides: 12)
    case .hub: .spun([[0.5, -0.5], [0.42, 0.5]], sides: 10)
    case .nut: .smallNut
    case .blade: .prism([[-0.5, -0.12], [0.3, -0.5], [0.5, -0.2], [0.5, 0.2], [0.3, 0.5], [-0.5, 0.12]])
    case .feather: .prism([[-0.5, -0.5], [0.34, -0.5], [0.5, 0.1], [0.42, 0.5], [-0.5, 0.36]])
    case .drop: .spun([[0, -0.5], [0.4, -0.34], [0.5, -0.12], [0, 0.5]], sides: 6)
    case .flame: .spun([[0.2, -0.5], [0.5, -0.2], [0, 0.5]], sides: 6)
    case .sack: .spun([[0.3, -0.5], [0.5, -0.28], [0.46, 0.02], [0.13, 0.28], [0.27, 0.5]], sides: 8)
    // Two sheets that are sewn together at the edge, and drawn in between the corners.
    case .pillow: .pillow
    // The mouth is down.
    case .bell: .spun([[0.5, -0.5], [0.36, -0.12], [0.27, 0.5]], sides: 4, isOpen: true)

    case .rallyTub:
      .loft([
        Section(-1.5, 0.74, 0.96, 0.68), Section(-1.42, 0.7, 1, 0.72), Section(0.5, 0.7, 1, 0.72), Section(1.3, 0.7, 1.02, 0.72),
        Section(1.5, 0.74, 0.96, 0.62),
      ])
    case .rallySkirt: .loft([Section(-1.46, 0.5, 0.72, 0.6), Section(1.42, 0.5, 0.72, 0.6)], cut: 0.03)
    case .rallyCab: .roof(Self.rally)
    case .rallyGlass: .glass(Self.rally, sides: 1)

    case .monsterTub:
      .loft([
        Section(-1.45, 1.12, 1.4, 0.66), Section(-1.36, 1.08, 1.46, 0.7), Section(0.8, 1.08, 1.46, 0.7), Section(1.36, 1.1, 1.44, 0.68),
        Section(1.5, 1.14, 1.36, 0.6),
      ])
    case .monsterSkirt: .loft([Section(-1.3, 0.92, 1.1, 0.55), Section(1.32, 0.92, 1.1, 0.55)], cut: 0.03)
    case .monsterCab: .roof(Self.monster)
    case .monsterGlass: .glass(Self.monster, sides: 1)

    case .soapboxTub:
      .loft([Section(-1.5, 0.5, 0.94, 0.5), Section(0.1, 0.46, 0.98, 0.54), Section(0.62, 0.46, 0.98, 0.5), Section(1.62, 0.48, 0.64, 0.3)], cut: 0.05)
    case .soapboxSkirt: .loft([Section(-1.44, 0.38, 0.5, 0.42), Section(1.4, 0.38, 0.5, 0.26)], cut: 0.02)

    case .trikeTub:
      .loft([
        Section(-1.5, 0.74, 0.96, 0.68), Section(-1.42, 0.7, 1, 0.72), Section(0.35, 0.7, 1, 0.7), Section(0.9, 0.72, 1, 0.42),
        Section(1.44, 0.78, 0.96, 0.22),
      ])
    case .trikeSkirt: .loft([Section(-1.46, 0.5, 0.72, 0.6), Section(0.35, 0.5, 0.72, 0.58), Section(0.74, 0.54, 0.74, 0.36)], cut: 0.03)
    case .trikeCab: .roof(Self.trike)
    case .trikeGlass: .glass(Self.trike, sides: 1)

    case .buggyTub:
      .loft([
        Section(-1.45, 0.66, 0.9, 0.46), Section(-1.36, 0.6, 0.96, 0.5), Section(0.3, 0.56, 0.92, 0.56), Section(0.9, 0.56, 0.84, 0.46),
        Section(1.5, 0.6, 0.7, 0.3),
      ])
    case .buggySkirt: .loft([Section(-1.3, 0.46, 0.62, 0.4), Section(1.2, 0.46, 0.6, 0.36)], cut: 0.03)

    case .busTub: .loft([Section(-1.72, 0.7, 1.06, 0.72), Section(-1.66, 0.66, 1.1, 0.76), Section(1.62, 0.66, 1.1, 0.76), Section(1.72, 0.7, 1.06, 0.7)])
    case .busSkirt: .loft([Section(-1.66, 0.46, 0.68, 0.62), Section(1.62, 0.46, 0.68, 0.62)], cut: 0.03)
    case .busCab: .roof(Self.bus)
    case .busGlass: .glass(Self.bus, sides: 4)

    // Folded from one sheet: a sharp nose, and a ridge along the middle.
    case .paperTub:
      .folded([
        ([-0.7, 0.98, -1.5], [-0.62, 0.52, -1.5]), ([-0.68, 0.96, 0.4], [-0.54, 0.52, 0.5]), ([0, 0.82, 1.72], [0, 0.6, 1.6]),
        ([0.68, 0.96, 0.4], [0.54, 0.52, 0.5]), ([0.7, 0.98, -1.5], [0.62, 0.52, -1.5]),
      ])
    case .paperSkirt: .loft([Section(-1.45, 0.42, 0.53, 0.5), Section(0.5, 0.42, 0.53, 0.42), Section(1.4, 0.5, 0.58, 0.08)], cut: 0.01)
    case .paperCab: .roof(Self.paper)
    case .paperGlass: .glass(Self.paper, sides: 1)

    case .commuterTub:
      .loft([
        Section(-1.5, 0.66, 0.9, 0.66), Section(-1.4, 0.6, 0.98, 0.72), Section(0.9, 0.6, 1, 0.72), Section(1.34, 0.62, 0.9, 0.7),
        Section(1.5, 0.66, 0.8, 0.62),
      ])
    case .commuterSkirt: .loft([Section(-1.42, 0.42, 0.62, 0.6), Section(1.42, 0.42, 0.62, 0.6)], cut: 0.03)
    case .commuterCab: .roof(Self.commuter)
    case .commuterGlass: .glass(Self.commuter, sides: 2)

    // Two pieces that meet in the middle.
    case .flash: .prism([[0.15, 0.5], [-0.5, -0.05], [0.15, -0.05]], [[-0.15, 0.05], [0.5, 0.05], [-0.15, -0.5]])

    // A tub that is wider above, with a rim.
    case .cartTub: .roof(Hood(low: 0.56, high: 1.18, below: [0.52, -1.0, 1.0], above: [0.72, -1.4, 1.4]))
    case .cartSkirt: .loft([Section(-1.36, 0.4, 0.56, 0.4), Section(1.36, 0.4, 0.56, 0.4)], cut: 0.03)
    }
  }

  // The cabs: how far out and from where to where they are, below and above.
  private static let rally = Hood(low: 0.98, high: 1.4, below: [0.66, 0.42, 1.44], above: [0.58, 0.62, 1.32])
  private static let monster = Hood(low: 1.44, high: 1.92, below: [0.64, -0.2, 0.92], above: [0.54, -0.1, 0.62])
  private static let trike = Hood(low: 0.98, high: 1.4, below: [0.64, -0.05, 0.86], above: [0.54, 0.08, 0.62])
  private static let bus = Hood(low: 1.08, high: 1.72, below: [0.74, -1.68, 1.66], above: [0.7, -1.62, 1.54])
  private static let commuter = Hood(low: 0.97, high: 1.42, below: [0.67, -0.86, 1.02], above: [0.56, -0.5, 0.34])
  private static let paper = Hood(low: 0.96, high: 1.42, below: [0.62, -0.2, 1.0], above: [0.36, 0.0, 0.5], cut: 0.01)
}

/// Across a car at one place along it: where it is, how low and how high, and how far out.
struct Section {
  var z: Float, low: Float, high: Float, out: Float
  init(_ z: Float, _ low: Float, _ high: Float, _ out: Float) { (self.z, self.low, self.high, self.out) = (z, low, high, out) }
}

struct Hood {
  var low: Float, high: Float
  /// Out, back and front.
  var below: SIMD3<Float>, above: SIMD3<Float>
  var cut: Float = 0.07

  /// At a height from 0 to 1, all the way around, from the back left corner.
  func corners(at share: Float, cut: Float) -> [SIMD3<Float>] {
    let (now, y) = (below + (above - below) * share, low + (high - low) * share)
    let (x, back, front) = (now.x, now.y, now.z)
    return [
      [-x + cut, y, back], [x - cut, y, back], [x, y, back + cut], [x, y, front - cut], [x - cut, y, front], [-x + cut, y, front],
      [-x, y, front - cut], [-x, y, back + cut],
    ]
  }
}

extension Mesh {
  /// Flat, whatever way around the corners are given. `from` is a place inside, which it turns away from.
  fileprivate mutating func add(flat corners: [SIMD3<Float>], from inside: SIMD3<Float>) {
    for index in corners.indices.dropFirst(2) {
      let (a, b, c) = (corners[0], corners[index - 1], corners[index])
      let normal = (b - a).cross(c - a)
      guard normal.length > 1e-7 else { continue }
      add(triangle: a, b, c, normal: (normal.dot((a + b + c) / 3 - inside) < 0 ? -normal : normal).normalized)
    }
  }

  /// An outline across and up, one metre deep.
  static func prism(_ outline: [SIMD2<Float>]) -> Mesh {
    var mesh = Mesh()
    let middle = outline.reduce(.zero, +) / Float(outline.count)
    let inside = SIMD3(middle.x, middle.y, 0)
    for z in [Float(-0.5), 0.5] { mesh.add(flat: outline.map { [$0.x, $0.y, z] }, from: inside) }
    for (one, two) in zip(outline, outline.dropFirst() + outline.prefix(1)) {
      mesh.add(flat: [[one.x, one.y, -0.5], [two.x, two.y, -0.5], [two.x, two.y, 0.5], [one.x, one.y, 0.5]], from: inside)
    }
    return mesh
  }

  static func prism(_ one: [SIMD2<Float>], _ other: [SIMD2<Float>]) -> Mesh {
    var mesh = prism(one)
    mesh.add(prism(other), at: Transform())
    return mesh
  }

  /// Turned around y, with flat sides. Each point is how far out and how high, from below.
  static func spun(_ outline: [SIMD2<Float>], sides: Int, isOpen: Bool = false) -> Mesh {
    var mesh = Mesh()
    func at(_ point: SIMD2<Float>, _ side: Int) -> SIMD3<Float> {
      let angle = (Float(side) + 0.5) / Float(sides) * 2 * .pi
      return [cos(angle) * point.x, point.y, sin(angle) * point.x]
    }
    for (one, two) in zip(outline, outline.dropFirst()) {
      for side in 0..<sides {
        let corners = [at(one, side), at(one, side + 1), at(two, side + 1), at(two, side)]
        // Going up along the outline, out is to the right of it.
        let angle = (Float(side) + 1) / Float(sides) * 2 * .pi
        let out = SIMD3(cos(angle) * (two.y - one.y), one.x - two.x, sin(angle) * (two.y - one.y))
        mesh.add(flat: corners, from: corners.reduce(.zero, +) / 4 - out)
      }
    }
    if !isOpen {
      for end in [outline.first!, outline.last!] where end.x > 0 { mesh.add(flat: (0..<sides).map { at(end, $0) }, from: .zero) }
    }
    return mesh
  }

  /// A bent bar with a radius of one half, seen along z, in degrees from the right and up.
  static func bow(from: Float, to: Float, steps: Int, inner: Float, isWhole: Bool = false) -> Mesh {
    var mesh = Mesh()
    func at(_ step: Int, _ out: Float, _ z: Float) -> SIMD3<Float> {
      let angle = (from + (to - from) * Float(step) / Float(steps)) * .pi / 180
      return [cos(angle) * out / 2, sin(angle) * out / 2, z]
    }
    for step in 0..<steps {
      let middle = (at(step, (1 + inner) / 2, 0) + at(step + 1, (1 + inner) / 2, 0)) / 2
      for z in [Float(-0.5), 0.5] { mesh.add(flat: [at(step, 1, z), at(step + 1, 1, z), at(step + 1, inner, z), at(step, inner, z)], from: middle) }
      for out in [1, inner] { mesh.add(flat: [at(step, out, -0.5), at(step + 1, out, -0.5), at(step + 1, out, 0.5), at(step, out, 0.5)], from: middle) }
    }
    if !isWhole {
      for (step, other) in [(0, 1), (steps, steps - 1)] {
        mesh.add(flat: [at(step, 1, -0.5), at(step, inner, -0.5), at(step, inner, 0.5), at(step, 1, 0.5)], from: at(other, 0.9, 0))
      }
    }
    return mesh
  }

  static let pillow: Mesh = {
    var mesh = Mesh()
    let edge: [SIMD2<Float>] = [[-0.5, -0.5], [0, -0.42], [0.5, -0.5], [0.42, 0], [0.5, 0.5], [0, 0.42], [-0.5, 0.5], [-0.42, 0]]
    for side in [Float(-1), 1] {
      for (index, one) in edge.enumerated() {
        let two = edge[(index + 1) % edge.count]
        func out(_ at: SIMD2<Float>, _ share: Float, _ z: Float) -> SIMD3<Float> { [at.x * share, at.y * share, side * z] }
        mesh.add(flat: [out(one, 1, 0), out(two, 1, 0), out(two, 0.62, 0.4), out(one, 0.62, 0.4)], from: .zero)
        mesh.add(flat: [out(one, 0.62, 0.4), out(two, 0.62, 0.4), [0, 0, side * 0.5]], from: .zero)
      }
    }
    return mesh
  }()

  /// Six sides and a round hole that can be looked through.
  static let smallNut: Mesh = {
    var mesh = Mesh()
    func point(_ step: Int, _ out: Float, _ z: Float, isRound: Bool) -> SIMD3<Float> {
      let angle = Float(step) / 12 * 2 * .pi
      let far = isRound || step.isMultiple(of: 2) ? out : out * cos(.pi / 6)
      return [cos(angle) * far, sin(angle) * far, z]
    }
    for step in 0..<12 {
      for z in [Float(-0.5), 0.5] {
        mesh.add(
          flat: [
            point(step, 0.5, z, isRound: false), point(step + 1, 0.5, z, isRound: false), point(step + 1, 0.27, z, isRound: true),
            point(step, 0.27, z, isRound: true),
          ], from: .zero)
      }
      let hole = [
        point(step, 0.27, -0.5, isRound: true), point(step + 1, 0.27, -0.5, isRound: true), point(step + 1, 0.27, 0.5, isRound: true),
        point(step, 0.27, 0.5, isRound: true),
      ]
      mesh.add(flat: hole, from: hole.reduce(.zero, +) / 2)
    }
    for side in 0..<6 {
      let (a, b) = (side * 2, side * 2 + 2)
      mesh.add(
        flat: [
          point(a, 0.5, -0.5, isRound: false), point(b, 0.5, -0.5, isRound: false), point(b, 0.5, 0.5, isRound: false), point(a, 0.5, 0.5, isRound: false),
        ], from: .zero)
    }
    return mesh
  }()

  /// From one section to the next, with the long edges cut.
  static func loft(_ sections: [Section], cut: Float = 0.06) -> Mesh {
    var mesh = Mesh()
    func around(_ one: Section) -> [SIMD3<Float>] {
      let (x, low, high, z) = (one.out, one.low, one.high, one.z)
      return [
        [-x + cut, low, z], [x - cut, low, z], [x, low + cut, z], [x, high - cut, z], [x - cut, high, z], [-x + cut, high, z],
        [-x, high - cut, z], [-x, low + cut, z],
      ]
    }
    let middle = sections.reduce(SIMD3<Float>.zero) { $0 + [0, ($1.low + $1.high) / 2, $1.z] } / Float(sections.count)
    for (one, two) in zip(sections, sections.dropFirst()) {
      let (a, b) = (around(one), around(two))
      let inside = SIMD3(0, middle.y, (one.z + two.z) / 2)
      for i in 0..<8 { mesh.add(flat: [a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]], from: inside) }
    }
    for end in [sections.first!, sections.last!] { mesh.add(flat: around(end), from: middle) }
    return mesh
  }

  /// A cab, with a roof a little wider than what holds it.
  static func roof(_ hood: Hood) -> Mesh {
    var mesh = Mesh()
    let middle = SIMD3<Float>(0, (hood.low + hood.high) / 2, (hood.below.y + hood.below.z) / 2)
    let (low, high) = (hood.corners(at: 0, cut: hood.cut), hood.corners(at: 1, cut: hood.cut))
    for i in 0..<8 { mesh.add(flat: [low[i], low[(i + 1) % 8], high[(i + 1) % 8], high[i]], from: middle) }
    let edge = hood.corners(at: 1, cut: hood.cut).map { corner -> SIMD3<Float> in
      let out = corner - SIMD3(0, corner.y, (hood.above.y + hood.above.z) / 2)
      return corner + SIMD3(out.x, 0, out.z).normalized * 0.05
    }
    let top = edge.map { SIMD3($0.x * 0.94, $0.y + 0.06, $0.z + ((hood.above.y + hood.above.z) / 2 - $0.z) * 0.06) }
    for i in 0..<8 { mesh.add(flat: [edge[i], edge[(i + 1) % 8], top[(i + 1) % 8], top[i]], from: middle) }
    mesh.add(flat: top, from: middle)
    mesh.add(flat: edge, from: middle + [0, 9, 0])
    return mesh
  }

  /// The windows of a cab, a little outside of it. `sides` is how many there are on each side.
  static func glass(_ hood: Hood, sides: Int) -> Mesh {
    var mesh = Mesh()
    let (low, high) = (hood.corners(at: 0.2, cut: hood.cut), hood.corners(at: 0.9, cut: hood.cut))
    let middle = SIMD3<Float>(0, (hood.low + hood.high) / 2, (hood.below.y + hood.below.z) / 2)
    for (one, two, count) in [(0, 1, 1), (2, 3, sides), (4, 5, 1), (6, 7, sides)] {
      let normal = (low[two] - low[one]).cross(high[one] - low[one]).normalized
      let out = (normal.dot(low[one] - middle) < 0 ? -normal : normal) * 0.012
      for index in 0..<count {
        let gap = 0.07 / Float(count)
        let (from, to) = (Float(index) / Float(count) + gap, Float(index + 1) / Float(count) - gap)
        func on(_ row: [SIMD3<Float>], _ share: Float) -> SIMD3<Float> { row[one] + (row[two] - row[one]) * share + out }
        mesh.add(flat: [on(low, from), on(low, to), on(high, to), on(high, from)], from: middle)
      }
    }
    return mesh
  }

  /// Sheets between lines from above to below, with a sheet over all of them.
  static func folded(_ lines: [(SIMD3<Float>, SIMD3<Float>)]) -> Mesh {
    var mesh = Mesh()
    let middle = lines.reduce(SIMD3<Float>.zero) { $0 + $1.0 + $1.1 } / Float(lines.count * 2)
    for (one, two) in zip(lines, lines.dropFirst() + lines.prefix(1)) { mesh.add(flat: [one.0, two.0, two.1, one.1], from: middle) }
    let ridge = SIMD3<Float>(0, lines[0].0.y + 0.06, lines[0].0.z)
    for (one, two) in zip(lines, lines.dropFirst()) { mesh.add(flat: [ridge, one.0, two.0], from: middle) }
    mesh.add(flat: lines.map(\.1), from: middle)
    return mesh
  }
}
