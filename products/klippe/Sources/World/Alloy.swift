import Driving
import Foundation
import Shapes
import Sky

/// What an upgrade is made of, which tells how rare it is. A common one is painted, as all else.
///
/// Three things set them apart, so that no one has to see the difference between bronze and gold in colour alone: how light
/// they are (bronze is the darkest and silver the lightest), how polished they are, and the rim of the sign (`AlloyBoard`).
public enum Alloy: Int, CaseIterable, Sendable {
  case bronze = 2, silver, gold

  public init?(_ change: Change, level: Int) {
    self.init(rawValue: change.rarity(at: level).rawValue)
  }

  /// What it does to white light, without the curve of a screen. Bronze is as light as copper, and gold is paler than the
  /// brass of a nut, so that neither is taken for one.
  public var colour: SIMD3<Float> {
    switch self {
    case .bronze: [0.66, 0.262, 0.14]
    case .silver: [0.86, 0.89, 0.94]
    case .gold: [1, 0.68, 0.2]
    }
  }

  /// From nearly 0, a mirror, to 1.
  public var rough: Float {
    switch self {
    case .bronze: 0.5
    case .silver: 0.25
    case .gold: 0.12
    }
  }

  /// What there is to reflect at a place and an hour.
  public struct Shine: Equatable, Sendable {
    public var light: Light
    /// Towards the sun.
    public var sun: SIMD3<Float>
    /// The ground nearby, lit as it is now.
    public var earth: SIMD3<Float>

    public init(light: Light, sun: SIMD3<Float>, earth: SIMD3<Float>) {
      self.light = light
      self.sun = sun
      self.earth = earth
    }

    /// No one sees the difference.
    public func isLike(_ other: Shine) -> Bool {
      let away = [light.horizon - other.light.horizon, light.zenith - other.light.zenith, light.sun - other.light.sun, earth - other.earth, sun - other.sun]
      return away.allSatisfy { max(abs($0.x), abs($0.y), abs($0.z)) < 0.03 }
    }
  }

  /// Alloy has no colour of its own, but gives the colour of what it reflects. Instead of a picture of the place there are
  /// three colours: the ground nearby, the edge of the sky, and the sky above. Each flat side gets one tone of them.
  /// `normal` is out of it and `ray` is from the eye. `open` is how much of the sun reaches it, and `glow` how much of the
  /// lamps of the workshop. The shader in `Renderer` does the same, line by line.
  public static func reflected(
    _ normal: SIMD3<Float>, _ ray: SIMD3<Float>, rough: Float, colour: SIMD3<Float>, glow: Float, open: Float, in shine: Shine
  ) -> SIMD3<Float> {
    let light = shine.light
    let back = ray - 2 * normal.dot(ray) * normal
    let soft: Float = 0.08 + 0.7 * rough
    let above = mix(light.horizon * 1.5, light.zenith * 0.9, share(back.y * 1.3).squareRoot())
    let sky = share((back.y + 0.06 + soft) / (2 * soft))
    var seen = mix(quiet(shine.earth) * 0.7, quiet(above), sky * sky * (3 - 2 * sky))
    // The edge of the sky is the lightest, and is a line in what is polished.
    let edge: Float = back.y / (0.1 + 0.4 * rough)
    let line = exp(-edge * edge)
    seen += quiet(light.horizon) * ((1 - rough) * 0.9 * line)
    // The sun, small and strong in what is polished, and wide in what is not.
    let sharp: Float = 4 + 40 * (1 - rough) * (1 - rough)
    let glint: Float = pow(share(back.dot(shine.sun)), sharp) * (3.4 - 2.6 * rough)
    seen += light.sun * glint * open
    // What is rough also takes light as paint does.
    var paint = light.ambient * (0.7 + 0.3 * normal.y)
    paint += light.sun * (share(normal.dot(shine.sun)).squareRoot() * open)
    seen = mix(seen, paint, rough * 0.5)
    // At night the lamps of the car and the workshop reach it.
    let lamp: SIMD3<Float> = [-0.36, 0.72, -0.6]
    let near: Float = 0.25 + 0.6 * share(0.4 + 0.6 * normal.dot(lamp))
    let spot: Float = pow(share(back.dot(lamp)), sharp * 0.5) * (4 - 3 * rough)
    seen += SIMD3(1, 0.9, 0.76) * glow * (near + spot + 0.8 * line)
    // Whiter where it is seen from the side.
    let side: Float = pow(1 - min(1, abs(normal.dot(ray))), 4) * 0.5
    return mix(colour, .one, side) * seen
  }

  /// With less colour than the place has, or gold would be green under a blue sky and silver red among red rocks.
  private static func quiet(_ colour: SIMD3<Float>) -> SIMD3<Float> {
    mix(colour, SIMD3(repeating: colour.dot([0.2126, 0.7152, 0.0722])), 0.78)
  }

  private static func share(_ value: Float) -> Float { max(0, min(1, value)) }
  private static func mix(_ from: SIMD3<Float>, _ to: SIMD3<Float>, _ share: Float) -> SIMD3<Float> { from + (to - from) * share }
}

extension Instance {
  /// Of a metal. The number for snow tells how rough it is, below -1, since what is wet is between 0 and -1.
  init(_ transform: Transform, metal: Alloy, glow: Float) {
    self.init(transform, grey: 1, glow: glow, snow: -1 - metal.rough, colour: metal.colour)
  }
}

extension Frame {
  public var shine: Alloy.Shine { Alloy.Shine(light: light, sun: sun, earth: earth) }
}
