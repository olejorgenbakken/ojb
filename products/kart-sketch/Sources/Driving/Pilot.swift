/// Drives like a careful player: moves over before a jump, and jumps early enough to land on the next
/// floor. The tests use it to know that a track can be finished, and `Preview` to get somewhere.
public struct Pilot: Sendable {
  private let takingLeft: Bool
  private var floors: [Box] = []
  private var ways = -1
  private var index = 0

  public init(takingLeft: Bool) { self.takingLeft = takingLeft }

  public mutating func input(for game: Game) -> Input {
    // There is more of the track after each choice.
    if ways != game.track.ways.count {
      ways = game.track.ways.count
      floors = game.track.floors
      for fork in game.track.forks.reversed() { floors.remove(at: takingLeft ? fork.rightFloor : fork.leftFloor) }
    }
    let sled = game.sled
    // The floor it is on, or that it jumped from.
    if index + 1 < floors.count, floors[index + 1].start <= sled.z, sled.y == floors[index + 1].top {
      index += 1
    }
    let here = floors[index]
    let next = floors[min(index + 1, floors.count - 1)]
    let isUp = sled.y != here.top

    let climb = (2 * Feel.gravity * game.jumpHeight).squareRoot()
    let rise = 2 * Feel.gravity * (next.top - here.top)
    let time = (climb + max(0, climb * climb - rise).squareRoot()) / Feel.gravity
    let tooFar = max(game.topSpeed, game.speed) * time - (next.start - here.end) - (next.end - next.start)
    // On the way it takes, the next floor is there only after the choice.
    let jump = !isUp && index + 1 < floors.count && here.end - sled.z < max(1.5, tooFar + 3)

    var lane = here.centre.x
    if isUp {
      lane = next.centre.x
    } else if here.end - sled.z < 14 {
      let edge = here.size.x / 2 - 0.5
      lane += max(-edge, min(edge, next.centre.x - game.wind * time - here.centre.x))
    }
    // Where it would slide to with the thumb lifted, or in the air held just against the wind.
    let slidesTo = sled.x + game.drift / (isUp ? Feel.gripInAir : Feel.grip)
    let steer = ((lane - slidesTo) * 5 - (isUp ? game.wind : 0) / 10) / game.steering
    return Input(steer: max(-1, min(1, steer)), jump: jump)
  }
}
