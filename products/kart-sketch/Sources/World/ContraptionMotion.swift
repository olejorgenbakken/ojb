import Driving
import Foundation
import Shapes

/// Goes towards a value, past it and back.
struct Spring {
  var value: Float = 0
  var speed: Float = 0

  /// `pace` is how fast, in radians a second, and `calm` how little it goes past: 1 is not at all.
  mutating func follow(_ target: Float, pace: Float, calm: Float = 0.6, _ step: Float) {
    // Small steps, so that a slow frame does not make it swing more.
    let count = max(1, (step * 120).rounded(.up))
    let time = step / count
    for _ in 0..<Int(count) {
      speed += ((target - value) * pace - 2 * calm * speed) * pace * time
      value += speed * time
    }
  }
}

/// How the contraption and its rider move, from what happens in the game. The tub is first, then the
/// rider, then the pot, and the scarf last. Nothing here changes how it drives.
struct ContraptionMotion {
  // The tub.
  private(set) var lean = Spring()
  private(set) var turn = Spring()
  private(set) var pitch = Spring()
  private(set) var skis = Spring()
  /// How much higher than it is: above 0 after a jump, and below 0 after a landing.
  private(set) var stretch = Spring()
  /// What hangs, to the side and backwards.
  private(set) var swing = Spring()
  private(set) var trail = Spring()
  private(set) var rattle: Float = 0

  // The rider.
  private(set) var rider = Spring()
  /// Out of the seat on the way down.
  private(set) var lift = Spring()
  /// Before an edge: it also says "now".
  private(set) var crouch = Spring()
  /// Over the shoulder, from 0 to 1.
  private(set) var look = Spring()
  private(set) var fear: Float = 0
  /// The hand on the pot.
  private(set) var hold = Spring()
  /// How high the pot is above her head.
  private(set) var pot = Spring()
  private(set) var rudder = Spring()
  private(set) var brush = Spring()
  private(set) var cheer = Spring()
  private(set) var slump = Spring()
  private(set) var wave: Float = 0
  private(set) var hop: Float = 0

  // What is gained.
  private(set) var flap = Spring()
  private(set) var sail = Spring()
  private(set) var sheet = Spring()
  private(set) var flutter: Float = 0

  /// Which way each piece of the scarf points, on the track.
  private(set) var scarf = [SIMD3<Float>](repeating: [0, -0.3, -1], count: 8)

  private var last: Game?
  private var sinceLook: Float = 1

