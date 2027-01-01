import Foundation
import Shapes

/// The one nut there is. At the top while driving its number is cut into its sides, on the road it hangs with its hole towards
/// the eye, and in the menus it is drawn as flat faces.
public enum Nut {
  /// A block with a thread through it, one across its flat sides, around y.
  struct Body: Sendable {
    let sides: Int
    /// How high it is, how far from the axis the thread is, and how much the corners are taken off at both ends.
    let high: Float, bore: Float, lean: Float
    /// Half of the room there is for digits on each side.
    let room: SIMD2<Float>
    /// How high they are where there is room for it.
    let digits: Float

    static let brass = Body(sides: 6, high: 0.53, bore: 0.33, lean: 0.55, room: [0.236, 0.212], digits: 0.35)
    /// The body of the spark plug, which has the revs. It is square, so that the two are told apart without their colour.
    static let times = Body(sides: 4, high: 0.45, bore: 0.35, lean: 0.3, room: [0.4, 0.165], digits: 0.275)
    /// Between two sides, in radians.
    var turn: Float { 2 * .pi / Float(sides) }
  }

  private struct Side {
    var corners: [SIMD3<Float>]
    var normals: [SIMD3<Float>]
    var isInHole = false
  }

  /// A cone takes the corners off at both ends, which makes the curved edge of each side. `isOpen` leaves out the room for the
  /// digits. A coarse one has few faces, for where it is small.
  private static func sides(_ body: Body, isOpen: Bool = false, isCoarse: Bool = false) -> [Side] {
    var all: [Side] = []
    let (half, round, top) = (body.turn / 2, Float(0.478), body.high / 2)
    let corner = tan(half) / 2
    let worn = corner * (isCoarse ? 1 : 0.965)
    let steps = isCoarse ? 2 : 4
    let inside = (0...steps).map { (Float($0) / Float(steps) * 2 - 1) * body.room.x }
    let across = isCoarse ? [-corner] + inside + [corner] : [-corner, -worn, -(worn + body.room.x) / 2] + inside + [(worn + body.room.x) / 2, worn, corner]
    for side in 0..<body.sides {
      let turned = Transform(turn: Float(side) * body.turn)
      func add(_ corners: [SIMD3<Float>], _ normals: [SIMD3<Float>], isInHole: Bool = false) {
        func out(_ one: SIMD3<Float>) -> SIMD3<Float> { (turned * SIMD4(one, 0)).xyz }
        all.append(Side(corners: corners.map(out), normals: normals.map { out($0.normalized) }, isInHole: isInHole))
      }
      for (left, right) in zip(across, across.dropFirst()) {
        // The corner is worn, so it is a little round.
        func isWorn(_ x: Float) -> Bool { abs(x) > worn + 0.0001 }
        func front(_ x: Float) -> Float { isWorn(x) ? (corner - worn) * 0.35 - 0.5 : -0.5 }
        func edge(_ x: Float) -> Float { top - max(0, (x * x + 0.25).squareRoot() - round) * body.lean }
        func out(_ x: Float) -> SIMD3<Float> { isWorn(x) ? [x < 0 ? -sin(half) : sin(half), 0, -cos(half)] : [0, 0, -1] }
        /// On a ring around the axis, and the way out from there.
        func on(_ x: Float, _ radius: Float, _ y: Float) -> SIMD3<Float> { [sin(atan2(x, 0.5)) * radius, y, -cos(atan2(x, 0.5)) * radius] }
        func lean(_ x: Float, _ out: Float, _ up: Float) -> SIMD3<Float> { on(x, out, up) }
        let isRoom = abs(left + right) / 2 < body.room.x
        for up in [Float(1), -1] {
          // The digits lie over its edge, so that there is no seam.
          let low = isRoom && isOpen ? up * (body.room.y - 0.01) : 0
          add(
            [[left, low, front(left)], [right, low, front(right)], [right, up * edge(right), front(right)], [left, up * edge(left), front(left)]],
            [out(left), out(right), out(right), out(left)])
          add(
            [
              [left, up * edge(left), front(left)], [right, up * edge(right), front(right)], on(right, round, up * top), on(left, round, up * top),
            ], [lean(left, body.lean, up), lean(right, body.lean, up), lean(right, body.lean, up), lean(left, body.lean, up)])
          let mouth = body.bore + 0.03
          add(
            [on(left, round, up * top), on(right, round, up * top), on(right, mouth, up * top), on(left, mouth, up * top)],
            [[0, up, 0], [0, up, 0], [0, up, 0], [0, up, 0]])
          add(
            [on(left, mouth, up * top), on(right, mouth, up * top), on(right, body.bore, up * (top - 0.03)), on(left, body.bore, up * (top - 0.03))],
            [lean(left, -1, up), lean(right, -1, up), lean(right, -1, up), lean(left, -1, up)], isInHole: true)
        }
        // The thread in it is never seen, since the one it is on fills it, or it is far away.
        let deep = top - 0.03
        add(
          [on(left, body.bore, -deep), on(right, body.bore, -deep), on(right, body.bore, deep), on(left, body.bore, deep)],
          [lean(left, -1, 0), lean(right, -1, 0), lean(right, -1, 0), lean(left, -1, 0)], isInHole: true)
      }
    }
    return all
  }

