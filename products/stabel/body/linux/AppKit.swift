// Colours and pictures, which the check never looks at, for Linux.
@_exported import Foundation

public struct NSFont {
  public enum Weight { case semibold }
  public static func systemFont(ofSize: CGFloat, weight: Weight) -> NSFont { NSFont() }
}
public struct NSColor: Equatable {
  public static let clear = NSColor(white: 0, alpha: 0), white = NSColor(white: 1, alpha: 1)
  public struct Space { public static let sRGB = Space() }
  var red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat
  public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {
    (self.red, self.green, self.blue, self.alpha) = (red, green, blue, alpha)
  }
  public init(white: CGFloat, alpha: CGFloat) {
    self.init(red: white, green: white, blue: white, alpha: alpha)
  }
  public func usingColorSpace(_ space: Space) -> NSColor? { self }
  public func getRed(
    _ r: inout CGFloat, green: inout CGFloat, blue: inout CGFloat, alpha: inout CGFloat
  ) { (r, green, blue, alpha) = (red, self.green, self.blue, self.alpha) }
}
public struct CGColorSpace {
  public static let sRGB = "", linearGray = ""
  public init?(name: CFString) {}
}
public struct CGBitmapInfo { public init(rawValue: UInt32) {} }
public enum CGImageAlphaInfo: UInt32 { case none = 0, premultipliedLast = 1, noneSkipLast = 5 }
public enum CGColorRenderingIntent { case defaultIntent }
public final class CGDataProvider { public init?(data: CFData) {} }
public typealias CFString = String
public typealias CFData = NSData
public final class CGImage {
  init() {}
  public init?(
    width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int,
    space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: [CGFloat]?,
    shouldInterpolate: Bool, intent: CGColorRenderingIntent
  ) {}
}

/// Draws nothing, and gives a picture back.
public final class CGContext {
  public init?(
    data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int,
    bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32
  ) {}
  public func makeImage() -> CGImage? { CGImage() }
  public func setFillColor(_ colour: CGColor) {}
  public func fill(_ rect: CGRect) {}
  public func addPath(_ path: CGPath) {}
  public func fillPath() {}
  public func saveGState() {}
  public func restoreGState() {}
  public func translateBy(x: CGFloat, y: CGFloat) {}
  public func scaleBy(x: CGFloat, y: CGFloat) {}
  public func drawRadialGradient(
    _ gradient: CGGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint,
    endRadius: CGFloat, options: [Int]
  ) {}
}
public final class CGPath { public init() {} }
public final class CGColor {
  public init(srgbRed: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
}
public typealias CFArray = NSArray
public final class CGGradient {
  public init?(colorsSpace: CGColorSpace?, colors: CFArray, locations: [CGFloat]?) {}
}
