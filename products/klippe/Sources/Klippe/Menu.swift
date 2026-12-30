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
  private(set) var isNight = false
  /// What the signs of metal reflect, or nothing before anything is drawn.
  private(set) var shine: Alloy.Shine?
  /// The tracks to choose from as they will be, and the pictures of them.
  var games: [Game] = []
  var previews: [Preview] = []
  /// How the car is turned, and where on the screen there is room for it. They are read when it is drawn.
  @ObservationIgnored var orbit = Orbit()
  @ObservationIgnored var room = CGRect.zero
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

  /// In the workshop nothing is, so that the car is seen as it is.
  private var first: Run.Option? { run.stage == .workshop ? nil : run.options.first }

  /// What is for sale and selected. The numbers of the car are shown with it before it is paid for.
  var wanted: Change? { if case .buy(let change) = selected { change } else { nil } }

  /// The part to show on the car: one for sale, or one that is on it.
  var shownPart: Change? {
    switch selected {
    case .buy(let change), .remove(let change): change
    default: nil
    }
  }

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
    if isSettingUp { hideSettings() } else if question != nil { ask(nil) } else if isPaused { resume() } else { pause() }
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
    } else {
      switch key {
      case .up: move(by: -1)
      case .down: move(by: 1)
      case .left: move(by: -1, isSideways: true)
      case .right: move(by: 1, isSideways: true)
      case .space, .enter: chooseSelected()
      // A quarter of a turn takes two.
      case .a: orbit.turn(by: -.pi / 4)
      case .d: orbit.turn(by: .pi / 4)
      case .delete: removeSelected()
      default: break
      }
    }
  }

  /// What is on the car lies side by side, and has the arrows to the sides for itself.
  private func move(by step: Int, isSideways: Bool = false) {
    let cards = run.owned.map(Run.Option.remove)
    let isOnCar = run.stage == .workshop && isSideways
    let options = run.options.filter { cards.contains($0) == isOnCar && $0.item == nil }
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

  func chooseSelected() {
    let option = selected ?? (run.stage == .workshop ? .tracks : nil)
    // Nothing comes off the car by the key that buys.
    if case .remove = option { return }
    if let option { choose(option) }
  }

  func removeSelected() {
    if case .remove = selected, let selected { choose(selected) }
  }

  /// What is for sale is only selected by a touch, and bought by the button under it.
  func select(_ option: Run.Option) {
    selected = selected == option ? nil : option
    moved()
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

// MARK: The workshop

/// The car stands at the top, drawn with the world. Under it is all that is on it, and what is for sale is below, or beside
/// it on a wide screen.
private struct WorkshopView: View {
  let menu: Menu
  @Environment(\.fit) private var fit
  @Environment(\.accessibilityReduceMotion) private var isStill
  /// Where each offer and each card on the car is, so that what is bought can go from one to the other.
  @State private var offered: [Change: CGRect] = [:]
  @State private var places: [Change: CGRect] = [:]
  @State private var moving: Move?
  /// The first card that is seen of what is on the car.
  @State private var shown: Change?

  private struct Move: Equatable {
    let change: Change
    let from: CGRect
    /// It was not on the car before.
    let isNew: Bool
    var isThere = false
  }

  // Two cards are seen, and a part of a third. On a phone they are lower, so that there is room for the car.
  #if os(macOS)
    private static let lowCard = CGSize(width: 170, height: 94)
    private static let lowOffer = 68.0
    private static let removing = "Double-click removes"
  #else
    private static let lowCard = CGSize(width: 160, height: 88)
    private static let lowOffer = 64.0
    private static let removing = "Double-tap removes"
  #endif

  private var card: CGSize { CGSize(width: Self.lowCard.width * fit.scale, height: Self.lowCard.height * fit.scale) }
  private var offerHeight: Double { Self.lowOffer * fit.scale }

  private var run: Run { menu.run }

  var body: some View {
    Group {
      if fit.isWide {
        HStack(spacing: 0) {
          car { state; owned; items }
          panel
            .frame(width: 376 * fit.scale)
            .frame(maxHeight: .infinity)
            .foregroundStyle(.words)
            .background(.page)
        }
      } else {
        car { state; owned; items; panel }.frame(maxWidth: 640 * fit.scale)
      }
    }
    .overlay(alignment: .topLeading) { movingCard }
    .coordinateSpace(.named(Self.space))
    .textFont()
    // The car is always seen in daylight, with an evening behind it.
    .foregroundStyle(Color.deepWater)
    .monospacedDigit()
    .onChange(of: run) { old, new in
      guard old.stage == .workshop, new.stage == .workshop,
        let change = new.owned.first(where: { (new.levels[$0] ?? 0) > (old.levels[$0] ?? 0) || !old.changes.contains($0) })
      else { return }
      move(change, isNew: !old.changes.contains(change))
    }
    .onChange(of: menu.selected) {
      if case .remove(let change) = menu.selected { withAnimation(isStill ? nil : .smooth) { shown = change } }
    }
  }

  /// The car, and what is under it on a page, since the stone behind the car is both light and dark.
  private func car(@ViewBuilder under: () -> some View) -> some View {
    VStack(spacing: 0) {
      heading
      hand
        .frame(maxWidth: .infinity, minHeight: 60, maxHeight: .infinity)
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { menu.room = $0 }
      VStack(spacing: 0, content: under)
        .foregroundStyle(.words)
        .background(.page)
        .layoutPriority(1)
    }
  }

  private static let space = "workshop"

  // MARK: What is bought

  /// The card goes from its place in the shop to the row under the car, while the part comes to the car.
  private func move(_ change: Change, isNew: Bool) {
    guard !isStill, let from = offered[change] else { return shown = change }
    shown = change
    moving = Move(change: change, from: from, isNew: isNew)
    Task {
      // The row has made room for it, and knows where that is.
      try? await Task.sleep(for: .milliseconds(40))
      guard moving?.change == change else { return }
      withAnimation(.smooth(duration: 0.5)) {
        moving?.isThere = true
      } completion: {
        if moving?.change == change { moving = nil }
      }
    }
  }

  @ViewBuilder private var movingCard: some View {
    if let moving {
      let place = moving.isThere ? places[moving.change] ?? moving.from : moving.from
      OwnedCard(change: moving.change, level: run.level(moving.change), rarity: rarity(moving.change))
        .frame(width: place.width, height: place.height, alignment: .topLeading)
        .background(Color.paleStone, in: corners)
        .position(x: place.midX, y: place.midY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }

  // MARK: The car

  /// Over the car, where it can be turned. A picture cannot show it.
  @ViewBuilder private var hand: some View {
    if menu.isPicture {
      Color.clear
    } else {
      TurningArea(menu: menu)
        .accessibilityElement()
        .accessibilityLabel("The car")
        .accessibilityHint("Swipe up or down to turn it")
        .accessibilityAdjustableAction { menu.orbit.turn(by: $0 == .increment ? .pi / 4 : -.pi / 4) }
        .accessibilityAction(named: "Closer") { menu.orbit.pinch(1.25) }
        .accessibilityAction(named: "Further away") { menu.orbit.pinch(0.8) }
        .accessibilityAction(named: "As it was") { menu.orbit.reset() }
    }
  }

  private var heading: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text("Workshop").displayFont(22, .title2)
        Spacer()
        NutsView(nuts: run.nuts).displayFont(22, .title2)
        Button(action: menu.showSettings) {
          Image(systemName: "gearshape.fill").textFont(20, .title2).frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityLabel("Settings")
        // As large as a finger, and no higher than the line.
        .padding(-10)
        .padding(.leading, 10)
      }
      Text(run.earned).textFont(16, .callout)
      if run.isEscaped { Text("Better offers and another car, for the escape").textFont(16, .callout) }
      if run.isLuckier { Text("Legendary offers come more often, for the burden").textFont(16, .callout) }
    }
    .padding(16)
  }

  /// All that is on the car, side by side, with the same words as when it was for sale.
  private var owned: some View {
    VStack(alignment: .leading, spacing: 8) {
      if !fit.isWide {
        HStack {
          Text("On the car").textFont(isStrong: true)
          slots
          Spacer()
          removing
        }
        .padding(.horizontal, 16)
      }
      if fit.isWide, fit.scale > 1 {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: card.width, maximum: card.width), spacing: 8)], alignment: .leading, spacing: 8) {
          eachCard
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
      } else if menu.isPicture {
        Color.clear.frame(height: card.height).overlay(alignment: .leading) { cards.fixedSize() }.clipped()
          .padding(.bottom, fit.isWide ? 12 : 0)
      } else {
        ScrollView(.horizontal) { cards }
          .scrollIndicators(.hidden)
          // The ring around what is selected is outside the card.
          .scrollClipDisabled()
          .scrollTargetBehavior(.viewAligned)
          .scrollPosition(id: $shown, anchor: .leading)
          .padding(.bottom, fit.isWide ? 12 : 0)
      }
    }
    .padding(.top, 12)
  }

  private var items: some View { ItemsView(menu: menu).padding(.horizontal, 16).padding(.top, 12) }
  private var slots: some View { Text("\(run.owned.count) of \(run.model.slots) slots").textFont(16, .callout) }
  @ViewBuilder private var removing: some View { if !run.owned.isEmpty { Text(Self.removing).textFont(16, .callout) } }

  private var cards: some View {
    HStack(spacing: 8) { eachCard }
      .scrollTargetLayout()
      .padding(.horizontal, 16)
      .animation(isStill ? nil : .smooth, value: run.owned)
  }

  @ViewBuilder private var eachCard: some View {
    if run.owned.isEmpty { Text("Nothing yet").textFont(16, .callout).frame(height: card.height) }
    ForEach(run.owned, id: \.self) { ownedCard($0) }
  }

  private func rarity(_ change: Change) -> Change.Rarity { run.rarityOnCar(change) }

  private func ownedCard(_ change: Change) -> some View {
    let option = Run.Option.remove(change)
    let isSelected = menu.selected == option
    return OwnedCard(change: change, level: run.level(change), rarity: rarity(change))
      .frame(width: card.width, height: card.height, alignment: .topLeading)
      .modifier(Chosen(isSelected: isSelected))
      .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(Self.space)) }) { places[change] = $0 }
      // Its place is empty until the card from the shop is there.
      .opacity(moving?.change == change && moving?.isNew == true ? 0 : 1)
      .gesture(
        TapGesture(count: 2).onEnded { menu.choose(option) }
          .exclusively(before: TapGesture().onEnded { menu.select(option) }))
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
      .accessibilityAction { menu.select(option) }
      .accessibilityAction(named: "Remove") { menu.choose(option) }
  }

  /// The parts, and what the car does with what is selected.
  private var state: some View {
    HStack(spacing: 12) {
      PartsView(parts: run.parts)
      if run.options.contains(.repair) {
        SmallButton(menu: menu, option: .repair) {
          Image(systemName: "wrench.adjustable.fill").accessibilityHidden(true)
          Text("Repair")
          NutsView(nuts: run.price(.repair))
        }
      }
      if fit.isWide {
        // As much of it as there is room for.
        ViewThatFits(in: .horizontal) {
          HStack(spacing: 12) { slots; removing }.fixedSize()
          slots.fixedSize()
          Color.clear.frame(width: 0, height: 0)
        }
      }
      Spacer(minLength: 0)
      numbers.layoutPriority(1)
    }
    .frame(minHeight: 44)
    .padding(.horizontal, 16)
    .padding(.top, 12)
  }

  private var numbers: some View {
    let car = run.shown(with: menu.wanted, on: menu.standing)
    let turning = Int((car.turning * 100).rounded())
    return Text("Turning \(turning)%\nJump height \(car.jumpHeight, specifier: "%.1f") m").textFont(16, .callout).multilineTextAlignment(.trailing)
  }

  private var panel: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text(run.hasLegendaryOffer ? "Legendary for sale" : "For sale").textFont(isStrong: true)
        Spacer()
        SmallButton(menu: menu, option: .newOffers) {
          Image(systemName: "arrow.triangle.2.circlepath").accessibilityHidden(true)
          Text("New offers")
          NutsView(nuts: run.price(.newOffers))
        }
      }
      if let model = run.otherModel {
        SmallButton(menu: menu, option: .rebuild(model)) {
          let price = run.price(.rebuild(model))
          VStack(alignment: .leading, spacing: 0) {
            Text("Rebuild to \(model.title)")
            ForEach([model.effect] + run.lost(in: model).map { "\($0.title) \(run.level($0)) comes off" }, id: \.self) {
              Text($0).font(.text(12, .caption))
            }
          }
          Spacer(minLength: 0)
          if price > 0 { NutsView(nuts: price) } else { Text("Free") }
        }
      }
      // On the smallest screens they scroll, so that the way on is always seen.
      ViewThatFits(in: .vertical) {
        shelf
        ScrollView { shelf.padding(5) }.padding(-5)
      }
      .frame(maxHeight: fit.isWide ? .infinity : nil, alignment: .top)
      HStack(spacing: 8) {
        deal
        BarButton(menu: menu, option: .tracks, isMain: menu.selected == nil) { Worded("Next track", symbol: "arrow.right") }
      }
    }
    .padding(16)
  }

  /// What is sold leaves its place empty, so that nothing moves and the height is always the same.
  private var shelf: some View {
    VStack(spacing: 8) {
      ForEach(run.shelf.indices, id: \.self) { index in
        if let change = run.shelf[index] {
          offer(change)
        } else {
          Text("Sold")
            .textFont(16, .callout)
            .frame(maxWidth: .infinity, minHeight: offerHeight, maxHeight: offerHeight)
            .overlay { corners.strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])) }
        }
      }
    }
  }

  private func offer(_ change: Change) -> some View {
    let option = Run.Option.buy(change)
    let isSelected = menu.selected == option
    return Button {
      menu.select(option)
    } label: {
      ChangeCard(change: change, level: run.nextLevel(change), rarity: run.rarity(of: change), price: run.price(option),
        lost: run.replaced(by: change).map { "\($0.title) \(run.level($0)) comes off" })
        .frame(maxWidth: .infinity, minHeight: offerHeight, maxHeight: offerHeight, alignment: .leading)
        .modifier(Chosen(isSelected: isSelected))
    }
    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(Self.space)) }) { offered[change] = $0 }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  /// What to do with what is selected. It has the same room when nothing is.
  @ViewBuilder private var deal: some View {
    switch menu.selected {
    case .buy(let change):
      BarButton(menu: menu, option: .buy(change), isMain: true) {
        if let obstacle = run.obstacle(.buy(change)) {
          Text(obstacle).lineLimit(1).minimumScaleFactor(0.8)
        } else {
          Worded("Buy for \(run.price(.buy(change))) nuts", symbol: "cart.fill").lineLimit(1).minimumScaleFactor(0.8)
        }
      }
    default:
      Text("Nothing selected").frame(maxWidth: .infinity, minHeight: 48 * fit.scale)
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

/// The tool in the workshop, and the notices where there are tracks to choose from. Each opens a menu of what it can be used on.
private struct ItemsView: View {
  let menu: Menu

  private var run: Run { menu.run }
  /// A tool with nothing to use it on is not for sale.
  private var shown: [Item] {
    run.stage == .workshop ? [run.tool].compactMap { $0 }.filter { tool in run.options.contains { $0.item == tool } } : run.items
  }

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
    switch item {
    case .weld:
      ForEach(run.owned.filter { one in run.options.contains { if case .weld(one, _) = $0 { true } else { false } } }, id: \.self) { one in
        SwiftUI.Menu("\(one.title) \(run.level(one)) rises") {
          ForEach(run.owned.filter { $0 != one }, id: \.self) { lost in
            button("\(lost.title) \(run.level(lost)) is lost", .weld(one, losing: lost))
          }
        }
      }
    case .swap, .copy:
      ForEach(run.options.filter { $0.item == item }, id: \.self) { option in
        if case .swap(let one) = option { button("\(one.title) \(run.level(one))", option) }
        if case .copy(let one) = option { button("\(one.title) \(run.level(one))", option) }
      }
    default:
      ForEach(run.options.filter { $0.item == item }, id: \.self) { option in
        switch option {
        case .putUp(_, let index), .use(_, let index): Button(run.plans[index].biome.title) { menu.choose(option) }
        case .takeBack(_, let index): Button("Take back from \(run.plans[index].biome.title)") { menu.choose(option) }
        default: EmptyView()
        }
      }
    }
  }

  private func button(_ words: String, _ option: Run.Option) -> some View {
    Button("\(words), \(run.price(option)) nuts") { menu.choose(option) }.disabled(!run.canChoose(option))
  }
}

/// What an upgrade is: its name and level, what it does, how seldom it is and where it is on the car.
struct ChangeCard: View {
  let change: Change
  let level: Int
  let rarity: Change.Rarity
  var price: Int?
  /// What comes off the car for it.
  var lost: String?

  var body: some View {
    HStack(spacing: 12) {
      SignView(change: change, level: level, size: 44).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 6) {
          Text("\(change.title) \(level)")
          Spacer(minLength: 0)
          if let price { NutsView(nuts: price) }
        }
        .displayFont(15)
        Text(change.effect(at: level)).textFont(16, .callout).lineLimit(1).minimumScaleFactor(0.8)
        KindView(change: change, rarity: rarity, lost: lost)
      }
      .multilineTextAlignment(.leading)
    }
    .padding(8)
  }
}

