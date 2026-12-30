import SwiftUI

#if !os(watchOS)
  extension Color {
    /// A card on a page that has the colour of a scene.
    static let lit = Color(
      uiColor: UIColor { @Sendable in
        UIColor(white: 1, alpha: $0.userInterfaceStyle == .dark ? 0.08 : 0.4)
      })
  }
#endif

extension Font {
  static func sans(_ size: CGFloat, _ style: Font.TextStyle = .body, bold: Bool = false) -> Font {
    size > 34
      ? .system(size: size, weight: bold ? .semibold : .regular, design: .rounded)
      : .system(style, weight: bold ? .semibold : .regular)
  }
}

enum Picture {
  /// They are read again each time a page is drawn, so they are kept while there is room.
  private static let kept = NSCache<NSString, UIImage>()
  static func named(_ name: String) -> UIImage {
    if let image = kept.object(forKey: name as NSString) { return image }
    let image = read(name)
    kept.setObject(image, forKey: name as NSString)
    return image
  }
  private static func read(_ name: String) -> UIImage {
    url(name).flatMap { UIImage(contentsOfFile: $0.path) } ?? UIImage()
  }
  static func url(_ name: String) -> URL? {
    // The ones in moves/ are heic, since there are hundreds of them.
    ["png", "jpg", "heic"].lazy
      .compactMap { Bundle.main.url(forResource: name, withExtension: $0) }.first
  }
}
