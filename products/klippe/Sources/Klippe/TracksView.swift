import Driving
import SwiftUI
import World

/// Two or three tracks, each a picture of itself to the edges of the screen. Before one is chosen there is only what it gives and
/// the wind on it. The one that is chosen is larger, with its name and its signs, and then there is a way on. Nothing says
/// what fits the car, and there is no way back to the workshop. `Crossing` says what a touch does.
struct TracksView: View {
  let menu: Menu
  @Environment(\.fit) private var fit
  @Environment(\.accessibilityReduceMotion) private var isStill
  @Environment(\.dynamicTypeSize) private var letters
  @State private var frames: [Int: CGRect] = [:]
  /// How high the buttons at the bottom are, with the words over them.
  @State private var bar = 0.0
  @State private var lifted: Lifted?
  /// The sign that was just put up, and when.
  @State private var tapped: (sign: Int, at: Date)?

  /// A sign under the finger.
  private struct Lifted: Equatable {
    let sign: Int
    var at: CGPoint
  }

  private struct Edges {
    let top: Double, leading: Double, bottom: Double, trailing: Double
    init(_ edges: EdgeInsets) {
      (top, leading, bottom, trailing) = (Double(edges.top), Double(edges.leading), Double(edges.bottom), Double(edges.trailing))
    }
  }

  private static let page = "tracks"
  private static let signSize = 54.0

  private var run: Run { menu.run }
  private var crossing: Crossing { menu.crossing }
  private var hand: [Crossing.Held] { crossing.hand(in: run) }
  /// The one that waits for a track, and so a post rises at each it can stand at.
  private var waiting: Int? { lifted?.sign ?? crossing.sign }

