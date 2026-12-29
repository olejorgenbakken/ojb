import AppKit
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
  /// The tracks to choose from as they will be, and the pictures of them.
  var games: [Game] = []
  var previews: [CGImage] = []
  /// Any track, for a car that stands still.
  let standing = Track(seed: 1)
  /// For a picture, which cannot show what scrolls.
  @ObservationIgnored var isPicture = false
  @ObservationIgnored var choose: (Run.Option) -> Void = { _ in }
  @ObservationIgnored var moved: () -> Void = {}
  @ObservationIgnored private var shownAt = ContinuousClock.now

  init(run: Run, seen: Set<Achievement> = []) {
    (self.run, self.seen) = (run, seen)
    selected = first
  }

  /// In the workshop nothing is, so that the car is seen as it is.
  private var first: Run.Option? { run.stage == .workshop ? nil : run.options.first }

  /// What is for sale and selected, which the car wears before it is paid for.
  var wanted: Change? { if case .buy(let change) = selected { change } else { nil } }

  func see(_ achievement: Achievement) { seen.insert(achievement) }

  func show(_ run: Run) {
    let isNew = run.stage != self.run.stage || !isShown
    self.run = run
    isShown = !run.options.isEmpty
    if isNew { shownAt = .now }
    if isNew || !(selected.map(run.options.contains) ?? true) { selected = first }
  }

  func move(by step: Int) {
    let options = run.options
    guard !options.isEmpty else { return }
    let now = selected.flatMap { options.firstIndex(of: $0) } ?? (step > 0 ? -1 : 0)
    selected = options[(now + step + options.count) % options.count]
    moved()
  }

  /// Not at once, so that a touch meant for a jump does not choose anything.
  func chooseSelected() {
    guard isShown, ContinuousClock.now - shownAt > .milliseconds(400) else { return }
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
    if menu.isShown {
      switch menu.run.stage {
      case .workshop: WorkshopView(menu: menu)
      case .tracks: TracksView(menu: menu)
      case .ready, .driving, .over, .won: BoxView(menu: menu)
      }
    }
  }
}

// MARK: Before and after a run

/// A box at the bottom, below the road.
private struct BoxView: View {
  let menu: Menu

  var body: some View {
    let run = menu.run
    VStack(alignment: .leading, spacing: 10) {
      Text(run.title).font(.title2.weight(.semibold))
      ForEach(run.lines, id: \.self) { Text($0) }
      ForEach(run.options, id: \.self) { option in
        BarButton(menu: menu, option: option) {
          Image(systemName: option.symbol)
          Text(option.title)
        }
      }
      if !run.changes.isEmpty { owned }
      achievements
      if run.stage == .ready { Text("M is sound, T is an hour later, R is a new run").font(.callout) }
    }
    .monospacedDigit()
    .padding(16)
    .frame(maxWidth: 420, alignment: .leading)
    .background(.background)
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
  }

  private var owned: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), alignment: .leading)], alignment: .leading, spacing: 4) {
      ForEach(menu.run.owned, id: \.self) { change in
        HStack(spacing: 6) {
          SignView(change: change, size: 22).accessibilityHidden(true)
          Text("\(change.title) \(menu.run.level(change))").font(.callout)
        }
      }
    }
  }

  /// What the player has achieved, and what it is. The others are only counted.
  private var achievements: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Achievements, \(menu.seen.count) of \(Achievement.allCases.count)").fontWeight(.semibold)
      ForEach(Achievement.allCases.filter(menu.seen.contains), id: \.self) {
        Text("\($0.title): \($0.effect)").font(.callout)
      }
    }
  }
}

// MARK: The workshop

/// The car stands at the top, drawn with the world. Under it is all that is on it, and what is for sale is below.
private struct WorkshopView: View {
  let menu: Menu
  @Environment(\.accessibilityReduceMotion) private var isStill
  /// Where each offer is, and where the car stands, so that what is bought can fly from one to the other.
  @State private var places: [Change: CGRect] = [:]
  @State private var car = CGRect.zero
  @State private var flying: Flight?
  /// The card in the middle of what is on the car.
  @State private var shown: Change?

  private struct Flight: Equatable {
    let change: Change
    let from: CGRect
    var isThere = false
  }

  private var run: Run { menu.run }

