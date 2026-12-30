#if os(iOS)
  import CoreMotion
#endif
import Driving
import MetalKit
import Observation
import SwiftUI
import World

extension Achievement {
  /// What is said of it, before and after it is found.
  func words(isFound: Bool) -> String {
    if isFound { return fact.text }
    return switch fact.before {
    case .open: fact.text
    case .hint(let hint): hint
    case .hidden: "Not found yet"
    }
  }

  /// All that is seen of the front, in the order it is read.
  func spoken(_ find: Wall.Find?) -> String {
    let rarity = fact.rarity.title
    if let find { return ["\(title). \(fact.text)", rarity, find.place?.title].compactMap(\.self).joined(separator: ". ") }
    return fact.before == .hidden ? "Not found yet. \(rarity)" : "\(title), not found. \(words(isFound: false)). \(rarity)"
  }

  /// And of the back.
  func spokenBack(_ find: Wall.Find) -> String {
    guard let place = find.place, let day = find.day, let track = find.track else {
      return "\(title). \(fact.rarity.title). Found before the place and the day were saved"
    }
    let run = find.code.map { ". Run \($0.spelled)" } ?? ""
    return "Found in \(place.title), on track \(find.ofAll(track)), \(day.asWritten)\(run)"
  }
}

extension String {
  /// Letter by letter, for VoiceOver.
  fileprivate var spelled: String { map(String.init).joined(separator: " ") }
}

// MARK: The wall

/// All 79 on a garage door, in the same order for ever. An empty frame has its name, and the back of one tells nothing.
struct WallView: View {
  let menu: Menu
  @Environment(\.fit) private var fit
  @Environment(\.dynamicTypeSize) private var type

  var body: some View {
    GeometryReader { space in
      let columns = columns(in: space.size.width)
      ScrollViewReader { scroll in
        ScrollView {
          LazyVGrid(columns: [GridItem](repeating: GridItem(.flexible(), spacing: 0), count: columns), spacing: 0) {
            ForEach(Achievement.allCases, id: \.self) { one in
              HangingPlate(menu: menu, achievement: one, width: space.size.width / Double(columns))
            }
          }
          .background(Door.panel)
        }
        .onChange(of: menu.focused) { if let one = menu.focused { scroll.scrollTo(one) } }
      }
      .onChange(of: columns, initial: true) { menu.columns = columns }
    }
    .safeAreaInset(edge: .top, spacing: 0) {
      Text("\(menu.wall.count)/\(Achievement.allCases.count)")
        .displayFont(28, .largeTitle)
        .accessibilityLabel("Number plates, \(menu.wall.count) of \(Achievement.allCases.count)")
        .accessibilityAddTraits(.isHeader)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.page)
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      WideButton(isMain: true, act: menu.leaveWall) { Worded("Done", symbol: "checkmark") }
        .frame(maxWidth: 640 * fit.scale)
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(.page)
    }
    .foregroundStyle(.words)
    .background(.page)
  }

  /// Fewer when the letters are large, since the names are a part of the pictures.
  private func columns(in width: Double) -> Int {
    let all = width < 600 ? 2 : width < 1300 ? 4 : 5
    return type.isAccessibilitySize ? max(1, all / 2) : all
  }
}

/// The door is lighter than the page, with one seam under each row.
private struct Door: ShapeStyle {
  let day: UInt32, night: UInt32

  static let panel = Door(day: 0xF3CBB8, night: 0x322A48)
  static let seam = Door(day: 0xD79F88, night: 0x1D1730)
  static let lip = Door(day: 0xFBE3D6, night: 0x463C60)

  func resolve(in environment: EnvironmentValues) -> Color {
    let hex = environment.colorScheme == .dark ? night : day
    return Color(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
  }
}

private struct HangingPlate: View {
  let menu: Menu
  let achievement: Achievement
  let width: Double

  var body: some View {
    let isOpen = menu.plate?.achievement == achievement
    WallPlate(menu: menu, achievement: achievement, width: width - 10)
      .opacity(isOpen ? 0 : 1)
      .modifier(Ring(isShown: menu.focused == achievement))
      .padding(EdgeInsets(top: 12, leading: 5, bottom: 11, trailing: 5))
      .overlay(alignment: .top) { Rectangle().fill(Door.lip).frame(height: 2) }
      .overlay(alignment: .bottom) { Rectangle().fill(Door.seam).frame(height: 3) }
  }
}

/// A plate as it hangs. A touch brings it forward, from where it is.
struct WallPlate: View {
  let menu: Menu
  let achievement: Achievement
  let width: Double
  @State private var picture: CGImage?
  @State private var place = CGRect.zero
  @Environment(\.displayScale) private var scale
  @Environment(\.colorScheme) private var hour

