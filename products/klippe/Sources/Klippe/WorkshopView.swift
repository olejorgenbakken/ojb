import Driving
import SwiftUI
import World

/// The car stands in the place it has come to, on a stone, with the signs of what is on it around it. A touch above only shows
/// what a thing is. The two buttons at the bottom are what does something, with one touch each. `Counter` says what they do.
struct WorkshopView: View {
  let menu: Menu
  @Environment(\.fit) private var fit
  @Environment(\.accessibilityReduceMotion) private var isStill
  @Environment(\.dynamicTypeSize) private var letters
  @Environment(\.page) private var page
  @AccessibilityFocusState private var isAtNuts: Bool
  /// Where each thing for sale is, so that what is bought can go from there to the car.
  @State private var offered: [Good: CGRect] = [:]
  @State private var moving: Move?
  /// What just got a level, and when.
  @State private var risen: (change: Change, at: Date)?
  /// What is lost to Weld, on its way into the other.
  @State private var melting: Melting?
  /// When the finger came down on an offer.
  @State private var touched = Date.distantPast

  private struct Move: Equatable {
    let change: Change
    let from: CGRect
    var isThere = false
  }

  private struct Melting {
    let lost: Change
    let level: Int
    let from: SIMD2<Float>
    let into: Change
    let at = Date.now
  }

  private var run: Run { menu.run }
  private var words: Counter.Words? { menu.counter.words(in: run) }
  /// The words need all of the room above, and are there in place of the car.
  private var isCovered: Bool { letters.isAccessibilitySize && words != nil && menu.counter.open(in: run).isEmpty }
  private var paint: AnyShapeStyle { fit.isWide ? AnyShapeStyle(.words) : AnyShapeStyle(Color.paleStone) }

