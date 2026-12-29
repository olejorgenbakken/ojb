import Driving
import Foundation
import Shapes

/// A sign for each of the two ways ahead, on the rock between them. A square one is a modifier and a round
/// one a consumable, a dark one is a loss, and the bars under it are its rarity, from one to four. A grey
/// one without bars is only what the road is like that way.
struct Signs {
  /// One for each change and each route.
  let meshes: [Mesh]
  private static let routes = Change.allCases.count

  init() {
    meshes =
      Change.allCases.map { Self.picture(Self.drawing(of: $0)) }
      + Driving.Route.allCases.map { Self.picture(Self.drawing(of: $0)) }
  }

  /// Metres before the signs where they begin to rise out of the rock, and where all of them is there.
  private static let seen = (from: 80.0, to: 62.0)
  private static let size: Float = 3.4
  /// The rock they stand on: half its width, how far below the road, and from where to where after the
  /// ways begin.
  static let rock = (half: 3.8, down: 0.6, from: 1.0, to: 6.0)

  /// What to draw: boxes and cylinders of one metre, and pictures.
  struct Drawn {
    var boxes: [Instance] = []
    var cylinders: [Instance] = []
    var pictures: [Batch] = []
  }

  func drawn(_ game: Game, path: Path, isCalm: Bool) -> Drawn {
    var drawn = Drawn()
    guard let fork = game.track.nextFork else { return drawn }
    let floor = game.track.floors[fork.leftFloor]
    let z = floor.start + 3
    let away = z - game.sled.z
    guard away < Self.seen.from else { return drawn }
    let share = isCalm ? 1 : min(1, (Self.seen.from - away) / (Self.seen.from - Self.seen.to))
    // Out of the rock, slower at the end.
    let base = floor.top - Self.rock.down - 7 * (1 - share) * (1 - share)
    for (way, x) in [(fork.left, -1.9), (fork.right, 1.9)] {
      func place(_ up: Double, _ near: Double, _ scale: SIMD3<Float>, isUpright: Bool = false) -> Transform {
        path.transform(at: [x, base + up, z - near], pitch: isUpright ? -.pi / 2 : 0, scale: scale)
      }
      // Some light of its own, or it could not be read with the sun behind it.
      func painted(_ place: Transform, _ grey: Float) -> Instance {
        Instance(place, grey: grey * 0.6, glow: grey * 0.4)
      }
      let middle = 4.7
      let isLoss = way.change?.isLoss ?? false
      let board: Float = way.change == nil ? 0.4 : isLoss ? 0.05 : 0.95
      let picture: Float = way.change == nil || isLoss ? 0.98 : 0.04
      drawn.boxes.append(Instance(place(middle / 2 - 0.5, -0.15, [0.3, Float(middle) + 1, 0.2]), grey: 0.2))
      let across = Self.size
      if way.change?.kind == .consumable {
        drawn.cylinders.append(painted(place(middle, 0, [across, 0.16, across], isUpright: true), board))
      } else {
        drawn.boxes.append(painted(place(middle, 0, [across, across, 0.16]), board))
      }
      let index = way.change.map { Change.allCases.firstIndex(of: $0)! }
        ?? Self.routes + Driving.Route.allCases.firstIndex(of: way.route)!
      drawn.pictures.append(
        Batch(
          mesh: index,
          instances: [painted(place(middle, 0.1, [across, 1, across], isUpright: true), picture)]))
      for bar in 0..<(way.change?.rarity.rawValue ?? 0) {
        let up = middle - Double(across) / 2 - 0.3 - Double(bar) * 0.42
        drawn.boxes.append(painted(place(up, 0, [2, 0.24, 0.16]), 0.95))
      }
    }
    return drawn
  }

  /// Flat, facing up: each piece is (left, near, width, length).
  private static func sheet(_ pieces: [(Float, Float, Float, Float)]) -> Mesh {
    var mesh = Mesh()
    for (x, z, width, length) in pieces {
      let corners: [SIMD3<Float>] = [[x, 0, z], [x + width, 0, z], [x + width, 0, z + length], [x, 0, z + length]]
      mesh.add(triangle: corners[0], corners[1], corners[2], normal: [0, 1, 0])
      mesh.add(triangle: corners[0], corners[2], corners[3], normal: [0, 1, 0])
    }
    return mesh
  }

