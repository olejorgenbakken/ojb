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
  /// What has been achieved, in all runs.
  private(set) var seen: Set<Achievement>
  var settings: PlayerSettings { didSet { settings.save(to: .standard) } }
  /// What was achieved for the first time in this run.
  private(set) var fresh: [Achievement] = []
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
  private(set) var isSettingUp = false
  /// It asks whether the run is to end.
  var isGivingUp = false
  /// It is driven with fingers on the screen, and not with keys.
  var hasHands = false
  private(set) var selected: Run.Option?
  /// What is touched in the workshop.
  private(set) var counter = Counter()
  @ObservationIgnored private var press = Press()
  /// The large button has just bought or removed something, and is away for a moment.
  private(set) var isEmptied = false
  /// The keys are at the arrow in the workshop.
  private(set) var isOnward = false
  /// The signs around the car, when it stands still.
  var around: Around?
  private(set) var isNight = false
  /// What the signs of metal reflect, or nothing before anything is drawn.
  private(set) var shine: Alloy.Shine?
  /// The tracks to choose from as they will be, and the pictures of them.
  var games: [Game] = []
  var previews: [Preview] = []
  /// How the car is turned, and where on the screen there is room for it. They are read when it is drawn.
  @ObservationIgnored var orbit = Orbit()
  @ObservationIgnored var room = CGRect.zero
  /// And where the edge of the stone is, in the workshop.
  var edge = 0.0
  /// Any track, for a car that stands still.
  let standing = Track(seed: 1)
  /// For a picture, which cannot show what scrolls.
  @ObservationIgnored var isPicture = false
  @ObservationIgnored var chosen: (Run.Option) -> Void = { _ in }
  @ObservationIgnored var moved: () -> Void = {}
  @ObservationIgnored var restart: () -> Void = {}
  @ObservationIgnored var restartWith: (Run) -> Void = { _ in }
  @ObservationIgnored var resumed: () -> Void = {}
  /// A right code was written, or it is not there any more.
  @ObservationIgnored var coding: (Run?) -> Void = { _ in }
  /// Nothing is written any more, so the keys are for the game again.
  @ObservationIgnored var wrote: () -> Void = {}
  @ObservationIgnored private var shownAt = ContinuousClock.now
  @ObservationIgnored private var volumeBefore = 1.0

  enum Question { case newRun, code }

  init(run: Run, seen: Set<Achievement> = [], settings: PlayerSettings = PlayerSettings(), isNew: Bool = false) {
    (self.run, self.seen, self.settings, self.isNew) = (run, seen, settings, isNew)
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
    case .ready, .driving, .tracks: .driving
    }
  }

  private var first: Run.Option? { run.options.first }

  /// Only when it changes, so that nothing is drawn again for no reason.
  func show(isNight: Bool) { if isNight != self.isNight { self.isNight = isNight } }

  /// The light changes a little all the time, and is only shown when it can be seen.
  func show(_ shine: Alloy.Shine) {
    if let old = self.shine, old.isLike(shine) { return }
    self.shine = shine
  }

  func see(_ achievement: Achievement) {
    seen.insert(achievement)
    fresh.append(achievement)
  }

  func show(_ run: Run) {
    let hasMoved = run.stage != self.run.stage
    self.run = run
    // What was chosen is done, or is not there any more.
    counter.clear()
    isOnward = false
    if run.stage != .driving { isPaused = false }
    if run.stage == .ready, run.number == 1 { fresh = [] }
    if ![.ready, .driving].contains(run.stage) { isNew = false }
    isBack = false
    if question == .code { wrote() }
    (question, code) = (nil, "")
    if hasMoved { shownAt = .now }
    if hasMoved || !(selected.map(run.options.contains) ?? true) { selected = first }
  }

  // MARK: Pause, settings and giving up

  func pause() { if isDriving { isPaused = true } }

  func resume() {
    isPaused = false
    resumed()
  }

  func showSettings() {
    if question != nil { ask(nil) }
    pause()
    isSettingUp = true
  }

  func hideSettings() { isSettingUp = false }

  /// One step back, and from the road to the pause.
  func goBack() {
    if isSettingUp { hideSettings() } else if question != nil { ask(nil) } else if isInWorkshop { stepBack() } else if isPaused { resume() } else { pause() }
  }

  // MARK: The front page

  /// On to the track, or to where the run was.
  func go() {
    if run.stage == .ready { return choose(.go) }
    isBack = false
    shownAt = .now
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
    guard hasMuchToLose else { return restart() }
    if isAtFront {
      isSettingUp = false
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

  func press(_ key: Key) {
    let doesIt = key == .space || key == .enter
    if isSettingUp {
      if doesIt { hideSettings() }
      if key == .left || key == .right { settings.volume = max(0, min(1, settings.volume + (key == .left ? -0.1 : 0.1))) }
    } else if isPaused {
      if doesIt { resume() }
    } else if isAtFront {
      if doesIt { question == .newRun ? restart() : go() }
    } else if isInWorkshop {
      pressInWorkshop(key)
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
    let options = run.options.filter { $0.item == nil }
    guard !options.isEmpty else { return }
    let now = selected.flatMap { options.firstIndex(of: $0) } ?? (step > 0 ? -1 : 0)
    selected = options[(now + step + options.count) % options.count]
    moved()
  }

  /// Not at once, so that a touch meant for the car or for the screen before does not choose anything.
  func choose(_ option: Run.Option) {
    guard isShown, ContinuousClock.now - shownAt > .milliseconds(400) else { return }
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
    moved()
  }

  func beginPress() {
    press.begin(on: deal, at: Self.now)
    if isEmptied { rest() }
  }

  func endPress() { if let option = press.end(on: deal) { act(option) } }

  private func act(_ option: Run.Option) {
    let before = run
    choose(option)
    guard run != before else { return }
    press.acted(at: Self.now)
    isEmptied = option != .newOffers
    if isEmptied { rest() }
  }

  /// Until half a second after the last touch on it.
  private func rest() {
    Task {
      try? await Task.sleep(for: .seconds(max(0, press.restsUntil - Self.now)))
      if Self.now >= press.restsUntil { isEmptied = false }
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

extension Haptic {
  /// The more it means, the heavier it is.
  fileprivate var feedback: SensoryFeedback {
    switch self {
    case .trackChosen: .impact(weight: .light)
    case .bought: .impact(weight: .medium)
    case .legendary: .impact(weight: .heavy)
    }
  }
}

struct MenuView: View {
  @Bindable var menu: Menu
  @Environment(\.accessibilityReduceMotion) private var isStill
  @State private var haptic: Haptic?
  @State private var hapticsPlayed = 0

  var body: some View {
    GeometryReader { space in
      Group {
        if menu.isSettingUp {
          SettingsView(menu: menu)
        } else if menu.isAtFront {
          FrontView(menu: menu)
        } else if menu.isShown {
          switch menu.run.stage {
          case .workshop: WorkshopView(menu: menu)
          case .tracks: TracksView(menu: menu)
          case .over, .won: EndView(menu: menu)
          case .ready, .driving: PauseView(menu: menu)
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .environment(\.fit, Fit(width: space.size.width, height: space.size.height))
    }
    .confirmationDialog("Give up this run?", isPresented: $menu.isGivingUp, titleVisibility: .visible) {
      Button("Give up", role: .destructive) { menu.restart() }
    } message: {
      Text("The nuts and all that is on the car are lost.")
    }
    .onChange(of: menu.run) { old, new in
      guard menu.settings.hasHaptics, let next = Haptic(from: old, to: new) else { return }
      Task {
        // The part is on its way to the car.
        if next == .bought, !isStill { try? await Task.sleep(for: .seconds(World.arrival)) }
        haptic = next
        hapticsPlayed += 1
      }
    }
    .sensoryFeedback(trigger: hapticsPlayed) { _, _ in haptic?.feedback }
    // The hour of the game, and not what the system is set to.
    .environment(\.colorScheme, menu.isNight ? .dark : .light)
    .modifier(Lit(shine: menu.shine))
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

// MARK: The tracks

/// A list of two or three tracks. Nothing says what fits the car, and there is no way back to the workshop.
private struct TracksView: View {
  let menu: Menu
  @Environment(\.fit) private var fit

  private var run: Run { menu.run }

  var body: some View {
    ViewThatFits(in: .vertical) {
      content
      ScrollView { content }
    }
    .textFont()
    .monospacedDigit()
    .foregroundStyle(.words)
    .frame(maxWidth: fit.isWide ? .infinity : CGFloat(640 * fit.scale))
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(.page)
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(run.title).displayFont(32, .largeTitle)
      ItemsView(menu: menu)
      if fit.isWide {
        HStack(spacing: 12) { tracks }
      } else {
        tracks
      }
    }
    .padding(16)
  }

  private var tracks: some View { ForEach(run.plans.indices, id: \.self) { track($0) } }

  /// The track itself is behind what is said about it. A touch drives it.
  private func track(_ index: Int) -> some View {
    let plan = run.plans[index]
    return Button {
      menu.choose(.track(index))
    } label: {
      Group {
        if fit.isWide {
          VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
              name(index)
              Spacer(minLength: 8)
              sock(index)
            }
            Spacer(minLength: 16)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: fact, maximum: fact), spacing: 6)], alignment: .leading, spacing: 6) {
              facts(index)
              weather(index)
            }
          }
        } else {
          HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
              name(index)
              Spacer(minLength: 16)
              VStack(alignment: .leading, spacing: 8) {
                sock(index)
                HStack(spacing: 6) { weather(index) }
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            LazyVGrid(columns: [GridItem(.fixed(fact), spacing: 6), GridItem(.fixed(fact))], spacing: 6) { facts(index) }
              .frame(width: fact * 2 + 6)
          }
        }
      }
      .padding(12)
      .frame(maxWidth: .infinity, maxHeight: fit.isWide ? .infinity : nil, alignment: .leading)
      .background { picture(index) }
      .clipShape(corners)
      .contentShape(corners)
      .modifier(Ring(isShown: menu.selected == .track(index)))
    }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityAddTraits(menu.selected == .track(index) ? .isSelected : [])
  }

  private func game(_ index: Int) -> Game? { menu.games.indices.contains(index) ? menu.games[index] : nil }

  /// The biome and the nuts for finishing it, right on the sky.
  private func name(_ index: Int) -> some View {
    let plan = run.plans[index]
    let ink = menu.previews.indices.contains(index) ? menu.previews[index].ink : .light
    return VStack(alignment: .leading, spacing: 10) {
      Text(plan.biome.title).lineLimit(1).minimumScaleFactor(0.7)
      NutView(size: 36, gain: run.pay(for: plan))
      if let choices = run.choices(on: plan) { Text("Choices: \(choices)").textFont(16, .callout, isStrong: true) }
    }
    .displayFont(20, .title2)
    .foregroundStyle(ink == .light ? Color.paleStone : Color.deepWater)
  }

  /// The windsock by itself. It has room for the sock on the side it blows to, when that is out of the card.
  @ViewBuilder private func sock(_ index: Int) -> some View {
    if let wind = game(index)?.strongestWind {
      let size = 54 * fit.scale
      let room = size * (Windsock.reach - 0.5)
      WindsockView(size: size) { wind } around: { EmptyView() }
        .padding(.leading, wind < 0 ? room : 0)
        .padding(.trailing, wind > 0 && fit.isWide ? room : 0)
        .padding(.bottom, size * 0.5)
        .accessibilityElement()
        .accessibilityLabel("Wind to the \(wind < 0 ? "left" : "right"), \(Int(abs(wind).rounded())) metres a second")
    }
  }

  private func weather(_ index: Int) -> some View {
    let plan = run.plans[index]
    return ForEach(run.weather(of: plan).parts, id: \.rawValue) { part in
      FactCard(name: part.title(in: plan.biome)) { SignView(weather: part, in: plan.biome, size: factSign) }
    }
  }

  private var fact: Double { factWidth * fit.scale }

  /// What each does is learned on the way.
  @ViewBuilder private func facts(_ index: Int) -> some View {
    let plan = run.plans[index]
    FactCard(name: plan.trait?.title ?? RoadType.road.title) { SignView(road: plan.trait?.roadType ?? .road, size: factSign) }
    if let daytime = game(index)?.track.daytime {
      FactCard(name: daytime.title) { SignView(daytime: daytime, size: factSign) }
    }
    if let burden = plan.burden { FactCard(name: burden.title) { SignView(burden: burden, size: factSign) } }
  }

  @ViewBuilder private func picture(_ index: Int) -> some View {
    if menu.previews.indices.contains(index) {
      // The sky is at the top, and is never cut.
      Color.clear.overlay(alignment: .top) {
        Image(decorative: menu.previews[index].image, scale: 2).resizable().scaledToFill()
      }
    } else {
      Color(white: 0.3)
    }
  }
}

private let factSign = 28.0
private let factWidth = 84.0

/// One thing about a track: its sign and its name, on pale stone as the cards in the workshop.
private struct FactCard<Sign: View>: View {
  let name: String
  @ViewBuilder let sign: Sign
  @Environment(\.fit) private var fit

  var body: some View {
    VStack(spacing: 4) {
      sign.accessibilityHidden(true)
      Text(name).textFont(12, .caption, isStrong: true).lineLimit(1).minimumScaleFactor(0.8)
    }
    .foregroundStyle(Color.deepWater)
    .padding(6)
    .frame(width: factWidth * fit.scale, height: 58 * fit.scale)
    .background(Color.paleStone, in: corners)
  }
}

// MARK: Pieces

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

/// The signs that are held. Each opens a menu of the tracks it can stand at.
private struct ItemsView: View {
  let menu: Menu

  private var run: Run { menu.run }
  private var shown: [Item] { run.items }

  var body: some View {
    if !shown.isEmpty {
      VStack(alignment: .leading, spacing: 8) {
        ForEach(shown.indices, id: \.self) { index in
          let item = shown[index]
          SwiftUI.Menu {
            choices(for: item)
          } label: {
            HStack(spacing: 8) {
              SignView(item: item, size: 26).accessibilityHidden(true)
              VStack(alignment: .leading, spacing: 0) {
                Text(item.title).displayFont(13)
                Text(item.effect).textFont(12, .caption)
              }
              Spacer(minLength: 0)
            }
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .modifier(Chosen(isSelected: false))
          }
          .buttonStyle(.plain)
          .focusable(false)
          .disabled(!run.options.contains { $0.item == item })
        }
      }
    }
  }

  @ViewBuilder private func choices(for item: Item) -> some View {
    ForEach(run.options.filter { $0.item == item }, id: \.self) { option in
      switch option {
      case .putUp(_, let index), .use(_, let index): Button(run.plans[index].biome.title) { menu.choose(option) }
      case .takeBack(_, let index): Button("Take back from \(run.plans[index].biome.title)") { menu.choose(option) }
      default: EmptyView()
      }
    }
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
      .contentShape(corners)
      .modifier(Ring(isShown: isSelected))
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

/// The ground of a button. Lichen is as light as the page is by day, so the main one has an edge.
struct Filled: ViewModifier {
  let isMain: Bool

  func body(content: Content) -> some View {
    content
      .foregroundStyle(Color.deepWater)
      .background(isMain ? Color.lichen : Color.paleStone, in: corners)
      .overlay { if isMain { corners.strokeBorder(.edge, lineWidth: 2) } }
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
    .buttonStyle(.plain)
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
    over.see(.skipstone)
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
    let menu = Menu(run: run, seen: [.seen(.mudrain), .skipstone])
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
    let sun = Sun(at: Date(timeIntervalSince1970: 1_780_000_000), from: Place(latitude: 45, longitude: 0))
    tracks.games = run.plans.indices.map { run.preview(of: $0) }
    tracks.previews = (try? Renderer(device: MTLCreateSystemDefaultDevice()).previews(of: tracks.games, sun: sun, areHigh: false)) ?? []
    try save(MenuView(menu: tracks), "tracks")
    tracks.show(isNight: true)
    try save(MenuView(menu: tracks), "tracks-night")

    // The first is what is always there, and the second is with all that can come.
    var next = Run(seed: 12)
    next.choose(.go)
    var driven = next.game()
    let top = Top()
    driven.advance(by: 1, input: Input())
    top.show(driven, run: next, now: 0)
    top.show(driven, run: next, now: 9)
    try save(TopView(top: top), "top")
    var pilot = Pilot(takingLeft: true)
    while driven.tally.boosts == 0, !driven.isStopped { driven.advance(by: 1.0 / 120, input: pilot.input(for: driven)) }
    top.show(driven, run: next, now: 10)
    top.announce(.skipstone, now: 10)
    try save(TopView(top: top), "top-boost")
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

  /// The track that is driven next, also when it is not chosen.
  private var next: Int { stage == .ready ? number : number + 1 }
  var goesTo: String { "Go to track \(next)" + (isEndless ? "" : "/\(Self.tracks)") }
  var loss: String { "The run on track \(next) is lost" }

  var earned: String { "Track \(number) gave " + pay.map { "\($0.reason.title) \($0.nuts)" }.joined(separator: ", ") }
}

extension Run.Option {
  /// What is used up by it.
  var item: Item? {
    switch self {
    case .putUp(let item, _), .takeBack(let item, _), .use(let item, _): item
    case .weld: .weld
    case .swap: .swap
    case .copy: .copy
    default: nil
    }
  }
}

extension Achievement {
  var effect: String {
    switch self {
    case .seen(let phenomenon): phenomenon.effect
    case .skipstone: "So fast that the car skips over the platforms like a flat stone"
    }
  }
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

extension Phenomenon {
  var effect: String {
    switch self {
    case .mirage: "Clear weather in the desert at midday. Jumps are longer"
    case .dustdevil: "Clear weather in the canyon at midday. Jumps through rising dust are longer"
    case .duststorm: "Dust and wind. A short view, and the wind pushes much harder"
    case .mudrain: "Rain and dust. A slippery road and a short view"
    case .thunder: "Rain and wind. The wind pushes much harder, and most roads are slippery"
    case .rainbow: "Rain in the forest in the morning or the evening. The road is slippery"
    case .fogsea: "Clear weather in the peaks at night or in the morning. No wind down in the fog, but a short view"
    case .ice: "Clear weather in the canyon or the forest in the morning. Slippery on the side in the shade"
    case .blizzard: "Snow and wind in the peaks. A slippery road and the strongest wind"
    }
  }
}
