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
  /// Called for every frame, to show the state of the sled.
  var show: (Game, UInt64, Date, Light) -> Void = { _, _, _, _ in }
  /// Called for every frame, with what the ways ahead give or take, and where to show it.
  var showSigns: ([Sign]) -> Void = { _ in }
  /// Moves the clock, to see another time of the day.
  var hoursAhead = 0

  private let renderer: Renderer
  private let sound = Sound()
  /// Shown on the screen, so that a track can be talked about.
  private var seed: UInt64
  private var game: Game
  private var world: World
  private var path: Path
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
    path = Path(track)
    super.init()
    try renderer.load(world.meshes)
  }

  func restart() {
    // What was given and taken lasts until a run is over.
    let changes = game.status == .finished ? game.changes : []
    let newSeed = UInt64.random(in: 1...9999)
    let track = Track(seed: newSeed, without: changes)
    let newWorld = World(track: track)
    // Without room for the new track, the last one goes on.
    guard (try? renderer.load(newWorld.meshes)) != nil else { return }
    seed = newSeed
    game = Game(track: track, changes: changes)
    world = newWorld
    path = Path(track)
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
    world.isCalm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    let frame = world.frame(
      game, step: time, sun: sun, shape: Float(size.width / max(size.height, 1)))
    show(game, seed, date, frame.light)
    showSigns(signs(camera: frame.camera, size: view.bounds.size))
    if let drawable = view.currentDrawable { renderer.draw(frame, into: drawable) }
  }

  /// Large from far away, since there is little time to choose.
  private func signs(camera: Camera, size: CGSize) -> [Sign] {
    guard let fork = game.nextFork else { return [] }
    let start = game.track.floors[fork.leftFloor].start
    guard start - game.sled.z < 260, start > game.sled.z else { return [] }
    let ways = [(fork.leftFloor, fork.left, -1.0), (fork.rightFloor, fork.right, 1.0)]
    let middle = point([0, game.track.floors[fork.leftFloor].top + 4, start])
    return ways.map { index, change, side in
      let floor = game.track.floors[index]
      var at = point([floor.centre.x, floor.top + 4, start])
      // Never so close that they cover each other.
      at.x = middle.x + side * max(44, abs(at.x - middle.x))
      return Sign(change: change, at: at)
    }

    func point(_ onTrack: SIMD3<Double>) -> CGPoint {
      let seen = camera.matrix * SIMD4(path.place(onTrack), 1)
      return CGPoint(
        x: size.width * Double(seen.x / seen.w + 1) / 2,
        y: size.height * Double(seen.y / seen.w + 1) / 2)
    }
  }
}

struct Sign {
  var change: Change
  /// In the view, from the lower left.
  var at: CGPoint
}
