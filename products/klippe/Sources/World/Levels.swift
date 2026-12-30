import Driving
import Foundation
import Shapes

/// The picture of an upgrade at each level. One simple thing, and the level is how many there are, or how much there is. What
/// is wide lies on top of each other, from below and up. What is tall stands in a row, from left to right.
extension Pictures {
  public static func shapes(of change: Change, level: Int) -> [[SIMD2<Float>]] { drawing(of: change, level: level).shapes }
  static func mesh(of change: Change, level: Int) -> Mesh { drawing(of: change, level: level).mesh }

  private static func drawing(of change: Change, level: Int) -> Pen {
    var pen = Pen(width: 0.08)
    draw(change, level, &pen)
    // In the middle, and no larger than there is room for. It is not made larger, so that more is also larger.
    let points = pen.shapes.joined()
    let low = points.reduce(SIMD2<Float>(repeating: .infinity)) { pointwiseMin($0, $1) }
    let high = points.reduce(SIMD2<Float>(repeating: -.infinity)) { pointwiseMax($0, $1) }
    let scale = min(1, 0.76 / (high - low).max())
    var centred = Pen(width: 0)
    for shape in pen.shapes { centred.fill(shape.map { ($0 - (low + high) / 2) * scale }) }
    return centred
  }

  /// One of each, on a row in the middle, at the height `up`.
  private static func row(_ count: Int, _ apart: Float, up: Float = 0) -> [SIMD2<Float>] {
    (0..<count).map { [(Float($0) - Float(count - 1) / 2) * apart, up] }
  }

  private static func arcs(_ count: Int, from middle: SIMD2<Float>, _ first: Float, _ apart: Float, _ turn: Float, _ wide: Float, in pen: inout Pen, width: Float = 0.055) {
    for index in 0..<count {
      let out = first + Float(index) * apart
      let (far, near) = (
        Pen.arc(middle, [out + width / 2, out + width / 2], turn - wide, turn + wide), Pen.arc(middle, [out - width / 2, out - width / 2], turn - wide, turn + wide)
      )
      for step in far.indices.dropLast() { pen.fill([far[step], far[step + 1], near[step + 1], near[step]]) }
    }
  }

  /// The same thing in a row, smaller when there are more, but always wider in all. `shape` is one metre high.
  private static func stand(_ level: Int, wide: Float, high: Float, in pen: inout Pen, _ shape: (inout Pen, (Float, Float) -> SIMD2<Float>, Float) -> Void) {
    let size = high * [1.55, 1.25, 1, 1][level - 1]
    for at in row(level, (wide * high + 0.03) * [1.55, 1.25, 1, 1][level - 1]) { shape(&pen, { at + SIMD2($0, $1) * size }, size) }
  }

