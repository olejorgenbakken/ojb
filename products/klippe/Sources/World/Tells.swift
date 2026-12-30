import Driving
import Foundation
import Shapes

/// What a track tells of itself where it is chosen: the nuts it pays, cut in a nut on a thread, and the wind on a windsock. Both hang from
/// the upper edge of its picture as they do from the edge of the screen while driving, and go with it to the top of the page.
struct Tells: Sendable {
  let page: Outlook.Page
  let index: Int
  let count: Int
  let area: Area
  let wind: Double
  /// What the nut has said, and how far it has turned to the new number, from 0 to 1.
  let pay: (from: Int, to: Int, turned: Float)

  /// How long the sock is, in points on a phone.
  private static let long: Float = 78
  /// Metres before the eye. Nothing of the world is nearer.
  private static let away: Float = 3

  /// Where a picture hangs: its middle, and the way right, up and from the eye, with how much a point is there.
  struct Hold {
    let place: Transform
    let point: Float
    /// Which part of the page is in its middle.
    let middle: SIMD2<Float>

    /// All of the page, right before the eye.
    init(_ camera: Camera, of page: Outlook.Page) {
      place = Transform(SIMD4(camera.right, 0), SIMD4(camera.up, 0), SIMD4(camera.forward, 0), SIMD4(camera.eye + camera.forward * Tells.away, 1))
      (point, middle) = (2 * camera.half.x * Tells.away / page.size.x, page.size / 2)
    }
    /// A board that hangs further away. When it hangs in front of all, it comes as near as the page and looks the same.
    init(_ board: Transform, around area: Area, of page: Outlook.Page, nearer camera: Camera? = nil) {
      let (right, up, out, at) = (board.x.xyz, board.y.xyz, board.z.xyz, board.w.xyz)
      var (origin, wide) = (at, right.length / (area.size.x * page.size.x))
      if let camera {
        let share = Tells.away / (at - camera.eye).dot(camera.forward)
        (origin, wide) = (camera.eye + (at - camera.eye) * share, wide * share)
      }
      place = Transform(SIMD4(right.normalized, 0), SIMD4(up.normalized, 0), SIMD4(-out.normalized, 0), SIMD4(origin, 1))
      (point, middle) = (wide, area.middle * page.size)
    }
  }

