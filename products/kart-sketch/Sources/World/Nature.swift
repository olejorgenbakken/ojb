import Driving
import Foundation
import Shapes

/// What stands on the mountain: trees, rocks, huts, a lift that has stopped, and the wind socks at the
/// edge of each floor. Only the socks are part of the game. The rest gives each stretch a character.
public struct Nature: Part {
  public let meshes = Shape.allCases.map(\.mesh)

  /// Beyond this a thing is drawn with fewer triangles, and beyond `sight` not at all.
  private static let near: Float = 50
  private static let sight = 380.0

  private let places: NaturePlaces
  /// The wind in the trees. It follows the wind in the game slowly.
  private var breeze: Float = 0
  /// When a tree lost its snow, by its place in `places.things`.
  private var shaken: [Int: Double] = [:]
  private var drawn: [[Instance]] = []

  public init(track: Track, path: Path) {
    places = NaturePlaces(track: track, path: path)
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    drawn = Array(repeating: [], count: Shape.allCases.count)
    breeze += (Float(moment.game.wind) - breeze) * Float(min(1, moment.step))
    addSocks(moment)
    for (index, thing) in places.things.enumerated()
    where moment.isNear(thing.z, behind: 25, ahead: Self.sight) {
      add(thing, index, moment)
    }
    for cable in places.cables where moment.isNear(cable.z, ahead: Self.sight) { add(cable, moment) }
    return drawn.enumerated().map { Batch(mesh: $0.offset, instances: $0.element) }
  }

  private mutating func draw(
    _ shape: Shape, _ place: Transform, grey: Float, glow: Float = 0, snow: Float = 0
  ) {
    drawn[shape.rawValue].append(Instance(place, grey: grey, glow: glow, snow: snow))
  }

  /// A sock on a pole, beside the edge to jump from. It stands on the side the wind blows towards and
  /// points out from the track, so which side it is on says the same as where it points, and it never
  /// hides where to land. How much of it is lifted says how strong the wind is.
  private mutating func addSocks(_ moment: Moment) {
    let track = moment.game.track
    let glow = 0.4 * moment.dark
    // The last floor has no jump.
    for (index, floor) in track.floors.dropLast().enumerated() where moment.isNear(floor.end, behind: 10) {
      let wind = track.winds.indices.contains(index) ? track.winds[index] : 0
      let side = Float(wind < 0 ? -1 : 1)
      // Between the two ways of a fork it would hide the floor where they meet. The other way has one.
      if index == (side > 0 ? track.fork?.leftFloor : track.fork?.rightFloor) { continue }
      let strength = Self.strength(of: wind, in: moment.game)
      // Outside of the floor, and so far from the camera that it is passed and not looked through.
      let out = max(
        floor.size.x / 2 + 0.45, 2.9 - Double(side) * floor.centre.x * 0.3)
      let x = floor.centre.x + Double(side) * out
      let pole = moment.path.transform(at: [x, floor.top, floor.end - 0.6], roll: -side * 0.05)
      draw(.pole, pole, grey: 0.18, glow: glow)
      // In under the floor, however far out the pole stands.
      let reach = Float(out - floor.size.x / 2) + 0.7
      draw(.bracket, pole * Transform(scale: [-side * reach, 1, 1]), grey: 0.3)
      var place = SIMD3<Float>(side * 0.1, 3.05, 0)
      var width: Float = 0.52
      for ring in 0..<5 {
        let down = Self.droop(strength, ring: ring)
        let time = Float(moment.clock) * (5 + 7 * strength) + Float(floor.end)
        let flutter = sin(time - Float(ring) * 0.9) * (0.05 + 0.03 * Float(ring))
        let angle = max(-0.2, down + flutter)
        let roll = side > 0 ? -angle : .pi + angle
        let long: Float = 1.05
        draw(
          .sock, pole * Transform(at: place, roll: roll, scale: [long, width, width]),
          grey: ring % 2 == 0 ? 0.18 : 0.9, glow: ring % 2 == 0 ? glow * 0.4 : glow * 1.4)
        place += SIMD3(side * cos(angle), -sin(angle), 0) * 0.5 * long
        width *= 0.86
      }
      draw(.toe, pole * Transform(at: place, scale: .one * width * 2.1), grey: 0.18, glow: glow * 0.4)
    }
  }

  /// From 0 to 1, where 1 is the strongest wind there is.
  static func strength(of wind: Double, in game: Game) -> Float {
    Float(min(1, abs(wind) * (game.changes.contains(.noBallast) ? 2 : 1) / 5))
  }

  /// How far down each ring hangs, in radians. A weak wind lifts only the first ones.
  static func droop(_ strength: Float, ring: Int) -> Float {
    min(1.45, pow(1 - strength, 1.4) * (0.9 + 0.35 * Float(ring)))
  }

