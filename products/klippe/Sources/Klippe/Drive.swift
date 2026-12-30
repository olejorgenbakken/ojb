import Driving
import MetalKit
import Shapes
import Sky
import SwiftUI
import World

/// Runs the game and draws it, and takes the run from track to track.
@MainActor
final class Drive: NSObject, MTKViewDelegate {
  /// The keys that drive.
  var held: Set<Key> = []
  /// Only on a touch screen.
  var hands: Hands? { didSet { menu.hasHands = hands != nil } }
  /// Called for every frame, to show the state of the car.
  var show: (Game, Run) -> Void = { _, _ in }
  /// Called the first time something is achieved.
  var announce: (Achievement) -> Void = { _ in }
  /// Called when a way has raised an upgrade, with the level it has now.
  var tellRaised: (Change, Int) -> Void = { _, _ in }
  /// Moves the clock, to see another time of the day.
  var hoursAhead = 0

  private let renderer: Renderer
  private let sound = Sound()
  let menu: Menu
  private static let key = "run"
  private static let seenKey = "phenomena"
  private var run: Run
  private var game: Game
  private var world: World
  private var arePreviewsHigh = false
  private var lastTime = CACurrentMediaTime()
  private var lastSelected: Change?
  private var lastLevels: [Change: Int] = [:]

  /// The real time of the day where the player is.
  private static func daytime(in place: Place, hoursAhead: Int = 0) -> Daytime {
    let sun = Sun(at: .now.addingTimeInterval(Double(hoursAhead) * 3600), from: place)
    return Daytime(altitude: sun.altitude, azimuth: sun.azimuth)
  }

  private let place: Place = {
    let zone = TimeZone.current
    let table = (try? String(contentsOfFile: "/usr/share/zoneinfo/zone.tab", encoding: .utf8)) ?? ""
    return Place(timeZone: zone.identifier, table: table)
      ?? Place(latitude: 45, longitude: Double(zone.secondsFromGMT()) / 240)
  }()

  /// The run that was saved, or a new one, and all that is kept from run to run.
  static func menu() -> Menu {
    // `--with hopper,focus` starts a run with those, to try what is seldom offered.
    let words = CommandLine.arguments
    let run: Run
    let saved = Self.saved()
    if let index = words.firstIndex(of: "--with"), words.indices.contains(index + 1) {
      let changes = words[index + 1].split(separator: ",").compactMap { Change(rawValue: String($0)) }
      run = Run(seed: .random(in: Run.seeds), trying: Set(changes.prefix(Run.slots)))
    } else {
      run = saved ?? Run(seed: .random(in: Run.seeds))
    }
    let seen = UserDefaults.standard.stringArray(forKey: Self.seenKey) ?? []
    return Menu(run: run, seen: Set(seen.compactMap(Achievement.init(name:))), settings: PlayerSettings(from: .standard), isNew: saved == nil)
  }

  init(view: MTKView, menu: Menu) throws {
    renderer = try Renderer(device: view.device)
    view.colorPixelFormat = Renderer.pixelFormat
    if let layer = view.layer as? CAMetalLayer { renderer.queue.addResidencySet(layer.residencySet) }
    (self.menu, run) = (menu, menu.run)
    game = run.game(at: Self.daytime(in: place))
    world = World(track: game.track)
    super.init()
    try renderer.load(world.meshes)
    view.delegate = self
    drawPreviews(isWide: view.isWide)
    drawShared()
    menu.chosen = { [weak self] in self?.choose($0) }
    menu.restart = { [weak self] in self?.restart() }
    menu.restartWith = { [weak self] in self?.restart(with: $0) }
    menu.moved = { [weak self] in self?.sound.act(.move) }
    menu.coding = { [weak self] in self?.showRun(of: $0) }
    menu.resumed = { [weak self] in self?.hands?.wait() }
  }

