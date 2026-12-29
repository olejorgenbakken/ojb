/// Drives like a careful player: moves over before a jump, and jumps early enough to land on the next
/// platform. The tests use it to know that a track can be finished, and `Preview` to get somewhere.
public struct Pilot: Sendable {
  private let takingLeft: Bool
  private var platforms: [Box] = []
  private var ways = -1
  private var index = 0

  public init(takingLeft: Bool) { self.takingLeft = takingLeft }

  public mutating func input(for game: Game) -> Input {
    // There is more of the track after each choice.
    if ways != game.track.ways.count {
      ways = game.track.ways.count
      platforms = game.track.platforms
      for choice in game.track.choices.reversed() { platforms.remove(at: takingLeft ? choice.rightPlatform : choice.leftPlatform) }
    }
    let car = game.car
    // The platform it is on, or that it jumped from.
    if index + 1 < platforms.count, platforms[index + 1].start <= car.z, car.y == platforms[index + 1].top {
      index += 1
    }
    let here = platforms[index]
    let next = platforms[min(index + 1, platforms.count - 1)]
    let isUp = car.y != here.top

    // Up, and then down from there to the next platform.
    let up = (2 * game.jumpHeight / (Feel.gravity * Feel.risingGravity)).squareRoot()
    let drop = max(0, game.jumpHeight - (next.top - here.top))
    let time = up + (2 * drop / (Feel.gravity * Feel.fallingGravity * (1 - game.lift))).squareRoot()
    let tooFar = max(game.topSpeed, game.speed) * time - (next.start - here.end) - (next.end - next.start)
    // On the way it takes, the next platform is there only after the choice.
    let jump = !isUp && index + 1 < platforms.count && here.end - car.z < max(1.5, tooFar + 3)

    var lane = here.centre.x
    if isUp {
      lane = next.centre.x
    } else if here.end - car.z < 14 {
      let edge = here.size.x / 2 - 0.5
      lane += max(-edge, min(edge, next.centre.x - game.wind * time - here.centre.x))
    }
    // Where it would slide to with the thumb lifted, or in the air held just against the wind.
    let slidesTo = car.x + game.slide / (isUp ? Feel.gripInAir : game.grip)
    let steer = ((lane - slidesTo) * 5 - (isUp ? game.wind : 0) / 10) / game.turning
    return Input(steer: max(-1, min(1, steer)), jump: jump)
  }
}
