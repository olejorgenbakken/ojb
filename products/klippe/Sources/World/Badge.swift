import Driving
import Foundation
import Shapes

/// The sign of an upgrade, and the board of a car. One thing is told in one way: the kind by the shape and the colour, how rare by the
/// frame, which one by the picture, and the level by bolts in the frame. It is some flat layers from behind, so that a menu, a sign on
/// the road and a file all draw the same.
public struct Badge: Sendable {
  /// Shapes that are filled as one, up along y, on a board that is one metre high. Metal goes from one colour to another, from the
  /// upper left to the lower right.
  public struct Layer: Sendable {
    public var shapes: [[SIMD2<Float>]]
    public var colour: UInt32
    public var end: UInt32?
  }

  public let layers: [Layer]

  static let ink: UInt32 = 0xFBF8F0

  public init(_ upgrade: Upgrade, level: Int) {
    let (kind, picture) = (upgrade.kind, Self.picture(of: upgrade))
    let field = kind.colour
    // The middle of a shield is higher than that of the others.
    let up: Float = kind == .safety ? 0.03 : 0
    func placed(_ shapes: [[SIMD2<Float>]]) -> [[SIMD2<Float>]] { shapes.map { $0.map { $0 * 0.78 + [0, up] } } }
    layers =
      Self.frame(upgrade.rarity, painted: kind.paint, field: field) { share in kind.outline.map { $0 * share } }
      + [Layer(shapes: placed(picture.ink), colour: Self.ink), Layer(shapes: placed(picture.cut), colour: field), Layer(shapes: placed(Self.inside(of: upgrade)), colour: Self.ink)]
      + Self.bolts(level, along: kind.outline.map { $0 * 0.91 })
  }

  /// How large the board of a car is, on the same scale.
  public static let ofCar: SIMD2<Float> = [1.28, 0.92]

  /// The car from its right side, as it is built, so that the board follows the model.
  public init(_ shell: Shell) {
    let (body, dark, wheels) = Car(shell: shell).side()
    func board(_ share: Float) -> [SIMD2<Float>] {
      // As far in on all sides.
      let into = (1.07 - share) / 0.25 * 0.16
      return Pen.rounded(Self.ofCar - into, radius: 0.12 - into * 0.375)
    }
    let all = body.joined()
    let low = all.reduce([0, 0]) { pointwiseMin($0, $1) }, high = all.reduce([0, 0]) { pointwiseMax($0, $1) }
    let scale = min(1.0 / (high.x - low.x), 0.62 / (high.y - low.y))
    func placed(_ shapes: [[SIMD2<Float>]]) -> [[SIMD2<Float>]] { shapes.map { $0.map { ($0 - (low + high) / 2) * scale } } }
    func round(_ share: Float) -> [[SIMD2<Float>]] { placed(wheels.map { Pen.arc($0.middle, SIMD2(repeating: $0.radius * share), 0, 360) }) }
    layers =
      Self.frame(shell.rarity, painted: Brand.lichen, field: Brand.deepWater, board)
      + [
        Layer(shapes: placed(body), colour: Brand.lichen), Layer(shapes: placed(dark), colour: Brand.deepWater),
        Layer(shapes: round(1.18), colour: Brand.deepWater), Layer(shapes: round(1), colour: Brand.lichen),
        Layer(shapes: round(0.55), colour: Brand.deepWater), Layer(shapes: round(0.24), colour: Brand.lichen),
      ]
  }

