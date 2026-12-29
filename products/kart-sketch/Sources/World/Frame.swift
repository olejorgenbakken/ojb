import Driving
import Foundation
import Shapes
import Sky

/// One drawing of a mesh. 80 bytes, laid out as `float4x4` and `float4` in Metal.
public struct Instance: Equatable, Sendable {
  public var transform: Transform
  /// Grey from 0 to 1, light of its own, how much it is snow from 0 to 1 (soft and glittering), and 1
  /// when it casts a shadow.
  public var look: SIMD4<Float>

  public init(
    _ transform: Transform, grey: Float, glow: Float = 0, snow: Float = 0, castsShadow: Bool = true
  ) {
    self.transform = transform
    look = [grey, glow, snow, castsShadow ? 1 : 0]
  }
}

/// The same mesh, drawn many times at once.
public struct Batch: Sendable {
  /// An index in the meshes of the part, and after `World` in all of them.
  public var mesh: Int
  public var instances: [Instance]

  public init(mesh: Int, instances: [Instance]) {
    self.mesh = mesh
    self.instances = instances
  }
}

/// What a part of the world needs to know to draw itself now.
public struct Moment: Sendable {
  public var game: Game
  public var path: Path
  /// Seconds since the track began, and since the last frame.
  public var clock: Double
  public var step: Double
  public var camera: Camera
  /// From 0 in daylight to 1 at night. What the player must see shines by itself in the dark.
  public var dark: Float

  /// With Reduce Motion, what moves without a reason in the game stands still.
  public var isCalm = false

  /// The clock for such movement.
  var idle: Double { isCalm ? 0 : clock }

  /// Whether something at this place along the track can be seen.
  public func isNear(_ z: Double, behind: Double = 30, ahead: Double = 260) -> Bool {
    z > game.sled.z - behind && z < game.sled.z + ahead
  }
}

/// A part of the world: the terrain, the contraption, the trees. Its meshes are made once for each
/// track, and only the batches for each frame.
public protocol Part: Sendable {
  init(track: Track, path: Path)
  var meshes: [Mesh] { get }
  mutating func batches(at moment: Moment) -> [Batch]
}

/// Everything there is to draw. Both the app and `Preview` draw this and nothing else.
public struct Frame: Sendable {
  public var camera: Camera
  public var light: Light
  /// Towards the sun, on the tilted mountain.
  public var sun: SIMD3<Float>
  /// The mountain is drawn flat, and the sky is tilted instead. This is what is really up.
  public var worldUp: SIMD3<Float>
  public var clock: Float
  /// What the weather does to the view: how thick the haze is, from 0 to 1.
  public var haze: Float
  public var batches: [Batch]
}

/// The whole world for one track.
public struct World: Sendable {
  /// How steep the mountain is, in radians.
  public static let slope: Float = 0.2

  public let meshes: [Mesh]
  private var path: Path
  private var ways: Int
  private var parts: [any Part]
  private let firstMesh: [Int]
  private var camera = Camera()
  private var clock = 0.0
  /// For Reduce Motion: no tilt, jolts or idle movement. What must be seen is the same.
  public var isCalm = false

  public init(track: Track) {
    path = Path(track)
    ways = track.ways.count
    let kinds: [any Part.Type] = [Blocks.self]
    parts = []
    var meshes: [Mesh] = []
    var firstMesh: [Int] = []
    for kind in kinds {
      let part = kind.init(track: track, path: path)
      firstMesh.append(meshes.count)
      meshes += part.meshes
      parts.append(part)
    }
    self.meshes = meshes
    self.firstMesh = firstMesh
  }

  /// `shape` is the width of the view divided by its height.
  public mutating func frame(_ game: Game, step: Double, sun: Sun, shape: Float) -> Frame {
    // There is more of the track after a choice. What is seen already is the same, and so are the meshes.
    if ways != game.track.ways.count {
      ways = game.track.ways.count
      path = Path(game.track)
      parts = [Blocks(track: game.track, path: path)]
    }
    clock += step
    camera.isLively = !isCalm
    camera.follow(game, on: path, step: step, shape: shape)
    let moment = Moment(
      game: game, path: path, clock: clock, step: step, camera: camera,
      dark: Float(max(0, min(1, -sun.altitude / 5))), isCalm: isCalm)
    var batches: [Batch] = []
    for index in parts.indices {
      for var batch in parts[index].batches(at: moment) where !batch.instances.isEmpty {
        batch.mesh += firstMesh[index]
        batches.append(batch)
      }
    }
    return Frame(
      camera: camera, light: Light(altitude: sun.altitude), sun: Self.onSlope(sun),
      worldUp: [0, cos(Self.slope), -sin(Self.slope)], clock: Float(clock),
      haze: Blocks.haze(game), batches: batches)
  }

  /// The track starts to the south, so the sun rises on the left and is ahead at midday.
  private static func onSlope(_ sun: Sun) -> SIMD3<Float> {
    let altitude = Float(sun.altitude) * .pi / 180
    let azimuth = Float(sun.azimuth) * .pi / 180
    let level = SIMD3<Float>(
      -sin(azimuth) * cos(altitude), sin(altitude), -cos(azimuth) * cos(altitude))
    return [
      level.x, level.y * cos(slope) + level.z * sin(slope),
      level.z * cos(slope) - level.y * sin(slope),
    ]
  }
}
