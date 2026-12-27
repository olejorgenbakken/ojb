import CoreText
import SwiftUI

extension Color {
  #if os(watchOS)
    static let go = Color(red: 0.29, green: 0.84, blue: 0.43)
  #else
    static let go = Color(
      uiColor: UIColor {
        $0.userInterfaceStyle == .dark
          ? UIColor(red: 0.29, green: 0.84, blue: 0.43, alpha: 1)
          : UIColor(red: 0.10, green: 0.62, blue: 0.30, alpha: 1)
      })
  #endif
  static let onGo = Color(white: 0.09)
}

enum Look {
  static let ready: Void = {
    let url = Bundle.main.url(forResource: "InstrumentSans", withExtension: "ttf")!
    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
  }()
}

extension Font {
  static func sans(_ size: CGFloat, _ style: Font.TextStyle = .body, bold: Bool = false) -> Font {
    if UserDefaults.standard.string(forKey: "face") == "sans" {
      return .custom("Instrument Sans", size: size, relativeTo: style).weight(
        bold ? .medium : .regular)
    }
    return size > 34
      ? .system(size: size, weight: bold ? .semibold : .regular, design: .rounded)
      : .system(style, weight: bold ? .semibold : .regular)
  }
}

enum Picture {
  static func named(_ name: String) -> UIImage {
    Bundle.main.url(forResource: name, withExtension: "png").flatMap {
      UIImage(contentsOfFile: $0.path)
    } ?? UIImage()
  }
}
