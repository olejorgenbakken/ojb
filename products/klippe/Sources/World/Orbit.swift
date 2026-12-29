import Driving
import Foundation

/// How the car in the workshop is seen: turned by hand, and by itself to where a part belongs. The hand always wins.
/// Angles are in radians. From straight ahead of the car `yaw` is 0, and more is to its left.
public struct Orbit: Equatable, Sendable {
  public struct View: Equatable, Sendable {
    public var yaw: Double
    public var pitch: Double
    /// A share of the distance where all of the car fits.
    public var zoom: Double
  }

  public static let home = View(yaw: 27 * .pi / 180, pitch: 39 * .pi / 180, zoom: 1)
  /// Never so low that the end of the floor is seen.
  private static let pitches = (15 * Double.pi / 180)...(60 * Double.pi / 180)
  private static let zooms = 0.55...1.25
  /// How much it turns for each point the hand moves.
  private static let pace = 0.0075
  /// How long it coasts, in seconds, and how fast at the most.
  private static let coast = 0.325
  private static let fastest = 8.0
  /// How hard it is pulled to where it is going.
  private static let pull = 9.0

  public private(set) var view = home
  private var speed = View(yaw: 0, pitch: 0, zoom: 0)
  private var goal: View?
  private var isHeld = false
  private var sinceTouch = Double.infinity
  /// By hand, since it last turned by itself.
  private var isTurned = false

  public init() {}

  // MARK: By hand

  private mutating func touch() {
    (goal, sinceTouch, isTurned) = (nil, 0, true)
    speed = View(yaw: 0, pitch: 0, zoom: 0)
  }

  public mutating func hold() {
    touch()
    isHeld = true
  }

  /// In points to the right and down. The near side of the car follows the hand.
  public mutating func drag(_ across: Double, _ down: Double) {
    touch()
    view.yaw += across * Self.pace
    view.pitch += down * Self.pace * (Self.pitches.contains(view.pitch) ? 1 : 0.35)
  }

  /// With the speed of the hand when it let go, in points a second.
  public mutating func release(_ across: Double = 0, _ down: Double = 0) {
    isHeld = false
    speed.yaw = max(-Self.fastest, min(Self.fastest, across * Self.pace))
    speed.pitch = max(-Self.fastest, min(Self.fastest, down * Self.pace))
  }

  /// More than 1 is closer.
  public mutating func pinch(_ by: Double) {
    touch()
    view.zoom /= pow(max(0.2, by), Self.zooms.contains(view.zoom) ? 1 : 0.35)
  }

  /// A part of a whole turn, for keys and for VoiceOver.
  public mutating func turn(by angle: Double) {
    let from = goal ?? view
    touch()
    goal = View(yaw: from.yaw + angle, pitch: from.pitch, zoom: from.zoom)
  }

  public mutating func reset() { go(to: Self.home) }

  // MARK: By itself

  /// Towards the side where the part is. Not while the player turns the car, and not later either.
  public mutating func look(at change: Change, level: Int = 1) {
    guard !isHeld, sinceTouch > 1 else { return }
    go(to: Self.view(of: change, level: level, from: view.yaw))
  }

  /// Back again, when the player has not turned it since.
  public mutating func lookAway() {
    if !isTurned { reset() }
  }

  private mutating func go(to new: View) {
    var new = new
    // The shortest way around.
    new.yaw = view.yaw + (new.yaw - view.yaw).remainder(dividingBy: 2 * .pi)
    (goal, isTurned, isHeld) = (new, false, false)
  }

  /// Where a part is seen best. The car is the same on both sides, so the nearest one is used.
  public static func view(of change: Change, level: Int, from yaw: Double = home.yaw) -> View {
    let (side, pitch, zoom): (Double, Double, Double) =
      switch change {
      case .turbo: (20, 35, 0.75)
      case .lamps: (10, 25, 0.7)
      case .steering: (25, 15, 0.75)
      case .splash: (60, 25, 0.85)
      // It is thin from ahead.
      case .sail: (70, 20, 0.9)
      case .wings: (25, 45, 1)
      case .airjump: (120, 20, 0.75)
      case .spoiler: (155, 30, 0.75)
      case .camper, .waterski: (40, 40, 0.8)
      case .nomad: (150, 35, 0.75)
      case .springs, .paper: (75, 15, 0.85)
      case .tripod: ([-135, 45, 135][max(0, min(2, level - 1))], 15, 0.8)
      default: change.kind == .consumable ? (160, 25, 0.75) : (15, 25, 0.7)
      }
    func away(_ side: Double) -> Double { abs((side * .pi / 180 - yaw).remainder(dividingBy: 2 * .pi)) }
    let nearest = change != .tripod && away(-side) < away(side) ? -side : side
    return View(yaw: nearest * .pi / 180, pitch: pitch * .pi / 180, zoom: zoom)
  }

  // MARK: Time

  /// With Reduce Motion it is there at once, and stops when the hand does.
  public mutating func advance(by step: Double, isStill: Bool) {
    guard !isHeld, step > 0 else { return }
    sinceTouch += step
    if isStill {
      if let goal { view = goal }
      (goal, speed) = (nil, View(yaw: 0, pitch: 0, zoom: 0))
      view.pitch = within(view.pitch, Self.pitches)
      view.zoom = within(view.zoom, Self.zooms)
      return
    }
    if let goal {
      spring(\.yaw, to: goal.yaw, step)
      spring(\.pitch, to: goal.pitch, step)
      spring(\.zoom, to: goal.zoom, step)
      return
    }
    let kept = exp(-step / Self.coast)
    view.yaw += speed.yaw * Self.coast * (1 - kept)
    speed.yaw *= kept
    if Self.pitches.contains(view.pitch) {
      view.pitch += speed.pitch * Self.coast * (1 - kept)
      speed.pitch *= kept
    } else {
      spring(\.pitch, to: within(view.pitch, Self.pitches), step)
    }
    if !Self.zooms.contains(view.zoom) { spring(\.zoom, to: within(view.zoom, Self.zooms), step) }
  }

  private func within(_ value: Double, _ range: ClosedRange<Double>) -> Double { max(range.lowerBound, min(range.upperBound, value)) }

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
  /// Where there is room for the car, as shares of the height from the top.
  public var room: ClosedRange<Double>
  /// And of the width from the left.
  public var across: ClosedRange<Double> = 0...1
  /// What is selected, and the car with it.
  public var selected: Change?
  public var wanted: Game?

  public init(
    view: Orbit.View = Orbit.home, room: ClosedRange<Double> = 0.09...0.37, selected: Change? = nil, wanted: Game? = nil
  ) {
    (self.view, self.room, self.selected, self.wanted) = (view, room, selected, wanted)
  }
}
