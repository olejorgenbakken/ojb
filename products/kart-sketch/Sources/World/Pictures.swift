import Driving
import Shapes

/// The pictures on the signs and the badges, from -0.36 to 0.36 both ways, simple enough to be known at a
/// glance and at 22 points: filled, with lines of 0.065 or more and gaps of 0.05. A bolt is a boost,
/// a hexagon with a hole is nuts, four squares are parts, and an arrow is something that moves.
public enum Pictures {
  private static func draw(_ draw: (inout Pen) -> Void) -> Pen {
    var pen = Pen(width: 0.085)
    draw(&pen)
    return pen
  }

  /// To be filled together, as one path. Up is up.
  public static func shapes(of change: Change) -> [[SIMD2<Float>]] { drawing(of: change).shapes }
  public static func shapes(of road: RoadType) -> [[SIMD2<Float>]] { drawing(of: road).shapes }
  public static func shapes(of weather: Weather, in biome: Biome) -> [[SIMD2<Float>]] { drawing(of: weather, in: biome).shapes }
  static func mesh(of change: Change) -> Mesh { drawing(of: change).mesh }
  static func mesh(of road: RoadType) -> Mesh { drawing(of: road).mesh }
  static func mesh(of weather: Weather, in biome: Biome) -> Mesh { drawing(of: weather, in: biome).mesh }
  static func mesh(of daytime: Daytime) -> Mesh {
    draw { pen in
      switch daytime {
      case .night: night(&pen)
      case .morning: morning(&pen)
      case .midday: midday(&pen)
      case .evening: evening(&pen)
      }
    }.mesh
  }

  private static func nut(_ middle: SIMD2<Float>, _ radius: Float) -> [SIMD2<Float>] {
    stride(from: Float(30), to: 390, by: 60).map { middle + Pen.arc(.zero, [radius, radius], $0, $0 + 1)[0] }
  }

  /// A warning that pays: the point under the mark is a nut.
  private static func hard(_ pen: inout Pen) {
    pen.fill([[-0.11, 0.36], [0.11, 0.36], [0.055, -0.04], [-0.055, -0.04]])
    pen.line(nut([0, -0.235], 0.105), width: 0.085, isClosed: true)
  }

  // MARK: What more than one picture has

  /// A car from the side, on its wheels at `foot`, with its nose to the right and up by `angle` degrees.
  private static func car(_ pen: inout Pen, at foot: SIMD2<Float>, size: Float = 1, angle: Float = 0) {
    let way = Pen.arc(.zero, [size, size], angle, angle + 1)[0]
    func turned(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
      points.map { foot + way * $0.x + SIMD2(-way.y, way.x) * $0.y }
    }
    pen.fill(turned(Pen.rounded([0.54, 0.13], radius: 0.045).map { $0 + SIMD2(0, 0.135) }))
    pen.fill(turned([[-0.19, 0.19], [-0.12, 0.33], [0.07, 0.33], [0.17, 0.19]]))
    for x in [Float(-0.155), 0.155] { pen.disc(turned([[x, 0.08]])[0], 0.08 * size) }
  }

  /// A car that slides, as seen from behind.
  private static func slidingCar(_ pen: inout Pen) {
    func turned(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
      points.map { [$0.x * 0.97 - $0.y * 0.24, $0.x * 0.24 + $0.y * 0.97 + 0.13] }
    }
    pen.fill(turned(Pen.rounded([0.5, 0.17], radius: 0.05)))
    pen.line(turned([[-0.17, 0.08], [-0.11, 0.2], [0.11, 0.2], [0.17, 0.08]]), width: 0.07)
    for x in [Float(-0.17), 0.17] {
      pen.fill(turned([[x - 0.055, -0.06], [x + 0.055, -0.06], [x + 0.055, -0.15], [x - 0.055, -0.15]]))
      pen.line([[x + 0.03, -0.14], [x - 0.05, -0.2], [x + 0.05, -0.28], [x - 0.03, -0.34]], width: 0.07)
    }
  }

  private static func sun(_ pen: inout Pen, at middle: SIMD2<Float>, size: Float) {
    pen.disc(middle, 0.15 * size)
    for angle in stride(from: Float(0), to: 360, by: 45) {
      let ray = Pen.arc(.zero, [size, size], angle, angle + 1)[0]
      pen.line([middle + ray * 0.25, middle + ray * 0.34], width: 0.07 * size)
    }
  }

