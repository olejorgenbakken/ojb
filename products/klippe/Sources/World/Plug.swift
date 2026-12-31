import Shapes

/// The spark plug, which stands for revs: on the road, and at the end of the thread with their number in it.
enum Plug {
  /// What is white on it, from the metal and one down along y.
  static let ceramic = Mesh.turned(
    [[0.2, -1], [0.24, -0.96], [0.27, -0.66], [0.27, -0.66], [0.33, -0.62], [0.36, -0.5], [0.36, -0.5], [0.4, -0.45], [0.4, 0]], sides: 16)

  /// The end that the cable goes on, down from the metal.
  static func end(at place: Transform, high: Float = 0.5, isSooty: Bool = false, dark: Float) -> [Batch] {
    let white = Instance(
      place * Transform(scale: [1, high, 1]), grey: 1, glow: isSooty ? 0 : 0.5 + 0.1 * dark, colour: isSooty ? Nut.black : Palette.stone, castsShadow: false)
    let cap = Nut.metal(place * Transform(at: [0, -high - 0.06, 0], scale: [0.2, 0.14, 0.2]), Nut.steel, rough: 0.42, glow: 0.16, dark: dark)
    return [Nut.block(.ceramic, white), Batch(mesh: Blocks.cylinder, instances: [cap])]
  }

  /// All of it, about two high and one wide around the middle of its metal. It is tilted as it is in the shop.
  static func drawn(at place: Transform, dark: Float) -> [Batch] {
    let place = place * Transform(at: .zero, roll: -42 * .pi / 180)
    func metal(_ at: SIMD3<Float>, _ size: SIMD3<Float>, _ colour: SIMD3<Float> = Nut.steel) -> Instance {
      Nut.metal(place * Transform(at: at, scale: size), colour, rough: 0.5, glow: 0.2, dark: dark)
    }
    let threads = (0..<4).map { metal([0, -0.2 - 0.12 * Float($0), 0], [0.6, 0.12, 0.6]) }
    // The arm that the spark jumps to.
    let arm = [metal([0.22, -0.78, 0], [0.1, 0.24, 0.12]), metal([0.09, -0.88, 0], [0.36, 0.08, 0.12])]
    return end(at: place * Transform(at: [0, 0.2, 0], roll: .pi), high: 0.7, dark: dark) + [
      Nut.block(.hex, metal(.zero, [1.06, 0.42, 1.06], Nut.black * 3.2)),
      Batch(mesh: Blocks.engraved + Nut.Piece.screw.rawValue, instances: threads), Batch(mesh: 0, instances: arm),
    ]
  }
}
