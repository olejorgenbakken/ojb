import Driving

/// What the sound needs to know about the run. Only plain numbers, so that it can be copied on the audio
/// thread without a lock or an allocation.
public struct Cue: Equatable, Sendable {
  /// From 0 to 1 at the normal top speed, and a little more on the inside of a bend.
  var speed: Float = 0
  var lean: Float = 0
  /// Metres a second to the right.
  var wind: Float = 0
  /// Metres to the avalanche.
  var behind: Float = 1000
  var isInAir = false
  var isInBend = false
  var status = Status.driving
  /// What is on the sled. A sound is played when one of them changes.
  var parts = 0
  var gifts = 0
  var losses = 0
  /// How many so far. They wrap around.
  var jumps: UInt8 = 0
  var landings: UInt8 = 0
  /// How hard the last landing was. 1 is a jump on level ground.
  var landing: Float = 0
  public var isOn = true

  private var climb = 0.0
  private var impact = 0.0

  public init() {}

  public mutating func follow(_ game: Game) {
    speed = Float(game.speed / 24)
    lean = Float(game.lean)
    wind = Float(game.wind)
    behind = Float(game.sled.z - game.avalanche)
    isInAir = !game.isOnFloor
    isInBend = game.track.curvature(at: game.sled.z) != 0
    status = game.status
    parts = game.parts
    losses = game.changes.count(where: \.isLoss)
    gifts = game.changes.count - losses
    // Only a jump makes it climb this much faster from one frame to the next.
    if game.climb > 5, game.climb > climb + 5 { jumps &+= 1 }
    if game.impact > impact + 1 {
      landings &+= 1
      landing = Float(min(1.6, game.impact / 14))
    }
    climb = game.climb
    impact = game.impact
  }
}
