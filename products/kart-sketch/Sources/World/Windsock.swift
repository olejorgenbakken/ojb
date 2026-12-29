import Driving
import Foundation
import Shapes

/// A tree in three steps, one metre high and with a radius of one.
let spruce = Mesh.turned([[0.7, 0], [1, 0.02], [0.45, 0.4], [0.78, 0.4], [0.32, 0.7], [0.55, 0.7], [0.01, 1]], sides: 9)

/// Shows the wind in the next jump: which way it goes, and how strong it is by how far the sock is lifted.
/// It is always at the top right, in the middle of a round window that it is a little too large for.
public enum Windsock {
  /// The round window behind it, one metre across.
  static let disc: Mesh = {
    var pen = Pen(width: 0)
    pen.fill((0..<48).map { Pen.arc(.zero, [0.5, 0.5], Float($0) * 7.5, Float($0) * 7.5 + 1)[0] })
    return pen.mesh
  }()
  /// One ring of the sock, one metre long and wide, and a little narrower at the end.
  static let ring = Mesh.turned([[0.5, 0], [0.43, 1]], sides: 14)
  private static let rings = 5
  /// How long each ring is, and how wide the first and the last are. The window is 1.
  private static let length: Float = 0.21
  private static let width = (first: Float(0.36), last: Float(0.17))
  /// From where it is lifted all the way: metres a second.
  private static let strongest = 7.0
  /// How far the sock is turned away, so that it is seen to be round.
  private static let turn: Float = 0.35

  /// Where the window is on the screen, as shares of the width of the view: how wide it is, and how far it is
  /// from the top and the right.
  public static let window = (size: Float(0.17), margin: Float(0.05))

  /// The way each ring points. It hangs without wind, and the end of it always hangs a little more.
  private static func directions(_ wind: Double, clock: Double?) -> [SIMD3<Float>] {
    let share = Float(min(1, abs(wind) / strongest))
    let side: Float = wind < 0 ? -1 : 1
    return (0..<rings).map { index in
      let along = Float(index) / Float(rings - 1)
      let lifted = min(1, share.squareRoot() * 1.05 - 0.14 * along * (1.4 - share))
      let flutter = clock.map { 0.09 * share * along * Float(sin($0 * 9 - Double(index) * 1.1)) } ?? 0
      let angle = (1 - max(0.02, lifted)) * Float.pi / 2 + flutter
      return SIMD3(side * cos(angle), -sin(angle), 0)
    }
  }

  /// Flat, for a menu: the pole and then each ring, in a window that is 1 wide. Up is up.
  public static func flat(wind: Double) -> (pole: [SIMD2<Float>], rings: [[SIMD2<Float>]]) {
    let all = directions(wind, clock: nil)
    var place = all.reduce(SIMD3<Float>.zero, +) * length * -0.5
    let pole = place
    var rings: [[SIMD2<Float>]] = []
    for (index, direction) in all.enumerated() {
      let next = place + direction * length
      func wide(_ index: Float) -> SIMD2<Float> {
        SIMD2(-direction.y, direction.x) * (width.first + (width.last - width.first) * index / Float(Self.rings)) / 2
      }
      let (from, to) = (SIMD2(place.x, place.y), SIMD2(next.x, next.y))
      let (first, last) = (wide(Float(index)), wide(Float(index + 1)))
      rings.append([from + first, to + last, to - last, from - first])
      place = next
    }
    let top = SIMD2(pole.x, pole.y + width.first / 2)
    return ([top + [-0.012, 0], top + [0.012, 0], [top.x + 0.012, -0.6], [top.x - 0.012, -0.6]], rings)
  }

  /// The sock and its pole. The middle of the sock is the middle of the window, however the wind blows, and
  /// the pole goes down behind the edge, so that its end is never seen.
  static func drawn(in window: Transform, wind: Double, clock: Double, glow: Float) -> (rings: [Instance], pole: Instance) {
    let still = directions(wind, clock: nil).reduce(SIMD3<Float>.zero, +) * length
    // A little towards where it points, so that there is some pole to see.
    let mouth = still * -0.42
    var place = mouth
    var rings: [Instance] = []
    let whole = window * Transform(at: [0, 0, -0.35], turn: turn)
    for (index, direction) in directions(wind, clock: clock).enumerated() {
      let across = SIMD3<Float>(-direction.y, direction.x, 0)
      let wide = width.first + (width.last - width.first) * Float(index) / Float(Self.rings - 1)
      let ring = Transform(
        SIMD4(across * wide, 0), SIMD4(direction * length, 0), [0, 0, wide, 0], SIMD4(place, 1))
      let colour: SIMD3<Float> = index.isMultiple(of: 2) ? [0.86, 0.1, 0.05] : [0.97, 0.95, 0.9]
      rings.append(Instance(whole * ring, grey: 1 - glow, glow: glow, colour: colour, castsShadow: false))
      place += direction * length
    }
    // Between the sock and the window.
    let x = mouth.x * cos(turn)
    let bottom = -max(0, 0.25 - x * x).squareRoot()
    let pole = window * Transform(at: [x, (mouth.y + bottom) / 2, -0.06], scale: [0.03, mouth.y - bottom, 0.03])
    return (rings, Instance(pole, grey: 0.12, castsShadow: false))
  }

  /// The window, close to the eye and in the same place of the view all the time. Right, up and away.
  static func onScreen(_ camera: Camera) -> Transform {
    let far: Float = 0.4
    // On a wide window it does not grow with the width.
    let whole = min(camera.half.x, camera.half.y * 0.5) * 2 * far
    let size = whole * window.size
    let from = size / 2 + whole * window.margin
    let x = camera.half.x * far - from
    let y = camera.half.y * far - from
    let middle = camera.eye + camera.forward * far + camera.right * x + camera.up * y
    // Away is straight along the line of sight, so that what stands in front of the middle is seen there.
    let away = (middle - camera.eye) / far * size
    return Transform(
      SIMD4(camera.right * size, 0), SIMD4(camera.up * size, 0), SIMD4(away, 0), SIMD4(middle, 1))
  }
}
