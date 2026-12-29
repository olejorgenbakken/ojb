import Driving
import Foundation
import Shapes

/// What the player rides: a bathtub on skis, without what has been lost, and the old lady who built it.
public struct Contraption: Part {
  public let meshes = Self.painted
  /// The same for every track.
  private static let painted = Piece.allCases.map(\.painted)
  private var motion = ContraptionMotion()
  private var drawn: [[Instance]] = []
  private var dark: Float = 0
  /// Torn off, and still in the air.
  private var flying: [Flying] = []
  private var partsBefore: Int?

  private struct Flying {
    var piece: Piece
    var from: Transform
    var speed: SIMD3<Float>
    var age: Float = 0
  }

  /// In the order the avalanche takes them. The last one leaves nothing on her head.
  private static let loose: [Piece] = [.pipe, .bucket, .broom, .pot]

  public init(track: Track, path: Path) {
  }

  public mutating func batches(at moment: Moment) -> [Batch] {
    motion.follow(moment)
    dark = moment.dark
    drawn = Array(repeating: [], count: Piece.allCases.count)

    let game = moment.game
    let lean = motion.lean.value + (game.changes.contains(.noSki) ? 0.09 : 0)
    let wide = 1 / (1 + motion.stretch.value).squareRoot()
    let root = moment.path.transform(
      // Leaning over, it turns about the ski that is lowest and not about its middle.
      at: game.sled + [0, Double(abs(motion.lean.value) * 0.55 + motion.hop + motion.rattle), 0],
      turn: motion.turn.value, pitch: motion.pitch.value, roll: lean,
      scale: [wide, 1 + motion.stretch.value, wide])

    addTub(game, on: root)
    let rider = addRider(game, on: root)
    if game.changes.contains(.feather) { addFeathers(on: root) }
    if game.changes.contains(.sail) { addSail(on: root) }
    addScarf(from: rider.neck, moment)
    addLooseParts(
      game,
      places: [
        root * Transform(at: [-0.42, 0.82, -0.66], roll: 0.3 + motion.swing.value * 0.15),
        root * Transform(at: [0.8, 0.88, -0.5], roll: motion.swing.value),
        rider.broom, rider.pot,
      ])
    fly(moment)

    return drawn.enumerated().map { Batch(mesh: $0.offset, instances: $0.element) }
  }

  private mutating func add(_ piece: Piece, _ place: Transform, value: Float = 0) {
    // It keeps most of its own colours in any light, and all of them at night, so it is always found.
    drawn[piece.rawValue].append(Instance(place, glow: 0.6 + 0.4 * dark, value: value))
  }

  // MARK: The tub

  private mutating func addTub(_ game: Game, on root: Transform) {
    for piece in [Piece.tub, .lining, .repairs, .timber] { add(piece, root) }
    // One is a ski, and the other was one once: longer, and dark from the weather.
    // The mesh curls to the right, so the left one is turned over.
    let lift = Transform(at: [0, 0.05, 0], turn: motion.turn.value * 0.9, pitch: motion.skis.value)
    if !game.changes.contains(.noSki) {
      add(.ski, root * Transform(at: [-0.6, 0, 0], turn: -0.05) * lift * Transform(scale: [-1, 1, 1]))
    }
    add(
      .ski, root * Transform(at: [0.6, 0, 0], turn: 0.07) * lift * Transform(scale: [1.1, 1.08, 1.05]),
      value: -0.35)
    if !game.changes.contains(.noBallast) {
      for side in [Float(-1), 1] {
        add(
          .sack,
          root
            * Transform(
              at: [side * 0.74, 0.92, 0.24], turn: side, roll: side * 0.12 + motion.swing.value * 0.4,
              scale: side < 0 ? [1, 1, 1] : [0.92, 0.86, 0.92]))
      }
    }
    add(
      .chain, root * Transform(at: [0.16, 0.6, -0.92], pitch: -motion.trail.value, roll: motion.swing.value))
  }

  private mutating func addFeathers(on root: Transform) {
    for side in [Float(-1), 1] {
      add(
        .feather,
        root
          * Transform(
            at: [side * 0.6, 0.92, -0.12], turn: side * 0.35, pitch: -0.35,
            roll: -side * (0.85 + motion.flap.value), scale: [1.6, 1.25, 1.6]))
    }
  }

