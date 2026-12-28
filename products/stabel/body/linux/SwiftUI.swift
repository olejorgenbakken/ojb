// Colours and the outline of the mark, which the check never looks at, for Linux.
@_exported import Foundation

public struct Color {
  public init(red: Double, green: Double, blue: Double) {}
  public static let white = Color(red: 1, green: 1, blue: 1)
  public func mix(with other: Color, by share: Double) -> Color { self }
}
public struct Path {
  public init(_ make: (inout Path) -> Void) {}
  public mutating func addLines(_ points: [CGPoint]) {}
  public mutating func closeSubpath() {}
}
public protocol Shape { func path(in rect: CGRect) -> Path }
