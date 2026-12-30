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
  private(set) var isShown = true
  private(set) var selected: Run.Option?
  private(set) var isNight = false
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
  @ObservationIgnored private var shownAt = ContinuousClock.now

  init(run: Run, seen: Set<Achievement> = []) {
    (self.run, self.seen) = (run, seen)
    selected = first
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

  func see(_ achievement: Achievement) { seen.insert(achievement) }

  func show(_ run: Run) {
    let isNew = run.stage != self.run.stage || !isShown
    self.run = run
    isShown = !run.options.isEmpty
    if isNew { shownAt = .now }
    if isNew || !(selected.map(run.options.contains) ?? true) { selected = first }
  }

  func move(by step: Int) {
    // Items are used from their own menus.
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

struct MenuView: View {
  let menu: Menu

  var body: some View {
    Group {
      if menu.isShown {
        switch menu.run.stage {
        case .workshop: WorkshopView(menu: menu)
        case .tracks: TracksView(menu: menu)
        case .ready, .driving, .over, .won: BoxView(menu: menu)
        }
      }
    }
    // The hour of the game, and not what the system is set to.
    .environment(\.colorScheme, menu.isNight ? .dark : .light)
  }
}

// MARK: Before and after a run

/// A box at the bottom, below the road. The way on is always seen, and what does not fit under it scrolls.
private struct BoxView: View {
  let menu: Menu
  @State private var isGivingUp = false
  @State private var isAskingForCode = false
  @State private var isWrongCode = false
  @State private var code = ""

  var body: some View {
    let run = menu.run
    VStack(alignment: .leading, spacing: 10) {
      Text(run.title).font(.display(22, .title2))
      ForEach(run.lines, id: \.self) { Text($0) }
      ForEach(run.options, id: \.self) { option in
        BarButton(menu: menu, option: option) {
          Image(systemName: option.symbol)
          Text(option.title)
        }
      }
      ViewThatFits(in: .vertical) {
        details
        ScrollView { details }
      }
      #if os(iOS)
        if run.stage == .ready, run.number > 1 { givingUp }
      #endif
      if run.stage != .ready || run.number == 1 { codes }
    }
    .font(.text())
    .monospacedDigit()
    .foregroundStyle(.words)
    .padding(16)
    .frame(maxWidth: 420, alignment: .leading)
    .background(.page, in: corners)
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    // Asset catalogs are only in the app for iPhone.
    #if os(iOS)
      .overlay(alignment: .top) { if run.stage == .ready, run.number == 1 { logo } }
    #endif
  }

  private var logo: some View {
    Image("logo").resizable().scaledToFit().accessibilityLabel("Klippe")
      .padding(16)
      .frame(maxWidth: 420)
      .background(.page, in: corners)
      .padding(16)
  }

  private var details: some View {
    VStack(alignment: .leading, spacing: 10) {
      if menu.run.stage == .ready { Text(Self.help).font(.text(16, .callout)) }
      if !menu.run.changes.isEmpty { owned }
      achievements
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  #if os(macOS)
    private static let help = "M is sound, T is an hour later, R is a new run"
  #else
    private static let help = "Drag to steer, also in the air. Flick up to jump."
  #endif

  /// The run that is over can be sent to somebody, and one that was sent can be driven.
  private var codes: some View {
    HStack(spacing: 20) {
      if menu.run.stage != .ready, let code = menu.run.code {
        ShareLink(item: code) { Text("Share \(code)").underline() }
          .accessibilityLabel("Share the code \(code)")
      }
      Button { isAskingForCode = true } label: { Text("Enter a code").underline() }
    }
    .buttonStyle(.plain)
    .focusable(false)
    .frame(minHeight: 44)
    .alert("Enter a code", isPresented: $isAskingForCode) {
      TextField("Code", text: $code).autocorrectionDisabled()
      Button("Cancel", role: .cancel) {}
      Button("Start") {
        if let run = Run(code: code) { menu.restartWith(run) } else { isWrongCode = true }
      }
    } message: {
      Text("The same code gives the same run.")
    }
    .alert("\(code) is not a code", isPresented: $isWrongCode) {
    } message: {
      Text("A code has 6 letters and digits.")
    }
  }

  private var givingUp: some View {
    Button { isGivingUp = true } label: { Text("Give up this run").underline() }
      .buttonStyle(.plain)
      .frame(minHeight: 44)
      .confirmationDialog("Give up this run?", isPresented: $isGivingUp, titleVisibility: .visible) {
        Button("Give up", role: .destructive) { menu.restart() }
      } message: {
        Text("The nuts and all that is on the car are lost.")
      }
  }

  private var owned: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), alignment: .leading)], alignment: .leading, spacing: 4) {
      ForEach(menu.run.owned, id: \.self) { change in
        HStack(spacing: 6) {
          SignView(change: change, size: 22).accessibilityHidden(true)
          Text("\(change.title) \(menu.run.level(change))").font(.text(16, .callout))
        }
      }
    }
  }

  /// What the player has achieved, and what it is. The others are only counted.
  private var achievements: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Achievements, \(menu.seen.count) of \(Achievement.allCases.count)").font(.text(isStrong: true))
      ForEach(Achievement.allCases.filter(menu.seen.contains), id: \.self) {
        Text("\($0.title): \($0.effect)").font(.text(16, .callout))
      }
    }
  }
}

