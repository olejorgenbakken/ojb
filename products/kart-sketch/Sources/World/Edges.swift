import Driving
import Foundation

/// What is shown along the edges of the screen, where it covers nothing the player drives by.
public struct Edges: Equatable, Sendable {
  /// How far it is to the boost of the bend the car is on the inside of, from 0 to 1.
  public var shimmer: Float = 0
  /// A boost that just came, from 0 to 1.
  public var burst: Float = 0
  /// How near the storm is, from 0 to 1.
  public var storm: Float = 0
  /// Moves the shimmer upwards.
  public var phase: Float = 0

  private var boosts = 0

  public init() {}

  mutating func follow(_ game: Game, step: Double, isStill: Bool) {
    func share(_ rate: Double) -> Float { Float(1 - exp(-rate * step)) }
    let progress = Float(game.bendShare)
    let wanted: Float = progress > 0 ? 0.35 + 0.65 * progress : 0
    shimmer += (wanted - shimmer) * share(10)
    burst -= burst * share(2.2)
    if game.tally.boosts > boosts { burst = max(burst, 0.55 + 0.45 * Float(game.boosted)) }
    boosts = game.tally.boosts
    let isChased = game.status != .finished
    let near: Float = isChased ? max(0, min(1, 1 - Float(game.car.z - game.storm) / 26)) : 0
    storm += (near - storm) * share(3)
    if !isStill { phase += Float(step) * 7 }
  }
}
