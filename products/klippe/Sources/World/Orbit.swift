import Driving
import Foundation

/// How the car in the workshop is seen when it is turned by hand. Only the car turns, on its stone, and the eye stays where it is.
/// Angles are in radians.
public struct Orbit: Equatable, Sendable {
  public struct View: Equatable, Sendable {
    /// 0 is with its back to the eye.
    public var yaw: Double
    /// A share of the usual distance.
    public var zoom: Double
  }

  public static let home = View(yaw: 150 * .pi / 180, zoom: 1)
  /// How far down the eye looks.
  static let pitch = 11 * Double.pi / 180
  /// Further than `zooms` it goes slower, and never past `most`, where the eye is still well clear of the car.
  private static let (zooms, most) = (0.6...1.3, 0.45...1.6)
  /// How much it turns for each point the hand moves.
  private static let pace = 0.0075
  /// How long it coasts, in seconds, and how fast at the most.
  private static let coast = 0.325
  private static let fastest = 8.0
  /// How hard it is pulled to where it is going.
  private static let pull = 9.0

  public private(set) var view = home
  private var speed = View(yaw: 0, zoom: 0)
  private var goal: Double?
  public private(set) var isHeld = false
  /// Seconds since the car was touched.
  public private(set) var sinceTouch = Double.infinity

  /// How it stood when the workshop was entered.
  private var entered = home.yaw
  /// Whole rounds one way since then. What is turned back is taken off again.
  public var rounds: Int { Int(abs(view.yaw - entered) / (2 * .pi) + 1e-9) }

  public init() {}

  public mutating func enter() { entered = goal ?? view.yaw }

  // MARK: By hand

  private mutating func touch() {
    (goal, sinceTouch) = (nil, 0)
    speed = View(yaw: 0, zoom: 0)
  }

  public mutating func hold() {
    touch()
    isHeld = true
  }

  /// In points to the right. The near side of the car follows the hand.
  public mutating func drag(_ across: Double) {
    // A hand that only goes up or down turns nothing.
    guard across != 0 else { return }
    touch()
    view.yaw -= across * Self.pace
  }

  /// With the speed of the hand when it let go, in points a second.
  public mutating func release(_ across: Double = 0) {
    isHeld = false
    speed.yaw = max(-Self.fastest, min(Self.fastest, -across * Self.pace))
  }

  /// More than 1 is closer.
  public mutating func pinch(_ by: Double) {
    touch()
    let zoom = view.zoom / pow(max(0.2, by), Self.zooms.contains(view.zoom) ? 1 : 0.35)
    view.zoom = max(Self.most.lowerBound, min(Self.most.upperBound, zoom))
  }

  /// A part of a whole turn, for keys and for VoiceOver.
  public mutating func turn(by angle: Double) {
    let from = goal ?? view.yaw
    touch()
    goal = from + angle
  }

  public mutating func reset() {
    touch()
    isHeld = false
    // The shortest way around.
    goal = view.yaw + (Self.home.yaw - view.yaw).remainder(dividingBy: 2 * .pi)
  }

  // MARK: Time

  /// With Reduce Motion it is there at once, and stops when the hand does. How it was turned stays, and the distance
  /// goes back, or there would not be room for the signs around it.
  public mutating func advance(by step: Double, isStill: Bool) {
    sinceTouch += step
    guard !isHeld, step > 0 else { return }
    let isLeft = sinceTouch > 0.25
    if isStill {
      if let goal { view.yaw = goal }
      (goal, speed) = (nil, View(yaw: 0, zoom: 0))
      if isLeft { view.zoom = Self.home.zoom }
      return
    }
    if let goal {
      spring(\.yaw, to: goal, step)
      if abs(view.yaw - goal) < 0.002 { (view.yaw, self.goal, speed.yaw) = (goal, nil, 0) }
    } else {
      let kept = exp(-step / Self.coast)
      view.yaw += speed.yaw * Self.coast * (1 - kept)
      speed.yaw = abs(speed.yaw) < 0.02 ? 0 : speed.yaw * kept
    }
    guard isLeft else { return }
    spring(\.zoom, to: Self.home.zoom, step)
    if abs(view.zoom - Self.home.zoom) < 0.002 { (view.zoom, speed.zoom) = (Self.home.zoom, 0) }
  }

  /// Nothing moves any more, so the signs around the car can be put up.
  public var isAtRest: Bool {
    !isHeld && sinceTouch > 0.25 && goal == nil && speed.yaw == 0 && view.zoom == Self.home.zoom
  }

  /// Goes there without going past it.
  private mutating func spring(_ path: WritableKeyPath<View, Double>, to goal: Double, _ step: Double) {
    let (away, kept) = (view[keyPath: path] - goal, exp(-Self.pull * step))
    let push = speed[keyPath: path] + Self.pull * away
    view[keyPath: path] = goal + (away + push * step) * kept
    speed[keyPath: path] = (speed[keyPath: path] - Self.pull * push * step) * kept
  }
}

/// What the workshop shows besides the car as it is.
public struct Bench: Sendable {
  public var view: Orbit.View
  public var stand: Stand
  /// What is selected, and the car with it.
  public var selected: Upgrade?
  public var wanted: Game?
  /// The car itself is.
  public var isCarSelected: Bool

  public init(
    view: Orbit.View = Orbit.home, stand: Stand = .phone, selected: Upgrade? = nil, wanted: Game? = nil, isCarSelected: Bool = false
  ) {
    (self.view, self.stand, self.selected, self.wanted, self.isCarSelected) = (view, stand, selected, wanted, isCarSelected)
  }
}