  /// Does what the player chose, and saves it. A track that is left before its end starts again.
  func choose(_ option: Run.Option) {
    sound.choose(option, in: run)
    guard run.canChoose(option) else { return }
    // Not from the run before, or everybody who used the same code would get the same runs after it.
    if option == .newRun { return restart() }
    var next = run
    next.choose(option)
    // Without room for the new track, nothing is chosen.
    if next.stage == .ready, !load(next) { return }
    run = next
    if option == .tracks { drawPreviews(isWide: arePreviewsHigh) }
    if run.stage != .driving { save() }
    menu.show(run)
  }

  /// After a call, another app or a turn of the phone the car stands still, until it is driven again.
  func rest() {
    held = []
    guard menu.isDriving else { return }
    if hands == nil { menu.pause() } else { hands?.wait() }
  }

  /// What the car stands still for.
  var waitsFor: String? {
    guard menu.isDriving, let hands, hands.isWaiting else { return nil }
    return hands.controls == .twoThumbs ? "Hold both thumbs on the screen to drive on" : "Hold a thumb on the screen to drive on"
  }

  /// Gives up the run it is on.
  func restart() { restart(with: Run(seed: .random(in: Run.seeds))) }

  private func restart(with next: Run) {
    guard load(next) else { return }
    run = next
    save()
    menu.show(run)
  }

  /// The front page shows where a right code begins, and else where the run is.
  private func showRun(of coded: Run?) { _ = load(coded ?? run) }

  private func load(_ run: Run) -> Bool {
    let newGame = run.game(at: Self.daytime(in: place, hoursAhead: hoursAhead))
    let newWorld = World(track: newGame.track)
    guard (try? renderer.load(newWorld.meshes)) != nil else { return false }
    game = newGame
    world = newWorld
    // A flick from before is not a jump on this track.
    if hands != nil { hands = Hands(controls: menu.settings.controls) }
    // The time it took to make the track is not driven.
    lastTime = CACurrentMediaTime()
    return true
  }

  /// Behind the tracks to choose from. Without them the cards are plain. Cards that stand beside each other are high.
  private func drawPreviews(isWide: Bool) {
    arePreviewsHigh = isWide
    guard run.stage == .tracks else { return }
    let sun = Sun(at: .now.addingTimeInterval(Double(hoursAhead) * 3600), from: place)
    menu.games = run.plans.indices.map { run.preview(of: $0, at: Self.daytime(in: place, hoursAhead: hoursAhead)) }
    menu.previews = (try? renderer.previews(of: menu.games, sun: sun, areHigh: isWide)) ?? []
    // The meshes of the track it is on are needed again.
    try? renderer.load(world.meshes)
    lastTime = CACurrentMediaTime()
  }

  /// The picture of a run that is over. It is made here, and nothing goes to a server.
  private func drawShared() {
    menu.shared = nil
    guard [.over, .won].contains(run.stage) else { return }
    let sun = Sun(at: .now.addingTimeInterval(Double(hoursAhead) * 3600), from: place)
    var still = world
    still.isStill = true
    let frame = still.frame(run.shown(on: game.track), step: 0, sun: sun, shape: 1, shot: menu.shot)
    let ink: Ink = run.stage == .over ? .light : Ink(isNight: still.isNight)
    let size = 1080
    guard let scene = try? renderer.image(of: frame, width: size, height: size, change: { ink.prepare(&$0, width: size, height: size) })
    else { return }
    let picture = ImageRenderer(
      content: SharedPicture(run: run, scene: scene, ink: ink).environment(\.colorScheme, still.isNight ? .dark : .light))
    picture.scale = 3
    menu.shared = picture.cgImage
    lastTime = CACurrentMediaTime()
  }

  private func save() {
    UserDefaults.standard.set(try? JSONEncoder().encode(run), forKey: Self.key)
  }

