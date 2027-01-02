import Foundation

/// Soft speed streaks on the screen, which flow outwards as fast as the car drives. None at rest. Cream, and never hard
/// white. The middle stays clear, so the car and the next landing stay sharp.
public enum Streaks {
  /// How many dashes pass a place for each metre driven.
  public static let perMetre = 0.1
  /// How fast the drive is, from 0 at rest to 1 at the top speed.
  public static func rush(speed: Double, top: Double = 24) -> Float {
    Float(min(1, max(0, (speed - 14) / max(1, top - 14))))
  }

  /// Cream, less opaque than a hard white line.
  public static let cream = SIMD3<Float>(0.93, 0.86, 0.72)

  /// How much of a streak is at this place on the screen, from 0 to 1. `u` and `v` run from -1 to 1, and `flow` is how
  /// far the dashes have come, from 0 to 1 and round again.
  public static func alpha(u: Float, v: Float, rush: Float, flow: Float) -> Float {
    guard rush > 0.02 else { return 0 }
    let dx = u, dy = v - 0.22
    let radius = (dx * dx + dy * dy).squareRoot()
    let angle = atan2(dy, dx)
    let turn = angle * 13
    let line = pow(abs(sin(turn)), 12)
    // Each spoke has its dashes at places of its own, or they would make rings.
    let along = radius * 1.4 - flow + (turn / .pi).rounded(.down) * 0.618
    let part = along - along.rounded(.down)
    let dash = smooth(0, 0.35, part) * (1 - smooth(0.5, 0.85, part))
    let edge = smooth(0.50, 0.78, radius) * (1 - smooth(1.12, 1.52, radius))
    // Over all that is high up and far out. The road below the car and the next landing stay clear.
    let side = smooth(0.42, 0.78, abs(u))
    let open = max(smooth(-0.08, 0.30, v), side * (0.4 + 0.4 * rush))
    return line * dash * edge * open * (0.12 + 0.14 * rush)
  }

  private static func smooth(_ from: Float, _ to: Float, _ value: Float) -> Float {
    let share = max(0, min(1, (value - from) / (to - from)))
    return share * share * (3 - 2 * share)
  }
}
