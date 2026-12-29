#if os(macOS)
import AppKit
import Driving
import MetalKit
import Sky
import SwiftUI
import World

private enum Key {
  static let a: UInt16 = 0
  static let d: UInt16 = 2
  static let left: UInt16 = 123
  static let right: UInt16 = 124
  static let down: UInt16 = 125
  static let up: UInt16 = 126
  static let enter: UInt16 = 36
  static let space: UInt16 = 49
  static let r: UInt16 = 15
  static let t: UInt16 = 17
  static let m: UInt16 = 46
  static let delete: UInt16 = 51
}

final class GameView: MTKView {
  var drive: Drive?
  private var held: Set<UInt16> = []

  override var acceptsFirstResponder: Bool { true }

  override func keyDown(with event: NSEvent) {
    guard !event.modifierFlags.contains(.command) else { return super.keyDown(with: event) }
    if event.keyCode == Key.r, !event.isARepeat { drive?.restart() }
    if event.keyCode == Key.t { drive?.hoursAhead += 1 }
    if event.keyCode == Key.m, !event.isARepeat { drive?.toggleSound() }
    if let menu = drive?.menu, menu.isShown {
      // What is held here must not steer or jump when the track starts.
      switch event.keyCode {
      case Key.up, Key.left: menu.move(by: -1)
      case Key.down, Key.right: menu.move(by: 1)
      case Key.space, Key.enter: if !event.isARepeat { menu.chooseSelected() }
      // A quarter of a turn takes two.
      case Key.a: menu.orbit.turn(by: -.pi / 4)
      case Key.d: menu.orbit.turn(by: .pi / 4)
      case Key.delete: if !event.isARepeat { menu.removeSelected() }
      default: break
      }
      return
    }
    // A key that chose in the menu is not a jump until it is pressed again.
    if event.isARepeat { return }
    held.insert(event.keyCode)
    send()
  }

  override func keyUp(with event: NSEvent) {
    held.remove(event.keyCode)
    send()
  }

  // The system sends no key up while Command is held.
  override func flagsChanged(with event: NSEvent) {
    if event.modifierFlags.contains(.command) { releaseAll() }
  }

  func releaseAll() {
    held = []
    send()
  }

  private func send() {
    let steer = (held.contains(Key.right) ? 1.0 : 0) - (held.contains(Key.left) ? 1.0 : 0)
    drive?.input = Input(steer: steer, jump: held.contains(Key.space))
  }
}

/// Leaves the keys to the game, also after a click, and is as large as the window.
final class Host<Content: View>: NSHostingView<Content> {
  required init(rootView: Content) {
    super.init(rootView: rootView)
    sizingOptions = []
  }

  required init?(coder: NSCoder) { nil }

  override var acceptsFirstResponder: Bool { false }
}

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private var window: NSWindow?
  private var view: GameView?

  func applicationDidFinishLaunching(_ notification: Notification) {
    let frame = NSRect(x: 0, y: 0, width: 430, height: 900)
    let view = GameView(frame: frame, device: MTLCreateSystemDefaultDevice())
    do {
      let drive = try Drive(view: view)
      let top = Top()
      let topView = Host(rootView: TopView(top: top))
      let menu = Host(rootView: MenuView(menu: drive.menu))
      drive.announce = { top.announce($0, now: CACurrentMediaTime()) }
      drive.tellRaised = { top.tellRaised($0, to: $1, now: CACurrentMediaTime()) }
      drive.show = { game, run, light in
        top.show(game, run: run, isDark: light.isDark, now: CACurrentMediaTime())
        // Nothing about the track is there in the workshop.
        let isInWorkshop = run.stage == .workshop || run.stage == .tracks
        if topView.isHidden != isInWorkshop { topView.isHidden = isInWorkshop }
        let isDriving = run.options.isEmpty
        if menu.isHidden != isDriving { menu.isHidden = isDriving }
      }
      for overlay in [topView, menu] as [NSView] {
        overlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(overlay)
        NSLayoutConstraint.activate([
          overlay.topAnchor.constraint(equalTo: view.topAnchor),
          overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
          overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
          overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
      }
      view.drive = drive
      view.delegate = drive
    } catch {
      NSAlert(error: error).runModal()
      NSApp.terminate(nil)
      return
    }
    let window = NSWindow(
      contentRect: frame, styleMask: [.titled, .closable, .resizable, .miniaturizable],
      backing: .buffered, defer: false)
    window.title = "Car sketch"
    window.contentView = view
    window.delegate = self
    window.center()
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(view)
    NSApp.activate()
    self.window = window
    self.view = view
  }

  func windowDidResignKey(_ notification: Notification) {
    view?.releaseAll()
  }

  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
#endif