  var body: some View {
    GeometryReader { space in
      let edges = Edges(space.safeAreaInsets)
      let (wide, high) = (Double(space.size.width) + edges.leading + edges.trailing, Double(space.size.height) + edges.top + edges.bottom)
      ZStack(alignment: .bottomTrailing) {
        // They are let down over the place, as a board is.
        tracks(wide, high, edges).comes(from: .top)
        controls(edges)
          .frame(maxWidth: fit.isWide ? CGFloat(max(360, min(wide * 0.42, 600))) : .infinity)
          .onGeometryChange(for: Double.self, of: { $0.size.height }) { bar = $0 }
          .comes(from: .bottom)
        if let lifted, hand.indices.contains(lifted.sign) {
          SignView(item: hand[lifted.sign].item, size: 64)
            .rotationEffect(.degrees(-5))
            // Over the finger, so that it is seen.
            .position(x: lifted.at.x, y: lifted.at.y - 24)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
      }
      .frame(width: wide, height: high)
      .coordinateSpace(.named(Self.page))
      .ignoresSafeArea()
    }
    .textFont()
    .monospacedDigit()
    .animation(isStill ? nil : .smooth(duration: 0.3), value: crossing)
    .onChange(of: hand) { old, new in
      let put = new.indices.first { new[$0].at != nil && old.indices.contains($0) && old[$0].item == new[$0].item && old[$0].at != new[$0].at }
      if let put { tapped = (put, .now) }
    }
    .onChange(of: crossing.told) { _, told in
      guard let told else { return }
      AccessibilityNotification.Announcement([told.title, told.effect, crossing.words(in: run)].compactMap { $0 }.joined(separator: ". ")).post()
    }
  }

  // MARK: The tracks

  private func tracks(_ wide: Double, _ high: Double, _ edges: Edges) -> some View {
    let lengths = lengths(in: fit.isWide ? wide : high, edges)
    let layout = fit.isWide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
    return layout {
      ForEach(run.plans.indices, id: \.self) { index in
        track(index, edges)
          .frame(width: fit.isWide ? lengths[index] : wide, height: fit.isWide ? high : lengths[index])
          .clipped()
          .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(Self.page)) }) { frames[index] = $0 }
      }
    }
  }

  /// The one that is chosen gets more. The first has the top of a phone over it, and the last has the buttons.
  private func lengths(in all: Double, _ edges: Edges) -> [Double] {
    let plans = run.plans.indices
    let weights = plans.map { $0 == crossing.track ? (fit.isWide ? 2.0 : 3) : 1 }
    let foot = crossing.track == nil ? edges.bottom : 70 * fit.scale
    let extra = plans.map { index -> Double in
      fit.isWide ? 0 : (index == 0 ? edges.top : 0) + (index == plans.upperBound - 1 ? foot : 0)
    }
    let share = (all - extra.reduce(0, +)) / weights.reduce(0, +)
    return plans.map { extra[$0] + share * weights[$0] }
  }

  private func track(_ index: Int, _ edges: Edges) -> some View {
    let isChosen = crossing.track == index
    let isPale = crossing.track != nil && !isChosen && lifted == nil
    let isLast = index == run.plans.count - 1
    return Button {
      menu.touch(track: index)
    } label: {
      ZStack {
        picture(index, isLarge: isChosen)
        if isPale { Color.deepWater.opacity(0.5) }
        VStack(alignment: .leading, spacing: 0) {
          HStack(alignment: .top, spacing: 0) {
            name(index, isChosen: isChosen, isPale: isPale)
            Spacer(minLength: 8)
            sock(index, isPale: isPale)
          }
          Spacer(minLength: 0)
          if isChosen { conditions(index).padding(.bottom, isLast ? bar : 0) }
        }
        .padding(.top, fit.isWide ? max(16 * fit.scale, edges.top) : (index == 0 ? edges.top : 0) + 14)
        .padding(.leading, 16 * fit.scale + (!fit.isWide || index == 0 ? edges.leading : 0))
        .padding(.trailing, 8 * fit.scale + (!fit.isWide || isLast ? edges.trailing : 0))
        .padding(.bottom, 14 * fit.scale)
      }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityElement()
    .accessibilityLabel(label(index))
    .accessibilityValue(isChosen ? facts(index).map(\.name).joined(separator: ", ") : "")
    .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { menu.touch(track: index) }
    .accessibilitySortPriority(3)
    .overlay { if !isPale { posts(index, top: fit.isWide || index > 0 ? 0 : edges.top, isChosen: isChosen) } }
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

  /// The sky is at the top, and is never cut.
  private func picture(_ index: Int, isLarge: Bool) -> some View {
    Color(white: 0.3).overlay(alignment: .top) {
      if menu.previews.indices.contains(index) {
        let preview = menu.previews[index]
        Image(decorative: isLarge ? preview.large : preview.image, scale: 2).resizable().scaledToFill()
      }
    }
  }

  private func name(_ index: Int, isChosen: Bool, isPale: Bool) -> some View {
    let plan = run.plans[index]
    let ink = menu.previews.indices.contains(index) ? menu.previews[index].ink : .light
    return VStack(alignment: .leading, spacing: 7) {
      if isChosen { Text(plan.biome.title).displayFont(24, .title2).fixedSize() }
      NutPill(words: "+\(run.pay(for: plan))").scaleEffect(isPale ? 0.85 : 1, anchor: .topLeading)
      if isChosen, let choices = run.choices(on: plan) { Text("Choices: \(choices)").textFont(16, .callout, isStrong: true) }
    }
    .foregroundStyle(ink == .light ? Color.paleStone : Color.deepWater)
  }

  /// It has room for the sock on the side it blows to.
  @ViewBuilder private func sock(_ index: Int, isPale: Bool) -> some View {
    if let wind = game(index)?.strongestWind {
      let size = isPale ? 34.0 : 56
      WindsockView(size: size * fit.scale) { wind } around: { EmptyView() }
        .padding(.trailing, wind > 0 ? size * fit.scale * (Windsock.reach - 0.5) : 0)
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
      .padding(.leading, -4)
    }
  }

  // MARK: The signs by the road

  /// An empty post where the sign that waits can stand, and those that stand there already.
  @ViewBuilder private func posts(_ index: Int, top: Double, isChosen: Bool) -> some View {
    let standing = crossing.signs(at: index, in: run)
    let isFree = waiting.map { crossing.canPut($0, at: index, in: run) } ?? false
    let size = (isChosen ? 58 : 46) * fit.scale
    GeometryReader { space in
      let (wide, high) = (Double(space.size.width), Double(space.size.height) - top)
      ForEach(Array(standing.enumerated()), id: \.element) { place, sign in
        Played(began: tapped?.sign == sign ? tapped?.at : nil, lasts: Moves.tapLasts) { time in
          let tap = Moves.tap(time)
          post(size, isChosen: isChosen) {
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
        .gesture(lift(sign))
        .position(x: wide * (0.7 + 0.17 * Double(place)), y: top + high * 0.62)
        .accessibilityHidden(true)
      }
      if isFree, standing.count < 2 {
        post(size, isChosen: isChosen) { Color.deepWater.opacity(0.55).frame(width: size, height: size).clipShape(corners).overlay { dashes } }
          .position(x: wide * (standing.isEmpty ? 0.75 : 0.87), y: top + high * 0.62)
          .allowsHitTesting(false)
          .accessibilityHidden(true)
      }
    }
  }

  private func post(_ size: Double, isChosen: Bool, @ViewBuilder _ board: () -> some View) -> some View {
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

  private func lift(_ sign: Int) -> some Gesture {
    DragGesture(minimumDistance: 8, coordinateSpace: .named(Self.page))
      .onChanged { lifted = Lifted(sign: sign, at: $0.location) }
      .onEnded { end in
        lifted = nil
        // The hand is over a track itself, so it must go somewhere.
        guard abs(end.translation.width) + abs(end.translation.height) > 60 else { return }
        if let track = frames.first(where: { $0.value.contains(end.location) })?.key { menu.put(sign, at: track) }
      }
  }

  // MARK: The hand and the way on

  private func controls(_ edges: Edges) -> some View {
    VStack(alignment: .leading, spacing: 12) {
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
        .allowsHitTesting(false)
        .accessibilityHidden(true)
      } else if hand.count == Run.held, crossing.track == nil {
        Text("Room for two").textFont(15, .subheadline).plate().allowsHitTesting(false)
      }
      if crossing.track != nil || !hand.isEmpty {
        HStack(spacing: 14) {
          ForEach(hand.indices, id: \.self) { held($0) }
          if let words = crossing.words(in: run) { go(words) } else { Spacer(minLength: 0) }
        }
        .frame(minHeight: 60)
      }
    }
    .padding(.leading, 18 + (fit.isWide ? 0 : edges.leading))
    .padding(.trailing, 16 + edges.trailing)
    .padding(.bottom, max(16, edges.bottom + 8))
  }

  private func held(_ index: Int) -> some View {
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
    .simultaneousGesture(lift(index))
    .accessibilityElement()
    .accessibilityLabel("\(one.item.title), sign for a track")
    .accessibilityValue(one.at.map { "Stands at \(run.plans[$0].biome.title)" } ?? "")
    .accessibilityHint(one.at == nil ? one.item.effect : "Takes it back")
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
