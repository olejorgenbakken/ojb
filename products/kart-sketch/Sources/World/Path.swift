import Driving
import Foundation
import Shapes

/// Where the track goes in the world. The mountain is flat here, and the sky is tilted instead: see
/// `Frame.worldUp`. Everything on it is placed by how far along the track it is (`z`), how far to the
/// right of its middle (`x`) and how high (`y`).
public struct Path: Sendable {
  private static let start = -100.0
  private var points: [SIMD2<Float>] = []
  private var headings: [Float] = []

  public init(_ track: Track) {
    var point = SIMD2<Float>(0, Float(Self.start))
    var heading: Float = 0
    for z in stride(from: Self.start, to: track.length + 600, by: 1) {
      points.append(point)
      headings.append(heading)
      heading += Float(track.curvature(at: z + 0.5))
      point += [sin(heading), cos(heading)]
    }
  }

  private func at(_ z: Double) -> (index: Int, share: Float) {
    let from = max(0, min(Double(points.count) - 1.001, z - Self.start))
    return (Int(from), Float(from - from.rounded(.down)))
  }

  /// Radians to the right of where the track started.
  public func heading(at z: Double) -> Float {
    let (index, share) = at(z)
    return headings[index] + (headings[min(index + 1, headings.count - 1)] - headings[index]) * share
  }

  public func place(_ onTrack: SIMD3<Double>) -> SIMD3<Float> {
    let (index, share) = at(onTrack.z)
    let middle = points[index] + (points[min(index + 1, points.count - 1)] - points[index]) * share
    let heading = heading(at: onTrack.z)
    let x = Float(onTrack.x)
    return [middle.x + cos(heading) * x, Float(onTrack.y), middle.y - sin(heading) * x]
  }

  /// Stands on the track, turned as the track is there.
  public func transform(
    at onTrack: SIMD3<Double>, turn: Float = 0, pitch: Float = 0, roll: Float = 0,
    scale: SIMD3<Float> = .one
  ) -> Transform {
    Transform(
      at: place(onTrack), turn: heading(at: onTrack.z) + turn, pitch: pitch, roll: roll, scale: scale)
  }
}
