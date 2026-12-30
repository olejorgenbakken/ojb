import Foundation

/// Words stand right on the sky of a picture of a track, at its top. The sky is made darker or lighter there, only as much
/// as they need, so that they are read at any time of the day and in any weather.
public enum Ink: Sendable {
  case light, dark

  /// The same as on the page around the picture.
  public init(isNight: Bool) { self = isNight ? .light : .dark }

  /// How much of the height the words need, and where the sky is as it was again.
  private static let height = (words: 0.4, end: 0.75)

  /// `pixels` are four bytes each: blue, green, red, and one that is not used.
  public func prepare(_ pixels: inout [UInt8], width: Int, height: Int) {
    let lines = Int(Double(height) * Self.height.words)
    var seen: [SIMD3<Double>] = []
    for y in stride(from: 0, to: lines, by: 8) {
      for x in stride(from: 0, to: width / 2, by: 8) {
        let at = (y * width + x) * 4
        seen.append([Double(pixels[at]), Double(pixels[at + 1]), Double(pixels[at + 2])] / 255)
      }
    }
    // Seven times as dark as pale stone, or as light as deep water.
    func canBeRead(on sky: SIMD3<Double>) -> Bool { self == .light ? Self.brightness(sky) <= 0.072 : Self.brightness(sky) >= 0.452 }
    let goal = self == .light ? 0.0 : 1
    // The least that is enough for all but a few pixels.
    let share = stride(from: 0.0, to: 1, by: 0.02).first { share in
      seen.count { !canBeRead(on: $0 + (SIMD3(repeating: goal) - $0) * share) } * 100 <= seen.count
    } ?? 1
    guard share > 0 else { return }
    let end = Int(Double(height) * Self.height.end)
    for y in 0..<end {
      let past = max(0, Double(y - lines) / Double(end - lines))
      let much = share * (1 - past * past * (3 - 2 * past))
      for at in stride(from: y * width * 4, to: (y + 1) * width * 4, by: 4) {
        for colour in at..<(at + 3) { pixels[colour] = UInt8(Double(pixels[colour]) * (1 - much) + goal * 255 * much) }
      }
    }
  }

  /// From 0 to 1, as WCAG counts it.
  static func brightness(_ colour: SIMD3<Double>) -> Double {
    func linear(_ one: Double) -> Double { one <= 0.04045 ? one / 12.92 : pow((one + 0.055) / 1.055, 2.4) }
    return 0.0722 * linear(colour.x) + 0.7152 * linear(colour.y) + 0.2126 * linear(colour.z)
  }
}
