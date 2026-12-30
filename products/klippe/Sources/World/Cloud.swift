import Driving
import Foundation
import Shapes

/// The cloud that a car falls through on its way to another place. It is made of lumps that go up past the car, right behind it, and
/// for a moment they are all that is seen around it. The place is another one when they are gone.
struct Cloud: Sendable {
  var since = 0.0
  /// How far behind the car most of it is, how far in front the rest is, and how large the car is.
  private static let (behind, front, car): (Float, Float, Float) = (4, 4, 1.8)
  /// How many views it goes up in a second.
  private static let pace: Float = 4.2
  /// How high it is, in views, and seconds until nothing else is seen, and until all of it is gone.
  private static let high: Float = 1.5
  static let (covers, lasts) = (0.29, 0.66)
  private static let begins = 0.02

  /// Where the lower and the upper end of it are, in views from the middle of the one that is seen.
  private var ends: ClosedRange<Float> {
    let top = -0.5 + Self.pace * Float(max(0, since - Self.begins))
    return (top - Self.high)...top
  }

  /// `middle` is that of the car. Most are behind it. Those in front hide what is near, and leave room for the car.
  func lumps(before camera: Camera, around middle: SIMD3<Float>, dark: Float) -> [Instance] {
    let away = (middle - camera.eye).dot(camera.forward)
    let near = max(2.5, away - Self.front)
    return layer(camera, away: away + Self.behind, dark: dark) + layer(camera, away: near, room: (middle, Self.car * near / away), dark: dark)
  }

  private func layer(_ camera: Camera, away: Float, room: (around: SIMD3<Float>, wide: Float)? = nil, dark: Float) -> [Instance] {
    let view = camera.half * 2 * away
    let size = min(view.x, view.y) * 0.24
    let (columns, rows) = (Int((view.x / size).rounded(.up)) + 2, Int((view.y * Self.high / size).rounded(.up)))
    let middle = camera.eye + camera.forward * away
    // Where the car is seen, that far from the eye.
    let car = room.map { room -> SIMD2<Float> in
      let to = room.around - camera.eye
      return SIMD2(to.dot(camera.right), to.dot(camera.up)) * away / to.dot(camera.forward)
    }
    var random = SeededRandom(state: room == nil ? 7 : 8)
    var lumps: [Instance] = []
    for row in 0..<rows {
      for column in 0..<columns {
        func some(_ range: ClosedRange<Float>) -> Float { .random(in: range, using: &random) }
        let x = (Float(column) - Float(columns - 1) / 2 + some(-0.15...0.15)) * size
        let y = ends.lowerBound * view.y + (Float(row) + 0.5 + some(-0.15...0.15)) * size
        let (wide, deep, shade) = (size * some(2...2.5), some(0...0.4) * size, some(0.92...1))
        let turned = Transform(turn: some(0...6), pitch: some(-0.5...0.5), scale: SIMD3(repeating: wide))
        guard abs(y) < (view.y + wide) / 2 else { continue }
        if let car, let room {
          // The car is as long as it is seen from above, and low from the side, where it stands on something that must be hidden.
          let to = (SIMD2(x, y) - car) * [1, 2 - abs(camera.forward.y)]
          if (to * to).sum().squareRoot() < room.wide + wide / 2 { continue }
        }
        let place = Transform(at: middle + camera.forward * deep + camera.right * x + camera.up * y)
        lumps.append(Instance(place * turned, grey: 1, glow: 0.25 * dark, colour: Self.colour * shade, castsShadow: false))
      }
    }
    return lumps
  }

  private static let colour: SIMD3<Float> = [0.8, 0.83, 0.88]
}
