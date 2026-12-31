import Driving
import Observation
import Metal
import Sky
import SwiftUI
import World

/// What is shown when the player is not driving, and what is selected.
@MainActor @Observable
final class Menu {
  private(set) var run: Run
  /// The number plates of all runs. It is saved as soon as there is something new, and before the run is.
  private(set) var wall: Wall { didSet { wall.save(to: .standard) } }
  var settings: PlayerSettings {
    didSet {
      settings.save(to: .standard)
      if settings.hasHaptics, !oldValue.hasHaptics { felt(.switchedOn) }
    }
  }
  /// Until the first track ever is finished or lost.
  private(set) var isNew: Bool
  /// The game was opened with a run that is between two tracks, and the front page comes first.
  private var isBack: Bool
  /// What the front page asks for before a new run begins.
  private(set) var question: Question?
  /// What is written so far, as it is in a code.
  private(set) var code = ""
  /// The picture of a run that is over, to be sent.
  var shared: CGImage?
  /// Over the road, until the player drives on.
  private(set) var isPaused = false
  /// When a key was last pressed, and whether it is held. What the keys choose is gone to, and what a finger chooses is there.
  @ObservationIgnored private(set) var keyed = (at: Date.distantPast, isHeld: false)
  private(set) var isSettingUp = false
  /// The wall of number plates is over the settings.
  private(set) var isAtWall = false
  /// The plate that is in front of everything.
  private(set) var plate: Plate?
  /// The one the keys are at, how many there are beside each other, and where they hang.
  private(set) var focused: Achievement?
  @ObservationIgnored var columns = 2
  @ObservationIgnored var places: [Achievement: CGRect] = [:]
  /// It asks whether the run is to end for the one on the back of a plate.
  var isAskingToStart = false
  /// It asks whether the run is to end.
  var isGivingUp = false
  /// It is driven with fingers on the screen, and not with keys.
  var hasHands = false
  private(set) var selected: Run.Option?
  /// What is touched in the workshop.
  private(set) var counter = Counter()
  /// What is touched where the next track is chosen.
  private(set) var crossing = Crossing()
  @ObservationIgnored private var press = Press()
  /// The offers that were there before the new ones, which turn around.
  private(set) var renewed: Renewed?
  /// When something was chosen that costs more than there is.
  private(set) var stuck: Date?
  /// With Reduce Motion. It is set when the world is drawn.
  @ObservationIgnored var isStill = false
  /// The large button has just bought or removed something, and is away for a moment.
  private(set) var isEmptied = false
  /// The keys are at the arrow in the workshop.
  private(set) var isOnward = false
  /// The signs around the car, when it stands still.
  var around: Around?
  private(set) var isNight = false
  /// What the signs of metal reflect, or nothing before anything is drawn.
  private(set) var shine: Alloy.Shine?
  /// The tracks to choose from as they will be.
  var games: [Game] = []
  /// Seconds since the one that is chosen was touched. The pictures are drawn with the world, and what lies on them moves with them.
  @ObservationIgnored var opened = 0.0
  /// How the car is turned, and where on the screen there is room for it. They are read when it is drawn.
  @ObservationIgnored var orbit = Orbit()
  @ObservationIgnored var room = CGRect.zero
  /// What a phone has over the right edge of the screen, in points.
  var trailing = 0.0
  /// And where the edge of the stone is, in the workshop.
  var edge = 0.0
  /// Any track, for a car that stands still.
  let standing = Track(seed: 1)
  /// For a picture, which cannot show what scrolls.
  @ObservationIgnored var isPicture = false
  @ObservationIgnored var chosen: (Run.Option) -> Void = { _ in }
  @ObservationIgnored var moved: () -> Void = {}
  /// In the hand, when the player wants it. Not from a view, since the menus are gone in the moment a track is chosen.
  @ObservationIgnored var felt: (Haptic) -> Void = { _ in }
  @ObservationIgnored var restart: () -> Void = {}
  @ObservationIgnored var restartWith: (Run) -> Void = { _ in }
  @ObservationIgnored var resumed: () -> Void = {}
  /// A right code was written, or it is not there any more.
  @ObservationIgnored var coding: (Run?) -> Void = { _ in }
  /// Nothing is written any more, so the keys are for the game again.
  @ObservationIgnored var wrote: () -> Void = {}
  /// The words are there. After the road the picture turns to the page first, and nothing lies over the car.
  private(set) var isOpen = true { didSet { if isOpen, !oldValue { feelPlates() } } }
  /// The place the page of the workshop leaves for the nut, which is drawn with the world: it is the one from the road. Nothing until this
  /// screen has shown it.
  var purse: CGRect?
  /// How wide the nut is while it falls there, and how far down, in points.
  var fall: CGPoint?
  /// The last time the sum in the workshop became another, while the nut turned as far.
  private(set) var turn: Turn?

