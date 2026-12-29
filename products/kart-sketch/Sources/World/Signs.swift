import Driving
import Foundation
import Shapes

/// The road signs. One for each of the two ways ahead stands on the rock between them, and has the shape
/// and colours of a sign that is known from real roads: a triangle warns, a blue square is a service, a brown
/// one is an attraction, and a green one shows the way. Under it is a white plate with the
/// name and the level it will have, and then its rarity, from one to four bars.
public struct Signs: Sendable {
  /// What a sign is about, each with a shape and colours of its own.
  public enum Look: Int, CaseIterable, Sendable {
    case modifier, loss, service, attraction, warning, guide

    init(_ way: Way, in biome: Biome) {
      if let change = way.change {
        self = Look(change)
      } else if let weather = way.weather {
        self = weather.isEmpty ? .guide : .warning
      } else {
        self = [.bends, .steps, .hard].contains(way.roadType) ? .warning : .guide
      }
    }

    public init(_ change: Change) {
      self =
        switch change {
        case _ where change.isLoss: .loss
        case _ where change.kind == .modifier: .modifier
        case .treasure, .wager: .attraction
        default: .service
        }
    }

    /// About one metre across.
    var outline: [SIMD2<Float>] {
      switch self {
      case .modifier, .loss, .service, .attraction: Pen.rounded([1, 1], radius: 0.12)
      case .guide: Pen.rounded([1.3, 0.94], radius: 0.1)
      case .warning: Self.corners(3, from: 90, radius: 0.72, round: 0.1).map { $0 - [0, 0.14] }
      }
    }

    /// The line around, inside the edge of the board.
    var line: (points: [SIMD2<Float>], width: Float) {
      switch self {
      case .modifier, .service, .attraction: (Pen.rounded([0.9, 0.9], radius: 0.09), 0.03)
      case .loss: (Pen.rounded([0.9, 0.9], radius: 0.09), 0.06)
      case .guide: (Pen.rounded([1.2, 0.84], radius: 0.07), 0.03)
      case .warning: (Self.corners(3, from: 90, radius: 0.66, round: 0.08).map { $0 - [0, 0.14] }, 0.1)
      }
    }

    /// How large the picture is, and how far down.
    var picture: (scale: Float, down: Float) { self == .warning ? (0.68, 0.17) : (1, 0) }

    private static func corners(_ count: Int, from: Float, radius: Float, round: Float) -> [SIMD2<Float>] {
      (0..<count).flatMap { corner -> [SIMD2<Float>] in
        let each = 360 / Float(count)
        let angle = from + Float(corner) * each
        let middle = Pen.arc(.zero, [radius, radius], angle, angle + 1)[0]
        return Pen.arc(middle, [round, round], angle - each / 2, angle + each / 2)
      }
    }

    public var board: SIMD3<Float> {
      switch self {
      case .modifier: [0.02, 0.36, 0.33]
      case .loss, .warning: [0.95, 0.93, 0.9]
      case .service: [0.02, 0.2, 0.62]
      case .attraction: [0.34, 0.17, 0.07]
      case .guide: [0.01, 0.33, 0.14]
      }
    }

    /// The line around.
    public var edge: SIMD3<Float> { self == .warning ? [0.78, 0.06, 0.05] : ink }

    /// The picture.
    public var ink: SIMD3<Float> {
      switch self {
      case .modifier, .service, .attraction, .guide: [0.98, 0.97, 0.94]
      case .loss: [0.74, 0.08, 0.07]
      case .warning: [0.06, 0.05, 0.05]
      }
    }
  }

  /// For each look a board and its line, the plate and its line, a bar, a marker for a bend and its arrow, the
  /// pictures, and then a name for each level of each change, each kind of road, and all weather in each biome.
  let meshes: [Mesh]
  private static let plateMesh = Look.allCases.count * 2
  private static let marker = plateMesh + 3
  private static let pictures = marker + 2
  private static let roads = Change.allCases.count
  private static let weathers = Biome.allCases.flatMap { biome in Weather.allCases.map { (biome, $0) } }
  private static let names = pictures + roads + RoadType.allCases.count + weathers.count
  private static let roadNames = names + roads * Change.highestLevel

