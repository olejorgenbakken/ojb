import Driving
import SwiftUI
import World

/// Two or three tracks, each a picture of its place over the car. The pictures are drawn with the world, and here is what lies on
/// them: what a track gives and the wind on it. When one is chosen its place is all there is, with its name and its signs, and then
/// there are two buttons, back to all of them and on to the track, and nothing else is touched. Nothing says what fits the car, and there is
/// no way back to the workshop. `Outlook` says how the world moves.
struct TracksView: View {
  let menu: Menu
  /// As it was when the page was made, and not `menu.run`. SwiftUI calls the closures of a track again when the run changes, also
  /// for one that is on its way out and before the page is made again, and then its place in the run can be gone.
  let run: Run
  @Environment(\.fit) private var fit
  @Environment(\.accessibilityReduceMotion) private var isStill
  /// What lies on the pictures is let down with them when the page comes.
  @State private var isHere = false

  /// All of the screen, and what of it has something over it.
  private struct Page {
    let size: CGSize
    let edges: EdgeInsets
    let areas: [CGRect]
    /// The same as the world is drawn on.
    let drawn: Outlook.Page

    init(_ space: GeometryProxy, tracks: Int, scale: Double) {
      let edges = space.safeAreaInsets
      let size = CGSize(width: space.size.width + edges.leading + edges.trailing, height: space.size.height + edges.top + edges.bottom)
      (self.edges, self.size) = (edges, size)
      drawn = Outlook.Page(
        size: [Float(size.width), Float(max(1, size.height))], top: Float(edges.top), leading: Float(edges.leading), trailing: Float(edges.trailing),
        scale: Float(scale))
      areas = drawn.areas(tracks).map { area in
        CGRect(
          x: Double(area.low.x) * size.width, y: Double(area.low.y) * size.height,
          width: Double(area.size.x) * size.width, height: Double(area.size.y) * size.height)
      }
    }
  }

  var body: some View {
    GeometryReader { space in
      let page = Page(space, tracks: run.plans.count, scale: fit.scale)
      ZStack(alignment: .bottomTrailing) {
        ForEach(run.plans.indices, id: \.self) { index in track(index, on: page) }
        controls(page)
          .frame(maxWidth: fit.isWide ? CGFloat(max(360, min(page.size.width * 0.42, 600))) : .infinity)
          .comes(from: .bottom)
      }
      .frame(width: page.size.width, height: page.size.height)
      .ignoresSafeArea()
    }
    .transformEnvironment(\.isAway) { if !isHere, !menu.isPicture { $0 = true } }
    .onAppear { withAnimation(isStill ? .easeOut(duration: 0.2) : .snappy(duration: 0.4, extraBounce: 0.05)) { isHere = true } }
    .textFont()
    .monospacedDigit()
    .animation(isStill ? .easeOut(duration: 0.2) : .smooth(duration: 0.3), value: menu.track)
    .accessibilityAction(.escape) { menu.goBack() }
  }

  // MARK: The time things take

  /// What moves for `seconds` when the world has opened for `after`. On the way back it is the other way around, and both can begin
  /// in the middle.
  private func pace(_ seconds: Double, after: Double, isBack: Bool, _ animation: Animation) -> Animation {
    if isStill { return .easeOut(duration: 0.2) }
    return animation.delay(max(0, isBack ? menu.opened - after - seconds : after - menu.opened))
  }

  /// What is only there when a track is chosen.
  private func shown(_ seconds: Double, after: Double) -> AnyTransition {
    .asymmetric(
      insertion: AnyTransition(Away()).animation(pace(seconds, after: after, isBack: false, .snappy(duration: seconds, extraBounce: 0.12))),
      removal: AnyTransition(Away()).animation(pace(seconds, after: after, isBack: true, .easeIn(duration: seconds))))
  }

  // MARK: The tracks