  /// Nothing when there is no run, or when it was saved by a version with other rules.
  private static func saved() -> Run? {
    UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Run.self, from: $0) }
  }

  /// Towards what was just selected, and back when nothing is.
  private func turnCar(by step: Double) {
    let selected = menu.shownPart
    if selected != lastSelected {
      if let selected {
        menu.orbit.look(at: selected, level: menu.wanted == nil ? run.level(selected) : run.nextLevel(selected))
      } else if run.levels == lastLevels {
        // What was just bought is seen until it is in its place, and after that too.
        menu.orbit.lookAway()
      }
    }
    (lastSelected, lastLevels) = (selected, run.levels)
    menu.orbit.advance(by: step, isStill: world.isStill)
  }

  private func bench(in size: CGSize) -> Bench {
    var bench = Bench(view: menu.orbit.view, selected: menu.shownPart)
    let room = menu.room
    if !room.isEmpty, size.width > 0, size.height > 0 {
      bench.room = (room.minY / size.height)...(room.maxY / size.height)
      bench.across = (room.minX / size.width)...(room.maxX / size.width)
    }
    if let wanted = menu.wanted { bench.wanted = run.shown(with: wanted, on: game.track) }
    return bench
  }

  func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
    if (size.width > size.height) != arePreviewsHigh { drawPreviews(isWide: size.width > size.height) }
  }

  func draw(in view: MTKView) {
    let now = CACurrentMediaTime()
    if now - lastTime > 0.25 { lastTime = now - 0.25 }
    // Whole steps, so that a small difference between frames is not seen as a stutter.
    let time = ((now - lastTime) * 120).rounded() / 120
    lastTime += time
    hands?.controls = menu.settings.controls
    let isMoving = menu.isDriving && hands?.isWaiting != true
    if isMoving {
      let ways = game.track.ways.count
      var input = Input(held)
      // A flick is a jump only once, so it waits for a frame that moves the game.
      if time > 0, held.isEmpty, let now = hands?.input() { input = now }
      game.advance(by: time, input: input)
      if game.track.ways.count > ways, let raised = game.raised { tellRaised(raised, game.levels[raised] ?? 1) }
      // They are kept from run to run.
      for achievement in game.achievements.subtracting(menu.seen) {
        menu.see(achievement)
        UserDefaults.standard.set(menu.seen.map(\.name), forKey: Self.seenKey)
        announce(achievement)
      }
      if game.isStopped {
        run.end(game)
        if run.stage == .won { sound.act(.win) }
        save()
        menu.show(run)
        drawShared()
      }
    }
    sound.volume = menu.settings.volume
    // It fades out while the car stands still on a track, except where it is made louder.
    if isMoving || run.stage != .driving || menu.isSettingUp { sound.update(game: game, step: time) }

    let date = Date.now.addingTimeInterval(Double(hoursAhead) * 3600)
    let sun = Sun(at: date, from: place)
    let size = view.drawableSize
    #if os(macOS)
      world.isStill = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
      let isEdged = NSWorkspace.shared.accessibilityDisplayShouldDifferentiateWithoutColor
    #else
      world.isStill = UIAccessibility.isReduceMotionEnabled
      let isEdged = UIAccessibility.shouldDifferentiateWithoutColor
    #endif
    world.isEdged = isEdged || menu.settings.isEdged
    let shot = menu.shot
    if shot == .workshop { turnCar(by: time) }
    let frame = world.frame(
      shot == .driving ? game : (menu.coded ?? run).shown(on: game.track), step: time, sun: sun,
      shape: Float(size.width / max(size.height, 1)), shot: shot,
      bench: shot == .workshop ? bench(in: view.bounds.size) : Bench())
    menu.show(isNight: world.isNight)
    menu.show(frame.shine)
    show(game, run)
    if let drawable = view.currentDrawable { renderer.draw(frame, into: drawable) }
  }
}

extension MTKView {
  fileprivate var isWide: Bool { bounds.width > bounds.height }
}
