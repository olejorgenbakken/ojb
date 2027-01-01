/// What is said while driving to somebody who does not see the windsock: the wind in the next jump, and what a fall took. Only what is new, and nothing twice.
public struct Told: Equatable, Sendable {
  /// Metres a second the wind must have changed by to be told of again, when it blows the same way.
  static let step = 2

  private var wind = 0
  private var falls: Int?

  public init() {}

  /// In the order they are to be said.
  public mutating func follow(_ game: Game) -> [String] {
    var words: [String] = []
    if let falls, game.tally.falls > falls { words.append(Self.words(after: game)) }
    falls = game.tally.falls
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

  /// After a fall that is not the last.
  static func words(after game: Game) -> String {
    game.status == .over ? "The run is over" : game.tally.isBroke && game.nuts + game.tally.earned == 0 && game.tally.times == Feel.firstTimes ? "No nuts left" : words(revs: game.tally.times)
  }

  public static func words(revs: Double) -> String { "Revs \(revs.formatted())" }
}
