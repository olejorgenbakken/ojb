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

/// All fingers on a touch screen, and what each of them does. With two thumbs the one that came first steers, wherever it is, and
/// the next one jumps, wherever it is, and glides while it is held. Either way a flick of the one that steers jumps too.
public struct Hands: Equatable, Sendable {
  public var controls: PlayerSettings.Controls {
    didSet { if controls != oldValue { self = Hands(controls: controls, isWaiting: isWaiting) } }
  }
  /// The game stands still until the fingers are where `controls` needs them.
  public private(set) var isWaiting: Bool

  /// A thumb that has not moved this many points has not steered.
  static let still = 6.0
  /// The other thumb takes over the steering when it has moved this many points alone.
  static let takeOver = 12.0
  /// A tap is lifted within this many seconds.
  static let tapTime = 0.3

  private struct Place: Equatable { var x, y, time: Double }

  private var thumb = Thumb()
  private var steering: Int?
  /// The one that steered when the game stopped, until it is lifted. It may never leave the screen.
  private var steeredBefore: Int?
  /// Where the one that steers came down, for as long as it may be a tap.
  private var tapped: Place?
  private var jumping: [Int: Place] = [:]
  /// Where each finger is, from the left. It is kept when the game stops.
  private var across: [Int: Double] = [:]
  /// When the last one was lifted.
  private var liftedAt = -Double.infinity
  private var isJump = false
  /// The last jump was a flick, and is held by the thumb that made it.
  private var isFlicked = false

  public init(controls: PlayerSettings.Controls = .twoThumbs, isWaiting: Bool = false) {
    (self.controls, self.isWaiting) = (controls, isWaiting)
  }

  /// Forgets where the fingers are, but not which one steers.
  public mutating func wait() {
    let (before, across, liftedAt) = (steering ?? steeredBefore, across, liftedAt)
    self = Hands(controls: controls, isWaiting: true)
    (steeredBefore, self.across, self.liftedAt) = (before, across, liftedAt)
  }

  /// Which thumbs are on a screen that is so wide. One thumb is enough for both when it drives alone.
  public func thumbs(in width: Double) -> (left: Bool, right: Bool) {
    guard controls == .twoThumbs, across.count < 2 else { return (!across.isEmpty, !across.isEmpty) }
    return (across.values.contains { $0 < width / 2 }, across.values.contains { $0 >= width / 2 })
  }

  public struct Missing: Equatable, Sendable {
    public var left = false
    public var right = false
    public init() {}
  }

  /// The thumbs it waits for on such a screen. One that drives alone can be anywhere, and is asked for at the right.
  public func missing(in width: Double) -> Missing {
    var missing = Missing()
    guard isWaiting else { return missing }
    let down = thumbs(in: width)
    (missing.left, missing.right) = (controls == .twoThumbs && !down.left, !down.right)
    return missing
  }

  /// Seconds without a finger until the button for pause is shown. The thumbs are often lifted for a moment.
  static let resting = 0.5

  /// No finger is on the screen, and has not been for a while.
  public func areResting(at time: Double) -> Bool { across.isEmpty && time - liftedAt >= Self.resting }

  /// Without fingers, for one who drives with keys.
  public mutating func goOn() { (isWaiting, steeredBefore) = (false, nil) }

  /// As for `Thumb`.
  public mutating func touch(_ finger: Int, x: Double, y: Double, at time: Double) {
    across[finger] = x
    let place = Place(x: x, y: y, time: time)
    if steering == nil, controls == .oneThumb || steeredBefore ?? finger == finger {
      steer(finger, from: place)
    } else if controls == .twoThumbs {
      jumping[finger] = place
      (isJump, isFlicked) = (true, false)
    }
    // Two others came. The first of them steers.
    if isWaiting, steering == nil, jumping.count > 1, let first = jumping.min(by: { $0.value.time < $1.value.time }) {
      steer(first.key, from: first.value)
    }
    guard isWaiting, steering != nil, controls == .oneThumb || !jumping.isEmpty else { return }
    // What it took to get here is no jump.
    (isWaiting, isJump, tapped, steeredBefore) = (false, false, nil, nil)
  }

  /// One that was put down before the car went. It does what it would have done, but coming down was no jump.
  public mutating func hold(_ finger: Int, x: Double, y: Double, at time: Double) {
    touch(finger, x: x, y: y, at: time)
    (isJump, tapped) = (false, nil)
  }

  private mutating func steer(_ finger: Int, from place: Place) {
    jumping[finger] = nil
    (steering, tapped) = (finger, place)
    thumb.touch(x: place.x, y: place.y, at: place.time)
  }

  public mutating func move(_ finger: Int, x: Double, y: Double, at time: Double) {
    across[finger] = x
    if finger == steering {
      // Nothing is steered while the game stands still.
      if isWaiting { return steer(finger, from: Place(x: x, y: y, time: time)) }
      thumb.move(x: x, y: y, at: time)
      if let place = tapped, max(abs(x - place.x), abs(y - place.y)) >= Self.still { tapped = nil }
    } else if let place = jumping[finger] {
      // The one that steered is lifted, so this one does when it moves. What it held it still holds.
      if steering != nil { jumping[finger]?.x = x }
      guard steering == nil, !isWaiting, abs(x - place.x) >= Self.takeOver else { return }
      steer(finger, from: Place(x: x, y: y, time: time))
      (tapped, isFlicked) = (nil, true)
    } else if isWaiting {
      // It never left the screen when the game stopped.
      touch(finger, x: x, y: y, at: time)
    }
  }

  public mutating func lift(_ finger: Int, at time: Double) {
    (jumping[finger], across[finger], liftedAt) = (nil, nil, time)
    if finger == steeredBefore { steeredBefore = nil }
    guard finger == steering else { return }
    isFlicked = false
    // Alone on the screen, and gone again before it moved: a jump, and nothing steered.
    if controls == .twoThumbs, !isWaiting, jumping.isEmpty, let tapped, time - tapped.time <= Self.tapTime {
      (isJump, isFlicked) = (true, false)
    }
    (steering, tapped) = (nil, nil)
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