  /// One across its corners, with a flat side up and the hole towards the eye, as it hangs on the road.
  private static func hung(_ sides: [Side]) -> [Side] {
    func turned(_ at: SIMD3<Float>) -> SIMD3<Float> { [at.x, -at.z, at.y] }
    let size = cos(Body.brass.turn / 2)
    return sides.map { Side(corners: $0.corners.map { turned($0) * size }, normals: $0.normals.map(turned), isInHole: $0.isInHole) }
  }

  private static func mesh(_ sides: [Side]) -> Mesh { sides.reduce(into: Mesh()) { $0.add(quad: $1.corners, normals: $1.normals) } }

  static let mesh = mesh(coarse)

  /// Red, green and blue without the curve of a screen.
  static let brass = SIMD3<Float>(0.93, 0.48, 0.09)
  static let steel = SIMD3<Float>(0.5, 0.47, 0.5)
  static let black = SIMD3<Float>(0.034, 0.03, 0.045)
  /// How far it is turned to one side, here and on the road.
  static let turned: Float = 0.35
  /// How far from above it is seen in the menus.
  static let over = Float(28) * .pi / 180

  static func metal(_ place: Transform, _ colour: SIMD3<Float>, rough: Float, glow: Float, dark: Float = 0) -> Instance {
    Instance(place, grey: 1, glow: glow + 0.3 * dark, snow: -1 - rough, colour: colour, castsShadow: false)
  }

  // MARK: With a number

  /// What the ones with a number are made of. Digits come after these.
  enum Piece: Int, CaseIterable { case brass, times, plain, screw, tip, washer, plate, ceramic, hex }
  static let pieces: [Mesh] = Piece.allCases.map { piece in
    switch piece {
    case .brass: mesh(sides(.brass, isOpen: true))
    case .times: mesh(sides(.times, isOpen: true))
    case .plain: Digits.plain
    case .screw: screw
    case .tip: .turned([[0, -0.07], [0.36, -0.07], [0.36, -0.07], [0.415, 0], [0.415, 0], [0.415, 0.25]], sides: 16)
    case .washer: .turned([[0.3, 0.5], [0.5, 0.5], [0.5, 0.5], [0.5, -0.1], [0.5, -0.1], [0.42, -0.5], [0.42, -0.5], [0.3, -0.5]], sides: 16)
    case .plate: .roundedBox(radius: 0.06, steps: 1)
    case .ceramic: Plug.ceramic
    case .hex: .spun([[0.5, -0.5], [0.5, 0.5]], sides: 6)
    }
  } + Digits.meshes

  static func block(_ piece: Piece, _ instance: Instance) -> Batch { Batch(mesh: Blocks.engraved + piece.rawValue, instances: [instance]) }