  /// The shape without a line of `gap` through `middle`, which goes the way `along`. In up to two pieces.
  private static func cut(
    _ shape: [SIMD2<Float>], along: SIMD2<Float>, through middle: SIMD2<Float> = .zero, gap: Float
  ) -> [[SIMD2<Float>]] {
    let across = SIMD2(-along.y, along.x) / (along * along).sum().squareRoot()
    return [across, -across].map { across in
      zip(shape, shape.dropFirst() + shape.prefix(1)).flatMap { from, to -> [SIMD2<Float>] in
        let (one, two) = (((from - middle) * across).sum() - gap / 2, ((to - middle) * across).sum() - gap / 2)
        let kept = one >= 0 ? [from] : []
        return one * two < 0 ? kept + [from + (to - from) * one / (one - two)] : kept
      }
    }.filter { $0.count > 2 }
  }

  // MARK: Hazards and the time of day

  /// A car on its way down.
  private static func slope(_ pen: inout Pen) {
    pen.fill([[-0.36, 0], [-0.36, -0.34], [0.36, -0.34]])
    car(&pen, at: [0.035, -0.105], size: 0.95, angle: -25)
  }

  /// A road that closes in.
  private static func narrow(_ pen: inout Pen) {
    for side in [Float(-1), 1] {
      pen.line([[side * 0.26, -0.32], [side * 0.26, -0.12], [side * 0.1, 0.08], [side * 0.1, 0.32]], width: 0.11)
    }
  }

  private static func night(_ pen: inout Pen) {
    // Between two arcs that meet in the horns, in slices.
    let steps = 24
    func at(_ middle: Float, _ radius: Float, _ from: Float, _ step: Int) -> SIMD2<Float> {
      let angle = from + (360 - 2 * from) * Float(step) / Float(steps)
      return Pen.arc([middle, 0], [radius, radius], angle, angle + 1)[0]
    }
    for step in 0..<steps {
      pen.fill([at(0.02, 0.33, 45, step), at(0.02, 0.33, 45, step + 1), at(0.17, 0.2466, 71.1, step + 1), at(0.17, 0.2466, 71.1, step)])
    }
  }

  /// The sun is on its way over the edge of the world.
  private static func morning(_ pen: inout Pen) {
    halfSun(&pen)
    pen.fill([[-0.12, -0.23], [0.12, -0.23], [0, -0.09]])
    pen.line([[0, -0.32], [0, -0.22]], width: 0.075)
  }

  private static func midday(_ pen: inout Pen) {
    sun(&pen, at: [0, 0.07], size: 0.86)
    pen.line([[-0.32, -0.33], [0.32, -0.33]], width: 0.075)
  }

  /// And under it.
  private static func evening(_ pen: inout Pen) {
    halfSun(&pen)
    pen.fill([[-0.12, -0.22], [0.12, -0.22], [0, -0.36]])
    pen.line([[0, -0.23], [0, -0.12]], width: 0.075)
  }

  private static func halfSun(_ pen: inout Pen) {
    pen.line([[-0.34, 0], [0.34, 0]], width: 0.075)
    pen.fill(Pen.arc([0, 0.085], [0.15, 0.14], 0, 180))
    for angle in [Float(15), 52, 90, 128, 165] {
      let ray = Pen.arc(.zero, [1, 1], angle, angle + 1)[0]
      pen.line([ray * 0.235 + SIMD2(0, 0.075), ray * 0.29 + SIMD2(0, 0.075)], width: 0.065)
    }
  }