  var body: some View {
    Group {
      if fit.isWide {
        HStack(spacing: 0) {
          car
          VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            heading
            shelf.padding(.top, 12)
            Spacer(minLength: 8)
            nuts.frame(maxWidth: .infinity, alignment: .trailing).padding(.bottom, Double(Stand.overBar))
            bar
          }
          .padding(16)
          .frame(width: 340 * fit.scale)
          .comes(from: .trailing)
          // The hole for the nut is where that is, also while the rest comes in.
          .background { haze.comes(from: .trailing).modifier(NutHole(menu: menu)) }
        }
      } else {
        VStack(spacing: 0) {
          car
          VStack(alignment: .leading, spacing: 0) {
            heading
            shelf.padding(.top, 28).padding(.bottom, 20)
            bar
          }
          .padding(.horizontal, 16)
          .padding(.top, 32)
          .padding(.bottom, 14)
          .frame(maxWidth: 640 * fit.scale)
          .onGeometryChange(for: Double.self, of: { $0.frame(in: .global).minY }) { menu.edge = $0 }
          .comes(from: .bottom)
          // The nut stands on the edge of the stone, right over all of this. It comes by itself, since the page only goes as far down as it is
          // high, and this would be left at the bottom of the screen.
          .overlay(alignment: .topTrailing) { nuts.padding(.trailing, 16).comes(from: .bottom).alignmentGuide(.top) { $0[.bottom] } }
        }
      }
    }
    .overlay { signs }
    .overlay(alignment: fit.isWide && fit.scale == 1 ? .topLeading : .topTrailing) { settings.comes(from: .top) }
    .overlayPreferenceValue(RingPlace.self) { place in
      GeometryReader { space in SlidingRing(place: place.map { space[$0] }, menu: menu) }
    }
    .overlay { movingSign }
    .overlay { meltingSign }
    .textFont()
    .monospacedDigit()
    .accessibilityElement(children: .contain)
    .onChange(of: run) { old, new in
      guard old.stage == .workshop, new.stage == .workshop else { return }
      // What is there already gets its level where it is.
      if let change = new.owned.first(where: { new.level($0) > old.level($0) }) {
        melting = nil
        if old.level(change) == 0 {
          move(change)
        } else if old.tool == .weld, new.tool == nil {
          melt(into: change, from: old)
        } else if old.tool == new.tool {
          risen = (change, .now)
        }
      }
      tell(from: old, to: new)
    }
    .onChange(of: menu.counter) { tellChosen() }
  }

  // MARK: The car

  /// Where nothing else is. It can be turned there, which a picture cannot show.
  private var car: some View {
    ZStack {
      if menu.isPicture { Color.clear } else { TurningArea(menu: menu) }
      if isCovered, let words {
        ScrollView { said(words).frame(maxWidth: .infinity, alignment: .leading).padding(16).padding(.top, 44) }
          .foregroundStyle(Color.paleStone)
          .background { Color.deepWater.modifier(NutHole(menu: menu)) }
      }
    }
    .overlay(alignment: .bottom) {
      // The words have no room below at the largest text sizes, and the car is needed for this.
      if letters.isAccessibilitySize, !menu.counter.open(in: run).isEmpty, let note = words?.note { Text(note).plate().padding(8) }
    }
    .frame(maxWidth: .infinity, minHeight: 60, maxHeight: .infinity)
    .overlay {
      Color.clear
        .padding(EdgeInsets(top: fit.isWide ? 0 : 44, leading: fit.isWide && fit.scale == 1 ? 48 : 0, bottom: fit.isWide ? 12 : -8, trailing: 0))
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { menu.room = $0 }
        .allowsHitTesting(false)
    }
    .accessibilityElement()
    .accessibilityLabel("\(run.model.title), \(run.parts) of \(run.mostParts) parts left")
    .accessibilityHint("Swipe up or down to turn it")
    .accessibilityAdjustableAction { menu.orbit.turn(by: $0 == .increment ? .pi / 4 : -.pi / 4) }
    .accessibilityAction(named: "As it was") { menu.orbit.reset() }
    .accessibilitySortPriority(3)
  }

  private var signs: some View {
    GeometryReader { space in
      let away = space.frame(in: .global).origin
      ForEach(isCovered ? [] : menu.around?.signs ?? [], id: \.change) { sign in
        let mark = menu.counter.mark(sign.change, in: run)
        let at = CGPoint(x: CGFloat(sign.at.x) - away.x, y: CGFloat(sign.at.y) - away.y)
        // Drawn out from its part, and the sign turns down at the end of it.
        Line(from: CGPoint(x: CGFloat(sign.part.x) - away.x, y: CGFloat(sign.part.y) - away.y), to: at, isSeen: sign.isSeen)
          .opacity(mark == .pale ? 0.4 : 1)
          .transition(Away())
        button(sign.change, mark)
          .hung(from: sign.at.y < sign.part.y ? .bottom : .top)
          .position(at)
          // Its place is empty until the sign from the shop is there.
          .opacity(moving?.change == sign.change ? 0 : 1)
          .accessibilitySortPriority(4 - Double(sign.at.x) / 10000 + (sign.isUnder ? 0 : 0.5))
          // It goes into the other, and is not also seen where it was.
          .transition(mark == .struck && menu.counter.isWelding ? .identity : AnyTransition(Away()))
      }
    }
    .animation(isStill ? .easeOut(duration: 0.2) : .snappy(duration: 0.24, extraBounce: 0.12), value: menu.around)
  }

  private func button(_ change: Change, _ mark: Counter.Mark) -> some View {
    let level = menu.counter.level(of: change, in: run)
    let rarity = change.rarity(at: level)
    return Button { menu.touch(.owned(change)) } label: {
      OwnedSign(
        side: OwnedSign.Side(change: change, level: level, coming: menu.counter.coming(change, in: run)),
        size: Double(menu.around?.size ?? 48) / fit.scale, isHit: melting?.into == change,
        risen: risen?.change == change ? risen?.at : nil
      )
      .modifier(Marked(mark: mark, isFocused: menu.counter.focus == change))
        .opacity(mark == .pale ? 0.4 : 1)
        .modifier(Face())
    }
    .buttonStyle(Held())
    .focusable(false)
    .accessibilityElement()
    .accessibilityLabel("\(change.title), \(rarity.title), level \(level)")
    .accessibilityHint(mark == .open ? words?.note ?? "" : "")
    .accessibilityAddTraits(mark == .ring || mark == .struck ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { menu.touch(.owned(change)) }
  }

  // MARK: What it is

  /// The same room whatever is chosen, so that nothing moves.
  private var heading: some View {
    // One line each at the usual size. Larger letters get two.
    let isLarge = letters > .large
    return VStack(alignment: .leading, spacing: 6) {
      if !letters.isAccessibilitySize {
        ZStack(alignment: .topLeading) {
          VStack(alignment: .leading, spacing: 3) {
            Text(" ").displayFont(20, .title3)
            Text(" ").textFont(16, .callout).lineLimit(isLarge ? 2 : 1, reservesSpace: true)
            Text(" ").textFont(15, .subheadline, isStrong: true).lineLimit(isLarge ? 2 : 1, reservesSpace: true)
          }
          .hidden()
          if let words { said(words) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .foregroundStyle(paint)
    .accessibilitySortPriority(5)
  }

  private func said(_ words: Counter.Words) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      ViewThatFits(in: .horizontal) {
        HStack(alignment: .firstTextBaseline, spacing: 8) { name(words) }
        VStack(alignment: .leading, spacing: 0) { name(words) }
      }
      Text(words.effect).textFont(16, .callout)
      Text(words.note).textFont(15, .subheadline, isStrong: true)
    }
    .fixedSize(horizontal: false, vertical: true)
    .accessibilityElement(children: .combine)
  }

  @ViewBuilder private func name(_ words: Counter.Words) -> some View {
    Text(words.title).displayFont(20, .title3)
    if let kind = words.kind { Text(kind).textFont(15, .subheadline, isStrong: true) }
  }

  /// How much further in the nut is than the margin of the page. It is right below the thread, which on some screens needs more room at the
  /// edge than the page does.
  private var nutInset: Double {
    let place = Stand.nut(in: SIMD2(Float(page.width), Float(page.height)), trailing: Float(menu.trailing))
    let outside = menu.trailing + (fit.isWide ? 0 : max(0, page.width - 640 * fit.scale) / 2)
    return max(0, Double(place) - outside - Double(Stand.margin) - Double(Stand.nut) / 2 * fit.scale)
  }

  private var nuts: some View {
    NutSum(menu: menu)
      .padding(.trailing, nutInset)
      .accessibilityElement()
      .accessibilityLabel("\(run.nuts) nuts. \(run.earned)")
      .accessibilitySortPriority(7)
      .accessibilityFocused($isAtNuts)
  }

  // MARK: What is for sale

  /// What is sold leaves its place empty, so that nothing moves.
  private var shelf: some View {
    HStack(alignment: .top, spacing: 8) {
      ForEach(run.goods.indices, id: \.self) { index in
        ZStack {
          if let good = run.goods[index] { offer(good, at: index) } else { Color.clear.frame(height: 1) }
        }
        .frame(maxWidth: .infinity)
      }
    }
    // Room for the sign and its price, also when all is sold.
    .frame(minHeight: 116 * fit.scale, alignment: .top)
    .accessibilitySortPriority(6)
  }

  private func offer(_ good: Good, at index: Int) -> some View {
    let price = run.price(of: good)
    let isChosen = menu.counter.thing == .good(good)
    return Button {
      // A finger that came down while the old one was seen meant that one.
      if isStill || (menu.renewed?.seconds(index, at: touched) ?? .infinity) >= Moves.offerSeen { menu.touch(.good(good)) }
    } label: {
      Played(began: menu.renewed?.at, lasts: Moves.offerLasts + Moves.offersApart * Double(index)) { time in
        let turn = Moves.offer(time - Moves.offersApart * Double(index))
        let (from, one) = turn.isNew ? (run, good) : (menu.renewed?.run ?? run, menu.renewed?.run.goods[index] ?? good)
        let cost = from.price(of: one)
        VStack(spacing: 8) {
          GoodSign(good: one, run: from, light: turn.light).modifier(Marked(mark: isChosen && turn.isNew ? .ring : .none))
          PriceView(nuts: cost.nuts, isLeast: cost.isLeast).modifier(PricePlate(isPayable: cost.nuts <= run.nuts))
        }
        .rotation3DEffect(.degrees(turn.degrees), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
      }
      .modifier(Face())
      .background(alignment: .top) {
        // Where the sign is, also while it turns.
        Color.clear.frame(width: GoodSign.size * fit.scale, height: GoodSign.size * fit.scale)
          .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { offered[good] = $0 }
      }
      .contentShape(.rect)
    }
    .buttonStyle(Held { touched = .now })
    .focusable(false)
    // On a wide screen they stand on the stone, as signs do.
    .background(alignment: .top) { if fit.isWide { posts } }
    .accessibilityElement()
    .accessibilityLabel(label(good, price.nuts, isLeast: price.isLeast))
    .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { menu.touch(.good(good)) }
  }

  private func label(_ good: Good, _ price: Int, isLeast: Bool) -> String {
    let what = switch good {
    case .change(let change): "\(change.title), \(run.rarity(of: change).title), level \(run.nextLevel(change))"
    case .tool(let item): "\(item.title), tool"
    case .car(let model): "\(model.title), another car"
    }
    return "\(what), \(price == 0 ? "free" : "\(isLeast ? "from " : "")\(price) nuts")"
  }

  private var posts: some View {
    HStack(spacing: 26 * fit.scale) { ForEach(0..<2, id: \.self) { _ in Rectangle().frame(width: 4 * fit.scale, height: 1200) } }
      .foregroundStyle(Color(red: 0.62, green: 0.6, blue: 0.62))
      .padding(.top, 40 * fit.scale)
      .frame(height: 100, alignment: .top)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }

  /// So that words can be read on any place, and nothing is a box.
  private var haze: some View {
    Rectangle().fill(.page).opacity(0.86)
      .mask { LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.12)], startPoint: .leading, endPoint: .trailing) }
      .padding(.leading, -40)
      // Down to the stone, which is dark by itself.
      .frame(maxHeight: .infinity)
      .mask(alignment: .top) { Rectangle().frame(height: max(0, menu.edge)).ignoresSafeArea() }
      .ignoresSafeArea()
      .allowsHitTesting(false)
  }

  // MARK: The two buttons

  private var bar: some View {
    let deal = menu.deal
    let isBuying = deal.kind == .buy && deal.option != nil
    return HStack(spacing: 8) {
      DealButton(menu: menu, deal: deal, obstacle: words?.note)
        // Its place is empty while it rests, except after new offers, when only the price changes.
        .comes(from: .bottom)
        .transformEnvironment(\.isAway) { if menu.isEmptied { $0 = true } }
        .animation(menu.isEmptied ? nil : .snappy(duration: 0.24, extraBounce: 0.12), value: menu.isEmptied)
        .accessibilitySortPriority(2)
      // It never moves, and always goes on.
      Button { menu.choose(.tracks) } label: {
        Image(systemName: "arrow.right").textFont(20, .title2, isStrong: true)
          .frame(width: 64 * fit.scale)
          .frame(minHeight: 52 * fit.scale, maxHeight: .infinity)
          .modifier(Filled(isMain: !isBuying))
          .overlay { if menu.isOnward { corners.strokeBorder(Color.deepWater, lineWidth: 4) } }
      }
      .buttonStyle(Held())
      .focusable(false)
      .accessibilityLabel("On to the tracks")
      .accessibilitySortPriority(1)
    }
    .fixedSize(horizontal: false, vertical: true)
    .onGeometryChange(for: Double.self, of: { $0.frame(in: .global).minY }) { if fit.isWide { menu.edge = $0 - Double(Stand.overBar) } }
  }

  private var settings: some View {
    Button(action: menu.showSettings) {
      Image(systemName: "gearshape.fill")
        .font(.system(size: 17))
        .foregroundStyle(Color.paleStone)
        .frame(width: 34, height: 34)
        .background(Color.deepWater, in: .circle)
        .overlay { Circle().strokeBorder(Color.paleStone, lineWidth: 1.5) }
        .modifier(Face())
        .frame(width: 44, height: 44)
        .contentShape(.rect)
    }
    .buttonStyle(Held())
    .focusable(false)
    .padding(.horizontal, 8)
    .accessibilityLabel("Settings")
    .accessibilitySortPriority(0)
  }

  // MARK: What is bought

  /// The sign goes from the shop to its place by the car, while the part comes to the car.
  private func move(_ change: Change) {
    guard !isStill, let from = offered[.change(change)] else { return }
    moving = Move(change: change, from: from)
    Task {
      // The signs know where it is to be when the next picture is drawn.
      try? await Task.sleep(for: .milliseconds(50))
      guard moving?.change == change else { return }
      withAnimation(.smooth(duration: 0.5)) {
        moving?.isThere = true
      } completion: {
        if moving?.change == change { moving = nil }
      }
    }
  }

  @ViewBuilder private var movingSign: some View {
    if let moving, let around = menu.around {
      GeometryReader { space in
        let away = space.frame(in: .global).origin
        let goal = around.signs.first { $0.change == moving.change }?.at ?? [Float(moving.from.midX), Float(moving.from.midY)]
        let at = moving.isThere ? CGPoint(x: CGFloat(goal.x), y: CGFloat(goal.y)) : CGPoint(x: moving.from.midX, y: moving.from.midY)
        let size = GoodSign.size * fit.scale
        SignView(change: moving.change, level: run.level(moving.change), size: GoodSign.size)
          .scaleEffect(moving.isThere ? Double(around.size) / size : 1)
          .position(x: at.x - away.x, y: at.y - away.y)
      }
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }

  /// Only when it is known where it was.
  private func melt(into change: Change, from old: Run) {
    guard !isStill, let lost = old.owned.first(where: { run.level($0) == 0 }), let sign = menu.around?.signs.first(where: { $0.change == lost })
    else { return }
    melting = Melting(lost: lost, level: old.level(lost), from: sign.at, into: change)
  }

  @ViewBuilder private var meltingSign: some View {
    if let melting, let around = menu.around, let goal = around.signs.first(where: { $0.change == melting.into })?.at {
      GeometryReader { space in
        let away = space.frame(in: .global).origin
        Played(began: melting.at, lasts: Moves.weldHits) { time in
          let way = Moves.weld(time)
          let at = melting.from + (goal - melting.from) * Float(way.share)
          SignView(change: melting.lost, level: melting.level, size: Double(around.size) / fit.scale)
            .rotationEffect(.degrees(Marked.tipped))
            .position(x: Double(at.x) - away.x, y: Double(at.y) - away.y - way.up)
            .opacity(time < Moves.weldHits ? 1 : 0)
        }
      }
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }

  // MARK: What is said

  private func tell(from old: Run, to new: Run) {
    // Away from the button, which means something else now.
    isAtNuts = true
    let come = new.owned.filter { !old.changes.contains($0) }.map { "\($0.title) is on the car" }
    let gone = old.owned.filter { !new.changes.contains($0) }.map { "\($0.title) is off the car" }
    let risen = new.owned.filter { old.changes.contains($0) && new.level($0) > old.level($0) }.map { "\($0.title) is at level \(new.level($0))" }
    let car = new.model == old.model ? [] : ["The car is \(new.model.title)"]
    AccessibilityNotification.Announcement((come + risen + gone + car + ["\(new.nuts) nuts"]).joined(separator: ". ")).post()
  }

  private func tellChosen() {
    guard let words else { return }
    AccessibilityNotification.Announcement([words.effect, words.note, menu.deal.words].filter { !$0.isEmpty }.joined(separator: ". ")).post()
  }
}

/// One thing for sale, as large as the finger that points at it.
private struct GoodSign: View {
  static let size = 80.0
  let good: Good
  let run: Run
  /// How far a light has come over it, from 0 to 1. Only metal has one, which is how rare it is.
  var light: Double?
  @Environment(\.fit) private var fit

  private var isMetal: Bool { if case .change(let change) = good { Alloy(change, level: run.nextLevel(change)) != nil } else { false } }

  var body: some View {
    sign.overlay {
      if let light, isMetal {
        let wide = Self.size * fit.scale
        LinearGradient(colors: [.clear, Color.paleStone.opacity(0.7), .clear], startPoint: .leading, endPoint: .trailing)
          .frame(width: wide * 0.4, height: wide * 1.5)
          .rotationEffect(.degrees(20))
          .offset(x: wide * (1.8 * light - 0.9))
          .frame(width: wide, height: wide)
          .clipShape(corners)
          .allowsHitTesting(false)
      }
    }
  }

  @ViewBuilder private var sign: some View {
    switch good {
    case .change(let change): SignView(change: change, level: run.nextLevel(change), size: Self.size)
    case .tool(let item): SignView(item: item, size: Self.size)
    case .car:
      let look = Signs.Look.service
      Image(systemName: "car.side.fill")
        .font(.system(size: 34 * fit.scale))
        .foregroundStyle(Color(linear: look.ink))
        .frame(width: Self.size * fit.scale, height: Self.size * fit.scale)
        .background(Color(linear: look.board), in: corners)
        .overlay { corners.strokeBorder(Color(linear: look.edge), lineWidth: 4 * fit.scale) }
    }
  }
}

/// From a part to its sign, with a paler edge, so that it is seen on all of the car.
private struct Line: View {
  let from: CGPoint
  let to: CGPoint
  /// The part is not behind another.
  let isSeen: Bool
  @Environment(\.isAway) private var isAway
  @Environment(\.accessibilityReduceMotion) private var isStill

  var body: some View {
    let path = SwiftUI.Path { path in
      path.move(to: from)
      path.addLine(to: to)
    }
    .trim(from: 0, to: isAway && !isStill ? 0 : 1)
    ZStack {
      path.stroke(Color.paleStone, lineWidth: 3)
      if isSeen { dot.overlay { Circle().stroke(Color.paleStone, lineWidth: 2) }.position(from) }
      path.stroke(Color.deepWater, lineWidth: 1.4)
      if isSeen { dot.position(from) }
    }
    .opacity(isStill && isAway ? 0 : 1)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private var dot: some View {
    Circle().fill(Color.deepWater).frame(width: 6, height: 6).scaleEffect(isAway && !isStill ? 0 : 1)
  }
}

/// The sign of a part. It turns around when it gets a level, and to what a tool will make of it, which is pale with a dashed edge until
/// it is paid. Taken back it turns as fast again.
private struct OwnedSign: View {
  struct Side: Equatable {
    let change: Change
    let level: Int
    var coming: Counter.Coming?
  }

  let side: Side
  let size: Double
  /// Another one is on its way into it.
  let isHit: Bool
  /// When it was bought again.
  let risen: Date?
  /// What is on the back.
  @State private var before: (side: Side, at: Date)?

  /// What was shown before is only paid for, so it does not turn.
  private var isPaid: Bool { before.map { $0.side.coming == .higher && side.coming == nil && side.level == $0.side.level } ?? false }
  private var isTakenBack: Bool { before?.side.coming != nil && side.coming == nil }

  var body: some View {
    Played(began: before?.at, lasts: Moves.weldLasts) { time in
      if isPaid {
        // It is not there before the other has gone into it. A copy has nothing to wait for.
        let now = isHit ? time : time + Moves.weldHits
        drawn(now < Moves.weldHits ? before?.side ?? side : side).scaleEffect(Moves.hit(now))
      } else {
        let turn = Moves.offer(isTakenBack ? 2 * time : time)
        drawn(turn.isNew ? side : before?.side ?? side)
          .rotation3DEffect(.degrees(turn.degrees), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
      }
    }
    .onChange(of: side) { old, new in if old.coming != nil || new.coming != nil { before = (old, .now) } }
    .onChange(of: risen) { if risen != nil { before = (Side(change: side.change, level: max(1, side.level - 1)), .now) } }
  }

  @ViewBuilder private func drawn(_ side: Side) -> some View {
    switch side.coming {
    case nil: SignView(change: side.change, level: side.level, size: size)
    case .higher: SignView(change: side.change, level: side.level, size: size).opacity(0.42).overlay { Dashes() }
    case .another(let rarity): Unknown(rarity: rarity, size: size)
    }
  }
}

/// What is not there yet.
private struct Dashes: View {
  var body: some View {
    corners.strokeBorder(Color.deepWater, lineWidth: 4)
    corners.inset(by: 1).strokeBorder(Color.paleStone, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
  }
}

/// Swap gives something of the next metal, and what it is, is not known before it is paid.
private struct Unknown: View {
  let rarity: Change.Rarity
  let size: Double
  @Environment(\.fit) private var fit

  var body: some View {
    Text("?")
      .font(.display(size * fit.scale * 0.56, nil))
      .foregroundStyle(Color.deepWater)
      .frame(width: size * fit.scale, height: size * fit.scale)
      .background(Alloy(rawValue: rarity.rawValue).map { Color(linear: $0.colour) } ?? .paleStone, in: corners)
      .overlay { Dashes() }
  }
}

/// A nut and a number. With a plus it is the least that a tool costs.
private struct PriceView: View {
  let nuts: Int
  var isLeast = false

  var body: some View {
    HStack(spacing: 4) {
      if nuts == 0 {
        Text("Free")
      } else {
        NutView(size: 18)
        Text("\(nuts)\(isLeast ? "+" : "")")
      }
    }
    .displayFont(15)
    .fixedSize()
  }
}

/// Dark for what costs more than there is.
private struct PricePlate: ViewModifier {
  let isPayable: Bool

  func body(content: Content) -> some View {
    content
      .foregroundStyle(isPayable ? Color.deepWater : .paleStone)
      .padding(.horizontal, 9)
      .padding(.vertical, 3)
      .background(isPayable ? Color.paleStone : .deepWater, in: .rect(cornerRadius: 8))
      .overlay { if !isPayable { RoundedRectangle(cornerRadius: 8).strokeBorder(Color.paleStone, lineWidth: 1.5) } }
  }
}

/// What a sign is for in what is chosen.
private struct Marked: ViewModifier {
  let mark: Counter.Mark
  /// The keys are at it.
  var isFocused = false
  /// How far what comes off hangs, in degrees. It has one nut left, in its upper corner.
  static let tipped = 17.0
  @Environment(\.accessibilityReduceMotion) private var isStill

  func body(content: Content) -> some View {
    let isRinged = mark == .ring || isFocused
    content
      .overlay {
        if mark == .open {
          let around = RoundedRectangle(cornerRadius: RingPlace.round).inset(by: -4)
          around.stroke(Color.deepWater, lineWidth: 5)
          around.stroke(Color.paleStone, style: StrokeStyle(lineWidth: 3, dash: [6, 5]))
        }
      }
      .rotationEffect(.degrees(mark == .struck ? Self.tipped : 0), anchor: UnitPoint(x: 0.86, y: 0.14))
      .animation(isStill ? nil : mark == .struck ? .interpolatingSpring(stiffness: 225, damping: 14) : .easeOut(duration: 0.12), value: mark)
      .anchorPreference(key: RingPlace.self, value: .bounds) { isRinged ? $0 : nil }
  }
}

/// Where what is chosen is. There is one ring on the page, and never two.
private struct RingPlace: PreferenceKey {
  static let round = 12.0
  static var defaultValue: Anchor<CGRect>? { nil }
  static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

/// With keys it goes from sign to sign, so that the eye goes along. What a finger touched has it at once, since the finger is there.
private struct SlidingRing: View {
  let place: CGRect?
  let menu: Menu
  @Environment(\.accessibilityReduceMotion) private var isStill

  var body: some View {
    if let place {
      let around = RoundedRectangle(cornerRadius: RingPlace.round).inset(by: -4)
      let isKeyed = !isStill && menu.keyed.at.timeIntervalSinceNow > -0.1
      ZStack {
        around.stroke(Color.deepWater, lineWidth: 6)
        around.stroke(Color.lichen, lineWidth: 3)
      }
      .frame(width: place.width, height: place.height)
      // It is there when what it is around has come.
      .hung(from: .center)
      .position(x: place.midX, y: place.midY)
      .animation(isKeyed ? .smooth(duration: menu.keyed.isHeld ? 0.06 : 0.12) : nil, value: place)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }
}

extension Color {
  /// The bin. It has 7 to 1 on pale stone.
  fileprivate static let gone = Color(red: 165 / 255, green: 16 / 255, blue: 28 / 255)
}

/// What it does follows what is chosen. Without a plate it is not a button.
private struct DealButton: View {
  let menu: Menu
  let deal: Counter.Deal
  /// Why it is not a button.
  let obstacle: String?
  @Environment(\.fit) private var fit

  var body: some View {
    Button(action: menu.endPress) {
      // The icon goes first where there is no room, and then there are two lines. The letters are never smaller.
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 8) {
          icon
          line
        }
        HStack(spacing: 8) { line }
        lines
      }
      .displayFont(17)
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .frame(maxWidth: .infinity, minHeight: 52 * fit.scale, maxHeight: .infinity)
      .modifier(Ground(isThere: deal.option != nil, isMain: deal.kind == .buy))
    }
    .buttonStyle(Held(began: menu.beginPress))
    .focusable(false)
    .disabled(deal.option == nil)
    .accessibilityElement()
    .accessibilityLabel([deal.words, deal.price.map { "\($0) nuts" }].compactMap { $0 }.joined(separator: ", "))
    .accessibilityValue(deal.option == nil ? obstacle ?? "" : "")
    .accessibilityAddTraits(.isButton)
    .accessibilityAction {
      menu.beginPress()
      menu.endPress()
    }
  }

  private var icon: some View {
    let symbol = switch deal.kind {
    case .newOffers: "arrow.triangle.2.circlepath"
    case .buy: "cart.fill"
    case .remove: "trash.fill"
    }
    return Image(systemName: symbol).foregroundStyle(deal.kind == .remove ? AnyShapeStyle(Color.gone) : AnyShapeStyle(.foreground))
  }

  @ViewBuilder private var line: some View {
    Text(deal.words).lineLimit(1)
    price
  }

  @ViewBuilder private var price: some View { if let price = deal.price { PriceView(nuts: price, isLeast: deal.isLeast) } }

  /// "Buy 14" and then the name.
  private var lines: some View {
    let words = deal.words.split(separator: " ", maxSplits: 1).map(String.init)
    return VStack(alignment: .leading, spacing: 0) {
      if deal.kind == .newOffers {
        Text(deal.words)
        price
      } else {
        HStack(spacing: 8) {
          Text(words[0])
          price
        }
        Text(words.last ?? "")
      }
    }
  }

  private struct Ground: ViewModifier {
    let isThere: Bool
    let isMain: Bool

    func body(content: Content) -> some View {
      if isThere { content.modifier(Filled(isMain: isMain)) } else { content.foregroundStyle(Color.paleStone) }
    }
  }
}
