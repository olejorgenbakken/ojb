/// One thumb on a touch screen. The car goes as far to a side as the thumb does, wherever it was put down, and stays there. A
/// flick upwards jumps, without lifting it. Held in the air the car glides when it can.
public struct Thumb: Equatable, Sendable {
  /// Metres to a side for each point. Two centimetres are the width of a road.
  static let metres = 0.05
  /// A flick goes this many points upwards in this many seconds.
  static let flick = 14.0
  static let flickTime = 0.1

  private struct Point: Equatable { let x, y, time: Double }

  /// Where it was in the last `flickTime`, and nothing when it is not there.
  private var points: [Point] = []
  private var moved = 0.0
  private var isJump = false
  /// It is still on its way up in a flick that has jumped.
  private var isSpent = false

  public init() {}

  /// Points to the right and downwards, and seconds.
  public mutating func touch(x: Double, y: Double, at time: Double) { (points, isSpent) = ([Point(x: x, y: y, time: time)], false) }

  public mutating func move(x: Double, y: Double, at time: Double) {
    guard let last = points.last else { return }
    // A flick is never quite straight, and must not steer on its way up or back. What is slower than one is
    // a thumb that trembles, and steers.
    let tremble = (time - last.time) * Self.flick / Self.flickTime
    if abs(last.y - y) <= max(abs(x - last.x), tremble) { moved += (x - last.x) * Self.metres }
    points.append(Point(x: x, y: y, time: time))
    points.removeAll { time - $0.time > Self.flickTime }
    let up = (points.map(\.y).max() ?? y) - y
    let aside = abs(x - (points.first?.x ?? x))
    if isSpent {
      // The next one begins when it has stopped or turned.
      if y > last.y || up < Self.flick / 4 { (points, isSpent) = ([Point(x: x, y: y, time: time)], false) }
    } else if up >= Self.flick, up > aside {
      (isJump, isSpent) = (true, true)
    }
  }

  /// The car stays where it was going.
  public mutating func lift() { points = [] }

  /// What the car is to do now. A flick and a way moved are told once.
  public mutating func input() -> Input {
    defer { (moved, isJump) = (0, false) }
    return Input(jump: isJump, glide: !points.isEmpty, moved: moved)
  }
}
