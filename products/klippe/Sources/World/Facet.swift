/// One flat face of something in the menus that looks solid, as it is seen from the front.
public struct Facet: Sendable {
  /// From the middle, to the right and up.
  public let points: [SIMD2<Float>]
  /// Red, green and blue.
  public let colour: SIMD3<Float>
}