  private static func drawing(of change: Change) -> Pen {
    draw { pen in
      switch change {
      // Arrows ahead.
      case .turbo:
        for up in [Float(-0.26), -0.03, 0.2] { pen.line([[-0.24, up - 0.1], [0, up + 0.12], [0.24, up - 0.1]]) }
      // A steering wheel.
      case .steering:
        pen.line(Pen.arc(.zero, [0.3, 0.3], 0, 360))
        pen.disc(.zero, 0.09)
        pen.line([[-0.3, 0], [0.3, 0]])
        pen.line([[0, 0], [0, -0.3]])
      case .springs:
        pen.line([[-0.22, 0.33], [0.22, 0.33]])
        pen.line([[-0.2, 0.2], [0.2, 0.1], [-0.2, 0], [0.2, -0.1], [-0.2, -0.2]])
        pen.line([[-0.22, -0.33], [0.22, -0.33]])
      // A jump, and one more from the air.
      case .airjump:
        pen.line(Pen.arc([-0.17, -0.28], [0.14, 0.32], 180, 30))
        pen.line(Pen.arc([0.12, -0.08], [0.17, 0.38], 175, 0))
        pen.fill([[0.16, -0.06], [0.42, -0.06], [0.29, -0.26]])
      case .wings:
        pen.line([[0, 0.28], [0, -0.28]], width: 0.12)
        for side in [Float(-1), 1] {
          pen.fill([[0, 0.14], [side * 0.38, 0.24], [side * 0.32, 0.02], [0, -0.12]])
        }
      // A wing over the back of a car.
      case .spoiler:
        pen.line([[-0.3, 0.2], [0.3, 0.2]], width: 0.13)
        for side in [Float(-1), 1] {
          pen.line([[side * 0.33, 0.3], [side * 0.33, 0.06]], width: 0.07)
          pen.line([[side * 0.14, 0.16], [side * 0.14, -0.08]], width: 0.07)
        }
        pen.fill([[-0.28, -0.08], [0.28, -0.08], [0.34, -0.3], [-0.34, -0.3]])
      case .catapult:
        pen.line([[-0.32, -0.3], [0.32, -0.3]])
        pen.line([[0.12, -0.28], [-0.24, 0.04]])
        pen.line(Pen.arc([-0.04, -0.02], [0.24, 0.26], 150, 60))
        pen.disc([0.2, 0.18], 0.11)
      // A drop.
      case .splash:
        pen.disc([0, -0.1], 0.23)
        pen.fill([[-0.205, 0.005], [0, 0.36], [0.205, 0.005]])
      // A lamp that shines ahead.
      case .lamps:
        pen.fill(Pen.arc([-0.06, 0], [0.26, 0.26], 90, 270))
        for up in [Float(0.2), 0, -0.2] { pen.line([[0.08, up], [0.34, up * 1.25]]) }
      case .sail:
        pen.fill([[0.03, 0.34], [0.3, -0.08], [0.03, -0.08]])
        pen.fill([[-0.05, 0.22], [-0.05, -0.08], [-0.24, -0.08]])
        pen.fill([[-0.32, -0.16], [0.32, -0.16], [0.2, -0.34], [-0.2, -0.34]])
      // Sun over dunes.
      case .nomad:
        pen.disc([0.14, 0.2], 0.11)
        pen.fill([[-0.38, -0.3], [-0.12, 0.08], [0.16, -0.3]])
        pen.fill([[-0.02, -0.3], [0.18, -0.04], [0.38, -0.3]])
      // Down on the road, and ahead from there.
      case .piston:
        pen.line([[-0.3, -0.28], [0.3, -0.28]])
        pen.line([[-0.14, 0.32], [-0.14, -0.02]])
        pen.fill([[-0.3, 0.02], [0.02, 0.02], [-0.14, -0.2]])
        pen.line([[0.12, -0.12], [0.28, 0.06], [0.12, 0.24]])
      case .rocket:
        pen.fill([[-0.12, -0.12], [0.12, -0.12], [0.12, 0.14], [0, 0.36], [-0.12, 0.14]])
        for side in [Float(-1), 1] { pen.fill([[side * 0.14, 0.02], [side * 0.28, -0.2], [side * 0.14, -0.12]]) }
        pen.line([[0, -0.22], [0, -0.33]])
      // A nut with a piece on its way off.
      case .scrap:
        let corners = nut([-0.04, -0.04], 0.26)
        pen.line([(corners[0] + corners[5]) / 2, corners[5], corners[4], corners[3], corners[2], corners[1]], width: 0.14)
        pen.fill([[0.12, 0.34], [0.34, 0.3], [0.3, 0.1]])
      // Higher and higher.
      case .streak:
        for (index, x) in [Float(-0.27), -0.09, 0.09, 0.27].enumerated() {
          pen.line([[x, -0.28], [x, -0.18 + Float(index) * 0.16]], width: 0.11)
        }
      // A boost, and one more part.
      case .dynamo:
        pen.fill([[-0.05, 0.36], [-0.34, -0.06], [-0.12, -0.06]])
        pen.fill([[-0.21, -0.36], [0.08, 0.06], [-0.14, 0.06]])
        pen.line([[0.08, -0.18], [0.36, -0.18]], width: 0.1)
        pen.line([[0.22, -0.32], [0.22, -0.04]], width: 0.1)
      // The same again, weaker each time.
      case .echo:
        pen.disc([-0.24, 0], 0.09)
        for radius in [Float(0.22), 0.38, 0.54] { pen.line(Pen.arc([-0.24, 0], [radius, radius], -40, 40)) }
      // A gate that opens for a nut.
      case .toll:
        pen.line([[-0.24, -0.32], [-0.24, 0.06]], width: 0.13)
        pen.line([[-0.24, 0.04], [0.3, 0.26]])
        pen.line(nut([0.12, -0.16], 0.13), width: 0.09, isClosed: true)
      // A pile of nuts.
      case .hoarder:
        for middle: SIMD2<Float> in [[0, 0.17], [-0.19, -0.16], [0.19, -0.16]] {
          pen.line(nut(middle, 0.13), width: 0.09, isClosed: true)
        }
      // One part left of four.
      case .brink:
        for middle: SIMD2<Float> in [[-0.18, 0.18], [0.18, 0.18], [0.18, -0.18]] {
          pen.line(Pen.rounded([0.2, 0.2], radius: 0.02).map { $0 + middle }, width: 0.065, isClosed: true)
        }
        pen.fill(Pen.rounded([0.27, 0.27], radius: 0.03).map { $0 - 0.18 })
      case .twin:
        for x in [Float(-0.17), 0.17] {
          pen.line([[x, -0.28], [x, 0.1]], width: 0.12)
          pen.fill([[x - 0.16, 0.06], [x, 0.34], [x + 0.16, 0.06]])
        }
      // Over a gap.
      case .hopper:
        pen.line([[-0.36, -0.28], [-0.12, -0.28]])
        pen.line([[0.12, -0.28], [0.36, -0.28]])
        pen.line(Pen.arc([0, -0.1], [0.22, 0.36], 180, 20))
        pen.fill([[0.08, 0.04], [0.36, 0.04], [0.22, -0.17]])
      // A platform in the sights.
      case .homing:
        pen.line(Pen.arc([0, 0], [0.24, 0.24], 0, 360))
        pen.disc([0, 0], 0.08)
        for way: SIMD2<Float> in [[1, 0], [-1, 0], [0, 1], [0, -1]] { pen.line([way * 0.22, way * 0.36]) }
      // An hourglass.
      case .focus:
        pen.fill([[-0.24, 0.32], [0.24, 0.32], [0, 0]])
        pen.fill([[-0.24, -0.32], [0.24, -0.32], [0, 0]])
      // A telescope.
      case .scout:
        pen.line([[-0.28, -0.02], [0.02, 0.1]], width: 0.14)
        pen.line([[0.02, 0.1], [0.3, 0.22]], width: 0.24)
        pen.line([[-0.04, 0.04], [-0.18, -0.34]], width: 0.07)
        pen.line([[-0.04, 0.04], [0.12, -0.34]], width: 0.07)
      // Two that belong together.
      case .insight:
        pen.line(Pen.arc([-0.14, 0], [0.19, 0.19], 0, 360))
        pen.line(Pen.arc([0.14, 0], [0.19, 0.19], 0, 360))
      // Heavy rain.
      case .monsoon:
        for (index, x) in [Float(-0.24), -0.06, 0.12, 0.3].enumerated() {
          let shift: Float = index % 2 == 0 ? 0 : -0.08
          pen.line([[x, 0.32 + shift], [x - 0.08, 0.1 + shift]], width: 0.07)
          pen.line([[x - 0.06, -0.06 + shift], [x - 0.14, -0.26 + shift]], width: 0.07)
        }
      // A weight, crossed out.
      case .paper:
        pen.line([[-0.24, -0.28], [0.24, -0.28], [0.17, 0.08], [-0.17, 0.08]], isClosed: true)
        pen.line(Pen.arc([0, 0.17], [0.09, 0.09], 0, 360), width: 0.06)
        pen.line([[-0.33, 0.33], [0.33, -0.33]])
      // A car from above, with a wheel gone.
      case .tripod:
        pen.line([[0, 0.24], [0, -0.24]], width: 0.18)
        pen.line([[-0.24, 0.19], [0.24, 0.19]], width: 0.06)
        pen.line([[0, -0.19], [0.24, -0.19]], width: 0.06)
        for wheel: SIMD2<Float> in [[-0.24, 0.19], [0.24, 0.19], [0.24, -0.19]] {
          pen.line([wheel + SIMD2(0, 0.08), wheel - SIMD2(0, 0.08)], width: 0.13)
        }
      // A roof over a car.
      case .shelter:
        pen.line([[-0.34, 0.12], [0, 0.32], [0.34, 0.12]])
        for side in [Float(-1), 1] { pen.line([[side * 0.33, 0.11], [side * 0.33, -0.32]], width: 0.07) }
        car(&pen, at: [0, -0.35], size: 0.88)
      // A truck with a hook.
      case .towing:
        pen.fill([[-0.36, -0.18], [0.36, -0.18], [0.36, -0.06], [-0.36, -0.06]])
        pen.fill([[0.06, -0.08], [0.06, 0.18], [0.22, 0.18], [0.36, 0], [0.36, -0.08]])
        for x in [Float(-0.2), 0.2] { pen.disc([x, -0.21], 0.095) }
        pen.line([[-0.04, -0.08], [-0.29, 0.28], [-0.29, 0.09], [-0.2, 0.07]], width: 0.07)
      // A spanner.
      case .garage:
        pen.line([[-0.2, -0.2], [0.13, 0.13]], width: 0.13)
        pen.line(Pen.arc([0.19, 0.19], [0.125, 0.125], 92, 358), width: 0.105)
        pen.line(Pen.arc([-0.23, -0.23], [0.085, 0.085], 0, 360), width: 0.08)
      // A car on a boat.
      case .ferry:
        car(&pen, at: [0, -0.02])
        pen.fill([[-0.37, -0.02], [0.37, -0.02], [0.27, -0.2], [-0.27, -0.2]])
        pen.line([[-0.33, -0.33], [-0.165, -0.28], [0, -0.33], [0.165, -0.28], [0.33, -0.33]], width: 0.07)
      // Two lanes under a bridge.
      case .highway:
        for side in [Float(-1), 1] {
          func at(_ up: Float, _ share: Float) -> SIMD2<Float> {
            let far = (up + 0.36) / 0.72
            return [side * (0.035 + share * (0.29 - 0.19 * far)), up]
          }
          pen.fill([at(-0.36, 0), at(-0.36, 1), at(0, 1), at(0, 0)])
          pen.fill([at(0.2, 0), at(0.2, 1), at(0.36, 1), at(0.36, 0)])
          pen.line([[side * 0.34, 0.1], [side * 0.34, -0.04]], width: 0.08)
        }
        pen.line([[-0.34, 0.1], [0.34, 0.1]], width: 0.09)
      // A pump.
      case .fuel:
        pen.line([[-0.24, -0.28], [-0.24, 0.3], [0.08, 0.3], [0.08, -0.28]], isClosed: true)
        pen.line([[-0.32, -0.32], [0.16, -0.32]])
        pen.fill([[-0.24, -0.28], [0.08, -0.28], [0.08, 0.04], [-0.24, 0.04]])
        pen.line([[0.1, -0.04], [0.2, -0.04], [0.2, -0.2], [0.32, -0.2], [0.32, 0.14], [0.2, 0.28]], width: 0.065)
      // A tyre from the front, with a chain across it.
      case .chains:
        var pieces = [Pen.rounded([0.52, 0.72], radius: 0.13)]
        for up in [Float(-0.36), 0, 0.36] {
          for along: SIMD2<Float> in [[0.52, 0.36], [0.52, -0.36]] {
            pieces = pieces.flatMap { cut($0, along: along, through: [0, up], gap: 0.06) }
          }
        }
        for piece in pieces { pen.fill(piece) }
        // Where it goes around.
        for side in [Float(-1), 1] { for up in [Float(-0.18), 0.18] { pen.disc([side * 0.3, up], 0.05) } }
      // A car on its way up to a stop.
      case .escape:
        pen.fill([[-0.36, -0.34], [0.36, -0.34], [0.36, -0.02]])
        pen.line([[0.325, -0.1], [0.325, 0.2]], width: 0.07)
        car(&pen, at: [-0.05, -0.2], size: 0.95, angle: 24)
      // A car that has left it.
      case .ramp:
        pen.fill([[-0.36, -0.36], [-0.04, -0.36], [-0.04, -0.2]])
        pen.line([[0.16, -0.325], [0.33, -0.325]], width: 0.07)
        car(&pen, at: [0.05, -0.08], size: 1.05, angle: 27)
      case .castle:
        for side in [Float(-1), 1] {
          func block(_ from: SIMD2<Float>, _ to: SIMD2<Float>) {
            pen.fill([[side * from.x, from.y], [side * to.x, from.y], [side * to.x, to.y], [side * from.x, to.y]])
          }
          block([0.14, -0.34], [0.36, 0.2])
          block([0.14, 0.2], [0.215, 0.32])
          block([0.285, 0.2], [0.36, 0.32])
          block([0.08, -0.34], [0.14, 0.02])
          block([0, -0.1], [0.08, 0.02])
          block([0, 0.02], [0.04, 0.1])
        }
      // A flag with squares.
      case .circuit:
        pen.line([[-0.32, 0.32], [-0.32, -0.34]], width: 0.075)
        for column in 0..<4 {
          for row in 0..<3 where (row + column).isMultiple(of: 2) {
            let low = SIMD2(Float(column), Float(-row)) * 0.155 + [-0.26, 0.18]
            pen.fill([low, low + [0.155, 0], low + 0.155, low + [0, 0.155]])
          }
        }
      }
    }
  }

