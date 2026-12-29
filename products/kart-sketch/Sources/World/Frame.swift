import Driving
import Foundation
import Shapes
import Sky

/// One drawing of a mesh. 96 bytes, laid out as `Instance` in the shader of the app.
public struct Instance: Equatable, Sendable {
  public var transform: Transform
  /// For what is painted with `Paint.copy`. The rest of the mesh has its own.
  public var paint: Paint
  /// How much it shines by itself, how much lighter or darker its paint is, and 1 when it casts a shadow.
  public var look: SIMD4<Float>

  /// `glow` is how much it keeps the colour it has in full daylight, from 0 to 1. `value` goes from -1,
  /// all in shade, to 1.
  public init(
    _ transform: Transform, paint: Paint = .snow, glow: Float = 0, value: Float = 0,
    castsShadow: Bool = true
  ) {
    self.transform = transform
    self.paint = paint
    look = [glow, value, castsShadow ? 1 : 0, 0]
  }
}

/// A light in the world. It has a soft glow around it, and it lights what is close to it. What it hangs
/// in is drawn by a mesh. 32 bytes, laid out as two `float4` in Metal.
public struct Lamp: Equatable, Sendable {
  /// Its middle, and the radius of what shines.
  public var place: SIMD4<Float>
  /// Its colour times how strong it is, and how far away it lights something.
  public var light: SIMD4<Float>

  public init(
    at place: SIMD3<Float>, size: Float, reach: Float = 3, colour: UInt32 = 0xFFD23F, strength: Float = 1
  ) {
    self.place = SIMD4(place, size)
    light = SIMD4(linear(colour) * strength, reach)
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
  /// What shines now. The nearest ones are drawn.
  func lamps(at moment: Moment) -> [Lamp]
}

extension Part {
  public func lamps(at moment: Moment) -> [Lamp] { [] }
}

/// Everything there is to draw. Both the app and `Preview` draw this and nothing else.
public struct Frame: Sendable {
  public var camera: Camera
  public var light: Light
  /// Towards the sun, on the tilted mountain.
  public var sun: SIMD3<Float>
  /// Towards what lights the mountain: the sun, but never so low that a floor is only shadows, or the moon.
  public var shine: SIMD3<Float>
  /// The mountain is drawn flat, and the sky is tilted instead. This is what is really up.
  public var worldUp: SIMD3<Float>
  public var clock: Float
  /// What the weather does to the view: how thick the haze is, from 0 to 1.
  public var haze: Float
  /// The nearest first. All of them glow, and the first `lit` also light what is around them.
  public var lamps: [Lamp]
  public static let mostLamps = 64
  public static let lit = 12
  public var batches: [Batch]
}

/// The whole world for one track.
public struct World: Sendable {
  /// How steep the mountain is, in radians.
  public static let slope: Float = 0.2

  public let meshes: [Mesh]
  private let length: Double
  private let path: Path
  private var parts: [any Part]
  /// Where the meshes of each part begin.
  private let firstMesh: [Int]
  private var camera = Camera()
  private var clock = 0.0
  /// For Reduce Motion: no tilt, jolts or idle movement. What must be seen is the same.
  public var isCalm = false

  public init(track: Track) {
    path = Path(track)
    length = track.length
    let kinds: [any Part.Type] = [
      Terrain.self, Contraption.self, Nature.self, Avalanche.self, Spray.self, Weather.self,
    ]
    parts = []
    var meshes: [Mesh] = []
    var firstMesh: [Int] = []
    for kind in kinds {
      let part = kind.init(track: track, path: path)
      firstMesh.append(meshes.count)
      meshes += part.meshes.map { mesh in
        var mesh = mesh
        mesh.name = "\(kind).\(mesh.name)"
        return mesh
      }
      parts.append(part)
    }
    self.meshes = meshes
    self.firstMesh = firstMesh
  }

  /// `shape` is the width of the view divided by its height.
  public mutating func frame(_ game: Game, step: Double, sun: Sun, shape: Float) -> Frame {
    clock += step
    camera.isLively = !isCalm
    camera.follow(game, on: path, step: step, shape: shape)
    let light = Light(sun, in: Region.shares(at: game.sled.z, of: length))
    let moment = Moment(
      game: game, path: path, clock: clock, step: step, camera: camera, dark: light.dark, isCalm: isCalm)
    var batches: [Batch] = []
    var lamps: [Lamp] = []
    for index in parts.indices {
      for var batch in parts[index].batches(at: moment) where !batch.instances.isEmpty {
        batch.mesh += firstMesh[index]
        batches.append(batch)
      }
      lamps += parts[index].lamps(at: moment)
    }
    func away(_ lamp: Lamp) -> Float { (lamp.place.xyz - camera.eye).length }
    let seen = lamps.filter { ($0.place.xyz - camera.eye).dot(camera.forward) > -$0.light.w }
      .sorted { away($0) < away($1) }
    return Frame(
      camera: camera, light: light, sun: Self.onSlope(sun), shine: shine(sun),
      worldUp: [0, cos(Self.slope), -sin(Self.slope)], clock: Float(clock),
      haze: Weather.haze(at: moment), lamps: Array(seen.prefix(Frame.mostLamps)), batches: batches)
  }

  private func shine(_ sun: Sun) -> SIMD3<Float> {
    guard sun.altitude > -2.5 else {
      // Higher than it is drawn, and a little to the side, so that what it lights has a form.
      let goal = path.place([0, 0, length])
      let turn = atan2(goal.x, goal.z) + 0.4
      return SIMD3(sin(turn), 0.8, cos(turn)).normalized
    }
    var way = Self.onSlope(sun)
    way.y = max(way.y, 0.34)
    return way.normalized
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
