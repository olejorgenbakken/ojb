import Driving
import SwiftUI
import World

/// Two or three tracks, each a picture of its place over the car. The pictures are drawn with the world, and here is what lies on
/// them: what a track gives and the wind on it. When one is chosen its place is all there is, with its name and its signs, and then
/// there are two buttons, back to all of them and on to the track, and nothing else is touched but the signs in the hand. Nothing says what
/// fits the car, and there is no way back to the workshop. `Crossing` says what a touch does, and `Outlook` how the world moves.
struct TracksView: View {
  let menu: Menu
  /// As it was when the page was made, and not `menu.run`. SwiftUI calls the closures of a sign or a track again when the run changes, also
  /// for one that is on its way out and before the page is made again, and then its place in the run can be gone.
  let run: Run
  @Environment(\.fit) private var fit
  @Environment(\.accessibilityReduceMotion) private var isStill
  /// What lies on the pictures is let down with them when the page comes.
  @State private var isHere = false
  @State private var lifted: Lifted?
  /// The sign that was just put up, and when.
  @State private var tapped: (sign: Int, at: Date)?

  /// A sign under the finger.
  private struct Lifted: Equatable {
    let sign: Int
    var at: CGPoint
  }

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

  private static let page = "tracks"
  private static let signSize = 54.0

  private var crossing: Crossing { menu.crossing }
  private var hand: [Crossing.Held] { crossing.hand(in: run) }
  /// The one that waits for a track, and so a post rises at each it can stand at.
  private var waiting: Int? { lifted?.sign ?? crossing.sign }

