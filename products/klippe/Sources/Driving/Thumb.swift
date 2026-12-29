/// One thumb on a touch screen. It steers while it is dragged to a side, wherever it was put down, and the car jumps when
/// it is lifted. Held again in the air it steers, and glides when the car can.
public struct Thumb: Equatable, Sendable {
  /// How far from where it was put down it steers all it can, in points.
  static let reach = 56.0

  private var start: Double?
  private var place = 0.0
  private var isLifted = false

  public init() {}

  public mutating func touch(at x: Double) { (start, place) = (x, x) }

  public mutating func move(to x: Double) {
    guard let start else { return }
    place = x
    // The start follows a thumb that goes on, so that the other way is never far.
    self.start = max(x - Self.reach, min(x + Self.reach, start))
  }

  public mutating func lift() {
    guard start != nil else { return }
    (start, isLifted) = (nil, true)
  }

  /// Taken away by the system, and not by the player.
  public mutating func cancel() { start = nil }

  /// What the car is to do now. A lift is told once.
  public mutating func input() -> Input {
    defer { isLifted = false }
    return Input(steer: start.map { (place - $0) / Self.reach } ?? 0, jump: isLifted, glide: start != nil)
  }
}
