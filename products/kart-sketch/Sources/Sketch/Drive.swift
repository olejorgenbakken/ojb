import AppKit
import Driving
import MetalKit
import Shapes
import Sky
import World

/// Runs the game and draws it, and starts a new track when asked to.
@MainActor
final class Drive: NSObject, MTKViewDelegate {
  var input = Input()
  /// Called for every frame, to show the state of the car.
  var show: (Game, UInt64, Date, Light) -> Void = { _, _, _, _ in }
  /// Moves the clock, to see another time of the day.
  var hoursAhead = 0

  private let renderer: Renderer
  private let sound = Sound()
  /// Shown on the screen, so that a track can be talked about.
  private var seed: UInt64
  private var game: Game
  private var world: World
  private var lastTime = CACurrentMediaTime()

  private let place: Place = {
    let zone = TimeZone.current
    let table = (try? String(contentsOfFile: "/usr/share/zoneinfo/zone.tab", encoding: .utf8)) ?? ""
    return Place(timeZone: zone.identifier, table: table)
      ?? Place(latitude: 45, longitude: Double(zone.secondsFromGMT()) / 240)
  }()

  init(view: MTKView) throws {
    renderer = try Renderer(device: view.device)
    view.colorPixelFormat = Renderer.pixelFormat
    if let layer = view.layer as? CAMetalLayer { renderer.queue.addResidencySet(layer.residencySet) }
    seed = .random(in: 1...9999)
    let track = Track(seed: seed)
    game = Game(track: track)
    world = World(track: track)
    super.init()
    try renderer.load(world.meshes)
  }

  func restart() {
    let changes = game.status == .finished ? game.kept : []
    let newSeed = UInt64.random(in: 1...9999)
    // A consumable is gone, but has its level the next time.
    let levels = game.status == .finished ? game.levels : [:]
    let highest = game.status == .finished ? game.highest : []
    let track = Track(seed: newSeed, without: highest)
    let newWorld = World(track: track)
    // Without room for the new track, the last one goes on.
    guard (try? renderer.load(newWorld.meshes)) != nil else { return }
    seed = newSeed
    game = Game(track: track, changes: changes, levels: levels)
    world = newWorld
    // The time it took to make the track is not driven.
    lastTime = CACurrentMediaTime()
  }

  func toggleSound() { sound.toggle() }

  func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

  func draw(in view: MTKView) {
    let now = CACurrentMediaTime()
    if now - lastTime > 0.25 { lastTime = now - 0.25 }
    // Whole steps, so that a small difference between frames is not seen as a stutter.
    let time = ((now - lastTime) * 120).rounded() / 120
    lastTime += time
    game.advance(by: time, input: input)
    sound.update(game: game, step: time)

    let date = Date.now.addingTimeInterval(Double(hoursAhead) * 3600)
    let sun = Sun(at: date, from: place)
    let size = view.drawableSize
    world.isStill = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    let frame = world.frame(
      game, step: time, sun: sun, shape: Float(size.width / max(size.height, 1)))
    show(game, seed, date, frame.light)
    if let drawable = view.currentDrawable { renderer.draw(frame, into: drawable) }
  }
}