  var body: some View {
    VStack(spacing: 0) {
      heading
      Color.clear
        .frame(maxWidth: .infinity, minHeight: 60, maxHeight: .infinity)
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(Self.space)) }) { car = $0 }
      state
      owned
      panel
    }
    .overlay(alignment: .topLeading) { flight }
    .coordinateSpace(.named(Self.space))
    .foregroundStyle(Color(white: 0.08))
    .monospacedDigit()
    .frame(maxWidth: 640)
    .frame(maxWidth: .infinity)
    // The car is always seen in daylight, also when the system is dark.
    .environment(\.colorScheme, .light)
    .onChange(of: run) { old, new in
      guard old.stage == .workshop, new.stage == .workshop,
        let change = new.owned.first(where: { (new.levels[$0] ?? 0) > (old.levels[$0] ?? 0) || !old.changes.contains($0) })
      else { return }
      fly(change)
    }
    .onChange(of: menu.selected) {
      if case .remove(let change) = menu.selected { withAnimation(isStill ? nil : .smooth) { shown = change } }
    }
  }

  private static let space = "workshop"

  // MARK: What is bought

  private func fly(_ change: Change) {
    guard !isStill, let from = places[change] else { return shown = change }
    flying = Flight(change: change, from: from)
    withAnimation(.snappy(duration: 0.55)) {
      flying?.isThere = true
    } completion: {
      guard flying?.change == change else { return }
      flying = nil
      withAnimation(.smooth) { shown = change }
    }
  }

  /// The sign goes from its offer up on the car, and is gone when it is there.
  @ViewBuilder private var flight: some View {
    if let flying {
      SignView(change: flying.change, size: 44)
        .scaleEffect(flying.isThere ? 0.7 : 1)
        .position(
          x: flying.isThere ? car.midX : flying.from.minX + 30, y: flying.isThere ? car.midY : flying.from.midY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }

  // MARK: The car

  private var heading: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text("Workshop").font(.title2.weight(.semibold))
        Spacer()
        NutsView(nuts: run.nuts).font(.title2.weight(.semibold))
      }
      Text(run.earned).font(.callout)
      if run.isEscaped { Text("Better offers, for the escape").font(.callout) }
      if run.isLuckier { Text("Legendary offers come more often, for the burden").font(.callout) }
    }
    .padding(16)
  }

  /// All that is on the car, side by side, with the same words as when it was for sale.
  private var owned: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("On the car").fontWeight(.semibold)
        Text("\(run.modifiers.count) of \(Run.slots) slots").font(.callout)
        Spacer()
        if !run.owned.isEmpty { Text("Double-click removes").font(.callout) }
      }
      .padding(.horizontal, 16)
      if menu.isPicture {
        cards.frame(width: 430, alignment: .leading).clipped()
      } else {
        ScrollView(.horizontal) { cards }
          .scrollIndicators(.hidden)
          .scrollTargetBehavior(.viewAligned)
          .scrollPosition(id: $shown, anchor: .leading)
      }
    }
    .padding(.bottom, 12)
  }

  private var cards: some View {
    HStack(spacing: 8) {
      if run.owned.isEmpty {
        Text("Nothing yet").font(.callout).frame(height: 84)
      }
      ForEach(run.owned, id: \.self) { card($0) }
    }
    .scrollTargetLayout()
    .padding(.horizontal, 16)
    .animation(isStill ? nil : .smooth, value: run.owned)
  }

  private func card(_ change: Change) -> some View {
    let option = Run.Option.remove(change)
    let isSelected = menu.selected == option
    let isLinked = !isSelected && (menu.selected.map { run.isLinked($0, to: change) } ?? false)
    return ChangeCard(
      change: change, level: run.level(change), rarity: (run.levels[change] ?? 1) > Change.highestLevel ? .legendary : change.rarity,
      isLinked: isLinked)
      .frame(width: 290, height: 84, alignment: .leading)
      .modifier(Chosen(isSelected: isSelected))
      // It comes when what was bought has reached the car.
      .opacity(flying?.change == change ? 0 : 1)
      .transition(.scale(scale: 0.9).combined(with: .opacity))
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
    .padding(.bottom, 8)
  }

  private var numbers: some View {
    let car = run.shown(with: menu.wanted, on: menu.standing)
    let turning = Int((car.turning * 100).rounded())
    return Text("Turning \(turning)%\nJump height \(car.jumpHeight, specifier: "%.1f") m").font(.callout).multilineTextAlignment(.trailing)
  }

  private var panel: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("For sale").fontWeight(.semibold)
        Spacer()
        SmallButton(menu: menu, option: .newOffers) {
          Text("New offers")
          NutsView(nuts: run.price(.newOffers))
        }
      }
      VStack(spacing: 8) { ForEach(run.offers, id: \.self) { offer($0) } }
      HStack(spacing: 8) {
        deal
        BarButton(menu: menu, option: .tracks, isMain: menu.selected == nil) { Text("Next track") }
      }
    }
    .padding(16)
    .background(Color(white: 0.96))
  }

  private func offer(_ change: Change) -> some View {
    let option = Run.Option.buy(change)
    let isSelected = menu.selected == option
    let isLinked = !isSelected && (menu.selected.map { run.isLinked($0, with: option) } ?? false)
    return Button {
      menu.select(option)
    } label: {
      ChangeCard(
        change: change, level: run.nextLevel(change), rarity: run.rarity(of: change), isLinked: isLinked, price: run.price(option))
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(Chosen(isSelected: isSelected))
    }
    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(Self.space)) }) { places[change] = $0 }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  /// What to do with what is selected. It has the same room when nothing is.
  @ViewBuilder private var deal: some View {
    switch menu.selected {
    case .buy(let change):
      BarButton(menu: menu, option: .buy(change), isMain: true) {
        Text(run.obstacle(.buy(change)) ?? "Buy for \(run.price(.buy(change))) nuts")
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
    .monospacedDigit()
    .frame(maxWidth: 640)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(Color(nsColor: .windowBackgroundColor))
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Track \(run.number + 1)").font(.title2.weight(.semibold))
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
        VStack(alignment: .leading, spacing: 8) {
          name(index)
          Spacer(minLength: 24)
          wind(index)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        VStack(spacing: 6) {
          let trait = plan.trait
          FactCard(name: trait?.title ?? RoadType.road.title, effect: trait.effect) {
            SignView(road: trait?.roadType ?? .road, size: factSign)
          }
          FactCard(name: plan.biome.title, effect: plan.biome.effect) {
            SignView(biome: plan.biome, size: factSign)
          }
          if let daytime = game(index)?.track.daytime {
            FactCard(name: daytime.title, effect: daytime.effect) { SignView(daytime: daytime, size: factSign) }
          }
          if let burden = plan.burden {
            FactCard(name: burden.title, effect: "\(burden.effect). Better offers after") {
              SignView(burden: burden, size: factSign)
            }
          }
        }
        .frame(width: 208)
      }
      .padding(12)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background { picture(index) }
      .clipped()
      .contentShape(.rect)
      .padding(5)
      .border(menu.selected == .track(index) ? Color.primary : .clear, width: 3)
    }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityAddTraits(menu.selected == .track(index) ? .isSelected : [])
  }

  private func game(_ index: Int) -> Game? { menu.games.indices.contains(index) ? menu.games[index] : nil }

  /// The biome and the nuts for finishing it. With `insight`, what on the car it is good for.
  private func name(_ index: Int) -> some View {
    let plan = run.plans[index]
    let linked = run.owned.filter { run.isLinked(.track(index), to: $0) }
    return VStack(alignment: .leading, spacing: 4) {
      Text(plan.biome.title)
      NutsView(nuts: run.pay(for: plan), isGain: true)
      if let choices = run.choices(on: plan) { Text("Choices: \(choices)").font(.callout) }
      if !linked.isEmpty {
        HStack(spacing: 4) {
          LinkView()
          ForEach(linked, id: \.self) { SignView(change: $0, size: 22) }
        }
      }
    }
    .font(.title3.weight(.semibold))
    .modifier(OnPicture())
  }

  private func wind(_ index: Int) -> some View {
    let plan = run.plans[index]
    let weather = run.weather(of: plan)
    return VStack(alignment: .leading, spacing: 6) {
      if let wind = game(index)?.strongestWind {
        HStack(spacing: 8) {
          SockView(wind: wind).frame(width: 52, height: 52)
          Text("\(Int(abs(wind).rounded())) m/s").fontWeight(.semibold)
        }
        .accessibilityElement()
        .accessibilityLabel("Wind to the \(wind < 0 ? "left" : "right"), \(Int(abs(wind).rounded())) metres a second")
      }
      ForEach(weather.parts, id: \.rawValue) { part in
        HStack(spacing: 8) {
          SignView(weather: part, in: plan.biome, size: 24).accessibilityHidden(true)
          Text(part.title(in: plan.biome)).fontWeight(.semibold)
        }
      }
    }
    .font(.callout)
    .modifier(OnPicture())
  }

  @ViewBuilder private func picture(_ index: Int) -> some View {
    if menu.previews.indices.contains(index) {
      Image(decorative: menu.previews[index], scale: 2).resizable().scaledToFill()
    } else {
      Color(white: 0.3)
    }
  }
}