  struct Plate: Equatable {
    let achievement: Achievement
    /// Where it hangs.
    let from: CGRect
    /// How many times it was turned around.
    var turns = 0
    var isLeaving = false
  }

  struct Turn {
    let from: Int, to: Int
    let began = Date.now
  }
  /// A touch does not wait for the camera.
  @ObservationIgnored var hurry: () -> Void = {}
  /// Called while the last page is still there, so that it can fade.
  @ObservationIgnored var leaving: () -> Void = {}
  @ObservationIgnored private var openedAt = ContinuousClock.now
  @ObservationIgnored private var takesFrom = ContinuousClock.now + .milliseconds(400)
  @ObservationIgnored private var volumeBefore = 1.0

  enum Question { case newRun, code }

  struct Renewed {
    let run: Run
    let at = Date.now

    /// Seconds since the sign at this place began to turn. Below 0 it waits for the one to its left.
    func seconds(_ index: Int, at now: Date = .now) -> Double { now.timeIntervalSince(at) - Moves.offersApart * Double(index) }
  }

  /// How far the nut in the workshop is turned now, in degrees. It turns while the sum counts, and is stuck when something costs too much.
  func roll(at now: Date = .now) -> Double {
    if isStill { return 0 }
    if let turn {
      let (degrees, seconds) = Moves.nuts(from: turn.from, to: turn.to)
      let share = Moves.count(now.timeIntervalSince(turn.began), of: seconds)
      if share < 1 { return degrees * share }
    }
    return stuck.map { Moves.stuck(now.timeIntervalSince($0)) } ?? 0
  }

  init(run: Run, wall: Wall = Wall(), settings: PlayerSettings = PlayerSettings(), isNew: Bool = false) {
    (self.run, self.wall, self.settings, self.isNew) = (run, wall, settings, isNew)
    isBack = [.workshop, .tracks].contains(run.stage)
    selected = first
  }

  var isShown: Bool { run.stage != .driving || isPaused || isSettingUp }
  var isDriving: Bool { !isShown }

  /// The numbers at the top are only there on the road, and not beside a box that is as high as they are.
  func hidesNumbers(isWide: Bool) -> Bool { isSettingUp || run.stage != .driving || isPaused && isWide }

  var isAtFront: Bool { run.stage == .ready || isBack }

  /// What is drawn behind the menus.
  var shot: Shot {
    if isAtFront { return .edge }
    return switch run.stage {
    case .workshop: .workshop
    case .won: .leap
    case .over: .fall
    case .tracks: .ledge
    case .ready, .driving: .driving
    }
  }

  /// Seconds from the end of a track until there are words.
  private var delay: Double {
    if isStill { return 0 }
    return switch run.stage {
    case .workshop: World.pageComes
    case .over: 0.7
    case .won: 1.6
    default: 0
    }
  }

  private func open(isFromRoad: Bool) {
    let delay = isFromRoad ? self.delay : 0
    // A thumb that was driving a moment ago does not choose anything, and between two pages nobody waits.
    takesFrom = .now + .seconds(delay + (isFromRoad ? 0.35 : 0.15))
    isOpen = delay == 0
    openedAt = .now
    guard !isOpen else { return feelPlates() }
    let stage = run.stage
    Task {
      try? await Task.sleep(for: .seconds(delay))
      if run.stage == stage { isOpen = true }
    }
  }

  /// The plates of what was achieved are on the page of a run that is over.
  private func feelPlates() { if [.over, .won].contains(run.stage), !wall.fresh.isEmpty { felt(.newPlate) } }

  /// Where a track is chosen nothing is, so that all are seen as they are.
  private var first: Run.Option? { run.stage == .tracks ? nil : run.options.first }

  /// Only when it changes, so that nothing is drawn again for no reason.
  func show(isNight: Bool) { if isNight != self.isNight { self.isNight = isNight } }

  /// The light changes a little all the time, and is only shown when it can be seen.
  func show(_ shine: Alloy.Shine) {
    if let old = self.shine, old.isLike(shine) { return }
    self.shine = shine
  }

  /// Gives what was found for the first time.
  func keep(_ find: (inout Wall) -> [Achievement]) -> [Achievement] {
    var next = wall
    let new = find(&next)
    if next != wall { wall = next }
    return new
  }

  /// The page at once, for one who does not wait. A last jump on the track is not meant for this.
  func hasten() {
    guard !isOpen, ContinuousClock.now - openedAt > .milliseconds(350) else { return }
    hurry()
    isOpen = true
    takesFrom = .now + .milliseconds(250)
  }

  /// Where the picture of the last page is parted, so that what came from above goes up again and the rest goes down, or to the
  /// side in the workshop on a wide screen.
  func parted(_ page: CGRect) -> (slice: CGRect, remainder: CGRect) {
    let isWide = page.width > page.height
    if run.stage == .workshop, !isAtFront, room.width > 0 {
      return isWide ? page.divided(atDistance: room.maxX, from: .minXEdge) : page.divided(atDistance: room.maxY, from: .minYEdge)
    }
    return page.divided(atDistance: page.height / 2, from: .minYEdge)
  }

