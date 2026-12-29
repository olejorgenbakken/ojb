import AppKit
import Driving
import Observation
import SwiftUI
import World

/// What is shown when the player is not driving, and which line is selected.
@MainActor @Observable
final class Menu {
  private(set) var run: Run
  private(set) var isShown = true
  private(set) var selected = 0
  @ObservationIgnored var choose: (Run.Option) -> Void = { _ in }
  @ObservationIgnored private var shownAt = ContinuousClock.now

  init(run: Run) {
    self.run = run
    selected = run.stage == .workshop ? run.plans.count : 0
  }

  func show(_ run: Run) {
    let isNew = run.stage != self.run.stage || !isShown
    self.run = run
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
    selected = (selected + step + run.options.count) % run.options.count
  }

  /// Not at once, so that a touch meant for a jump does not choose anything.
  func chooseSelected() {
    guard isShown, ContinuousClock.now - shownAt > .milliseconds(400) else { return }
    choose(run.options[selected])
  }
}

struct MenuView: View {
  let menu: Menu

  var body: some View {
    if menu.isShown {
      let run = menu.run
      VStack(alignment: .leading, spacing: 8) {
        Text(run.title).font(.title2.weight(.semibold))
        ForEach(run.lines, id: \.self) { Text($0) }
        ForEach(Array(run.options.enumerated()), id: \.element) { index, option in
          if let heading = run.heading(before: index) {
            Text(heading).fontWeight(.semibold).padding(.top, 8)
          }
          row(option, isSelected: index == menu.selected)
        }
        if !run.changes.isEmpty { owned }
      }
      .monospacedDigit()
      .padding(16)
      .frame(maxWidth: 420, alignment: .leading)
      .background(.background)
    }
  }

  private var selected: Run.Option? {
    menu.run.options.indices.contains(menu.selected) ? menu.run.options[menu.selected] : nil
  }

  /// Everything on the car. What works with the selected line has a link.
  private var owned: some View {
    let run = menu.run
    return VStack(alignment: .leading, spacing: 8) {
      Text("On the car").fontWeight(.semibold)
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), alignment: .leading)], alignment: .leading, spacing: 6) {
        ForEach(Change.allCases.filter(run.changes.contains), id: \.self) { change in
          HStack(spacing: 6) {
            BadgeView(change: change, size: 22)
            Text("\(change.title) \(run.level(change))").font(.callout)
            link(isShown: selected.map { run.isLinked($0, to: change) } ?? false)
          }
          .help(change.effect)
        }
      }
    }
    .padding(.top, 8)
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
      menu.choose(option)
    } label: {
      HStack(spacing: 10) {
        if case .buy(let change) = option {
          BadgeView(change: change, size: 26)
        } else {
          Image(systemName: text.symbol).frame(width: 26)
        }
        VStack(alignment: .leading, spacing: 0) {
          Text(text.title).fontWeight(.semibold)
          if !text.effect.isEmpty { Text(text.effect).font(.callout) }
        }
        Spacer(minLength: 4)
        link(isShown: isLinked)
        if case .track(let index) = option {
          Text("+\(run.pay(for: run.plans[index])) nuts")
        } else if price > 0 {
          Text(run.canChoose(option) ? "\(price) nuts" : "\(price) nuts, too few")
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
    let look = Signs.Look(change)
    let shape = RoundedRectangle(cornerRadius: look == .consumable ? size / 2 : size * 0.14)
    Image(systemName: change.symbol)
      .font(.system(size: size * 0.46, weight: .medium))
      .foregroundStyle(Self.colour(look.ink))
      .frame(width: size, height: size)
      .background(Self.colour(look.board), in: shape)
      .overlay { shape.strokeBorder(Self.colour(look.ink), lineWidth: look == .loss ? 2 : 0) }
      .accessibilityHidden(true)
  }

  private static func colour(_ parts: SIMD3<Float>) -> Color {
    Color(red: Double(parts.x), green: Double(parts.y), blue: Double(parts.z))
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
  let view = MenuView(menu: menu).frame(width: 398).environment(\.colorScheme, .light)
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
    case .ready, .driving: "Track \(number) of \(Self.tracks)"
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
    case .over: return ["The storm took the last part on track \(number) of \(Self.tracks)"]
    case .won: return ["Nuts earned: \(earned)", "All \(Self.tracks) tracks are finished"]
    }
  }

  /// What stands above the first track and the first thing in the workshop.
  func heading(before index: Int) -> String? {
    guard stage == .workshop else { return nil }
    if index == 0 { return "Next track" }
    return index == plans.count ? "Workshop, \(nuts) nuts" : nil
  }

  private func title(of plan: Plan) -> String {
    "\(plan.trait?.title ?? RoadType.road.title), \(weather(of: plan).title)"
  }
  private func effect(of plan: Plan) -> String {
    "\(plan.trait.effect). \(weather(of: plan).effect)"
  }

  func text(_ option: Option) -> (title: String, effect: String, symbol: String) {
    switch option {
    case .go: ("Drive", "", "flag.checkered")
    case .track(let index): (title(of: plans[index]), effect(of: plans[index]), plans[index].trait.symbol)
    case .buy(let change): ("\(change.title) \(nextLevel(change))", change.effect, change.symbol)
    case .repair:
      ("Repair", "Puts back one part. \(parts) of 4 are left", "wrench.and.screwdriver.fill")
    case .newOffers: ("New offers", "", "arrow.clockwise")
    case .newRun: ("New run", "", "arrow.clockwise")
    }
  }
}

extension Run.Pay.Reason {
  var title: String {
    switch self {
    case .finish: "Finish"
    case .noFall: "No falls"
    case .bends: "Bends on the inside"
    case .escapes: "Escapes from the storm"
    case .boosts: "Boosts"
    }
  }
}

extension Trait? {
  var effect: String {
    switch self {
    case nil: "A little of everything"
    case .easy: "Wide platforms and short gaps"
    case .bends: "Bend after bend"
    case .steps: "Steps up and long drops"
    case .long: "Four choices on the way"
    case .short: "Two choices on the way"
    case .rush: "The storm is faster"
    case .loaded: "Every way gives or takes something"
    case .lucky: "Nothing common on the signs"
    }
  }

  var symbol: String {
    switch self {
    case nil: "road.lanes"
    case .easy: "arrow.up"
    case .bends: "arrow.turn.up.right"
    case .steps: "stairs"
    case .long: "plus"
    case .short: "minus"
    case .rush: "tornado"
    case .loaded: "shippingbox.fill"
    case .lucky: "star.fill"
    }
  }
}

extension Weather {
  var effect: String {
    switch self {
    case .clear: "Dry road and a long view"
    case .rain: "The road is slippery"
    case .dust: "Only the nearest road is seen"
    case .heat: "Jumps are longer"
    case .windy: "The wind pushes much harder"
    }
  }
}