  var body: some View {
    GeometryReader { space in
      let page = Page(space, tracks: run.plans.count, scale: fit.scale)
      ZStack(alignment: .bottomTrailing) {
        ForEach(run.plans.indices, id: \.self) { index in track(index, on: page) }
        controls(page)
          .frame(maxWidth: fit.isWide ? CGFloat(max(360, min(page.size.width * 0.42, 600))) : .infinity)
          .comes(from: .bottom)
        if let lifted, hand.indices.contains(lifted.sign) {
          SignView(item: hand[lifted.sign].item, size: 64)
            .rotationEffect(.degrees(-5))
            // Over the finger, so that it is seen.
            .position(x: lifted.at.x, y: lifted.at.y - 24)
            .transition(.identity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
      }
      .frame(width: page.size.width, height: page.size.height)
      .coordinateSpace(.named(Self.page))
      .ignoresSafeArea()
    }
    .transformEnvironment(\.isAway) { if !isHere, !menu.isPicture { $0 = true } }
    .onAppear { withAnimation(isStill ? .easeOut(duration: 0.2) : .snappy(duration: 0.4, extraBounce: 0.05)) { isHere = true } }
    .textFont()
    .monospacedDigit()
    .animation(isStill ? .easeOut(duration: 0.2) : .smooth(duration: 0.3), value: crossing)
    .accessibilityAction(.escape) { menu.goBack() }
    .onChange(of: hand) { old, new in
      let put = new.indices.first { new[$0].at != nil && old.indices.contains($0) && old[$0].item == new[$0].item && old[$0].at != new[$0].at }
      if let put { tapped = (put, .now) }
    }
    .onChange(of: crossing.told) { _, told in
      guard let told else { return }
      AccessibilityNotification.Announcement([told.title, told.effect, crossing.words(in: run)].compactMap { $0 }.joined(separator: ". ")).post()
    }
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
    let (isOpen, isChoosing) = (crossing.track == index, crossing.track == nil)
    let isGone = !isOpen && !isChoosing
    let area = isOpen ? CGRect(origin: .zero, size: page.size) : page.areas[index]
    // They fall with their boards, the lowest first.
    let wait = 0.05 * Double(run.plans.indices.reversed().filter { $0 != crossing.track }.firstIndex(of: index) ?? 0)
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
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        posts(index, isOpen: isOpen, on: page).frame(width: area.width, height: area.height)
      }
      .offset(x: area.minX, y: area.minY)
      .animation(pace(0.34, after: 0, isBack: !isOpen, .snappy(duration: 0.34, extraBounce: 0.08)), value: isOpen)
      .offset(y: isGone && !isStill ? 0.8 * page.size.height : 0)
      .opacity(isGone && isStill ? 0 : 1)
      .animation(pace(0.4, after: wait, isBack: !isGone, falls), value: isGone)
      // Down behind the ledge.
      .mask(alignment: .top) { Rectangle().frame(height: isGone ? Double(Outlook.foot) * page.size.height : page.size.height) }
      // The signs too are only touched in the pictures.
      .allowsHitTesting(isChoosing)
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
    for part in run.weather(of: plan).parts where ![.clear, .windy].contains(part) {
      all.append(Fact(name: part.title(in: plan.biome), sign: SignView(weather: part, in: plan.biome, size: size)))
    }
    if let burden = plan.burden { all.append(Fact(name: burden.title, sign: SignView(burden: burden, size: size))) }
    for item in plan.notices.sorted(by: { $0.rawValue < $1.rawValue }) { all.append(Fact(name: item.title, sign: SignView(item: item, size: size))) }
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

  // MARK: The signs by the road

  /// An empty post where the sign that waits can stand, and those that stand there already.
  @ViewBuilder private func posts(_ index: Int, isOpen: Bool, on page: Page) -> some View {
    let standing = crossing.signs(at: index, in: run)
    let isFree = waiting.map { crossing.canPut($0, at: index, in: run) } ?? false
    let size = (isOpen ? 58 : 46) * fit.scale
    // Beside the road, over the car.
    let down = isOpen ? 0.51 : 0.62
    GeometryReader { space in
      let (wide, high) = (Double(space.size.width), Double(space.size.height))
      ForEach(Array(standing.enumerated()), id: \.element) { place, sign in
        Played(began: tapped?.sign == sign ? tapped?.at : nil, lasts: Moves.tapLasts) { time in
          let tap = Moves.tap(time)
          post(size) {
            // Still dashed, since it is not used before the player goes.
            SignView(item: hand[sign].item, size: size / fit.scale).padding(6).overlay { dashes }
          }
          // It swings about where it stands in the ground.
          .rotationEffect(.degrees(tap.degrees), anchor: UnitPoint(x: 0.5, y: 2.1))
          .offset(y: -tap.up * fit.scale)
          .hung(from: .bottom)
        }
        // It comes down by itself, and falls flat when it is taken away.
        .transition(.asymmetric(insertion: .identity, removal: AnyTransition(Away())))
        .contentShape(.rect)
        .onTapGesture { menu.touch(sign: sign) }
        .gesture(lift(sign, on: page))
        .position(x: wide * (0.87 - 0.17 * Double(place)), y: high * down)
        .accessibilityHidden(true)
      }
      if isFree, standing.count < 2 {
        post(size) { Color.deepWater.opacity(0.55).frame(width: size, height: size).clipShape(corners).overlay { dashes } }
          .hung(from: .bottom)
          .transition(AnyTransition(Away()))
          .position(x: wide * (0.87 - 0.17 * Double(standing.count)), y: high * down)
          .allowsHitTesting(false)
          .accessibilityHidden(true)
      }
    }
  }

  private func post(_ size: Double, @ViewBuilder _ board: () -> some View) -> some View {
    board().background(alignment: .top) {
      HStack(spacing: size * 0.46) { ForEach(0..<2, id: \.self) { _ in Rectangle().frame(width: 4 * fit.scale, height: size * 1.6) } }
        .foregroundStyle(Color(red: 0.64, green: 0.62, blue: 0.6))
        .padding(.top, size * 0.5)
        .frame(height: size, alignment: .top)
    }
  }

  private var dashes: some View {
    ZStack {
      corners.strokeBorder(Color.deepWater, lineWidth: 4.5)
      corners.inset(by: 1).strokeBorder(Color.paleStone, style: StrokeStyle(lineWidth: 2.5, dash: [6, 4]))
    }
  }

  private func lift(_ sign: Int, on page: Page) -> some Gesture {
    DragGesture(minimumDistance: 8, coordinateSpace: .named(Self.page))
      .onChanged { lifted = Lifted(sign: sign, at: $0.location) }
      .onEnded { end in
        lifted = nil
        // The hand is over a track itself, so it must go somewhere.
        guard abs(end.translation.width) + abs(end.translation.height) > 60 else { return }
        if let track = crossing.track ?? page.areas.firstIndex(where: { $0.contains(end.location) }) { menu.put(sign, at: track) }
      }
  }

  // MARK: The hand and the way on

  private func controls(_ page: Page) -> some View {
    let edges = page.edges
    return VStack(alignment: .leading, spacing: 12) {
      if let told = crossing.told {
        VStack(alignment: .leading, spacing: 2) {
          Text(told.title).displayFont(17)
          Text(told.effect).textFont(16, .callout)
        }
        .foregroundStyle(Color.deepWater)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.paleStone, in: corners)
        .comes(from: .bottom)
        .transition(AnyTransition(Away()))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
      } else if hand.count == Run.held, crossing.track == nil {
        Text("You can keep two signs").textFont(15, .subheadline).plate().comes(from: .leading).transition(AnyTransition(Away())).allowsHitTesting(false)
      }
      if !hand.isEmpty {
        HStack(spacing: 14) { ForEach(hand.indices, id: \.self) { held($0, on: page) } }.frame(minHeight: 60)
      }
      if let words = crossing.words(in: run) {
        HStack(spacing: 14) {
          // The only one is always chosen.
          if run.plans.count > 1 { back }
          go(words)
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

  private func held(_ index: Int, on page: Page) -> some View {
    let (one, size) = (hand[index], Self.signSize * fit.scale)
    let isWaiting = crossing.sign == index
    return Button { menu.touch(sign: index) } label: {
      if one.at != nil || lifted?.sign == index {
        corners.strokeBorder(Color.paleStone, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])).frame(width: size, height: size)
      } else {
        SignView(item: one.item, size: Self.signSize)
          .overlay { if isWaiting || crossing.focus == index { ring } }
          .rotationEffect(.degrees(index == 0 ? -6 : 5))
          .modifier(Face())
      }
    }
    .contentShape(.rect)
    .buttonStyle(Held())
    .focusable(false)
    .simultaneousGesture(lift(index, on: page))
    .accessibilityElement()
    .accessibilityLabel("\(one.item.title), sign for a track")
    .accessibilityValue(one.at.map { "Stands at \(run.plans[$0].biome.title)" } ?? "")
    .accessibilityHint(one.at == nil ? one.item.effect : "Takes the sign back")
    .accessibilityAddTraits(isWaiting ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { menu.touch(sign: index) }
    .accessibilitySortPriority(2)
  }

  private var ring: some View {
    ZStack {
      corners.inset(by: -5).stroke(Color.deepWater, lineWidth: 6)
      corners.inset(by: -5).stroke(Color.lichen, lineWidth: 3)
    }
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
    let isUse = if case .use = crossing.act(in: run) { true } else { false }
    return Button(action: menu.endPress) {
      Worded(words, symbol: isUse ? "signpost.right" : "flag.checkered")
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
