/// One kind at a time. It is steady, and changes only between tracks or with a way whose sign says so.
public enum Weather: String, CaseIterable, Codable, Sendable {
  case clear
  /// The road is slippery.
  case rain
  /// Only the nearest road is seen.
  case dust
  /// Hot air lifts the car, so jumps are longer.
  case heat
  /// The wind is much stronger.
  case windy

  public var title: String { rawValue.uppercased() }

  /// Clear on every third track.
  static func draw(using random: inout SeededRandom) -> Weather {
    let kinds: [Weather] = [.clear, .clear, .rain, .dust, .heat, .windy]
    return kinds.randomElement(using: &random)!
  }
}
