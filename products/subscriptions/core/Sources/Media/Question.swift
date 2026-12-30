public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// What Trakt is asked to find suggestions.
public struct Question: Identifiable, Sendable {
  enum Part {
    case related(Work)
    case makers(Work)
    case series(Work)
    case groups(Work)
    case studios(Work)
    /// One that is only known by its number at IMDb.
    case title(String)
    /// What is in the list of a lead.
    case list(Lead, Work.Kind)
  }

  /// What the answer is kept under.
  public let id: String
  public let request: URLRequest
  private let part: Part

  /// What tells the genres and the country of a title.
  public static func groups(of work: Work) -> Question? { Question(.groups(work)) }

  /// - Parameter fame: what is less known is further back in the longest lists.
  init?(_ part: Part, _ fame: Following.Fame = .mixed) {
    self.part = part
    let request: URLRequest?
    switch part {
    case .related(let work): (id, request) = ("related \(work.id)", Trakt.related(to: work))
    // The same with "makers", until there were writers.
    case .makers(let work): (id, request) = ("people \(work.id)", Trakt.people(of: work))
    case .series(let work): (id, request) = ("series \(work.id)", Trakt.officialLists(of: work))
    // It was "groups" until there were subgenres, and "details" until there were channels and languages, so that
    // what was kept before is asked for again.
    case .groups(let work): (id, request) = ("about \(work.id)", Trakt.details(of: work))
    case .studios(let work): (id, request) = ("studios \(work.id)", Trakt.studios(of: work))
    case .title(let number): (id, request) = ("imdb \(number)", Shared.imdb(number).request)
    case .list(let lead, let kind):
      let page = fame == .lesserKnown && [.genre, .decade].contains(lead.kind) ? 5 : 1
      id = "list \(lead.id) \(kind.rawValue) \(page)"
      switch lead.kind {
      case .title: request = nil
      case .series: request = Int(lead.number).map(Trakt.titles(inList:))
      case .director, .creator, .writer, .cinematographer, .composer, .actor, .person:
        request = Int(lead.number).map {
          Trakt.titles(of: Trakt.Person(id: $0, name: lead.name), kind)
        }
      default: request = lead.group.map { Trakt.list(kind, in: $0, page: page) }
      }
    }
    guard let request else { return nil }
    self.request = request
  }

  /// Where the pictures of those who made a title are.
  public func portraits(in data: Data) -> [String: URL?] {
    guard case .makers = part else { return [:] }
    return (try? Trakt.portraits(in: data)) ?? [:]
  }

  /// - Returns: what to keep, and the titles with the addresses of their posters.
  public func read(_ data: Data, now: Date) throws -> (Answer, [Trakt.Listed]) {
    var titles: [Trakt.Listed] = []
    var leads: [Lead] = []
    switch part {
    case .related(let work): titles = try Trakt.listed(work.kind, in: data).compactMap(\.self)
    case .makers(let work): leads = try Trakt.makers(of: work.kind, in: data)
    case .studios: leads = try Trakt.studios(in: data)
    case .series: leads = try Trakt.seriesOfFilms(in: data).map { [$0] } ?? []
    case .groups:
      let details = try Trakt.details(in: data)
      leads = (details.genres ?? []).map { Lead(.genre, $0, $0) }
      leads += (details.subgenres ?? []).map { Lead(.subgenre, $0, $0) }
      if let country = details.country { leads.append(Lead(.country, country, country)) }
      if let channel = details.channel { leads.append(Lead(.channel, channel, channel)) }
      if let language = details.language { leads.append(Lead(.language, language, language)) }
    case .title(let number):
      // The number of an episode gives its series, which is another title.
      titles = try Trakt.listed(in: data).compactMap(\.self)
        .filter { $0.work.numbers[.imdb] == number && $0.votes >= 100 }
    case .list(let lead, let kind):
      if lead.isPerson {
        titles = try Trakt.titles(kind, in: data)
          .filter { title in
            if lead.kind == .actor { return title.roles.contains("acting") }
            return lead.kind.jobs.map { !$0.names.isDisjoint(with: title.jobs) } ?? true
          }
          .sorted { $0.votes > $1.votes }
      } else {
        titles = try Trakt.listed(kind, in: data).compactMap(\.self)
      }
      if let group = lead.group { titles.removeAll { !group.holds($0) } }
      // Without this, a person's short films and what is not made yet come too.
      if lead.kind != .series { titles.removeAll { $0.votes < 100 } }
    }
    let found = titles.map {
      Answer.Found(
        work: $0.work, votes: $0.votes, genres: $0.genres, subgenres: $0.subgenres,
        country: $0.country, channel: $0.channel, language: $0.language,
        certification: $0.details?.certification ?? "")
    }
    return (Answer(asked: now, leads: leads, found: found), titles)
  }
}

/// What Trakt answered, as it is kept in the cache.
public struct Answer: Codable, Equatable, Sendable {
  struct Found: Codable, Equatable, Sendable {
    let work: Work
    /// How many have rated it at Trakt, which follows how many have seen it.
    let votes: Int
    var genres: [String] = []
    /// Nothing in an answer from before they were read.
    var subgenres: [String]?
    var country: String?
    var channel: String?
    var language: String?
    /// The age rating. Empty when Trakt has none, and nothing in an answer from before it was read.
    var certification: String?
  }

  public let asked: Date
  var leads: [Lead] = []
  var found: [Found] = []

  /// One from before subgenres were read is used until there is a new one.
  var isWhole: Bool { found.allSatisfy { $0.subgenres != nil } }

  /// One from before age ratings were read is good enough until there is a limit.
  func isWhole(within limit: AgeLimit) -> Bool {
    isWhole
      && found.allSatisfy { $0.certification != nil || !limit.isSet(for: $0.work.kind) }
  }

  /// - Returns: that Trakt has nothing.
  public static func nothing(now: Date) -> Answer { Answer(asked: now) }
}