/// Dark on white, as the cards in the workshop, so that it is read on any picture.
private struct OnPicture: ViewModifier {
  func body(content: Content) -> some View {
    content
      .foregroundStyle(Color(white: 0.08))
      .padding(8)
      .background(Color.white)
  }
}

private let factSign = 28.0

/// One thing about a track: its sign, its name and what it does.
private struct FactCard<Sign: View>: View {
  let name: String
  let effect: String
  @ViewBuilder let sign: Sign

  var body: some View {
    HStack(spacing: 8) {
      sign.frame(width: 40).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 1) {
        Text(name).font(.callout.weight(.semibold))
        Text(effect).font(.caption).fixedSize(horizontal: false, vertical: true)
      }
      .multilineTextAlignment(.leading)
      Spacer(minLength: 0)
    }
    .modifier(OnPicture())
  }
}

/// The windsock at the top of the screen, standing still.
private struct SockView: View {
  let wind: Double

  var body: some View {
    Canvas { context, area in
      let sock = Windsock.flat(wind: wind)
      func path(_ points: [SIMD2<Float>]) -> SwiftUI.Path {
        var path = SwiftUI.Path()
        path.addLines(points.map { CGPoint(x: area.width * (0.5 + Double($0.x) * 0.86), y: area.height * (0.5 - Double($0.y) * 0.86)) })
        path.closeSubpath()
        return path
      }
      let disc = SwiftUI.Path(ellipseIn: CGRect(origin: .zero, size: area))
      context.fill(disc, with: .color(Color(white: 0.85)))
      var inside = context
      inside.clip(to: disc)
      inside.fill(path(sock.pole), with: .color(Color(white: 0.08)))
      for (index, ring) in sock.rings.enumerated() {
        context.fill(path(ring), with: .color(index.isMultiple(of: 2) ? Color(red: 0.84, green: 0.2, blue: 0.13) : .white))
      }
    }
  }
}

