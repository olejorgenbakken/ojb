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

  private weak var view: MTKView?
  private var link: CADisplayLink?
  private let renderer: Renderer
  private let sound = Sound()
  let menu: Menu
  private static let key = "run"
  private var run: Run
  private var game: Game
  private var world: World
  /// Plays one knock in the hand, and gets ready for one that is on its way.
  var knock: (Knock) -> Void = { _ in }
  var prepareKnock: (Knock.Weight) -> Void = { _ in }
  private var prepared: Knock.Weight?
  private var palm = Palm()
  /// The car stood still for the thumbs in the last frame.
  private var hasWaited = false
  /// The nuts are counted at the finish, and a touch does not wait for it.
  private var isHurried = false
  /// What was selected in the last frame, and seconds since that changed.
  private var (touched, untouched) = (Counter(), 0.0)
  /// Where the next track is chosen, and what its places were made for. A sign at one changes only that one.
  private var outlook: Outlook?
  private var made: [Plan] = []
  /// The track the car goes to when all of its place is there.
  private var going: Run.Option?
  var isGoing: Bool { going != nil }
  /// The page the pictures were drawn for, or nothing when they must be drawn again.
  private var pictured: Outlook.Page?
  /// What was drawn last, and with Reduce Motion how much of it is still seen over what takes its place.
  private var layers: [Layer] = []
  private var veil = 0.0
  private var beat = Beat()
  /// When the frame that is drawn now is shown, and for how long.
  private var shownAt: (time: Double, each: Double)?
  /// The run is over, and the picture of it is not made yet.
  private var isToBeShared = false
  /// What the signs around the car were placed for.
  private var placed: Placed?

  /// What was drawn last.
  private var seen: (game: Game, shot: Shot)?
  /// What is drawn until the cloud hides it. The next track waits.
  private var passing: (game: Game, shot: Shot)?

  private struct Placed: Equatable {
    let levels: [Change: Int], model: Model, view: Orbit.View, stand: Stand
  }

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
    return Menu(run: run, wall: Wall(from: .standard), settings: PlayerSettings(from: .standard), isNew: saved == nil)
  }

  init(view: MTKView, menu: Menu) throws {
    renderer = try Renderer(device: view.device)
    view.colorPixelFormat = Renderer.pixelFormat
    if let layer = view.layer as? CAMetalLayer { renderer.queue.addResidencySet(layer.residencySet) }
    (self.menu, run) = (menu, menu.run)
    game = run.game(at: Self.daytime(in: place))
    world = World(track: game.track)
    super.init()
    view.delegate = self
    // The view draws when it is told to, since it does not say when a frame is shown.
    (view.isPaused, view.enableSetNeedsDisplay) = (true, false)
    self.view = view
    #if os(macOS)
      let link = view.displayLink(target: self, selector: #selector(drawNext))
    #else
      let link = CADisplayLink(target: self, selector: #selector(drawNext))
    #endif
    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
    link.add(to: .main, forMode: .common)
    self.link = link
    isToBeShared = true
    menu.chosen = { [weak self] in self?.choose($0) }
    menu.restart = { [weak self] in self?.restart() }
    menu.restartWith = { [weak self] in self?.restart(with: $0) }
    menu.moved = { [weak self] in self?.sound.act(.move) }
    menu.coding = { [weak self] in self?.showRun(of: $0) }
    menu.hurry = { [weak self] in self?.hurry() }
    menu.felt = { [weak self] haptic in
      guard let self else { return }
      #if os(macOS)
        // The finger is there only when it has pressed something.
        guard [.fastened, .bought, .welded, .signPutUp, .trackChosen, .switchedOn].contains(haptic) else { return }
      #endif
      palm.feel(haptic, isStill: world.isStill)
    }
    menu.resumed = { [weak self] in self?.hands?.wait() }
  }

  /// Does what the player chose, and saves it. A track that is left before its end starts again.
  func choose(_ option: Run.Option) {
    // It was heard when it was pressed.
    if going != option { sound.choose(option, in: run, fastening: world.isStill ? 0 : World.fastening) }
    guard run.canChoose(option) else { return }
    if case .track(let index) = option, outlook != nil, !isThere(index) { return going = option }
    going = nil
    // Not from the run before, or everybody who used the same code would get the same runs after it.
    if option == .newRun { return restart() }
    keep { $0.follow(run, choosing: option) }
    var next = run
    next.choose(option)
    let last = run.stage
    run = next
    if run.stage == .ready {
      if let there = outlook?.start() { stand(in: there) } else { load(run, after: world) }
      // The run is kept as it is before the track, and the car goes there at once.
      save()
      run.choose(.go)
    }
    if run.stage == .driving { arrive(from: last) }
    // It hung in the air after the last track, and the run goes on.
    if last == .won { game.stop() }
    if run.stage != .driving { save() }
    menu.show(run)
  }

  /// What is achieved is kept from run to run.
  private func keep(_ find: (inout Wall) -> [Achievement]) { menu.keep(find).forEach(announce) }

  /// In the workshop, or where the next track is chosen.
  private var isBetween: Bool { [.workshop, .tracks].contains(run.stage) }

  /// Seconds since the nuts of the track began to be counted at the finish, or nothing when they are not.
  var paying: Double? { world.paying }

  /// Before the count it can be a jump that came too late.
  func skipCount() { if paying != nil { isHurried = true } }

  /// Down from the ledge to the road. With Reduce Motion it stands there already. Only the first start waits for the thumbs, since
  /// a track that is chosen in a run under way is straight for longer than it takes to put them on the screen.
  private func arrive(from stage: Run.Stage) {
    if !world.isStill { game.arrive(rolling: stage != .ready) }
    if stage == .ready {
      hands?.wait()
      return
    }
    // The page goes away at the same time, and that must not cut it short.
    var words = AttributedString("The car has started")
    words.accessibilitySpeechAnnouncementPriority = .high
    AccessibilityNotification.Announcement(words).post()
  }

  /// A touch does not wait for the camera or for the car.
  private func hurry() {
    world.settle()
    outlook?.home.world.settle()
    if run.stage != .driving { game.stop() }
  }

  /// After a call, another app or a turn of the phone the car stands still, until it is driven again.
  func rest() {
    held = []
    // A track that is on its way does not start by itself after that.
    going = nil
    guard menu.isDriving else { return }
    if hands == nil { menu.pause() } else { hands?.wait() }
  }

  /// Nothing may be drawn while the game is not on the screen. The graphics card would wait for a picture that is never given back, and all
  /// that is drawn on the phone would wait for it. So this draws no more, and is not done before the card is.
  func leave() {
    rest()
    link?.isPaused = true
    renderer.finish()
  }

  func comeBack() {
    // The time away was not a part of any movement.
    beat.skip()
    link?.isPaused = false
  }

  /// What the car stands still for.
  var waitsFor: String? {
    // Not while there is something to see.
    guard menu.isDriving, let hands, hands.isWaiting, !game.isArriving else { return nil }
    return hands.controls == .twoThumbs ? "Hold both thumbs on the screen to drive on" : "Hold a thumb on the screen to drive on"
  }

  /// The thumbs to draw while it waits, until the player has started it a few times.
  func missing(in width: Double) -> Hands.Missing {
    guard menu.isDriving, let hands, menu.settings.starts < PlayerSettings.learned else { return Hands.Missing() }
    return hands.missing(in: width)
  }

  /// Gives up the run it is on.
  func restart() { restart(with: Run(seed: .random(in: Run.seeds))) }

  /// Through a cloud and down to the road of the first track.
  private func restart(with next: Run) {
    pass(to: next)
    run = next
    save()
    menu.show(run)
    run.choose(.go)
    if !world.isStill { game.arriveFromAbove() }
    hands?.wait()
    menu.show(run)
  }

  /// The front page shows where a right code begins, and else where the run is.
  private func showRun(of coded: Run?) { pass(to: coded ?? run) }

  /// To another place. With Reduce Motion it is there at once.
  private func pass(to run: Run) {
    if let there = outlook?.start() { stand(in: there) }
    guard !world.isStill, let seen else { return load(run) }
    if passing == nil {
      passing = seen
      world.enterCloud()
    }
    prepare(run)
  }

  /// With the last track the car goes on from where it is seen on that.
  private func load(_ run: Run, after last: World? = nil) {
    prepare(run)
    enter(after: last)
  }

  private func prepare(_ run: Run) {
    isHurried = false
    game = run.game(at: Self.daytime(in: place, hoursAhead: hoursAhead))
    begin()
  }

  /// A flick from before is not a jump on this track, and nothing that was felt before it goes on.
  private func begin() {
    if hands != nil { hands = Hands(controls: menu.settings.controls) }
    palm.begin()
  }

  private func enter(after last: World?) {
    world = World(track: game.track, after: last)
    passing = nil
    // The time it took to make the track is not driven.
    beat.skip()
  }

  // MARK: The choice of track

  /// All of the place is there, with the car in it.
  private func isThere(_ index: Int) -> Bool { outlook.map { $0.isThere && $0.open == index } ?? false }

  /// The track begins where the car stands already.
  private func stand(in there: Outlook.Place) {
    ((game, world), outlook) = ((there.game, there.world), nil)
    begin()
  }

  private func overlook(in view: MTKView, step: Double, sun: Sun) -> [Layer] {
    let size = view.drawableSize
    let (points, edges) = (view.bounds.size, view.safeAreaInsets)
    let page = Outlook.Page(
      size: [Float(points.width), Float(points.height)], top: Float(edges.top), leading: Float(edges.left), trailing: Float(edges.right),
      scale: Float(Fit(width: points.width, height: points.height).scale))
    func place(_ index: Int) -> Outlook.Place {
      let game = run.preview(of: index, at: Self.daytime(in: self.place, hoursAhead: hoursAhead))
      return Outlook.Place(game, in: World(track: game.track), pay: run.pay(for: run.plans[index]))
    }
    // All are made when the page comes, so that nobody waits for the one that is chosen.
    if outlook?.places.count != run.plans.count { outlook = nil }
    let isNew = outlook == nil
    var now = outlook ?? Outlook(home: Outlook.Place(shown(), in: world), places: run.plans.indices.map(place))
    // Not held twice, or all of it would be copied each time.
    outlook = nil
    now.home.game = shown()
    now.follow(world)
    let changed = isNew ? [] : run.plans.indices.filter { run.plans[$0] != made[$0] }
    for index in changed { now.renew(index, place(index)) }
    // Something else was touched while it waited, or something lies over the page. No track starts behind that.
    if isNew || menu.isSettingUp || menu.isGivingUp || going != menu.crossing.track.map(Run.Option.track) { going = nil }
    if isNew || !changed.isEmpty {
      (made, pictured, menu.games) = (run.plans, nil, now.places.map(\.game))
      // The time it took is not a part of any movement.
      beat.skip()
    }
    let open = now.open
    if now.advance(by: step, to: menu.crossing.track, isGoing: going != nil) {
      renderer.keep(layers, width: Int(size.width), height: Int(size.height))
      veil = 1
    }
    // The one that was open may have become night.
    if pictured != page || open != nil && now.open == nil {
      // They are tried again in the next frame when there was no memory for them, or the card did not answer.
      pictured = renderer.hang(now.pictures(sun: sun, on: page), width: Int(size.width), height: Int(size.height)) ? page : nil
    }
    menu.opened = now.time
    let layers = now.layers(step: step, sun: sun, on: page)
    outlook = now
    return layers
  }

  /// The car as it stands or hangs where a track ended, or as the run has it.
  private func shown() -> Game {
    var shown = (menu.coded ?? run).shown(on: game.track)
    if game.status != .driving { shown.follow(game) }
    return shown
  }

  /// The picture of a run that is over. It is made here, and nothing goes to a server.
  private func drawShared() {
    guard isToBeShared, world.isSettled else { return }
    isToBeShared = false
    guard [.over, .won].contains(run.stage) else { return }
    let sun = Sun(at: .now.addingTimeInterval(Double(hoursAhead) * 3600), from: place)
    var still = world
    still.isStill = true
    let frame = still.frame(shown(), step: 0, sun: sun, shape: 1, shot: menu.shot)
    let ink: Ink = run.stage == .over ? .light : Ink(isNight: still.isNight)
    let size = 1080
    guard let scene = try? renderer.image(of: frame, width: size, height: size, change: { ink.prepare(&$0, width: size, height: size) })
    else { return }
    let picture = ImageRenderer(
      content: SharedPicture(run: run, scene: scene, ink: ink).environment(\.colorScheme, still.isNight ? .dark : .light))
    picture.scale = 3
    menu.shared = picture.cgImage
    beat.skip()
  }

  private func save(_ saved: Run? = nil) {
    UserDefaults.standard.set(try? JSONEncoder().encode(saved ?? run), forKey: Self.key)
  }

  /// Nothing when there is no run, or when it was saved by a version with other rules.
  private static func saved() -> Run? {
    UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Run.self, from: $0) }
  }

  /// The car where the page leaves room for it, and the signs of what is on it around it when it stands still.
  private func bench(in size: CGSize, step: Double) -> Bench {
    menu.orbit.advance(by: step, isStill: world.isStill)
    if menu.orbit.rounds > 2 { keep { $0.turn(in: run) } }
    var bench = Bench(view: menu.orbit.view, stand: stand(in: size), selected: menu.counter.framed, isCarSelected: menu.counter.thing == .car)
    let standing = shown()
    if !menu.orbit.isAtRest || !world.isSettled || game.status == .finished && !game.isStopped {
      // Not each time, so that nothing is drawn again for no reason.
      if placed != nil { (menu.around, placed) = (nil, nil) }
    } else {
      // Where they stand is only worked out when something has changed.
      let now = Placed(levels: run.levels, model: run.model, view: bench.view, stand: bench.stand)
      if now != placed { (menu.around, placed) = (world.around(standing, on: bench), now) }
    }
    if let wanted = menu.counter.wanted { bench.wanted = run.shown(with: wanted, on: game.track) }
    return bench
  }

  private func stand(in size: CGSize) -> Stand {
    let (page, room, edge) = (SIMD2(Float(size.width), Float(size.height)), menu.room, Float(menu.edge))
    // For the first frame, and while the phone is turned.
    guard room.width > 200, room.height > 120, room.maxX <= size.width + 1, edge > 0, edge < page.y else { return Stand(size: page) }
    return Stand(size: page, across: Float(room.minX)...Float(room.maxX), down: Float(room.minY)...Float(room.maxY), edge: edge)
  }

  // The page measures itself again when the screen turns, and can have done that before this.
  func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

  @objc private func drawNext(_ link: CADisplayLink) {
    shownAt = (link.targetTimestamp, link.targetTimestamp - link.timestamp)
    view?.draw()
  }

  func draw(in view: MTKView) {
    let time = beat.step(to: shownAt?.time ?? CACurrentMediaTime(), each: shownAt?.each ?? 1 / 60)
    hands?.controls = menu.settings.controls
    let isWaiting = menu.isDriving && hands?.isWaiting == true
    let isMoving = menu.isDriving && !isWaiting && passing == nil
    if isMoving, hasWaited, menu.settings.starts < PlayerSettings.learned { menu.settings.starts += 1 }
    hasWaited = isWaiting
    world.thumbs = isWaiting ? hands?.thumbs(in: view.bounds.width) : nil
    if isMoving {
      let ways = game.track.ways.count
      var input = Input(held)
      // A flick is a jump only once, so it waits for a frame that moves the game.
      if time > 0, held.isEmpty, let now = hands?.input() { input = now }
      if !game.isStopped { game.advance(by: time, input: input) }
      if game.track.ways.count > ways, let raised = game.raised { tellRaised(raised, game.levels[raised] ?? 1) }
      keep { $0.follow(run, game) }
      // With keys nothing is held that can be felt.
      if hands != nil, !game.isArriving { palm.drive(game, isStill: world.isStill) }
      // They are counted while the car rolls out.
      if game.isDone, game.status == .finished, world.paid == nil {
        let pay = run.pay(for: game)
        func sum(_ lines: [Run.Pay]) -> Int { lines.reduce(0) { $0 + $1.nuts } }
        world.paid = (sum(pay.filter { $0.reason != .times }), sum(pay))
        // The track is done now, also for who closes the game while they are counted.
        var ended = run
        ended.end(game)
        save(ended)
      }
      if game.isDone, game.status != .finished || world.isPaid || isHurried {
        run.end(game)
        if run.stage == .won { sound.act(.win) }
        save()
        menu.show(run)
        (menu.shared, isToBeShared) = (nil, true)
      }
    } else if menu.isDriving {
      if passing == nil {
        if let thumbs = world.thumbs { palm.wait(thumbs: (thumbs.left ? 1 : 0) + (thumbs.right ? 1 : 0)) }
        game.wait(by: time)
      }
    } else if isBetween {
      if world.isStill { game.stop() } else { game.roll(by: time) }
    }
    if run.stage == .driving, !isMoving, passing == nil, game.isInAir { keep { $0.follow(run, game, isPaused: true) } }
    let knocks = palm.knocks(after: time)
    if menu.settings.hasHaptics {
      knocks.forEach(knock)
      if let next = palm.next, next != prepared { prepareKnock(next) }
      prepared = palm.next
    }
    sound.volume = menu.settings.volume
    // It fades out while the car stands still on a track, except where it is made louder.
    if isMoving || game.isOnItsOwn || run.stage != .driving || menu.isSettingUp { sound.update(game: game, isBetween: isBetween, step: time) }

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
    menu.isStill = world.isStill
    world.isEdged = isEdged || menu.settings.isEdged
    let clock = Calendar.current.dateComponents([.hour, .minute], from: date)
    world.hour = Double(clock.hour ?? 0) + Double(clock.minute ?? 0) / 60
    untouched = touched == menu.counter ? untouched + time : 0
    touched = menu.counter
    let page = Stand(size: SIMD2(Float(view.bounds.width), Float(view.bounds.height)))
    let trailing = Double(view.safeAreaInsets.right)
    if trailing != menu.trailing { menu.trailing = trailing }
    // Right below the thread. Only how far down it is comes from the page.
    world.purse = page.purse(down: menu.purse.map { Float($0.midY) }, trailing: Float(trailing))
    world.isLow = Stand.isLow(page.size)
    (world.hasPurse, world.isPageOpen, world.roll) = (!menu.isSettingUp && passing == nil, menu.isOpen, menu.roll())
    (world.untouched, world.isHeld) = (min(untouched, menu.orbit.sinceTouch), menu.orbit.isHeld)
    let (drawn, shot) = passing ?? (menu.shot == .driving ? game : shown(), menu.shot)
    seen = (drawn, shot)
    veil = max(0, veil - time / 0.2)
    if shot == .ledge, passing == nil, size.width > 0, size.height > 0 {
      layers = overlook(in: view, step: time, sun: sun)
    } else {
      outlook = nil
      layers = [
        Layer(
          world.frame(
            drawn, step: time, sun: sun,
            shape: Float(size.width / max(size.height, 1)), shot: shot,
            bench: shot == .workshop ? bench(in: view.bounds.size, step: time) : Bench()))
      ]
    }
    if (outlook?.seen.world ?? world).isFlockUp { sound.act(.wings) }
    // Down from the top, and how wide, in points.
    let high = Double(view.bounds.height) / 2
    let fall = world.nutFall.map { CGPoint(x: Double($0.y) * high, y: (1 - Double($0.x)) * high) }
    if fall != menu.fall { menu.fall = fall }
    if let hit = world.nutHit {
      sound.act(.nut(hit))
      // Only the first time, since the rest is small.
      if hit == 1 { menu.felt(.nutDown) }
    }
    menu.isStill = world.isStill
    menu.show(isNight: (outlook?.seen.world ?? world).isNight)
    if let front = layers.last { menu.show(front.frame.shine) }
    show(game, run)
    if let drawable = view.currentDrawable { renderer.draw(layers, veil: veil, into: drawable) }
    if let going, case .track(let index) = going, isThere(index) { choose(going) }
    if passing != nil, world.isCovered { enter(after: world) }
    drawShared()
  }
}
