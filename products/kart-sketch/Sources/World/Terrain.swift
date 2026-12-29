import Driving
import Foundation
import Shapes

/// The floors the sled drives on, and the mountain around them.
public struct Terrain: Part {
  public private(set) var meshes: [Mesh] = []

  private enum Material {
    case track, sign, polished, rock, snow, ground
  }
  /// A mesh that is already in its place, and which part of the track it belongs to.
  private struct Piece {
    var mesh: Int
    var start: Double
    var end: Double
    var material: Material
  }
  private var pieces: [Piece] = []
  private let peaks = Peaks()
  private let firstPeak: Int
  private let ahead: Float

  public init(track: Track, path: Path) {
    var made: [(mesh: Mesh, start: Double, end: Double, material: Material)] = []
    for (index, floor) in track.floors.enumerated() {
      let before = track.floors[..<index].filter { $0.end <= floor.start }.map(\.end).max()
      let ledge = Ledge(floor, track: track, path: path, hasPoles: before.map { $0 < floor.start } ?? false)
      made += [
        (ledge.snow, floor.start, floor.end, .track), (ledge.signs, floor.start, floor.end, .sign),
        (ledge.polished, floor.start, floor.end, .polished), (ledge.rock, floor.start, floor.end, .rock),
      ]
    }
    for piece in Ground(track: track, path: path).pieces() {
      let end = piece.start + Ground.pieceLength
      made += [(piece.rock, piece.start, end, .ground), (piece.snow, piece.start, end, .snow)]
    }
    for piece in made where piece.mesh.triangles > 0 {
      pieces.append(Piece(mesh: meshes.count, start: piece.start, end: piece.end, material: piece.material))
      meshes.append(piece.mesh)
    }
    firstPeak = meshes.count
    meshes += peaks.meshes
    ahead = path.heading(at: track.length)
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    let sled = moment.game.sled.z
    let near = pieces.filter { $0.end > sled - 40 && $0.start < sled + Double(Camera.far) }.map { piece in
      Batch(mesh: piece.mesh, instances: [Self.instance(of: piece.material, dark: moment.dark)])
    }
    return near
      + (firstPeak..<meshes.count).map { mesh in
        Batch(
          mesh: mesh,
          instances: peaks.instances(of: mesh - firstPeak, around: moment.camera, ahead: ahead))
      }
  }

  /// In the dark, the signs shine the most and the way ahead a little, and the mountain not at all.
  /// The signs go from the darkest to the lightest at once, since halfway they are as grey as the snow.
  private static func instance(of material: Material, dark: Float) -> Instance {
    switch material {
    case .track: Instance(Transform(), grey: 0.9, glow: 0.05 * dark, snow: 1)
    case .sign: Instance(Transform(), grey: 0.18, glow: 0.38 * smooth((dark - 0.55) * 10))
    case .polished: Instance(Transform(), grey: 0.75, glow: 0.05 * dark, snow: 0.5)
    case .rock: Instance(Transform(), grey: 0.5)
    case .ground: Instance(Transform(), grey: 0.3)
    case .snow: Instance(Transform(), grey: 0.75, snow: 1)
    }
  }
}
