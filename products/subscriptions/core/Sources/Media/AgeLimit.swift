/// The highest age rating of films and of series that may be suggested, in the numbers of Screen
/// Time. 1000 is no limit, and 0 lets nothing through.
public struct AgeLimit: Equatable, Sendable {
  private let film: Int
  private let series: Int

  public init(film: Int = 1000, series: Int = 1000) {
    self.film = film
    self.series = series
  }

  public var isSet: Bool { isSet(for: .film) || isSet(for: .series) }

  func isSet(for kind: Work.Kind) -> Bool { number(for: kind) < 1000 }

  /// - Parameter certification: as Trakt writes it. One that is missing, `NR`, or not in the lists
  ///   below can be anything, so with a limit it is not let through.
  func allows(_ certification: String?, for kind: Work.Kind) -> Bool {
    guard isSet(for: kind) else { return true }
    let numbers = kind == .series ? Self.ofSeries : Self.ofFilms
    return certification.flatMap { numbers[$0] }.map { $0 <= number(for: kind) } ?? false
  }

  private func number(for kind: Work.Kind) -> Int {
    switch kind {
    case .film: film
    case .series: series
    case .game, .artist, .album, .song: 1000
    }
  }

  /// <https://developer.apple.com/documentation/managedsettings/mediasettings/maximummovierating-swift.property>
  private static let ofFilms = ["G": 100, "PG": 200, "PG-13": 300, "R": 400, "NC-17": 500]
  /// <https://developer.apple.com/documentation/managedsettings/mediasettings/maximumtvshowrating-swift.property>
  private static let ofSeries = [
    "TV-Y": 100, "TV-Y7": 200, "TV-G": 300, "TV-PG": 400, "TV-14": 500, "TV-MA": 600,
  ]
}
