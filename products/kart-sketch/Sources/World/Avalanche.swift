import Driving
import Foundation
import Shapes

/// The avalanche behind the sled.
public struct Avalanche: Part {
  public let meshes: [Mesh]

  public init(track: Track, path: Path) {
    meshes = [.ball()]
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    let floor = game.track.floors.last { $0.start <= game.avalanche } ?? game.track.floors[0]
    return [
      Batch(
        mesh: 0,
        instances: (-3...3).map { index in
          Instance(
            moment.path.transform(
              at: [Double(index) * 1.5, floor.top + 0.5, game.avalanche - 1], scale: [2, 2, 2]),
            grey: 0.95, glow: 0.12 * moment.dark, snow: 1)
        })
    ]
  }
}
