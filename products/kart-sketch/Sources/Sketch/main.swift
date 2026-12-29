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
  static let m: UInt16 = 46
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

extension Change {
  var symbol: String {
    switch self {
    case .engine: "chevron.up"
    case .tyres: "steeringwheel"
    case .springs: "arrow.up.to.line"
    case .noBallast: "scalemass.fill"
    case .feather: "chevron.up.2"
    case .sail: "paperplane.fill"
    case .noSki: "circle.slash"
    case .spoiler: "arrow.turn.up.right"
    case .stormRider: "tornado"
    case .calm: "wind"
    case .headStart: "backward.fill"
    case .shield: "shield.fill"
    case .sparePart: "plus"
    case .softFall: "arrow.uturn.backward"
    case .stillStorm: "pause.fill"
    }
  }

  var name: String {
    switch self {
    case .engine: "More speed"
    case .tyres: "Turns better"
    case .springs: "Jumps higher"
    case .noBallast: "Weight lost"
    case .feather: "One more jump in the air"
    case .sail: "Glides while jump is held"
    case .noSki: "One wheel lost"
    case .spoiler: "More speed from bends"
    case .stormRider: "Rides the storm once a track"
    case .calm: "No wind on this track"
    case .headStart: "The storm falls back"
    case .shield: "Saves one part"
    case .sparePart: "One more part"
    case .softFall: "Full speed after a fall"
    case .stillStorm: "The storm stands still"
    }
  }
}

private func image(_ symbol: String, name: String, size: Double) -> NSImage? {
  NSImage(systemSymbolName: symbol, accessibilityDescription: name)?
    .withSymbolConfiguration(.init(pointSize: size, weight: .medium))
}

/// What the car has, dark on white, or has lost, white on black with a line across. As on the road, a
/// modifier is square and a consumable is round.
final class ChangeView: NSView {
  private let picture = NSImageView()
  private let strike = CAShapeLayer()
  private(set) var change: Change?

  init(size: Double) {
    super.init(frame: NSRect(x: 0, y: 0, width: size, height: size))
    wantsLayer = true
    picture.frame = bounds
    picture.imageAlignment = .alignCenter
    addSubview(picture)
    let line = CGMutablePath()
    line.move(to: CGPoint(x: size * 0.2, y: size * 0.2))
    line.addLine(to: CGPoint(x: size * 0.8, y: size * 0.8))
    strike.path = line
    strike.lineWidth = size * 0.07
    strike.lineCap = .round
    strike.strokeColor = NSColor.white.cgColor
    strike.zPosition = 1
    layer?.addSublayer(strike)
  }

  required init?(coder: NSCoder) { nil }

  func show(_ change: Change) {
    guard self.change != change else { return }
    self.change = change
    picture.image = image(change.symbol, name: change.name, size: bounds.width * 0.46)
    picture.contentTintColor = NSColor(white: change.isLoss ? 1 : 0.08, alpha: 1)
    layer?.backgroundColor = NSColor(white: change.isLoss ? 0.08 : 1, alpha: 1).cgColor
    strike.isHidden = !change.isLoss
    layer?.cornerRadius = change.kind == .consumable ? bounds.width / 2 : 0
  }
}

/// The state of the sled, at the top of the window.
final class StatsView: NSStackView {
  private var values: [NSTextField] = []
  private var icons: [NSImageView] = []
  private let message = NSTextField(labelWithString: "")
  private let owned = NSStackView()
  private var shownChanges: Set<Change> = []

  init() {
    super.init(frame: .zero)
    let row = NSStackView()
    row.distribution = .fillEqually
    let names = [
      ("gauge.with.needle", "Speed"), ("steeringwheel", "Steering"),
      ("arrow.up.to.line", "Jump height"), ("wrench.and.screwdriver.fill", "Parts left"),
      ("tornado", "Metres to the storm"), ("wind", "Wind"),
    ]
    for (symbol, name) in names {
      let icon = NSImageView()
      icon.image = image(symbol, name: name, size: 17)
      let value = NSTextField(labelWithString: "")
      value.font = .monospacedDigitSystemFont(ofSize: 17, weight: .medium)
      let column = NSStackView(views: [icon, value])
      column.orientation = .vertical
      column.spacing = 4
      row.addArrangedSubview(column)
      values.append(value)
      icons.append(icon)
    }
    message.font = .systemFont(ofSize: 13)
    message.alignment = .center
    values.append(message)
    owned.spacing = 8
    orientation = .vertical
    spacing = 12
    for view in [row, owned, message] { addArrangedSubview(view) }
    row.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
  }

  required init?(coder: NSCoder) { nil }

  func show(_ game: Game, seed: UInt64, date: Date, light: Light) {
    let colour = NSColor(white: light.isDark ? 1 : 0.08, alpha: 1)
    if message.textColor != colour {
      for value in values { value.textColor = colour }
      for icon in icons { icon.contentTintColor = colour }
    }
    let wind = Int(abs(game.wind).rounded())
    let clock = date.formatted(date: .omitted, time: .shortened)
    let end =
      switch game.status {
      case .driving: ""
      case .finished: "Down. Press R for the next track, with what you have\n"
      case .over: "No parts left. Press R for a new run\n"
      }
    let shown = [
      "\(Int(game.speed * 3.6))",
      "\(Int((game.steering * 100).rounded()))%",
      String(format: "%.1f", game.jumpHeight),
      "\(game.parts)",
      "\(max(0, Int(game.sled.z - game.avalanche)))",
      wind == 0 ? "0" : game.wind > 0 ? "\(wind) →" : "← \(wind)",
      "\(end)Track \(seed), \(clock). Press T for an hour later, M for sound",
    ]
    for (field, text) in zip(values, shown) where field.stringValue != text {
      field.stringValue = text
    }
    if shownChanges != game.changes {
      shownChanges = game.changes
      for view in owned.arrangedSubviews { view.removeFromSuperview() }
      for change in Change.allCases where game.changes.contains(change) {
        let view = ChangeView(size: 32)
        view.show(change)
        view.widthAnchor.constraint(equalToConstant: 32).isActive = true
        view.heightAnchor.constraint(equalToConstant: 32).isActive = true
        owned.addArrangedSubview(view)
      }
    }
  }
}

final class Delegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
  private var window: NSWindow?
  private var view: GameView?

  func applicationDidFinishLaunching(_ notification: Notification) {
    let frame = NSRect(x: 0, y: 0, width: 430, height: 900)
    let view = GameView(frame: frame, device: MTLCreateSystemDefaultDevice())
    do {
      let drive = try Drive(view: view)
      let stats = StatsView()
      stats.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(stats)
      NSLayoutConstraint.activate([
        stats.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
        stats.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
        stats.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
      ])
      drive.show = { stats.show($0, seed: $1, date: $2, light: $3) }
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

if CommandLine.arguments.dropFirst().first == "--picture" {
  try savePicture(CommandLine.arguments.dropFirst(2))
  exit(0)
}

let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
