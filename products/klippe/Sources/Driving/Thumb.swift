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

/// All fingers on a touch screen, and what each of them does. With two thumbs the first one steers, on either side, and one on
/// the other side jumps, and glides while it is held. Either way a flick of the one that steers jumps too.
public struct Hands: Equatable, Sendable {
  public var controls: PlayerSettings.Controls {
    didSet { if controls != oldValue { self = Hands(controls: controls, isWaiting: isWaiting) } }
  }
  /// The game stands still until the fingers are where `controls` needs them.
  public private(set) var isWaiting: Bool

  private var thumb = Thumb()
  private var steering: Int?
  /// The half of the screen it steers from. It is kept when the thumb is lifted for a moment, so that the other still jumps.
  private var steersRight: Bool?
  private var jumping: Set<Int> = []
  private var isJump = false
  /// The last jump was a flick, and is held by the thumb that made it.
  private var isFlicked = false

  public init(controls: PlayerSettings.Controls = .twoThumbs, isWaiting: Bool = false) {
    (self.controls, self.isWaiting) = (controls, isWaiting)
  }

  /// Forgets where the fingers are, but not which side steers.
  public mutating func wait() {
    let side = steersRight
    self = Hands(controls: controls, isWaiting: true)
    steersRight = side
  }

  /// Without fingers, for one who drives with keys.
  public mutating func goOn() { isWaiting = false }

  /// `width` is that of the screen, in points. The rest is as for `Thumb`.
  public mutating func touch(_ finger: Int, x: Double, y: Double, width: Double, at time: Double) {
    let isRight = x > width / 2
    if steering == nil, controls == .oneThumb || steersRight ?? isRight == isRight {
      (steering, steersRight) = (finger, isRight)
      thumb.touch(x: x, y: y, at: time)
    } else if controls == .twoThumbs {
      jumping.insert(finger)
      (isJump, isFlicked) = (true, false)
    }
    guard isWaiting, steering != nil, controls == .oneThumb || !jumping.isEmpty else { return }
    // What it took to get here is no jump.
    (isWaiting, isJump) = (false, false)
  }

  public mutating func move(_ finger: Int, x: Double, y: Double, width: Double, at time: Double) {
    if finger == steering {
      // Nothing is steered while the game stands still.
      if isWaiting { thumb.touch(x: x, y: y, at: time) } else { thumb.move(x: x, y: y, at: time) }
    } else if isWaiting, !jumping.contains(finger) {
      // It never left the screen when the game stopped.
      touch(finger, x: x, y: y, width: width, at: time)
    }
  }

  public mutating func lift(_ finger: Int) {
    jumping.remove(finger)
    guard finger == steering else { return }
    steering = nil
    thumb.lift()
  }

  /// What the car is to do now. A jump and a way moved are told once.
  public mutating func input() -> Input {
    var input = thumb.input()
    if controls == .twoThumbs {
      if input.jump { isFlicked = true }
      input.glide = !jumping.isEmpty || isFlicked && input.glide
    }
    input.jump = input.jump || isJump
    isJump = false
    return input
  }
}
