import Driving
import SwiftUI
import World

// The front page and the end page. The car is drawn behind them with the world: on an edge, in the air, or falling.

/// Goes on with the run, or begins another.
struct FrontView: View {
  let menu: Menu
  @Environment(\.fit) private var fit

  private var run: Run { menu.run }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        PlateButton(act: { menu.ask(.code) }) { Worded("Code", symbol: "number") }
        Spacer()
        SettingsButton(menu: menu)
      }
      // A phone on its side has no room for it over the keyboard.
      if !fit.isWide || menu.question != .code {
        LogoView().frame(maxWidth: (fit.isWide ? 220 : 330) * fit.scale, alignment: .leading)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .overlay(alignment: fit.isWide ? .bottomTrailing : .bottom) {
      VStack(spacing: 8) {
        switch menu.question {
        case .newRun: newRun
        case .code: CodeCard(menu: menu)
        case nil: if menu.isNew { HowToDrive(controls: menu.hasHands ? menu.settings.controls : nil) }
        }
        if menu.question != .code { buttons }
      }
      // Beside the car on a wide screen.
      .frame(maxWidth: (fit.isWide ? 360 : 420) * fit.scale)
    }
    .padding(16)
    .background { Veil(biome: (menu.coded ?? run).plan.biome, isFront: true) }
    .textFont()
    .monospacedDigit()
  }

  private var buttons: some View {
    InARow { isStacked in
      if menu.hasMuchToLose {
        WideButton { menu.ask(.newRun) } label: { Worded("New run", symbol: "plus") }
          .fixedSize(horizontal: !isStacked, vertical: false)
      }
      WideButton(isMain: menu.question == nil, act: menu.go) {
        Worded(menu.isNew ? "Drive" : run.goesTo, symbol: "flag.checkered")
      }
    }
  }

  /// Asked once, on the page.
  private var newRun: some View {
    HStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        Text("New run").displayFont(17)
        Text(run.loss).textFont(16, .callout)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      WideButton(isMain: true, act: { menu.restart() }) { Worded("New run", symbol: "plus") }.fixedSize()
    }
    .modifier(Card())
  }
}

/// How far the run went, the best of it, and what was on the car.
struct EndView: View {
  let menu: Menu
  @Environment(\.fit) private var fit
  @State private var told: Told?

  /// What was touched, to be told in words.
  private enum Told: Equatable {
    case nuts, jump, times
    case change(Change)
    case achievement(Achievement)
  }

