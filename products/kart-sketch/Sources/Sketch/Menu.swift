import AppKit
import Driving
import Observation
import SwiftUI
import World

/// What is shown when the player is not driving, and which line is selected.
@MainActor @Observable
final class Menu {
  private(set) var run: Run
  /// The phenomena that have been driven through, in all runs.
  private(set) var seen: Set<Phenomenon>
  private(set) var isShown = true
  private(set) var selected = 0
  /// What is sold if it is chosen once more.
  private(set) var selling: Change?
  @ObservationIgnored var choose: (Run.Option) -> Void = { _ in }
  @ObservationIgnored var moved: () -> Void = {}
  @ObservationIgnored private var shownAt = ContinuousClock.now

  init(run: Run, seen: Set<Phenomenon> = []) {
    (self.run, self.seen) = (run, seen)
    selected = run.stage == .workshop ? run.plans.count : 0
  }

  func see(_ phenomenon: Phenomenon) { seen.insert(phenomenon) }

  func show(_ run: Run) {
    let isNew = run.stage != self.run.stage || !isShown
    self.run = run
    selling = nil
    isShown = !run.options.isEmpty
    if isNew {
      // The first offer, with the tracks above it to read.
      selected = run.stage == .workshop ? run.plans.count : 0
      shownAt = .now
    }
    selected = min(selected, max(0, run.options.count - 1))
  }

  func move(by step: Int) {
    guard !run.options.isEmpty else { return }
    selling = nil
    selected = (selected + step + run.options.count) % run.options.count
    moved()
  }

  /// Not at once, so that a touch meant for a jump does not choose anything.
  func chooseSelected() {
    guard isShown, ContinuousClock.now - shownAt > .milliseconds(400) else { return }
    pick(run.options[selected])
  }

  /// Selling cannot be undone, so it takes two.
  func pick(_ option: Run.Option) {
    if case .sell(let change) = option, selling != change {
      selected = run.options.firstIndex(of: option) ?? selected
      selling = change
      moved()
    } else {
      choose(option)
    }
  }
}

struct MenuView: View {
  let menu: Menu