  private mutating func add(_ thing: NaturePlaces.Thing, _ index: Int, _ moment: Moment) {
    let away = (thing.foot - moment.camera.eye).length
    let isNear = away < Self.near
    // Far away, only what is in the picture. Close by, a thing outside of it can throw a shadow into it.
    let ahead = (thing.foot - moment.camera.eye).dot(moment.camera.forward)
    let aside = abs((thing.foot - moment.camera.eye).dot(moment.camera.right))
    guard away < 30 || aside < ahead * moment.camera.half.x + 10 else { return }
    // Grows out of the haze, so that nothing appears at once.
    let grown = max(0.01, min(1, (Float(Self.sight) - away) / 50))
    let glow = 0.4 * moment.dark
    var place = Transform(at: thing.foot, turn: thing.turn, scale: thing.scale * grown)
    switch thing.kind {
    case .fir, .stoop:
      let isFir = thing.kind == .fir
      // All lean the way the wind blows, each on a beat of its own.
      let slow = Float(moment.clock) * 2.4 + thing.beat
      let lean = breeze * 0.012 + sin(slow) * (0.015 + abs(breeze) * 0.006)
      place = Transform(at: thing.foot, turn: moment.path.heading(at: thing.z), roll: -lean)
        * Transform(turn: thing.turn, roll: 0.05, scale: thing.scale * grown)
      draw(
        isFir ? (isNear ? .fir : .firFar) : (isNear ? .stoop : .stoopFar), place, grey: 0.3)
      let fallen = isNear ? fall(of: thing, index, moment) : 0
      guard fallen < 1 else { return }
      // It slides straight down past the needles, and is gone before it reaches the ground.
      var snow = place
      snow.w.y -= fallen * fallen * 4
      let left = 1 - fallen * 0.6
      (snow.x, snow.y, snow.z) = (snow.x * (1 + fallen * 0.3), snow.y * left, snow.z * (1 + fallen * 0.3))
      draw(
        isFir ? (isNear ? .firSnow : .firSnowFar) : (isNear ? .stoopSnow : .stoopSnowFar), snow,
        grey: 0.75, snow: 1)
    case .rock:
      draw(isNear ? .rock : .rockFar, place, grey: 0.5)
      draw(isNear ? .rockSnow : .rockSnowFar, place, grey: 0.75, snow: 1)
    case .cairn:
      draw(.cairn, place, grey: 0.5)
      draw(.cairnSnow, place, grey: 0.75, snow: 1)
    case .hut:
      place = place * Transform(roll: 0.05)
      draw(.hut, place, grey: 0.3)
      draw(.hutRoof, place, grey: 0.5)
      draw(.hutSnow, place, grey: 0.75, snow: 1)
      if isNear { draw(.hutDoor, place, grey: 0.18) }
      draw(.hutWindow, place, grey: 0.5, glow: 0.7 * moment.dark)
      if isNear { addSmoke(from: place * [1.2, 5.2, 0.4, 1], thing.beat, moment) }
    case .snowman:
      // It turns to watch the rider pass.
      let towards = moment.path.place(moment.game.sled) - thing.foot
      place = Transform(
        at: thing.foot, turn: atan2(-towards.x, -towards.z), roll: 0.07, scale: thing.scale * grown)
      draw(.snowman, place, grey: 0.75, snow: 1)
      draw(.snowmanFace, place, grey: 0.18)
    case .fence:
      draw(.fence, place, grey: 0.3)
    case .chevron:
      draw(.chevron, place, grey: 0.18, glow: glow * 0.4)
      draw(.chevronArrow, place, grey: 0.9, glow: glow * 1.4)
    case .pylon:
      draw(.pylon, place, grey: 0.3)
    }
  }

  /// How far the snow has fallen off a tree, from 0 to 1. It is shaken loose when the sled passes close
  /// by or lands hard, and ahead of an avalanche that is near and cannot be seen yet.
  private mutating func fall(of tree: NaturePlaces.Thing, _ index: Int, _ moment: Moment) -> Float {
    if shaken[index] == nil {
      let sled = moment.game.sled
      let isShaking = moment.game.impact > 8 || sled.z - moment.game.avalanche < 20
      guard tree.z > sled.z - 5, (tree.foot - moment.path.place(sled)).length < (isShaking ? 25 : 8)
      else { return 0 }
      // One after the other, away from where it landed.
      shaken[index] = moment.clock + max(0, tree.z - sled.z) * 0.02
    }
    return Float(max(0, min(1, (moment.clock - (shaken[index] ?? 0)) / 0.6)))
  }

  private mutating func addSmoke(from top: SIMD4<Float>, _ beat: Float, _ moment: Moment) {
    let across = moment.path.heading(at: moment.game.sled.z)
    for index in 0..<6 {
      let age = (Float(moment.clock) * 0.2 + beat + Float(index) / 6).truncatingRemainder(dividingBy: 1)
      let drift = breeze * age * 1.1
      let place = top.xyz + SIMD3(cos(across) * drift, age * 2.6, -sin(across) * drift)
      // Largest in the middle of its life, and nothing at both ends. A light of its own keeps it from
      // looking like a rock against the sky.
      draw(
        .puff, Transform(at: place, scale: .one * sin(age * .pi) * 1.05), grey: 0.75,
        glow: 0.2 * (1 - moment.dark), snow: 1)
    }
  }

  /// The cable hangs in two straight halves, with a cabin where they meet.
  private mutating func add(_ cable: NaturePlaces.Cable, _ moment: Moment) {
    var middle = (cable.from + cable.to) / 2
    middle.y -= 1.6
    for (from, to) in [(cable.from, middle), (middle, cable.to)] {
      let along = to - from
      draw(
        .cable,
        Transform(
          at: (from + to) / 2, turn: atan2(along.x, along.z),
          pitch: -asin(along.y / along.length), scale: [1, 1, along.length]), grey: 0.18)
    }
    let along = cable.to - cable.from
    let swing = sin(Float(moment.clock) * 1.3 + cable.from.x) * 0.05 + breeze * 0.03
    let cabin = Transform(at: middle, turn: atan2(along.x, along.z), roll: swing)
    draw(.cabin, cabin, grey: 0.3)
    draw(.cabinSnow, cabin, grey: 0.75, snow: 1)
  }
}
