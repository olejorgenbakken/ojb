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
    case .catapult: "Throws the car ahead after a fall"
    case .splash: "No sliding in rain, faster from level 2"
    case .lamps: "Shows more of the road in dust"
    case .sail: "Turns side wind into speed"
    case .nomad: "More speed in all weather except clear"
    case .piston: "Each landing is a boost"
    case .rocket: "Each air jump is a boost"
    case .scrap: "Bigger boosts for each lost part"
    case .streak: "Bigger boosts for landings in a row, and nuts at level 3"
    case .dynamo: "Puts a part back for many boosts"
    case .echo: "Each boost comes again"
    case .toll: "Boosts earn nuts"
    case .hoarder: "Faster with unspent nuts, up to 30"
    case .brink: "Faster with one part left"
    case .twin: "Raises common modifiers, then rarer ones"
    case .monsoon: "Rain on every track, and more nuts"
    case .hopper: "Jumps by itself when you forget"
    case .homing: "Steers to the next platform when you do not"
    case .focus: "Slows time before jumps and landings"
    case .scout: "Shows how many choices are left"
    case .insight: "Shows in the workshop what works together"
    case .shelter: "Weaker weather and wind, none at level 3"
    case .towing: "Towed back after a fall, and no part is lost"
    case .garage: "One more part for each level"
    case .ferry: "Carries the car ahead after a fall"
    case .highway: "One big boost at once"
    case .fuel: "Higher top speed for one track"
    case .chains: "Lands even when it just misses the side"
    case .escape: "Throws the car back up after a miss"
    case .ramp: "Jumps higher for one track"
    case .castle: "More nuts at the finish"
    case .circuit: "Nuts at the finish if the car never falls"
    }
  }
}

private func image(_ symbol: String, name: String, size: Double) -> NSImage? {
  NSImage(systemSymbolName: symbol, accessibilityDescription: name)?
    .withSymbolConfiguration(.init(pointSize: size, weight: .medium))
}

/// A small sign for something the car has or has lost, with the shape, the colours and the picture it has on
/// the road.
final class Badge: NSView {
  private let change: Change

  init(_ change: Change, size: Double) {
    self.change = change
    super.init(frame: NSRect(x: 0, y: 0, width: size, height: size))
    setAccessibilityElement(true)
    setAccessibilityRole(.image)
    setAccessibilityLabel(change.title)
  }

  required init?(coder: NSCoder) { nil }

  override func draw(_ dirtyRect: NSRect) {
    guard let context = NSGraphicsContext.current?.cgContext else { return }
    Self.draw(change, size: bounds.width, in: context)
  }

  /// Up is up in the context.
  nonisolated static func draw(_ change: Change, size: Double, in context: CGContext) {
    let look = Signs.Look(change)
    func fill(_ shapes: [[SIMD2<Float>]], _ colour: SIMD3<Float>) {
      let path = CGMutablePath()
      for shape in shapes {
        path.addLines(between: shape.map { CGPoint(x: (Double($0.x) + 0.5) * size, y: (Double($0.y) + 0.5) * size) })
        path.closeSubpath()
      }
      context.addPath(path)
      let parts = [colour.x, colour.y, colour.z, 1].map { CGFloat($0) }
      if let space = CGColorSpace(name: CGColorSpace.linearSRGB), let colour = CGColor(colorSpace: space, components: parts) {
        context.setFillColor(colour)
      }
      context.fillPath()
    }
    fill([look.outline], look.edge)
    fill([look.panel], look.board)
    fill(Pictures.shapes(of: change), look.ink)
  }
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
  /// Under the window with the windsock, which is drawn with the world.
  let wind = NSTextField(labelWithString: "")
  private var news = ""
  private var newsUntil = Date.distantPast
  private var shownSteps = -1
  private let owned = NSStackView()
  private let speedometer = Speedometer()
  /// What works on the speed.
  private let effects = NSStackView()
  private var shownEffects: [SpeedEffect]?
  private var shown: [Change: Int] = [:]

