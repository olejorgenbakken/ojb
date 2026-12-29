import Driving
import Foundation
import Shapes

/// The avalanche behind the sled: a heap of lumps that roll over each other, jump the gaps, and keep
/// what they have taken.
///
/// It is mostly behind the camera, so it is known by what runs ahead of it. Powder overtakes along both
/// sides from 20 metres, small lumps bounce past from 12, and from 9 two hands of snow run after the sled
/// and slap down beside it.
public struct Avalanche: Part {
  public private(set) var meshes: [Mesh]
  private static let lump = 0
  private static let pebble = 1
  /// Something from a hut, something from the forest, and something from the sled.
  private static let loot = 2...4
  private static let hand = 5

  /// Where the front is drawn. The avalanche in the game is moved back at once when it takes a part,
  /// and this one draws back.
  private var front: Double?

  public init(track: Track, path: Path) {
    var door = Mesh.roundedBox(size: [0.9, 1.9, 0.16], radius: 0.07, steps: 1)
    door.add(.ball(sides: 8), at: Transform(at: [0.28, 0, 0.12], scale: [0.2, 0.2, 0.2]))
    var tree = Mesh.turned([[0.14, -1.2], [0.12, 0]], sides: 8)
    for (height, width) in [(Float(-0.3), Float(0.75)), (0.35, 0.55), (0.9, 0.35)] {
      tree.add(.ball(sides: 10), at: Transform(at: [0, height, 0], scale: [width * 2, 0.9, width * 2]))
    }
    let bucket = Mesh.turned(
      [[0, -0.35], [0.3, -0.35], [0.3, -0.35], [0.42, 0.35], [0.42, 0.35], [0.3, 0.35], [0, -0.2]])
    // The palm down, and three thick fingers that are spread and bent to grab.
    let lump = Self.powder()
    var hand = Mesh()
    hand.add(lump, at: Transform(at: [0, 0.32, -0.1], scale: [1, 0.6, 1]))
    for finger in -1...1 {
      let way = Transform(at: [Float(finger) * 0.3, 0, 0.2], turn: Float(finger) * 0.35)
      for (y, z, size) in [(Float(0.4), Float(0.12), Float(0.48)), (0.32, 0.34, 0.44), (0.16, 0.5, 0.36)] {
        hand.add(.ball(sides: 10), at: way * Transform(at: [0, y, z], scale: [size, size, size]))
      }
    }
    meshes = [
      lump.painted(.snow, .snow), Mesh.ball(sides: 8).painted(.snow, .snow, strokes: .zero),
      door.painted(.skiWood, .wood), tree.painted(Palette(at: track.length, of: track.length).tree, .leaves),
      bucket.painted(.copper, .metal), hand.painted(.snow, .snow, strokes: .zero).baked(reach: 0.3, depth: 0.5),
    ]
    for (index, name) in ["lump", "pebble", "door", "tree", "bucket", "hand"].enumerated() {
      meshes[index].name = name
    }
  }

