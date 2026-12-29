import Driving
import Foundation
import Shapes

/// Snow in the air, clouds, and how thick the haze is.
public struct Weather: Part {
  public let meshes: [Mesh]

  public init(track: Track, path: Path) {
    meshes = []
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    []
  }

  static func haze(at moment: Moment) -> Float { 0.2 }
}
