import Driving
import Shapes

/// The pictures on the signs and the badges, from -0.36 to 0.36 both ways, simple enough to be known at a
/// glance and at 22 points: filled, with lines of 0.065 or more and gaps of 0.05. A bolt is a boost or thunder,
/// a hexagon with a hole is nuts, four squares are parts, and an arrow is something that moves.
public enum Pictures {
  private static func draw(_ draw: (inout Pen) -> Void) -> Pen {
    var pen = Pen(width: 0.085)
    draw(&pen)
    return pen
  }

  /// To be filled together, as one path. Up is up.
  public static func shapes(of change: Change) -> [[SIMD2<Float>]] { drawing(of: change).shapes }
  static func mesh(of change: Change) -> Mesh { drawing(of: change).mesh }
  static func mesh(of road: RoadType) -> Mesh { drawing(of: road).mesh }
  static func mesh(of weather: Weather, in biome: Biome) -> Mesh { drawing(of: weather, in: biome).mesh }

  private static func nut(_ middle: SIMD2<Float>, _ radius: Float) -> [SIMD2<Float>] {
    stride(from: Float(30), to: 390, by: 60).map { middle + Pen.arc(.zero, [radius, radius], $0, $0 + 1)[0] }
  }

  /// A warning that pays: the point under the mark is a nut.
  static func hard(_ pen: inout Pen) {
    pen.fill([[-0.11, 0.36], [0.11, 0.36], [0.055, -0.04], [-0.055, -0.04]])
    pen.line(nut([0, -0.235], 0.105), width: 0.085, isClosed: true)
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
      // A windsock that hangs down.
      case .shelter:
        pen.line([[-0.2, 0.34], [-0.2, -0.34]], width: 0.07)
        pen.line([[-0.2, 0.3], [0.1, 0.3]], width: 0.07)
        pen.fill([[-0.04, 0.24], [0.24, 0.24], [0.22, 0.08], [-0.02, 0.08]])
        pen.fill([[-0.01, 0.03], [0.21, 0.03], [0.19, -0.11], [0.01, -0.11]])
        pen.fill([[0.02, -0.16], [0.18, -0.16], [0.16, -0.3], [0.04, -0.3]])
      case .towing:
        pen.fill([[-0.27, 0.3], [0.27, 0.3], [0.27, 0], [0.17, -0.2], [0, -0.35], [-0.17, -0.2], [-0.27, 0]])
      // One more.
      case .garage:
        pen.line([[-0.26, 0], [0.26, 0]], width: 0.15)
        pen.line([[0, -0.26], [0, 0.26]], width: 0.15)
      case .ferry:
        pen.line([[-0.34, 0.26], [0.34, 0.26]])
        pen.line([[-0.14, 0.34], [-0.14, -0.32]])
        pen.line([[-0.3, -0.32], [0.02, -0.32]])
        pen.line([[0.24, 0.26], [0.24, 0.04]], width: 0.065)
        pen.fill([[0.1, 0.04], [0.38, 0.04], [0.38, -0.16], [0.1, -0.16]])
      // A bottle, and speed.
      case .highway:
        pen.fill(Pen.rounded([0.3, 0.46], radius: 0.1).map { $0 + SIMD2(-0.14, -0.12) })
        pen.line([[-0.14, 0.1], [-0.14, 0.24]], width: 0.1)
        pen.line([[-0.24, 0.28], [-0.04, 0.28]], width: 0.08)
        for up in [Float(-0.2), 0.02] { pen.line([[0.1, up], [0.22, up + 0.13], [0.34, up]], width: 0.08) }
      // A pump.
      case .fuel:
        pen.line([[-0.24, -0.28], [-0.24, 0.3], [0.08, 0.3], [0.08, -0.28]], isClosed: true)
        pen.line([[-0.32, -0.32], [0.16, -0.32]])
        pen.fill([[-0.24, -0.28], [0.08, -0.28], [0.08, 0.04], [-0.24, 0.04]])
        pen.line([[0.1, -0.04], [0.2, -0.04], [0.2, -0.2], [0.32, -0.2], [0.32, 0.14], [0.2, 0.28]], width: 0.065)
      // A tube on its side, and a drop from it.
      case .chains:
        func turned(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
          points.map { [($0.x + $0.y) * 0.63 - 0.03, ($0.y - $0.x) * 0.63 + 0.05] }
        }
        pen.line(turned([[-0.34, -0.16], [-0.34, 0.16]]), width: 0.08)
        pen.fill(turned([[-0.25, -0.18], [0.06, -0.135], [0.12, -0.05], [0.12, 0.05], [0.06, 0.135], [-0.25, 0.18]]))
        pen.fill(turned([[0.1, -0.05], [0.24, -0.035], [0.24, 0.035], [0.1, 0.05]]))
        pen.disc([0.22, -0.27], 0.085)
        pen.fill([[0.144, -0.232], [0.22, -0.1], [0.296, -0.232]])
      case .escape:
        for at in [Float(-0.24), 0, 0.24] {
          pen.line([[at, -0.32], [at, 0.32]], width: 0.075)
          pen.line([[-0.32, at], [0.32, at]], width: 0.075)
        }
      // A ball that has been down on the ground.
      case .ramp:
        pen.line([[-0.32, 0.24], [-0.1, -0.18], [0.08, 0.06]])
        pen.disc([0.2, 0.21], 0.14)
        pen.line([[-0.32, -0.32], [0.32, -0.32]])
      // A chest.
      case .castle:
        pen.line([[-0.3, -0.26], [0.3, -0.26], [0.3, 0.04], [-0.3, 0.04]], isClosed: true)
        pen.line(Pen.arc([0, 0.04], [0.3, 0.24], 180, 0))
        pen.disc([0, -0.04], 0.09)
      // A die.
      case .circuit:
        pen.line(Pen.rounded([0.58, 0.58], radius: 0.08), isClosed: true)
        for at: SIMD2<Float> in [[-0.14, 0.14], [0.14, 0.14], [0, 0], [-0.14, -0.14], [0.14, -0.14]] { pen.disc(at, 0.055) }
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
      case .bumps:
        pen.line([[-0.34, -0.26], [-0.12, -0.26], [-0.12, -0.02], [0.1, -0.02], [0.1, 0.22], [0.34, 0.22]], width: 0.12)
      // For now, until the new set of pictures is here.
      case .hard:
        pen.line([[0, 0.34], [0, -0.08]], width: 0.15)
        pen.disc([0, -0.28], 0.09)
      }
    }
  }

  private static func drawing(of weather: Weather, in biome: Biome) -> Pen {
    draw { pen in
      func sun(_ middle: SIMD2<Float>, _ size: Float) {
        pen.disc(middle, 0.15 * size)
        for angle in stride(from: Float(0), to: 360, by: 45) {
          let ray = Pen.arc(.zero, [size, size], angle, angle + 1)[0]
          pen.line([middle + ray * 0.25, middle + ray * 0.34], width: 0.07 * size)
        }
      }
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
      func bolt() {
        pen.fill([[0.1, 0.36], [-0.22, -0.06], [0.02, -0.06]])
        pen.fill([[-0.1, -0.36], [0.22, 0.06], [-0.02, 0.06]])
      }
      switch Phenomenon(weather, in: biome) {
      // The sun over a road that looks wet.
      case .mirage:
        sun([0, 0.12], 0.72)
        for row in 0..<2 {
          let up = -0.2 - Float(row) * 0.12
          pen.line([[-0.3, up], [-0.15, up + 0.05], [0, up], [0.15, up + 0.05], [0.3, up]], width: 0.06)
        }
      // A funnel.
      case .dustdevil:
        for (row, half) in [Float(0.34), 0.25, 0.17, 0.1, 0.05].enumerated() {
          let up = 0.3 - Float(row) * 0.15
          let shift = Float(row % 2) * 0.06
          pen.line([[shift - half, up], [shift + half, up]])
        }
      case .mudrain:
        dots(0...1)
        for x in [Float(-0.2), 0, 0.2] { pen.line([[x + 0.04, -0.08], [x - 0.04, -0.3]], width: 0.09) }
      case .thunder: bolt()
      case .rainbow:
        for radius in [Float(0.35), 0.225, 0.1] { pen.line(Pen.arc([0, -0.16], [radius, radius], 0, 180), width: 0.075) }
      case .snow: flake(.zero, 1, line: 0.065)
      case .blizzard:
        flake([0, 0.11], 0.78, line: 0.06)
        pen.line([[-0.36, -0.22], [0.2, -0.22]], width: 0.075)
        pen.line([[-0.2, -0.35], [0.36, -0.35]], width: 0.075)
      case nil:
        if weather.contains(.rain) {
          // A car that slides, as seen from behind.
          func turned(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
            points.map { [$0.x * 0.97 - $0.y * 0.24, $0.x * 0.24 + $0.y * 0.97 + 0.13] }
          }
          pen.fill(turned(Pen.rounded([0.5, 0.17], radius: 0.05)))
          pen.line(turned([[-0.17, 0.08], [-0.11, 0.2], [0.11, 0.2], [0.17, 0.08]]), width: 0.07)
          for x in [Float(-0.17), 0.17] {
            pen.fill(turned([[x - 0.055, -0.06], [x + 0.055, -0.06], [x + 0.055, -0.15], [x - 0.055, -0.15]]))
            pen.line([[x + 0.03, -0.14], [x - 0.05, -0.2], [x + 0.05, -0.28], [x - 0.03, -0.34]], width: 0.07)
          }
        } else if weather.contains(.dust) {
          dots(0...3)
        } else if weather.contains(.windy) {
          // A windsock.
          pen.line([[-0.31, 0.34], [-0.31, -0.34]], width: 0.075)
          pen.fill([[-0.24, 0.32], [-0.08, 0.3], [-0.08, 0.02], [-0.24, 0]])
          pen.fill([[-0.03, 0.29], [0.11, 0.27], [0.11, 0.05], [-0.03, 0.03]])
          pen.fill([[0.16, 0.26], [0.34, 0.23], [0.34, 0.09], [0.16, 0.06]])
        } else {
          sun(.zero, 1)
        }
      }
    }
  }
}