  /// What the picture is made from.
  private struct Look: Hashable {
    let day: Date?, isFound: Bool, isNight: Bool, width: Double, scale: Double
  }

  var body: some View {
    let find = menu.wall[achievement]
    Button { menu.bring(achievement, from: place) } label: {
      ZStack {
        // It goes when it is far from the screen, or all of them would take 50 MB.
        if let picture { Image(decorative: picture, scale: scale).resizable() } else { Color.clear }
      }
      .frame(width: width, height: width * PlatePress.wallShape)
      .modifier(Face())
    }
    .buttonStyle(Held())
    .focusable(false)
    .accessibilityLabel(achievement.spoken(find))
    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) {
      place = $0
      menu.places[achievement] = $0
    }
    .task(id: Look(day: find?.day, isFound: find != nil, isNight: hour == .dark, width: width, scale: scale)) {
      // One in each frame, so that the wall can be scrolled meanwhile.
      try? await Task.sleep(for: .milliseconds(1))
      guard !Task.isCancelled, width > 0 else { return }
      picture = PlatePress.shared?.picture(of: achievement, find, width: width, scale: scale, isNight: hour == .dark)
    }
    .onDisappear { picture = nil }
  }
}

// MARK: One that is open

/// The movement of a plate that comes forward, leans, turns around and goes back. It is read once for each frame.
@MainActor
private final class Handled {
  let began: Date
  private var last: Date
  private var left: Date?
  /// What a finger, a pointer or the phone asks for, and what there is.
  var aim = SIMD2<Float>.zero
  private var tilt = SIMD2<Float>.zero
  private var turned = 0.0
  /// How the phone was held. It follows slowly, so that any way to hold it becomes level.
  private var held: SIMD2<Double>?
  private(set) var isGone = false

  init(at now: Date) { (began, last) = (now, now) }

  /// From 0 to 1, how far out it is, and how far the bolts are turned.
  private func out(at now: Date) -> (Double, bolts: Double) {
    if let left {
      let time = now.timeIntervalSince(left)
      return (pow(1 - min(1, time / 0.32), 3), (1 - max(0, min(1, (time - 0.3) / 0.14))) * .pi / 2)
    }
    let time = now.timeIntervalSince(began)
    let share = max(0, min(1, (time - 0.09) / 0.46)) - 1
    // A little too far, and back.
    return (time < 0.09 ? 0 : 1 + 2.25 * share * share * share + 1.25 * share * share, min(1, time / 0.14) * .pi / 2)
  }

  func leave(at now: Date) { if left == nil { left = now } }

  struct Moment: Equatable {
    var pose: PlatePose
    /// How far the words are from below the screen to their place.
    var out: Double
  }

  func moment(_ now: Date, turns: Int, from start: PlatePose, to end: PlatePose, isLegendary: Bool, isStill: Bool) -> Moment {
    let step = max(0, min(0.033, now.timeIntervalSince(last)))
    last = now
    if isStill {
      var pose = end
      pose.yaw = Double(turns) * .pi
      isGone = left != nil
      return Moment(pose: pose, out: 1)
    }
    let (out, bolts) = out(at: now)
    isGone = left.map { now.timeIntervalSince($0) > 0.46 } ?? false
    let goal = left == nil ? aim : .zero
    tilt += (goal - tilt) * Float(1 - exp(-9 * step))
    // On its way back it turns the front out again.
    let whole = left == nil ? turns : turns + turns % 2
    turned += (Double(whole) * .pi - turned) * (1 - exp(-8 * step))

    func between(_ one: Double, _ two: Double) -> Double { one + (two - one) * out }
    let (open, lift) = (max(0, min(1, out)), sin(.pi * max(0, min(1, out))))
    var pose = end
    pose.centre = CGPoint(x: between(start.centre.x, end.centre.x), y: between(start.centre.y, end.centre.y))
    pose.width = between(start.width, end.width)
    pose.tilt = start.tilt + (tilt - start.tilt) * Float(open)
    pose.yaw = -Double(tilt.x) * 0.3 * out + turned + (start.centre.x < end.centre.x ? 0.35 : -0.35) * lift
    pose.pitch = -Double(tilt.y) * 0.22 * out - 0.3 * lift
    (pose.open, pose.bolts) = (open, bolts)
    let time = now.timeIntervalSince(began)
    if isLegendary, left == nil, (0.5..<1.7).contains(time) { pose.run = (time - 0.5) / 1.2 - 0.25 }
    return Moment(pose: pose, out: out)
  }

