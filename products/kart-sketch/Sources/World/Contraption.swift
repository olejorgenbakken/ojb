import Driving
import Foundation
import Shapes

/// What the player rides: a bathtub on skis, without what has been lost.
public struct Contraption: Part {
  public let meshes: [Mesh]

  public init(track: Track, path: Path) {
    meshes = [.roundedBox(size: [1.2, 0.7, 1.8], radius: 0.25)]
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    let at = moment.game.sled + [0, 0.55, 0]
    return [
      Batch(
        mesh: 0,
        instances: [Instance(moment.path.transform(at: at), grey: 0.05, glow: 0.5 * moment.dark)])
    ]
  }
}
