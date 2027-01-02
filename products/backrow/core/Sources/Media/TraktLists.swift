public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// Trakt's public lists.
extension Trakt {
  /// A title in one of the lists, with what tells which groups it is in.
  public struct Listed: Equatable, Identifiable, Sendable {
    public var id: Work.ID { work.id }
    public let work: Work
    /// As Trakt writes them in an address, such as `science-fiction`.
    public let genres: [String]
    public let subgenres: [String]
    /// Two small letters.
    public let country: String?
    public let channel: String?
    public let language: String?
    /// What a person did on it, such as `acting` or `directing`. Only in the list of a person.
    public internal(set) var roles: [String] = []
    /// The same in more detail, such as `Director of Photography`.
    var jobs: Set<String> = []
    public let poster: URL?
    /// How many have rated it.
    let votes: Int
    /// What its own page says of it. A list has it too, so the page can start with it.
    public let details: Details?

    init(
      work: Work, genres: [String] = [], subgenres: [String] = [], country: String? = nil,
      channel: String? = nil, language: String? = nil,
      poster: URL? = nil,
      votes: Int = 0, details: Details? = nil
    ) {
      self.work = work
      self.genres = genres
      self.subgenres = subgenres
      self.country = country
      self.channel = channel
      self.language = language
      self.poster = poster
      self.votes = votes
      self.details = details
    }
  }

  public struct Genre: Decodable, Hashable, Sendable {
    public let name: String
    public let slug: String
  }

  /// The most watched of all time, all of them or in a group.
  ///
  /// The list of the popular is another: without years it only has titles from this year, so there
  /// was one film from Norway. Tried on 2026-12-29.
  public static func list(_ kind: Work.Kind, in group: Group, page: Int) -> URLRequest {
    var query = [
      URLQueryItem(name: "extended", value: "full"), URLQueryItem(name: "page", value: "\(page)"),
      URLQueryItem(name: "limit", value: "100"),
    ]
    if let genre = group.genre { query.append(URLQueryItem(name: "genres", value: genre)) }
    if let subgenre = group.subgenre {
      query.append(URLQueryItem(name: "subgenres", value: subgenre))
    }
    if let decade = group.decade {
      query.append(URLQueryItem(name: "years", value: "\(decade)-\(decade + 9)"))
    }
    if let country = group.country {
      query.append(URLQueryItem(name: "countries", value: country))
    }
    // The number of a studio, as `studio_ids`, gives the whole list. Tried on 2026-12-30.
    // And so does `network_ids`.
    if let channel = group.channel {
      // Two of the largest have another name in the filter than on their series.
      let names = ["Prime Video": "Amazon", "Apple TV": "Apple TV+"]
      query.append(URLQueryItem(name: "networks", value: names[channel] ?? channel))
    }
    if let language = group.language {
      // A title is there when the language is spoken in it, so without this the French are lost among
      // the American.
      query.append(
        URLQueryItem(name: "languages", value: language == "en" ? "en" : "\(language),-en"))
    }
    if let studio = group.studio { query.append(URLQueryItem(name: "studios", value: studio)) }
    return request("\(kind == .series ? "shows" : "movies")/watched/all", query)
  }

  /// Asks for the genres of films, or of series, and for the subgenres of each.
  public static func genres(of kind: Work.Kind) -> URLRequest {
    request(
      "genres/\(kind == .series ? "shows" : "movies")",
      [URLQueryItem(name: "extended", value: "subgenres")])
  }

  public static func genres(in answer: Data) throws -> [Genre] {
    try decoder.decode([Genre].self, from: answer)
  }

  /// All of them, from the same answer. One can be in several genres.
  public static func subgenres(in answer: Data) throws -> [Genre] {
    struct Parent: Decodable { let subgenres: [Genre]? }
    return try decoder.decode([Parent].self, from: answer).flatMap { $0.subgenres ?? [] }
      .filter { isShown($0.slug) }
  }

