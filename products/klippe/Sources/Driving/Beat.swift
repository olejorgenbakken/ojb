/// How long each frame moves the game: whole steps, and as many each time, or it would be seen as a stutter. It goes by when a frame is
/// shown and not by when it is drawn, which is a little early or late each time.
public struct Beat: Sendable {
  private var last: Double?
  /// After this long it goes on from where it was.
  private static let longest = 0.25

  public init() {}

  /// What has taken time was not a part of any movement, and the next frame is as after any other.
  public mutating func skip() { last = nil }

  /// `shown` is when the frame is seen and `each` how long the screen shows one, in seconds.
  public mutating func step(to shown: Double, each: Double) -> Double {
    let usual = max(1, (each / Game.step).rounded())
    guard let before = last else {
      last = shown
      return usual * Game.step
    }
    let from = max(before, shown - Self.longest)
    let steps = (shown - from) / Game.step
    // As usual until it is well past half a step off, so that it does not go back and forth on a screen that is no whole number of them.
    let time = max(0, abs(steps - usual) < 0.75 ? usual : steps.rounded()) * Game.step
    last = from + time
    return time
  }
}
