import Driving
import Foundation
import Shapes

/// The road signs. One for each of the two ways ahead stands on the rock between them, and has the shape
/// and colours of a sign that is known from real roads: a triangle warns, a blue square is a service, a brown
/// one is an attraction, and a green one shows the way. It is a sheet of metal with its line at the very edge,
/// on two posts with a footing. Under it is a white plate, as wide as the name needs. What an upgrade is made of tells how
/// seldom it is, and its picture tells the level.
public struct Signs: Sendable {
  /// What a sign is about, each with a shape and colours of its own.
  public enum Look: Int, CaseIterable, Sendable {
    case upgrade, loss, service, attraction, warning, guide

    init(_ way: Way, in biome: Biome) {
      if let change = way.change {
        self = Look(change)
      } else if let item = way.item {
        self = Look(item)
      } else if let weather = way.weather {
        self = weather.isEmpty ? .guide : .warning
      } else if way.daytime != nil {
        self = .guide
      } else {
        self = [.escape, .tunnel].contains(way.roadType) ? .service : [.road, .easy].contains(way.roadType) ? .guide : .warning
      }
    }

    public init(_ change: Change) {
      self = change.isLoss ? .loss : .upgrade
    }

    public init(_ item: Item) { self = item.kind == .tool ? .service : .attraction }

    /// About one metre across. The corners, the line around and what is inside it are as on the Finnish signs,
    /// which are in the public domain.
    public var outline: [SIMD2<Float>] {
      switch self {
      case .upgrade, .loss, .service, .attraction, .guide: Pen.rounded(size, radius: 0.113)
      case .warning: Self.triangle(0.749, round: 0.04)
      }
    }

    /// What is inside the line.
    public var panel: [SIMD2<Float>] {
      switch self {
      case .upgrade, .service, .attraction, .guide: Pen.rounded(size - 0.114, radius: 0.056)
      case .loss: Pen.rounded(size - 0.16, radius: 0.033)
      // Its corners are sharp.
      case .warning: Self.triangle(0.606, round: 0.004)
      }
    }

    private var size: SIMD2<Float> { self == .guide ? [1.3, 0.94] : [1, 1] }

    /// With a corner up, and its lower edge in line with that of a square.
    private static func triangle(_ radius: Float, round: Float) -> [SIMD2<Float>] {
      stride(from: Float(90), to: 450, by: 120).flatMap { angle in
        Pen.arc(Pen.arc([0, -0.085], [radius, radius], angle, angle + 1)[0], [round, round], angle - 60, angle + 60)
      }
    }

    /// Colours are linear, not sRGB. These are deep, as on real signs, so that white is clear on them.
    public var board: SIMD3<Float> {
      switch self {
      case .upgrade: [0.005, 0.14, 0.13]
      case .loss, .warning: [0.95, 0.93, 0.9]
      case .service: [0.005, 0.1, 0.42]
      case .attraction: [0.17, 0.065, 0.02]
      case .guide: [0.005, 0.15, 0.055]
      }
    }

    /// The line around.
    public var edge: SIMD3<Float> { self == .warning ? [0.62, 0.015, 0.02] : ink }

    /// The picture on all that is of metal.
    public static let metalInk: SIMD3<Float> = [0.002, 0.014, 0.013]

    /// The picture.
    public var ink: SIMD3<Float> {
      switch self {
      case .upgrade, .service, .attraction, .guide: [0.98, 0.97, 0.94]
      case .loss: [0.55, 0.015, 0.02]
      case .warning: [0.02, 0.018, 0.018]
      }
    }
  }

  /// For each look a board and its panel, the plates, a marker for a bend and its arrow, a board of each metal, the
  /// pictures, and then the names. There is one of both for each change, each item, each kind of road, the weather in each biome, and the
  /// times of the day, and a picture for each level of a change.
  let meshes: [Mesh]
  /// The width of the plate each name needs, from the first name.
  private let plateOf: [Int]
  static let plates = Look.allCases.count * 2
  private static let marker = plates + plateWidths.count
  private static let metals = marker + 2
  static let pictures = metals + Alloy.allCases.count
  private static let items = Change.allCases.count * Change.highestLevel
  private static let roads = items + Item.allCases.count
  private static let weathers = (Biome.allCases + Biome.coming).flatMap { biome in ([.clear] + biome.kinds).map { (biome, $0) } }
  private static let names = pictures + roads + RoadType.allCases.count + weathers.count + Daytime.allCases.count
  private static let itemNames = names + Change.allCases.count
  private static let roadNames = itemNames + Item.allCases.count

