import Driving
import Observation
import SwiftUI
import World

/// What is said while driving, the nut that counts, the thumbs that are missing, and what paid at the finish. The revs are only heard.
@MainActor @Observable
final class Top {
  /// In whole metres a second, to the right.
  private(set) var wind = 0
  private(set) var nuts = 0
  private(set) var collected = 0
  /// The revs, which VoiceOver says.
  private(set) var times = 1.0
  /// The thumbs the car waits for, the first times. Later the lamps at the back of the car say it alone.
  private(set) var missing = Hands.Missing()

  /// Seconds since the nuts began to be counted at the finish, and the game they are from.
  private(set) var paying: Double?
  @ObservationIgnored fileprivate var game: Game?

  @ObservationIgnored private var saidWait: String?
  @ObservationIgnored private var told = Told()

  /// `waitsFor` is only said.
  func show(_ game: Game, run: Run, waitsFor: String? = nil, missing: Hands.Missing = .init(), paying: Double? = nil) {
    let isDriving = run.stage == .driving
    self.game = paying == nil ? nil : game
    set(\.paying, paying)
    set(\.wind, Int(game.wind.rounded()))
    // A fall can take them, and the run knows of it when the track is over.
    set(\.nuts, run.nuts(in: game))

    set(\.collected, isDriving || run.stage == .ready ? run.collected(in: game) : 0)
    set(\.times, isDriving ? game.tally.times : 1)

    if isDriving {
      let words = told.follow(game)
      if !words.isEmpty { AccessibilityNotification.Announcement(words.joined(separator: ". ")).post() }
    } else {
      told = Told()
    }
    // VoiceOver cannot see the lamps, so it is said each time.
    if let waitsFor, waitsFor != saidWait { AccessibilityNotification.Announcement(waitsFor).post() }
    saidWait = waitsFor
    set(\.missing, missing)
  }

  /// Said and not shown. The end page shows what was achieved.
  func announce(_ achievement: Achievement) {
    AccessibilityNotification.Announcement("New achievement: \(achievement.title). \(achievement.fact.text)").post()
  }

  /// Writes only what is different, so that nothing is drawn again for no reason.
  private func set<Value: Equatable>(_ path: ReferenceWritableKeyPath<Top, Value>, _ value: Value) {
    if self[keyPath: path] != value { self[keyPath: path] = value }
  }
}

struct TopView: View {
  let top: Top
  var body: some View {
    GeometryReader { space in
      let fit = Fit(width: space.size.width, height: space.size.height)
      Group {
        wind
          .frame(width: space.size.width, height: space.size.height / 4)
        NutPlace { NutCounter(amount: top.nuts).modifier(NutLabel(top: top)) }
        MissingThumbs(missing: top.missing).ignoresSafeArea()
        paid(insets: space.safeAreaInsets).ignoresSafeArea()
      }
      .environment(\.fit, fit)
    }
    .allowsHitTesting(false)
  }

  /// Those that paid stand to the left of the nut that counts it.
  private func paid(insets: EdgeInsets) -> some View {
    GeometryReader { screen in
      if let time = top.paying, let game = top.game {
        let fit = Fit(width: screen.size.width, height: screen.size.height)
        let centre = Double(Stand.nut(in: [Float(screen.size.width), Float(screen.size.height)], trailing: Float(insets.trailing)))
        let beside = centre + NutCounter.wide / 2 * fit.scale + 8
        PaidView(game: game, time: time, width: screen.size.width - beside)
          .padding(.trailing, beside)
          .padding(.top, insets.top + 8)
          .frame(maxWidth: .infinity, alignment: .trailing)
      }
    }
  }

  /// Some of the jumps have a windsock beside them.
  private var wind: some View {
    Color.clear
      .accessibilityElement()
      .accessibilityLabel(Told.words(wind: top.wind))
  }
}

/// What VoiceOver says of the nut. It has its own view, so that only this is drawn again when the revs change.
private struct NutLabel: ViewModifier {
  let top: Top

  func body(content: Content) -> some View {
    content
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("\(top.nuts) nuts, \(top.collected) collected on this track, \(Told.words(revs: top.times).lowercased())")
  }
}

/// The thumbs that are to hold the screen, coming up from its lower edge. Each one goes when the real one is there.
private struct MissingThumbs: View {
  let missing: Hands.Missing
  @Environment(\.fit) private var fit

  var body: some View {
    HStack {
      if missing.left { thumb(isRight: false) }
      Spacer()
      if missing.right { thumb(isRight: true) }
    }
    .padding(.horizontal, 36 * fit.scale)
    .frame(maxHeight: .infinity, alignment: .bottom)
    .accessibilityHidden(true)
  }

  private func thumb(isRight: Bool) -> some View {
    let wide = 56 * fit.scale
    return Capsule()
      .fill(Color.deepWater)
      .overlay { Capsule().strokeBorder(Color.paleStone, lineWidth: 2.5) }
      .overlay(alignment: .top) {
        UnevenRoundedRectangle(topLeadingRadius: 15, bottomLeadingRadius: 8, bottomTrailingRadius: 8, topTrailingRadius: 15)
          .fill(Color.paleStone)
          .frame(width: wide * 0.58, height: wide * 0.62)
          .padding(.top, wide * 0.15)
      }
      .frame(width: wide, height: wide * 4)
      // It turns around its tip.
      .rotationEffect(.degrees(isRight ? -28 : 28), anchor: UnitPoint(x: 0.5, y: 0.12))
      .frame(height: wide * 2.6, alignment: .top)
  }
}