  func show(_ run: Run) {
    let hasMoved = run.stage != self.run.stage
    let isFromRoad = self.run.stage == .driving
    if hasMoved { leaving() }
    let before = self.run.nuts
    turn = !hasMoved && run.stage == .workshop && run.nuts != before ? Turn(from: before, to: run.nuts) : nil
    if let haptic = Haptic(from: self.run, to: run) { felt(haptic) }
    self.run = run
    // What was chosen is done, or is not there any more.
    counter.clear()
    if hasMoved { crossing = Crossing() }
    if hasMoved, run.stage == .workshop { orbit.enter() }
    crossing.settle(in: run)
    isOnward = false
    if run.stage != .driving { isPaused = false }
    if run.stage == .ready, run.number == 1, !wall.fresh.isEmpty { wall.begin() }
    if ![.ready, .driving].contains(run.stage) { isNew = false }
    isBack = false
    if question == .code { wrote() }
    (question, code) = (nil, "")
    if hasMoved { open(isFromRoad: isFromRoad) }
    if hasMoved || !(selected.map(run.options.contains) ?? true) { selected = first }
  }

  // MARK: Pause, settings and giving up

  func pause() { if isDriving { isPaused = true } }

  func resume() {
    isPaused = false
    resumed()
  }

  func showSettings() {
    isOpen = true
    if question != nil { ask(nil) }
    pause()
    isSettingUp = true
  }

  /// And the wall that is over them.
  func hideSettings() {
    leaveWall()
    (plate, isSettingUp) = (nil, false)
  }

  /// One step back, and from the road to the pause.
  func goBack() {
    if plate != nil { putBack() } else if isAtWall { leaveWall() } else if isSettingUp { hideSettings() } else if question != nil { ask(nil) } else if isInWorkshop { stepBack() } else if isAtTracks { atTracks { $0.stepBack(in: run) } } else if isPaused { resume() } else { pause() }
  }

  // MARK: The number plates

  func showWall() {
    // The keys go to the wall, and not to a code.
    if question != nil { ask(nil) }
    isAtWall = true
  }

  func leaveWall() { (isAtWall, focused, places) = (false, nil, [:]) }

  func bring(_ achievement: Achievement, from place: CGRect) {
    if plate == nil { plate = Plate(achievement: achievement, from: place) }
  }

  /// Only one that is found has a back.
  func turnPlate() { if let plate, !plate.isLeaving, wall[plate.achievement] != nil { self.plate?.turns += 1 } }

  /// It goes back to where it hangs, and is there a moment later.
  func putBack() { plate?.isLeaving = true }
  func dropPlate() { plate = nil }

  /// The run on the back of the plate, once more. It asks first, when there is something to lose.
  func askToStart(_ code: String) { if hasMuchToLose { isAskingToStart = true } else { startAgain() } }

  func startAgain() {
    guard let code = plate.flatMap({ wall[$0.achievement]?.code }), let run = Run(code: code) else { return }
    hideSettings()
    restartWith(run)
  }

  private func pressAtWall(_ key: Key) {
    let all = Achievement.allCases
    let ways: [Key: Int] = [.left: -1, .right: 1, .up: -columns, .down: columns]
    if let way = ways[key] {
      let now = focused.flatMap { all.firstIndex(of: $0) } ?? -max(1, way)
      focused = all[max(0, min(all.count - 1, now + way))]
    } else if key == .space || key == .enter {
      if let focused, let place = places[focused] { bring(focused, from: place) } else { leaveWall() }
    }
  }

  // MARK: The front page

  /// On to the track, or to where the run was.
  func go() {
    if run.stage == .ready { return choose(.go) }
    leaving()
    isBack = false
    open(isFromRoad: false)
  }

  /// The same one again takes it away.
  func ask(_ next: Question?) {
    let wasWriting = question == .code
    question = question == next ? nil : next
    if wasWriting, question != .code {
      write("")
      wrote()
    }
  }

  /// The run that the code gives, when it is right.
  var coded: Run? { Run(code: code) }

  /// Gives back what was written as it is in a code.
  @discardableResult func write(_ text: String) -> String {
    let before = coded
    code = String(Run.signs(in: text).prefix(Run.codeLength))
    if coded != before { coding(coded) }
    return code
  }

  func startCoded() { if let coded { restartWith(coded) } }

  var hasMuchToLose: Bool { ![.over, .won].contains(run.stage) && (run.stage != .ready || run.number > 1) }

  /// Asks first, when there is something to lose.
  func askForNewRun() {
    hideSettings()
    guard hasMuchToLose else { return restart() }
    if isAtFront {
      if question != .newRun { ask(.newRun) }
      return
    }
    pause()
    isGivingUp = true
  }

