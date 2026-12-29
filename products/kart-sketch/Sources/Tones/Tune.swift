/// The music, in eighths, eight bars long. An octave starts on A: capitals are the low one. The five
/// notes are D, E, F, A and B, and the gaps between them do the sneaking.
///
/// 86 beats a minute, so that a jump on level ground lasts one beat.
struct Tune {
  /// Samples in a sixteenth.
  static let step = 60 * Int(rate) / 86 / 4
  static let length = 128

  private let low = notes("D..a..d. D..b.a.. F..a..e. E..b.... D.a..b.. F..b..a. A..E..b. B.A.....")
  private let high = notes(
    "..D.F..E ....B... ..b.a..F .E...... ..D.F.E. .a..b... ..d.b.a. ..E.B...")

  /// Semitones from D for each eighth, and nothing where it rests.
  private static func notes(_ text: String) -> [Float?] {
    let semitones: [Character: Float] = [
      "A": -5, "B": -3, "D": 0, "E": 2, "F": 3, "a": 7, "b": 9, "d": 12, "e": 14, "f": 15,
    ]
    return text.filter { $0 != " " }.map { semitones[$0] }
  }

  func low(at sixteenth: Int) -> Float? { sixteenth % 2 == 0 ? low[sixteenth / 2] : nil }
  func high(at sixteenth: Int) -> Float? { sixteenth % 2 == 0 ? high[sixteenth / 2] : nil }
  /// The first note of the bar.
  func root(at sixteenth: Int) -> Float { low[sixteenth / 16 * 8] ?? 0 }
}