// MARK: Pieces

private struct NutsView: View {
  let nuts: Int
  var isGain = false

  var body: some View {
    HStack(spacing: 4) {
      Image(systemName: "hexagon.fill").imageScale(.small)
      Text(isGain ? "+\(nuts)" : "\(nuts)")
    }
    .accessibilityElement()
    .accessibilityLabel("\(nuts) nuts")
  }
}

private struct LinkView: View {
  var body: some View {
    Image(systemName: "link").font(.caption.weight(.bold)).accessibilityLabel("Works with what is selected")
  }
}

/// What a change is: its name and level, what it does, how seldom it is and of which kind.
private struct ChangeCard: View {
  let change: Change
  let level: Int
  let rarity: Change.Rarity
  let isLinked: Bool
  var price: Int?

  var body: some View {
    HStack(spacing: 12) {
      SignView(change: change, size: 44).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 6) {
          Text("\(change.title) \(level)")
          if isLinked { LinkView() }
          Spacer(minLength: 0)
          if let price { NutsView(nuts: price) }
        }
        .fontWeight(.semibold)
        Text(change.effect(at: level)).font(.callout).fixedSize(horizontal: false, vertical: true)
        HStack(spacing: 12) {
          HStack(spacing: 5) {
            BarsView(count: rarity.rawValue)
            Text(rarity.title)
          }
          HStack(spacing: 5) {
            Image(systemName: change.kind.symbol)
            Text(change.kind.title)
          }
        }
        .font(.caption)
      }
      .multilineTextAlignment(.leading)
    }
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

/// White on black when it is selected.
private struct Chosen: ViewModifier {
  let isSelected: Bool

