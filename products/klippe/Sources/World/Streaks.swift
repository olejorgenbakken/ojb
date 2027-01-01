import Foundation

/// Soft speed streaks on the screen. None at rest. Cream, and never hard white. The middle stays clear, so the car and the
/// next landing stay sharp.
public enum Streaks {
  /// How fast the drive is, from 0 at rest to 1 at the top speed.
  public static func rush(speed: Double, top: Double = 24) -> Float {
    Float(min(1, max(0, (speed - 14) / max(1, top - 14))))
  }

  /// Cream, less opaque than a hard white line.
  public static let cream = SIMD3<Float>(0.93, 0.86, 0.72)

  /// How much of a streak is at this place on the screen, from 0 to 1. `u` and `v` run from -1 to 1.
  public static func alpha(u: Float, v: Float, rush: Float) -> Float {
    guard rush > 0.02 else { return 0 }
    let dx = u, dy = v - 0.22
    let radius = (dx * dx + dy * dy).squareRoot()
    let angle = atan2(dy, dx)
    let spokes = 6 + 9 * rush
    let line = pow(abs(sin(angle * spokes)), 12)
    let edge = smooth(0.50, 0.78, radius) * (1 - smooth(1.12, 1.52, radius))
    // Soft streaks on the sky and the canyon walls. The road and the next landing stay clear.
    let side = smooth(0.42, 0.78, abs(u))
    let sky = max(smooth(-0.08, 0.30, v), side * (0.28 + 0.32 * rush))
    return line * edge * sky * (0.07 + 0.09 * rush)
  }

  private static func smooth(_ from: Float, _ to: Float, _ value: Float) -> Float {
    let share = max(0, min(1, (value - from) / (to - from)))
    return share * share * (3 - 2 * share)
  }
}