  private func track(_ index: Int, on page: Page) -> some View {
    let (isOpen, isChoosing) = (menu.track == index, menu.track == nil)
    let isGone = !isOpen && !isChoosing
    let area = isOpen ? CGRect(origin: .zero, size: page.size) : page.areas[index]
    // They fall with their boards, the lowest first.
    let wait = 0.05 * Double(run.plans.indices.reversed().filter { $0 != menu.track }.firstIndex(of: index) ?? 0)
    let falls = isGone ? Animation.timingCurve(0.33, 0, 0.67, 0.33, duration: 0.4) : .timingCurve(0.33, 0.67, 0.67, 1, duration: 0.4)
    return ZStack(alignment: .topLeading) {
      Button { menu.touch(track: index) } label: { Color.clear.contentShape(.rect) }
        .buttonStyle(.plain)
        .focusable(false)
        .frame(width: area.width, height: area.height)
        .offset(x: area.minX, y: area.minY)
        .allowsHitTesting(isChoosing)
        .accessibilityElement()
        .accessibilityLabel(label(index))
        .accessibilityValue(isOpen ? told(index) : "")
        .accessibilityAddTraits(isOpen ? .isHeader : .isButton)
        .accessibilityAction { menu.touch(track: index) }
        .accessibilityHidden(isGone)
        .accessibilitySortPriority(3)
      ZStack(alignment: .topLeading) {
        if isOpen {
          tells(index, on: page)
            .frame(width: area.width, height: Double(Outlook.foot) * page.size.height, alignment: .top)
            .comes(from: .top)
            .accessibilityHidden(true)
        }
      }
      .frame(width: area.width, height: area.height, alignment: .top)
      .offset(x: area.minX, y: area.minY)
      .animation(pace(0.34, after: 0, isBack: !isOpen, .snappy(duration: 0.34, extraBounce: 0.08)), value: isOpen)
      .offset(y: isGone && !isStill ? 0.8 * page.size.height : 0)
      .opacity(isGone && isStill ? 0 : 1)
      .animation(pace(0.4, after: wait, isBack: !isGone, falls), value: isGone)
      // Down behind the ledge.
      .mask(alignment: .top) { Rectangle().frame(height: isGone ? Double(Outlook.foot) * page.size.height : page.size.height) }
      .allowsHitTesting(false)
    }
    .frame(width: page.size.width, height: page.size.height, alignment: .topLeading)
  }

  /// What everybody else sees in the picture is said too.
  private func label(_ index: Int) -> String {
    let plan = run.plans[index]
    let wind = game(index).map { game -> String in
      let wind = game.strongestWind
      return abs(wind) < 0.5 ? "No wind" : "Wind to the \(wind < 0 ? "left" : "right"), \(Int(abs(wind).rounded())) metres a second"
    }
    return [plan.biome.title, game(index)?.track.daytime.title, "\(run.pay(for: plan)) nuts", wind].compactMap { $0 }.joined(separator: ", ")
  }

  private func game(_ index: Int) -> Game? { menu.games.indices.contains(index) ? menu.games[index] : nil }

  /// What else is on the page when it is chosen.
  private func told(_ index: Int) -> String {
    facts(index).map(\.name).joined(separator: ", ")
  }

  // MARK: What is said of the chosen one