  private static func drawing(of road: RoadType) -> Pen {
    draw { pen in
      switch road {
      // A road ahead.
      case .road:
        pen.line([[-0.28, -0.32], [-0.13, 0.32]])
        pen.line([[0.28, -0.32], [0.13, 0.32]])
        for up in [Float(-0.26), -0.02, 0.2] { pen.line([[0, up], [0, up + 0.08]], width: 0.07) }
      // Straight ahead.
      case .easy:
        pen.line([[0, -0.32], [0, 0.08]], width: 0.15)
        pen.fill([[-0.26, 0.04], [0, 0.36], [0.26, 0.04]])
      case .bends:
        pen.line(
          [[-0.18, -0.34]] + Pen.arc([0, -0.17], [0.18, 0.16], 180, 90).map { $0 }
            + Pen.arc([0, 0.15], [0.18, 0.16], -90, 0) + [[0.18, 0.18]], width: 0.12)
        pen.fill([[0, 0.14], [0.18, 0.38], [0.36, 0.14]])
      // Two of them.
      case .bumps:
        pen.line([[-0.35, -0.16], [0.35, -0.16]])
        for x in [Float(-0.165), 0.165] { pen.fill(Pen.arc([x, -0.16], [0.16, 0.17], 0, 180)) }
      case .slope: slope(&pen)
      case .narrow: narrow(&pen)
      case .hard: hard(&pen)
      }
    }
  }