  /// Asks for what is like a film or a series. Nothing when Trakt does not know it.
  public static func related(to work: Work) -> URLRequest? {
    guard let path = details(of: work)?.url?.path() else { return nil }
    return request(
      "\(path.dropFirst())/related",
      [URLQueryItem(name: "extended", value: "full"), URLQueryItem(name: "limit", value: "20")])
  }

  /// Asks which of Trakt's own lists a film is in. A series of films has one there.
  public static func officialLists(of film: Work) -> URLRequest? {
    guard film.kind == .film, let path = details(of: film)?.url?.path() else { return nil }
    return request(
      "\(path.dropFirst())/lists/official", [URLQueryItem(name: "limit", value: "100")])
  }

  /// The series of films, as "James Bond". Prizes and lists of the best are there too, so it is one
  /// that is called a collection and is short.
  public static func seriesOfFilms(in answer: Data) throws -> Lead? {
    struct List: Decodable {
      struct Numbers: Decodable { let trakt: Int }
      let name: String
      let itemCount: Int
      let ids: Numbers
    }
    let end = " collection"
    let found = try decoder.decode([List].self, from: answer).filter {
      $0.name.lowercased().hasSuffix(end) && (2...40).contains($0.itemCount)
    }
    return found.max { $0.itemCount < $1.itemCount }.map {
      Lead(.series, String($0.ids.trakt), String($0.name.dropLast(end.count)))
    }
  }

  public static func titles(inList number: Int) -> URLRequest {
    request(
      "lists/\(number)/items/movies",
      [URLQueryItem(name: "extended", value: "full"), URLQueryItem(name: "limit", value: "100")])
  }

  /// What is in a list, or what a search found. One that cannot be read is left out, since there are many others.
  ///
  /// - Parameter kind: what was asked for, since some lists do not say it. A search does.
  /// - Returns: nothing at all only when the list is at its end.
  public static func listed(_ kind: Work.Kind? = nil, in answer: Data) throws -> [Listed?] {
    try decoder.decode([Entry].self, from: answer).map { entry in
      guard let title = entry.title, let kind = entry.kind ?? kind else { return nil }
      return Listed(title, kind)
    }
  }

  struct Entry: Decodable {
    struct Title: Decodable {
      let media: Media
      let genres: [String]?
      let subgenres: [String]?
      let country: String?
      let votes: Int?
      let pictures: Pictures
      let details: Details?

      init(from decoder: any Decoder) throws {
        media = try Media(from: decoder)
        let parts = try? decoder.container(keyedBy: Key.self)
        genres = try? parts?.decode([String].self, forKey: .genres)
        subgenres = (try? parts?.decode([String].self, forKey: .subgenres))?.filter(Trakt.isShown)
        country = try? parts?.decode(String.self, forKey: .country)
        votes = try? parts?.decode(Int.self, forKey: .votes)
        pictures = try Pictures(from: decoder)
        var details = try? Details(from: decoder)
        details?.picture = pictures.wide
        self.details = details
      }
    }
    enum Key: CodingKey { case movie, show, jobs, genres, subgenres, country, votes }
    let kind: Work.Kind?
    let title: Title?
    /// Only in the list of a person.
    let jobs: [String]

    /// The title itself in some lists, and with a count or its kind beside it in others.
    init(from decoder: any Decoder) {
      let parts = try? decoder.container(keyedBy: Key.self)
      jobs = (try? parts?.decode([String].self, forKey: .jobs)) ?? []
      if let movie = try? parts?.decode(Title.self, forKey: .movie) {
        (kind, title) = (.film, movie)
      } else if let show = try? parts?.decode(Title.self, forKey: .show) {
        (kind, title) = (.series, show)
      } else {
        (kind, title) = (nil, try? Title(from: decoder))
      }
    }
  }
}

extension Trakt.Listed {
  init(_ title: Trakt.Entry.Title, _ kind: Work.Kind) {
    self.init(
      work: Work(title.media, kind: kind), genres: title.genres ?? [],
      subgenres: title.subgenres ?? [], country: title.country, channel: title.details?.channel,
      language: title.details?.language,
      poster: title.pictures.poster, votes: title.votes ?? 0, details: title.details)
  }
}
