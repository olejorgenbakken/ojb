import Foundation

/// The strokes of one material, painted by code once and drawn by both renderers. It repeats at its sides.
/// Red says where the paint goes towards its light or its shade, and green where its spot is seen.
public struct Painting: Sendable {
  public static let size = 512
  /// The picture, and then each half as large as the last down to one point. A point is red and green.
  public private(set) var levels: [[SIMD2<UInt8>]]

  /// One for each `Material`, in the same order. It takes about a fifth of a second.
  public static let all = Material.allCases.map { Painting(Brush.paint($0)) }

  private init(_ brush: Brush) {
    var level = brush.points.map { point in
      SIMD2<Float>(max(-1, min(1, point.x)) / 2 + 0.5, max(0, min(1, point.y))) * 255
    }
    levels = []
    var size = Self.size
    while true {
      levels.append(level.map { SIMD2<UInt8>($0, rounding: .toNearestOrAwayFromZero) })
      guard size > 1 else { break }
      let (last, wide) = (level, size)
      size /= 2
      level = (0..<(size * size)).map { index in
        let at = index / size * 2 * wide + index % size * 2
        return (last[at] + last[at + 1] + last[at + wide] + last[at + wide + 1]) / 4
      }
    }
  }
}

/// A canvas and a brush. Places are from 0 to 1, across and up.
struct Brush {
  /// From -1 in full shade to 1 in full light, and how much of the spot, from 0 to 1.
  private(set) var points = [SIMD2<Float>](repeating: .zero, count: Painting.size * Painting.size)

  /// A stroke along a bend from one place to another by way of a third. It is blunt where it begins and
  /// thin where it ends, and the last of it is dry, so that the hairs are seen.
  mutating func stroke(
    _ from: SIMD2<Float>, _ by: SIMD2<Float>, _ to: SIMD2<Float>, width: Float, _ value: Float,
    isSpot: Bool = false, taper: Float = 0.85, dry: Float = 0.3
  ) {
    let steps = 14
    let line = (0...steps).map { step -> SIMD2<Float> in
      let t = Float(step) / Float(steps)
      let one = from * (1 - t) * (1 - t)
      return one + by * 2 * t * (1 - t) + to * t * t
    }
    let size = Float(Painting.size)
    let low = line.reduce(from) { pointwiseMin($0, $1) } - width / 2
    let high = line.reduce(from) { pointwiseMax($0, $1) } + width / 2
    let own = scatter(from.x * 97 + to.y * 31 + width * 7)
    for row in Int(low.y * size)...Int(high.y * size) {
      for column in Int(low.x * size)...Int(high.x * size) {
        let at = (SIMD2(Float(column), Float(row)) + 0.5) / size
        var (nearest, along, side) = (Float.infinity, Float.zero, Float.zero)
        for step in 0..<steps {
          let way = line[step + 1] - line[step]
          let away = at - line[step]
          let share = max(0, min(1, (away * way).sum() / max((way * way).sum(), 1e-9)))
          let off = away - way * share
          let distance = (off * off).sum()
          if distance < nearest {
            nearest = distance
            along = (Float(step) + share) / Float(steps)
            side = way.x * away.y - way.y * away.x
          }
        }
        // Fat a little after it begins, as when a brush is pressed down.
        let body = (1 - taper * along * along) * min(1, 0.75 + along * 2)
        let half = width / 2 * body
        let across = (side < 0 ? -1 : 1) * nearest.squareRoot() / max(half, 1e-6)
        var cover = min(1, max(0, (half - nearest.squareRoot()) * size / 1.5))
        let hair = scatter(own * 50 + (across * 5).rounded(.down))
        if along > 1 - dry * hair { cover *= max(0, 1 - (along - 1 + dry * hair) * 14) }
        guard cover > 0 else { continue }
        put(column, row, value * (0.88 + 0.12 * hair), cover, isSpot: isSpot)
      }
    }
  }

  /// A round or oval dab with a clear edge.
  mutating func dab(_ at: SIMD2<Float>, _ radius: SIMD2<Float>, _ value: Float, isSpot: Bool = false) {
    let size = Float(Painting.size)
    for row in Int((at.y - radius.y) * size)...Int((at.y + radius.y) * size) {
      for column in Int((at.x - radius.x) * size)...Int((at.x + radius.x) * size) {
        let away = ((SIMD2(Float(column), Float(row)) + 0.5) / size - at) / radius
        let out = (away * away).sum().squareRoot()
        put(column, row, value, min(1, max(0, (1 - out) * radius.min() * size / 1.5)), isSpot: isSpot)
      }
    }
  }