  private mutating func addSail(on root: Transform) {
    let open = max(0, min(1.15, motion.sail.value))
    // A clothes pole that slides out when the sheet is let go. Wide and low, so that the floor it is
    // about to land on is seen over it.
    let top = 1.3 + 0.75 * open
    let bow: Float = 0.62
    add(.mast, root * Transform(at: [0, 0.5, bow], scale: [1, top - 0.42, 1]))
    let pole = root * Transform(at: [0, top, bow], turn: motion.sheet.value * open, roll: 0.05)
    // What is still rolled up gets thinner as the sheet comes out.
    add(.roll, pole * Transform(scale: [1, 1 - 0.65 * min(1, open), 1 - 0.65 * min(1, open)]))
    guard open > 0.03 else { return }
    let sheet =
      pole
      * Transform(
        at: [0, -0.04, 0], pitch: -0.25 * open,
        scale: [1.3, 0.95 * open, (0.5 + 0.12 * motion.flutter) * open])
    add(.sheet, sheet)
    add(.patches, sheet)
  }

  // MARK: The rider

  private mutating func addRider(
    _ game: Game, on root: Transform
  ) -> (neck: Transform, pot: Transform, broom: Transform) {
    let crouch = motion.crouch.value
    let cheer = motion.cheer.value
    let slump = motion.slump.value
    let look = motion.look.value
    let seat =
      root
      * Transform(
        at: [0, 0.44 + motion.lift.value + 0.16 * cheer, -0.24], turn: 0.3 * look,
        pitch: 0.12 + 0.35 * crouch + 0.35 * slump - 0.12 * cheer, roll: motion.rider.value,
        scale: [1 + 0.1 * crouch, 1 - 0.16 * crouch, 1 + 0.1 * crouch])
    add(.coat, seat)
    let neck = seat * Transform(at: [0, 0.62, 0])
    add(.collar, neck * Transform(roll: 0.1))

    // Pulled together with her, but she keeps her eyes on the track.
    let head =
      neck
      * Transform(
        at: [0, 0.2 - 0.06 * crouch - 0.05 * slump, 0.05], turn: 2.35 * look + motion.turn.value,
        pitch: -0.35 * crouch - 0.16 * abs(look) + 0.45 * slump - 0.25 * cheer,
        roll: -motion.rider.value * 0.5 + 0.12 * look)
    let fear = max(0, min(1, motion.fear))
    for piece in [Piece.head, .hair, .glasses] { add(piece, head) }
    add(.eyes, head * Transform(scale: [1, 1 + 0.25 * fear, 1]))
    let mouth = 0.03 + 0.1 * max(fear * abs(look), cheer, motion.flap.value * 0.5)
    add(.mouth, head * Transform(at: [0, -0.15, 0.2], scale: [0.13, mouth, 0.08]))
    // Too big for her, so it is always a little behind.
    let pot =
      head
      * Transform(
        at: [0, 0.07 + motion.pot.value, -0.02], turn: 0.75, pitch: -0.06 + motion.pot.value * 0.5,
        roll: 0.1 + motion.swing.value * 0.15)

    // The broom is the rudder: the brush goes the other way than the bow.
    let hold = root * Transform(at: [0.42, 1.02 + motion.lift.value * 0.6, -0.42])
    let hasBroom = game.parts > 1
    let up = max(0, min(1, motion.hold.value))
    let raised = neck * Transform(at: [0.46, 0.34 + motion.wave, 0.05])
    var broom =
      hold
      * Transform(
        at: [0, 0, 0.1], turn: -0.3 + motion.rudder.value, pitch: -0.52 + motion.brush.value)
    if hasBroom, cheer > 0.01 {
      broom = mix(broom, raised * Transform(turn: 0.4, pitch: 1.15 + motion.wave), cheer)
    }
    let rim = root * Transform(at: [0.56, 0.98, -0.2])
    let right = mix(hasBroom ? hold : rim, raised, cheer)
    // The other hand holds on to the tub, and to the pot on the way down.
    let atRim = root * Transform(at: [-0.58, 0.98, -0.12])
    let atPot = game.parts > 0 ? head * Transform(at: [-0.3, 0.2, 0]) : neck * Transform(at: [-0.5, 0.5, 0])
    let left = mix(mix(atRim, atPot, up), neck * Transform(at: [-0.46, 0.4 - motion.wave, 0.05]), cheer)
    addArm(
      from: seat * Transform(at: [0.24, 0.48, 0]), to: right.w.xyz,
      bend: root.x.xyz * 0.8 + root.y.xyz * 0.5 - root.z.xyz)
    addArm(
      from: seat * Transform(at: [-0.24, 0.48, 0]), to: left.w.xyz,
      bend: root.y.xyz * 0.5 - root.x.xyz * 0.8 - root.z.xyz)
    return (neck, pot, broom)
  }