  /// A lump of powder one metre wide: round hills with narrow valleys between them, as on a cloud.
  private static func powder() -> Mesh {
    let hills = (0..<14).map { index -> SIMD3<Float> in
      // Spread evenly over a ball by the golden angle, and each moved a little so that no pattern shows.
      let height = 1 - (Float(index) + 0.3 + 0.4 * Float(Weather.scatter(index, 14))) / 7
      let out = (1 - height * height).squareRoot()
      let angle = Float(index) * 2.4 + 0.5 * Float(Weather.scatter(index, 15))
      return [out * cos(angle), height, out * sin(angle)]
    }
    func surface(_ way: SIMD3<Float>) -> SIMD3<Float> {
      let nearest = hills.map { (way - $0).length }.min() ?? 0
      return way * (0.53 - 0.27 * nearest * nearest)
    }
    var mesh = Mesh.roundedBox(radius: 0.5, steps: 3)
    for index in mesh.vertices.indices {
      let way = mesh.vertices[index].normal
      let side = way.cross(abs(way.y) < 0.9 ? [0, 1, 0] : [1, 0, 0]).normalized * 0.06
      let up = side.cross(way)
      let along = surface((way + side).normalized) - surface((way - side).normalized)
      let across = surface((way + up).normalized) - surface((way - up).normalized)
      let normal = along.cross(across).normalized
      mesh.vertices[index] = Vertex(surface(way), normal.dot(way) < 0 ? normal * -1 : normal)
    }
    return mesh
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    let game = moment.game
    // Never past the sled, also when the sled has fallen and the avalanche waits for it.
    let shown = min(
      game.sled.z - 1.5, max(game.avalanche, (front ?? game.avalanche) - 20 * moment.step))
    front = shown
    let gap = game.sled.z - shown

    var all = meshes.map { _ in [Instance]() }
    func add(
      _ mesh: Int, _ at: SIMD3<Double>, size: Double, turn: Double = 0, pitch: Double = 0,
      roll: Double = 0, value: Float = 0, isMirrored: Bool = false
    ) {
      // Further behind, not even its shadow is seen.
      guard size > 0.02, moment.isNear(at.z, behind: 25) else { return }
      all[mesh].append(
        Instance(
          moment.path.transform(
            at: at, turn: Float(turn), pitch: Float(pitch.remainder(dividingBy: 2 * .pi)),
            roll: Float(roll), scale: SIMD3(isMirrored ? -1 : 1, 1, 1) * Float(size)),
          glow: 0.1 * moment.dark, value: value))
    }

    for index in 0..<36 {
      let row = Double(index / 9)
      let across = Double(index % 9 - 4) / 4 + (Weather.scatter(index, 1) - 0.5) * 0.2
      let side = abs(across)
      let radius = 0.8 + 1.3 * side + 0.45 * row + 0.4 * Weather.scatter(index, 2)
      let turned = beat(index, moment.clock)
      // Far behind it comes with its nose first. Near, the sides come first and close in.
      let ahead = side * side * (5 * Self.nearness(gap, from: 16, to: 6) - 3)
      let z = shown - radius - row * 2.2 + sin(turned) * radius * 0.4 + ahead
      var at = SIMD3(
        across * 11 + game.sled.x * 0.6 * (1 - min(1, side)),
        Self.ground(game.track, at: z) + radius * (0.3 + 0.4 * cos(turned)), z)
      at.y = min(at.y, Self.highest(at, radius, moment))
      add(
        Self.lump, at, size: radius * 2, turn: Double(index), pitch: turned,
        value: index % 3 == 0 ? -0.3 : 0)
    }

    // The hands take turns, one stroke for each beat of the music. Each is lifted while it comes forward,
    // slaps down beside the sled, and is dragged back.
    let reach = Self.nearness(gap, from: 9, to: 5)
    for side in [-1.0, 1] {
      let stroke = Weather.wrap(moment.clock / 1.4 + side / 4, 1)
      let isLifted = stroke < 0.45
      let forward = isLifted ? sin(stroke / 0.45 * .pi / 2) : 1 - (stroke - 0.45) / 0.55
      let lift = isLifted ? sin(stroke / 0.45 * .pi) : 0
      let size = 1.5 * reach
      let x = game.sled.x + side * (1.15 + size / 2)
      let z = shown + (gap - 1.6 + 2.4 * forward) * reach
      add(
        Self.hand, [x, Self.ground(game.track, at: z) + 0.9 * lift, z], size: size, turn: -0.2 * side,
        pitch: 0.25 - 0.9 * lift,
        // Snow in shade, since a white hand is not seen on white snow.
        value: -0.75, isMirrored: side > 0)
      for index in 1...4 {
        let share = Double(index) / 4
        let radius = size * (0.36 + 0.3 * share)
        let back = z - (z - shown) * share
        add(
          Self.lump,
          [
            x + side * (radius - size * 0.36),
            Self.ground(game.track, at: back) + 0.3 * radius + 0.9 * lift * (1 - share), back,
          ], size: radius * 2, turn: Double(index), pitch: beat(index, moment.clock))
      }
    }

    // Powder that overtakes on both sides: a thick tongue that ends in single lumps. It stays below the
    // floors, so that it never hides one.
    let overtaking = Self.nearness(gap, from: 20, to: 12)
    for index in 0..<30 {
      let side = index % 2 == 0 ? -1.0 : 1.0
      let along = Weather.wrap(Double(index) / 30 + moment.clock * 0.3, 1)
      let own = Weather.scatter(index, 3)
      let radius = (1.3 + 0.9 * own) * overtaking * min(1, 5 * along) * (1 - along).squareRoot()
      let z = game.sled.z - 6 + along * along * 12 + along * 14
      let turned = beat(index, moment.clock)
      let at = SIMD3(
        Self.edge(game.track, at: z, side: side) + side * (1 + radius + 0.8 * own),
        Self.ground(game.track, at: z) - radius * (0.8 - 0.3 * sin(turned)), z)
      add(Self.lump, at, size: radius * 2, turn: Double(index), pitch: turned)
      // The door and the tree always, and a bucket for each part it has torn off.
      let item = index / 5
      guard index % 5 == 0, item < 2 + 4 - game.parts else { continue }
      add(
        Self.loot.lowerBound + min(item, 2), at + [0, radius * 1.05, 0], size: min(1, radius),
        turn: Double(index) + sin(turned) * 0.3, pitch: 0.5 * sin(turned), roll: 0.5 * cos(turned))
    }

    let bouncing = Self.nearness(gap, from: 12, to: 8)
    for index in 0..<8 {
      let side = index % 2 == 0 ? -1.0 : 1.0
      let along = Weather.wrap(Weather.scatter(index, 4) + moment.clock * 0.6, 1)
      let size = (0.3 + 0.2 * Weather.scatter(index, 5)) * bouncing * min(1, 5 * (1 - along))
      let z = game.sled.z - 5 + along * 18
      let hop = abs(sin(moment.clock * 7 + Double(index)))
      // Along the edge, and outside the sled when that is there.
      let out = Self.edge(game.track, at: z, side: side) * side - 0.3 - 0.4 * Weather.scatter(index, 6)
      add(
        Self.pebble,
        [
          side * max(out, game.sled.x * side + 1.7),
          Self.ground(game.track, at: z) + size / 2 + hop * 0.7, z,
        ], size: size)
    }
    return all.enumerated().map { Batch(mesh: $0.offset, instances: $0.element) }
  }

