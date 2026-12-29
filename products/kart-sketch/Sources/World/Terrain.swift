import Driving
import Foundation
import Shapes

/// The floors the sled drives on, and the mountain around them.
public struct Terrain: Part {
  public let meshes: [Mesh]

  public init(track: Track, path: Path) {
    var mesh = Mesh()
    for floor in track.floors {
      let pieces = max(1, Int(floor.size.z / 4))
      let length = floor.size.z / Double(pieces)
      let box = Mesh.roundedBox(
        size: [Float(floor.size.x), 7, Float(length) + 0.2], radius: 0.05, steps: 1)
      for piece in 0..<pieces {
        let z = floor.start + (Double(piece) + 0.5) * length
        mesh.add(box, at: path.transform(at: [floor.centre.x, floor.top - 3.5, z]))
      }
    }
    meshes = [mesh]
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    [Batch(mesh: 0, instances: [Instance(Transform(), grey: 0.88, snow: 1)])]
  }
}
