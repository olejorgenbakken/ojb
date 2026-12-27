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
    /// A card on a page that has the colour of a scene.
    static let lit = Color(
      uiColor: UIColor { UIColor(white: 1, alpha: $0.userInterfaceStyle == .dark ? 0.08 : 0.4) })
  #endif
  static let onGo = Color(white: 0.09)
}

extension Font {
  static func sans(_ size: CGFloat, _ style: Font.TextStyle = .body, bold: Bool = false) -> Font {
    size > 34
      ? .system(size: size, weight: bold ? .semibold : .regular, design: .rounded)
      : .system(style, weight: bold ? .semibold : .regular)
  }
}

enum Picture {
  static func named(_ name: String) -> UIImage {
    // The ones in moves/ are heic, since there are hundreds of them.
    let bundle = Bundle.main
    return
      (bundle.url(forResource: name, withExtension: "png")
      ?? bundle.url(forResource: name, withExtension: "heic")).flatMap {
        UIImage(contentsOfFile: $0.path)
      } ?? UIImage()
  }
}