  private var run: Run { menu.run }
  /// How wide it is beside the signs on a wide screen.
  private static let side = 380.0
  /// It is always dark under the edge.
  private var isFalling: Bool { run.stage == .over }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        if let code = run.code { CopyButton(code: code) }
        Spacer()
        SettingsButton(menu: menu)
      }
      Text(run.reached)
        .displayFont(56, .largeTitle)
        .foregroundStyle(isFalling ? AnyShapeStyle(Color.paleStone) : AnyShapeStyle(.words))
        .accessibilityLabel(run.ending)
        .accessibilityAddTraits(.isHeader)
      best
      Spacer(minLength: 0)
      if fit.isWide {
        signs.padding(.trailing, (Self.side + 24) * fit.scale)
      } else {
        achieved
        signs
        words
        buttons
      }
    }
    .overlay(alignment: .bottomTrailing) {
      if fit.isWide {
        VStack(alignment: .leading, spacing: 8) {
          achieved
          words
          buttons
        }
        .frame(width: Self.side * fit.scale)
      }
    }
    .padding(16)
    .background { Veil(biome: isFalling ? nil : run.plan.biome) }
    .textFont()
    .monospacedDigit()
  }

  private var best: some View {
    let record = run.record
    return HStack(spacing: 6) {
      PlateButton(act: { tell(.nuts) }) { NutsView(nuts: record.nuts) }
      PlateButton(act: { tell(.jump) }) {
        Image(systemName: "arrowshape.bounce.right.fill").accessibilityLabel("Longest jump")
        Text("\(Int(record.jump)) m")
      }
      PlateButton(act: { tell(.times) }) {
        Text("×\(record.times.formatted())").accessibilityLabel("Highest ×, \(record.times.formatted())")
      }
    }
  }

  private var signs: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 46 * fit.scale, maximum: 46 * fit.scale), spacing: 6)], alignment: .leading, spacing: 8) {
      ForEach(run.owned, id: \.self) { change in
        Button { tell(.change(change)) } label: {
          CarSign(change: change, level: run.level(change), size: 40).padding(3).modifier(Ring(isShown: told == .change(change)))
        }
        .buttonStyle(.plain)
        .focusable(false)
      }
    }
  }

  /// The brown sign of a place that is worth seeing.
  private var achieved: some View {
    ForEach(menu.fresh.suffix(3), id: \.self) { achievement in
      let look = Signs.Look.attraction
      Button { tell(.achievement(achievement)) } label: {
        HStack(spacing: 8) {
          Image(systemName: "star.fill").accessibilityHidden(true)
          Text(achievement.title)
        }
        .displayFont(15)
        .foregroundStyle(Color(linear: look.ink))
        .padding(.horizontal, 12)
        .frame(minHeight: 44 * fit.scale)
        .background(Color(linear: look.board), in: corners)
        .overlay { corners.inset(by: 2).strokeBorder(Color(linear: look.edge), lineWidth: 1.5) }
      }
      .buttonStyle(.plain)
      .focusable(false)
      .accessibilityLabel("New achievement: \(achievement.title)")
    }
  }

  private func tell(_ one: Told) { told = told == one ? nil : one }

  @ViewBuilder private var words: some View {
    switch told {
    case .nuts: card("Nuts", "All that were earned on the run")
    case .jump: card("Longest jump", "From the last touch of one platform to the first of the next")
    case .times: card("Highest ×", "What the nuts from the way were multiplied by")
    case .achievement(let achievement): card(achievement.title, achievement.effect)
    case .change(let change):
      ChangeCard(change: change, level: run.level(change), rarity: run.rarityOnCar(change))
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(Chosen(isSelected: false))
    case nil: EmptyView()
    }
  }

  private func card(_ title: String, _ text: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(title).displayFont(17)
      Text(text).textFont(16, .callout)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .modifier(Card())
  }

  private var buttons: some View {
    InARow { isStacked in
      if let shared = menu.shared {
        let picture = Image(decorative: shared, scale: 1)
        ShareLink(item: picture, message: Text(run.code ?? ""), preview: SharePreview("Klippe, \(run.reached)", image: picture)) {
          Image(systemName: "square.and.arrow.up")
            .displayFont(17)
            .frame(minWidth: 48 * fit.scale, maxWidth: isStacked ? .infinity : nil, minHeight: 48 * fit.scale)
            .modifier(Filled(isMain: false))
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityLabel("Share")
      }
      if run.options.contains(.endless) { button(.endless, "Endless", symbol: "infinity").fixedSize(horizontal: !isStacked, vertical: false) }
      button(.newRun, "New run", symbol: "plus", isMain: true)
    }
  }

  private func button(_ option: Run.Option, _ word: String, symbol: String, isMain: Bool = false) -> some View {
    WideButton(isMain: isMain) { menu.choose(option) } label: { Worded(word, symbol: symbol) }
      // The arrows choose between them.
      .modifier(Ring(isShown: !menu.hasHands && menu.selected == option))
  }
}

// MARK: The code

/// A code is written on the page, and what is wrong with it is said at once.
private struct CodeCard: View {
  let menu: Menu
  @Environment(\.fit) private var fit
  @FocusState private var isWriting: Bool
  @State private var text = ""

  /// The first letter or sign that no code has.
  private var wrong: Character? { menu.code.first { !Run.isInCodes($0) } }

  private var message: String {
    if let wrong { return "There is no \(wrong) in a code" }
    if menu.coded != nil { return menu.hasMuchToLose ? menu.run.loss : "The same code gives the same run" }
    return "A code has \(Run.codeLength) letters and digits"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 8) {
        boxes.overlay { field }
        Spacer(minLength: 0)
        WideButton(isMain: menu.coded != nil, act: menu.startCoded) { Worded("Go", symbol: "flag.checkered") }
          .fixedSize()
          .disabled(menu.coded == nil)
      }
      Text(message).textFont(16, .callout)
    }
    .modifier(Card())
    .onAppear { isWriting = true }
    .onChange(of: wrong) { if wrong != nil { AccessibilityNotification.Announcement(message).post() } }
  }

  private var boxes: some View {
    let signs = Array(menu.code)
    return HStack(spacing: 4) {
      ForEach(0..<Run.codeLength, id: \.self) { index in
        let sign = signs.indices.contains(index) ? signs[index] : nil
        let isWrong = sign.map { !Run.isInCodes($0) } ?? false
        Text(sign.map(String.init) ?? " ")
          .displayFont(17)
          .frame(width: 32 * fit.scale, height: 44 * fit.scale)
          .overlay {
            RoundedRectangle(cornerRadius: 8).strokeBorder(isWrong ? Color(linear: Signs.Look.loss.ink) : Color.deepWater, lineWidth: isWrong ? 3 : index == signs.count ? 2 : 1)
          }
      }
    }
    .accessibilityHidden(true)
  }

  /// It is not seen itself, since the boxes show what is in it.
  private var field: some View {
    TextField("Code", text: $text)
      .textFieldStyle(.plain)
      .foregroundStyle(.clear)
      .tint(.clear)
      .autocorrectionDisabled()
      #if os(iOS)
        .textInputAutocapitalization(.characters)
        .keyboardType(.asciiCapable)
        .submitLabel(.go)
      #endif
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .contentShape(.rect)
      .focused($isWriting)
      .onSubmit { menu.startCoded() }
      #if os(macOS)
        .onExitCommand { menu.goBack() }
      #endif
      .onChange(of: text) {
        let written = menu.write(text)
        if written != text { text = written }
      }
  }
}