  func toggleSound() {
    if settings.volume > 0 { (volumeBefore, settings.volume) = (settings.volume, 0) } else { settings.volume = volumeBefore }
  }

  // MARK: Choosing

  func press(_ key: Key, isRepeat: Bool = false) {
    keyed = (.now, isRepeat)
    let doesIt = key == .space || key == .enter
    guard isOpen else {
      if doesIt { hasten() }
      return
    }
    if plate != nil {
      if doesIt { turnPlate() }
    } else if isAtWall {
      pressAtWall(key)
    } else if isSettingUp {
      if doesIt { hideSettings() }
      if key == .left || key == .right { settings.volume = max(0, min(1, settings.volume + (key == .left ? -0.1 : 0.1))) }
    } else if isPaused {
      if doesIt { resume() }
    } else if isAtFront {
      if doesIt { question == .newRun ? restart() : go() }
    } else if isInWorkshop {
      pressInWorkshop(key)
    } else if isAtTracks {
      pressAtTracks(key)
    } else {
      switch key {
      case .up, .left: move(by: -1)
      case .down, .right: move(by: 1)
      case .space, .enter: if let selected { choose(selected) }
      default: break
      }
    }
  }

  private func move(by step: Int) {
    let options = run.options
    guard !options.isEmpty else { return }
    let now = selected.flatMap { options.firstIndex(of: $0) } ?? (step > 0 ? -1 : 0)
    selected = options[(now + step + options.count) % options.count]
    moved()
  }

  /// Not at once, so that a touch meant for the car or for the screen before does not choose anything.
  func choose(_ option: Run.Option) {
    guard isShown, ContinuousClock.now > takesFrom else { return }
    if option == .newOffers, run.canChoose(option) { renewed = Renewed(run: run) }
    chosen(option)
  }

  // MARK: The workshop

  private var isInWorkshop: Bool { run.stage == .workshop && !isBack }
  private static var now: Double { ProcessInfo.processInfo.systemUptime }

  /// What the large button does now.
  var deal: Counter.Deal { counter.deal(in: run) }

  /// A touch there only chooses.
  func touch(_ thing: Counter.Thing) { change { $0.touch(thing, in: run) } }

  /// Beside everything, or on the car.
  func touch(at x: Double, _ y: Double) {
    // While the car turns, a touch only stops it.
    guard let around else {
      hurry()
      orbit.hold()
      return orbit.release()
    }
    // The signs are close to the car, so it is not chosen in the middle of using a tool.
    if around.isOnCar(x, y) { if counter.open(in: run).isEmpty { touch(.car) } } else { change { $0.clear() } }
  }

  private func stepBack() { change { $0.stepBack() } }

  private func change(_ how: (inout Counter) -> Void) {
    let before = counter
    how(&counter)
    isOnward = false
    guard counter != before else { return }
    press.chose(at: Self.now)
    if counter.thing != before.thing, counter.isShort(in: run) {
      stuck = .now
      felt(.tooFew)
    }
    moved()
  }

  /// What the large button does, in the workshop and where a track is chosen.
  private var action: Run.Option? { isAtTracks ? crossing.act(in: run) : deal.option }

  func beginPress() {
    press.begin(on: action, at: Self.now)
    if isEmptied { rest() }
  }

  func endPress() { if let option = press.end(on: action) { act(option) } }

  private func act(_ option: Run.Option) {
    let before = run
    choose(option)
    guard run != before else { return }
    press.acted(at: Self.now)
    isEmptied = isInWorkshop && option != .newOffers
    if isEmptied { rest() }
  }

  /// Until half a second after the last touch on it.
  private func rest() {
    Task {
      try? await Task.sleep(for: .seconds(max(0, press.restsUntil - Self.now)))
      if Self.now >= press.restsUntil { isEmptied = false }
    }
  }

  // MARK: The choice of track

  private var isAtTracks: Bool { run.stage == .tracks && !isBack }

  func touch(track: Int) { cross { $0.touch(track: track, in: run) } }
  func touch(sign: Int) { cross { $0.touch(sign: sign, in: run) } }
  func leaveTrack() { atTracks { $0.goBack(in: run) } }
  /// A sign was let go over a track.
  func put(_ sign: Int, at track: Int) { cross { $0.put(sign, at: track, in: run) } }

  /// Some of it the run must know, such as a sign that stands at a track.
  private func cross(_ how: (inout Crossing) -> Run.Option?) {
    let (before, stood) = (crossing, signsUp)
    let option = how(&crossing)
    if crossing != before || option != nil { press.chose(at: Self.now) }
    if let option { choose(option) } else if crossing != before { moved() }
    if signsUp.contains(where: { !stood.contains($0) }) { felt(.signPutUp) }
  }

