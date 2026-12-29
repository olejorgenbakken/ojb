/// A film, a game or another thing there can be facts about.
public struct Work: Codable, Hashable, Identifiable, Sendable {
  public enum Kind: String, Codable, Sendable {
    case film, series, episode, game, artist, album, song
  }

  /// Where an episode belongs, so that a day can show one line for each series.
  public struct Episode: Codable, Hashable, Sendable {
    public let series: Work.ID
    public let season: Int, number: Int

    public init(series: Work.ID, season: Int, number: Int) {
      self.series = series
      self.season = season
      self.number = number
    }
  }

  public let id: String
  public let kind: Kind
  /// Not there for works from Apple Music, which may not be saved.
  public var title: String?
  public var year: Int?
  /// Only for an episode.
  public var episode: Episode?
  /// What it is called at each service, such as `tt0000001` at IMDb.
  public var numbers: [Service: String]

  public init(
    id: String, kind: Kind, title: String? = nil, year: Int? = nil, episode: Episode? = nil,
    numbers: [Service: String] = [:]
  ) {
    self.id = id
    self.kind = kind
    self.title = title
    self.year = year
    self.episode = episode
    self.numbers = numbers
  }
}

public enum Service: String, CaseIterable, Codable, CodingKeyRepresentable, Sendable {
  case trakt, imdb, letterboxd, steam, igdb, retroAchievements, appleMusic, listenBrainz
}
