#if os(macOS)
import AppKit
import SwiftUI

/// Where the car in the workshop is turned: drag or scroll with two fingers, pinch or a mouse wheel for closer, and a double
/// click for how it was. It covers only the car, so that the cards keep their own clicks and scrolling.
struct TurningArea: NSViewRepresentable {
  let menu: Menu

  func makeNSView(context: Context) -> Area { Area(menu: menu) }
  func updateNSView(_ view: Area, context: Context) {}

  final class Area: NSView {
    /// A view has a `menu` already.
    private let workshop: Menu
    private var last = 0.0
    /// The speed of the hand, in points a second.
    private var speed = CGVector.zero

    init(menu: Menu) {
      workshop = menu
      super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }

    // The keys belong to the game.
    override var acceptsFirstResponder: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
      if event.clickCount == 2 { return workshop.orbit.reset() }
      (last, speed) = (event.timestamp, .zero)
      workshop.orbit.hold()
    }

    override func mouseDragged(with event: NSEvent) {
      workshop.orbit.drag(event.deltaX, event.deltaY)
      let time = max(0.004, event.timestamp - last)
      speed.dx += (event.deltaX / time - speed.dx) * 0.4
      speed.dy += (event.deltaY / time - speed.dy) * 0.4
      last = event.timestamp
    }

    override func mouseUp(with event: NSEvent) {
      guard event.clickCount < 2 else { return }
      // A hand that has stopped does not throw.
      let isThrown = event.timestamp - last < 0.06
      workshop.orbit.release(isThrown ? speed.dx : 0, isThrown ? speed.dy : 0)
    }

    override func scrollWheel(with event: NSEvent) {
      // A trackpad goes on by itself when it is let go.
      if event.hasPreciseScrollingDeltas {
        workshop.orbit.drag(event.scrollingDeltaX, event.scrollingDeltaY)
      } else {
        workshop.orbit.pinch(1 + event.scrollingDeltaY * 0.05)
      }
    }

    override func magnify(with event: NSEvent) { workshop.orbit.pinch(1 + event.magnification) }
    override func smartMagnify(with event: NSEvent) { workshop.orbit.reset() }
  }
}
#else
import SwiftUI
import UIKit

/// Where the car in the workshop is turned: drag, pinch for closer, and a double tap for how it was. It covers only the car,
/// so that the cards keep their own taps and scrolling.
struct TurningArea: UIViewRepresentable {
  let menu: Menu

  func makeUIView(context: Context) -> Area { Area(menu: menu) }
  func updateUIView(_ view: Area, context: Context) {}

  final class Area: UIView, UIGestureRecognizerDelegate {
    private let menu: Menu

    init(menu: Menu) {
      self.menu = menu
      super.init(frame: .zero)
      let pan = UIPanGestureRecognizer(target: self, action: #selector(turn))
      pan.allowedScrollTypesMask = .all
      let pinch = UIPinchGestureRecognizer(target: self, action: #selector(zoom))
      let tap = UITapGestureRecognizer(target: self, action: #selector(reset))
      tap.numberOfTapsRequired = 2
      for one in [pan, pinch, tap] {
        one.delegate = self
        addGestureRecognizer(one)
      }
    }

    required init?(coder: NSCoder) { nil }

    func gestureRecognizer(_ one: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
      other.view === self
    }

    @objc private func turn(_ pan: UIPanGestureRecognizer) {
      switch pan.state {
      case .began: menu.orbit.hold()
      case .changed:
        let moved = pan.translation(in: self)
        pan.setTranslation(.zero, in: self)
        menu.orbit.drag(moved.x, moved.y)
      case .ended:
        let speed = pan.velocity(in: self)
        menu.orbit.release(speed.x, speed.y)
      case .cancelled, .failed: menu.orbit.release()
      default: break
      }
    }

    @objc private func zoom(_ pinch: UIPinchGestureRecognizer) {
      guard pinch.state == .changed else { return }
      menu.orbit.pinch(pinch.scale)
      pinch.scale = 1
    }

    @objc private func reset() { menu.orbit.reset() }
  }
}
#endif