/// Copies the code of the run, and says that it did.
private struct CopyButton: View {
  let code: String
  @State private var isCopied = false

  var body: some View {
    PlateButton(act: copy) {
      Image(systemName: isCopied ? "checkmark" : "doc.on.doc").accessibilityHidden(true)
      Text(code)
    }
    .accessibilityLabel(isCopied ? "The code is copied" : "Copy the code \(code)")
    .task(id: isCopied) {
      guard isCopied else { return }
      try? await Task.sleep(for: .seconds(2))
      isCopied = false
    }
  }

  private func copy() {
    #if os(macOS)
      NSPasteboard.general.clearContents()
      NSPasteboard.general.setString(code, forType: .string)
    #else
      UIPasteboard.general.string = code
    #endif
    isCopied = true
  }
}

// MARK: How it is driven

/// Before the first track ever, and never again.
private struct HowToDrive: View {
  /// Nothing for somebody who drives with keys.
  let controls: PlayerSettings.Controls?

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      switch controls {
      case .twoThumbs:
        way("Steer", "Drag one thumb") { Thumb(isRight: false) { arrows } }
        way("Jump", "Tap with the other") { Thumb(isRight: true) { rings } }
      case .oneThumb:
        way("Steer", "Drag your thumb") { Thumb(isRight: true) { arrows } }
        way("Jump", "Flick it up") { Thumb(isRight: true) { Image(systemName: "arrow.up").offset(y: -32) } }
      case nil:
        way("Steer") { HStack(spacing: 6) { key("arrow.left"); key("arrow.right") } }
        way("Jump") { key("space", width: 96) }
      }
    }
    .modifier(Card())
  }

  private func way(_ title: String, _ words: String? = nil, @ViewBuilder mark: () -> some View) -> some View {
    VStack(spacing: 4) {
      Text(title).displayFont(17)
      if let words { Text(words).textFont(16, .callout) }
      mark().textFont(20, .title2, isStrong: true).accessibilityHidden(true)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .combine)
  }

  private var arrows: some View {
    HStack(spacing: 48) {
      Image(systemName: "arrow.left")
      Image(systemName: "arrow.right")
    }
  }

  private var rings: some View {
    ForEach([50.0, 66], id: \.self) { Circle().stroke(lineWidth: 2.5).frame(width: $0, height: $0) }
  }

  private func key(_ symbol: String, width: Double = 40) -> some View {
    Image(systemName: symbol)
      .frame(width: width, height: 40)
      .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(lineWidth: 2) }
  }
}

/// A thumb that comes up from the lower edge of the card, as it does on the phone, with something around its tip.
private struct Thumb<Around: View>: View {
  let isRight: Bool
  @ViewBuilder let around: Around

  var body: some View {
    ZStack {
      Capsule()
        .frame(width: 34, height: 110)
        .overlay(alignment: .top) {
          UnevenRoundedRectangle(topLeadingRadius: 9, bottomLeadingRadius: 5, bottomTrailingRadius: 5, topTrailingRadius: 9)
            .fill(Color.paleStone)
            .frame(width: 20, height: 21)
            .padding(.top, 5)
        }
        // It turns around its tip.
        .rotationEffect(.degrees(isRight ? -28 : 28), anchor: UnitPoint(x: 0.5, y: 0.16))
        .offset(y: 38)
      around
    }
    .frame(width: 130, height: 86)
    .clipped()
    .padding(.bottom, -Card.padding)
  }
}

// MARK: Pieces

/// The name of the game. The logo is in the asset catalog, which only the app for iPhone has.
struct LogoView: View {
  var body: some View {
    #if os(iOS)
      Image("logo").resizable().scaledToFit().accessibilityLabel("Klippe")
    #else
      Text("Klippe").displayFont(44, .largeTitle).foregroundStyle(.words)
    #endif
  }
}

/// Something on the car, as a sign with its level. How a sign shows its level and how seldom it is, is said here only.
struct CarSign: View {
  let change: Change
  let level: Int
  /// Before it is scaled.
  let size: Double

