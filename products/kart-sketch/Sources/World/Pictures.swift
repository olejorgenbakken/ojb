import Driving
import Shapes

/// The pictures on the signs, from -0.36 to 0.36 both ways, simple enough to be known at a glance.
enum Pictures {
  private static func draw(_ draw: (inout Pen) -> Void) -> Mesh {
    var pen = Pen(width: 0.085)
    draw(&pen)
    return pen.mesh
  }

  static func mesh(of change: Change) -> Mesh {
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
      // Out of a bend.
      case .spoiler:
        pen.line([[-0.22, -0.32], [-0.22, -0.06]] + Pen.arc([0.02, -0.06], [0.24, 0.24], 180, 90) + [[0.14, 0.18]])
        pen.fill([[0.12, 0.36], [0.36, 0.18], [0.12, 0]])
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
      // A nut with a piece gone.
      case .scrap:
        pen.line(Pen.arc(.zero, [0.27, 0.27], 60, 330), width: 0.13)
        pen.line([[0.12, 0.08], [0.32, 0.28]], width: 0.06)
      // Higher and higher.
      case .streak:
        for (index, x) in [Float(-0.27), -0.09, 0.09, 0.27].enumerated() {
          pen.line([[x, -0.28], [x, -0.18 + Float(index) * 0.16]], width: 0.11)
        }
      // A bolt.
      case .dynamo:
        pen.fill([[0.1, 0.36], [-0.22, -0.06], [0.02, -0.06]])
        pen.fill([[-0.1, -0.36], [0.22, 0.06], [-0.02, 0.06]])
      // The same again, weaker each time.
      case .echo:
        pen.disc([-0.24, 0], 0.09)
        for radius in [Float(0.22), 0.38, 0.54] { pen.line(Pen.arc([-0.24, 0], [radius, radius], -40, 40)) }
      // A gate that opens.
      case .toll:
        pen.line([[-0.24, -0.32], [-0.24, 0.06]], width: 0.13)
        pen.line([[-0.24, 0.04], [0.3, 0.26]])
        pen.disc([0.14, -0.16], 0.13)
      // A pile.
      case .hoarder:
        for at: SIMD2<Float> in [[-0.22, -0.2], [0, -0.2], [0.22, -0.2], [-0.11, 0], [0.11, 0], [0, 0.2]] {
          pen.disc(at, 0.09)
        }
      // On a wave.
      case .surfer:
        pen.line(Pen.arc([-0.02, -0.1], [0.3, 0.2], 180, 20) + [[0.16, -0.06]])
        pen.line([[-0.34, -0.3], [0.34, -0.3]])
        pen.line([[-0.2, 0.2], [0.14, 0.32]])
      case .twin:
        for x in [Float(-0.17), 0.17] {
          pen.line([[x, -0.28], [x, 0.1]], width: 0.12)
          pen.fill([[x - 0.16, 0.06], [x, 0.34], [x + 0.16, 0.06]])
        }
      // Over a gap.
      case .hopper:
        pen.line([[-0.36, -0.26], [-0.14, -0.26]])
        pen.line([[0.14, -0.26], [0.36, -0.26]])
        pen.line(Pen.arc([0, -0.1], [0.22, 0.36], 180, 0))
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
      // It dies down.
      case .calm:
        for (index, half) in [Float(0.3), 0.19, 0.07].enumerated() {
          let up = 0.2 - Float(index) * 0.2
          pen.line([[-half, up], [half, up]])
        }
      // Up and away from it.
      case .escape:
        pen.line([[0, -0.1], [0, 0.18]])
        pen.fill([[-0.2, 0.12], [0, 0.37], [0.2, 0.12]])
        pen.line(Pen.arc([-0.16, -0.27], [0.16, 0.09], 180, 0) + Pen.arc([0.16, -0.27], [0.16, 0.09], 180, 360))
      case .shield:
        pen.fill([[-0.27, 0.3], [0.27, 0.3], [0.27, 0], [0.17, -0.2], [0, -0.35], [-0.17, -0.2], [-0.27, 0]])
      // One more.
      case .parts:
        pen.line([[-0.26, 0], [0.26, 0]], width: 0.15)
        pen.line([[0, -0.26], [0, 0.26]], width: 0.15)
      // A hook.
      case .crane:
        pen.line([[-0.2, 0.33], [0.2, 0.33]])
        pen.line([[0, 0.33], [0, 0.09]] + Pen.arc([0, -0.12], [0.2, 0.2], 90, -160))
      case .anchor:
        pen.line(Pen.arc([0, 0.26], [0.08, 0.08], 0, 360), width: 0.06)
        pen.line([[0, 0.18], [0, -0.3]])
        pen.line([[-0.15, 0.08], [0.15, 0.08]])
        pen.line(Pen.arc([0, 0], [0.29, 0.31], 200, 340))
      // A bottle with a flame.
      case .nitro:
        pen.fill(Pen.rounded([0.26, 0.4], radius: 0.08).map { $0 + SIMD2(0, -0.14) })
        pen.fill([[-0.13, 0.12], [0.13, 0.12], [0, 0.37]])
      // A can with a spout.
      case .fuel:
        pen.line([[-0.24, -0.3], [0.2, -0.3], [0.2, 0.16], [-0.24, 0.16]], isClosed: true)
        pen.line([[-0.18, -0.24], [0.14, 0.1]], width: 0.06)
        pen.line([[0.2, 0.16], [0.33, 0.33]])
        pen.line([[-0.16, 0.3], [0.04, 0.3]])
      // A drop between two things.
      case .glue:
        pen.line([[-0.3, 0.26], [0.3, 0.26]], width: 0.13)
        pen.line([[-0.3, -0.26], [0.3, -0.26]], width: 0.13)
        for x in [Float(-0.18), 0, 0.18] { pen.line([[x, 0.2], [x, -0.2]], width: 0.07) }
      case .net:
        for at in [Float(-0.24), 0, 0.24] {
          pen.line([[at, -0.32], [at, 0.32]], width: 0.06)
          pen.line([[-0.32, at], [0.32, at]], width: 0.06)
        }
      // A ball that leaves the ground.
      case .bounce:
        pen.disc([0.16, 0.2], 0.13)
        pen.line(Pen.arc([-0.12, -0.24], [0.2, 0.36], 170, 40))
        pen.line([[-0.34, -0.32], [0.34, -0.32]])
      // A chest.
      case .treasure:
        pen.line([[-0.3, -0.26], [0.3, -0.26], [0.3, 0.04], [-0.3, 0.04]], isClosed: true)
        pen.line(Pen.arc([0, 0.04], [0.3, 0.24], 180, 0))
        pen.disc([0, -0.04], 0.09)
      // A die.
      case .wager:
        pen.line(Pen.rounded([0.58, 0.58], radius: 0.08), isClosed: true)
        for at: SIMD2<Float> in [[-0.14, 0.14], [0.14, 0.14], [0, 0], [-0.14, -0.14], [0.14, -0.14]] { pen.disc(at, 0.055) }
      }
    }
  }

  static func mesh(of road: RoadType) -> Mesh {
    draw { pen in
      switch road {
      // A road ahead.
      case .road:
        pen.line([[-0.28, -0.32], [-0.13, 0.32]])
        pen.line([[0.28, -0.32], [0.13, 0.32]])
        for up in [Float(-0.26), -0.02, 0.2] { pen.line([[0, up], [0, up + 0.08]], width: 0.06) }
      // Straight ahead.
      case .easy:
        pen.line([[0, -0.32], [0, 0.08]], width: 0.15)
        pen.fill([[-0.26, 0.04], [0, 0.36], [0.26, 0.04]])
      case .bends:
        pen.line(
          [[-0.18, -0.34]] + Pen.arc([0, -0.17], [0.18, 0.16], 180, 90).map { $0 }
            + Pen.arc([0, 0.15], [0.18, 0.16], -90, 0) + [[0.18, 0.18]], width: 0.12)
        pen.fill([[0, 0.14], [0.18, 0.38], [0.36, 0.14]])
      case .steps:
        pen.line([[-0.34, -0.26], [-0.12, -0.26], [-0.12, -0.02], [0.1, -0.02], [0.1, 0.22], [0.34, 0.22]], width: 0.12)
      }
    }
  }

  static func mesh(of weather: Weather) -> Mesh {
    draw { pen in
      switch weather {
      case .clear:
        pen.disc(.zero, 0.15)
        for angle in stride(from: Float(0), to: 360, by: 45) {
          let ray = Pen.arc(.zero, [1, 1], angle, angle + 1)[0]
          pen.line([ray * 0.25, ray * 0.34], width: 0.07)
        }
      case .rain:
        pen.disc([-0.16, 0.12], 0.13)
        pen.disc([0.02, 0.19], 0.17)
        pen.disc([0.19, 0.11], 0.12)
        pen.fill([[-0.16, -0.01], [0.19, -0.01], [0.19, 0.14], [-0.16, 0.14]])
        for x in [Float(-0.15), 0.03, 0.21] { pen.line([[x, -0.14], [x - 0.07, -0.31]], width: 0.07) }
      case .dust:
        for row in 0..<4 {
          for column in 0..<4 {
            let shift = Float(row % 2) * 0.09
            pen.disc([Float(column) * 0.18 - 0.31 + shift, 0.27 - Float(row) * 0.18], 0.06)
          }
        }
      // Air that rises.
      case .heat:
        for x in [Float(-0.22), 0, 0.22] {
          pen.line(
            Pen.arc([x, -0.18], [0.08, 0.12], -90, 90) + Pen.arc([x, 0.06], [0.08, 0.12], 270, 90)
              + [[x + 0.06, 0.3]])
        }
      case .windy:
        pen.line([[-0.33, 0.06], [0.08, 0.06]] + Pen.arc([0.08, 0.18], [0.12, 0.12], -90, 150))
        pen.line([[-0.33, -0.1], [0.2, -0.1]] + Pen.arc([0.2, -0.21], [0.11, 0.11], 90, -150))
        pen.line([[-0.33, -0.26], [-0.04, -0.26]])
      }
    }
  }
}