  /// Two pieces of the same length, with the elbow towards `bend`.
  private mutating func addArm(from shoulder: Transform, to hand: SIMD3<Float>, bend: SIMD3<Float>) {
    let start = shoulder.w.xyz
    let reach = min((hand - start).length, ContraptionSize.arm * 1.96)
    let way = (hand - start).normalized
    let out = (bend - way * bend.dot(way)).normalized
    let height = max(0, ContraptionSize.arm * ContraptionSize.arm - reach * reach / 4).squareRoot()
    let elbow = start + way * (reach / 2) + out * height
    let wrist = start + way * reach
    add(.sleeve, .along(elbow - start, at: start, side: out))
    add(.sleeve, .along(wrist - elbow, at: elbow, side: out))
    add(.mitten, .along(wrist - elbow, at: wrist, side: out))
  }

  /// Always shows the wind in the next jump, in the air and on the floor.
  private mutating func addScarf(from neck: Transform, _ moment: Moment) {
    let track = moment.path.transform(at: moment.game.sled)
    for (side, length) in [(Float(-1), 7), (1, 4)] {
      var place = (neck * Transform(at: [side * 0.16, 0, -0.17])).w.xyz
      for index in 0..<length {
        let onTrack = motion.scarf[min(index + (side > 0 ? 1 : 0), motion.scarf.count - 1)]
        let way = track * SIMD4(onTrack + [side * 0.05, 0, 0], 0)
        // Wider towards the end, like something knitted.
        let wide = 0.9 + 0.05 * Float(index)
        add(
          .scarf,
          .along(way.xyz, at: place + way.xyz.normalized * ContraptionSize.scarf / 2, side: track.x.xyz)
            * Transform(scale: [wide, 1, 1]))
        place += way.xyz.normalized * ContraptionSize.scarf
      }
    }
  }

  // MARK: What is torn off

  private mutating func addLooseParts(_ game: Game, places: [Transform]) {
    let lost = Self.loose.count - game.parts
    for index in Self.loose.indices {
      if index >= lost {
        add(Self.loose[index], places[index])
      } else if let partsBefore, index >= Self.loose.count - partsBefore {
        let side: Float = index % 2 == 0 ? -1 : 1
        flying.append(Flying(piece: Self.loose[index], from: places[index], speed: [side * 2.2, 7, -5]))
      }
    }
    partsBefore = game.parts
  }

  /// Up and back past the camera, in a second.
  private mutating func fly(_ moment: Moment) {
    let step = Float(moment.step)
    let track = moment.path.transform(at: moment.game.sled)
    let carried = moment.game.status == .driving ? Float(moment.game.speed) : 0
    for index in flying.indices {
      flying[index].age += step
      flying[index].speed.y -= 11 * step
      let speed = flying[index].speed + [0, 0, carried]
      flying[index].from.w += track * SIMD4(speed * step, 0)
    }
    flying.removeAll { $0.age > 1.1 }
    for piece in flying {
      add(piece.piece, piece.from * Transform(turn: piece.age * 5, pitch: piece.age * -9))
    }
  }

  private func mix(_ one: Transform, _ two: Transform, _ share: Float) -> Transform {
    Transform(
      one.x + (two.x - one.x) * share, one.y + (two.y - one.y) * share,
      one.z + (two.z - one.z) * share, one.w + (two.w - one.w) * share)
  }
}

extension Transform {
  /// With y along a line, and x as near `side` as it can be.
  fileprivate static func along(_ way: SIMD3<Float>, at place: SIMD3<Float>, side: SIMD3<Float>) -> Transform
  {
    let y = way.normalized
    let z = side.cross(y).normalized
    return Transform(SIMD4(y.cross(z), 0), SIMD4(y, 0), SIMD4(z, 0), SIMD4(place, 1))
  }
}