  var body: some View {
    VStack(spacing: 2) {
      SignView(change: change, size: size)
      Text("\(level)")
        .textFont(12, .caption, isStrong: true)
        .foregroundStyle(Color.paleStone)
        .padding(.horizontal, 7)
        .background(Color.deepWater, in: Capsule())
    }
    .accessibilityElement()
    .accessibilityLabel("\(change.title), level \(level)")
  }
}

/// Makes the sky behind the words lighter by day and darker by night. Without it the largest words have less than 4.5 to 1
/// against rocks, trees and a sky with rain. Nothing is the view down from the edge.
private struct Veil: View {
  let biome: Biome?
  var isFront = false
  @Environment(\.fit) private var fit
  @Environment(\.colorScheme) private var hour

  private var share: Double {
    switch biome {
    case .forest: 0.48
    // The wall is behind the words when the car is in the air.
    case .canyon where !isFront && fit.isWide: 0.48
    // And the ribs when it is on the edge.
    case .desert where isFront: 0.38
    case .canyon, .desert, .peaks, .sea, .roofs: 0.24
    case nil: 0.4
    }
  }

  var body: some View {
    // Only as far as the words go, so that it does not lie on the car.
    LinearGradient(
      stops: fit.isWide ? fading(from: 0.38, to: 0.7) : fading(from: 0.24, to: 0.4), startPoint: .top, endPoint: .bottom
    )
    .mask {
      if fit.isWide {
        LinearGradient(stops: fading(from: 0.3, to: 0.56), startPoint: .leading, endPoint: .trailing)
      } else {
        Color.black
      }
    }
    .opacity(share)
    .ignoresSafeArea()
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private func fading(from: Double, to: Double) -> [Gradient.Stop] {
    [.init(color: colour, location: from), .init(color: colour.opacity(0), location: to)]
  }

  private var colour: Color { biome == nil || hour == .dark ? .deepWater : .white }
}

/// Beside each other where there is room, and else above each other. What is in it is told which.
struct InARow<Buttons: View>: View {
  var spacing = 8.0
  @ViewBuilder let buttons: (_ isStacked: Bool) -> Buttons

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: spacing) { buttons(false) }
      VStack(spacing: spacing) { buttons(true) }
    }
  }
}

/// Small, on dark, at the top of a picture.
private struct PlateButton<Label: View>: View {
  let act: @MainActor () -> Void
  @ViewBuilder let label: Label

  var body: some View {
    Button(action: act) {
      HStack(spacing: 6) { label }
        .displayFont(15)
        .lineLimit(1)
        .plate()
        // As large as a finger.
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .focusable(false)
  }
}

private struct SettingsButton: View {
  let menu: Menu

  var body: some View {
    PlateButton(act: menu.showSettings) { Image(systemName: "gearshape.fill").padding(.vertical, 4) }.accessibilityLabel("Settings")
  }
}

/// A card that is not chosen by a touch.
private struct Card: ViewModifier {
  static let padding = 12.0

  func body(content: Content) -> some View {
    content
      .foregroundStyle(Color.deepWater)
      .padding(Self.padding)
      .frame(maxWidth: .infinity)
      .background(Color.paleStone, in: corners)
  }
}

// MARK: What is sent

/// The picture of a run that is over, for somebody else. The logo and the signs are under the scene, where nothing is behind
/// them. It is 360 points wide.
struct SharedPicture: View {
  let run: Run
  /// The car, as wide as it is high.
  let scene: CGImage
  let ink: Ink

  var body: some View {
    VStack(spacing: 0) {
      Image(decorative: scene, scale: 3)
        .overlay(alignment: .topLeading) {
          VStack(alignment: .leading, spacing: 4) {
            Text(run.reached).displayFont(48).foregroundStyle(ink == .light ? Color.paleStone : Color.deepWater)
            HStack(spacing: 6) {
              NutsView(nuts: run.record.nuts).plate()
              HStack(spacing: 4) {
                Image(systemName: "arrowshape.bounce.right.fill")
                Text("\(Int(run.record.jump)) m")
              }
              .plate()
              Text("×\(run.record.times.formatted())").plate()
            }
            .displayFont(13)
          }
          .padding(16)
        }
      HStack(spacing: 12) {
        VStack(alignment: .leading, spacing: 8) {
          // More than these are seldom on the car, and they are for one track only.
          HStack(spacing: 5) { ForEach(run.owned.prefix(6), id: \.self) { CarSign(change: $0, level: run.level($0), size: 28) } }
          if let code = run.code { Text(code).displayFont(17).foregroundStyle(.words) }
        }
        Spacer(minLength: 0)
        LogoView().frame(width: 116)
      }
      .padding(16)
      .frame(width: 360, height: 90)
      .background(.page)
    }
    .monospacedDigit()
  }
}
