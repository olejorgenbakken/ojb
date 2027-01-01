import Driving
import Foundation
import Shapes

/// Follows the car from behind and above, and turns into a bend ahead of it. Calm: it answers to
/// everything a little, and to nothing at once.
public struct Camera: Equatable, Sendable {
  public private(set) var eye = SIMD3<Float>(0, 5, -7)
  public private(set) var right = SIMD3<Float>(1, 0, 0)
  public private(set) var up = SIMD3<Float>(0, 1, 0)
  public private(set) var forward = SIMD3<Float>(0, 0, 1)
  /// Half the width and height of the view, one metre away.
  public private(set) var half = SIMD2<Float>(0.3, 0.58)
  /// Where on the screen the way ahead is, from the middle, when only a part of the view is shown.
  public private(set) var shift = SIMD2<Float>.zero
  /// From the world to the screen: left-handed, z forward. The depth is 1 where it is nearest and 0 far away, since a number near 0 has
  /// more of what is after its point. The other way around the sheets of a sign were in front of each other in turn from 160 metres away.
  public private(set) var matrix = Transform()

  public static let near: Float = 0.1
  public static let far: Float = 900

  /// Off with Reduce Motion: the tilt and the wider view. What must be seen is the same.
  public var isLively = true

  /// Where it is on the track: across and up.
  private var onTrack = SIMD2<Double>(0, 5)
  /// Radians it tilts and widens. It is not shaken by a landing, since the car is.
  private var tilt = 0.0
  private var widening = 0.0
  /// How far the camera has pulled out with the speed, from 0 to 1.
  private var pace = 0.0
  private var lastZ = Double.infinity

  mutating func follow(_ game: Game, on path: Path, step: Double, shape: Float) {
    let car = game.car
    let curvature = game.track.curvature(at: car.z)
    // It is there at once when the car is put back after a fall.
    let isPutBack = car.z < lastZ
    let isSkipped = car.z > lastZ + 8
    func share(_ rate: Double) -> Double { isPutBack ? 1 : 1 - exp(-rate * step) }

    // The platforms and not the jump, so that a jump looks high and the landing stays still. It is
    // already on its way up or down to the next platform before the car is.
    let above = car.y - ground(at: car.z, by: car.x, on: game.road)
    let aim = ground(at: car.z + 3, by: car.x, on: game.road) + (above > 0 ? 0.45 * above : above)
    // Faster in a fall, to keep the car in view.
    onTrack.y += (aim + 5 - onTrack.y) * share(above < -0.5 ? 20 : 8)
    // Outwards in a bend, where the view turns away from the car.
    let middle = -40 * curvature
    onTrack.x += (car.x * 0.8 + middle - onTrack.x) * share(10)
    // Never so far to the side that the car leaves the view.
    onTrack.x = max(car.x + middle - 0.9, min(car.x + middle + 0.9, onTrack.x))

    tilt += ((isLively ? 2.4 * curvature : 0) - tilt) * share(4)
    // At once with a boost, and slowly back. It widens 14 degrees at the most.
    let wider = isLively ? 0.08 * min(1, max(0, game.speed - 24) / 5) + 0.17 * game.boosted : 0
    widening += (wider - widening) * share(wider > widening ? 9 : 3)
    lastZ = car.z

    let y = onTrack.y
    // Higher up in a slope, to see further down the road.
    let slope = max(0, game.track.steepness(at: car.z)) * 4
    // Close at the start. Farther and higher as the speed rises, and farther still on the way down.
    // The same seven metres as before in a tunnel, and after the finish, so the car stays in view.
    var wanted = game.status == .driving ? min(1, max(0, game.speed / 24)) : 0
    if let tunnel = game.track.tunnel, (tunnel.range.lowerBound - 16...tunnel.range.upperBound + 8).contains(car.z) {
      wanted = 0
    }
    // Back in before a choice, so that the other way stays behind the haze.
    if let choice = game.track.nextChoice, choice.z - car.z < 28 { wanted = 0 }
    pace += (wanted - pace) * (isSkipped ? 1 : share(8))
    let down = min(1, slope / 2)
    let back = 7 + 3.2 * pace + 1.6 * pace * down
    // As much further back as the view is narrower, so that the car is as large on every screen.
    let away = Double(Self.narrowing(shape) - 1)
    var eye = SIMD3(onTrack.x, y + 3 * slope + 0.5 * away + 0.7 * pace, car.z - back - 2.5 * slope - 7 * away)
    if let tunnel = game.track.tunnel {
      // Between the walls and under the roof, and on its way there a little before.
      let platform = game.track.platforms[tunnel.platform]
      let outside = max(0, tunnel.range.lowerBound - 1 - eye.z, eye.z - tunnel.range.upperBound - 1) * 0.4
      let room = platform.size.x / 2 - 0.6 + outside
      eye.x = max(platform.centre.x - room, min(platform.centre.x + room, eye.x))
      eye.y = min(eye.y, platform.top + Mountain.high - 0.6 + outside)
    }
    look(from: path.place(eye), at: path.place([eye.x, y - 4.7, car.z + 12]), shape: shape)
  }