  private static let plate: SIMD2<Float> = [5, 1.1]
  private static let white: SIMD3<Float> = [0.98, 0.97, 0.94]
  private static let black: SIMD3<Float> = [0.06, 0.05, 0.05]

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
    var arrow = Pen(width: 0.2)
    arrow.line([[-0.16, 0.3], [0.16, 0], [-0.16, -0.3]])
    let boards: [Mesh] = Look.allCases.flatMap { look -> [Mesh] in
      [filled(look.outline), lined(look.line.points, width: look.line.width)]
    }
    let others: [Mesh] = [
      filled(Pen.rounded(Self.plate, radius: 0.16)),
      lined(Pen.rounded(Self.plate - 0.2, radius: 0.1), width: 0.05),
      filled(Pen.rounded([2, 0.24], radius: 0.12)), filled(Pen.rounded([0.9, 1.1], radius: 0.06)), arrow.mesh,
    ]
    let pictures: [Mesh] =
      Change.allCases.map { Pictures.mesh(of: $0) } + RoadType.allCases.map { Pictures.mesh(of: $0) }
      + Self.weathers.map { Pictures.mesh(of: $0.1, in: $0.0) }
    let changeNames: [Mesh] = Change.allCases.flatMap { change in
      (1...Change.highestLevel).map { Letters.mesh("\(change.title) \($0)") }
    }
    let otherNames: [Mesh] =
      RoadType.allCases.map { Letters.mesh($0.title) } + Self.weathers.map { Letters.mesh($0.1.title(in: $0.0)) }
    meshes = boards + others + pictures + changeNames + otherNames
  }

  /// Which picture and which name.
  static func indices(of way: Way, in game: Game) -> (picture: Int, name: Int) {
    if let change = way.change {
      let index = Change.allCases.firstIndex(of: change)!
      return (pictures + index, names + index * Change.highestLevel + game.nextLevel(change) - 1)
    }
    let index =
      way.weather.map { weather in
        RoadType.allCases.count + weathers.firstIndex { $0 == (game.track.biome, weather) }!
      } ?? RoadType.allCases.firstIndex(of: way.roadType)!
    return (pictures + roads + index, roadNames + index)
  }

  private static let size: Float = 3.2
  /// The rock they stand on: half its width, how far below the road, and from where to where after the
  /// ways begin.
  static let rock = (half: 3.8, down: 0.6, from: 1.0, to: 6.0)

  /// What three signs hang from: half its width, how far above the road, and how far before its end.
  static let beam = (half: 8.2, up: 9.4, back: 6.0)

  /// What to draw: cylinders of one metre, and one of each mesh here.
  struct Drawn {
    var cylinders: [Instance] = []
    /// Two of them, and then what stands along the bends.
    var signs: [Batch] = []
    var markers: [Batch] = []
  }

  /// They stand where they are all the time, as signs do.
  func drawn(_ game: Game, path: Path) -> Drawn {
    var drawn = Drawn()
    addMarkers(game, path: path, to: &drawn)
    guard let choice = game.track.nextChoice else { return drawn }
    let platform = game.track.platforms[choice.leftPlatform]
    let hasBeam = choice.middlePlatform != nil
    let z = hasBeam ? game.track.platforms[choice.approach].end - Self.beam.back - 0.12 : platform.start + 3
    let base = platform.top - Self.rock.down
    let places: [(way: Way, x: Double)] =
      hasBeam
      ? [(choice.left, -5.2), (choice[.middle], 0), (choice.right, 5.2)] : [(choice.left, -2.6), (choice.right, 2.6)]
    // High enough to drive under, since the plates reach out over the ways.
    let middle = 7.4
    let name = middle - Double(Self.size + Self.plate.y) / 2 - 0.15
    for (way, x) in places {
      let look = Look(way, in: game.track.biome)
      let picture = look.picture
      /// `layer` is how many thin sheets are behind it.
      func add(_ mesh: Int, up: Double, layer: Double, scale: Float = 1, _ colour: SIMD3<Float>) {
        let place = path.transform(
          at: [x, base + up, z - layer * 0.06], pitch: -.pi / 2, scale: [scale, 1, scale])
        // Some light of its own, or it could not be read with the sun behind it.
        drawn.signs.append(
          Batch(mesh: mesh, instances: [Instance(place, grey: 0.6, glow: 0.4, colour: colour)]))
      }
      if !hasBeam { drawn.cylinders.append(
        Instance(path.transform(at: [x, base + middle / 2 - 0.5, z + 0.2], scale: [0.24, Float(middle) + 1, 0.24]), grey: 0.45)) }
      let indices = Self.indices(of: way, in: game)
      add(look.rawValue * 2, up: middle, layer: 0, scale: Self.size, look.board)
      add(look.rawValue * 2 + 1, up: middle, layer: 1, scale: Self.size, look.edge)
      add(
        indices.picture, up: middle - Double(Self.size * picture.down), layer: 1, scale: Self.size * picture.scale, look.ink)
      add(Self.plateMesh, up: name, layer: 0, Self.white)
      add(Self.plateMesh + 1, up: name, layer: 1, Self.black)
      add(indices.name, up: name, layer: 1, scale: 0.57, Self.black)
      for bar in 0..<(way.change?.rarity.rawValue ?? 0) {
        add(
          Self.plateMesh + 2, up: name - Double(Self.plate.y) / 2 - 0.3 - Double(bar) * 0.4, layer: 0,
          Self.white)
      }
    }
    return drawn
  }

  /// Along the outside of each bend, as on a real road, with an arrow the way it turns.
  private func addMarkers(_ game: Game, path: Path, to drawn: inout Drawn) {
    var boards: [Instance] = []
    var arrows: [Instance] = []
    for bend in game.track.bends where bend.end > game.car.z - 10 && bend.start < game.car.z + 220 {
      let way = bend.sharpest > 0 ? 1.0 : -1
      for z in stride(from: bend.start + 6, to: bend.end - 4, by: 9) {
        guard let platform = game.track.platforms.first(where: { $0.start < z - 1 && $0.end > z + 1 }) else { continue }
        let x = platform.centre.x - way * (platform.size.x / 2 - 0.1)
        for (layer, mirror) in [(0.0, Float(1)), (0.05, Float(way))] {
          // Turned a little towards the car.
          let place = path.transform(
            at: [x, platform.top + 1.45, z - layer], turn: Float(-way) * 0.3, pitch: -.pi / 2, scale: [mirror, 1, 1])
          let colour = layer == 0 ? Self.black : Self.white
          let one = Instance(place, grey: 0.6, glow: 0.4, colour: colour)
          if layer == 0 { boards.append(one) } else { arrows.append(one) }
        }
        drawn.cylinders.append(
          Instance(path.transform(at: [x, platform.top + 0.4, z + 0.12], scale: [0.09, 1.2, 0.09]), grey: 0.45))
      }
    }
    if !boards.isEmpty {
      drawn.markers = [Batch(mesh: Self.marker, instances: boards), Batch(mesh: Self.marker + 1, instances: arrows)]
    }
  }
}
