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
  @AccessibilityFocusState private var isAtNuts: Bool
  /// Where each thing for sale is, so that what is bought can go from there to the car.
  @State private var offered: [Good: CGRect] = [:]
  @State private var moving: Move?

  private struct Move: Equatable {
    let change: Change
    let from: CGRect
    var isThere = false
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
            Spacer(minLength: 12)
            bar
          }
          .padding(16)
          .frame(width: 340 * fit.scale)
          .background { haze }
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
        }
      }
    }
    .overlay { if !isCovered { signs } }
    .overlay(alignment: fit.isWide && fit.scale == 1 ? .topLeading : .topTrailing) { settings }
    .overlay { movingSign }
    .textFont()
    .monospacedDigit()
    .accessibilityElement(children: .contain)
    .onChange(of: run) { old, new in
      guard old.stage == .workshop, new.stage == .workshop else { return }
      if let change = new.owned.first(where: { new.level($0) > old.level($0) }) { move(change) }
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
          .background(Color.deepWater)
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
      ForEach(menu.around?.signs ?? [], id: \.change) { sign in
        let mark = menu.counter.mark(sign.change, in: run)
        let at = CGPoint(x: CGFloat(sign.at.x) - away.x, y: CGFloat(sign.at.y) - away.y)
        line(sign, away: away).opacity(mark == .pale ? 0.4 : 1)
        button(sign.change, mark).position(at)
          // Its place is empty until the sign from the shop is there.
          .opacity(moving?.change == sign.change ? 0 : 1)
          .accessibilitySortPriority(4 - Double(sign.at.x) / 10000 + (sign.isUnder ? 0 : 0.5))
      }
    }
    .transition(.opacity)
    .animation(isStill ? nil : .smooth(duration: 0.2), value: menu.around)
  }

  /// To its own part, with a paler edge, so that it is seen on all of the car.
  private func line(_ sign: Around.Sign, away: CGPoint) -> some View {
    let end = CGPoint(x: CGFloat(sign.part.x) - away.x, y: CGFloat(sign.part.y) - away.y)
    let path = SwiftUI.Path { path in
      path.move(to: CGPoint(x: CGFloat(sign.at.x) - away.x, y: CGFloat(sign.at.y) - away.y))
      path.addLine(to: end)
    }
    let dot = SwiftUI.Path(ellipseIn: CGRect(x: end.x - 3, y: end.y - 3, width: 6, height: 6))
    return ZStack {
      path.stroke(Color.paleStone, lineWidth: 3)
      if sign.isSeen { dot.stroke(Color.paleStone, lineWidth: 2) }
      path.stroke(Color.deepWater, lineWidth: 1.4)
      if sign.isSeen { dot.fill(Color.deepWater) }
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private func button(_ change: Change, _ mark: Counter.Mark) -> some View {
    let level = menu.counter.level(of: change, in: run)
    let rarity = change.rarity(at: level)
    return Button { menu.touch(.owned(change)) } label: {
      SignView(change: change, level: level, size: Double(menu.around?.size ?? 48) / fit.scale)
        .modifier(Marked(mark: mark, isFocused: menu.counter.focus == change))
        .opacity(mark == .pale ? 0.4 : 1)
    }
    .buttonStyle(.plain)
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
    // One line each at the usual size. Larger letters get two, and the nuts a line of their own.
    let isLarge = letters > .large
    return VStack(alignment: .leading, spacing: 6) {
      if isLarge { nuts.frame(maxWidth: .infinity, alignment: .trailing) }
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
        .overlay(alignment: .topTrailing) { if !isLarge { nuts } }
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

  private var nuts: some View {
    HStack(spacing: -8) {
      NutView(size: 34).zIndex(1)
      Text("\(run.nuts)")
        .displayFont(17)
        .foregroundStyle(Color.paleStone)
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .padding(.vertical, 2)
        .background(Color.deepWater, in: .capsule)
        .overlay { Capsule().strokeBorder(Color.paleStone, lineWidth: 1.5) }
        .contentTransition(.numericText(value: Double(run.nuts)))
        .animation(isStill ? nil : .smooth, value: run.nuts)
    }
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
          if let good = run.goods[index] { offer(good) } else { Color.clear.frame(height: 1) }
        }
        .frame(maxWidth: .infinity)
      }
    }
    // Room for the sign and its price, also when all is sold.
    .frame(minHeight: 116 * fit.scale, alignment: .top)
    .accessibilitySortPriority(6)
  }

  private func offer(_ good: Good) -> some View {
    let price = run.price(of: good)
    let isChosen = menu.counter.thing == .good(good)
    return Button { menu.touch(.good(good)) } label: {
      VStack(spacing: 8) {
        GoodSign(good: good, run: run)
          .modifier(Marked(mark: isChosen ? .ring : .none))
          .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { offered[good] = $0 }
        PriceView(nuts: price.nuts, isLeast: price.isLeast).modifier(PricePlate(isPayable: price.nuts <= run.nuts))
      }
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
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
        .opacity(menu.isEmptied ? 0 : 1)
        .animation(isStill || menu.isEmptied ? nil : .easeOut(duration: 0.2), value: menu.isEmptied)
        .accessibilitySortPriority(2)
      // It never moves, and always goes on.
      Button { menu.choose(.tracks) } label: {
        Image(systemName: "arrow.right").textFont(20, .title2, isStrong: true)
          .frame(width: 64 * fit.scale)
          .frame(minHeight: 52 * fit.scale, maxHeight: .infinity)
          .modifier(Filled(isMain: !isBuying))
          .overlay { if menu.isOnward { corners.strokeBorder(Color.deepWater, lineWidth: 4) } }
      }
      .buttonStyle(.plain)
      .focusable(false)
      .accessibilityLabel("On to the tracks")
      .accessibilitySortPriority(1)
    }
    .fixedSize(horizontal: false, vertical: true)
    .onGeometryChange(for: Double.self, of: { $0.frame(in: .global).minY }) { if fit.isWide { menu.edge = $0 - 28 } }
  }

  private var settings: some View {
    Button(action: menu.showSettings) {
      Image(systemName: "gearshape.fill")
        .font(.system(size: 17))
        .foregroundStyle(Color.paleStone)
        .frame(width: 34, height: 34)
        .background(Color.deepWater, in: .circle)
        .overlay { Circle().strokeBorder(Color.paleStone, lineWidth: 1.5) }
        .frame(width: 44, height: 44)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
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
  @Environment(\.fit) private var fit

  var body: some View {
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

  func body(content: Content) -> some View {
    let around = RoundedRectangle(cornerRadius: 12).inset(by: -4)
    content
      .overlay {
        switch mark {
        case .ring:
          around.stroke(Color.deepWater, lineWidth: 6)
          around.stroke(Color.lichen, lineWidth: 3)
        case .open:
          around.stroke(Color.deepWater, lineWidth: 5)
          around.stroke(isFocused ? Color.lichen : .paleStone, style: StrokeStyle(lineWidth: 3, dash: isFocused ? [] : [6, 5]))
        case .struck:
          GeometryReader { space in
            let stripe = SwiftUI.Path { path in
              path.move(to: CGPoint(x: 4, y: space.size.height - 4))
              path.addLine(to: CGPoint(x: space.size.width - 4, y: 4))
            }
            stripe.stroke(Color.paleStone, style: StrokeStyle(lineWidth: 8, lineCap: .round))
            stripe.stroke(Color.gone, style: StrokeStyle(lineWidth: 5, lineCap: .round))
          }
        case .none, .pale: EmptyView()
        }
      }
  }
}

extension Color {
  /// The bin, and the stripe over what comes off. It has 7 to 1 on pale stone.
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

  /// Tells when the finger comes down, since a touch counts only for what the button said then.
  private struct Held: ButtonStyle {
    let began: @MainActor () -> Void

    func makeBody(configuration: Configuration) -> some View {
      configuration.label
        .opacity(configuration.isPressed ? 0.8 : 1)
        .onChange(of: configuration.isPressed) { if configuration.isPressed { began() } }
    }
  }
}
