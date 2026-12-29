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
    if let option = selected ?? (run.stage == .workshop ? .tracks : nil) { choose(option) }
  }

  /// What is bought or sold is only selected by a touch, and done by the button under it.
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

/// The car stands in the middle, drawn with the world. The slots are around it, and what is for sale is below.
private struct WorkshopView: View {
  let menu: Menu
  private static let slot = 58.0

  private var run: Run { menu.run }

  var body: some View {
    VStack(spacing: 0) {
      heading
      Spacer(minLength: 8)
      HStack(alignment: .center) {
        slots(0..<(Run.slots / 2))
        Spacer(minLength: 0)
        slots((Run.slots / 2)..<Run.slots)
      }
      Spacer(minLength: 8)
      state
      repair
      panel
    }
    .foregroundStyle(Color(white: 0.08))
    .monospacedDigit()
    .frame(maxWidth: 640)
    .frame(maxWidth: .infinity)
    // The car is always seen in daylight, also when the system is dark.
    .environment(\.colorScheme, .light)
  }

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

  private func slots(_ range: Range<Int>) -> some View {
    let modifiers = run.modifiers
    return VStack(spacing: 8) {
      ForEach(range, id: \.self) { index in
        if index < modifiers.count {
          slot(modifiers[index])
        } else {
          Color.black.opacity(0.1)
            .frame(width: Self.slot, height: Self.slot + 14)
            .accessibilityElement()
            .accessibilityLabel("Free slot")
        }
      }
    }
    .padding(.horizontal, 12)
  }

  private func slot(_ change: Change) -> some View {
    let option = Run.Option.sell(change)
    let isSelected = menu.selected == option
    let isLinked = !isSelected && (menu.selected.map { run.isLinked($0, to: change) } ?? false)
    return Button {
      menu.select(option)
    } label: {
      VStack(spacing: 4) {
        SignView(change: change, size: 40)
        HStack(spacing: 3) {
          Text("\(run.level(change))").font(.system(size: 13, weight: .semibold))
          if isLinked { LinkView() }
        }
      }
      .frame(width: Self.slot, height: Self.slot + 14)
      .modifier(Chosen(isSelected: isSelected))
    }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityLabel("\(change.title) \(run.level(change))")
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  /// With what is selected, as the car shows it. For a modifier it has, what that does.
  @ViewBuilder private var state: some View {
    if case .sell(let change) = menu.selected {
      Text("\(change.title) \(run.level(change)). \(change.effect(at: run.level(change)))").font(.callout)
    } else {
      numbers
    }
  }

  private var numbers: some View {
    let car = run.shown(with: menu.wanted, on: menu.standing)
    let turning = Int((car.turning * 100).rounded())
    return Text("Turning \(turning)%. Jump height \(car.jumpHeight, specifier: "%.1f") m").font(.callout)
  }

  private var repair: some View {
    HStack(spacing: 12) {
      PartsView(parts: run.parts)
      if run.options.contains(.repair) {
        SmallButton(menu: menu, option: .repair) {
          Text("Repair")
          NutsView(nuts: run.price(.repair))
        }
      }
    }
    .frame(minHeight: 44)
    .padding(.bottom, 8)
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
      HStack(spacing: 12) {
        SignView(change: change, size: 44).accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          HStack(spacing: 6) {
            Text("\(change.title) \(run.nextLevel(change))")
            if isLinked { LinkView() }
            Spacer(minLength: 0)
            NutsView(nuts: run.price(option))
          }
          .fontWeight(.semibold)
          Text(change.effect(at: run.nextLevel(change))).font(.callout).fixedSize(horizontal: false, vertical: true)
          HStack(spacing: 12) {
            HStack(spacing: 5) {
              BarsView(count: run.rarity(of: change).rawValue)
              Text(run.rarity(of: change).title)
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
      .frame(maxWidth: .infinity, alignment: .leading)
      .modifier(Chosen(isSelected: isSelected))
    }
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
    case .sell(let change):
      BarButton(menu: menu, option: .sell(change), isMain: true) { Text("Sell for \(run.value(of: change)) nuts") }
    default:
      Text("Nothing selected").frame(maxWidth: .infinity, minHeight: 48)
    }
  }
}

// MARK: The tracks

/// One card for each track. Nothing says what fits the car.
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
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Text("Track \(run.number + 1)").font(.title2.weight(.semibold))
        Spacer()
        SmallButton(menu: menu, option: .workshop) { Text("Workshop") }
      }
      ForEach(run.plans.indices, id: \.self) { card($0) }
      car
    }
    .padding(16)
  }

  /// The track itself is behind what is said about it. A touch drives it.
  private func card(_ index: Int) -> some View {
    let plan = run.plans[index]
    let weather = run.weather(of: plan)
    return Button {
      menu.choose(.track(index))
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        conditions(index)
        Spacer(minLength: 44)
        VStack(alignment: .leading, spacing: 4) {
          HStack(alignment: .firstTextBaseline) {
            Text(run.title(of: plan))
            Spacer(minLength: 8)
            NutsView(nuts: run.pay(for: plan), isGain: true)
          }
          .font(.title3.weight(.semibold))
          Text(run.effect(of: plan)).font(.callout)
          if let choices = run.choices(on: plan) { Text("Choices: \(choices)").font(.callout) }
          if let burden = plan.burden {
            Text("\(burden.title). \(burden.effect). Legendary offers come more often after it").font(.callout.weight(.semibold))
          }
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Dark enough for the text on any track, and nowhere else.
        .background {
          Color.black.opacity(0.75)
            .padding(-12)
            .overlay(alignment: .top) {
              LinearGradient(colors: [.black.opacity(0), .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                .frame(height: 32)
                .padding(.horizontal, -12)
                .offset(y: -44)
            }
        }
      }
      .foregroundStyle(.white)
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

  /// A sign for all that is known about the track. What needs luck is found on the way.
  private func conditions(_ index: Int) -> some View {
    let plan = run.plans[index]
    let size = 34.0
    return HStack(spacing: 6) {
      SignView(road: plan.trait?.roadType ?? .road, size: size)
      SignView(biome: plan.biome, size: size)
      ForEach(run.weather(of: plan).parts, id: \.rawValue) { SignView(weather: $0, in: plan.biome, size: size) }
      if menu.games.indices.contains(index) {
        SignView(wind: menu.games[index].strongestWind, size: size)
        SignView(daytime: menu.games[index].track.daytime, size: size)
      }
      if let burden = plan.burden { SignView(burden: burden, size: size) }
    }
    // The corner of a triangle is above the others.
    .padding(.top, 6)
  }

  @ViewBuilder private func picture(_ index: Int) -> some View {
    if menu.previews.indices.contains(index) {
      Image(decorative: menu.previews[index], scale: 2).resizable().scaledToFill()
    } else {
      Color(white: 0.3)
    }
  }

  private var car: some View {
    HStack(spacing: 10) {
      PartsView(parts: run.parts)
      ForEach(run.owned, id: \.self) { change in
        VStack(spacing: 2) {
          SignView(change: change, size: 28)
          LinkView().opacity(menu.selected.map { run.isLinked($0, to: change) } ?? false ? 1 : 0)
        }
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

  /// The modifiers first, and then what waits for the next track.
  var owned: [Change] { modifiers + Change.allCases.filter { $0.kind == .consumable && changes.contains($0) } }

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
    case .rows: "Landings in a row"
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