  /// As with real plates there are a few sizes.
  /// Metres from the middle of one sign to that of the next.
  static let apart: Float = 5.2
  static let plateWidths: [Float] = [3.2, 4.1, 5]
  private static let plateHeight: Float = 1.05
  static let letters: Float = 0.62
  private static let white: SIMD3<Float> = [0.98, 0.97, 0.94]
  private static let black: SIMD3<Float> = [0.02, 0.018, 0.018]

  init() {
    func filled(_ outline: [SIMD2<Float>]) -> Mesh {
      var pen = Pen(width: 0)
      pen.fill(outline)
      return pen.mesh
    }
    var arrow = Pen(width: 0)
    for side in [Float(-1), 1] { arrow.fill([[-0.3, side * 0.42], [0.02, side * 0.42], [0.3, 0], [-0.02, 0]]) }
    let boards: [Mesh] = Look.allCases.flatMap { [Pen.sheet($0.outline, thick: 0.03), filled($0.panel)] }
    let plates: [Mesh] = Self.plateWidths.map { Pen.sheet(Pen.rounded([$0, Self.plateHeight], radius: 0.12), thick: 0.08) }
    let others: [Mesh] = [
      Pen.sheet(Pen.rounded([0.9, 1.1], radius: 0.06), thick: 0.05), arrow.mesh,
    ]
    let metals: [Mesh] = Alloy.allCases.map { AlloyBoard($0).mesh }
    let levels = Change.allCases.flatMap { change in (1...Change.highestLevel).map { (change, $0) } }
    let pictures: [Mesh] =
      levels.map { Pictures.mesh(of: $0.0, level: $0.1) } + Item.allCases.map { Pictures.mesh(of: $0) } + RoadType.allCases.map { Pictures.mesh(of: $0) }
      + Self.weathers.map { Pictures.mesh(of: $0.1, in: $0.0) }
      + Daytime.allCases.map { Pictures.mesh(of: $0) }
    let changeNames: [Mesh] = Change.allCases.map { Letters.mesh($0.title) }
    let otherNames: [Mesh] =
      Item.allCases.map { Letters.mesh($0.title) } + RoadType.allCases.map { Letters.mesh($0.title) } + Self.weathers.map { Letters.mesh($0.1.title(in: $0.0)) }
      + Daytime.allCases.map { Letters.mesh($0.title) }
    meshes = boards + plates + others + metals + pictures + changeNames + otherNames
    plateOf = (changeNames + otherNames).map { name in
      let half = name.vertices.map(\.position.x).max() ?? 0
      return Self.plateWidths.firstIndex { half * 2 * Self.letters < $0 - 0.4 } ?? Self.plateWidths.count - 1
    }
  }

  /// Which picture and which name.
  static func indices(of way: Way, in game: Game) -> (picture: Int, name: Int) {
    if let change = way.change {
      let index = Change.allCases.firstIndex(of: change)!
      return (pictures + index * Change.highestLevel + game.nextLevel(change) - 1, names + index)
    }
    if let item = way.item {
      let index = Item.allCases.firstIndex(of: item)!
      return (pictures + items + index, itemNames + index)
    }
    let index =
      way.daytime.map { RoadType.allCases.count + weathers.count + Daytime.allCases.firstIndex(of: $0)! }
      ?? way.weather.map { weather in
        RoadType.allCases.count + weathers.firstIndex { $0 == (game.track.place(at: game.track.nextChoice?.z ?? game.car.z), weather) }!
      } ?? RoadType.allCases.firstIndex(of: way.roadType)!
    return (pictures + roads + index, roadNames + index)
  }

  private static let size: Float = 3.2
  /// The rock they stand on: half its width, how far below the road, and from where to where after the
  /// ways begin.
  static let rock = (half: 3.8, down: 0.6, from: 1.0, to: 6.0)

  /// What three signs hang from: half its width, how far above the road, and how far before its end.
  static let crossbar = (half: 8.2, up: 9.4, back: 6.0)

  /// From where the car is under a sign that hangs, and until it has swung up over it. The eye is as high as the plates are, and
  /// would go through one.
  private static let swings = (metres: 4.0, angle: Float(1.35))

