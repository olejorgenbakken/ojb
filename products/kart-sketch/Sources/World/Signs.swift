import Driving
import Foundation
import Shapes

/// A road sign for each of the two ways ahead, on the rock between them. Above is a picture, and under it a
/// plate with the name and the level it will have, and then its rarity, from one to four bars. The shape
/// and the colour say what it is before the name can be read.
public struct Signs: Sendable {
  /// What a sign is about, each with a shape and colours of its own.
  public enum Look: Int, CaseIterable, Sendable {
    case modifier, loss, consumable, road

    init(_ way: Way) {
      self = way.change.map(Look.init) ?? .road
    }

    public init(_ change: Change) {
      self = change.isLoss ? .loss : change.kind == .modifier ? .modifier : .consumable
    }

    /// One metre across.
    var outline: [SIMD2<Float>] {
      switch self {
      case .modifier, .loss: Pen.rounded([1, 1], radius: 0.14)
      case .consumable: Pen.arc(.zero, [0.54, 0.54], 0, 360)
      case .road: Self.hexagon
      }
    }

    /// Six sides with soft corners, a point at the left and the right.
    private static let hexagon: [SIMD2<Float>] = (0..<6).flatMap { corner -> [SIMD2<Float>] in
      let angle = Float(corner) * 60
      let middle = Pen.arc(.zero, [0.5, 0.5], angle, angle + 1)[0]
      return Pen.arc(middle, [0.1, 0.1], angle - 30, angle + 30)
    }

    public var board: SIMD3<Float> {
      switch self {
      case .modifier: [0.02, 0.36, 0.33]
      case .loss: [0.95, 0.93, 0.9]
      case .consumable: [1, 0.68, 0.1]
      case .road: [0.27, 0.22, 0.56]
      }
    }

    /// The line around, the picture and the name.
    public var ink: SIMD3<Float> {
      switch self {
      case .modifier, .road: [0.98, 0.97, 0.94]
      case .loss: [0.74, 0.08, 0.07]
      case .consumable: [0.1, 0.07, 0.05]
      }
    }
  }

  /// For each look a board and its line, the plate and its line, a bar, the pictures, and then a name for
  /// each level of each change and for each kind of road and weather.
  let meshes: [Mesh]
  private static let plateMesh = Look.allCases.count * 2
  private static let pictures = plateMesh + 3
  private static let roads = Change.allCases.count
  private static let weathers = roads + RoadType.allCases.count
  private static let names = pictures + weathers + Weather.allCases.count
  private static let roadNames = names + roads * Change.highestLevel

  private static let plate: SIMD2<Float> = [5, 1.1]

  init() {
    func filled(_ outline: [SIMD2<Float>]) -> Mesh {
      var pen = Pen(width: 0)
      pen.fill(outline)
      return pen.mesh
    }
    func lined(_ outline: [SIMD2<Float>], width: Float) -> Mesh {
      var pen = Pen(width: width)
      pen.line(outline, isClosed: true)
      return pen.mesh
    }
    meshes =
      Look.allCases.flatMap { look in
        [filled(look.outline), lined(look.outline.map { $0 * 0.9 }, width: look == .loss ? 0.06 : 0.03)]
      } + [
        filled(Pen.rounded(Self.plate, radius: 0.25)),
        lined(Pen.rounded(Self.plate - 0.2, radius: 0.17), width: 0.07),
        filled(Pen.rounded([2, 0.24], radius: 0.12)),
      ] + Change.allCases.map(Pictures.mesh) + RoadType.allCases.map(Pictures.mesh)
      + Weather.allCases.map(Pictures.mesh)
      + Change.allCases.flatMap { change in
        (1...Change.highestLevel).map { Letters.mesh("\(change.title) \($0)") }
      } + RoadType.allCases.map { Letters.mesh($0.title) } + Weather.allCases.map { Letters.mesh($0.title) }
  }

  /// Which picture and which name.
  static func indices(of way: Way, in game: Game) -> (picture: Int, name: Int) {
    if let change = way.change {
      let index = Change.allCases.firstIndex(of: change)!
      return (pictures + index, names + index * Change.highestLevel + game.nextLevel(change) - 1)
    }
    let index =
      way.weather.map { RoadType.allCases.count + Weather.allCases.firstIndex(of: $0)! }
      ?? RoadType.allCases.firstIndex(of: way.roadType)!
    return (pictures + roads + index, roadNames + index)
  }

  /// Metres before the signs where they begin to rise out of the rock, and where all of them is there.
  private static let seen = (from: 80.0, to: 62.0)
  private static let size: Float = 3.2
  /// The rock they stand on: half its width, how far below the road, and from where to where after the
  /// ways begin.
  static let rock = (half: 3.8, down: 0.6, from: 1.0, to: 6.0)

  /// What to draw: cylinders of one metre, and one of each mesh here.
  struct Drawn {
    var cylinders: [Instance] = []
    var signs: [Batch] = []
  }

  func drawn(_ game: Game, path: Path, isStill: Bool) -> Drawn {
    var drawn = Drawn()
    guard let choice = game.track.nextChoice else { return drawn }
    let platform = game.track.platforms[choice.leftPlatform]
    let z = platform.start + 3
    let away = z - game.car.z
    let from = Self.seen.from + 30 * Double(game.level(.scout))
    guard away < from else { return drawn }
    let share = isStill ? 1 : min(1, (from - away) / (Self.seen.from - Self.seen.to))
    // Out of the rock, slower at the end.
    let base = platform.top - Self.rock.down - 9 * (1 - share) * (1 - share)
    // High enough to drive under, since the plates reach out over the ways.
    let middle = 7.4
    let name = middle - Double(Self.size + Self.plate.y) / 2 - 0.15
    for (way, x) in [(choice.left, -2.6), (choice.right, 2.6)] {
      let look = Look(way)
      /// `layer` is how many thin sheets are behind it.
      func add(_ mesh: Int, up: Double, layer: Double, scale: Float = 1, _ colour: SIMD3<Float>) {
        let place = path.transform(
          at: [x, base + up, z - layer * 0.06], pitch: -.pi / 2, scale: [scale, 1, scale])
        // Some light of its own, or it could not be read with the sun behind it.
        drawn.signs.append(
          Batch(mesh: mesh, instances: [Instance(place, grey: 0.6, glow: 0.4, colour: colour)]))
      }
      drawn.cylinders.append(
        Instance(path.transform(at: [x, base + middle / 2 - 0.5, z + 0.2], scale: [0.24, Float(middle) + 1, 0.24]), grey: 0.45))
      let indices = Self.indices(of: way, in: game)
      add(look.rawValue * 2, up: middle, layer: 0, scale: Self.size, look.board)
      add(look.rawValue * 2 + 1, up: middle, layer: 1, scale: Self.size, look.ink)
      add(indices.picture, up: middle, layer: 1, scale: Self.size, look.ink)
      add(Self.plateMesh, up: name, layer: 0, look.board)
      add(Self.plateMesh + 1, up: name, layer: 1, look.ink)
      add(indices.name, up: name, layer: 1, scale: 0.57, look.ink)
      for bar in 0..<(way.change?.rarity.rawValue ?? 0) {
        add(
          Self.plateMesh + 2, up: name - Double(Self.plate.y) / 2 - 0.3 - Double(bar) * 0.4, layer: 0,
          [0.98, 0.97, 0.94])
      }
    }
    return drawn
  }
}