  private static func draw(_ change: Change, _ level: Int, _ pen: inout Pen) {
    let count = Float(level)
    func box(_ x: ClosedRange<Float>, _ y: ClosedRange<Float>) {
      pen.fill([[x.lowerBound, y.lowerBound], [x.upperBound, y.lowerBound], [x.upperBound, y.upperBound], [x.lowerBound, y.upperBound]])
    }
    /// An arrow head that points up, or to the right.
    func head(_ at: SIMD2<Float>, _ half: Float, isUp: Bool = true, width: Float) {
      let points: [SIMD2<Float>] = [[-half, -half * 0.5], [0, half * 0.5], [half, -half * 0.5]]
      pen.line(points.map { at + (isUp ? $0 : [$0.y, $0.x]) }, width: width)
    }
    switch change {
    // In a row, from left to right.
    case .turbo:
      stand(level, wide: 0.62, high: 0.4, in: &pen) { pen, at, _ in
        let curves: [[SIMD2<Float>]] = [
          [[0, -0.5], [-0.3, -0.5], [-0.36, -0.2], [-0.22, 0.04]], [[-0.22, 0.04], [-0.2, -0.02], [-0.16, -0.06], [-0.1, -0.07]],
          [[-0.1, -0.07], [-0.15, 0.2], [-0.02, 0.4], [0.1, 0.5]], [[0.1, 0.5], [0.08, 0.3], [0.31, 0.1], [0.31, -0.15]],
          [[0.31, -0.15], [0.31, -0.38], [0.18, -0.5], [0, -0.5]],
        ]
        pen.fill(
          curves.flatMap { curve in
            (0..<7).map { step -> SIMD2<Float> in
              let (t, rest) = (Float(step) / 7, 1 - Float(step) / 7)
              let one = curve[0] * (rest * rest * rest) + curve[1] * (3 * rest * rest * t)
              let point = one + curve[2] * (3 * rest * t * t) + curve[3] * (t * t * t)
              return at(point.x, point.y)
            }
          })
      }
    case .splash:
      stand(level, wide: 0.56, high: 0.42, in: &pen) { pen, at, size in
        pen.disc(at(0, -0.22), 0.28 * size)
        pen.fill([at(-0.262, -0.12), at(0.262, -0.12), at(0, 0.5)])
      }
    case .airjump:
      let wide: Float = [0.34, 0.29, 0.23][level - 1]
      let high: Float = [0.36, 0.32, 0.28][level - 1]
      for at in row(level, wide, up: -0.1) {
        let (far, near) = (Pen.arc(at, [wide / 2 + 0.045, high + 0.045], 0, 180), Pen.arc(at, [wide / 2 - 0.045, high - 0.045], 0, 180))
        for step in far.indices.dropLast() { pen.fill([far[step], far[step + 1], near[step + 1], near[step]]) }
      }
      let end = wide * count / 2
      pen.fill([[end - 0.13, -0.08], [end + 0.13, -0.08], [end, -0.26]])
    case .hopper:
      stand(level, wide: 0.62, high: 0.38, in: &pen) { pen, at, size in
        pen.fill(Pen.arc(at(0, -0.24), [0.31 * size, 0.26 * size], 0, 360))
        for side in [Float(-1), 1] {
          let ear = Pen.arc(at(side * 0.16, 0.18), [0.11 * size, 0.32 * size], 0, 360)
          pen.fill(ear)
        }
      }
    case .rocket:
      stand(level, wide: 0.42, high: 0.56, in: &pen) { pen, at, _ in
        pen.fill([at(-0.12, -0.42), at(0.12, -0.42), at(0.12, 0.2), at(0.07, 0.38), at(0, 0.5), at(-0.07, 0.38), at(-0.12, 0.2)])
        for side in [Float(-1), 1] { pen.fill([at(side * 0.1, -0.05), at(side * 0.21, -0.22), at(side * 0.21, -0.5), at(side * 0.1, -0.38)]) }
      }
    case .hoarder:
      stand(level, wide: 0.72, high: 0.35, in: &pen) { pen, at, size in
        pen.fill(Pen.arc(at(0, -0.17), [0.37 * size, 0.33 * size], 0, 360))
        pen.fill([at(-0.33, -0.02), at(0.33, -0.02), at(0.1, 0.27), at(-0.1, 0.27)])
        pen.fill([at(-0.1, 0.25), at(0.1, 0.25), at(0.24, 0.52), at(0, 0.44), at(-0.24, 0.52)])
      }
    case .camper:
      stand(level, wide: 0.98, high: [0.4, 0.29, 0.255][level - 1], in: &pen) { pen, at, size in
        for side in [Float(-1), 1] {
          pen.fill([at(side * 0.5, -0.5), at(side * 0.12, -0.5), at(0, -0.12), at(0, 0.36)])
          pen.line([at(0, 0.3), at(side * 0.13, 0.56)], width: 0.13 * size)
        }
      }
    case .priority:
      stand(level, wide: 1, high: [0.31, 0.28, 0.25][level - 1], in: &pen) { pen, at, _ in pen.fill([at(0, 0.62), at(0.5, 0), at(0, -0.62), at(-0.5, 0)]) }
    // A bolt for each, with its head up.
    case .scrap:
      let half: Float = [0.15, 0.13, 0.105, 0.085][level - 1]
      for at in row(level, half * 2 + 0.035) {
        let top: [SIMD2<Float>] = [[-1, 0.14], [1, 0.14], [1, 0.27], [0.6, 0.33], [-0.6, 0.33], [-1, 0.27]]
        pen.fill(top.map { at + SIMD2($0.x * half, $0.y) })
        box((at.x - half * 0.5)...(at.x + half * 0.5), -0.32...0.15)
      }
    // Steps that go up, joined, so that it is a stair.
    case .streak:
      // A landing for each.
      let apart: Float = [0.4, 0.33, 0.25, 0.195][level - 1]
      let half: Float = [0.19, 0.155, 0.115, 0.09][level - 1]
      box(-0.38...0.38, -0.36...(-0.26))
      for at in row(level, apart) {
        box((at.x - half * 0.4)...(at.x + half * 0.4), 0...0.34)
        pen.fill([[at.x - half, 0.03], [at.x + half, 0.03], [at.x, -0.2]])
      }
    case .junction:
      let apart: Float = 0.27
      box(-0.05...0.05, -0.38...(-0.12))
      if level > 1 { box((-apart * (count - 1) / 2 - 0.05)...(apart * (count - 1) / 2 + 0.05), -0.2...(-0.1)) }
      for at in row(level, apart) {
        box((at.x - 0.05)...(at.x + 0.05), -0.2...0.14)
        pen.fill([[at.x - 0.125, 0.12], [at.x + 0.125, 0.12], [at.x, 0.36]])
      }
    case .monsoon:
      for (at, radius) in [(SIMD2<Float>(-0.2, 0.14), Float(0.14)), ([0.03, 0.22], 0.18), ([0.23, 0.13], 0.13)] { pen.disc(at, radius) }
      box(-0.2...0.23, 0...0.15)
      for at in row(level, 0.22, up: -0.22) { pen.line([at + [0.035, 0.1], at + [-0.035, -0.12]], width: 0.1) }
    case .magnet:
      let middle = SIMD2<Float>(0, -0.13)
      pen.fill(from: Pen.arc(middle, [0.27, 0.27], 180, 360), to: Pen.arc(middle, [0.11, 0.11], 180, 360))
      for side in [Float(-1), 1] { box(min(side * 0.11, side * 0.27)...max(side * 0.11, side * 0.27), -0.13...0.08) }
      for at in row(level, 0.26, up: 0.27) { pen.fill((0..<6).map { at + SIMD2(cos(Float($0) * .pi / 3), sin(Float($0) * .pi / 3)) * 0.11 }) }
    // One thing to the left, and what comes out of it, or how far it goes, to the right.
    case .steering:
      let middle = SIMD2<Float>(-0.2, 0)
      pen.ring(middle, 0.175, width: 0.075)
      pen.line([middle + [-0.17, 0], middle + [0.17, 0]], width: 0.075)
      pen.line([middle, middle + [0, -0.17]], width: 0.075)
      for step in 0..<level { head([0.12 + 0.15 * Float(step), 0], 0.15, isUp: false, width: 0.08) }
    case .radar:
      pen.fill(from: [[-0.4, 0.34], [-0.12, 0.34], [-0.12, 0.04], [-0.4, 0.04]], to: [[-0.3, 0.24], [-0.22, 0.24], [-0.22, 0.14], [-0.3, 0.14]])
      box(-0.31...(-0.21), -0.36...0.06)
      arcs(level, from: [-0.16, 0.19], 0.17, 0.155, 0, 45, in: &pen, width: 0.085)
    case .echo:
      pen.fill([[-0.4, -0.1], [-0.28, -0.1], [-0.28, 0.1], [-0.4, 0.1]])
      pen.fill([[-0.28, -0.1], [-0.1, -0.27], [-0.1, 0.27], [-0.28, 0.1]])
      arcs(level, from: [-0.14, 0], 0.18, 0.15, 0, 45, in: &pen, width: 0.08)
    case .toll:
      box(-0.36...(-0.23), -0.36...0.1)
      box(-0.42...(-0.17), -0.4...(-0.3))
      box(-0.42...(-0.2), 0.04...0.24)
      for part in 0..<level {
        let left = -0.17 + 0.155 * Float(part)
        pen.fill([[left, 0.06], [left + 0.115, 0.06], [left + 0.145, 0.22], [left + 0.03, 0.22]])
      }
    // On top of each other, from below and up.
    case .springs:
      let step: Float = 0.115
      let low = -step * count
      var points: [SIMD2<Float>] = [[-0.18, low]]
      for turn in 0..<(level * 2) { points.append([turn.isMultiple(of: 2) ? 0.18 : -0.18, low + step * Float(turn + 1)]) }
      pen.line(points, width: 0.085)
      for side in [Float(-1), 1] { box(-0.3...0.3, (side * (step * count + 0.09) - 0.045)...(side * (step * count + 0.09) + 0.045)) }
    case .wings:
      for side in [Float(-1), 1] {
        for feather in 0..<level {
          let low = -0.3 + 0.18 * Float(feather)
          let out: Float = 0.26 + 0.08 * Float(feather) + (level == 1 ? 0.12 : level == 2 ? 0.06 : 0)
          let blade: [SIMD2<Float>] = [[0.035, low], [0.035, low + 0.13], [out - 0.08, low + 0.235], [out, low + 0.18], [out - 0.08, low + 0.1]]
          pen.fill(blade.map { [side * $0.x, $0.y] })
        }
      }
    // How high it jumps, above the wheel.
    case .tripod:
      pen.ring([0, -0.26], 0.09, width: 0.085)
      for step in 0..<level { head([0, 0.02 + 0.165 * Float(step)], 0.19, width: 0.085) }
    case .spoiler:
      let apart: Float = level == 4 ? 0.14 : 0.16
      // The car from behind.
      box(-0.25...0.25, -0.33...(-0.17))
      for side in [Float(-1), 1] {
        box(min(side * 0.3, side * 0.17)...max(side * 0.3, side * 0.17), -0.42...(-0.24))
        box(min(side * 0.17, side * 0.11)...max(side * 0.17, side * 0.11), -0.19...(-0.08))
      }
      for blade in 0..<level { box(-0.38...0.38, (-0.09 + apart * Float(blade))...(-0.005 + apart * Float(blade))) }
    // A half round lamp, and one ray for each.
    case .lamps:
      pen.fill(Pen.arc([-0.02, 0], [0.32, 0.3], 90, 270))
      for at in row(level, 0.2) { box(0.05...0.42, (at.x - 0.05)...(at.x + 0.05)) }
    case .rumble:
      for side in [Float(-1), 1] { pen.fill([[side * 0.4, -0.38], [side * 0.31, -0.38], [side * 0.23, 0.38], [side * 0.3, 0.38]]) }
      for at in row(level, 0.22) {
        let half = 0.225 - at.x * 0.1
        pen.fill([[-half, at.x - 0.06], [half, at.x - 0.06], [half - 0.01, at.x + 0.06], [-half + 0.01, at.x + 0.06]])
      }
    // One large piston, and its head is higher for each.
    case .piston:
      let low = -0.02 - 0.075 * count
      pen.ring([0, low - 0.23], 0.095, width: 0.08)
      box(-0.055...0.055, (low - 0.15)...low)
      for part in 0..<level { box(-0.24...0.24, (low + 0.15 * Float(part))...(low + 0.15 * Float(part) + 0.115)) }
    case .garage:
      pen.fill([[-0.42, 0.1], [0, 0.4], [0.42, 0.1]])
      for side in [Float(-1), 1] { box(min(side * 0.36, side * 0.28)...max(side * 0.36, side * 0.28), -0.38...0.12) }
      for part in 0..<level { box(-0.21...0.21, (-0.38 + 0.16 * Float(part))...(-0.265 + 0.16 * Float(part))) }
    case .dynamo:
      pen.fill(from: [[-0.26, 0.3], [0.26, 0.3], [0.26, -0.4], [-0.26, -0.4]], to: [[-0.185, 0.225], [0.185, 0.225], [0.185, -0.325], [-0.185, -0.325]])
      box(-0.11...0.11, 0.3...0.4)
      for bar in 0..<level { box(-0.135...0.135, (-0.28 + 0.165 * Float(bar))...(-0.155 + 0.165 * Float(bar))) }
    // A rock face that crumbles, and the stones that have come off it.
    case .brink:
      pen.fill([[-0.42, 0.38], [-0.12, 0.38], [-0.06, 0.12], [-0.1, 0], [0.02, -0.2], [0, -0.4], [-0.42, -0.4]])
      for stone in 0..<level {
        let at: SIMD2<Float> = [0.22, -0.28 + 0.265 * Float(stone)]
        let rock: [SIMD2<Float>] = [[-0.14, -0.03], [-0.03, -0.12], [0.13, -0.07], [0.11, 0.08], [-0.07, 0.11]]
        pen.fill(rock.map { at + $0 })
      }
    case .towing:
      let low = -0.02 - 0.075 * count
      let middle: SIMD2<Float> = [0, low - 0.15]
      let points = Pen.arc(middle, [0.14, 0.14], -190, 90)
      pen.line(points, width: 0.1)
      box(-0.05...0.05, (low - 0.05)...(low + 0.1))
      for link in 0..<level { box(-0.13...0.13, (low + 0.15 + 0.15 * Float(link))...(low + 0.15 + 0.15 * Float(link) + 0.1)) }
    // Outwards.
    case .homing:
      pen.disc(.zero, 0.09)
      for ring in 0..<level { pen.ring(.zero, 0.19 + 0.135 * Float(ring), width: 0.075) }
    case .sail:
      let wide: Float = [0.4, 0.31, 0.23][level - 1]
      for at in row(level, wide + 0.035) { pen.fill([[at.x - wide / 2, -0.08], [at.x + wide / 2, -0.08], [at.x - wide / 2, 0.36]]) }
      pen.fill([[-0.39, -0.15], [0.39, -0.15], [0.26, -0.36], [-0.26, -0.36]])
    }
  }
}
