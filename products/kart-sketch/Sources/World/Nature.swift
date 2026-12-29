import Driving
import Foundation
import Shapes

/// What stands on the mountain: trees, rocks, huts, and the flags that show the wind.
public struct Nature: Part {
  public let meshes: [Mesh]

  public init(track: Track, path: Path) {
    meshes = []
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    []
  }
}