  /// Adds something soft to all of it.
  mutating func wash(_ value: (SIMD2<Float>) -> Float) {
    let size = Painting.size
    for index in points.indices {
      points[index].x += value((SIMD2(Float(index % size), Float(index / size)) + 0.5) / Float(size))
    }
  }

  private mutating func put(_ column: Int, _ row: Int, _ value: Float, _ cover: Float, isSpot: Bool) {
    let size = Painting.size
    let index = (row % size + size) % size * size + (column % size + size) % size
    let channel = isSpot ? 1 : 0
    points[index][channel] += (value - points[index][channel]) * cover
  }
}

/// A number from 0 to 1 that is always the same for the same one.
private func scatter(_ value: Float) -> Float {
  let mixed = sin(value * 12.9898) * 43758.547
  return mixed - mixed.rounded(.down)
}

extension Brush {
  /// Three values, few and wide strokes, and most of it calm: see the table of materials in `STYLE.md`.
  static func paint(_ material: Material) -> Brush {
    var brush = Brush()
    switch material {
    case .plain:
      break
    case .snow:
      // Plump between the seams: lightest right before the next one.
      brush.wash { 0.16 * sin(($0.y - 0.3) * 2 * .pi) - 0.05 }
      brush.stroke([0.05, 0.6], [0.3, 0.72], [0.62, 0.66], width: 0.05, 0.5)
      brush.stroke([0.95, 0.2], [0.75, 0.27], [0.56, 0.24], width: 0.07, -0.16)
      brush.stroke([0.12, 0.3], [0.24, 0.35], [0.4, 0.34], width: 0.06, -0.13)
      for (from, to, high) in [(-0.01, 0.33, 0.485), (0.31, 0.71, 0.505), (0.69, 1.01, 0.48)]
        as [(Float, Float, Float)]
      {
        let middle = (from + to) / 2
        brush.stroke([middle, high + 0.018], [(middle + to) / 2, high + 0.018], [to, high], width: 0.045, -0.5)
        brush.stroke([middle, high + 0.018], [(from + middle) / 2, high + 0.018], [from, high], width: 0.045, -0.5)
      }
    case .blanket:
      // Up in the picture is up on the fold.
      brush.wash { $0.y < 0.3 ? -0.55 * (1 - $0.y / 0.3) : $0.y > 0.9 ? -0.3 * ($0.y - 0.9) * 10 : 0 }
      brush.stroke([0.04, 0.72], [0.28, 0.8], [0.62, 0.72], width: 0.11, 0.62)
      brush.stroke([0.7, 0.78], [0.82, 0.8], [0.95, 0.74], width: 0.07, 0.5)
      brush.stroke([0.3, 0.12], [0.34, 0.34], [0.27, 0.56], width: 0.07, -0.5)
      brush.stroke([0.78, 0.1], [0.75, 0.26], [0.82, 0.42], width: 0.09, -0.45)
      brush.stroke([0.55, 0.3], [0.62, 0.36], [0.72, 0.33], width: 0.045, 0.28)
    case .ice:
      brush.wash { 0.35 * (0.5 - $0.y) }
      brush.stroke([0.12, 0.12], [0.3, 0.42], [0.42, 0.88], width: 0.1, 0.95, taper: 0.5, dry: 0)
      brush.stroke([0.3, 0.14], [0.44, 0.38], [0.52, 0.66], width: 0.04, 0.8, taper: 0.5, dry: 0)
      brush.stroke([0.94, 0.9], [0.8, 0.6], [0.78, 0.3], width: 0.12, -0.5)
      brush.stroke([0.66, 0.12], [0.8, 0.08], [0.95, 0.14], width: 0.06, -0.35)
    case .wood:
      // Along the picture, from below and up.
      brush.stroke([0.14, 0.02], [0.18, 0.5], [0.12, 0.92], width: 0.08, -0.6)
      brush.stroke([0.38, 0.95], [0.32, 0.6], [0.4, 0.2], width: 0.07, -0.5)
      brush.stroke([0.86, 0.08], [0.92, 0.4], [0.85, 0.7], width: 0.09, -0.55)
      brush.stroke([0.62, 0.62], [0.55, 0.8], [0.63, 1.04], width: 0.06, -0.45)
      brush.stroke([0.52, 0.04], [0.47, 0.35], [0.54, 0.78], width: 0.07, 0.6)
      brush.dab([0.7, 0.42], [0.06, 0.085], -0.75)
      brush.dab([0.7, 0.42], [0.025, 0.04], 0.1)
    case .iron:
      brush.stroke([0.1, 0.8], [0.4, 0.88], [0.75, 0.8], width: 0.1, 0.45)
      brush.stroke([0.9, 0.2], [0.6, 0.12], [0.3, 0.2], width: 0.14, -0.5)
      brush.stroke([0.62, 0.55], [0.66, 0.45], [0.64, 0.3], width: 0.08, 0.85, isSpot: true)
      brush.dab([0.61, 0.57], [0.05, 0.04], 0.9, isSpot: true)
    case .enamel:
      brush.wash { $0.y < 0.35 ? -0.7 * (1 - $0.y / 0.35) : 0 }
      brush.stroke([0.58, 0.8], [0.72, 0.83], [0.9, 0.79], width: 0.075, 1, taper: 0.4, dry: 0)
      brush.dab([0.61, 0.66], [0.022, 0.034], 1)
      brush.stroke([0.12, 0.72], [0.25, 0.76], [0.4, 0.72], width: 0.06, 0.8, taper: 0.5, dry: 0)
      for at in [SIMD2<Float>(0.49, 0.34), [0.93, 0.52]] {
        brush.dab(at, [0.026, 0.04], 1)
        brush.dab(at + [0.003, -0.003], [0.018, 0.029], 1, isSpot: true)
      }
    case .metal:
      brush.stroke([0.1, 0.62], [0.35, 0.66], [0.7, 0.6], width: 0.1, 0.55, dry: 0.1)
      brush.stroke([0.9, 0.34], [0.55, 0.28], [0.2, 0.36], width: 0.13, -0.5, dry: 0.1)
      brush.stroke([0.05, 0.03], [0.16, 0.05], [0.3, 0.03], width: 0.05, 0.8, isSpot: true)
    case .cloth:
      // Folds that hang from the top and open downwards.
      for (from, by, to, wide, value) in [
        (0.1, 0.15, 0.06, 0.09, -0.6), (0.34, 0.31, 0.38, 0.11, -0.55), (0.62, 0.66, 0.6, 0.08, -0.5),
        (0.85, 0.82, 0.88, 0.1, -0.6), (0.22, 0.24, 0.2, 0.06, 0.6), (0.74, 0.72, 0.77, 0.07, 0.55),
      ] as [(Float, Float, Float, Float, Float)] {
        brush.stroke([to, 0.03], [by, 0.4], [from, 0.96], width: wide, value)
      }
    case .leaves:
      // Tufts that hang, in two rows. Each has a light side and lies on the shade of the one behind it.
      brush.wash { 0.25 * sin($0.y * 4 * .pi - 0.6) - 0.05 }
      for row in 0..<2 {
        for tuft in 0..<4 {
          let x = (Float(tuft) + Float(row) * 0.5 + 0.18 * scatter(Float(row * 7 + tuft))) / 4
          let y = Float(row) * 0.5 + 0.45
          let long = 0.24 + 0.14 * scatter(Float(row * 5 + tuft) + 0.5)
          brush.stroke([x + 0.04, y], [x + 0.08, y - long * 0.5], [x + 0.03, y - long], width: 0.09, -0.55)
          if (row + tuft) % 2 == 0 {
            brush.stroke([x, y], [x + 0.02, y - long * 0.4], [x - 0.02, y - long * 0.8], width: 0.055, 0.6)
          }
        }
      }
    case .hem:
      // A stitch is half a metre of the 0.88 that one picture is wide.
      brush.stroke([0.24, 0.5], [0.5, 0.52], [0.76, 0.5], width: 0.17, 1, isSpot: true, taper: 0.05, dry: 0)
      brush.stroke([0.24, 0.39], [0.5, 0.41], [0.76, 0.39], width: 0.05, -0.7, taper: 0.2, dry: 0)
      brush.wash { 0.5 * max(0, $0.y - 0.86) * 7 - 0.5 * max(0, 0.14 - $0.y) * 7 }
    case .lamp:
      brush.dab([0.36, 0.68], [0.07, 0.09], 1)
      brush.wash { -0.45 * max(0, 0.35 - $0.y) * 2.8 }
    case .air:
      for (x, y, long, wide, value) in [
        (0.05, 0.2, 0.5, 0.07, 0.6), (0.95, 0.42, -0.42, 0.06, -0.5), (0.3, 0.63, 0.46, 0.08, 0.45),
        (0.75, 0.84, -0.5, 0.07, -0.45), (0.62, 0.12, 0.3, 0.05, -0.4), (0.12, 0.93, 0.34, 0.05, 0.5),
      ] as [(Float, Float, Float, Float, Float)] {
        brush.stroke([x, y], [x + long / 2, y + 0.04], [x + long, y], width: wide, value, dry: 0.6)
      }
    }
    return brush
  }
}