  private static func picture(_ drawing: String) -> Mesh {
    let rows = drawing.split(separator: "\n").map(Array.init)
    let pixel: Float = 0.72 / 9
    var pieces: [(Float, Float, Float, Float)] = []
    for (row, line) in rows.enumerated() {
      for (column, sign) in line.enumerated() where sign == "#" {
        pieces.append((Float(column) * pixel - 0.36, 0.36 - Float(row + 1) * pixel, pixel, pixel))
      }
    }
    return sheet(pieces)
  }

  static func drawing(of route: Driving.Route) -> String {
    switch route {
    case .plain, .easy: """
      #.......#
      #...#...#
      #...#...#
      #.......#
      #...#...#
      #...#...#
      #.......#
      #...#...#
      #...#...#
      """
    case .winding: """
      ....####.
      .......##
      .......##
      ..#####..
      ##.......
      ##.......
      ..#####..
      .......##
      .......##
      """
    case .stairs: """
      ......###
      ......#..
      ......#..
      ...####..
      ...#.....
      ...#.....
      ####.....
      #........
      #........
      """
    }
  }

  /// Nine by nine, large enough to be read in a second.
  static func drawing(of change: Change) -> String {
    switch change {
    // Arrows ahead.
    case .engine: """
      ....#....
      ...###...
      ..#####..
      .###.###.
      ##..#..##
      ...###...
      ..#####..
      .###.###.
      ##.....##
      """
    // A wheel.
    case .tyres: """
      ..#####..
      .#######.
      ###...###
      ##..#..##
      ##.###.##
      ##..#..##
      ###...###
      .#######.
      ..#####..
      """
    // A coil.
    case .springs: """
      #########
      .......##
      ..######.
      ##.......
      .#######.
      .......##
      ..######.
      ##.......
      #########
      """
    // A weight.
    case .noBallast: """
      ...###...
      ..#...#..
      ..#...#..
      .#######.
      .#######.
      #########
      #########
      #########
      #########
      """
    // Two jumps.
    case .feather: """
      .........
      .##......
      #..#.....
      #..#.###.
      ...##...#
      ...#....#
      ...#....#
      #########
      #########
      """
    // Wings.
    case .sail: """
      ....#....
      ....#....
      ...###...
      .#######.
      #########
      ##..#..##
      ....#....
      ...###...
      ..#.#.#..
      """
    // Three wheels.
    case .noSki: """
      ##.###.##
      ##.###.##
      ##.###.##
      ...###...
      ...###...
      ...###...
      ...###.##
      ...###.##
      ...###.##
      """
    // A bend.
    case .spoiler: """
      .....#...
      .....##..
      .#######.
      #########
      ###..##..
      ##...#...
      ##.......
      ##.......
      ##.......
      """
    // A car on a wave.
    case .stormRider: """
      ...####..
      ..######.
      ..#....#.
      .........
      ##....##.
      ###..####
      #########
      #########
      #########
      """
    // Wind with a line across.
    case .calm: """
      #......##
      .#....##.
      ####.##..
      ....##...
      ...##....
      ..##.####
      .##......
      ##..###..
      #........
      """
    // Back.
    case .headStart: """
      ....#...#
      ...##..##
      ..##..##.
      .##..##..
      ##..##...
      .##..##..
      ..##..##.
      ...##..##
      ....#...#
      """
    case .shield: """
      #########
      #########
      #########
      #########
      #########
      .#######.
      .#######.
      ..#####..
      ....#....
      """
    // One more.
    case .sparePart: """
      ...###...
      ...###...
      ...###...
      #########
      #########
      #########
      ...###...
      ...###...
      ...###...
      """
    // A parachute.
    case .softFall: """
      ..#####..
      .#######.
      #########
      #.#.#.#.#
      .#..#..#.
      ..#.#.#..
      ...###...
      ...###...
      ...###...
      """
    // Pause.
    case .stillStorm: """
      .........
      .###.###.
      .###.###.
      .###.###.
      .###.###.
      .###.###.
      .###.###.
      .###.###.
      .........
      """
    }
  }
}