  private static func drawing(of weather: Weather, in biome: Biome) -> Pen {
    draw { pen in
      func dots(_ rows: ClosedRange<Int>) {
        for row in rows {
          for column in 0..<4 {
            let shift = Float(row % 2) * 0.09
            pen.disc([Float(column) * 0.18 - 0.31 + shift, 0.27 - Float(row) * 0.18], 0.06)
          }
        }
      }
      func flake(_ middle: SIMD2<Float>, _ size: Float, line: Float) {
        for angle in stride(from: Float(30), to: 390, by: 60) {
          let way = Pen.arc(.zero, [size, size], angle, angle + 1)[0]
          let across = SIMD2(-way.y, way.x)
          pen.line([middle, middle + way * 0.34], width: line)
          pen.line(
            [middle + way * 0.32 + across * 0.1, middle + way * 0.2, middle + way * 0.32 - across * 0.1],
            width: line)
        }
      }
      if weather.contains(.rain), biome == .peaks {
        flake(.zero, 1, line: 0.065)
      } else if weather.contains(.rain) {
        slidingCar(&pen)
      } else if weather.contains(.dust) {
        dots(0...3)
      } else if weather.contains(.windy) {
        // A windsock.
        pen.line([[-0.31, 0.34], [-0.31, -0.34]], width: 0.075)
        pen.fill([[-0.24, 0.32], [-0.08, 0.3], [-0.08, 0.02], [-0.24, 0]])
        pen.fill([[-0.03, 0.29], [0.11, 0.27], [0.11, 0.05], [-0.03, 0.03]])
        pen.fill([[0.16, 0.26], [0.34, 0.23], [0.34, 0.09], [0.16, 0.06]])
      } else {
        // A cloud, struck out: the end of the weather.
        let slash: [SIMD2<Float>] = [[-0.3, -0.33], [0.3, 0.33]]
        var cloud = Pen(width: 0)
        cloud.disc([-0.2, -0.07], 0.15)
        cloud.disc([0, 0.07], 0.2)
        cloud.disc([0.21, -0.06], 0.16)
        cloud.fill([[-0.2, -0.22], [0.21, -0.22], [0.21, 0], [-0.2, 0]])
        for piece in cloud.shapes.flatMap({ cut($0, along: slash[1] - slash[0], gap: 0.2) }) { pen.fill(piece) }
        pen.line(slash, width: 0.09)
      }
    }
  }
}