  /// What to draw: cylinders of one metre, and one of each mesh here.
  struct Drawn {
    var cylinders: [Instance] = []
    var signs: [Batch] = []
  }

  /// They stand where they are all the time, as signs do. `dark` is as in `Moment`.
  /// `secret` is how much light one that is not told about gets from the car, for a place along the track.
  /// `isAfar` is for a way that is not chosen yet, where the choice before is drawn already.
  func drawn(_ game: Game, path: Path, dark: Float = 0, isAfar: Bool = false, secret: (Double) -> Float = { _ in 0 }) -> Drawn {
    var drawn = Drawn()
    func addEscape(_ choice: Choice) {
      guard choice.isEscape, let index = choice.middlePlatform else { return }
      let hidden = game.track.platforms[index]
      add(
        choice[.middle], in: game, path: path, at: [hidden.centre.x + 1.3, hidden.top + 2.1, hidden.start + 1.5],
        ground: hidden.top, size: 0.4, dark: dark, glint: secret(hidden.start), to: &drawn)
    }
    // The small one is further ahead, and still seen when another way is taken.
    if !isAfar, let last = game.track.choices.prefix(game.track.ways.count).last, game.car.z < last.end { addEscape(last) }
    guard let choice = game.track.nextChoice else { return drawn }
    let platform = game.track.platforms[choice.leftPlatform]
    let hasCrossbar = choice.isHard
    let z = hasCrossbar ? game.track.platforms[choice.approach].end - Self.crossbar.back - 0.12 : platform.start + 3
    let base = platform.top - Self.rock.down
    let places: [(way: Way, x: Double)] =
      hasCrossbar
      ? [(choice.left, -5.2), (choice[.middle], 0), (choice.right, 5.2)] : [(choice.left, -2.6), (choice.right, 2.6)]
    // High enough to drive under, since the plates reach out over the ways.
    // On the crossbar they hang, and have no posts to the ground.
    let up = Float(max(0, min(1, (game.car.z - z) / Self.swings.metres)))
    let swing = hasCrossbar ? up * up * (3 - 2 * up) * Self.swings.angle : 0
    for (way, x) in places {
      add(way, in: game, path: path, at: [x, base + 7.4, z], ground: hasCrossbar ? nil : base, size: game.signSize(at: z), swing: swing, dark: dark, to: &drawn)
    }
    // A small one, down where the escape begins. Whoever sees it can go there.
    addEscape(choice)
    return drawn
  }

  /// How far the posts are from the middle, and how far they reach above it when a sign hangs.
  static let posts = (out: 0.9, up: 2.4)

