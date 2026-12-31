import CoreText
import Sky
import SwiftUI
import World

extension Color {
  static let deepWater = Color(hex: Brand.deepWater)
  static let paleStone = Color(hex: Brand.paleStone)
  static let lichen = Color(hex: Brand.lichen)
  /// The bin, and a letter that no code has. It has 7 to 1 on pale stone.
  static let gone = Color(red: 165 / 255, green: 16 / 255, blue: 28 / 255)

  /// As the colours of the signs are written.
  init(linear: SIMD3<Float>) {
    self.init(.sRGBLinear, red: Double(linear.x), green: Double(linear.y), blue: Double(linear.z))
  }

  init(hex: UInt32) {
    self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
  }
}

/// A colour of the menus that follows the hour of the game. `MenuView` says which hour it is.
struct HourStyle: ShapeStyle {
  let colour: KeyPath<Brand.Menu, UInt32> & Sendable

  func resolve(in environment: EnvironmentValues) -> Color {
    Color(hex: (environment.colorScheme == .dark ? Brand.Menu.night : .day)[keyPath: colour])
  }
}

extension ShapeStyle where Self == HourStyle {
  static var page: HourStyle { HourStyle(colour: \.page) }
  static var words: HourStyle { HourStyle(colour: \.words) }
  static var edge: HourStyle { HourStyle(colour: \.edge) }
}

extension Font {
  /// Names, places, prices and results. Never a whole sentence.
  static func display(_ size: Double, _ style: TextStyle? = .body) -> Font { named("DelaGothicOne-Regular", size, style) }

  static func text(_ size: Double = 17, _ style: TextStyle? = .body, isStrong: Bool = false) -> Font {
    named("Instrument Sans", size, style).weight(isStrong ? .semibold : .regular)
  }

  /// It follows the text size of the system, except over the road, where there is no room for more.
  private static func named(_ name: String, _ size: Double, _ style: TextStyle?) -> Font {
    if let style { .custom(name, size: size, relativeTo: style) } else { .custom(name, fixedSize: size) }
  }

  /// Before anything is shown.
  static func register() {
    for file in Bundle.klippe.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
      CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
    }
  }
}

extension Bundle {
  /// With the typefaces and the pictures of the plates.
  static var klippe: Bundle {
    #if SWIFT_PACKAGE
      .module
    #else
      .main
    #endif
  }
}

extension EnvironmentValues {
  /// How the menus and the numbers lie. `MenuView` and `TopView` measure it.
  @Entry var fit = Fit(width: 1, height: 1)
  /// All of the screen, also under the clock and the line at the bottom.
  @Entry var page = CGRect.zero
}

/// Letters that are larger on a large screen.
private struct Lettering: ViewModifier {
  let font: (Double) -> Font
  @Environment(\.fit) private var fit

  func body(content: Content) -> some View { content.font(font(fit.scale)) }
}

/// What words that stand over the world lie on, since it can be as dark or as light as they are.
private struct Plate: ViewModifier {
  @Environment(\.fit) private var fit

  func body(content: Content) -> some View {
    content
      .foregroundStyle(Color.paleStone)
      .padding(.horizontal, 9 * fit.scale)
      .padding(.vertical, 4 * fit.scale)
      .background(Color.deepWater, in: corners)
      .overlay { corners.strokeBorder(Color.paleStone, lineWidth: 1.5) }
  }
}

extension View {
  func displayFont(_ size: Double, _ style: Font.TextStyle? = .body) -> some View {
    modifier(Lettering { .display(size * $0, style) })
  }

  func textFont(_ size: Double = 17, _ style: Font.TextStyle? = .body, isStrong: Bool = false) -> some View {
    modifier(Lettering { .text(size * $0, style, isStrong: isStrong) })
  }

  func plate() -> some View { modifier(Plate()) }
}

// MARK: Coming and going

extension EnvironmentValues {
  /// What is on the page has not come to its place yet, or has left it. Each thing moves in its own way: over an edge, drawn out,
  /// or turned about where it hangs. Nothing fades, except with Reduce Motion.
  @Entry var isAway = false
}

/// What is put on a page or taken off it is away until then.
struct Away: Transition {
  func body(content: Content, phase: TransitionPhase) -> some View {
    content.transformEnvironment(\.isAway) { if !phase.isIdentity { $0 = true } }
  }
}

/// Over the edge of the page that it is nearest to.
private struct Coming: ViewModifier {
  let edge: Edge
  @Environment(\.isAway) private var isAway
  @Environment(\.accessibilityReduceMotion) private var isStill
  @Environment(\.page) private var page

  func body(content: Content) -> some View {
    content
      .opacity(isStill && isAway ? 0 : 1)
      .visualEffect { [edge = self.edge, page = self.page, isOut = isAway && !isStill] content, place in
        let frame = place.frame(in: .global)
        let way: CGSize = switch edge {
        case .top: CGSize(width: 0, height: page.minY - frame.maxY)
        case .bottom: CGSize(width: 0, height: page.maxY - frame.minY)
        case .leading: CGSize(width: page.minX - frame.maxX, height: 0)
        case .trailing: CGSize(width: page.maxX - frame.minX, height: 0)
        }
        return content.offset(isOut ? way : .zero)
      }
  }
}

/// Turned about where it hangs or stands.
private struct Hung: ViewModifier {
  let edge: UnitPoint
  @Environment(\.isAway) private var isAway
  @Environment(\.accessibilityReduceMotion) private var isStill

  func body(content: Content) -> some View {
    content
      .opacity(isStill && isAway ? 0 : 1)
      .rotation3DEffect(.degrees(isAway && !isStill ? 90 : 0), axis: (x: 1, y: 0, z: 0), anchor: edge, perspective: 0.4)
  }
}

extension View {
  func comes(from edge: Edge) -> some View { modifier(Coming(edge: edge)) }
  func hung(from edge: UnitPoint) -> some View { modifier(Hung(edge: edge)) }
}

/// The corners of all cards, panels and buttons.
let corners = RoundedRectangle(cornerRadius: 12)

/// Draws a short movement from the seconds since it began, and nothing more when it is over. With Reduce Motion it is over at once.
struct Played<Content: View>: View {
  let began: Date?
  let lasts: Double
  @ViewBuilder let content: (Double) -> Content
  @Environment(\.accessibilityReduceMotion) private var isStill
  @State private var ended: Date?

  var body: some View {
    let isOver = isStill || began == ended
    TimelineView(.animation(paused: isOver)) { time in
      content(isOver ? .infinity : began.map { time.date.timeIntervalSince($0) } ?? .infinity)
    }
    .task(id: began) {
      guard let began else { return }
      try? await Task.sleep(for: .seconds(max(0, lasts + began.timeIntervalSinceNow)))
      if !Task.isCancelled { ended = began }
    }
  }
}