  /// A dark edge, the frame, and what is inside it. A common one is painted. What is rarer has a line more in it, so that it is not
  /// told by the colour alone.
  private static func frame(_ rarity: Change.Rarity, painted: UInt32, field: UInt32, _ outline: (Float) -> [SIMD2<Float>]) -> [Layer] {
    let (colour, end, groove): (UInt32, UInt32?, UInt32) =
      switch rarity {
      case .common: (painted, nil, painted)
      case .uncommon: (0xE0935F, 0x8E4A24, 0x57270F)
      case .rare: (0xF4F7FB, 0x8C97A6, 0x4E5868)
      case .legendary: (0xFFD968, 0xA87708, 0x6B4700)
      }
    let lines = rarity.rawValue - 1
    var all = [Layer(shapes: [outline(1.07)], colour: Brand.night), Layer(shapes: [outline(1)], colour: colour, end: end)]
    for line in 0..<lines {
      let at = 0.91 + (Float(line) - Float(lines - 1) / 2) * -0.052
      all.append(Layer(shapes: [outline(at + 0.008)], colour: groove))
      all.append(Layer(shapes: [outline(at - 0.008)], colour: colour, end: end))
    }
    return all + [Layer(shapes: [outline(0.82)], colour: field)]
  }

  /// One for each level, side by side along the lower edge, from the middle of it and out.
  private static func bolts(_ level: Int, along edge: [SIMD2<Float>]) -> [Layer] {
    let sides = Array(zip(edge, edge.dropFirst() + edge.prefix(1)))
    let lengths = sides.map { (($0.1 - $0.0) * ($0.1 - $0.0)).sum().squareRoot() }
    let low = edge.map(\.y).min()!
    let foot = edge.filter { $0.y < low + 0.001 }.map(\.x)
    let middle = SIMD2((foot.min()! + foot.max()!) / 2, low)
    /// How far along the edge it is.
    var start: Float = 0
    for (side, long) in zip(sides, lengths) {
      let from = ((middle - side.0) * (middle - side.0)).sum().squareRoot(), to = ((side.1 - middle) * (side.1 - middle)).sum().squareRoot()
      if from + to < long + 0.0001 { start += from; break }
      start += long
    }
    let round = lengths.reduce(0, +)
    let places = (0..<level).map { bolt -> SIMD2<Float> in
      var left = (start + (Float(bolt) - Float(level - 1) / 2) * 0.19 + round).truncatingRemainder(dividingBy: round)
      for (side, long) in zip(sides, lengths) {
        if left <= long { return side.0 + (side.1 - side.0) * (left / long) }
        left -= long
      }
      return middle
    }
    return [(Float(0.085), ink), (0.058, Brand.night)].map { radius, colour in
      Layer(shapes: places.map { Pen.arc($0, [radius, radius], 0, 360) }, colour: colour)
    }
  }
}

extension Upgrade.Kind {
  /// The field of its sign. Deep, so that a pale picture is clear on it.
  var colour: UInt32 {
    switch self {
    case .speed: 0xA8411C
    case .air: 0x1F5C99
    case .safety: 0x34465C
    case .nuts: 0x5A611A
    }
  }

  /// The frame of one that is common, which is the field with much white in it.
  var paint: UInt32 {
    switch self {
    case .speed: 0xCD917B
    case .air: 0x7DA0C4
    case .safety: 0x8994A0
    case .nuts: 0x9FA37A
    }
  }

  /// Speed leans forward, air is round on top, safety is a shield, and nuts have six sides.
  var outline: [SIMD2<Float>] {
    func bow(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>, _ d: SIMD2<Float>) -> [SIMD2<Float>] {
      (0..<12).map { step in
        let (t, rest) = (Float(step) / 12, 1 - Float(step) / 12)
        let one = a * (rest * rest * rest) + b * (3 * rest * rest * t)
        return one + c * (3 * rest * t * t) + d * (t * t * t)
      }
    }
    switch self {
    case .speed: return [[-0.5, -0.48], [0.34, -0.48], [0.5, 0.48], [-0.34, 0.48]]
    case .air:
      return [[-0.46, -0.48], [0.46, -0.48]] + bow([0.46, 0.04], [0.46, 0.32], [0.26, 0.5], [0, 0.5])
        + bow([0, 0.5], [-0.26, 0.5], [-0.46, 0.32], [-0.46, 0.04]) + [[-0.46, 0.04]]
    case .safety:
      return bow([-0.46, -0.02], [-0.46, -0.28], [-0.26, -0.44], [0, -0.54]) + bow([0, -0.54], [0.26, -0.44], [0.46, -0.28], [0.46, -0.02])
        + [[0.46, -0.02], [0.46, 0.36], [0, 0.52], [-0.46, 0.36]]
    case .nuts: return [[-0.27, -0.48], [0.27, -0.48], [0.54, 0], [0.27, 0.48], [-0.27, 0.48], [-0.54, 0]]
    }
  }
}