  init() {
    super.init(frame: .zero)
    let row = NSStackView()
    row.distribution = .fillEqually
    let names = [
      ("steeringwheel", "Turning"),
      ("arrow.up.to.line", "Jump height"), ("wrench.and.screwdriver.fill", "Parts left"),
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
    message.lineBreakMode = .byWordWrapping
    message.maximumNumberOfLines = 0
    message.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    values.append(message)
    wind.font = .monospacedDigitSystemFont(ofSize: 15, weight: .medium)
    wind.alignment = .center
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
    let bank = NSStackView(views: [nut, nuts, collected])
    bank.spacing = 8
    effects.spacing = 6
    let column = NSStackView(views: [effects, row, bank, steps])
    column.orientation = .vertical
    column.alignment = .leading
    column.spacing = 8
    // As high as one of them, so that nothing moves when it is empty.
    effects.heightAnchor.constraint(equalToConstant: 24).isActive = true
    let upper = NSStackView(views: [speedometer, column])
    upper.alignment = .top
    upper.spacing = 12
    owned.orientation = .vertical
    owned.spacing = 8
    orientation = .vertical
    spacing = 12
    for view in [upper, owned, message] { addArrangedSubview(view) }
    row.widthAnchor.constraint(equalTo: column.widthAnchor).isActive = true
    upper.widthAnchor.constraint(equalTo: widthAnchor).isActive = true
  }

  required init?(coder: NSCoder) { nil }

  func show(_ game: Game, run: Run, date: Date, light: Light) {
    let colour = NSColor(white: light.isDark ? 1 : 0.08, alpha: 1)
    if message.textColor != colour {
      for value in values + [wind] { value.textColor = colour }
      for icon in icons { icon.contentTintColor = colour }
      // Drawn again in the new colour.
      shown = [:]
      shownEffects = nil
    }
    showWind(game.wind)
    let clock = date.formatted(date: .omitted, time: .shortened)
    let isDriving = run.stage == .driving || run.stage == .ready
    let left = isDriving ? game.choicesLeft.map { "Choices left: \($0). " } ?? "" : ""
    let ahead = isDriving ? game.toChoice.map { "\(Int($0 / 10) * 10) m to the next. " } ?? "" : ""
    let texts = [
      "\(Int((game.turning * 100).rounded()))%",
      String(format: "%.1f", game.jumpHeight),
      "\(isDriving ? game.parts : run.parts)",
      Date.now < newsUntil ? news : "\(left)\(ahead)\(game.track.biome.title), \(game.track.weather.title(in: game.track.biome)). Track number \(run.plan.seed % 10_000), \(clock). Press T for an hour later, M for sound, R for a new run",
      "\(run.nuts)",
      isDriving ? "+\(run.collected(in: game))" : "",
    ]
    speedometer.show(game.speed, top: game.topSpeed, colour: colour)
    showEffects(run.stage == .driving ? game.speedEffects : [], colour: colour)
    showSteps(isDriving ? game.rowSteps : 0)
    showCollected(isDriving ? run.collected(in: game) : 0)
    for (field, text) in zip(values, texts) where field.stringValue != text {
      field.stringValue = text
    }
    // The menu has them with their names.
    showOwned(run.stage == .driving ? game.changes : [], in: game)
  }

  /// A phenomenon that was seen for the first time.
  func announce(_ phenomenon: Phenomenon) {
    news = "New weather seen: \(phenomenon.title). \(phenomenon.effect)"
    newsUntil = .now.addingTimeInterval(6)
    NSAccessibility.post(element: self, notification: .announcementRequested, userInfo: [.announcement: news])
  }

  private func showWind(_ speed: Double) {
    let now = Int(abs(speed).rounded())
    let text = "\(now) m/s"
    if wind.stringValue != text { wind.stringValue = text }
    wind.setAccessibilityLabel(now == 0 ? "No wind" : "Wind to the \(speed > 0 ? "right" : "left")")
    guard let view = superview else { return }
    let whole = min(view.bounds.width, view.bounds.height / 2)
    let size = whole * Double(Windsock.window.size)
    let margin = whole * Double(Windsock.window.margin)
    wind.frame = NSRect(
      x: view.bounds.maxX - margin - size, y: view.bounds.maxY - margin - size - 22, width: size, height: 20)
  }

  private func showEffects(_ now: [SpeedEffect], colour: NSColor) {
    guard now != shownEffects else { return }
    shownEffects = now
    for view in effects.arrangedSubviews { view.removeFromSuperview() }
    for effect in now.prefix(6) {
      if case .change(let change) = effect {
        let sign = Badge(change, size: 22)
        sign.widthAnchor.constraint(equalToConstant: 22).isActive = true
        sign.heightAnchor.constraint(equalToConstant: 22).isActive = true
        effects.addArrangedSubview(sign)
      } else if let symbol = effect.symbol {
        let icon = NSImageView()
        icon.image = image(symbol, name: effect.title, size: 17)
        icon.contentTintColor = colour
        effects.addArrangedSubview(icon)
      }
    }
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
    for start in stride(from: 0, to: all.count, by: 6) {
      let row = NSStackView()
      row.spacing = 8
      for change in all[start..<min(start + 6, all.count)] {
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
        // The windsock is to the right of it.
        stats.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.68),
      ])
      view.addSubview(stats.wind)
      drive.announce = { stats.announce($0) }
      let menu = MenuHost(rootView: MenuView(menu: drive.menu))
      drive.show = { game, run, date, light in
        stats.show(game, run: run, date: date, light: light)
        // Nothing about the track is there in the workshop, which covers it.
        let isCovered = run.stage == .workshop
        if stats.isHidden != isCovered { (stats.isHidden, stats.wind.isHidden) = (isCovered, isCovered) }
        let isDriving = run.options.isEmpty
        if menu.isHidden != isDriving { menu.isHidden = isDriving }
      }
      menu.translatesAutoresizingMaskIntoConstraints = false
      // It fills the window, and scrolls when that is lower than all of it.
      menu.sizingOptions = []
      view.addSubview(menu)
      NSLayoutConstraint.activate([
        menu.topAnchor.constraint(equalTo: view.topAnchor),
        menu.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        menu.leadingAnchor.constraint(equalTo: view.leadingAnchor),
        menu.trailingAnchor.constraint(equalTo: view.trailingAnchor),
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
