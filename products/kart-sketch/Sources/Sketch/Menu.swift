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

  init(run: Run) { self.run = run }

  func show(_ run: Run) {
    let isNew = run.stage != self.run.stage || !isShown
    self.run = run
    isShown = !run.options.isEmpty
    if isNew {
      selected = 0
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
      VStack(alignment: .leading, spacing: 12) {
        Text(run.title).font(.title2.weight(.semibold))
        ForEach(run.lines, id: \.self) { Text($0) }
        VStack(spacing: 4) {
          ForEach(Array(run.options.enumerated()), id: \.element) { index, option in
            row(option, isSelected: index == menu.selected)
          }
        }
      }
      .monospacedDigit()
      .padding(20)
      .frame(maxWidth: 420, alignment: .leading)
      .background(.background)
    }
  }

  private func row(_ option: Run.Option, isSelected: Bool) -> some View {
    let run = menu.run
    let text = run.text(option)
    let price = run.price(option)
    return Button {
      menu.choose(option)
    } label: {
      HStack(spacing: 12) {
        if case .buy(let change) = option {
          BadgeView(change: change)
        } else {
          Image(systemName: text.symbol).frame(width: 28)
        }
        VStack(alignment: .leading, spacing: 2) {
          Text(text.title).fontWeight(.semibold)
          if !text.effect.isEmpty { Text(text.effect).font(.callout) }
        }
        Spacer(minLength: 8)
        if case .track(let index) = option {
          Text("+\(run.plans[index].pay) nuts")
        } else if price > 0 {
          Text(run.canChoose(option) ? "\(price) nuts" : "\(price) nuts, too few")
        }
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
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

private struct BadgeView: NSViewRepresentable {
  let change: Change

  func makeNSView(context: Context) -> Badge { Badge(change, size: 28) }
  func updateNSView(_ view: Badge, context: Context) {}
  func sizeThatFits(_ proposal: ProposedViewSize, nsView: Badge, context: Context) -> CGSize? {
    CGSize(width: 28, height: 28)
  }
}

// The words are the ones in VOCABULARY.md.

extension Run {
  var title: String {
    switch stage {
    case .ready, .driving: "Track \(number) of \(Self.tracks)"
    case .tracks: "Track \(number) finished"
    case .workshop: "Workshop"
    case .over: "Run over"
    case .won: "Run finished"
    }
  }

  var lines: [String] {
    let earned = pay.map { "\($0.reason.title): \($0.nuts) nuts" }
    switch stage {
    case .ready: return ["\(plan.title). \(plan.effect)"]
    case .driving: return []
    case .tracks: return earned + ["\(nuts) nuts in all. Choose the next track"]
    case .workshop: return ["\(nuts) nuts. Next track: \(plan.title)"]
    case .over: return ["The storm took the last part on track \(number) of \(Self.tracks)"]
    case .won: return earned + ["All \(Self.tracks) tracks are finished"]
    }
  }

  func text(_ option: Option) -> (title: String, effect: String, symbol: String) {
    switch option {
    case .go: ("Drive", "", "flag.checkered")
    case .track(let index): (plans[index].title, plans[index].effect, plans[index].trait.symbol)
    case .buy(let change): ("\(change.title) \(nextLevel(change))", change.effect, change.symbol)
    case .repair:
      ("Repair", "Puts back one part. \(parts) of 4 are left", "wrench.and.screwdriver.fill")
    case .newOffers: ("New offers", "", "arrow.clockwise")
    case .leave: ("To the start", "", "arrow.right")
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
    }
  }
}

extension Plan {
  var title: String { "\(trait?.title ?? RoadType.road.title), \(weather.title)" }
  var effect: String { "\(trait.effect). \(weather.effect)" }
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
