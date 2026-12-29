import AppKit
import Driving

/// A dial with a needle. The filled part is how fast the car is, and the mark on the rim is its top speed,
/// so that all past the mark is a boost.
final class Speedometer: NSView {
  /// In km/h, as far as the dial goes.
  private static let most = 160.0
  private static let side = 88.0
  /// In degrees, counted against the clock: from the lower left, over the top, to the lower right.
  private static let (first, last) = (220.0, -40.0)

  private var speed = 0
  private var top = 0
  private var colour = NSColor.black

  init() {
    super.init(frame: NSRect(x: 0, y: 0, width: Self.side, height: Self.side))
    setAccessibilityElement(true)
    setAccessibilityRole(.staticText)
    setAccessibilityLabel("Speed")
  }

  required init?(coder: NSCoder) { nil }

  override var intrinsicContentSize: NSSize { NSSize(width: Self.side, height: Self.side) }

  /// Metres a second.
  func show(_ speed: Double, top: Double, colour: NSColor) {
    let now = Int((speed * 3.6).rounded())
    let nowTop = Int((top * 3.6).rounded())
    guard now != self.speed || nowTop != self.top || colour != self.colour else { return }
    (self.speed, self.top, self.colour) = (now, nowTop, colour)
    setAccessibilityValue("\(now) km/h")
    needsDisplay = true
  }

  private static func angle(_ speed: Int) -> Double {
    first + (last - first) * min(1, max(0, Double(speed) / most))
  }

  override func draw(_ dirtyRect: NSRect) {
    let middle = NSPoint(x: bounds.midX, y: bounds.midY)
    func point(_ angle: Double, _ radius: Double) -> NSPoint {
      let turn = angle * .pi / 180
      return NSPoint(x: middle.x + cos(turn) * radius, y: middle.y + sin(turn) * radius)
    }
    func arc(to angle: Double, width: Double, _ colour: NSColor) {
      let path = NSBezierPath()
      path.appendArc(withCenter: middle, radius: 41, startAngle: Self.first, endAngle: angle, clockwise: true)
      path.lineWidth = width
      colour.setStroke()
      path.stroke()
    }
    func line(_ angle: Double, from: Double, to: Double, width: Double) {
      let path = NSBezierPath()
      path.move(to: point(angle, from))
      path.line(to: point(angle, to))
      path.lineWidth = width
      path.lineCapStyle = .round
      colour.setStroke()
      path.stroke()
    }
    arc(to: Self.last, width: 3, colour.withAlphaComponent(0.25))
    if speed > 0 { arc(to: Self.angle(speed), width: 3, colour) }
    for mark in stride(from: 0, through: Int(Self.most), by: 40) {
      line(Self.angle(mark), from: 33, to: 36, width: 1)
    }
    line(Self.angle(top), from: 37, to: 42.5, width: 2)
    line(Self.angle(speed), from: 0, to: 31, width: 1.5)
    colour.setFill()
    NSBezierPath(ovalIn: NSRect(x: middle.x - 3, y: middle.y - 3, width: 6, height: 6)).fill()

    func write(_ text: String, size: Double, at height: Double) {
      let font = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .medium)
      let words = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: colour])
      words.draw(at: NSPoint(x: middle.x - words.size().width / 2, y: height))
    }
    write("\(speed)", size: 17, at: 13)
    write("km/h", size: 10, at: 2)
  }
}

extension SpeedEffect {
  /// None for a change, which has a badge.
  var symbol: String? {
    switch self {
    case .change: nil
    case .boost: "bolt.fill"
    case .inside: "arrow.turn.up.right"
    case .slope: "arrow.down.forward"
    case .outside: "arrow.down.right"
    }
  }

  var title: String {
    switch self {
    case .change(let change): change.title
    case .boost: "Boost"
    case .inside: "Inside of a bend"
    case .slope: "Slope"
    case .outside: "Outside of a bend"
    }
  }
}