  /// In the workshop the car is where the page has room for it, and is seen from ahead. It turns, and the eye only comes
  /// closer.
  mutating func stand(before car: SIMD3<Float>, heading: Float, on bench: Bench) {
    let (page, pitch) = (bench.stand, Float(Orbit.pitch))
    (tilt, widening, pace, lastZ) = (0, 0, 0, .infinity)
    half = page.size / (2 * page.focus)
    let away = 9.6 * Float(bench.view.zoom)
    let lower = pitch + atan((page.size.y / 2 - page.car.y) / page.focus)
    let (level, back) = (SIMD3<Float>(-cos(heading), 0, sin(heading)), SIMD3<Float>(-sin(heading), 0, -cos(heading)))
    let middle = Float(Aim.middle)
    eye = car + level * ((page.size.x / 2 - page.car.x) / page.focus * away) - back * (cos(pitch) * away) + [0, middle + sin(pitch) * away, 0]
    (forward, right) = (back * cos(lower) - [0, sin(lower), 0], level)
    up = forward.cross(right)
    setMatrix()
  }

  /// How far ahead of the car, towards the eye, the ground it stands on is seen at this place down the screen.
  func reach(to y: Float, on page: Stand, from car: SIMD3<Float>, heading: Float) -> Float {
    let way = forward + up * ((page.size.y / 2 - y) / page.focus)
    // The top of the ledge is a hair under the wheels.
    let there = eye + way * ((eye.y - car.y + 0.01) / max(0.01, -way.y))
    return (there - car).dot([sin(heading), 0, cos(heading)])
  }

  /// The same view, told by the car. `middle` is the middle of it.
  func aim(at middle: SIMD3<Float>, heading: Float) -> Aim {
    let (off, ahead, side) = (eye - middle, SIMD3<Float>(sin(heading), 0, cos(heading)), SIMD3<Float>(cos(heading), 0, -sin(heading)))
    let depth = -off.dot(forward), degrees = 180 / Float.pi
    return Aim(
      yaw: atan2(off.dot(side), -off.dot(ahead)) * degrees, pitch: asin(off.y / off.length) * degrees, away: off.length,
      at: [(1 - off.dot(right) / (depth * half.x)) / 2, (1 + off.dot(up) / (depth * half.y)) / 2],
      half: half.y, roll: atan2(-right.y, up.y) * degrees)
  }

  /// And back again. The eye is never lower than `lowest`, which is told how far to the right of the car and ahead of it is.
  mutating func hold(
    _ middle: SIMD3<Float>, as aim: Aim, heading: Float, shape: Float, lowest: (_ right: Float, _ ahead: Float) -> Float
  ) {
    (tilt, widening, pace, lastZ) = (0, 0, 0, .infinity)
    let turn = Float.pi / 180
    let (from, roll) = (aim.eye, aim.roll * turn)
    let (ahead, side) = (SIMD3<Float>(sin(heading), 0, cos(heading)), SIMD3<Float>(cos(heading), 0, -sin(heading)))
    eye = middle + side * from.x + ahead * from.z
    eye.y = max(lowest(from.x, from.z), middle.y + from.y)
    half = [aim.half * shape, aim.half]
    // Where the car is on the screen says which way the eye looks.
    let on = SIMD2((2 * aim.at.x - 1) * half.x, (1 - 2 * aim.at.y) * half.y)
    let seen = SIMD3(on.x * cos(roll) + on.y * sin(roll), on.y * cos(roll) - on.x * sin(roll), 1).normalized
    let to = (middle - eye).normalized
    let lower = asin(max(-1, min(1, to.y / hypot(seen.y, seen.z)))) - atan2(seen.y, seen.z)
    let way = atan2(to.x, to.z) - atan2(seen.x, seen.z * cos(lower) - seen.y * sin(lower))
    forward = [sin(way) * cos(lower), sin(lower), cos(way) * cos(lower)]
    let level = SIMD3<Float>(cos(way), 0, -sin(way))
    right = level * cos(roll) - forward.cross(level) * sin(roll)
    up = forward.cross(right)
    setMatrix()
  }