  /// The signs that stand at a track, and where.
  private var signsUp: [Crossing.Held] { crossing.hand(in: run).filter { $0.at != nil } }

  /// What only moves among them.
  private func atTracks(_ how: (inout Crossing) -> Void) {
    cross {
      how(&$0)
      return nil
    }
  }

  private func pressAtTracks(_ key: Key) {
    switch key {
    case .left, .up: atTracks { $0.move(by: -1, in: run) }
    case .right, .down: atTracks { $0.move(by: 1, in: run) }
    case .tab: atTracks { $0.moveFocus(in: run) }
    case .space, .enter:
      if let sign = crossing.focus { return touch(sign: sign) }
      beginPress()
      endPress()
    default: break
    }
  }

  private func pressInWorkshop(_ key: Key) {
    let ways: [Key: Counter.Way] = [.left: .left, .right: .right, .up: .up, .down: .down]
    if let way = ways[key] { return change { $0.move(way, among: rows, in: run) } }
    switch key {
    case .space, .enter:
      if isOnward { return choose(.tracks) }
      var isPicked = false
      change { isPicked = $0.pickFocus(in: run) }
      // With nothing chosen it does nothing, since it can be held from the road.
      if !isPicked, deal.kind != .newOffers {
        beginPress()
        endPress()
      }
    case .delete: if deal.kind == .remove, let option = deal.option { act(option) }
    case .n:
      counter.clear()
      beginPress()
      endPress()
    case .tab: isOnward.toggle()
    // A quarter of a turn takes two.
    case .a: orbit.turn(by: -.pi / 4)
    case .d: orbit.turn(by: .pi / 4)
    default: break
    }
  }

  /// All that can be chosen there, as it lies on the page.
  private var rows: [[Counter.Thing]] {
    let signs = (around?.signs ?? []).sorted { $0.at.x < $1.at.x }
    return [false, true].map { isUnder in signs.filter { $0.isUnder == isUnder }.map { .owned($0.change) } }
      + [run.goods.compactMap { $0.map(Counter.Thing.good) }]
  }
}

struct MenuView: View {
  @Bindable var menu: Menu
  @Environment(\.accessibilityReduceMotion) private var isStill

  var body: some View {
    GeometryReader { space in
      Group {
        if menu.isAtWall {
          WallView(menu: menu)
        } else if menu.isSettingUp {
          SettingsView(menu: menu)
        } else if menu.isAtFront {
          FrontView(menu: menu)
        } else if menu.isShown {
          switch menu.run.stage {
          case .workshop: WorkshopView(menu: menu)
          case .tracks: TracksView(menu: menu, run: menu.run)
          case .over, .won: EndView(menu: menu)
          case .ready, .driving: PauseView(menu: menu)
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      // Only outside the screen, since the car goes to the place that is left for it.
      .environment(\.isAway, !menu.isOpen)
      .animation(menu.isOpen ? (isStill ? .easeOut(duration: 0.22) : .snappy(duration: 0.32, extraBounce: 0.08)) : nil, value: menu.isOpen)
      .accessibilityHidden(!menu.isOpen || menu.plate != nil)
      .overlay { if !menu.isOpen { Color.clear.contentShape(.rect).onTapGesture(perform: menu.hasten).accessibilityHidden(true) } }
      .overlay { if let plate = menu.plate { OpenPlate(menu: menu, plate: plate).id(plate.achievement) } }
      .animation(isStill ? .easeOut(duration: 0.2) : nil, value: menu.plate?.achievement)
      .environment(\.fit, Fit(width: space.size.width, height: space.size.height))
      .environment(\.page, space.frame(in: .global).outset(by: space.safeAreaInsets))
    }
    .confirmationDialog("Give up this run?", isPresented: $menu.isGivingUp, titleVisibility: .visible) {
      Button("Give up", role: .destructive) { menu.restart() }
    } message: {
      Text("The nuts and all that is on the car are lost.")
    }
    // The hour of the game, and not what the system is set to.
    .environment(\.colorScheme, menu.isNight ? .dark : .light)
    .modifier(Lit(shine: menu.shine))
  }
}

extension CGRect {
  fileprivate func outset(by edges: EdgeInsets) -> CGRect {
    CGRect(
      x: minX - edges.leading, y: minY - edges.top, width: width + edges.leading + edges.trailing, height: height + edges.top + edges.bottom)
  }
}

private struct Lit: ViewModifier {
  let shine: Alloy.Shine?

  func body(content: Content) -> some View { content.transformEnvironment(\.shine) { if let shine { $0 = shine } } }
}

// MARK: The pause

/// A box at the bottom, below the road, or beside the car on a wide screen. The way on is always seen, and what does not
/// fit under it scrolls.
private struct PauseView: View {
  let menu: Menu
  @Environment(\.fit) private var fit

  var body: some View {
    let run = menu.run
    return VStack(alignment: .leading, spacing: 10) {
      Text("Paused").displayFont(22, .title2)
      Text(run.title)
      WideButton(isMain: true, act: menu.resume) { Worded("Drive on", symbol: "play.fill") }
      ViewThatFits(in: .vertical) {
        details
        ScrollView { details }
      }
      InARow(spacing: 16) { _ in
        link("Give up this run", symbol: "xmark", act: menu.askForNewRun)
        link("Settings", symbol: "gearshape.fill", act: menu.showSettings)
      }
      .buttonStyle(.plain)
      .focusable(false)
      .frame(minHeight: 44)
    }
    .textFont()
    .monospacedDigit()
    .foregroundStyle(.words)
    .padding(16)
    // Narrow enough to stand beside the car.
    .frame(maxWidth: (fit.isWide ? 300 : 420) * fit.scale, alignment: .leading)
    .background(.page, in: corners)
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: fit.isWide ? .bottomLeading : .bottom)
  }

  private func link(_ word: String, symbol: String, act: @escaping @MainActor () -> Void) -> some View {
    Button(action: act) { Worded(word, symbol: symbol).underline() }.fixedSize()
  }

  private var details: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(help).textFont(16, .callout)
      if !menu.run.changes.isEmpty { owned }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var help: String {
    if !menu.hasHands { return "← and → steer, also in the air. Space jumps, and Esc pauses." }
    return menu.settings.controls == .twoThumbs
      ? "Drag with one thumb to steer, also in the air. Tap anywhere with the other to jump." : "Drag to steer, also in the air. Flick up to jump."
  }

  private var owned: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120 * fit.scale), alignment: .leading)], alignment: .leading, spacing: 4) {
      ForEach(menu.run.owned, id: \.self) { change in
        HStack(spacing: 6) {
          SignView(change: change, level: menu.run.level(change), size: 22).accessibilityHidden(true)
          Text("\(change.title) \(menu.run.level(change))").textFont(16, .callout)
        }
      }
    }
  }
}