extension Badge {
  /// The picture, about 0.76 along its longest side, and what is cut out of it again.
  static func picture(of upgrade: Upgrade) -> (ink: [[SIMD2<Float>]], cut: [[SIMD2<Float>]]) {
    var (ink, cut) = (Pen(width: 0.07), Pen(width: 0.07))
    func box(_ x: ClosedRange<Float>, _ y: ClosedRange<Float>) -> [SIMD2<Float>] {
      [[x.lowerBound, y.lowerBound], [x.upperBound, y.lowerBound], [x.upperBound, y.upperBound], [x.lowerBound, y.upperBound]]
    }
    switch upgrade {
    // Those that have the picture they had.
    case .turbo: return (Pictures.shapes(of: .turbo, level: 1), [])
    case .spoiler: return (Pictures.shapes(of: .spoiler, level: 1), [])
    case .magnet: return (Pictures.shapes(of: .magnet, level: 1), [])
    case .satnav: return (Pictures.shapes(of: .homing, level: 1), [])
    case .nitro:
      // A bottle of gas with a band around it, that leans.
      func leaning(_ shape: [SIMD2<Float>]) -> [SIMD2<Float>] {
        let turn: Float = -24 * .pi / 180
        return shape.map { [$0.x * cos(turn) - $0.y * sin(turn), $0.x * sin(turn) + $0.y * cos(turn)] }
      }
      ink.fill(leaning(Pen.arc([0, 0.14], [0.14, 0.12], 0, 180) + [[-0.14, -0.32], [-0.1, -0.36], [0.1, -0.36], [0.14, -0.32]]))
      ink.fill(leaning(box(-0.05...0.05, 0.24...0.38)))
      ink.fill(leaning(box(-0.05...0.18, 0.31...0.38)))
      cut.fill(leaning(box(-0.15...0.15, -0.14...0)))
    case .gearbox:
      // The ways a gear lever can go, and the knob of it.
      ink.line([[-0.26, 0.26], [-0.26, -0.27]], width: 0.08)
      ink.line([[0, 0.27], [0, -0.27]], width: 0.08)
      ink.line([[-0.26, 0], [0.26, 0], [0.26, 0.27]], width: 0.08)
      ink.disc([-0.26, 0.27], 0.095)
    case .tuneUp:
      // A spark plug: the top, the white of it, the nut and the thread with its hook.
      func leaning(_ shape: [SIMD2<Float>]) -> [SIMD2<Float>] {
        let turn: Float = -42 * .pi / 180
        return shape.map { [$0.x * cos(turn) - $0.y * sin(turn), $0.x * sin(turn) + $0.y * cos(turn)] }
      }
      ink.fill(leaning(box(-0.04...0.04, 0.27...0.36)))
      ink.fill(leaning([[-0.125, 0.09], [0.125, 0.09], [0.08, 0.285], [-0.08, 0.285]]))
      ink.fill(leaning(box(-0.18...0.18, -0.09...0.055)))
      ink.fill(leaning(box(-0.11...0.11, -0.25...(-0.12))))
      ink.fill(leaning(box(0.05...0.11, -0.36...(-0.24))))
      ink.fill(leaning(box(-0.07...0.11, -0.36...(-0.3))))
    case .hydraulics:
      // Two rams between the axle and the car.
      ink.fill(box(-0.34...0.34, 0.21...0.34))
      ink.fill(box(-0.34...0.34, -0.36...(-0.23)))
      for x in [Float(-0.17), 0.17] {
        ink.fill(box((x - 0.08)...(x + 0.08), -0.24...0.01))
        ink.fill(box((x - 0.03)...(x + 0.03), 0...0.22))
      }
    case .noLimit:
      // The sign that says a limit is over, with a line through the number. It goes down to the right, or it would hide the 4.
      ink.fill([[0.02, 0.34], [0.15, 0.34], [-0.12, -0.02], [-0.27, -0.02]])
      ink.fill(box(-0.27...0.26, -0.13...(-0.01)))
      ink.fill(box(0.04...0.17, -0.34...0.12))
      cut.line([[-0.38, 0.32], [0.38, -0.32]], width: 0.14)
    case .jets:
      for x in [Float(-0.18), 0.18] {
        ink.fill([[x - 0.12, 0.3], [x + 0.12, 0.3], [x + 0.08, -0.02], [x - 0.08, -0.02]])
        ink.fill([[x - 0.08, -0.08], [x + 0.08, -0.08], [x, -0.38]])
      }
    case .wings:
      // The wings of a plane, from above.
      ink.fill(Pen.arc([0, 0.34], [0.05, 0.05], 0, 180) + [[-0.05, -0.3], [0, -0.35], [0.05, -0.3]])
      for side in [Float(-1), 1] {
        ink.fill([[0, 0.14], [side * 0.42, -0.08], [side * 0.42, -0.18], [0, -0.07]])
        ink.fill([[0, -0.21], [side * 0.16, -0.32], [side * 0.16, -0.38], [0, -0.34]])
      }
    case .airBrake:
      // A flap that stands up against the wind, and the way it takes the car.
      ink.fill(box(-0.36...0.36, 0.22...0.34))
      for x in [Float(-0.22), 0.22] { ink.line([[x, 0.14], [x, -0.04]]) }
      ink.fill(box(-0.09...0.09, -0.13...0.12))
      ink.fill([[-0.24, -0.12], [0.24, -0.12], [0, -0.38]])
    case .chains:
      // Three links.
      for x in [Float(-0.23), 0.23] {
        ink.fill(Pen.rounded([0.44, 0.32], radius: 0.159).map { $0 + [x, 0] })
        cut.fill(Pen.rounded([0.28, 0.16], radius: 0.079).map { $0 + [x, 0] })
      }
    case .headlights:
      ink.fill(Pen.arc([-0.02, 0], [0.34, 0.28], 90, 270))
      for (y, x) in [(Float(0.22), Float(0.36)), (0.07, 0.4), (-0.08, 0.4), (-0.23, 0.36)] { ink.line([[0.1, y], [x, y]]) }
    case .gps:
      ink.fill(Pen.arc([0, 0.13], [0.25, 0.25], -25, 205) + [[0, -0.38]])
      cut.disc([0, 0.13], 0.1)
    case .spareWheel:
      ink.disc(.zero, 0.34)
      cut.disc(.zero, 0.19)
    case .taximeter:
      // The meter, with the lamp from the roof of a taxi on top.
      ink.fill(box(-0.36...0.36, -0.3...0.13))
      ink.fill([[-0.2, 0.19], [0.2, 0.19], [0.14, 0.36], [-0.14, 0.36]])
      cut.fill(box(-0.28...0.28, -0.22...0.05))
    }
    return (ink.shapes, cut.shapes)
  }

  /// What is inside a hole again.
  static func inside(of upgrade: Upgrade) -> [[SIMD2<Float>]] {
    var pen = Pen(width: 0.07)
    switch upgrade {
    case .noLimit: pen.line([[-0.38, 0.32], [0.38, -0.32]])
    case .chains: pen.line([[-0.14, 0], [0.14, 0]], width: 0.08)
    case .spareWheel:
      pen.disc(.zero, 0.09)
      for turn in 0..<3 {
        let way = SIMD2(cos(Float(turn) * .pi / 3 + .pi / 2), sin(Float(turn) * .pi / 3 + .pi / 2)) * 0.2
        pen.line([way, -way], width: 0.05)
      }
    case .taximeter:
      for (sign, x) in [(Character("1"), Float(-0.13)), ("2", 0.01)] {
        for outline in Digits.outlines(of: sign) { pen.fill(outline.map { $0 * 0.18 + [x, -0.175] }) }
      }
    default: break
    }
    return pen.shapes
  }
}