  /// How far a lump has rolled, in radians. Each takes its own 0.6 to 1.1 seconds for a turn.
  private func beat(_ index: Int, _ clock: Double) -> Double {
    2 * .pi * (clock / (0.6 + 0.5 * Weather.scatter(index, 7)) + Weather.scatter(index, 8))
  }

  /// From 0 to 1 as the avalanche comes closer.
  private static func nearness(_ gap: Double, from: Double, to: Double) -> Double {
    max(0, min(1, (from - gap) / (from - to)))
  }

  /// How high the middle of a lump may be, to stay below the line from the camera to the sled.
  private static func highest(_ at: SIMD3<Double>, _ radius: Double, _ moment: Moment) -> Double {
    let game = moment.game
    let behind = game.sled.z - at.z - radius
    guard behind < 9, abs(at.x - game.sled.x) < radius + 2.5 else { return .infinity }
    let foot = max(game.sled.y, ground(game.track, at: game.sled.z))
    let sight = moment.camera.eye - moment.path.place(game.sled)
    let climb = (Double(moment.camera.eye.y) - foot) / Double(max(1, SIMD3(sight.x, 0, sight.z).length))
    return foot + max(0, behind) * max(0, climb) - radius
  }

  /// The height of the floor. Over a gap, the way a jump goes to the next one.
  private static func ground(_ track: Track, at z: Double) -> Double {
    guard let last = track.floors.last(where: { $0.start <= z }) else { return track.floors[0].top }
    guard z > last.end, let next = track.floors.first(where: { $0.start > z }) else { return last.top }
    let share = (z - last.end) / (next.start - last.end)
    return last.top + (next.top - last.top) * share + 3 * share * (1 - share)
  }

  /// The outermost side of all floors near a place.
  private static func edge(_ track: Track, at z: Double, side: Double) -> Double {
    let sides = track.floors.filter { $0.end > z - 12 && $0.start < z + 12 }
      .map { ($0.centre.x * side + $0.size.x / 2) }
    return side * (sides.max() ?? 4)
  }
}