// MARK: Pieces

/// The sum, which counts to what it is now, and room for the nut at its right. That is the one from the road and is drawn with the world, so
/// it has a place that does not move: as far from the edge as `Stand` says, whatever the number is.
struct NutSum: View {
  let menu: Menu
  @Environment(\.fit) private var fit

  var body: some View {
    let (nuts, turn, wide) = (menu.run.nuts, menu.turn, Double(Stand.nut) * fit.scale)
    let seconds = turn.map { Moves.nuts(from: $0.from, to: $0.to).seconds } ?? 0
    HStack(spacing: 5) {
      Played(began: turn?.began, lasts: seconds) { time in
        let left = turn.map { Double(nuts - $0.from) * (1 - Moves.count(time, of: seconds)) } ?? 0
        Text("\(nuts - Int(left.rounded()))")
          .displayFont(17)
          .foregroundStyle(Color.paleStone)
          .padding(.horizontal, 10)
          .padding(.vertical, 2)
          .background(Color.deepWater, in: .capsule)
          .overlay { Capsule().strokeBorder(Color.paleStone, lineWidth: 1.5) }
      }
      ZStack {
        // A picture has no world behind it.
        if menu.isPicture { NutView(size: Double(Stand.nut)) } else { Color.clear }
      }
      .frame(width: wide, height: wide)
      .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { menu.purse = $0 }
    }
    .fixedSize()
  }
}

/// Takes the shape of the nut out of what lies over the world, so that the nut behind it is seen.
struct NutHole: ViewModifier {
  let menu: Menu

  func body(content: Content) -> some View {
    content.mask {
      GeometryReader { space in
        let origin = space.frame(in: .global).origin
        ZStack {
          Rectangle().padding(-60)
          if let fall = menu.fall, let place = menu.purse {
            // It tips over, so there is some room around it.
            Circle().frame(width: 1.2 * fall.x, height: 1.2 * fall.x).position(x: place.midX - origin.x, y: fall.y - origin.y).blendMode(.destinationOut)
          } else if let place = menu.purse, !menu.isPicture {
            Played(began: [menu.turn?.began, menu.stuck].compactMap(\.self).max(), lasts: Moves.stuckLasts) { _ in
              NutView(size: Double(Stand.nut), roll: menu.roll())
                .position(x: place.midX - origin.x, y: place.midY - origin.y)
                .blendMode(.destinationOut)
            }
          }
        }
        .compositingGroup()
      }
      .ignoresSafeArea()
    }
  }
}

/// Its `Face` goes in at a touch. Tells when the finger comes down, since a touch counts only for what the button said then.
struct Held: ButtonStyle {
  var began: @MainActor () -> Void = {}

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .environment(\.isPressed, configuration.isPressed)
      .onChange(of: configuration.isPressed) { if configuration.isPressed { began() } }
  }
}

