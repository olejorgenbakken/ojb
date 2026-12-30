import Driving
import Foundation
import Shapes

/// What is seen of the car, and not where the eye is. When one becomes another, the car cannot leave the picture, whatever it
/// does itself. Degrees and metres.
struct Aim: Equatable, Sendable {
  /// Where the eye is from the middle of the car. 0 is behind it, 90 to its right and 180 ahead of it, along the road.
  var yaw: Float
  var pitch: Float
  var away: Float
  /// Where the middle of the car is on the screen, as shares from the top left.
  var at: SIMD2<Float>
  /// Half the height of the view, one metre away.
  var half: Float
  var roll: Float = 0

  /// The middle of the car over its underside.
  static let middle = 0.7

  /// Where the eye is from the middle of the car: to the right, up and ahead.
  var eye: SIMD3<Float> {
    let (yaw, pitch) = (yaw * .pi / 180, pitch * .pi / 180)
    return [sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch)] * away
  }

  /// `over` is how many degrees higher the eye goes on the way, to pass over what stands beside the road.
  func to(_ other: Aim, _ share: Float, over: Float) -> Aim {
    func mix(_ from: Float, _ to: Float) -> Float { from + (to - from) * share }
    var turn = (other.yaw - yaw).remainder(dividingBy: 360)
    // Half a turn is always around the same side.
    if turn < -170 { turn += 360 }
    return Aim(
      yaw: yaw + turn * share, pitch: mix(pitch, other.pitch) + over * 4 * share * (1 - share), away: mix(away, other.away),
      at: at + (other.at - at) * share, half: mix(half, other.half), roll: mix(roll, other.roll))
  }
}

/// How the car is turned from how the road goes, in degrees: to the right, the nose down and over to the left. And metres that
/// it is down on its springs.
struct Twist: Equatable, Sendable {
  var turn: Float = 0
  var tip: Float = 0
  var lean: Float = 0
  var sink: Float = 0

  func to(_ other: Twist, _ share: Float) -> Twist {
    func mix(_ from: Float, _ to: Float) -> Float { from + (to - from) * share }
    return Twist(turn: mix(turn, other.turn), tip: mix(tip, other.tip), lean: mix(lean, other.lean), sink: other.sink)
  }

  /// What it is given by its own driving. The nose follows the jump.
  static func driven(_ game: Game) -> Twist {
    var nose = game.isOnPlatform ? 0 : Float(-atan2(game.climb, max(game.speed, 1))) * 0.6
    // It is seen from the side when it comes down from the ledge, so there it lands on all its wheels.
    if game.isArriving { nose *= Float(max(0, min(1, (game.car.y - game.track.platforms[0].top) / 1.8))) }
    // It goes down when it has leapt from the ledge, and up again.
    let hit = game.arrival == nil ? 0 : Float(max(0, min(1, game.impact / 14)))
    return Twist(tip: nose * 180 / .pi, lean: Float(game.lean) * 0.12 * 180 / .pi, sink: 0.12 * Float(game.crouch) + 0.2 * 4 * hit * (1 - hit))
  }
}

/// The way from one shot to the next.
struct Move: Sendable {
  /// What was seen and how the car was turned when it began, and how much of a page that was.
  let aim: Aim
  let twist: Twist
  let page: Float
  /// Where the car was, when it was not on the ledge that it goes to.
  let at: SIMD3<Double>?
  let way: Way
  var since = 0.0

  /// When each of the two moves, in seconds from the beginning.
  struct Way: Sendable {
    var camera: ClosedRange<Double>
    var over: Float = 0
    var car: ClosedRange<Double>
  }

  /// `edge` is how long the car still drives before it leaves the last ledge.
  static func way(from: Shot, to: Shot, edge: Double) -> Way {
    switch (from, to) {
    case (.driving, .workshop): Way(camera: 0.05...1.85, over: 16, car: 0...0.01)
    case (.driving, .fall): Way(camera: 0...1.3, over: 12, car: 0...0.01)
    case (.driving, .leap): Way(camera: max(0, edge - 0.35)...(max(0, edge - 0.35) + 1.1), car: 0...0.01)
    case (.edge, .driving): Way(camera: 0.02...1.15, over: 14, car: 0.12...0.5)
    case (_, .driving): Way(camera: 0.05...1.2, car: 0...0.2)
    case (.leap, .workshop): Way(camera: 0...1.2, over: 8, car: 0...1.2)
    case (_, .ledge): Way(camera: 0...0.95, over: 22, car: 0...0.24)
    default: Way(camera: 0...0.6, over: 8, car: 0...0.6)
    }
  }

  var isDone: Bool { since >= max(way.camera.upperBound, way.car.upperBound) }
  var share: Float { Self.ease(since, way.camera) }
  var turned: Float { Self.ease(since, way.car) }

  /// Slow at both ends, without a jerk.
  static func ease(_ time: Double, _ range: ClosedRange<Double>) -> Float {
    let share = max(0, min(1, (time - range.lowerBound) / (range.upperBound - range.lowerBound)))
    return Float(share * share * share * (share * (6 * share - 15) + 10))
  }
}

/// The car after the last fall. It hits the rock ahead and is thrown back, and the time slows down until it hangs in the air.
struct Fall: Sendable {
  private(set) var at: SIMD3<Double>
  private(set) var since = 0.0
  private var ahead: Double
  private var up: Double
  private let tip: Float
  /// The front of what is ahead, the free air to the side when there is rock where it is, and how far down it goes.
  private let wall: Double
  private let outside: Double?
  private let lowest: Double
  /// From which side it is seen, with nothing between.
  private(set) var yaw: Float = 0
  static let yaws: [Float] = [24, -24, 80, -80, 150, -150, 180]