  /// `across` is how far down the right side of the screen is, and `away` how far down its back is.
  func lean(across: Double, away: Double) {
    let now = SIMD2(across, away)
    let level = held ?? now
    held = level + (now - level) * 0.004
    let wanted = (now - level) / 0.4
    aim = SIMD2(Float(max(-1, min(1, wanted.x))), Float(max(-1, min(1, wanted.y))))
  }
}

/// A plate in front of everything, with what it is for under it. A touch turns it, and one beside it puts it back.
struct OpenPlate: View {
  @Bindable var menu: Menu
  let plate: Menu.Plate
  @State private var handled = Handled(at: .now)
  @State private var pressed: PlatePress.Pressed?
  @State private var words = CGSize.zero
  @State private var isKeyDown = false
  #if os(iOS)
    @State private var motion = CMMotionManager()
  #endif
  @Environment(\.fit) private var fit
  @Environment(\.accessibilityReduceMotion) private var isStill
  @Environment(\.colorScheme) private var hour
  @Environment(\.displayScale) private var scale
  @AccessibilityFocusState private var isRead: Bool

  private var find: Wall.Find? { menu.wall[plate.achievement] }
  private var isBack: Bool { !plate.turns.isMultiple(of: 2) }

  var body: some View {
    GeometryReader { space in
      let whole = space.size
      let origin = space.frame(in: .global).origin
      // The plate gives way to the words, and they stand in the middle together.
      let wide = max(160, min(whole.width - 24, (whole.height - words.height - 64) * 2, 720))
      let top = max(20, (whole.height - wide / 2 - 22 - words.height) * 0.46)
      let end = PlatePose(centre: CGPoint(x: whole.width / 2, y: top + wide / 4), width: wide, isKeyDown: isKeyDown, isNight: hour == .dark)
      let start = PlatePress.hanging(plate.achievement, in: plate.from.offsetBy(dx: -origin.x, dy: -origin.y), isNight: hour == .dark)
      TimelineView(.animation) { time in
        let now = handled.moment(
          time.date, turns: plate.turns, from: start, to: end, isLegendary: plate.achievement.fact.rarity == .legendary && find != nil, isStill: isStill)
        ZStack(alignment: .topLeading) {
          Color(red: 0x1D / 255, green: 0x17 / 255, blue: 0x30 / 255).opacity(0.93 * max(0, min(1, now.out)))
            .contentShape(.rect)
            .onTapGesture(perform: menu.putBack)
            .accessibilityElement()
            .accessibilityLabel("Close")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { menu.putBack() }
            .accessibilitySortPriority(-1)
          if let pressed { PlateStage(pressed: pressed, pose: now.pose).allowsHitTesting(false).accessibilityHidden(true) }
          handle(end)
          told(in: whole, top: top + wide / 2 + 22).offset(y: (1 - now.out) * (whole.height - top - wide / 2 - 10))
          if isBack, let code = find?.code, find?.day != nil { again(code, on: end) }
        }
        .onChange(of: time.date) {
          lean()
          if handled.isGone { menu.dropPlate() }
        }
      }
      .contentShape(.rect)
      // The finger, or the pointer on a Mac, does what the phone does when it is leant.
      .simultaneousGesture(DragGesture(minimumDistance: 9).onChanged { aim(at: $0.location, in: whole) }.onEnded { _ in handled.aim = .zero })
      .onContinuousHover { if case .active(let at) = $0 { aim(at: at, in: whole) } }
    }
    .ignoresSafeArea()
    .onAppear {
      let most = min(8, max(4, 720 * scale / 200))
      pressed = PlatePress.shared?.press(plate.achievement, find, scale: most)
      #if os(iOS)
        if !isStill, motion.isDeviceMotionAvailable {
          motion.deviceMotionUpdateInterval = 1.0 / 60
          motion.startDeviceMotionUpdates()
        }
      #endif
      isRead = true
    }
    .onDisappear {
      #if os(iOS)
        motion.stopDeviceMotionUpdates()
      #endif
    }
    .onChange(of: plate.isLeaving) { if plate.isLeaving { handled.leave(at: .now) } }
    .onChange(of: isBack) { if let find { AccessibilityNotification.Announcement(isBack ? plate.achievement.spokenBack(find) : plate.achievement.spoken(find)).post() } }
    .confirmationDialog("Start run \(find?.code ?? "")?", isPresented: $menu.isAskingToStart, titleVisibility: .visible) {
      Button("Start", role: .destructive, action: menu.startAgain)
    } message: {
      Text(menu.run.loss)
    }
    // Only without movement it fades.
    .transition(isStill ? .opacity : .identity)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { menu.putBack() }
  }

