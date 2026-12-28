import AppKit
import Driving
import MetalKit
import Sky

private enum Key {
  static let left: UInt16 = 123
  static let right: UInt16 = 124
  static let space: UInt16 = 49
  static let r: UInt16 = 15
  static let t: UInt16 = 17
}

final class GameView: MTKView {
  var renderer: Renderer?
  private var held: Set<UInt16> = []

  override var acceptsFirstResponder: Bool { true }

  override func keyDown(with event: NSEvent) {
    guard !event.modifierFlags.contains(.command) else { return super.keyDown(with: event) }
    if event.keyCode == Key.r, !event.isARepeat { renderer?.restart() }
    if event.keyCode == Key.t { renderer?.hoursAhead += 1 }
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
    renderer?.input = Input(steer: steer, jump: held.contains(Key.space))
  }
}

/// The state of the sled, at the top of the window.
final class StatsView: NSStackView {
  private let left = NSTextField(wrappingLabelWithString: "")
  private let right = NSTextField(wrappingLabelWithString: "")
  private var values: [NSTextField] = []
  private var texts: [NSTextField] = []
  private let message = NSTextField(labelWithString: "")

  init() {
    super.init(frame: .zero)
    let row = NSStackView()
    row.distribution = .fillEqually
    for name in ["Speed", "Steering", "Jump", "Parts", "Avalanche"] {
      let value = NSTextField(labelWithString: "")
      value.font = .monospacedDigitSystemFont(ofSize: 17, weight: .medium)
      let label = NSTextField(labelWithString: name)
      label.font = .systemFont(ofSize: 12)
      texts += [value, label]
      let column = NSStackView(views: [value, label])
      column.orientation = .vertical
      column.spacing = 2
      row.addArrangedSubview(column)
      values.append(value)
    }
    message.font = .systemFont(ofSize: 13)
    message.alignment = .center
    texts.append(message)
    orientation = .vertical
    spacing = 12
    addArrangedSubview(row)
    addArrangedSubview(message)
    let ways = NSStackView(views: [left, right])
    ways.distribution = .fillEqually
    ways.alignment = .top
    addArrangedSubview(ways)
    ways.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
    for way in [left, right] {
      way.font = .systemFont(ofSize: 15, weight: .medium)
      way.isSelectable = false
      texts.append(way)
    }
    right.alignment = .right
    row.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
  }

  required init?(coder: NSCoder) { nil }

  func show(_ game: Game, seed: UInt64, date: Date, light: Light) {
    let colour = NSColor(white: light.isDark ? 1 : 0.08, alpha: 1)
    for text in texts where text.textColor != colour { text.textColor = colour }
    let shown = [
      "\(Int(game.speed * 3.6)) km/h",
      "\(Int((game.steering * 100).rounded()))%",
      String(format: "%.1f m", game.jumpHeight),
      "\(game.parts) of 4",
      "\(max(0, Int(game.sled.z - game.avalanche))) m",
    ]
    for (field, text) in zip(values, shown) where field.stringValue != text {
      field.stringValue = text
    }
    let line =
      switch game.status {
      case .driving: windText(game.wind)
      case .finished: "Down. Press R for the next track, with what you have"
      case .over: "No parts left. Press R for a new run"
      }
    let fork = game.nextFork.flatMap { fork in
      game.track.floors[fork.leftFloor].start - game.sled.z < 150 ? fork : nil
    }
    for (field, change) in [(left, fork?.left), (right, fork?.right)] {
      let text = change.map(describe) ?? ""
      if field.stringValue != text { field.stringValue = text }
    }
    let clock = date.formatted(date: .omitted, time: .shortened)
    let has = game.changes.map(name).sorted().joined(separator: ", ")
    let lines = "\(line)\n\(has.isEmpty ? "Nothing changed yet" : has)\nTrack \(seed), \(clock). Press T for an hour later"
    if message.stringValue != lines { message.stringValue = lines }
  }
}

private func windText(_ wind: Double) -> String {
  let strength = Int(abs(wind).rounded())
  return strength == 0 ? "No wind" : "Wind \(strength) m/s to the \(wind > 0 ? "right" : "left")"
}

private func name(_ change: Change) -> String {
  switch change {
  case .feather: "Feather"
  case .sail: "Sail"
  case .noSki: "One ski"
  case .noBallast: "No ballast"
  }
}

private func describe(_ change: Change) -> String {
  switch change {
  case .feather: "Get a feather\nOne more jump in the air"
  case .sail: "Get a sail\nHold jump to float down"
  case .noSki: "Lose a ski\nTurn worse, jump higher"
  case .noBallast: "Lose the ballast\nMore wind, faster start"
  }
}

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private var window: NSWindow?
  private var view: GameView?

  func applicationDidFinishLaunching(_ notification: Notification) {
    let frame = NSRect(x: 0, y: 0, width: 430, height: 900)
    let view = GameView(frame: frame, device: MTLCreateSystemDefaultDevice())
    do {
      let renderer = try Renderer(view: view)
      let stats = StatsView()
      stats.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(stats)
      NSLayoutConstraint.activate([
        stats.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
        stats.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
        stats.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
      ])
      renderer.show = { stats.show($0, seed: $1, date: $2, light: $3) }
      view.renderer = renderer
      view.delegate = renderer
    } catch {
      NSAlert(error: error).runModal()
      NSApp.terminate(nil)
      return
    }
    let window = NSWindow(
      contentRect: frame, styleMask: [.titled, .closable, .resizable, .miniaturizable],
      backing: .buffered, defer: false)
    window.title = "Mountain sketch"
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

let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