// MARK: The workshop

/// The car stands at the top, drawn with the world. Under it is all that is on it, and what is for sale is below.
private struct WorkshopView: View {
  let menu: Menu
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
    private static let card = CGSize(width: 170, height: 94)
    private static let offerHeight = 68.0
    private static let removing = "Double-click removes"
  #else
    private static let card = CGSize(width: 160, height: 88)
    private static let offerHeight = 64.0
    private static let removing = "Double-tap removes"
  #endif

  private var run: Run { menu.run }

  var body: some View {
    VStack(spacing: 0) {
      heading
      hand
        .frame(maxWidth: .infinity, minHeight: 60, maxHeight: .infinity)
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { menu.room = $0 }
      // On a page, since the stone behind the car is both light and dark.
      VStack(spacing: 0) {
        state
        owned
        ItemsView(menu: menu).padding(.horizontal, 16).padding(.top, 12)
        panel
      }
      .foregroundStyle(.words)
      .background(.page)
      .layoutPriority(1)
    }
    .overlay(alignment: .topLeading) { movingCard }
    .coordinateSpace(.named(Self.space))
    .font(.text())
    // The car is always seen in daylight, with an evening behind it.
    .foregroundStyle(Color.deepWater)
    .monospacedDigit()
    .frame(maxWidth: 640)
    .frame(maxWidth: .infinity)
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
        Text("Workshop").font(.display(22, .title2))
        Spacer()
        NutsView(nuts: run.nuts).font(.display(22, .title2))
      }
      Text(run.earned).font(.text(16, .callout))
      if run.isEscaped { Text("Better offers and another car, for the escape").font(.text(16, .callout)) }
      if run.isLuckier { Text("Legendary offers come more often, for the burden").font(.text(16, .callout)) }
    }
    .padding(16)
  }

  /// All that is on the car, side by side, with the same words as when it was for sale.
  private var owned: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("On the car").font(.text(isStrong: true))
        Text("\(run.owned.count) of \(run.model.slots) slots").font(.text(16, .callout))
        Spacer()
        if !run.owned.isEmpty { Text(Self.removing).font(.text(16, .callout)) }
      }
      .padding(.horizontal, 16)
      if menu.isPicture {
        cards.frame(width: 430, alignment: .leading).clipped()
      } else {
        ScrollView(.horizontal) { cards }
          .scrollIndicators(.hidden)
          // The ring around what is selected is outside the card.
          .scrollClipDisabled()
          .scrollTargetBehavior(.viewAligned)
          .scrollPosition(id: $shown, anchor: .leading)
      }
    }
    .padding(.top, 12)
  }

  private var cards: some View {
    HStack(spacing: 8) {
      if run.owned.isEmpty {
        Text("Nothing yet").font(.text(16, .callout)).frame(height: Self.card.height)
      }
      ForEach(run.owned, id: \.self) { card($0) }
    }
    .scrollTargetLayout()
    .padding(.horizontal, 16)
    .animation(isStill ? nil : .smooth, value: run.owned)
  }

  private func rarity(_ change: Change) -> Change.Rarity {
    (run.levels[change] ?? 1) > Change.highestLevel ? .legendary : change.rarity
  }

  private func card(_ change: Change) -> some View {
    let option = Run.Option.remove(change)
    let isSelected = menu.selected == option
    return OwnedCard(change: change, level: run.level(change), rarity: rarity(change))
      .frame(width: Self.card.width, height: Self.card.height, alignment: .topLeading)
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
          Text("Repair")
          NutsView(nuts: run.price(.repair))
        }
      }
      Spacer(minLength: 0)
      numbers
    }
    .frame(minHeight: 44)
    .padding(.horizontal, 16)
    .padding(.top, 12)
  }

  private var numbers: some View {
    let car = run.shown(with: menu.wanted, on: menu.standing)
    let turning = Int((car.turning * 100).rounded())
    return Text("Turning \(turning)%\nJump height \(car.jumpHeight, specifier: "%.1f") m").font(.text(16, .callout)).multilineTextAlignment(.trailing)
  }

  private var panel: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("For sale").font(.text(isStrong: true))
        Spacer()
        SmallButton(menu: menu, option: .newOffers) {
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
      HStack(spacing: 8) {
        deal
        BarButton(menu: menu, option: .tracks, isMain: menu.selected == nil) { Text("Next track") }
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
            .font(.text(16, .callout))
            .frame(maxWidth: .infinity, minHeight: Self.offerHeight, maxHeight: Self.offerHeight)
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
      ChangeCard(
        change: change, level: run.nextLevel(change), rarity: run.rarity(of: change), price: run.price(option),
        lost: run.replaced(by: change).map { "\($0.title) \(run.level($0)) comes off" })
        .frame(maxWidth: .infinity, minHeight: Self.offerHeight, maxHeight: Self.offerHeight, alignment: .leading)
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
        Text(run.obstacle(.buy(change)) ?? "Buy for \(run.price(.buy(change))) nuts").lineLimit(1).minimumScaleFactor(0.8)
      }
    default:
      Text("Nothing selected").frame(maxWidth: .infinity, minHeight: 48)
    }
  }
}

