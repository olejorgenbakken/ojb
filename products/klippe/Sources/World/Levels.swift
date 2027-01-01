import Driving
import Foundation
import Shapes

/// The four pictures that their upgrades had before there was a `Badge`, which draws them.
extension Pictures {
  static func shapes(of upgrade: Upgrade) -> [[SIMD2<Float>]] {
    var pen = Pen(width: 0.08)
    func box(_ x: ClosedRange<Float>, _ y: ClosedRange<Float>) {
      pen.fill([[x.lowerBound, y.lowerBound], [x.upperBound, y.lowerBound], [x.upperBound, y.upperBound], [x.lowerBound, y.upperBound]])
    }
    switch upgrade {
    // A flame.
    case .turbo:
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
            return point * 0.62
          }
        })
    case .magnet:
      let middle = SIMD2<Float>(0, -0.13)
      pen.fill(from: Pen.arc(middle, [0.27, 0.27], 180, 360), to: Pen.arc(middle, [0.11, 0.11], 180, 360))
      for x in [-0.27...(-0.11), 0.11...0.27] as [ClosedRange<Float>] { box(x, -0.13...0.08) }
      pen.fill(Pen.hexagon([0, 0.27], 0.11))
    // The car from behind, and a blade over it.
    case .spoiler:
      box(-0.25...0.25, -0.33...(-0.17))
      for x in [-0.3...(-0.17), 0.17...0.3] as [ClosedRange<Float>] { box(x, -0.42...(-0.24)) }
      for x in [-0.17...(-0.11), 0.11...0.17] as [ClosedRange<Float>] { box(x, -0.19...(-0.08)) }
      box(-0.38...0.38, -0.09...(-0.005))
    // A dish.
    case .satnav:
      let size: Float = 0.713
      pen.fill(Pen.arc(SIMD2(0, 0.02) * size, [0.4 * size, 0.4 * size], 135, 315))
      pen.line([SIMD2(0, 0.02) * size, SIMD2(0.2, 0.22) * size], width: 0.08 * size)
      pen.disc(SIMD2(0.24, 0.26) * size, 0.09 * size)
      pen.fill([[-0.1, -0.3], [0.08, -0.3], [0.22, -0.55], [-0.24, -0.55]].map { (corner: SIMD2<Float>) in corner * size })
    default: break
    }
    // In the middle, and no larger than there is room for.
    let points = pen.shapes.joined()
    let low = points.reduce(SIMD2<Float>(repeating: .infinity)) { pointwiseMin($0, $1) }
    let high = points.reduce(SIMD2<Float>(repeating: -.infinity)) { pointwiseMax($0, $1) }
    let scale = min(1, 0.76 / (high - low).max())
    return pen.shapes.map { $0.map { ($0 - (low + high) / 2) * scale } }
  }
}
