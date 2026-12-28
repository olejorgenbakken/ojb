#if canImport(SwiftUI)
import CoreText
import SwiftUI

extension Bundle {
  /// Holds the colours: `Color("fg-muted", bundle: .tokens)`.
  public static let tokens = Bundle.module
}

/// The five sizes. Each takes its size from a system text style, so Dynamic
/// Type keeps working. typography.md, platforms.md
public enum TextStep: CaseIterable, Sendable {
  case xs, sm, base, lg, xl

  var style: Font.TextStyle {
    switch self {
    case .xs: .caption
    case .sm: .subheadline
    case .base: .body
    case .lg: .title2
    case .xl: .largeTitle
    }
  }

  var leading: CGFloat {
    switch self {
    case .xs, .sm, .base: 1.6
    case .lg, .xl: 1.15
    }
  }

  @MainActor var font: Font {
    .custom(instrumentSans, size: systemFont(style).pointSize, relativeTo: style)
  }
}

/// Air as a ratio of the body size: `@Space(.md) private var gap`.
/// form-space-motion.md
@propertyWrapper
public struct Space: DynamicProperty {
  public enum Step: CGFloat, CaseIterable, Sendable {
    case xs2 = 0.25
    case xs = 0.5
    case sm = 0.75
    case md = 1.25
    case lg = 2
    case xl = 3.25
  }

  @ScaledMetric private var points: CGFloat

  @MainActor public init(_ step: Step) {
    _points = ScaledMetric(
      wrappedValue: step.rawValue * systemFont(.body).pointSize,
      relativeTo: .body
    )
  }

  public var wrappedValue: CGFloat { points }
}

extension View {
  /// Size, leading and one of the two weights, which are never chosen apart.
  public func step(_ step: TextStep, emphasis: Bool = false) -> some View {
    font(step.font.weight(emphasis ? .medium : .regular))
      .lineHeight(.multiple(factor: step.leading))
  }

  /// Goes on the root view of every window. The taste check requires it.
  public func tasteRoot() -> some View {
    registerInstrumentSans
    return
      root
      .foregroundStyle(Color("fg", bundle: .tokens))
      .tint(Color("fg", bundle: .tokens))
      .background(Color("bg", bundle: .tokens))
  }
}

extension View {
  #if os(macOS)
    /// Rows, menus and buttons on a Mac are one line, and centre it by the
    /// typeface's own height. Running text asks for `step(.base)`.
    fileprivate var root: some View { font(TextStep.base.font) }
  #else
    fileprivate var root: some View { step(.base) }
  #endif
}

let instrumentSans = "Instrument Sans"

/// Evaluated once, because a global is.
@MainActor let registerInstrumentSans: Void = {
  guard let url = Bundle.module.url(forResource: "InstrumentSans", withExtension: "ttf"),
    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
  else {
    preconditionFailure("InstrumentSans.ttf is missing from the OJBTokens bundle")
  }
  #if canImport(UIKit)
    // SwiftUI has no way to set the typeface of a navigation title.
    let bar = UINavigationBar.appearance()
    bar.largeTitleTextAttributes = [.font: titleFont(.largeTitle)]
    bar.titleTextAttributes = [.font: titleFont(.headline)]
  #endif
}()

#if canImport(UIKit)
  @MainActor private func titleFont(_ style: UIFont.TextStyle) -> UIFont {
    let size = UIFont.preferredFont(forTextStyle: style, compatibleWith: unscaled).pointSize
    let descriptor = UIFontDescriptor(fontAttributes: [
      .family: instrumentSans, .face: "Medium",
    ])
    return UIFontMetrics(forTextStyle: style)
      .scaledFont(for: UIFont(descriptor: descriptor, size: size))
  }

  private let unscaled = UITraitCollection(preferredContentSizeCategory: .large)

  /// The size before Dynamic Type, which `relativeTo:` then applies.
  @MainActor func systemFont(_ style: Font.TextStyle) -> UIFont {
    let native: UIFont.TextStyle =
      switch style {
      case .caption: .caption1
      case .subheadline: .subheadline
      case .title2: .title2
      case .largeTitle: .largeTitle
      default: .body
      }
    return .preferredFont(forTextStyle: native, compatibleWith: unscaled)
  }
#else
  func systemFont(_ style: Font.TextStyle) -> NSFont {
    let native: NSFont.TextStyle =
      switch style {
      case .caption: .caption1
      case .subheadline: .subheadline
      case .title2: .title2
      case .largeTitle: .largeTitle
      default: .body
      }
    return .preferredFont(forTextStyle: native)
  }
#endif
#endif
