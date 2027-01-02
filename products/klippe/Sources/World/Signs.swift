import Driving
import Shapes

/// The small signs of the screens, with the shapes and colours of signs that are known from real roads.
public enum Signs {
  /// What a sign is about, each with a shape and colours of its own.
  public enum Look: Sendable {
    case warning, guide

    /// About one metre across. The corners, the line around and what is inside it are as on the Finnish signs,
    /// which are in the public domain.
    public var outline: [SIMD2<Float>] {
      switch self {
      case .guide: Pen.rounded(Self.wide, radius: 0.113)
      case .warning: Self.triangle(0.749, round: 0.04)
      }
    }

    /// What is inside the line.
    public var panel: [SIMD2<Float>] {
      switch self {
      case .guide: Pen.rounded(Self.wide - 0.114, radius: 0.056)
      // Its corners are sharp.
      case .warning: Self.triangle(0.606, round: 0.004)
      }
    }

    private static let wide: SIMD2<Float> = [1.3, 0.94]

    /// With a corner up, and its lower edge in line with that of a square.
    private static func triangle(_ radius: Float, round: Float) -> [SIMD2<Float>] {
      stride(from: Float(90), to: 450, by: 120).flatMap { angle in
        Pen.arc(Pen.arc([0, -0.085], [radius, radius], angle, angle + 1)[0], [round, round], angle - 60, angle + 60)
      }
    }

    /// Colours are linear, not sRGB. These are deep, as on real signs, so that white is clear on them.
    public var board: SIMD3<Float> {
      switch self {
      case .warning: [0.95, 0.93, 0.9]
      case .guide: [0.005, 0.15, 0.055]
      }
    }

    /// The line around.
    public var edge: SIMD3<Float> { self == .warning ? [0.62, 0.015, 0.02] : ink }

    /// The picture.
    public var ink: SIMD3<Float> {
      switch self {
      case .guide: [0.98, 0.97, 0.94]
      case .warning: [0.02, 0.018, 0.018]
      }
    }
  }
}
