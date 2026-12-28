// Colours and pictures, which the check never looks at, for Linux.
@_exported import Foundation

public struct NSColor: Equatable {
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
  public static let sRGB = ""
  public init?(name: String) {}
}
public struct CGBitmapInfo { public init(rawValue: UInt32) {} }
public enum CGImageAlphaInfo: UInt32 { case premultipliedLast = 1, noneSkipLast = 5 }
public enum CGColorRenderingIntent { case defaultIntent }
public final class CGDataProvider { public init?(data: CFData) {} }
public typealias CFData = NSData
public final class CGImage {
  public init?(
    width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int,
    space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider, decode: [CGFloat]?,
    shouldInterpolate: Bool, intent: CGColorRenderingIntent
  ) {}
}
