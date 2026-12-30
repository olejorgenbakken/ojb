#if os(macOS)
import AppKit
import Driving
import MetalKit
import SwiftUI
import World

extension Key {
  fileprivate init?(_ code: UInt16) {
    switch code {
    case 0: self = .a
    case 2: self = .d
    case 13: self = .w
    case 15: self = .r
    case 17: self = .t
    case 36, 76: self = .enter
    case 45: self = .n
    case 46: self = .m
    case 48: self = .tab
    case 49: self = .space
    case 51: self = .delete
    case 53: self = .escape
    case 123: self = .left
    case 124: self = .right
    case 125: self = .down
    case 126: self = .up
    default: return nil
    }
  }
}

/// The world, with the numbers and the menus over it, as `PhoneController` puts them together on a phone.
struct Desk: NSViewRepresentable {
  let menu: Menu

  func makeNSView(context: Context) -> GameView {
    let view = GameView(frame: .zero, device: MTLCreateSystemDefaultDevice())
    let drive: Drive
    do {
      drive = try Drive(view: view, menu: menu)
    } catch {
      NSAlert(error: error).runModal()
      exit(1)
    }
    let top = Top()
    let numbers = Host(rootView: TopView(top: top))
    let menus = Host(rootView: MenuView(menu: menu))
    let pause = Host(rootView: PauseButton { menu.pause() })
    let pauseTop = pause.topAnchor.constraint(equalTo: view.topAnchor)
    drive.announce = { top.announce($0) }
    drive.tellRaised = { top.tellRaised($0, to: $1) }
    drive.show = { [unowned view] game, run in
      top.show(game, run: run, paying: view.drive?.paying)
      let isHidden = menu.hidesNumbers(isWide: view.bounds.width > view.bounds.height)
      if numbers.isHidden != isHidden { numbers.isHidden = isHidden }
      if menus.isHidden != menu.isDriving { menus.isHidden = menu.isDriving }
      let hidesPause = !menu.isDriving || !view.isPointing(near: pause)
      if pause.isHidden != hidesPause { pause.isHidden = hidesPause }
      pauseTop.constant = World.pause(width: view.bounds.width, height: view.bounds.height)
    }
    for overlay in [numbers, menus] as [NSView] {
      overlay.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(overlay)
      NSLayoutConstraint.activate([
        overlay.topAnchor.constraint(equalTo: view.topAnchor),
        overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
        overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      ])
    }
    drive.knock = { _ in NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now) }
    pause.isHidden = true
    pause.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(pause)
    NSLayoutConstraint.activate([
      pause.widthAnchor.constraint(equalToConstant: 44),
      pause.heightAnchor.constraint(equalToConstant: 44),
      pauseTop,
      pause.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
    ])
    menu.wrote = { [unowned view] in view.takeKeys() }
    view.drive = drive
    return view
  }

  func updateNSView(_ view: GameView, context: Context) {}
}

/// The same as on a phone. Escape does it too.
private struct PauseButton: View {
  let act: @MainActor () -> Void

  var body: some View {
    Button(action: act) {
      Image(systemName: "pause.fill")
        .foregroundStyle(Color.paleStone)
        .frame(width: 44, height: 44)
        .background(Color.deepWater, in: .rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.paleStone, lineWidth: 1.5) }
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Pause")
  }
}

final class GameView: MTKView {
  var drive: Drive?
  private var movedAt = -Double.infinity
  /// Seconds the button is there after the pointer has stopped.
  private static let resting = 2.0

  /// The pointer has just moved, or is on the button. Somebody who does not use one always has the button.
  func isPointing(near button: NSView) -> Bool {
    if NSWorkspace.shared.isVoiceOverEnabled || NSWorkspace.shared.isSwitchControlEnabled || NSApp.isFullKeyboardAccessEnabled { return true }
    if CACurrentMediaTime() - movedAt < Self.resting { return true }
    guard let window, !button.isHidden else { return false }
    return button.bounds.contains(button.convert(window.mouseLocationOutsideOfEventStream, from: nil))
  }

  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    trackingAreas.filter { $0.owner === self }.forEach(removeTrackingArea)
    addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
  }

  override func mouseMoved(with event: NSEvent) { movedAt = CACurrentMediaTime() }

  override var acceptsFirstResponder: Bool { true }

  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    guard let window else { return }
    let center = NotificationCenter.default
    center.addObserver(self, selector: #selector(takeKeys), name: NSWindow.didBecomeKeyNotification, object: window)
    center.addObserver(self, selector: #selector(rest), name: NSWindow.didResignKeyNotification, object: window)
    takeKeys()
  }

  @objc func takeKeys() { window?.makeFirstResponder(self) }
  @objc private func rest() { drive?.rest() }

  override func keyDown(with event: NSEvent) {
    guard !event.modifierFlags.contains(.command) else { return super.keyDown(with: event) }
    if let key = Key(event.keyCode) { drive?.press(key, isRepeat: event.isARepeat) }
  }

  override func keyUp(with event: NSEvent) {
    if let key = Key(event.keyCode) { drive?.release(key) }
  }

  // The system sends no key up while Command is held.
  override func flagsChanged(with event: NSEvent) {
    if event.modifierFlags.contains(.command) { drive?.held = [] }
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

/// A program that is started from the code has no icon in the Dock and no menu bar until it asks for them.
final class Delegate: NSObject, NSApplicationDelegate {
  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.regular)
    NSApp.activate()
  }

  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
#endif