  /// Where the plate is, for the finger and for VoiceOver.
  private func handle(_ pose: PlatePose) -> some View {
    Button(action: menu.turnPlate) { Color.clear.contentShape(.rect) }
      .buttonStyle(.plain)
      .focusable(false)
      .frame(width: pose.width, height: pose.width / 2)
      .position(pose.centre)
      .accessibilityLabel(find.map { isBack ? plate.achievement.spokenBack($0) : plate.achievement.spoken($0) } ?? plate.achievement.spoken(nil))
      .accessibilityHint(find == nil ? "" : "Turns it around")
      .accessibilityFocused($isRead)
  }

  private func told(in whole: CGSize, top: Double) -> some View {
    ViewThatFits(in: .vertical) {
      text.allowsHitTesting(false)
      ScrollView { text }
    }
    .frame(width: max(0, whole.width - 48), height: max(0, whole.height - top - 20), alignment: .top)
    .offset(x: 24, y: top)
    // The plate is read as one thing, with this in it.
    .accessibilityHidden(true)
  }

  private var text: some View {
    VStack(spacing: 10) {
      Text(plate.achievement.words(isFound: find != nil)).textFont(19, .title3, isStrong: true).foregroundStyle(Color.paleStone)
      Text(plate.achievement.fact.rarity.title).displayFont(15, .subheadline).foregroundStyle(Color(red: 0xCF / 255, green: 0xC0 / 255, blue: 0xD8 / 255))
    }
    .multilineTextAlignment(.center)
    .fixedSize(horizontal: false, vertical: true)
    .frame(maxWidth: fit.isWide ? 820 : 560)
    .frame(maxWidth: .infinity)
    .onGeometryChange(for: CGSize.self, of: { $0.size }) { words = $0 }
  }

  /// The key on the ticket, which lies as the ticket does.
  private func again(_ code: String, on pose: PlatePose) -> some View {
    let (unit, ticket, key) = (pose.width / 200, PlatePress.ticket, PlatePress.key)
    let at = CGPoint(x: ticket.at.x - 100 + key.midX - key.midY * ticket.turn, y: ticket.at.y - 50 + key.midY + key.midX * ticket.turn)
    return Button { menu.askToStart(code) } label: { Color.clear.contentShape(.rect) }
      .buttonStyle(Pressing(isDown: $isKeyDown))
      .focusable(false)
      .frame(width: key.width * unit, height: max(44, key.height * unit))
      .rotationEffect(.radians(ticket.turn))
      .position(x: pose.centre.x + at.x * unit, y: pose.centre.y + at.y * unit)
      .accessibilityLabel("Start run \(code.spelled) again")
  }

  private func aim(at place: CGPoint, in whole: CGSize) {
    handled.aim = SIMD2(
      Float(max(-1, min(1, (place.x / whole.width - 0.5) * 2.2))), Float(max(-1, min(1, (place.y / whole.height - 0.45) * -2.6))))
  }

  private func lean() {
    #if os(iOS)
      guard let down = motion.deviceMotion?.gravity else { return }
      let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
      let across: Double = switch scene?.effectiveGeometry.interfaceOrientation {
      case .landscapeRight: -down.y
      case .landscapeLeft: down.y
      case .portraitUpsideDown: -down.x
      default: down.x
      }
      handled.lean(across: across, away: -down.z)
    #endif
  }
}

/// Tells while a finger is on it, since what goes down is drawn with the plate.
private struct Pressing: ButtonStyle {
  @Binding var isDown: Bool

  func makeBody(configuration: Configuration) -> some View { configuration.label.onChange(of: configuration.isPressed) { isDown = configuration.isPressed } }
}

// MARK: New ones