/// How seldom it is, and its place on the car when there is only room for one there.
private struct KindView: View {
  let change: Change
  let rarity: Change.Rarity
  var lost: String?

  var body: some View {
    HStack(spacing: 10) {
      HStack(spacing: 4) {
        BarsView(count: rarity.rawValue)
        Text(rarity.title)
      }
      if let words = lost ?? change.place?.title { Text(words) }
    }
    .textFont(12, .caption)
    .lineLimit(1)
  }
}

/// The same as in the shop, in less room.
private struct OwnedCard: View {
  let change: Change
  let level: Int
  let rarity: Change.Rarity

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 6) {
        SignView(change: change, level: level, size: 26).accessibilityHidden(true)
        Text("\(change.title) \(level)").displayFont(13).lineLimit(1).minimumScaleFactor(0.8)
      }
      Text(change.effect(at: level)).textFont(12, .caption).lineLimit(2, reservesSpace: true)
      KindView(change: change, rarity: rarity).minimumScaleFactor(0.8)
    }
    .multilineTextAlignment(.leading)
    .padding(8)
  }
}

/// One for a common change and four for a legendary one, as on the plate of a sign.
private struct BarsView: View {
  let count: Int
  @Environment(\.fit) private var fit

  var body: some View {
    HStack(spacing: 3) {
      ForEach(0..<count, id: \.self) { _ in
        Rectangle().frame(width: 4 * fit.scale, height: 10 * fit.scale).transformEffect(.init(a: 1, b: 0, c: -0.3, d: 1, tx: 1.5, ty: 0))
      }
    }
    .accessibilityHidden(true)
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

/// One of the choices of the run. A touch does it at once.
private struct BarButton<Label: View>: View {
  let menu: Menu
  let option: Run.Option
  var isMain = false
  @ViewBuilder let label: Label

  var body: some View {
    WideButton(isMain: isMain || menu.selected == option) { menu.choose(option) } label: { label }
      .accessibilityAddTraits(menu.selected == option ? .isSelected : [])
  }
}

private struct SmallButton<Label: View>: View {
  let menu: Menu
  let option: Run.Option
  @ViewBuilder let label: Label
  @Environment(\.fit) private var fit

  var body: some View {
    let isFilled = menu.selected == option
    let canChoose = menu.run.canChoose(option)
    Button {
      menu.choose(option)
    } label: {
      HStack(spacing: 6) { label }
        .textFont(isStrong: true)
        .padding(.horizontal, 12)
        .frame(minHeight: 44 * fit.scale)
        .modifier(Filled(isMain: isFilled))
    }
    .buttonStyle(.plain)
    .focusable(false)
    .disabled(!canChoose)
    .accessibilityAddTraits(isFilled ? .isSelected : [])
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
    if let first = run.offers.first { menu.select(.buy(first)) }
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

  func rarityOnCar(_ change: Change) -> Change.Rarity {
    (levels[change] ?? 1) > Change.highestLevel ? .legendary : change.rarity
  }

  var earned: String { "Track \(number) gave " + pay.map { "\($0.reason.title) \($0.nuts)" }.joined(separator: ", ") }

  /// Why something for sale cannot be bought.
  func obstacle(_ option: Option) -> String? {
    if case .buy(let change) = option, !hasRoom(for: change) { return "No free slot" }
    return price(option) > nuts ? "\(price(option)) nuts, too few" : nil
  }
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

extension Change {
  /// Most only do more of the same at a higher level.
  func effect(at level: Int) -> String {
    switch (self, level) {
    case (.piston, 1): "Each 5th landing is a boost"
    case (.piston, 2): "Each 3rd landing is a boost"
    case (.piston, 3): "Each landing is a boost"
    case (.piston, _): "The boost never ends"
    case (.streak, 4): "A fall does not end the row"
    case (.spoiler, 4): "All of a bend counts as the inside"
    case (.scrap, 4): "Boosts are as big as with one part left"
    case (.junction, 2...): "Three tracks to choose from, and more nuts"
    case (.toll, 4): "Each × counts twice"
    case (.rumble, 1): "The edge is felt 0.3 s before it comes"
    case (.rumble, 2): "The edge is felt 0.45 s before it comes"
    case (.rumble, _): "The edge is felt 0.6 s before it comes"
    case (.towing, 1): "At ×2 a fall takes × and not a part"
    case (.towing, 2): "At ×1.5 a fall takes × and not a part"
    case (.radar, 1): "A nut for each 12th boost at high speed"
    case (.radar, 2): "A nut for each 10th boost at high speed"
    case (.radar, _): "A nut for each 8th boost at high speed"
    default: effect
    }
  }
}

extension Change.Rarity {
  var title: String {
    switch self {
    case .common: "Common"
    case .uncommon: "Uncommon"
    case .rare: "Rare"
    case .legendary: "Legendary"
    }
  }
}

extension Change.Place {
  var title: String { self == .wheels ? "On the wheels" : "On the roof" }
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
