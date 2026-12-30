import Driving
import Foundation
import Shapes

/// How the car stands on the front page and hangs in the air on the end page, and from where it is seen. Metres and degrees,
/// counted from the end of a platform: to the right, up and along the road.
struct Pose: Sendable {
  var at: SIMD3<Float>
  /// The nose down, to the right, and over to the left.
  var tip: Float
  var turn: Float = 0
  var lean: Float = 0
  var eye: SIMD3<Float>
  var look: SIMD3<Float>
  /// How far the eye itself leans.
  var roll: Float = 0
  /// Where on the screen `look` is, from the left and from the top, on a high screen and on a wide one.
  var high: SIMD2<Float>
  var wide: SIMD2<Float>
  /// In the picture that is shared, under the numbers.
  static let square: SIMD2<Float> = [0.52, 0.67]
  /// Parts that fall beside the car, each with where it is, how far it is tipped and how far it is turned.
  var lost: [(at: SIMD3<Float>, tip: Float, turn: Float)] = []

  /// Nothing for the shots where the car is on the track or in the workshop.
  init?(_ shot: Shot) {
    switch shot {
    case .driving, .workshop, .preview: return nil
    case .edge:
      (at, tip) = ([0, -0.08, 0.5], 13)
      (eye, look) = ([4.4, -1.7, 7.4], [0, 0.4, 0.2])
      (high, wide) = ([0.5, 0.515], [0.36, 0.6])
    case .leap:
      (at, tip, lean) = ([0, 1.94, 2.6], -14, -7)
      (eye, look) = ([-3.4, -0.4, 9], [0, 2, 2.6])
      (high, wide) = ([0.5, 0.53], [0.55, 0.48])
    case .fall:
      (at, tip, turn, lean) = ([0.6, -6.96, 2.2], 38, 172, 22)
      (eye, look, roll) = ([1.6, 6, 1.4], [0.6, -7, 2.4], 175)
      (high, wide) = ([0.5, 0.49], [0.48, 0.49])
      lost = [([-1.2, -3.6, 1], 30, 40), ([2.4, -5, 2.6], 70, 10), ([0.9, -3.4, 3.6], 10, 80)]
    }
  }

  /// Over the car and under the logo. On the road they are lower, between the mountains.
  var aurora: Float { 0.64 }

  var looksBack: Bool { eye.z > look.z }

  /// All of it further up where the ground is near, so that the car is still in the air. What is given is how far down the
  /// ground is.
  func above(_ depth: Double) -> Pose {
    var pose = self
    let lift: SIMD3<Float> = [0, max(0, -at.y + 4 - Float(depth)), 0]
    (pose.at, pose.eye, pose.look) = (at + lift, eye + lift, look + lift)
    for index in lost.indices { pose.lost[index].at += lift }
    return pose
  }

  /// A little, for as long as it is seen: it rocks on the edge, hangs in the air or tumbles.
  func moved(by clock: Double) -> Pose {
    var pose = self
    func wave(_ size: Float, _ pace: Double) -> Float { size * Float(sin(clock * pace)) }
    if lost.isEmpty {
      pose.tip += wave(1.2, 1.1)
      if at.y > 0 {
        pose.at.y += wave(0.12, 0.8)
        pose.lean += wave(2, 0.6)
      }
    } else {
      pose.turn += wave(4, 0.5)
      pose.lean += wave(5, 0.7)
      for index in lost.indices {
        pose.lost[index].tip += wave(12, 0.6 + 0.2 * Double(index))
        pose.lost[index].turn += wave(16, 0.5)
      }
    }
    return pose
  }

  /// Half the width and height of the view. The car is as large as the shorter side has room for.
  static func half(_ shape: Float) -> SIMD2<Float> { max(0.2655 / shape, 0.38) * [shape, 1] }
}

extension Box {
  /// The end of it: to the right, up, along the road, and where it is.
  func edge(on path: Path) -> Transform {
    let (end, before) = (path.place([centre.x, top, self.end]), path.place([centre.x, top, self.end - 1]))
    let along = (end - before).normalized
    let right = SIMD3<Float>(0, 1, 0).cross(along).normalized
    return Transform(SIMD4(right, 0), SIMD4(along.cross(right), 0), SIMD4(along, 0), SIMD4(end, 1))
  }
}
