import Foundation

/// How the nut falls to the ground in the workshop and comes to rest there, worked out before it is let go. It is a stiff body in the
/// plane it tips over in: its hole points up on the thread, and towards the eye when it stands on one of its six sides. All lengths are in
/// widths of the nut as it lies there, so it is the same on every screen and at any number of frames.
struct Tumble: Sendable {
  /// How far over its place the middle is, how far it has tipped, in radians, and how far it is ahead of its place.
  struct Pose: Sendable { var up = 0.0, tip = 0.0, ahead = 0.0 }

  /// From the middle to the side it stands on, and to each end of the hole.
  private static let (tall, thick) = (0.5, Double(Nut.Body.brass.high) / 2)
  private static let inertia = (tall * tall + thick * thick) / 3
  /// How much of the speed is left after it has hit, and how well the stone holds.
  private static let (springs, grip) = ([0.28, 0.24, 0.32, 0.2, 0.36], 0.5)
  /// How far it can be from standing when an edge touches, both ways: about where its middle is right over that edge, or it would be thrown
  /// around.
  private static let shorts = stride(from: 0.4, through: 0.52, by: 0.005).flatMap { [$0, -$0] }
  /// Slower than this it does not come up again.
  private static let least = 5.0
  private static let step = 1.0 / 1920
  /// One pose is kept for so many steps.
  private static let kept = 8

  /// Seconds until it first touches.
  let falls: Double
  /// Seconds until it is at rest.
  let lasts: Double
  /// When it hits the ground, and how hard, as a share of the first time.
  let hits: [(at: Double, force: Double)]
  private let (height, pull, turns): (Double, Double, Double)
  private let after: [Pose]
  /// How far ahead of its place it is let go, so that it ends right there.
  private let start: Double

  /// From `height` over its place, with what pulls it down in widths a second, each second. It leaves the thread with a slow turn, and of all
  /// the turns it can have the one is chosen that brings it to rest on its side, and not on an end, soonest.
  init(from height: Double, pull: Double) {
    var best: (falls: Double, spin: Double, path: [Pose], hits: [(at: Double, force: Double)])?
    for spring in Self.springs {
      for short in Self.shorts {
        let up = Self.tall * cos(short) + Self.thick * abs(sin(short)) - Self.tall
        let falls = (2 * max(0.01, height - up) / pull).squareRoot()
        let spin = (.pi / 2 - short) / falls
        guard let (path, hits) = Self.rest(from: Pose(up: up, tip: .pi / 2 - short), speed: -pull * falls, spin: spin, pull: pull, spring: spring) else { continue }
        if path.count < best?.path.count ?? .max { best = (falls, spin, path, hits) }
      }
      if best != nil { break }
    }
    (self.height, self.pull) = (height, pull)
    let found = best ?? ((2 * height / pull).squareRoot(), .pi / 2 / (2 * height / pull).squareRoot(), [Pose(tip: .pi / 2)], [])
    (falls, turns, after) = (found.0, found.1, found.2)
    lasts = falls + Double(after.count - 1) * Self.step * Double(Self.kept)
    start = -(after.last?.ahead ?? 0)
    let hardest = found.3.first?.force ?? 1
    hits = [(falls, 1)] + found.3.dropFirst().map { (found.0 + $0.at, $0.force / hardest) }
  }

  func pose(at time: Double) -> Pose {
    guard time >= falls else { return Pose(up: height - pull * time * time / 2, tip: turns * time, ahead: start) }
    let place = (time - falls) / Self.step / Double(Self.kept)
    guard place < Double(after.count - 1) else { return Pose(tip: .pi / 2) }
    let (one, two, share) = (after[Int(place)], after[Int(place) + 1], place - place.rounded(.down))
    return Pose(
      up: one.up + (two.up - one.up) * share, tip: one.tip + (two.tip - one.tip) * share, ahead: start + one.ahead + (two.ahead - one.ahead) * share)
  }

  /// How far its lowest point is over the ground.
  static func clearance(_ pose: Pose) -> Double { pose.up + tall - thick * abs(sin(pose.tip - .pi / 2)) - tall * abs(cos(pose.tip - .pi / 2)) }

  /// From the first touch until it stands on its side, or nothing when it does not, or takes too long.
  private static func rest(
    from first: Pose, speed: Double, spin: Double, pull: Double, spring: Double
  ) -> (path: [Pose], hits: [(at: Double, force: Double)])? {
    var (y, z, tip) = (first.up + tall, 0.0, first.tip)
    var (down, along, turn) = (speed, 0.0, spin)
    var path = [first], hits: [(at: Double, force: Double)] = []
    var quiet = 0
    for count in 1...Int(0.8 / step) {
      let (c, s) = (cos(tip), sin(tip))
      for side in [-tall, tall] {
        for end in [-thick, thick] {
          // From the middle to a corner: up, and ahead.
          let (up, ahead) = (end * c - side * s, end * s + side * c)
          guard y + up <= 0 else { continue }
          let into = down - turn * ahead
          guard into < 0 else { continue }
          if into < -1.5, count - Int((hits.last?.at ?? -1) / step) > 24 { hits.append((Double(count - 1) * step, -into)) }
          let push = -(1 + (into < -least ? spring : 0)) * into / (1 + ahead * ahead / inertia)
          down += push
          turn -= push * ahead / inertia
          // The stone holds it back from sliding, and that turns it too.
          let hold = max(-grip * push, min(grip * push, -(along + turn * up) / (1 + up * up / inertia)))
          along += hold
          turn += hold * up / inertia
        }
      }
      down -= pull * step
      (y, z, tip) = (y + down * step, z + along * step, tip + turn * step)
      let low = y - tall * abs(sin(tip)) - thick * abs(cos(tip))
      if low < 0 { y -= low }
      if count.isMultiple(of: kept) { path.append(Pose(up: y - tall, tip: tip, ahead: z)) }
      // It fell over.
      if abs(tip - .pi / 2) > 0.7 { return nil }
      let isFlat = abs(tip - .pi / 2) < 0.012 && y - tall < 0.01 && (down * down + along * along + inertia * turn * turn) < 0.12
      quiet = isFlat ? quiet + 1 : 0
      if quiet > 20 {
        path.append(Pose(tip: .pi / 2, ahead: z))
        return (path, hits)
      }
    }
    return nil
  }
}
