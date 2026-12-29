import AppKit
import Driving
import MetalKit
import Sky
import World

private enum Key {
  static let left: UInt16 = 123
  static let right: UInt16 = 124
  static let down: UInt16 = 125
  static let up: UInt16 = 126
  static let enter: UInt16 = 36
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
    if let menu = drive?.menu, menu.isShown {
      // What is held here must not steer or jump when the track starts.
      switch event.keyCode {
      case Key.up, Key.left: menu.move(by: -1)
      case Key.down, Key.right: menu.move(by: 1)
      case Key.space, Key.enter: if !event.isARepeat { menu.chooseSelected() }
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

extension Change {
  var symbol: String {
    switch self {
    case .turbo: "chevron.up"
    case .steering: "steeringwheel"
    case .springs: "arrow.up.to.line"
    case .paper: "scalemass.fill"
    case .airjump: "chevron.up.2"
    case .wings: "paperplane.fill"
    case .tripod: "circle.slash"
    case .spoiler: "arrow.turn.up.right"
    case .catapult: "tornado"
    case .splash: "drop.fill"
    case .lamps: "headlight.high.beam.fill"
    case .sail: "sailboat.fill"
    case .nomad: "mountain.2.fill"
    case .piston: "arrow.down.to.line"
    case .rocket: "flame.fill"
    case .scrap: "gearshape.fill"
    case .streak: "chart.bar.fill"
    case .dynamo: "bolt.fill"
    case .echo: "dot.radiowaves.right"
    case .toll: "centsign.circle.fill"
    case .hoarder: "archivebox.fill"
    case .surfer: "water.waves"
    case .twin: "square.on.square"
    case .monsoon: "cloud.heavyrain.fill"
    case .hopper: "arrow.up.forward"
    case .homing: "scope"
    case .focus: "hourglass"
    case .scout: "binoculars.fill"
    case .insight: "link"
    case .calm: "wind"
    case .escape: "backward.fill"
    case .shield: "shield.fill"
    case .parts: "plus"
    case .crane: "arrow.uturn.backward"
    case .anchor: "pause.fill"
    case .nitro: "bolt.circle.fill"
    case .fuel: "fuelpump.fill"
    case .glue: "bandage.fill"
    case .net: "square.grid.3x3.fill"
    case .bounce: "arrow.up.circle.fill"
    case .treasure: "diamond.fill"
    case .wager: "dice.fill"
    }
  }

  /// What it does, for the list after a track, where there is time to read.
  var effect: String {
    switch self {
    case .turbo: "Higher top speed"
    case .steering: "Turns better"
    case .springs: "Jumps higher"
    case .paper: "Gains speed faster, wind pushes harder"
    case .airjump: "One more jump in the air for each level"
    case .wings: "Glides while jump is held"
    case .tripod: "Jumps higher, turns worse"
    case .spoiler: "Bends give more speed, for longer"
    case .catapult: "The storm throws the car ahead"
    case .splash: "No sliding in rain, faster from level 2"
    case .lamps: "Shows more of the road in dust"
    case .sail: "Turns side wind into speed"
    case .nomad: "More speed in all weather except clear"
    case .piston: "Each landing is a boost"
    case .rocket: "Each air jump is a boost"
    case .scrap: "Bigger boosts for each lost part"
    case .streak: "Bigger boosts for landings in a row, and nuts at level 3"
    case .dynamo: "Each boost pushes the storm back"
    case .echo: "Each boost comes again"
    case .toll: "Boosts earn nuts"
    case .hoarder: "Faster with unspent nuts, up to 30"
    case .surfer: "Faster near the storm"
    case .twin: "Raises common modifiers, then rarer ones"
    case .monsoon: "Rain on every track, and more nuts"
    case .hopper: "Jumps by itself when you forget"
    case .homing: "Steers to the next platform when you do not"
    case .focus: "Slows time before jumps and landings"
    case .scout: "Shows how many choices are left"
    case .insight: "Shows in the workshop what works together"
    case .calm: "Weaker weather and wind, none at level 3"
    case .escape: "The storm falls back at once"
    case .shield: "The storm takes a shield, not a part"
    case .parts: "One more part for each level"
    case .crane: "Keeps speed after a fall"
    case .anchor: "Slows the storm, stops it at level 3"
    case .nitro: "One big boost at once"
    case .fuel: "Higher top speed for one track"
    case .glue: "Lands even when it just misses the side"
    case .net: "Throws the car back up after a miss"
    case .bounce: "Jumps higher for one track"
    case .treasure: "More nuts at the finish"
    case .wager: "Nuts at the finish if the car never falls"
    }
  }
}

private func image(_ symbol: String, name: String, size: Double) -> NSImage? {
  NSImage(systemSymbolName: symbol, accessibilityDescription: name)?
    .withSymbolConfiguration(.init(pointSize: size, weight: .medium))
}

/// A small sign for something the car has or has lost, with the shape and colours it had on the road.
final class Badge: NSView {
  private let picture = NSImageView()

  init(_ change: Change, size: Double) {
    super.init(frame: NSRect(x: 0, y: 0, width: size, height: size))
    let look = Signs.Look(change)
    func colour(_ parts: SIMD3<Float>) -> NSColor {
      NSColor(red: Double(parts.x), green: Double(parts.y), blue: Double(parts.z), alpha: 1)
    }
    wantsLayer = true
    layer?.backgroundColor = colour(look.board).cgColor
    layer?.cornerRadius = look == .consumable ? size / 2 : size * 0.14
    layer?.borderColor = colour(look.ink).cgColor
    layer?.borderWidth = look == .loss ? 2 : 0
    picture.frame = bounds
    picture.imageAlignment = .alignCenter
    picture.image = image(change.symbol, name: change.title, size: size * 0.46)
    picture.contentTintColor = colour(look.ink)
    addSubview(picture)
  }

  required init?(coder: NSCoder) { nil }
}

/// The state of the car, at the top of the window.
final class Dashboard: NSStackView {
  private var values: [NSTextField] = []
  private var icons: [NSImageView] = []
  private let message = NSTextField(labelWithString: "")
  private let nuts = NSTextField(labelWithString: "")
  private let collected = NSTextField(labelWithString: "")
  private let nut = NSImageView()
  /// Landings in a row towards the next boost.
  private let steps = NSStackView()
  private var lastCollected = 0
  private var shownSteps = -1
  private let owned = NSStackView()
  private var shown: [Change: Int] = [:]

  init() {
    super.init(frame: .zero)
    let row = NSStackView()
    row.distribution = .fillEqually
    let names = [
      ("gauge.with.needle", "Speed"), ("steeringwheel", "Turning"),
      ("arrow.up.to.line", "Jump height"), ("wrench.and.screwdriver.fill", "Parts left"),
      ("tornado", "Distance to the storm"), ("wind", "Wind"),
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
    nut.image = image("hexagon.fill", name: "Nuts", size: 20)
    nuts.font = .monospacedDigitSystemFont(ofSize: 24, weight: .medium)
    nuts.setAccessibilityLabel("Nuts")
    collected.font = .monospacedDigitSystemFont(ofSize: 24, weight: .medium)
    collected.setAccessibilityLabel("Nuts collected on this track")
    collected.wantsLayer = true
    values += [nuts, collected]
    icons.append(nut)
    for _ in 0..<5 {
      let dot = NSImageView()
      steps.addArrangedSubview(dot)
      icons.append(dot)
    }
    steps.spacing = 4
    steps.setAccessibilityLabel("Landings in a row towards a boost")
    let bank = NSStackView(views: [nut, nuts, collected, steps])
    bank.spacing = 8
    bank.setCustomSpacing(24, after: collected)
    owned.orientation = .vertical
    owned.spacing = 8
    orientation = .vertical
    spacing = 12
    for view in [row, bank, owned, message] { addArrangedSubview(view) }
    row.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
  }

  required init?(coder: NSCoder) { nil }

  func show(_ game: Game, run: Run, date: Date, light: Light) {
    let colour = NSColor(white: light.isDark ? 1 : 0.08, alpha: 1)
    if message.textColor != colour {
      for value in values { value.textColor = colour }
      for icon in icons { icon.contentTintColor = colour }
      // Drawn again in the new colour.
      shown = [:]
    }
    let wind = Int(abs(game.wind).rounded())
    let clock = date.formatted(date: .omitted, time: .shortened)
    let isDriving = run.stage == .driving || run.stage == .ready
    let left = isDriving ? game.choicesLeft.map { "Choices left: \($0). " } ?? "" : ""
    let ahead = isDriving ? game.toChoice.map { "\(Int($0 / 10) * 10) m to the next. " } ?? "" : ""
    let texts = [
      "\(Int(game.speed * 3.6))",
      "\(Int((game.turning * 100).rounded()))%",
      String(format: "%.1f", game.jumpHeight),
      "\(isDriving ? game.parts : run.parts)",
      "\(max(0, Int(game.car.z - game.storm)))",
      wind == 0 ? "0" : game.wind > 0 ? "\(wind) →" : "← \(wind)",
      "\(left)\(ahead)\(game.track.weather.title). Track number \(run.plan.seed % 10_000), \(clock). Press T for an hour later, M for sound, R for a new run",
      "\(run.nuts)",
      isDriving ? "+\(run.collected(in: game))" : "",
    ]
    showSteps(isDriving ? game.rowSteps : 0)
    showCollected(isDriving ? run.collected(in: game) : 0)
    for (field, text) in zip(values, texts) where field.stringValue != text {
      field.stringValue = text
    }
    // The menu has them with their names.
    showOwned(run.stage == .driving ? game.changes : [], in: game)
  }

  private func showSteps(_ now: Int) {
    guard now != shownSteps else { return }
    shownSteps = now
    for (index, view) in steps.arrangedSubviews.enumerated() {
      (view as? NSImageView)?.image = image(index < now ? "circle.fill" : "circle", name: "Landing", size: 11)
    }
    steps.setAccessibilityValue(now)
  }

  /// Makes it jump when there is one more.
  private func showCollected(_ now: Int) {
    defer { lastCollected = now }
    guard now > lastCollected, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
    let jump = CAKeyframeAnimation(keyPath: "transform.translation.y")
    jump.values = [0, 10, 0, 4, 0]
    jump.duration = 0.45
    collected.layer?.add(jump, forKey: "jump")
  }

  /// A sign with its level for each, in rows.
  private func showOwned(_ changes: Set<Change>, in game: Game) {
    let levels = Dictionary(uniqueKeysWithValues: changes.map { ($0, game.level($0)) })
    guard levels != shown else { return }
    shown = levels
    for view in owned.arrangedSubviews { view.removeFromSuperview() }
    let all = Change.allCases.filter(changes.contains)
    for start in stride(from: 0, to: all.count, by: 8) {
      let row = NSStackView()
      row.spacing = 8
      for change in all[start..<min(start + 8, all.count)] {
        let sign = Badge(change, size: 24)
        sign.widthAnchor.constraint(equalToConstant: 24).isActive = true
        sign.heightAnchor.constraint(equalToConstant: 24).isActive = true
        let text = NSTextField(labelWithString: "\(levels[change] ?? 1)")
        text.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        text.textColor = message.textColor
        let one = NSStackView(views: [sign, text])
        one.spacing = 4
        row.addArrangedSubview(one)
      }
      owned.addArrangedSubview(row)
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
      let stats = Dashboard()
      stats.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(stats)
      NSLayoutConstraint.activate([
        stats.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
        stats.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
        stats.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
      ])
      drive.show = { stats.show($0, run: $1, date: $2, light: $3) }
      let menu = MenuHost(rootView: MenuView(menu: drive.menu))
      menu.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(menu)
      NSLayoutConstraint.activate([
        menu.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16),
        menu.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        menu.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -32),
      ])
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

if CommandLine.arguments.dropFirst().first == "--menu" {
  try saveMenuPicture(CommandLine.arguments.dropFirst(2).first ?? "menu.png")
  exit(0)
}

let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