  var body: some View {
    if menu.isShown {
      ViewThatFits(in: .vertical) {
        content
        ScrollViewReader { scroll in
          ScrollView { content }
            .onChange(of: menu.selected) { if let selected { scroll.scrollTo(selected) } }
        }
      }
      .frame(maxWidth: isWorkshop ? 640 : 420, alignment: .leading)
      // The workshop takes all of the window. The others are a box at the bottom, below the road.
      .frame(maxHeight: isWorkshop ? .infinity : nil, alignment: .top)
      .padding(isWorkshop ? 8 : 0)
      .frame(maxWidth: isWorkshop ? .infinity : nil)
      .background(.background)
      .padding(isWorkshop ? 0 : 16)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
  }

  private var isWorkshop: Bool { menu.run.stage == .workshop }

  private var content: some View {
      let run = menu.run
      return VStack(alignment: .leading, spacing: isWorkshop ? 12 : 8) {
        Text(run.title).font(.title2.weight(.semibold))
        ForEach(run.lines, id: \.self) { Text($0) }
        ForEach(Array(run.options.enumerated()), id: \.element) { index, option in
          if let heading = run.heading(before: index) {
            Text(heading).fontWeight(.semibold).padding(.top, 8)
          }
          // Those are on the car, below.
          if !option.isSale { row(option, isSelected: index == menu.selected).id(option) }
        }
        if !run.changes.isEmpty { owned }
        if run.stage != .workshop { phenomena }
      }
      .monospacedDigit()
      .padding(16)
  }

  /// What the player has seen, and what it does. The others are only counted.
  private var phenomena: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Weather seen, \(menu.seen.count) of \(Phenomenon.allCases.count)").fontWeight(.semibold)
      ForEach(Phenomenon.allCases.filter(menu.seen.contains), id: \.self) {
        Text("\($0.title): \($0.effect)").font(.callout)
      }
    }
    .padding(.top, 8)
  }

  private var selected: Run.Option? {
    menu.run.options.indices.contains(menu.selected) ? menu.run.options[menu.selected] : nil
  }

  /// Everything on the car. A modifier can be sold.
  private var owned: some View {
    let run = menu.run
    return VStack(alignment: .leading, spacing: 4) {
      Text(run.ownedTitle).fontWeight(.semibold)
      if run.stage == .workshop {
        Text("Choose one twice to sell it").font(.callout)
      }
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), alignment: .leading)], alignment: .leading, spacing: 2) {
        ForEach(run.modifiers + Change.allCases.filter { $0.kind == .consumable && run.changes.contains($0) }, id: \.self) {
          cell($0).id(Run.Option.sell($0))
        }
      }
    }
    .padding(.top, 8)
  }

  private func cell(_ change: Change) -> some View {
    let run = menu.run
    let isSelected = selected == .sell(change)
    let canSell = run.canChoose(.sell(change))
    return Button {
      menu.pick(.sell(change))
    } label: {
      HStack(alignment: .top, spacing: 6) {
        BadgeView(change: change, size: 22)
        VStack(alignment: .leading, spacing: 0) {
          Text(menu.selling == change ? "Sell?" : "\(change.title) \(run.level(change))").fontWeight(.semibold)
          Text(change.effect)
        }
        link(isShown: !isSelected && (selected.map { run.isLinked($0, to: change) } ?? false))
        Spacer(minLength: 0)
        if canSell { Text("+\(run.value(of: change))") }
      }
      .font(.callout)
      .padding(4)
      .foregroundStyle(isSelected ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
      .background(isSelected ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear))
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .focusable(false)
    .disabled(!canSell)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  /// Takes the same room when it is hidden, so that nothing moves.
  private func link(isShown: Bool) -> some View {
    Image(systemName: "link")
      .font(.caption.weight(.bold))
      .opacity(isShown ? 1 : 0)
      .accessibilityLabel("Works with the selected line")
      .accessibilityHidden(!isShown)
  }

  private func row(_ option: Run.Option, isSelected: Bool) -> some View {
    let run = menu.run
    let text = run.text(option)
    let price = run.price(option)
    let isLinked = !isSelected && (selected.map { run.isLinked($0, with: option) } ?? false)
    return Button {
      menu.pick(option)
    } label: {
      HStack(spacing: 10) {
        if case .buy(let change) = option {
          BadgeView(change: change, size: 26)
        } else if let symbol = text.symbol {
          Image(systemName: symbol).frame(width: 26)
        }
        VStack(alignment: .leading, spacing: 0) {
          Text(text.title).fontWeight(.semibold)
          if !text.effect.isEmpty { Text(text.effect).font(.callout) }
          if case .track(let index) = option {
            Text("Earns \(run.pay(for: run.plans[index])) nuts at the finish").font(.callout)
            if let choices = run.choices(on: run.plans[index]) { Text("Choices: \(choices)").font(.callout) }
          }
        }
        Spacer(minLength: 4)
        link(isShown: isLinked)
        // Only what costs something has a number here. A track is free, and says what it earns below its name.
        if price > 0 {
          Text(run.obstacle(option) ?? "\(price) nuts")
        }
      }
      .padding(.horizontal, 8)
      .padding(.vertical, 5)
      .frame(maxWidth: .infinity, alignment: .leading)
      .foregroundStyle(isSelected ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
      .background(isSelected ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear))
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
}

/// Leaves the keys to the game, also after a click.
final class MenuHost: NSHostingView<MenuView> {
  override var acceptsFirstResponder: Bool { false }
}

/// The same as `Badge`, for the menu.
private struct BadgeView: View {
  let change: Change
  let size: Double

  var body: some View {
    Canvas { context, _ in
      context.withCGContext { context in
        context.translateBy(x: 0, y: size)
        context.scaleBy(x: 1, y: -1)
        Badge.draw(change, size: size, in: context)
      }
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }
}

/// Draws the menu after four tracks, to be looked at without playing: `Sketch --menu out.png`.
@MainActor
func saveMenuPicture(_ path: String) throws {
  var run = Run(seed: 12)
  while run.number < 5, run.stage == .ready {
    run.choose(.go)
    var game = run.game()
    var pilot = Pilot(takingLeft: true)
    while !game.isStopped { game.advance(by: 1.0 / 120, input: pilot.input(for: game)) }
    run.end(game)
    if run.number < 4 { run.choose(.track(0)) } else { break }
  }
  let menu = Menu(run: run)
  let view = MenuView(menu: menu).frame(width: 430, height: 900).environment(\.colorScheme, .light)
  let renderer = ImageRenderer(content: view)
  renderer.scale = 2
  guard let image = renderer.nsImage?.tiffRepresentation,
    let data = NSBitmapImageRep(data: image)?.representation(using: .png, properties: [:])
  else { throw CocoaError(.fileWriteUnknown) }
  try data.write(to: URL(fileURLWithPath: path))
}

// The words are the ones in VOCABULARY.md.

extension Run {
  var title: String {
    switch stage {
    case .ready, .driving: isEndless ? "Track \(number)" : "Track \(number) of \(Self.tracks)"
    case .workshop: "Track \(number) finished"
    case .over: "Run over"
    case .won: "Run finished"
    }
  }

  var lines: [String] {
    let earned = pay.map { "\($0.reason.title) \($0.nuts)" }.joined(separator: ", ")
    switch stage {
    case .ready: return ["\(title(of: plan)). \(effect(of: plan))"]
    case .driving: return []
    case .workshop: return ["Nuts earned: \(earned)"]
    case .over: return [isEndless ? "The last part was lost on track \(number)" : "The last part was lost on track \(number) of \(Self.tracks)"]
    case .won: return ["Nuts earned: \(earned)", "All \(Self.tracks) tracks are finished"]
    }
  }

  /// What stands above the first track and the first thing in the workshop.
  func heading(before index: Int) -> String? {
    guard stage == .workshop else { return nil }
    if index == 0 { return "Next track" }
    return index == plans.count ? "Workshop, \(nuts) nuts" : nil
  }

  var ownedTitle: String { "On the car, \(modifiers.count) of \(Self.slots) slots" }

  /// Why something for sale cannot be bought.
  func obstacle(_ option: Option) -> String? {
    if case .buy(let change) = option, !hasRoom(for: change) { return "No free slot" }
    return price(option) > nuts ? "\(price(option)) nuts, too few" : nil
  }

  private func title(of plan: Plan) -> String {
    "\(plan.trait?.title ?? RoadType.road.title), \(plan.biome.title), \(weather(of: plan).title(in: plan.biome))"
  }
  private func effect(of plan: Plan) -> String {
    let weather = weather(of: plan)
    return ([plan.trait.effect, plan.biome.effect] + weather.effects).map { "\($0)." }.joined(separator: " ")
  }

  func text(_ option: Option) -> (title: String, effect: String, symbol: String?) {
    switch option {
    case .go: ("Drive", "", "flag.checkered")
    case .track(let index): (title(of: plans[index]), effect(of: plans[index]), plans[index].trait.symbol)
    case .buy(let change): ("\(change.title) \(nextLevel(change))", change.effect, nil)
    case .repair:
      ("Repair", "Puts back one part. \(parts) of 4 are left", "wrench.and.screwdriver.fill")
    case .newOffers: ("New offers", "", "arrow.clockwise")
    case .sell(let change): ("\(change.title) \(level(change))", change.effect, nil)
    case .newRun: ("New run", "", "arrow.clockwise")
    case .endless: ("Endless", "Goes on until no parts are left. Repairs cost more on each track", "infinity")
    }
  }
}

extension Run.Option {
  var isSale: Bool { if case .sell = self { true } else { false } }
}

extension Run.Pay.Reason {
  var title: String {
    switch self {
    case .finish: "Finish"
    case .noFall: "No falls"
    case .hard: "The hard way"
    case .hazards: "Hazards"
    case .bends: "Bends on the inside"
    case .boosts: "Boosts"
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

  var symbol: String {
    switch self {
    case nil: "road.lanes"
    case .easy: "arrow.up"
    case .bends: "arrow.turn.up.right"
    case .bumps: "stairs"
    case .long: "plus"
    case .short: "minus"
    case .loaded: "shippingbox.fill"
    case .lucky: "star.fill"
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