  /// From the middle of the car to its front, and to its side with some air.
  private static let (long, wide) = (1.75, 1.8)

  init(_ game: Game, among rocks: [Rock.Solid]) {
    let car = game.car
    (at, ahead, up) = (car, game.speed, game.climb)
    tip = Twist.driven(game).tip
    let close = rocks.filter { $0.low.z < car.z + 30 && $0.high.z > car.z - 12 && abs(car.x - ($0.low.x + $0.high.x) / 2) < ($0.high.x - $0.low.x) / 2 + 12 }
    let under = close.filter { $0.low.x < car.x + Self.wide && $0.high.x > car.x - Self.wide }
    // What it can hit has its top over the car. What it can come down on has it below, or is too broad to get out of.
    func isBroad(_ rock: Rock.Solid) -> Bool { min(car.x - rock.low.x, rock.high.x - car.x) > 3.5 && rock.low.z < car.z && rock.high.z > car.z }
    func isHigh(_ rock: Rock.Solid) -> Bool { rock.high.y > car.y - 1 && !isBroad(rock) }
    let beside = under.first { isHigh($0) && $0.low.z < car.z && $0.high.z > car.z }
    outside = beside.map { car.x < ($0.low.x + $0.high.x) / 2 ? $0.low.x - Self.wide : $0.high.x + Self.wide }
    let front = under.filter { isHigh($0) && $0.low.z >= car.z }.map(\.low.z).min() ?? .infinity
    wall = max(car.z, front - Self.long)
    let end = min(wall, car.z + 12) + Self.long
    let ground = under.filter { !isHigh($0) && $0.low.z < end && $0.high.z > car.z - Self.long }.map(\.high.y).max() ?? -.infinity
    lowest = max(game.track.lowest(near: car.z) - 0.6 * game.track.biome.setting.depth, ground + 1.2)

    var there = self
    there.advance(by: Self.settled)
    let middle = there.at + [0, Double(Aim.middle), 0]
    yaw = Self.yaws.first { yaw in
      var aim = Pose.fall(1)
      aim.yaw = yaw
      let eye = middle + SIMD3<Double>(aim.eye)
      return !(0..<18).contains { step in
        let on = eye + (middle - eye) * Double(step) / 20
        return close.contains { $0.holds(on) }
      }
    } ?? Self.yaws[0]
  }

  /// In small steps, so that it is the same however often it is drawn.
  mutating func advance(by seconds: Double) {
    let step = 1.0 / 240
    for _ in 0..<Int((seconds / step).rounded()) {
      since += step
      let time = step * (1 - 0.985 * Double(Move.ease(since, 0...0.68)))
      up = max(-20, up - 40 * time)
      // It never comes to the ground.
      at.y += max(up, (lowest - at.y) * 8) * time
      at.z += ahead * time
      if let outside { at.x += (outside - at.x) * 8 * time }
      if at.z > wall { (at.z, ahead) = (wall, -4.5) }
    }
  }

  private func out(_ from: Double, _ to: Double) -> Float {
    let left = 1 - max(0, min(1, (since - from) / (to - from)))
    return Float(1 - left * left * left)
  }

  var twist: Twist {
    Twist(
      turn: 20 * out(0, 1.3) + Float(1.6 * sin(since * 0.5)), tip: tip + (-16 - tip) * out(0.08, 1.2),
      lean: 12 * out(0, 1.3) + Float(2 * sin(since * 0.7)))
  }

  /// The last part leaves the roof, from where the car is.
  var part: Transform {
    let away = out(0.05, 1.3) + Float(since) * 0.02
    return Transform(
      at: [1.5 * away, 1.3 + 1.2 * away, -1.35 * away], turn: 1.1 * away, pitch: 0.8 * away, roll: 0.6 * away, scale: [0.24, 0.24, 0.9])
  }

  func aim(_ shape: Float) -> Aim {
    var aim = Pose.fall(shape)
    aim.yaw = yaw
    return aim
  }

  static let settled = 3.0
  /// From platform 1, for a run that was over when the game was opened.
  static func cold(_ game: Game, among rocks: [Rock.Solid]) -> Fall {
    var game = game
    let edge = game.track.platforms[min(1, game.track.platforms.count - 1)]
    game.drop(at: [edge.centre.x, edge.top - 2, edge.end + 3.5])
    return Fall(game, among: rocks)
  }
}

/// The car after the last track. It does not brake, but leaves the ledge and stays in the air.
struct Flight: Sendable {
  private let from: SIMD3<Double>
  private let speed: Double
  private let edge: SIMD3<Double>
  private(set) var since = 0.0

  init(_ game: Game, from ledge: Ledge) { (from, speed, edge) = (game.car, max(12, game.speed), ledge.edge) }

  /// Seconds on the road before it leaves it.
  var untilEdge: Double { max(0, (edge.z - from.z) / speed) }
  mutating func advance(by seconds: Double) { since += seconds }

  private var share: Double { 1 - exp(-3 * max(0, since - untilEdge)) }
  /// It leaves as fast as it came, and is soon where the page has room for it.
  var at: SIMD3<Double> {
    let air = since - untilEdge
    let place = Pose(.leap)!.at
    let aside = from.x + (edge.x - from.x) * Double(Move.ease(since, 0...max(0.3, untilEdge)))
    guard air > 0 else { return [aside, from.y, from.z + speed * since] }
    let ahead = Double(place.z)
    return edge + [aside - edge.x, Double(place.y) * (1 - exp(-4 * air)), ahead * (1 - exp(-speed / ahead * air))]
  }
  func twist(_ goal: Pose) -> Twist { Twist().to(goal.twist, Float(share)) }
}
