/// How the numbers and the menus lie on a screen or in a window. It asks how large it is, and never what it is.
public struct Layout: Equatable, Sendable {
  /// What is above each other on a high screen is beside each other on a wide one.
  public let isWide: Bool
  /// 1 on every iPhone, and up to 1.7 on a large screen that is further away.
  public let scale: Double

  /// In points.
  public init(width: Double, height: Double) {
    isWide = width > height
    scale = max(1, min(1.7, min(width, height) / 640))
  }
}