  /// The world has the nut and the windsock at the top of the page, and this is beside and below them.
  private func tells(_ index: Int, on page: Page) -> some View {
    let inset = page.drawn.inset(index, of: run.plans.count, isOpen: true)
    // With the largest letters there can be more than there is room for over the car.
    return ViewThatFits(in: .vertical) {
      about(index)
      ScrollView { about(index) }.scrollIndicators(.hidden)
    }
    .padding(.top, Double(inset.top))
    .padding(.leading, Double(inset.leading))
    // What the sock needs, whichever way it blows.
    .padding(.trailing, Double(inset.trailing) + 50 * fit.scale)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func about(_ index: Int) -> some View {
    VStack(alignment: .leading, spacing: 14 * fit.scale) {
      Text(run.plans[index].biome.title)
        .displayFont(24, .title2)
        .card()
        .frame(minHeight: Double(Outlook.Page.nutHigh) * fit.scale)
        .hung(from: .top)
        .transition(shown(0.24, after: 0.1))
        .padding(.leading, (Double(Outlook.Page.nut) + 10) * fit.scale)
      conditions(index).comes(from: .leading).transition(shown(0.24, after: 0.16))
    }
  }

  // MARK: The conditions

  private struct Fact: Identifiable {
    let name: String
    let sign: SignView
    var id: String { name }
  }

  /// What each does is learned on the way. Wind is on the sock and the hour in the picture, so they have no sign, and neither
  /// has what is as usual.
  private func facts(_ index: Int) -> [Fact] {
    let (plan, size) = (run.plans[index], 34.0)
    var all: [Fact] = []
    if let trait = plan.trait { all.append(Fact(name: trait.title, sign: SignView(road: trait.roadType, size: size))) }
    for part in plan.weather.parts where ![.clear, .windy].contains(part) {
      all.append(Fact(name: part.title(in: plan.biome), sign: SignView(weather: part, in: plan.biome, size: size)))
    }
    return all
  }

  @ViewBuilder private func conditions(_ index: Int) -> some View {
    let facts = facts(index)
    if !facts.isEmpty {
      // Beside each other, or their names beside the signs where the letters are large.
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .bottom, spacing: 0) {
          ForEach(facts) { fact in
            VStack(spacing: 4) {
              fact.sign
              Text(fact.name).textFont(13, .footnote, isStrong: true)
            }
            .padding(5 * fit.scale)
            .frame(minWidth: 62 * fit.scale)
          }
        }
        VStack(alignment: .leading, spacing: 4) {
          ForEach(facts) { fact in
            HStack(spacing: 8) {
              fact.sign
              Text(fact.name).textFont(13, .footnote, isStrong: true)
            }
            .padding(5 * fit.scale)
          }
        }
      }
      .foregroundStyle(Color.deepWater)
      .padding(3 * fit.scale)
      .background(Color.paleStone, in: corners)
    }
  }

  // MARK: Back and on

  private func controls(_ page: Page) -> some View {
    let edges = page.edges
    return Group {
      if menu.track != nil {
        HStack(spacing: 14) {
          back
          go(run.goesTo)
        }
        .fixedSize(horizontal: false, vertical: true)
        .comes(from: .bottom)
        .transition(shown(0.26, after: 0.14))
      }
    }
    .padding(.leading, 18 + (fit.isWide ? 0 : edges.leading))
    .padding(.trailing, 16 + edges.trailing)
    .padding(.bottom, max(16, edges.bottom + 8))
  }

  /// As the way on from the workshop, and the other way.
  private var back: some View {
    Button(action: menu.leaveTrack) {
      Image(systemName: "arrow.left").textFont(20, .title2, isStrong: true)
        .frame(width: 64 * fit.scale)
        .frame(minHeight: 52 * fit.scale, maxHeight: .infinity)
        .modifier(Filled(isMain: false))
    }
    .buttonStyle(Held())
    .focusable(false)
    .accessibilityLabel("Back to all tracks")
  }

  private func go(_ words: String) -> some View {
    Button(action: menu.endPress) {
      Worded(words, symbol: "flag.checkered")
        .displayFont(17)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 52 * fit.scale)
        .modifier(Filled(isMain: true))
    }
    .buttonStyle(Held(began: menu.beginPress))
    .focusable(false)
    .accessibilityElement()
    .accessibilityLabel(words)
    .accessibilityAddTraits(.isButton)
    .accessibilityAction {
      menu.beginPress()
      menu.endPress()
    }
    .accessibilitySortPriority(1)
  }
}

extension View {
  /// Words on a pale sign.
  fileprivate func card() -> some View { modifier(Card()) }
}

private struct Card: ViewModifier {
  @Environment(\.fit) private var fit

  func body(content: Content) -> some View {
    content
      .foregroundStyle(Color.deepWater)
      .padding(.horizontal, 10 * fit.scale)
      .padding(.vertical, 5 * fit.scale)
      .background(Color.paleStone, in: corners)
  }
}
