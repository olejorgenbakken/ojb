import Driving
import Foundation
import Shapes

/// Snow that the sled throws up: behind the skis, in bends and when it lands. Also its tracks, and the
/// shadow that shows where it will land.
public struct Spray: Part {
  public let meshes: [Mesh]

  public init(track: Track, path: Path) {
    meshes = []
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    []
  }
}