  /// One turn of a thread around y, one high and one across, so that pieces of it meet.
  private static let screw: Mesh = {
    var mesh = Mesh()
    let (steps, core) = (16, Float(0.415))
    // Out and along: up the flank, over the crest, and down again.
    let profile: [SIMD2<Float>] = [[core, 0], [0.5, 0.42], [0.5, 0.6], [core, 0.95], [core, 1]]
    for step in 0..<steps {
      let (from, to) = (Float(step) / Float(steps), Float(step + 1) / Float(steps))
      for (one, two) in zip(profile, profile.dropFirst()) {
        func at(_ point: SIMD2<Float>, _ share: Float) -> SIMD3<Float> {
          [sin(2 * .pi * share) * point.x, point.y + share - 1, cos(2 * .pi * share) * point.x]
        }
        let slope = SIMD2(two.y - one.y, (one.x - two.x) * 6)
        func normal(_ share: Float) -> SIMD3<Float> {
          SIMD3(sin(2 * .pi * share) * slope.x * 6, slope.y, cos(2 * .pi * share) * slope.x * 6).normalized
        }
        mesh.add(quad: [at(one, from), at(one, to), at(two, to), at(two, from)], normals: [normal(from), normal(to), normal(to), normal(from)])
      }
    }
    return mesh
  }()

  /// A nut with its axis along y and `faces[0]` towards -z, `size` across its flat sides. Everything that shows a number of nuts
  /// calls this. While it turns, `turn` is how many sides it has gone, and `goal` the one it is on its way to.
  static func drawn(_ faces: [Int: String], at place: Transform, size: Float, turn: Float = 0, goal: Int = 0, dark: Float) -> [Batch] {
    let glow = 0.4 + 0.3 * dark
    return cut(
      faces, .brass, at: place, size: size, turn: turn, goal: goal, body: { metal($0, brass, rough: 0.34, glow: glow) },
      wall: { place, _ in metal(place, brass * 0.62, rough: 0.34, glow: 0.4 * 0.62 + 0.3 * dark) },
      floor: { place, deep in
        Instance(place, grey: 1, glow: 0.05, colour: SIMD3<Float>(0.002, 0.014, 0.013) * deep + brass * 0.5 * (1 - deep), castsShadow: false)
      })
  }

  /// The spark plug with the revs: black, with pale paint in what is cut, and its other end below. The metal has little light of its
  /// own, or the number would be hard to read at night. It is sooty for a moment after a fall.
  static func times(_ faces: [Int: String], at place: Transform, size: Float, turn: Float = 0, goal: Int = 0, isSooty: Bool = false, dark: Float) -> [Batch] {
    cut(
      faces, .times, at: place, size: size, turn: turn, goal: goal, body: { metal($0, black * (3.2 - 1.4 * dark), rough: 0.62, glow: 0.05) },
      wall: { Instance($0, grey: 1, glow: 0.3, colour: Palette.stone * (0.35 + 0.35 * $1), castsShadow: false) },
      floor: { Instance($0, grey: 1, glow: 0.62 + 0.1 * dark, colour: Palette.stone * $1 + black * (1 - $1), castsShadow: false) })
      + Plug.end(at: place * Transform(at: [0, -Body.times.high / 2 * size, 0], scale: SIMD3(repeating: size)), isSooty: isSooty, dark: dark)
  }

