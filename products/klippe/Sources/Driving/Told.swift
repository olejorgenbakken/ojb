/// What is said while driving to somebody who does not see the windsock: the wind in the next jump, and the parts that are
/// left. Only what is new, and nothing twice.
public struct Told: Equatable, Sendable {
  /// Metres a second the wind must have changed by to be told of again, when it blows the same way.
  static let step = 2

  private var wind = 0
  private var parts: Int?

  public init() {}

  /// In the order they are to be said.
  public mutating func follow(_ game: Game) -> [String] {
    var words: [String] = []
    if let parts, parts != game.parts { words.append(Self.words(parts: game.parts)) }
    parts = game.parts
    // The one in this jump was told of before it.
    let now = Int(game.wind.rounded())
    if game.isOnPlatform, now != wind, now.signum() != wind.signum() || abs(now - wind) >= Self.step {
      words.append(Self.words(wind: now))
      wind = now
    }
    return words
  }

  /// In whole metres a second to the right.
  public static func words(wind: Int) -> String {
    wind == 0 ? "No wind" : "Wind \(abs(wind)) to the \(wind > 0 ? "right" : "left")"
  }

  public static func words(parts: Int) -> String {
    switch parts {
    case 0: "No parts left"
    case 1: "Last part"
    default: "\(parts) parts left"
    }
  }
}
