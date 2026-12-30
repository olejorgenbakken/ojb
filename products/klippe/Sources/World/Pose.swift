import Foundation
import Shapes

/// How the car stands on the front page and hangs in the air on the end page, and from where it is seen. Metres and degrees,
/// counted from the front of a ledge: to the right, up and along the road.
struct Pose: Sendable {
  var at: SIMD3<Float>
  var twist: Twist
  var eye: SIMD3<Float>
  var look: SIMD3<Float>
  /// Where on the screen `look` is, from the left and from the top, on a high screen and on a wide one.
  var high: SIMD2<Float>
  var wide: SIMD2<Float>
  /// In the picture that is shared, under the numbers.
  static let square: SIMD2<Float> = [0.52, 0.67]

  /// Nothing for the shots that are told by the car itself.
  init?(_ shot: Shot) {
    switch shot {
    case .driving, .workshop, .ledge, .fall, .preview: return nil
    case .edge:
      (at, twist) = ([0, -0.08, 0.5], Twist(tip: 13))
      (eye, look) = ([4.4, -1.7, 7.4], [0, 0.4, 0.2])
      (high, wide) = ([0.5, 0.515], [0.36, 0.6])
    case .leap:
      (at, twist) = ([0, 1.94, 2.6], Twist(tip: -14, lean: -7))
      (eye, look) = ([-3.4, -0.4, 9], [0, 2, 2.6])
      (high, wide) = ([0.5, 0.53], [0.55, 0.48])
    }
  }

  /// A little, for as long as it is seen: it rocks on the edge or hangs in the air.
  func moved(by clock: Double) -> Pose {
    var pose = self
    func wave(_ size: Float, _ pace: Double) -> Float { size * Float(sin(clock * pace)) }
    pose.twist.tip += wave(1.2, 1.1)
    if at.y > 0 {
      pose.at.y += wave(0.12, 0.8)
      pose.twist.lean += wave(2, 0.6)
    }
    return pose
  }

  /// Half the width and height of the view. The car is as large as the shorter side has room for.
  static func half(_ shape: Float) -> SIMD2<Float> { max(0.2655 / shape, 0.38) * [shape, 1] }

  /// What is seen when the car hangs in the last fall, and when it stands on the ledge under the tracks to choose from.
  static func fall(_ shape: Float) -> Aim {
    Aim(yaw: 24, pitch: 74, away: 9.6, at: shape < 1 ? [0.5, 0.455] : shape > 1 ? [0.48, 0.49] : [0.52, 0.62], half: half(shape).y, roll: -16)
  }
  static func ledge(_ shape: Float) -> Aim { Aim(yaw: 0, pitch: 22, away: 11, at: [0.5, 0.7], half: 0.5774) }

  /// Over the car and under the logo. On the road they are lower, between the mountains.
  static let aurora: Float = 0.64
}
