import AppKit
import SwiftUI

/// Where the car in the workshop is turned: drag or scroll with two fingers, pinch or a mouse wheel for closer, and a double
/// click for how it was. It covers only the car, so that the cards keep their own clicks and scrolling.
struct TurningArea: NSViewRepresentable {
  let menu: Menu

  func makeNSView(context: Context) -> Area { Area(menu: menu) }
  func updateNSView(_ view: Area, context: Context) {}

  final class Area: NSView {
    private let menu: Menu
    private var last = 0.0
    /// The speed of the hand, in points a second.
    private var speed = CGVector.zero

    init(menu: Menu) {
      self.menu = menu
      super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }

    // The keys belong to the game.
    override var acceptsFirstResponder: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
      if event.clickCount == 2 { return menu.orbit.reset() }
      (last, speed) = (event.timestamp, .zero)
      menu.orbit.hold()
    }

    override func mouseDragged(with event: NSEvent) {
      menu.orbit.drag(event.deltaX, event.deltaY)
      let time = max(0.004, event.timestamp - last)
      speed.dx += (event.deltaX / time - speed.dx) * 0.4
      speed.dy += (event.deltaY / time - speed.dy) * 0.4
      last = event.timestamp
    }

    override func mouseUp(with event: NSEvent) {
      guard event.clickCount < 2 else { return }
      // A hand that has stopped does not throw.
      let isThrown = event.timestamp - last < 0.06
      menu.orbit.release(isThrown ? speed.dx : 0, isThrown ? speed.dy : 0)
    }

    override func scrollWheel(with event: NSEvent) {
      // A trackpad goes on by itself when it is let go.
      if event.hasPreciseScrollingDeltas {
        menu.orbit.drag(event.scrollingDeltaX, event.scrollingDeltaY)
      } else {
        menu.orbit.pinch(1 + event.scrollingDeltaY * 0.05)
      }
    }

    override func magnify(with event: NSEvent) { menu.orbit.pinch(1 + event.magnification) }
    override func smartMagnify(with event: NSEvent) { menu.orbit.reset() }
  }
}