// MARK: The tracks

/// A list of two or three tracks. Nothing says what fits the car, and there is no way back to the workshop.
private struct TracksView: View {
  let menu: Menu

  private var run: Run { menu.run }

  var body: some View {
    ViewThatFits(in: .vertical) {
      content
      ScrollView { content }
    }
    .font(.text())
    .monospacedDigit()
    .foregroundStyle(.words)
    .frame(maxWidth: 640)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(.page)
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(run.title).font(.display(32, .largeTitle))
      ItemsView(menu: menu)
      ForEach(run.plans.indices, id: \.self) { track($0) }
    }
    .padding(16)
  }

  /// The track itself is behind what is said about it. A touch drives it.
  private func track(_ index: Int) -> some View {
    let plan = run.plans[index]
    return Button {
      menu.choose(.track(index))
    } label: {
      HStack(alignment: .top, spacing: 12) {
        VStack(alignment: .leading, spacing: 0) {
          name(index)
          Spacer(minLength: 16)
          wind(index)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        facts(index)
      }
      .padding(12)
      .frame(maxWidth: .infinity, alignment: .leading)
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
      Text(plan.biome.title)
      NutView(size: 36, gain: run.pay(for: plan))
      if let choices = run.choices(on: plan) { Text("Choices: \(choices)").font(.text(16, .callout, isStrong: true)) }
    }
    .font(.display(20, .title2))
    .foregroundStyle(ink == .light ? Color.paleStone : Color.deepWater)
  }

  /// The windsock by itself, and the weather under it.
  private func wind(_ index: Int) -> some View {
    let plan = run.plans[index]
    let size = 54.0
    return VStack(alignment: .leading, spacing: 8) {
      if let wind = game(index)?.strongestWind {
        WindsockView(size: size) { wind } around: { EmptyView() }
          .padding(.leading, wind < 0 ? size * (Windsock.reach - 0.5) : 0)
          .padding(.bottom, size * 0.5)
          .accessibilityElement()
          .accessibilityLabel("Wind to the \(wind < 0 ? "left" : "right"), \(Int(abs(wind).rounded())) metres a second")
      }
      HStack(spacing: 6) {
        ForEach(run.weather(of: plan).parts, id: \.rawValue) { part in
          FactCard(name: part.title(in: plan.biome)) { SignView(weather: part, in: plan.biome, size: factSign) }
        }
      }
    }
  }

  /// The rest, two beside each other. What each does is learned on the way.
  private func facts(_ index: Int) -> some View {
    let plan = run.plans[index]
    return LazyVGrid(columns: [GridItem(.fixed(factWidth), spacing: 6), GridItem(.fixed(factWidth))], spacing: 6) {
      FactCard(name: plan.trait?.title ?? RoadType.road.title) { SignView(road: plan.trait?.roadType ?? .road, size: factSign) }
      if let daytime = game(index)?.track.daytime {
        FactCard(name: daytime.title) { SignView(daytime: daytime, size: factSign) }
      }
      ForEach(plan.putUp ?? [], id: \.self) { item in FactCard(name: item.title) { SignView(item: item, size: factSign) } }
      if let burden = plan.burden { FactCard(name: burden.title) { SignView(burden: burden, size: factSign) } }
    }
    .frame(width: factWidth * 2 + 6)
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

  var body: some View {
    VStack(spacing: 4) {
      sign.accessibilityHidden(true)
      Text(name).font(.text(12, .caption, isStrong: true)).lineLimit(1).minimumScaleFactor(0.8)
    }
    .foregroundStyle(Color.deepWater)
    .padding(6)
    .frame(width: factWidth, height: 58)
    .background(Color.paleStone, in: corners)
  }
}

// MARK: Pieces

/// The nut with a number beside it, for prices.
private struct NutsView: View {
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

/// What the ways have given. Each opens a menu of what it can be used on, where it can be used.
private struct ItemsView: View {
  let menu: Menu

  private var run: Run { menu.run }

  var body: some View {
    if !run.items.isEmpty {
      VStack(alignment: .leading, spacing: 8) {
        ForEach(run.items.indices, id: \.self) { index in
          let item = run.items[index]
          SwiftUI.Menu {
            choices(for: item)
          } label: {
            HStack(spacing: 8) {
              SignView(item: item, size: 26).accessibilityHidden(true)
              VStack(alignment: .leading, spacing: 0) {
                Text(item.title).font(.display(13))
                Text(item.effect).font(.text(12, .caption))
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
            Button("\(lost.title) \(run.level(lost)) is lost") { menu.choose(.weld(one, losing: lost)) }
          }
        }
      }
    case .swap, .copy:
      ForEach(run.options.filter { $0.item == item }, id: \.self) { option in
        if case .swap(let one) = option { Button("\(one.title) \(run.level(one))") { menu.choose(option) } }
        if case .copy(let one) = option { Button("\(one.title) \(run.level(one))") { menu.choose(option) } }
      }
    default:
      ForEach(run.plans.indices.filter { run.options.contains(.putUp(item, at: $0)) }, id: \.self) { index in
        Button(run.plans[index].biome.title) { menu.choose(.putUp(item, at: index)) }
      }
    }
  }
}

/// What a change is: its name and level, what it does, how seldom it is and where it is on the car.
private struct ChangeCard: View {
  let change: Change
  let level: Int
  let rarity: Change.Rarity
  var price: Int?
  /// What comes off the car for it.
  var lost: String?

  var body: some View {
    HStack(spacing: 12) {
      SignView(change: change, size: 44).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 6) {
          Text("\(change.title) \(level)")
          Spacer(minLength: 0)
          if let price { NutsView(nuts: price) }
        }
        .font(.display(15))
        Text(change.effect(at: level)).font(.text(16, .callout)).lineLimit(1).minimumScaleFactor(0.8)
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
    .font(.text(12, .caption))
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
        SignView(change: change, size: 26).accessibilityHidden(true)
        Text("\(change.title) \(level)").font(.display(13)).lineLimit(1).minimumScaleFactor(0.8)
      }
      Text(change.effect(at: level)).font(.text(12, .caption)).lineLimit(2, reservesSpace: true)
      KindView(change: change, rarity: rarity).minimumScaleFactor(0.8)
    }
    .multilineTextAlignment(.leading)
    .padding(8)
  }
}

/// One for a common change and four for a legendary one, as on the plate of a sign.
private struct BarsView: View {
  let count: Int

  var body: some View {
    HStack(spacing: 3) {
      ForEach(0..<count, id: \.self) { _ in
        Rectangle().frame(width: 4, height: 10).transformEffect(.init(a: 1, b: 0, c: -0.3, d: 1, tx: 1.5, ty: 0))
      }
    }
    .accessibilityHidden(true)
  }
}

/// A card of pale stone, with a ring around it when it is selected.
private struct Chosen: ViewModifier {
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
private struct Ring: ViewModifier {
  let isShown: Bool

  func body(content: Content) -> some View {
    content.overlay {
      if isShown { RoundedRectangle(cornerRadius: 16).inset(by: -3.5).stroke(.edge, lineWidth: 3) }
    }
  }
}

/// The ground of a button. Lichen is as light as the page is by day, so the main one has an edge.
private struct Filled: ViewModifier {
  let isMain: Bool

  func body(content: Content) -> some View {
    content
      .foregroundStyle(Color.deepWater)
      .background(isMain ? Color.lichen : Color.paleStone, in: corners)
      .overlay { if isMain { corners.strokeBorder(.edge, lineWidth: 2) } }
      .contentShape(corners)
  }
}

/// As wide as there is room for. A touch does it at once.
private struct BarButton<Label: View>: View {
  let menu: Menu
  let option: Run.Option
  var isMain = false
  @ViewBuilder let label: Label

  var body: some View {
    let isFilled = isMain || menu.selected == option
    Button {
      menu.choose(option)
    } label: {
      HStack(spacing: 8) { label }
        .font(.display(17))
        .multilineTextAlignment(.center)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 48)
        .modifier(Filled(isMain: isFilled))
    }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityAddTraits(menu.selected == option ? .isSelected : [])
  }
}

private struct SmallButton<Label: View>: View {
  let menu: Menu
  let option: Run.Option
  @ViewBuilder let label: Label

  var body: some View {
    let isFilled = menu.selected == option
    let canChoose = menu.run.canChoose(option)
    Button {
      menu.choose(option)
    } label: {
      HStack(spacing: 6) { label }
        .font(.text(isStrong: true))
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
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
      let renderer = ImageRenderer(content: view.frame(width: 430, height: 900))
      renderer.scale = 2
      guard let image = renderer.nsImage?.tiffRepresentation,
        let data = NSBitmapImageRep(data: image)?.representation(using: .png, properties: [:])
      else { throw CocoaError(.fileWriteUnknown) }
      try data.write(to: URL(fileURLWithPath: folder).appending(path: "\(name).png"))
    }
    var run = Run(seed: 12)
    var game = run.game()
    while run.number < 5, run.stage == .ready {
      try save(MenuView(menu: Menu(run: run)), "ready")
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
    let menu = Menu(run: run, seen: [.seen(.mudrain), .skipstone])
    menu.isPicture = true
    try save(MenuView(menu: menu), "workshop")
    if let first = run.offers.first { menu.select(.buy(first)) }
    try save(MenuView(menu: menu), "workshop-buying")
    menu.show(isNight: true)
    try save(MenuView(menu: menu), "workshop-night")
    run.choose(.tracks)
    let tracks = Menu(run: run)
    let sun = Sun(at: Date(timeIntervalSince1970: 1_780_000_000), from: Place(latitude: 45, longitude: 0))
    tracks.games = run.plans.indices.map { run.preview(of: $0) }
    tracks.previews = (try? Renderer(device: MTLCreateSystemDefaultDevice()).previews(of: tracks.games, sun: sun)) ?? []
    try save(MenuView(menu: tracks), "tracks")
    tracks.show(isNight: true)
    try save(MenuView(menu: tracks), "tracks-night")

    // The first is what is always there, and the second is with all that can come.
    var next = Run(seed: 12)
    next.choose(.go)
    var driven = next.game()
    let top = Top()
    driven.advance(by: 1, input: Input())
    top.show(driven, run: next, isDark: false, now: 0)
    top.show(driven, run: next, isDark: false, now: 9)
    try save(TopView(top: top), "top")
    var pilot = Pilot(takingLeft: true)
    while driven.tally.boosts == 0, !driven.isStopped { driven.advance(by: 1.0 / 120, input: pilot.input(for: driven)) }
    top.show(driven, run: next, isDark: false, now: 10)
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

  var earned: String { "Track \(number) gave " + pay.map { "\($0.reason.title) \($0.nuts)" }.joined(separator: ", ") }

  var lines: [String] {
    switch stage {
    case .ready:
      return [title(of: plan)] + (plan.burden.map { [$0.title] } ?? [])
    case .driving, .workshop, .tracks: return []
    case .over: return [isEndless ? "The last part was lost on track \(number)" : "The last part was lost on track \(number) of \(Self.tracks)"]
    case .won: return [earned, "All \(Self.tracks) tracks are finished", "Endless goes on until no parts are left. Repairs cost more on each track"]
    }
  }

  /// Why something for sale cannot be bought.
  func obstacle(_ option: Option) -> String? {
    if case .buy(let change) = option, !hasRoom(for: change) { return "No free slot" }
    return price(option) > nuts ? "\(price(option)) nuts, too few" : nil
  }

  func title(of plan: Plan) -> String {
    "\(plan.trait?.title ?? RoadType.road.title), \(plan.biome.title), \(weather(of: plan).title(in: plan.biome))"
  }
}

extension Run.Option {
  /// What is used up by it.
  var item: Item? {
    switch self {
    case .putUp(let item, _): item
    case .weld: .weld
    case .swap: .swap
    case .copy: .copy
    default: nil
    }
  }

  /// For those in the box before and after a run.
  var title: String {
    switch self {
    case .go: "Drive"
    case .newRun: "New run"
    case .endless: "Endless"
    default: ""
    }
  }

  var symbol: String {
    switch self {
    case .go: "flag.checkered"
    case .endless: "infinity"
    default: "arrow.clockwise"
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
