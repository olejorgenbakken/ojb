import Shapes

/// Capital letters and digits, made like those on road signs: narrow, open and far apart, with one width of
/// line and ends that are cut flat.
enum Letters {
  private static let width: Float = 0.155
  /// From the middle of a line at the bottom to the middle of one at the top.
  private static let high = 1 - width

  /// Centred, facing up, one metre high.
  static func mesh(_ text: String) -> Mesh {
    var pen = Pen(width: width)
    let letters = text.map { drawn[$0] ?? [] }
    let widths = letters.map { $0.joined().map(\.x).max() ?? 0.1 }
    let gap: Float = 0.33
    var left = -(widths.reduce(0, +) + gap * Float(text.count - 1)) / 2
    for (letter, width) in zip(letters, widths) {
      for line in letter { add(line.map { [$0.x + left, ($0.y - 0.5) * high] }, to: &pen) }
      left += width + gap
    }
    return pen.mesh
  }

  private static func add(_ line: [SIMD2<Float>], to pen: inout Pen) {
    let half = width / 2
    for index in line.indices.dropFirst() {
      var (from, to) = (line[index - 1], line[index])
      let along = to - from
      let way = along / (along * along).sum().squareRoot()
      // A line that ends at the top or the bottom goes past it, and is cut there.
      if index == 1, abs(from.y) > high / 2 - 0.001 { from -= way * abs(way.y) * width }
      if index == line.count - 1, abs(to.y) > high / 2 - 0.001 { to += way * abs(way.y) * width }
      let side = SIMD2(-way.y, way.x) * half
      pen.fill(cut([from + side, to + side, to - side, from - side]))
      guard index < line.count - 1 else { continue }
      let next = line[index + 1] - line[index]
      if way.x * way.y == 0, (way * next).sum() == 0 {
        let corners: [SIMD2<Float>] = [[-half, -half], [half, -half], [half, half], [-half, half]]
        pen.fill(corners.map { $0 + line[index] })
      } else {
        pen.disc(line[index], half)
      }
    }
  }

  /// What is within the height of the letters.
  private static func cut(_ shape: [SIMD2<Float>]) -> [SIMD2<Float>] {
    [Float(1), -1].reduce(shape) { shape, way in
      zip(shape, shape.dropFirst() + shape.prefix(1)).flatMap { from, to -> [SIMD2<Float>] in
        let (over, next) = (from.y * way - 0.5, to.y * way - 0.5)
        let kept = over <= 0 ? [from] : []
        return over * next < 0 ? kept + [from + (to - from) * over / (over - next)] : kept
      }
    }
  }

  private static func arc(
    _ x: Float, _ y: Float, _ across: Float, _ high: Float, _ from: Float, _ to: Float
  ) -> [SIMD2<Float>] {
    Pen.arc([x, y], [across, high], from, to)
  }

  /// The lines of each letter. The left side is at 0, and it goes from 0 to 1 upwards.
  static let drawn: [Character: [[SIMD2<Float>]]] = [
    "A": [[[0, 0], [0.33, 1], [0.66, 0]], [[0.11, 0.32], [0.55, 0.32]]],
    "B": [
      [[0, 0.52], [0.28, 0.52]] + arc(0.28, 0.76, 0.22, 0.24, -90, 90) + [[0, 1], [0, 0]]
        + arc(0.28, 0.26, 0.26, 0.26, -90, 90)
    ],
    "C": [arc(0.3, 0.68, 0.3, 0.32, 25, 180) + arc(0.3, 0.32, 0.3, 0.32, 180, 335)],
    "D": [[[0, 0], [0, 1]] + arc(0.24, 0.64, 0.34, 0.36, 90, 0) + arc(0.24, 0.36, 0.34, 0.36, 0, -90) + [[0, 0]]],
    "E": [[[0.5, 1], [0, 1], [0, 0], [0.5, 0]], [[0, 0.52], [0.42, 0.52]]],
    "F": [[[0.5, 1], [0, 1], [0, 0]], [[0, 0.52], [0.42, 0.52]]],
    "G": [
      arc(0.3, 0.68, 0.3, 0.32, 30, 180) + arc(0.3, 0.32, 0.3, 0.32, 180, 360) + [[0.6, 0.46], [0.36, 0.46]]
    ],
    "H": [[[0, 0], [0, 1]], [[0.56, 0], [0.56, 1]], [[0, 0.52], [0.56, 0.52]]],
    "I": [[[0, 0], [0, 1]]],
    "J": [[[0.42, 1]] + arc(0.21, 0.24, 0.21, 0.24, 0, -160)],
    "K": [[[0, 0], [0, 1]], [[0.55, 1], [0, 0.42]], [[0.2, 0.62], [0.58, 0]]],
    "L": [[[0, 1], [0, 0], [0.46, 0]]],
    "M": [[[0, 0], [0, 1], [0.37, 0.36], [0.74, 1], [0.74, 0]]],
    "N": [[[0, 0], [0, 1], [0.58, 0], [0.58, 1]]],
    "O": [arc(0.31, 0.68, 0.31, 0.32, 0, 180) + arc(0.31, 0.32, 0.31, 0.32, 180, 360) + [[0.62, 0.68]]],
    "P": [[[0, 0], [0, 1]] + arc(0.28, 0.72, 0.25, 0.28, 90, -90) + [[0, 0.44]]],
    "Q": [
      arc(0.31, 0.68, 0.31, 0.32, 0, 180) + arc(0.31, 0.32, 0.31, 0.32, 180, 360) + [[0.62, 0.68]], [[0.36, 0.28], [0.64, 0]],
    ],
    "R": [[[0, 0], [0, 1]] + arc(0.28, 0.72, 0.25, 0.28, 90, -90) + [[0, 0.44]], [[0.27, 0.44], [0.55, 0]]],
    "S": [arc(0.27, 0.75, 0.25, 0.25, 30, 270) + arc(0.27, 0.25, 0.27, 0.25, 90, -150)],
    "T": [[[0, 1], [0.56, 1]], [[0.28, 1], [0.28, 0]]],
    "U": [[[0, 1]] + arc(0.29, 0.3, 0.29, 0.3, 180, 360) + [[0.58, 1]]],
    "V": [[[0, 1], [0.31, 0], [0.62, 1]]],
    "W": [[[0, 1], [0.22, 0], [0.45, 0.8], [0.68, 0], [0.9, 1]]],
    "Y": [[[0, 1], [0.3, 0.46], [0.6, 1]], [[0.3, 0.46], [0.3, 0]]],
    "Z": [[[0, 1], [0.52, 1], [0, 0], [0.52, 0]]],
    "1": [[[0, 0.8], [0.2, 1], [0.2, 0]]],
    "2": [arc(0.26, 0.73, 0.25, 0.27, 160, -35) + [[0, 0], [0.53, 0]]],
    "3": [arc(0.25, 0.76, 0.24, 0.24, 150, -90) + arc(0.25, 0.26, 0.27, 0.26, 90, -150)],
  ]
}
