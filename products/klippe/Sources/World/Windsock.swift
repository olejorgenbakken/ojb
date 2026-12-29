import Foundation
import Shapes

/// Shows the wind in the next jump: which way it goes, and how strong it is by how far the sock is lifted. It is a
/// round tube of cloth seen in depth, drawn as flat faces, so that the same one is at the top and in the menus.
///
/// The round window behind it is 1 across, with its middle in 0 and up as up. It holds the pole, and the sock is
/// much larger than it.
public enum Windsock {
  /// A flat piece of the sock, in red, green and blue as on a screen.
  public struct Face: Sendable {
    public let points: [SIMD2<Float>]
    public let colour: SIMD3<Float>
  }

  static let length: Float = 1.75
  /// Half as wide as the sock is, at its mouth and at its end.
  private static let radius = (mouth: Float(0.3), end: Float(0.13))
  private static let stripes = 5
  private static let slices = 15
  private static let sides = 16
  /// From where it is lifted all the way: metres a second.
  private static let strongest = 7.0
  /// How far it is turned away from the eye, so that it is seen into the mouth.
  private static let turned: Float = 0.5
  /// How far it can be from the middle of the window to the end of the sock.
  public static let reach = 1.4

  private static func side(_ wind: Double) -> Float { wind < 0 ? -1 : 1 }
  private static func share(_ wind: Double) -> Float { Float(min(1, abs(wind) / strongest)) }

  /// Where the pole holds the sock: on the side the wind comes from, so that the sock is over the window.
  private static func mouth(_ wind: Double) -> SIMD3<Float> {
    [-side(wind) * 0.3 * min(1, share(wind) * 4), 0.14, 0]
  }

  /// Down behind the edge of the window, so that its end is never seen.
  public static func pole(wind: Double) -> [SIMD2<Float>] {
    let top = mouth(wind)
    func foot(_ x: Float) -> SIMD2<Float> { [x, -max(0, 0.25 - x * x).squareRoot()] }
    let (left, right) = (top.x - 0.018, top.x + 0.018)
    return [[left, top.y], [right, top.y], foot(right), foot(left)]
  }

  /// The way it points, from 0 at the mouth to 1 at the end. It hangs without wind, and the end always hangs a little
  /// more. Waves run along it, and it swings a little away and back. A stronger wind makes them larger and never faster: when
  /// the pace follows the wind, all the waves so far move with it, and the sock is thrown about each time the wind changes.
  private static func direction(_ along: Float, wind: Double, clock: Double) -> SIMD3<Float> {
    let share = share(wind)
    let lifted = min(1, share.squareRoot() * 1.08 - 0.16 * along * (1.4 - share))
    func wave(_ speed: Double, _ length: Float) -> Float { Float(sin(clock * speed - Double(along * length))) }
    let loose = 0.25 + share
    let angle = (1 - max(0.02, lifted)) * Float.pi / 2 + 0.16 * loose * along * wave(7.5, 5)
    let turn = turned + 0.12 * wave(1.3, 0.5) + 0.2 * loose * along * wave(6, 4)
    return [side(wind) * cos(angle) * cos(turn), -sin(angle), cos(angle) * sin(turn)]
  }

  /// All that is seen of it, with the furthest first.
  public static func faces(wind: Double, clock: Double) -> [Face] {
    var middle = mouth(wind)
    // Each ring is points around the middle, and which way out is there.
    let rings = (0...slices).map { index -> [(at: SIMD3<Float>, out: SIMD3<Float>)] in
      let along = Float(index) / Float(slices)
      let ahead = direction(along, wind: wind, clock: clock)
      // Across the plane that it hangs and swings in, so that the cloth is never turned inside out.
      let across = SIMD3<Float>(-side(wind) * sin(turned), 0, cos(turned))
      let level = (across - ahead * across.dot(ahead)).normalized
      let over = level.cross(ahead).normalized
      let wide = radius.mouth + (radius.end - radius.mouth) * along
      let ring = (0...sides).map { number in
        let angle = Float(number) / Float(sides) * 2 * .pi
        let out = level * Float(cos(angle)) + over * Float(sin(angle))
        return (middle + out * wide, out)
      }
      middle += ahead * length / Float(slices)
      return ring
    }
    // The eye is a little in front of the window.
    let eye = SIMD3<Float>(0, 0, -5)
    func seen(_ at: SIMD3<Float>) -> SIMD2<Float> { SIMD2(at.x, at.y) * (5 / (5 + at.z)) }
    let light = SIMD3<Float>(-0.35, 0.8, -0.6).normalized
    var all: [(isInside: Bool, depth: Float, face: Face)] = []
    for index in 0..<slices {
      let paint: SIMD3<Float> = (index * stripes / slices).isMultiple(of: 2) ? [0.33, 0.23, 0.36] : [0.97, 0.94, 0.89]
      for number in 0..<sides {
        let corners = [rings[index][number], rings[index + 1][number], rings[index + 1][number + 1], rings[index][number + 1]]
        let at = corners.reduce(SIMD3<Float>.zero) { $0 + $1.at } / 4
        let out = corners.reduce(SIMD3<Float>.zero) { $0 + $1.out }.normalized
        // Through the mouth the inside is seen, which is in the shade.
        let isInside = out.dot(eye - at) < 0
        let shade: Float = isInside ? 0.42 : 0.6 + 0.4 * max(0, out.dot(light))
        all.append((isInside, at.z, Face(points: corners.map { seen($0.at) }, colour: paint * shade)))
      }
    }
    return all.sorted { $0.isInside == $1.isInside ? $0.depth > $1.depth : $0.isInside }.map(\.face)
  }
}
