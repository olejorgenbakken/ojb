/// A film, a game or another thing there can be facts about.
public struct Work: Codable, Hashable, Identifiable, Sendable {
  public enum Kind: String, Codable, Sendable {
    case film, series, episode, game, artist, album, song
  }

  public let id: String
  public let kind: Kind
  /// Not there for works from Apple Music, which may not be saved.
  public var title: String?
  public var year: Int?
  /// What it is called at each service, such as `tt0110912` at IMDb.
  public var numbers: [Service: String]

  public init(
    id: String, kind: Kind, title: String? = nil, year: Int? = nil, numbers: [Service: String] = [:]
  ) {
    self.id = id
    self.kind = kind
    self.title = title
    self.year = year
    self.numbers = numbers
  }
}

public enum Service: String, Codable, CodingKeyRepresentable, Sendable {
  case trakt, imdb, letterboxd, steam, igdb, retroAchievements, appleMusic, listenBrainz
}