extension EnvironmentValues {
  /// A finger is on the button that this is in.
  @Entry var isPressed = false
}

/// What can be touched goes a little in, with all that is on it. The place that takes the touch stands still. With Reduce Motion
/// it is darker instead.
struct Face: ViewModifier {
  static let deep = 3.0
  /// A pointer is over it, which only a Mac or an iPad with a mouse has.
  @State private var isUnder = false
  @Environment(\.isPressed) private var isPressed
  @Environment(\.accessibilityReduceMotion) private var isStill

  func body(content: Content) -> some View {
    content
      .offset(y: isStill ? 0 : isPressed ? Self.deep : isUnder ? -1 : 0)
      .brightness(isPressed && isStill ? -0.12 : 0)
      .animation(isStill ? nil : .easeOut(duration: isPressed ? 0.06 : 0.12), value: isPressed)
      .animation(isStill ? nil : .easeOut(duration: 0.06), value: isUnder)
      // The place itself does not move, or the pointer would be beside it.
      .contentShape(.rect)
      .onHover { isUnder = $0 }
  }
}

/// The nut with a number beside it, for prices.
struct NutsView: View {
  let nuts: Int

  var body: some View {
    HStack(spacing: 4) {
      NutView(size: 18)
      Text("\(nuts)")
    }
    .accessibilityElement()
    .accessibilityLabel("\(nuts) nuts")
  }
}

/// What an upgrade is: its name, how seldom it is, its level and what it does.
struct ChangeCard: View {
  let change: Change
  let level: Int

  var body: some View {
    let rarity = change.rarity(at: level)
    HStack(spacing: 12) {
      SignView(change: change, level: level, size: 44).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
          Text(change.title).displayFont(17)
          if rarity != .common { Text(rarity.title).textFont(15, .subheadline, isStrong: true) }
        }
        Text(change.effect(at: level)).textFont(16, .callout)
        Text("Level \(level)").textFont(15, .subheadline, isStrong: true)
      }
      .multilineTextAlignment(.leading)
    }
    .padding(8)
    .accessibilityElement(children: .combine)
  }
}

/// A card of pale stone, with a ring around it when it is selected.
struct Chosen: ViewModifier {
  let isSelected: Bool

  func body(content: Content) -> some View {
    content
      .foregroundStyle(Color.deepWater)
      .background(Color.paleStone, in: corners)
      .modifier(Ring(isShown: isSelected))
      .modifier(Face())
      .contentShape(corners)
  }
}

/// Around what is selected, with the page between them.
struct Ring: ViewModifier {
  let isShown: Bool

  func body(content: Content) -> some View {
    content.overlay {
      if isShown { RoundedRectangle(cornerRadius: 16).inset(by: -3.5).stroke(.edge, lineWidth: 3) }
    }
  }
}

/// The ground of a button. Lichen is as light as the page is by day, so the main one has an edge. Its side is seen under it, and
/// is what it goes down on.
struct Filled: ViewModifier {
  let isMain: Bool

  func body(content: Content) -> some View {
    let colour = isMain ? Color.lichen : Color.paleStone
    content
      .foregroundStyle(Color.deepWater)
      .background(colour, in: corners)
      .overlay { if isMain { corners.strokeBorder(.edge, lineWidth: 2) } }
      .modifier(Face())
      .background { corners.fill(colour.mix(with: .deepWater, by: 0.55)).offset(y: Face.deep) }
      .contentShape(corners)
  }
}

/// What a button does, with its icon before it. The icon goes first where there is no room for both.
struct Worded: View {
  let word: String
  let symbol: String

  init(_ word: String, symbol: String) { (self.word, self.symbol) = (word, symbol) }

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 8) {
        Image(systemName: symbol).accessibilityHidden(true)
        Text(word)
      }
      .lineLimit(1)
      Text(word)
    }
  }
}

/// As wide as there is room for.
struct WideButton<Label: View>: View {
  var isMain = false
  let act: @MainActor () -> Void
  @ViewBuilder let label: Label
  @Environment(\.fit) private var fit

  var body: some View {
    Button(action: act) {
      HStack(spacing: 8) { label }
        .displayFont(17)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 48 * fit.scale)
        .modifier(Filled(isMain: isMain))
    }
    .buttonStyle(Held())
    .focusable(false)
  }
}