  func body(content: Content) -> some View {
    content
      .foregroundStyle(isSelected ? Color.white : Color(white: 0.08))
      .background(isSelected ? Color(white: 0.08) : Color.white)
      .contentShape(.rect)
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
        .fontWeight(.semibold)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 48)
        .foregroundStyle(isFilled ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
        .background(isFilled ? AnyShapeStyle(.primary) : AnyShapeStyle(Color.primary.opacity(0.1)))
        .contentShape(.rect)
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
        .fontWeight(.medium)
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
        .foregroundStyle(isFilled ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
        .background(isFilled ? AnyShapeStyle(.primary) : AnyShapeStyle(Color.primary.opacity(0.1)))
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .focusable(false)
    .disabled(!canChoose)
    .accessibilityAddTraits(isFilled ? .isSelected : [])
  }
}

/// Draws the screens after four tracks, to be looked at without playing: `Sketch --menu folder`. The workshop has
/// nothing behind it, since the car is drawn with Metal.
@MainActor
func saveMenuPictures(_ folder: String) throws {
  func save(_ view: some View, _ name: String) throws {
    let renderer = ImageRenderer(content: view.frame(width: 430, height: 900).environment(\.colorScheme, .light))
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
  run.choose(.tracks)
  let tracks = Menu(run: run)
  let sun = Sun(at: Date(timeIntervalSince1970: 1_780_000_000), from: Place(latitude: 45, longitude: 0))
  tracks.games = run.plans.indices.map { run.preview(of: $0) }
  tracks.previews = (try? Renderer(device: MTLCreateSystemDefaultDevice()).previews(of: tracks.games, sun: sun)) ?? []
  try save(MenuView(menu: tracks), "tracks")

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

// The words are the ones in VOCABULARY.md.

extension Run {
  /// The car as it stands in the workshop, and with what is selected there.
  func shown(with wanted: Change?, on track: Track) -> Game {
    guard let wanted else { return Game(track: track, changes: changes, levels: levels, parts: parts) }
    var levels = levels
    levels[wanted] = nextLevel(wanted)
    return Game(track: track, changes: changes.union([wanted]), levels: levels, parts: parts)
  }

  var title: String {
    switch stage {
    case .ready, .driving: isEndless ? "Track \(number)" : "Track \(number) of \(Self.tracks)"
    case .workshop: "Workshop"
    case .tracks: "Track \(number + 1)"
    case .over: "Run over"
    case .won: "Run finished"
    }
  }

  var earned: String { "Track \(number) gave " + pay.map { "\($0.reason.title) \($0.nuts)" }.joined(separator: ", ") }

  var lines: [String] {
    switch stage {
    case .ready:
      return [title(of: plan), effect(of: plan)] + (plan.burden.map { ["\($0.title). \($0.effect)"] } ?? [])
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

  func effect(of plan: Plan) -> String {
    let weather = weather(of: plan)
    return ([plan.trait.effect, plan.biome.effect] + weather.effects).map { "\($0)." }.joined(separator: " ")
  }
}

extension Run.Option {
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
    case (.toll, 4): "Each × counts twice"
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

extension Change.Kind {
  var title: String { self == .modifier ? "Modifier" : "Consumable" }
  /// It stays on the car, or it is there for one track.
  var symbol: String { self == .modifier ? "car.fill" : "hourglass" }
}

extension Achievement {
  var effect: String {
    switch self {
    case .seen(let phenomenon): phenomenon.effect
    case .skipstone: "So fast that the car skips over the platforms like a flat stone"
    }
  }
}

extension Burden {
  var effect: String {
    switch self {
    case .trailer: "Turns slower"
    case .fragile: "A fall takes two parts"
    case .crosswind: "The wind pushes harder"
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
    case .castle: "Castle"
    case .circuit: "Circuit"
    }
  }
}

extension Trait? {
  var effect: String {
    switch self {
    case nil: "A little of everything"
    case .easy: "Wide platforms and short gaps"
    case .bends: "Bend after bend"
    case .bumps: "Steps up and long drops"
    case .long: "Further than most, with more choices"
    case .short: "Over sooner, with fewer choices"
    case .loaded: "Every way gives something"
    case .lucky: "Nothing common on the signs"
    }
  }
}

extension Daytime {
  var effect: String {
    switch self {
    case .night: "It is dark"
    case .morning: "The sun is low"
    case .midday: "The sun is high"
    case .evening: "The sun goes down"
    }
  }
}

extension Biome {
  var effect: String {
    switch self {
    case .canyon: "Rock on both sides"
    case .desert: "Hot air makes jumps longer"
    case .forest: "The trees take half of the wind"
    case .peaks: "The wind is stronger"
    }
  }
}

extension Weather {
  /// One line for each kind.
  var effects: [String] {
    (contains(.rain) ? ["The road is slippery"] : []) + (contains(.dust) ? ["Only the nearest road is seen"] : [])
      + (contains(.windy) ? ["The wind pushes much harder"] : [])
  }
}

extension Phenomenon {
  var effect: String {
    switch self {
    case .mirage: "Clear weather in the desert at midday. Jumps are longer"
    case .dustdevil: "Clear weather in the canyon at midday. Jumps through rising dust are longer"
    case .duststorm: "Dust and wind. A short view, and the wind pushes much harder"
    case .mudrain: "Rain and dust. A slippery road and a short view"
    case .thunder: "Rain and wind. A slippery road, and the wind pushes much harder"
    case .rainbow: "Rain in the forest in the morning or the evening. The road is slippery"
    case .fogsea: "Clear weather in the peaks at night or in the morning. No wind down in the fog, but a short view"
    case .ice: "Clear weather in the canyon or the forest in the morning. Slippery on the side in the shade"
    case .blizzard: "Snow and wind in the peaks. A slippery road and the strongest wind"
    }
  }
}
