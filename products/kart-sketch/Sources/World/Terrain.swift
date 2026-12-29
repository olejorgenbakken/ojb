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
  /// The lit knobs where a floor begins.
  private var knobs: [(place: SIMD3<Float>, z: Double)] = []
  private let peaks = Peaks()
  private let firstPeak: Int
  private let ahead: Float
  private let length: Double

  public init(track: Track, path: Path) {
    var made: [(mesh: Mesh, start: Double, end: Double, material: Material)] = []
    for (index, floor) in track.floors.enumerated() {
      let before = track.floors[..<index].filter { $0.end <= floor.start }.map(\.end).max()
      let ledge = Ledge(floor, track: track, path: path, hasPoles: before.map { $0 < floor.start } ?? false)
      made += [
        (ledge.snow, floor.start, floor.end, .track), (ledge.signs, floor.start, floor.end, .sign),
        (ledge.polished, floor.start, floor.end, .polished), (ledge.rock, floor.start, floor.end, .rock),
      ]
      knobs += ledge.knobs.map { ($0, floor.start) }
    }
    for piece in Ground(track: track, path: path).pieces() {
      let end = piece.start + Ground.pieceLength
      made += [(piece.rock, piece.start, end, .ground), (piece.snow, piece.start, end, .snow)]
    }
    for piece in made where piece.mesh.triangles > 0 {
      pieces.append(Piece(mesh: meshes.count, start: piece.start, end: piece.end, material: piece.material))
      var mesh = piece.mesh
      mesh.name = "\(piece.material)"
      meshes.append(mesh)
    }
    firstPeak = meshes.count
    meshes += peaks.meshes
    ahead = path.heading(at: track.length)
    length = track.length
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
          instances: peaks.instances(
            of: mesh - firstPeak, around: moment.camera, ahead: ahead,
            paint: Palette(at: sled, of: length).far, dark: moment.dark))
      }
  }

  /// A small light on the snow at every landing. In daylight there is only a little of its glow.
  public func lamps(at moment: Moment) -> [Lamp] {
    knobs.filter { moment.isNear($0.z, behind: 6, ahead: 180) }.map {
      Lamp(at: $0.place, size: Ledge.knob, reach: 3.5, strength: 0.3 + 0.7 * moment.dark)
    }
  }

  /// In the dark the edges shine the most. They go from the darkest to the lightest at once, since halfway
  /// they are as dark as the snow.
  private static func instance(of material: Material, dark: Float) -> Instance {
    // With a low sun the hills would put all of the track in shade, and the edges have to be found.
    guard material == .sign else {
      return Instance(Transform(), castsShadow: material == .rock)
    }
    let isNight = dark > 0.55
    return Instance(
      Transform(), paint: isNight ? .nightHem : .indigo, glow: isNight ? smooth((dark - 0.55) * 5) : 0)
  }
}