  /// How the revs are written.
  static func times(_ times: Double) -> String { times.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "en"))) }

  private static func cut(
    _ faces: [Int: String], _ piece: Piece, at place: Transform, size: Float, turn: Float, goal: Int, body look: (Transform) -> Instance,
    wall: (Transform, Float) -> Instance, floor: (Transform, Float) -> Instance
  ) -> [Batch] {
    let body: Body = piece == .brass ? .brass : .times
    let (all, room) = (place * Transform(scale: SIMD3(repeating: size)), body.room)
    var batches = [block(piece, look(all * Transform(turn: turn * body.turn)))]
    let front = Int(turn.rounded())
    // One more than half of them, since the eye can be a little to the side.
    for side in (front - body.sides / 2)...(front + (body.sides - 1) / 2) {
      let face = all * Transform(turn: (turn - Float(side)) * body.turn) * Transform(at: [0, 0, -0.504])
      func plain(_ low: SIMD2<Float>, _ high: SIMD2<Float>) {
        // The nut itself covers a strip as low as this.
        guard high.x - low.x > 0.0001, high.y - low.y > 0.01 else { return }
        let (middle, wide) = ((low + high) / 2, high - low + 0.008)
        // A little further in than the digits, so that there is no seam.
        batches.append(block(.plain, look(face * Transform(at: [middle.x, middle.y, 0.002], scale: [wide.x, wide.y, 1]))))
      }
      let text = faces[side] ?? ""
      // Only one is read at a time: the next one is cut as it comes round, and the last one is gone before.
      let off = abs(Float(side) - turn)
      let deep = max(0, min(1, side == goal ? 1.2 - 2 * off : 1.2 - 3 * off))
      guard !text.isEmpty, deep > 0.02 else {
        plain(-room, room)
        continue
      }
      let long = text.reduce(0) { $0 + Digits.width($1) + Digits.gap }
      let high = min(body.digits, 2 * room.x / long / 0.8, 2 * room.y / (1 + 2 * Digits.margin))
      // Three digits are a little narrower, before they are smaller.
      let thin = min(1, 2 * room.x / long / high)
      let half = SIMD2(long * high * thin, high * (1 + 2 * Digits.margin)) / 2
      plain([-room.x, half.y], room)
      plain(-room, [room.x, -half.y])
      plain([-room.x, -half.y], [-half.x, half.y])
      plain([half.x, -half.y], [room.x, half.y])
      var left = -half.x
      for sign in text {
        guard let index = Digits.signs.firstIndex(of: sign) else { continue }
        let place = face * Transform(at: [left + Digits.gap / 2 * high * thin, -high / 2, 0], scale: [high * thin, high, high * deep])
        for (part, one) in [look(place), wall(place, deep), floor(place, deep)].enumerated() {
          batches.append(Batch(mesh: Blocks.engraved + Piece.allCases.count + index * 3 + part, instances: [one]))
        }
        left += (Digits.width(sign) + Digits.gap) * high * thin
      }
    }
    return batches
  }

  // MARK: In the menus

  private static let coarse = hung(sides(.brass, isCoarse: true))

  /// What is seen of it from a little above, with the furthest first. `turn` is more to the side, in radians. The colours
  /// are without the curve of a screen, and it is 1 across with its middle in 0 and up as up. `roll` is around its hole.
  public static func faces(turn: Float = 0, roll: Float = 0) -> [Facet] {
    let (side, over) = (turned + turn, Self.over)
    func seen(_ at: SIMD3<Float>) -> SIMD3<Float> {
      let at = SIMD3(at.x * cos(roll) + at.y * sin(roll), at.y * cos(roll) - at.x * sin(roll), at.z)
      let level = SIMD3(at.x * cos(side) + at.z * sin(side), at.y, at.z * cos(side) - at.x * sin(side))
      return [level.x, level.y * cos(over) + level.z * sin(over), level.z * cos(over) - level.y * sin(over)]
    }
    let light = SIMD3<Float>(-0.35, 0.8, -0.6).normalized
    return coarse.compactMap { one -> (depth: Float, face: Facet)? in
      let normal = seen(one.normals.reduce(.zero, +).normalized)
      guard normal.z < 0 else { return nil }
      let corners = one.corners.map(seen)
      let shade = one.isInHole ? 0.22 : 0.3 + 0.95 * max(0, normal.dot(light))
      return (corners.reduce(0) { $0 + $1.z }, Facet(points: corners.map { [$0.x, $0.y] }, colour: brass * shade))
    }.sorted { $0.depth > $1.depth }.map(\.face)
  }
}