  mutating func follow(_ moment: Moment) {
    let game = moment.game
    let last = self.last ?? game
    self.last = game
    let step = Float(moment.step)
    guard step > 0 else { return }
    let clock = Float(moment.clock)
    let isDriving = game.status == .driving
    let climb = isDriving ? Float(game.climb) : 0
    let speed = isDriving ? Float(game.speed) : 0
    // Not when it is put back after a fall.
    let isMoved = abs(game.sled.z - last.sled.z) > 5
    let aside = isMoved ? 0 : Float(game.sled.x - last.sled.x) / step

    // It leans into a bend also when the player holds it still.
    let bend = Float(game.track.curvature(at: game.sled.z)) * speed
    let into = Float(game.lean) + max(-0.7, min(0.7, bend * 1.4))
    lean.follow(-0.22 * into, pace: 22, step)
    turn.follow(0.2 * Float(game.lean) + 0.1 * bend, pace: 20, step)
    pitch.follow(game.isOnFloor ? 0 : -0.022 * climb, pace: 18, step)
    skis.follow(game.isOnFloor ? 0 : -0.16 - 0.006 * climb, pace: 26, calm: 0.35, step)
    swing.follow(-0.06 * aside + 0.16 * Float(game.lean), pace: 9, calm: 0.2, step)
    trail.follow(0.035 * speed - 0.03 * climb, pace: 10, calm: 0.25, step)
    rattle = game.isOnFloor ? 0.012 * sin(clock * 47) * speed / 24 : 0

    let isJump = climb > Float(last.climb) + 3 && climb > 5
    if isJump { stretch = Spring(value: 0.12) }
    if isJump, !last.isOnFloor { flap.speed = 26 }
    if game.isOnFloor, game.impact > last.impact {
      let flat = min(0.25, Float(game.impact) / 14 * 0.2)
      stretch = Spring(value: -flat)
      // The pot goes down over her eyes and she goes down in the tub.
      lift.speed = -9 * flat
      pot.speed = -7 * flat
      brush.speed = 10 * flat
    }
    stretch.follow(0, pace: 17, calm: 0.69, step)
    flap.follow(game.isOnFloor ? 0 : -0.35, pace: 20, calm: 0.3, step)

    rider.follow(-0.28 * into, pace: 13, step)
    lift.follow(max(-0.05, min(0.14, -0.011 * climb)), pace: 16, calm: 0.5, step)
    pot.follow(max(0, min(0.16, -0.012 * climb)), pace: 13, calm: 0.4, step)
    pot.value = max(-0.09, pot.value)
    hold.follow(climb < -2 ? 1 : 0, pace: 15, calm: 0.8, step)
    rudder.follow(-0.45 * into, pace: 15, step)
    brush.follow(game.isOnFloor ? 0 : -0.03 * climb, pace: 14, calm: 0.4, step)

    let isAtEdge = game.isOnFloor && Self.secondsToEdge(game) < 0.4
    crouch.follow(isAtEdge ? 1 : 0, pace: 24, calm: 0.8, step)

    // More often the nearer the avalanche is, and never when she needs her eyes for a jump.
    let gap = Float(game.sled.z - game.avalanche)
    let near = max(0, min(1, (30 - gap) / 22))
    sinceLook += step
    let canLook = isDriving && game.isOnFloor && gap < 32 && Self.secondsToEdge(game) > 0.7
    if sinceLook > 5 - 3.4 * near { sinceLook = canLook ? 0 : sinceLook }
    // At the finish she turns round to see that somebody saw it.
    look.follow(canLook && sinceLook < 0.85 || game.status == .finished ? 1 : 0, pace: 17, calm: 0.75, step)
    fear += (near - fear) * min(1, 6 * step)

    cheer.follow(game.status == .finished ? 1 : 0, pace: 12, calm: 0.5, step)
    slump.follow(game.status == .over ? 1 : 0, pace: 9, calm: 0.7, step)
    let beat = cheer.value * sin(clock * 9)
    wave = 0.12 * beat
    hop = 0.16 * abs(beat)

    let wind = Float(game.wind)
    // The sail is open when it falls slower than gravity makes it fall.
    let falls = (climb - Float(last.climb)) / step
    let isHeld =
      game.changes.contains(.sail) && !game.isOnFloor && !last.isOnFloor && climb < 0 && falls > -32
      && !isMoved
    sail.follow(isHeld ? 1 : 0, pace: 18, calm: 0.55, step)
    sheet.follow(max(-0.5, min(0.5, 0.12 * wind)), pace: 8, calm: 0.4, step)
    flutter = sin(clock * 21)

    // Drawn stronger to the side than it is, so that one look is enough.
    let air = SIMD3<Float>(
      wind * 3.2 - aside * 0.5, -3 - climb * 0.6 + sin(clock * 5) * 0.8, -1 - speed * 0.6)
    var ahead = air.normalized
    for index in scarf.indices {
      let share = min(1, step * 26 / (1 + 0.5 * Float(index)))
      scarf[index] = (scarf[index] + (ahead - scarf[index]) * share).normalized
      ahead = scarf[index]
      // Waves that run outwards, and are larger at the end.
      let size = 0.07 * Float(index) * min(1, 0.3 + speed / 24)
      ahead += [sin(clock * 12 - Float(index) * 0.9) * size, cos(clock * 9 - Float(index)) * size, 0]
    }
  }

  /// Until the floor it is on ends.
  private static func secondsToEdge(_ game: Game) -> Double {
    let floor = game.track.floors.first {
      $0.start <= game.sled.z && game.sled.z <= $0.end && abs($0.centre.x - game.sled.x) <= $0.size.x / 2
    }
    guard let floor, floor.end < game.track.length else { return .infinity }
    return (floor.end - game.sled.z) / max(1, game.speed)
  }
}
