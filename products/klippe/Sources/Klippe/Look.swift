import CoreText
import SwiftUI
import World

extension Color {
  static let deepWater = Color(Brand.deepWater)
  static let paleStone = Color(Brand.paleStone)
  static let lichen = Color(Brand.lichen)

  private init(_ hex: UInt32) {
    self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
  }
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
    #if SWIFT_PACKAGE
      let bundle = Bundle.module
    #else
      let bundle = Bundle.main
    #endif
    for file in bundle.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
      CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
    }
  }
}

/// The corners of all cards, panels and buttons.
let corners = RoundedRectangle(cornerRadius: 12)
