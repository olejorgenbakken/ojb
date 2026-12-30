import Shapes

/// The windsock in the workshop, on a pole beside the car, with a band for each part that is left. It stands still when the car is
/// turned, and is the one that hangs at the top while driving.
enum Pole {
  /// How long the sock is.
  private static let long: Float = 1.5

  /// `rods` are of cylinders one metre high.
  static func drawn(at base: Transform, _ moment: Moment) -> (rods: [Instance], cloth: [Batch]) {
    let base = base * Transform(at: [0, 5 * (moment.risen - 1), 0])
    // In metres from the car as seen from ahead of it. A wide page is low.
    let top: SIMD3<Float> = [-2.3, moment.camera.half.x > moment.camera.half.y ? 2.9 : 3.5, 3.2]
    func rod(high: Float, wide: Float, _ colour: SIMD3<Float>) -> Instance {
      let place = base * Transform(at: [top.x, high / 2, top.z], scale: [wide, high, wide])
      return Instance(place, grey: 1, glow: 0.1 + 0.2 * moment.dark, colour: colour)
    }
    // In a light wind, so that all the bands are seen beside each other.
    let cloth = Sock(parts: moment.game.parts, of: moment.game.model.parts).hung(
      from: top + [0.14, -0.1, 0], ahead: SIMD3(0.96, 0, -0.28).normalized, radius: long * 0.17, long: long, wind: 4, clock: moment.idle,
      dark: moment.dark, in: base)
    return ([rod(high: top.y + 0.12, wide: 0.09, Palette.stone), rod(high: 0.12, wide: 0.4, Palette.metal)], cloth)
  }
}