  /// One sign with its plate. `middle` is that of the board, on the track. The posts are 0.2 behind it, and go
  /// down to `ground`, or up to a crossbar that is `posts.up` above the middle when there is none. `swing` is how far it has
  /// turned about that, away from the eye.
  func add(
    _ way: Way, in game: Game, path: Path, at middle: SIMD3<Double>, ground: Double?, size: Double = 1, swing: Float = 0, dark: Float,
    glint: Float = 0, to drawn: inout Drawn
  ) {
    let way = game.given(by: way)
    let look = Look(way, in: game.track.place(at: game.track.nextChoice?.z ?? game.car.z))
    let indices = Self.indices(of: way, in: game)
    let plate = Self.plates + plateOf[indices.name - Self.names]
    let name = -Double(Self.size + Self.plateHeight) / 2 - 0.08
    func hung(_ off: SIMD3<Double>) -> SIMD3<Double> {
      let (down, ahead) = (off.y - Self.posts.up, off.z)
      let (across, along) = (Double(cos(swing)), Double(sin(swing)))
      return middle + [off.x, Self.posts.up + down * across + ahead * along, ahead * across - down * along]
    }
    /// `up` is from the middle, and `layer` is how many thin sheets are behind it.
    func add(_ mesh: Int, right: Double = 0, up: Double = 0, layer: Double, scale: Float = 1, _ colour: SIMD3<Float>) {
      let place = path.transform(
        at: hung([right * size, up * size, -layer * 0.06]), pitch: -.pi / 2 - swing, scale: SIMD3(repeating: scale * Float(size)))
      drawn.signs.append(Batch(mesh: mesh, instances: [Self.face(place, colour, dark: dark, glint: glint)]))
    }
    if let change = way.change, let metal = Alloy(change, level: game.nextLevel(change)) {
      add(Self.metals + metal.rawValue - Alloy.bronze.rawValue, layer: 0, scale: Self.size, metal.colour)
      let last = drawn.signs.count - 1
      let place = drawn.signs[last].instances[0].transform
      // With more light of its own at night, as the others.
      drawn.signs[last].instances = [Instance(place, metal: metal, glow: 0.22 + 0.38 * dark + glint)]
      add(indices.picture, layer: 2, scale: Self.size * AlloyBoard(metal).share, Look.metalInk)
    } else {
      add(look.rawValue * 2, layer: 0, scale: Self.size, look.edge)
      add(look.rawValue * 2 + 1, layer: 1, scale: Self.size, look.board)
      add(indices.picture, layer: 2, scale: Self.size, look.ink)
    }
    // One that is larger far away has a name that does not reach over the next one.
    let room = min(1, (Self.apart - 0.1) / (Self.plateWidths[plate - Self.plates] * Float(size)))
    add(plate, up: name, layer: 0, scale: room, Self.white)
    add(indices.name, up: name, layer: 1, scale: Self.letters * room, Self.black)

    let low = ground.map { ($0 - middle.y) / size } ?? name - Double(Self.plateHeight) / 2
    // Behind the triangle they end where it is still wide.
    let top = ground == nil ? Self.posts.up / size : look == .warning ? 0 : Double(Self.size) / 2 - 0.2
    for side in [-Self.posts.out, Self.posts.out] {
      func post(_ from: Double, _ to: Double, wide: Float, grey: Float) {
        let place = path.transform(
          at: hung([side * size, (from + to) / 2 * size, 0.2]), pitch: -swing, scale: SIMD3(wide, Float(to - from), wide) * Float(size))
        drawn.cylinders.append(Instance(place, grey: grey))
      }
      post(low, top, wide: 0.18, grey: 0.6)
      if ground != nil { post(low, low + 0.35, wide: 0.6, grey: 0.75) }
    }
  }

  /// Matt, with some light of its own, or it could not be read with the sun behind it. More at night, when a
  /// real sign sends back the light from the car.
  private static func face(_ place: Transform, _ colour: SIMD3<Float>, dark: Float, glint: Float = 0) -> Instance {
    Instance(place, grey: 0.6, glow: 0.5 + 0.3 * dark + glint, colour: colour)
  }

  /// What stands along the outside of each bend, as on a real road: a board, an arrow the way it turns and a post.
  struct Marker {
    let z: Double
    let board, arrow, post: Instance
  }

  /// On all of the ways that are built, or they would come from nowhere when one is chosen.
  static func markers(on stretch: Stretch) -> [Marker] {
    let (track, path) = (stretch.track, stretch.path)
    return track.bends.filter { $0.start >= stretch.from && $0.end <= stretch.to }.flatMap { bend in
      let way = bend.sharpest > 0 ? 1.0 : -1
      return stride(from: bend.start + 6, to: bend.end - 4, by: 9).compactMap { z -> Marker? in
        guard let platform = track.platforms.first(where: { $0.start < z - 1 && $0.end > z + 1 }) else { return nil }
        let x = platform.centre.x - way * (platform.size.x / 2 - 0.1)
        func sheet(_ back: Double, _ mirror: Float, _ colour: SIMD3<Float>) -> Instance {
          // Turned a little towards the car.
          let place = path.transform(at: [x, platform.top + 1.45, z - back], turn: Float(-way) * 0.3, pitch: -.pi / 2, scale: [mirror, 1, 1])
          return face(place, colour, dark: 0)
        }
        return Marker(
          z: z, board: sheet(0, 1, black), arrow: sheet(0.05, Float(way), white),
          post: Instance(path.transform(at: [x, platform.top + 0.4, z + 0.12], scale: [0.09, 1.2, 0.09]), grey: 0.6))
      }
    }
  }

  static func drawn(_ markers: [Marker], dark: Float) -> Drawn {
    guard !markers.isEmpty else { return Drawn() }
    func lit(_ one: Instance) -> Instance {
      var one = one
      one.look.y += 0.3 * dark
      return one
    }
    return Drawn(
      cylinders: markers.map(\.post),
      signs: [Batch(mesh: marker, instances: markers.map { lit($0.board) }), Batch(mesh: marker + 1, instances: markers.map { lit($0.arrow) })])
  }
}