/// What was found in the run, on the page at its end. The rarest falls into its place and is screwed on, and the others are small under it.
struct NewPlates: View {
  let menu: Menu
  let width: Double
  @State private var place = CGRect.zero
  @State private var pressed: PlatePress.Pressed?
  @Environment(\.colorScheme) private var hour
  @Environment(\.displayScale) private var scale
  @Environment(\.accessibilityReduceMotion) private var isStill
  @Environment(\.isAway) private var isAway
  @State private var landed: Date?

  var body: some View {
    let fresh = menu.wall.fresh
    if let first = fresh.first {
      VStack(alignment: .leading, spacing: 6) {
        large(first).comes(from: .leading)
        if fresh.count > 1 {
          ScrollView(.horizontal) {
            HStack(spacing: 6) { ForEach(fresh.dropFirst(), id: \.self) { WallPlate(menu: menu, achievement: $0, width: 92) } }
          }
          .scrollIndicators(.hidden)
          .comes(from: .leading)
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityLabel(fresh.count == 1 ? "New number plate" : "\(fresh.count) new number plates")
    }
  }

  private func large(_ one: Achievement) -> some View {
    let size = CGSize(width: width, height: width * PlatePress.wallShape)
    return Button { menu.bring(one, from: place) } label: {
      // The bolts take half a second, and the light on a legendary one goes round once after it.
      Played(began: landed, lasts: 2) { time in
        if let pressed { PlateStage(pressed: pressed, pose: pose(one, in: size, at: time)) } else { Color.clear }
      }
      .frame(width: size.width, height: size.height)
      .contentShape(.rect)
      .opacity(menu.plate?.achievement == one ? 0 : 1)
    }
    .buttonStyle(Held())
    .focusable(false)
    .accessibilityLabel(one.spoken(menu.wall[one]))
    .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { place = $0 }
    .task(id: one) { pressed = PlatePress.shared?.press(one, menu.wall[one], scale: max(2, width * scale / 200)) }
    // When it has come all the way in.
    .task(id: isAway) {
      guard !isAway else { return }
      try? await Task.sleep(for: .seconds(0.3))
      if !Task.isCancelled { landed = .now }
    }
  }

  private func pose(_ one: Achievement, in size: CGSize, at time: Double) -> PlatePose {
    var pose = PlatePress.hanging(one, in: CGRect(origin: .zero, size: size), isNight: hour == .dark)
    if isStill { return pose }
    // Loose until it has landed.
    let share = landed == nil ? 0 : min(1, time / 0.5)
    pose.bolts = (1 - share) * -2 * .pi
    if one.fact.rarity == .legendary, landed != nil, (0.5..<1.7).contains(time) { pose.run = (time - 0.5) / 1.2 - 0.25 }
    return pose
  }
}

// MARK: The view it is drawn in

/// Draws again only when the pose is another one.
private struct PlateStage {
  let pressed: PlatePress.Pressed
  let pose: PlatePose

  @MainActor
  final class Canvas: MTKView {
    var shown: (pressed: PlatePress.Pressed, pose: PlatePose)?

    init() {
      super.init(frame: .zero, device: PlatePress.shared?.device)
      (isPaused, enableSetNeedsDisplay) = (true, true)
      colorPixelFormat = .bgra8Unorm
      clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
      #if os(macOS)
        wantsLayer = true
        layer?.isOpaque = false
        colorspace = CGColorSpace(name: CGColorSpace.sRGB)
      #else
        isOpaque = false
        backgroundColor = .clear
      #endif
      // It moves with the words, which are drawn by SwiftUI.
      (layer as? CAMetalLayer)?.presentsWithTransaction = false
    }

    required init(coder: NSCoder) { fatalError("It is never in a file") }

    override func draw(_ rect: CGRect) {
      guard let shown, bounds.width > 0 else { return }
      PlatePress.shared?.draw(shown.pressed, shown.pose, in: self)
    }
  }

  @MainActor
  fileprivate func show(on view: Canvas) {
    guard view.shown?.pose != pose || view.shown == nil else { return }
    view.shown = (pressed, pose)
    #if os(macOS)
      view.needsDisplay = true
    #else
      view.setNeedsDisplay()
    #endif
  }
}

#if os(macOS)
  extension PlateStage: NSViewRepresentable {
    func makeNSView(context: Context) -> Canvas { Canvas() }
    func updateNSView(_ view: Canvas, context: Context) { show(on: view) }
  }
#else
  extension PlateStage: UIViewRepresentable {
    func makeUIView(context: Context) -> Canvas { Canvas() }
    func updateUIView(_ view: Canvas, context: Context) { show(on: view) }
  }
#endif