  /// `open` is how far it has come from its picture to the page, from 0 to 1, and `up` how many points it is above its place.
  func drawn(on hold: Hold, open: Float, up: Float = 0, clock: Double, dark: Float, half: SIMD2<Float>) -> [Batch] {
    let point = hold.point
    func between(_ value: (Bool) -> Float) -> Float { value(false) + (value(true) - value(false)) * open }
    let scale = between { page.scale * ($0 ? 1 : page.fits(count)) }
    func inset(_ isOpen: Bool) -> Outlook.Page.Inset { page.inset(index, of: count, isOpen: isOpen) }
    func corner(_ isOpen: Bool) -> Area { isOpen ? .all : area }
    let edge = between { corner($0).low.y * page.size.y } - up
    let top = between { corner($0).low.y * page.size.y + inset($0).top } - up
    /// From points down the page to where it hangs.
    func at(_ x: Float, _ y: Float) -> SIMD3<Float> { [(x - hold.middle.x) * point, (hold.middle.y - y) * point, 0] }
    /// How far to the side it is seen, or all of it would only be turned away at the edges.
    func aside(_ x: Float) -> Float { atan2((x / page.size.x * 2 - 1) * half.x, 1) }

    let room = SIMD2<Float>(Outlook.Page.nut, Outlook.Page.nutHigh) * scale
    let x = between { corner($0).low.x * page.size.x + inset($0).leading } + room.x / 2
    let middle = top + room.y / 2
    // A wide view stretches what is far to the side, so it is smaller there and looks as large.
    let turned = aside(x)
    let (wide, high) = (room.x * cos(turned), room.y * cos(turned))
    /// Its front is where it hangs, and all else behind.
    func behind(_ y: Float) -> SIMD3<Float> { at(x, y) + SIMD3(sin(turned), 0, cos(turned)) * (wide / 2 * point) }
    let end = middle + high / 2 + 5 * scale - edge
    var batches = Hanging.thread(
      hold.place * Transform(at: behind(edge)), long: end * point, wide: wide * 0.6 * point,
      under: [((middle - high / 2 - edge) * point)...((middle + high / 2 - edge) * point)], size: wide * 2 * point, dark: dark)
    let faces = pay.turned < 1 ? [0: "\(pay.from)", 1: "\(pay.to)"] : [0: "\(pay.to)"]
    let isTurning = pay.turned < 1
    batches += Nut.drawn(
      faces, at: hold.place * Transform(at: behind(middle)) * Transform(turn: turned), size: wide * point,
      turn: isTurning ? pay.turned : 0, goal: isTurning ? 1 : 0, dark: dark)

    // It has room on the side it blows to.
    let long = Self.long * scale, radius = long * 0.2
    let side: Float = wind < 0 ? -1 : 1
    let pin = between { corner($0).high.x * page.size.x - inset($0).trailing } - (wind > 0.3 ? long : radius * 1.2)
    let down = top + 4 * scale
    let rod = Transform(at: (at(pin, edge) + at(pin, down)) / 2, scale: [0.075 * long * point, (down - edge) * point, 0.075 * long * point])
    batches.append(Batch(mesh: Blocks.cylinder, instances: [Nut.metal(hold.place * rod, Nut.steel * 1.1, rough: 0.5, glow: 0.12, dark: dark)]))
    let angle = Float.pi / 2 - 1.2 * side - aside(pin)
    return batches
      + Sock(parts: Self.bands, of: Self.bands).hung(
        from: at(pin, down + radius), ahead: [cos(angle), 0, sin(angle)], radius: radius * point, long: long * point, wind: wind,
        clock: clock, dark: dark, in: hold.place)
  }
  /// All of them, since this one is about the wind and not about the parts.
  private static let bands = 4
}

extension Outlook {
  /// The screen the pictures are on, in points.
  public struct Page: Equatable, Sendable {
    /// How wide the nut is.
    public static let nut: Float = 64
    public static let nutHigh = nut * Nut.Body.brass.high

    public var size: SIMD2<Float>
    /// What a phone has over its edges.
    public var top: Float, leading: Float, trailing: Float
    public var scale: Float

    public init(size: SIMD2<Float>, top: Float = 0, leading: Float = 0, trailing: Float = 0, scale: Float = 1) {
      (self.size, self.top, self.leading, self.trailing, self.scale) = (size, top, leading, trailing, scale)
    }

    var shape: Float { size.x / size.y }

    /// The pictures, over each other on a high page and else beside each other.
    public func areas(_ count: Int) -> [Area] {
      let top = top / size.y
      return (0..<count).map { index in
        let (from, to) = (Float(index) / Float(count), Float(index + 1) / Float(count))
        if shape > 1 { return Area(low: [from, 0], high: [to, foot]) }
        return Area(low: [0, index == 0 ? 0 : top + (foot - top) * from], high: [1, top + (foot - top) * to])
      }
    }

    public struct Inset: Sendable { public let top: Float, leading: Float, trailing: Float }

    /// How large the nut and the sock are on the pictures, as a share of what they are on the page. They are smaller where all of the
    /// screen is small, and as large on each.
    func fits(_ count: Int) -> Float {
      let room = areas(count).indices.map { index in
        let (area, inset) = (areas(count)[index].size * size, inset(index, of: count, isOpen: false))
        return min((area.x - inset.leading - inset.trailing) / 205, (area.y - inset.top) / 108) / scale
      }
      return min(1, room.min() ?? 1)
    }

    /// How far in from the edges of a picture its nut and its sock are, or from those of the page when it is open.
    public func inset(_ index: Int, of count: Int, isOpen: Bool) -> Inset {
      let isWide = shape > 1
      return Inset(
        top: isOpen || index == 0 || isWide ? max(14 * scale, top + 4) : 12 * scale,
        leading: 16 * scale + (isOpen || index == 0 || !isWide ? leading : 0),
        trailing: 12 * scale + (isOpen || index == count - 1 || !isWide ? trailing : 0))
    }
  }
}
