import Driving
import Foundation
import Shapes

/// A tree in three steps, one metre high and with a radius of one.
let spruce = Mesh.turned([[0.7, 0], [1, 0.02], [0.45, 0.4], [0.78, 0.4], [0.32, 0.7], [0.55, 0.7], [0.01, 1]], sides: 9)

/// Shows the wind in the next jump: which way it goes, and how strong it is by how far the sock is lifted.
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
  /// From where it is lifted all the way: metres a second.
  private static let strongest = 7.0

  /// `foot` is where the pole stands, and one metre there is `size` metres here. `clock` makes it flutter.
  static func drawn(at foot: Transform, wind: Double, clock: Double, glow: Float) -> (rings: [Instance], poles: [Instance]) {
    let share = Float(min(1, abs(wind) / strongest))
    let side: Float = wind < 0 ? -1 : 1
    var place = SIMD3<Float>(0, 1.95, 0)
    var rings: [Instance] = []
    for index in 0..<Self.rings {
      let along = Float(index) / Float(Self.rings - 1)
      // It hangs without wind. The end of it always hangs a little more, and moves the most.
      let lifted = min(1, share.squareRoot() * 1.05 - 0.14 * along * (1.4 - share))
      let flutter = 0.09 * share * along * Float(sin(clock * 9 - Double(index) * 1.1))
      let angle = (1 - max(0.02, lifted)) * Float.pi / 2 + flutter
      let direction = SIMD3<Float>(side * cos(angle), -sin(angle), 0)
      let across = SIMD3<Float>(-direction.y, direction.x, 0)
      let (length, width) = (Float(0.5), 0.8 - 0.42 * along)
      let ring = Transform(
        SIMD4(across * width, 0), SIMD4(direction * length, 0), [0, 0, width, 0], SIMD4(place, 1))
      let isRed = index.isMultiple(of: 2)
      rings.append(
        Instance(
          foot * ring, grey: 1 - glow, glow: glow, colour: isRed ? [0.86, 0.1, 0.05] : [0.97, 0.95, 0.9]))
      place += direction * length
    }
    let pole = Instance(foot * Transform(at: [0, 1.1, 0], scale: [0.12, 2.2, 0.12]), grey: 0.12)
    return (rings, [pole])
  }

  /// Where the small one is on the screen, as shares of the width of the view: how wide its window is, and how
  /// far it is from the top and the right.
  public static let window = (size: Float(0.22), margin: Float(0.037))

  /// Close to the eye and in the same place of the view all the time.
  static func onScreen(_ camera: Camera, wind: Double) -> (panel: Transform, foot: Transform) {
    let far: Float = 0.4
    // On a wide window it does not grow with the width.
    let whole = min(camera.half.x, camera.half.y * 0.5) * 2 * far
    let size = whole * window.size
    let from = size / 2 + whole * window.margin
    let x = camera.half.x * far - from
    let y = camera.half.y * far - from
    let middle = camera.eye + camera.forward * far + camera.right * x + camera.up * y
    let view = Transform(SIMD4(camera.right, 0), SIMD4(camera.up, 0), SIMD4(camera.forward, 0), SIMD4(middle, 1))
    let panel = view * Transform(pitch: -.pi / 2, scale: SIMD3(repeating: size))
    // In front of the panel, and turned a little, so that it is seen to be round.
    let scale = size / 3.3
    // Away from where it points. The pole stays inside, and the sock reaches out over the edge.
    let aside = -size * 0.25 * Float(max(-1, min(1, wind / 2)))
    let foot = view * Transform(at: [aside, -size * 0.42, -size * 0.3], turn: 0.35, pitch: -0.12, scale: SIMD3(repeating: scale))
    return (panel, foot)
  }
}