#if os(macOS)
  /// Draws the screens after four tracks, to be looked at without playing: `KlippeMac --menu folder`. The workshop has
  /// nothing behind it, since the car is drawn with Metal.
  @MainActor
  func saveMenuPictures(_ folder: String) throws {
    func save(_ view: some View, _ name: String) throws {
      // Upright, a phone on its side, and a window on a Mac.
      for (width, height) in [(430.0, 900.0), (756, 381), (1440, 872)] {
        let renderer = ImageRenderer(content: view.frame(width: width, height: height))
        renderer.scale = 2
        guard let image = renderer.nsImage?.tiffRepresentation,
          let data = NSBitmapImageRep(data: image)?.representation(using: .png, properties: [:])
        else { throw CocoaError(.fileWriteUnknown) }
        let size = width < height ? "" : "-\(Int(width))"
        try data.write(to: URL(fileURLWithPath: folder).appending(path: "\(name)\(size).png"))
      }
    }
    var run = Run(seed: 12)
    var game = run.game()
    // The car behind it is drawn with Metal, so it is not in these.
    try save(MenuView(menu: Menu(run: run, isNew: true)), "front-first")
    var lost = run
    lost.choose(.go)
    var falling = lost.game()
    while !falling.isStopped { falling.advance(by: 1.0 / 120, input: Input()) }
    lost.end(falling)
    let over = Menu(run: lost)
    _ = over.keep { $0.follow(lost, choosing: .newRun) }
    try save(MenuView(menu: over), "end")
    while run.number < 5, run.stage == .ready {
      run.choose(.go)
      game = run.game()
      var pilot = Pilot(takingLeft: true)
      while !game.isStopped { game.advance(by: 1.0 / 120, input: pilot.input(for: game)) }
      run.end(game)
      guard run.number < 4 else { break }
      if let one = run.offers.first(where: { run.canChoose(.buy($0)) }) { run.choose(.buy(one)) }
      run.choose(.tracks)
      run.choose(.track(0))
    }
    let front = Menu(run: run)
    front.hasHands = true
    try save(MenuView(menu: front), "front")
    front.askForNewRun()
    try save(MenuView(menu: front), "front-new-run")
    front.ask(.code)
    front.write("K7MU")
    try save(MenuView(menu: front), "front-code")
    let menu = Menu(run: run, wall: over.wall)
    menu.go()
    menu.isPicture = true
    try save(MenuView(menu: menu), "workshop")
    if let first = run.goods.compactMap({ $0 }).last { menu.touch(.good(first)) }
    try save(MenuView(menu: menu), "workshop-buying")
    menu.show(isNight: true)
    try save(MenuView(menu: menu), "workshop-night")
    menu.show(isNight: false)
    menu.showSettings()
    try save(MenuView(menu: menu), "settings-keys")
    menu.hasHands = true
    try save(MenuView(menu: menu), "settings")
    run.choose(.tracks)
    let tracks = Menu(run: run)
    tracks.go()
    tracks.games = run.plans.indices.map { run.preview(of: $0) }
    try save(MenuView(menu: tracks), "tracks")
    tracks.touch(track: 1)
    try save(MenuView(menu: tracks), "tracks-chosen")
    tracks.show(isNight: true)
    try save(MenuView(menu: tracks), "tracks-night")

    // The first is what is always there, and the second waits for the thumbs.
    var next = Run(seed: 12)
    next.choose(.go)
    var driven = next.game()
    let top = Top()
    driven.advance(by: 1, input: Input())
    top.show(driven, run: next)
    try save(TopView(top: top), "top")
    top.show(driven, run: next, missing: Hands(isWaiting: true).missing(in: 402))
    try save(TopView(top: top), "top-thumbs")
  }
#endif

// The words are the ones in VOCABULARY.md.

extension Run {
  /// The car as it stands in the workshop, and with what is selected there.
  func shown(with wanted: Change? = nil, on track: Track) -> Game {
    guard let wanted else { return Game(track: track, changes: changes, levels: levels, parts: parts, model: model) }
    var levels = levels
    levels[wanted] = nextLevel(wanted)
    let lost = replaced(by: wanted)
    if let lost { levels[lost] = nil }
    return Game(track: track, changes: changes.filter { $0 != lost }.union([wanted]), levels: levels, parts: parts, model: model)
  }

  var title: String {
    switch stage {
    case .ready, .driving: isEndless ? "Track \(number)" : "Track \(number) of \(Self.tracks)"
    case .workshop: "Workshop"
    case .tracks: isEndless ? "Track \(number + 1)" : "Track \(number + 1)/\(Self.tracks)"
    case .over: "Run over"
    case .won: "Run finished"
    }
  }

  /// How far it came.
  var reached: String { isEndless ? "\(number)" : "\(number)/\(Self.tracks)" }
  var ending: String { "\(title), track \(number)" + (isEndless ? "" : " of \(Self.tracks)") }

  var loss: String { "The run on track \([.ready, .driving].contains(stage) ? number : number + 1) is lost" }

  var earned: String { "Track \(number) gave " + pay.map { "\($0.reason.title) \($0.nuts)" }.joined(separator: ", ") }
}

extension Run.Pay.Reason {
  var title: String {
    switch self {
    case .finish: "Finish"
    case .nuts: "Picked up"
    case .times: "Multiplied"
    case .hard: "The hard way"
    case .hazards: "Hazards"
    }
  }
}
