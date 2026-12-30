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
  private var heights: [Float] = []
  private let track: Track
  var biome: Biome { track.biome }

  public init(_ track: Track) {
    var point = SIMD2<Float>(0, Float(Self.start))
    var heading: Float = 0
    var height: Float = 0
    self.track = track
    for z in stride(from: Self.start, to: track.length + 600, by: 1) {
      points.append(point)
      headings.append(heading)
      heights.append(height)
      height -= Float(track.steepness(at: z + 0.5))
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

  /// How far the road has gone down in its slopes. What the rules call high or low is from here.
  public func height(at z: Double) -> Float {
    let (index, share) = at(z)
    return heights[index] + (heights[min(index + 1, heights.count - 1)] - heights[index]) * share
  }

  public func place(_ onTrack: SIMD3<Double>) -> SIMD3<Float> {
    let (index, share) = at(onTrack.z)
    let middle = points[index] + (points[min(index + 1, points.count - 1)] - points[index]) * share
    let heading = heading(at: onTrack.z)
    let x = Float(onTrack.x)
    return [middle.x + cos(heading) * x, Float(onTrack.y) + height(at: onTrack.z), middle.y - sin(heading) * x]
  }

  /// Stands on the track, turned as the track is there.
  public func transform(
    at onTrack: SIMD3<Double>, turn: Float = 0, pitch: Float = 0, roll: Float = 0,
    scale: SIMD3<Float> = .one
  ) -> Transform {
    let heading = heading(at: onTrack.z)
    var whole = Transform(at: place(onTrack), turn: heading + turn, pitch: pitch, roll: roll, scale: scale)
    // In a slope what is further ahead is lower, and what is upright still is.
    let down = Float(track.steepness(at: onTrack.z))
    if down > 0 {
      func lowered(_ side: SIMD4<Float>) -> SIMD4<Float> {
        side - [0, down * (side.x * sin(heading) + side.z * cos(heading)), 0, 0]
      }
      (whole.x, whole.y, whole.z) = (lowered(whole.x), lowered(whole.y), lowered(whole.z))
    }
    return whole
  }
}
