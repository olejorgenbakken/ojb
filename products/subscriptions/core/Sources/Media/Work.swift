/// A film, a game or another thing there can be facts about.
public struct Work: Codable, Hashable, Identifiable, Sendable {
  public enum Kind: String, Codable, Sendable {
    case film, series, game, artist, album, song
  }

  public let id: String
  public let kind: Kind
  /// Not there for works from Apple Music, which may not be saved.
  public var title: String?
  public var year: Int?
  /// What it is called at each service, such as `tt0000001` at IMDb.
  public var numbers: [Service: String]

  public init(
    id: String, kind: Kind, title: String? = nil, year: Int? = nil,
    numbers: [Service: String] = [:]
  ) {
    self.id = id
    self.kind = kind
    self.title = title
    self.year = year
    self.numbers = numbers
  }
}

public enum Service: String, CaseIterable, Codable, CodingKeyRepresentable, Sendable {
  case trakt, imdb, letterboxd, steam, igdb, retroAchievements, appleMusic, listenBrainz
}

extension Work {
  struct Number: Hashable {
    let kind: Kind, service: Service, value: String
  }

  var places: [Number] {
    numbers.map { Number(kind: kind, service: $0.key, value: $0.value) }
  }

  /// One id for all works that are the same thing: the same kind, and the same number at a service.
  static func same(in works: [Work]) -> [Work.ID: Work.ID] {
    var parents: [Work.ID: Work.ID] = [:]
    func first(_ id: Work.ID) -> Work.ID {
      var id = id
      while let parent = parents[id], parent != id { id = parent }
      return id
    }
    var known: [Number: Work.ID] = [:]
    for work in works {
      for number in work.places {
        let one = first(known[number] ?? work.id)
        let other = first(work.id)
        parents[max(one, other)] = min(one, other)
        known[number] = work.id
      }
    }
    return Dictionary(works.map { ($0.id, first($0.id)) }) { one, _ in one }
  }
}