  /// On the front page and the end page the eye stands still, and the car is where the words are not.
  mutating func look(at pose: Pose, from edge: Transform, shape: Float) {
    (tilt, widening, pace, lastZ) = (0, 0, 0, .infinity)
    (eye, half) = (edge.point(pose.eye), Pose.half(shape))
    let ahead = (edge.point(pose.look) - eye).normalized
    let level = SIMD3<Float>(0, 1, 0).cross(ahead).normalized
    let aside = (shape < 1 ? pose.high : shape > 1 ? pose.wide : Pose.square) * 2 - 1
    forward = (ahead - level * (aside.x * half.x) + ahead.cross(level) * (aside.y * half.y)).normalized
    right = (level - forward * level.dot(forward)).normalized
    up = forward.cross(right)
    setMatrix()
  }

  /// The same eye, with all it sees smaller, and what was seen at `focus` moved to another place on the screen.
  mutating func shift(scale: Float, focus: SIMD2<Float>, to place: SIMD2<Float>) {
    // Counted up from the middle, and not down from the top.
    shift = ((place * 2 - 1) - (focus * 2 - 1) * scale) * [1, -1]
    half /= scale
    setMatrix()
  }

  /// How many times narrower the view is than 60 degrees up and down gives. Past 16 to 10 it is never wider than 85 degrees, or
  /// all that is far away would be small. A screen wider than any phone gets more at the sides again.
  private static func narrowing(_ shape: Float) -> Float { max(1, tan(.pi / 6) * min(shape, 2.2) / 0.924) }

  private mutating func look(from eye: SIMD3<Float>, at target: SIMD3<Float>, shape: Float) {
    self.eye = eye
    forward = (target - eye).normalized
    let level = SIMD3(0, 1, 0).cross(forward).normalized
    right = level * Float(cos(tilt)) - forward.cross(level) * Float(sin(tilt))
    up = forward.cross(right)
    let height = tan((Float.pi / 3 + Float(widening)) / 2) / Self.narrowing(shape)
    half = [height * shape, height]
    setMatrix()
  }

  private mutating func setMatrix() {
    let depth = -Self.near / (Self.far - Self.near)
    let look = Transform(
      [right.x, up.x, forward.x, 0], [right.y, up.y, forward.y, 0], [right.z, up.z, forward.z, 0],
      [-right.dot(eye), -up.dot(eye), -forward.dot(eye), 1])
    matrix =
      Transform(
        [1 / half.x, 0, 0, 0], [0, 1 / half.y, 0, 0], [shift.x, shift.y, depth, 1],
        [0, 0, -Self.far * depth, 0]) * look
  }

  /// The top of the platform there, and an even slope across a gap.
  private func ground(at z: Double, by x: Double, on platforms: [Box]) -> Double {
    // Where ways part, the one in the middle can be higher or lower than the others and begin later, and only the one the car is at counts.
    func own(_ one: Box, among all: [Box]) -> Box {
      all.filter { $0.start < one.end && $0.end > one.start }.min { abs($0.centre.x - x) < abs($1.centre.x - x) } ?? one
    }
    let (behind, ahead) = (platforms.filter { $0.start <= z }, platforms.filter { $0.start > z })
    let before = behind.last.map { own($0, among: behind) } ?? platforms[0]
    guard z > before.end, let after = ahead.first.map({ own($0, among: ahead) }) else { return before.top }
    let share = (z - before.end) / (after.start - before.end)
    return before.top + (after.top - before.top) * share
  }
}
