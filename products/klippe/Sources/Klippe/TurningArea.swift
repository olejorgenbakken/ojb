#if os(macOS)
import AppKit
import SwiftUI

/// Where the car in the workshop is turned: drag or scroll with two fingers, pinch or a mouse wheel for closer, and a double
/// click for how it was. One click tells about the car, and one beside it lets go of what is chosen.
struct TurningArea: NSViewRepresentable {
  let menu: Menu

  func makeNSView(context: Context) -> Area { Area(menu: menu) }
  func updateNSView(_ view: Area, context: Context) {}

  final class Area: NSView {
    /// A view has a `menu` already.
    private let workshop: Menu
    private var last = 0.0
    /// How far the hand has gone. A click is not held quite still.
    private var way = 0.0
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
      (last, speed, way) = (event.timestamp, .zero, 0)
    }

    override func mouseDragged(with event: NSEvent) {
      let before = way
      way += abs(event.deltaX) + abs(event.deltaY)
      guard way > 4 else { return }
      if before <= 4 {
        workshop.hurry()
        workshop.orbit.hold()
      }
      workshop.orbit.drag(event.deltaX, event.deltaY)
      let time = max(0.004, event.timestamp - last)
      speed.dx += (event.deltaX / time - speed.dx) * 0.4
      speed.dy += (event.deltaY / time - speed.dy) * 0.4
      last = event.timestamp
    }

    override func mouseUp(with event: NSEvent) {
      // A hand that has stopped does not throw.
      if way > 4 { return workshop.orbit.release(event.timestamp - last < 0.06 ? speed.dx : 0) }
      let at = page.convert(event.locationInWindow, from: nil)
      workshop.touch(at: at.x, at.y)
      if event.clickCount == 2 { workshop.orbit.reset() }
    }

    /// All of the menu, which the room for the car is measured in.
    private var page: NSView {
      var view: NSView = self
      while let next = view.superview, !(next is GameView) { view = next }
      return view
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

/// Where the car in the workshop is turned: drag, pinch for closer, and a double tap for how it was. One tap tells about the
/// car, and one beside it lets go of what is chosen.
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
      // At once, and not after it is sure that there is no second one. Two of them change nothing.
      let touch = UITapGestureRecognizer(target: self, action: #selector(choose))
      for one in [pan, pinch, tap, touch] {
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
      case .began:
        menu.hurry()
        menu.orbit.hold()
      case .changed:
        let moved = pan.translation(in: self)
        pan.setTranslation(.zero, in: self)
        menu.orbit.drag(moved.x, moved.y)
      case .ended:
        let speed = pan.velocity(in: self)
        menu.orbit.release(speed.x)
      case .cancelled, .failed: menu.orbit.release()
      default: break
      }
    }

    @objc private func zoom(_ pinch: UIPinchGestureRecognizer) {
      switch pinch.state {
      case .began:
        menu.hurry()
        menu.orbit.hold()
      case .changed:
        menu.orbit.pinch(pinch.scale)
        pinch.scale = 1
      case .ended, .cancelled, .failed: menu.orbit.release()
      default: break
      }
    }

    @objc private func choose(_ tap: UITapGestureRecognizer) {
      let at = tap.location(in: nil)
      menu.touch(at: at.x, at.y)
    }

    @objc private func reset() { menu.orbit.reset() }
  }
}
#endif
