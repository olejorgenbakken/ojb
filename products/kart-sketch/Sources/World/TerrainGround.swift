import Driving
import Foundation
import Shapes

/// The mountain that the floors stand on: a ravine right below them, a wall that rises on one side, and
/// a slope that falls to the valley on the other. They change sides slowly on the way down.
struct Ground: Sendable {
  private let path: Path
  /// Where the floors are and how high, evened out.
  private let tops: [SIMD2<Float>]
  private let length: Float
  /// Makes each track its own.
  private let shift: Float

  private static let falling: [SIMD2<Float>] = [
    [0, -21], [9, -20], [15, -15], [24, -13], [34, -19], [60, -42], [120, -88], [220, -150], [330, -190],
  ]
  private static let rising: [SIMD2<Float>] = [
    [0, -21], [9, -20], [15, -11], [24, -5], [40, 7], [70, 26], [115, 60], [150, 74],
    [190, 40], [250, -60], [330, -190],
  ]
  /// Closest together near the track, where they are seen best.
  private static let columns: [Double] = {
    let side = [
      2, 5, 7.5, 9.5, 11.5, 13.5, 15.5, 17.5, 20, 22.5, 25, 28, 31, 34.5, 38, 42, 47, 52, 58, 65, 73, 82, 93,
      106, 121, 138, 156, 175, 200, 230, 270, 330,
    ]
    return side.reversed().map { -$0 } + side
  }()
  private static let rowLength = pieceLength / 12
  private static let start = -95.0
  static let pieceLength = 40.0

  init(track: Track, path: Path) {
    self.path = path
    length = Float(track.length)
    shift = Float(track.length.truncatingRemainder(dividingBy: 1)) * 1000
    tops = track.floors.map { [Float($0.centre.z), Float($0.top)] }
  }

  /// The rock and the snow at a place on the track. The one that is highest is the one that is seen.
  func heights(x: Double, z: Double) -> (rock: Float, snow: Float) {
    let place = self.place(x: x, z: z)
    let world = SIMD2(place.x, place.z) + shift
    let out = Float(abs(x))
    let along = Float(z)
    var base: Float = 0
    for step in -2...2 { base += level(at: along + Float(step) * 12, on: tops) / 5 }

    // One side is high while the other is low, and in between both are level.
    let turn = sin(along / 85 + shift)
    let high = smooth(0.5 + (x > 0 ? turn : -turn) * 0.8)
    var ground = level(at: out, on: Self.falling) * (1 - high)
    ground += level(at: out, on: Self.rising) * high
    let free = smooth((out - 11) / 50)
    ground += (hills(world / 46) - 0.5) * 44 * free
    ground += (hills(world / 17) - 0.5) * 6 * free
    // The run begins on open snow.
    let open = smooth(-along / 25 + 0.2)
    let drifts = hills(world / 26) * 7 * smooth((out - 7) / 25)
    ground += (max(-1.2, ground * 0.6) + drifts - ground) * open
    // At the finish it falls away, and the whole valley is seen.
    ground -= 250 * smooth((along - length - 10) / 200)

    // Rock lies in steps, and the snow stays on them.
    let step: Float = 17
    let steps = ground / step + hills(world / 70) * 1.5
    let share = steps - steps.rounded(.down)
    let rock = ground + (smooth(share * 1.7 - 0.35) - share) * step * 0.9 * (1 - open)
    let bare = (1 - smooth((out - 12) / 9)) * (1 - open)
    let cover = 0.8 + (hills(world / 60) - 0.5) * 8 + out / 80 - bare * 9 + open * 5
    return (base + rock, base + ground + cover)
  }

  /// Far out, the bends are evened out, so that the inside of one does not fold.
  private func place(x: Double, z: Double) -> SIMD3<Float> {
    let bending = 38.0
    let near = path.place([max(-bending, min(bending, x)), 0, z])
    guard abs(x) > bending else { return near }
    var heading: Float = 0
    for step in -4...4 { heading += path.heading(at: z + Double(step) * 50) / 9 }
    return near + SIMD3(cos(heading), 0, -sin(heading)) * Float(x - (x > 0 ? bending : -bending))
  }

  /// Pieces along the track, each with its rock and its snow.
  func pieces() -> [(start: Double, rock: Mesh, snow: Mesh)] {
    var rocks: [[SIMD3<Float>]] = []
    var snows: [[SIMD3<Float>]] = []
    for z in stride(from: Self.start, through: Double(length) + 400, by: Self.rowLength) {
      var (rock, snow): ([SIMD3<Float>], [SIMD3<Float>]) = ([], [])
      for x in Self.columns {
        let place = place(x: x, z: z)
        let heights = heights(x: x, z: z)
        rock.append([place.x, heights.rock, place.z])
        snow.append([place.x, heights.snow, place.z])
      }
      rocks.append(rock)
      snows.append(snow)
    }
    let cover = zip(rocks.joined(), snows.joined()).map { $1.y - $0.y }
    let (rock, snow) = (Surface(rocks), Surface(snows))
    let palettes = rocks.indices.map {
      Palette(at: Self.start + Double($0) * Self.rowLength, of: Double(length))
    }
    let rows = Int((Self.pieceLength / Self.rowLength).rounded())
    return stride(from: 0, to: rocks.count - 1, by: rows).map { first in
      let range = first..<min(first + rows, rocks.count - 1)
      return (
        Self.start + Double(first) * Self.rowLength,
        rock.mesh(rows: range, isHidden: { cover[$0] > 0 }) { row, _, vertex in
          (vertex.paint, vertex.material) = (palettes[row].rock, .blanket)
          vertex.uv = [(vertex.position.x + vertex.position.z) / 13, vertex.position.y / 5]
        },
        snow.mesh(rows: range, isHidden: { cover[$0] < 0 }) { row, _, vertex in
          (vertex.paint, vertex.material) = (.snow, .snow)
          vertex.uv = [vertex.position.x, vertex.position.z] / 14
        }
      )
    }
  }
}
