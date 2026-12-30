public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// What Trakt says of one title and of one person.
extension Trakt {
  public struct Details: Decodable, Equatable, Sendable {
    public let overview: String?
    public let runtime: Int?
    /// Two small letters, as the language is.
    public let country: String?
    /// The one it was made in. Trakt has `xx` when nobody speaks.
    public var language: String? { spoken == "xx" ? nil : spoken }
    private let spoken: String?
    public let genres: [String]?
    /// Finer than genres, such as `time-travel`. Four is usual, and some have more than twenty.
    public var subgenres: [String]? { named?.filter(Trakt.isShown) }
    private let named: [String]?
    /// Where a series was first shown, such as `HBO`.
    public let channel: String?
    /// The age limit where it was made, such as `PG-13`.
    public let certification: String?
    /// What everybody at Trakt has given it, of ten. Zero when nobody has.
    public let rating: Double?
    /// Where the wide picture is.
    public internal(set) var picture: URL?
    /// An address, often at YouTube.
    let trailer: String?

    enum CodingKeys: String, CodingKey {
      case overview, runtime, country, genres, certification, rating, trailer
      case named = "subgenres"
      case channel = "network"
      case spoken = "language"
    }

    /// Only a page that opens in the browser.
    public var trailerPage: URL? {
      trailer.flatMap { URL(string: $0) }.flatMap { $0.scheme == "https" ? $0 : nil }
    }
  }

  public struct Person: Hashable, Identifiable, Sendable {
    /// The number at Trakt.
    public let id: Int
    public let name: String

    public init(id: Int, name: String) {
      self.id = id
      self.name = name
    }
  }

  /// Somebody who worked on a title, and all they did there.
  public struct Credit: Hashable, Identifiable, Sendable {
    public var id: Int { person.id }
    public let person: Person
    /// The names of characters and jobs, as Trakt writes them.
    public internal(set) var work: [String]
  }

  public struct Season: Equatable, Identifiable, Sendable {
    public var id: Int { number }
    /// Zero is what stands outside the seasons.
    public let number: Int
    public let episodes: Int
  }

  /// The erotic subgenres are not in the app, for the age rating in the App Store. Their titles are.
  static func isShown(_ subgenre: String) -> Bool {
    !["ecchi", "pink-film", "sexploitation"].contains(subgenre)
  }

  /// Reads the answer to ``details(of:)``.
  public static func details(in answer: Data) throws -> Details {
    var details = try decoder.decode(Details.self, from: answer)
    details.picture = try decoder.decode(Pictures.self, from: answer).wide
    return details
  }

  /// Asks who worked on a title. Nothing when Trakt does not know it.
  public static func people(of work: Work) -> URLRequest? { part("people", of: work) }

  public static func studios(of work: Work) -> URLRequest? { part("studios", of: work) }

  /// Only a series has them.
  public static func seasons(of work: Work) -> URLRequest? {
    work.kind == .series ? part("seasons", of: work, [full]) : nil
  }

  /// Asks for the films, or the series, that a person worked on.
  public static func titles(of person: Person, _ kind: Work.Kind) -> URLRequest {
    request("people/\(person.id)/\(kind == .series ? "shows" : "movies")", [full])
  }

  private static var full: URLQueryItem { URLQueryItem(name: "extended", value: "full") }

  private static func part(
    _ name: String, of work: Work, _ query: [URLQueryItem] = []
  ) -> URLRequest? {
    details(of: work)?.url.map { request("\($0.path().dropFirst())/\(name)", query) }
  }

  /// Those who directed or created it first, then the cast, then the rest.
  public static func people(in answer: Data) throws -> [Credit] {
    let answer = try decoder.decode(Workers.self, from: answer)
    let crew = (answer.crew ?? [:]).sorted { $0.key < $1.key }.flatMap(\.value).compactMap(\.value)
    let makers: Set = ["Director", "Creator"]
    let first = crew.filter { !makers.isDisjoint(with: $0.jobs ?? []) }
    var found: [Credit] = []
    var places: [Int: Int] = [:]
    for worker in first + (answer.cast ?? []).compactMap(\.value) + crew {
      let work = (worker.characters ?? worker.jobs ?? []).filter { !$0.isEmpty }
      if let place = places[worker.person.ids.trakt] {
        found[place].work += work.filter { !found[place].work.contains($0) }
      } else {
        places[worker.person.ids.trakt] = found.count
        let person = Person(id: worker.person.ids.trakt, name: worker.person.name)
        found.append(Credit(person: person, work: work))
      }
    }
    return found
  }

  /// Who directed a film, wrote it, filmed it and made its music, or who created a series, and the first in the
  /// cast.
  public static func makers(
    of kind: Work.Kind, in answer: Data, cast count: Int = 3
  ) throws -> [Lead] {
    let workers = try decoder.decode(Workers.self, from: answer)
    let crew = workers.crew ?? [:]
    let cast = (workers.cast ?? []).compactMap(\.value).prefix(count).map {
      Lead(.actor, String($0.person.ids.trakt), $0.person.name)
    }
    let kinds: [Lead.Kind] =
      kind == .film ? [.director, .writer, .cinematographer, .composer] : [.creator]
    let makers = kinds.flatMap { kind in
      guard let (group, jobs) = kind.jobs else { return [Lead]() }
      return (crew[group] ?? []).compactMap(\.value)
        .filter { !jobs.isDisjoint(with: $0.jobs ?? []) }
        .map { Lead(kind, String($0.person.ids.trakt), $0.person.name) }
    }
    return makers + cast
  }

  /// Each title once, with all that the person did on it.
  public static func titles(_ kind: Work.Kind, in answer: Data) throws -> [Listed] {
    let answer = try decoder.decode(Career.self, from: answer)
    let groups =
      [("acting", answer.cast ?? [])] + (answer.crew ?? [:]).sorted { $0.key < $1.key }
    var found: [Listed] = []
    var places: [Work.ID: Int] = [:]
    for (role, entries) in groups {
      for entry in entries {
        guard let title = entry.title else { continue }
        var listed = Listed(title, kind)
        if let place = places[listed.id] {
          if !found[place].roles.contains(role) { found[place].roles.append(role) }
          found[place].jobs.formUnion(entry.jobs)
        } else {
          places[listed.id] = found.count
          listed.roles = [role]
          listed.jobs = Set(entry.jobs)
          found.append(listed)
        }
      }
    }
    return found
  }

  public static func studios(in answer: Data) throws -> [Lead] {
    struct Studio: Decodable {
      struct Numbers: Decodable { let slug: String }
      let name: String
      let ids: Numbers
    }
    return try decoder.decode([Lenient<Studio>].self, from: answer).compactMap(\.value)
      .map { Lead(.studio, $0.ids.slug, $0.name) }
  }

  /// Those with episodes, and what stands outside them last.
  public static func seasons(in answer: Data) throws -> [Season] {
    struct Line: Decodable { let number: Int, episodeCount: Int? }
    let lines = try decoder.decode([Lenient<Line>].self, from: answer).compactMap(\.value)
    let seasons = lines.compactMap { line in
      line.episodeCount.flatMap { $0 > 0 ? Season(number: line.number, episodes: $0) : nil }
    }
    return seasons.sorted {
      ($0.number == 0 ? 1 : 0, $0.number) < ($1.number == 0 ? 1 : 0, $1.number)
    }
  }

  /// One that cannot be read is left out, since there are many others.
  struct Lenient<Value: Decodable>: Decodable {
    let value: Value?
    init(from decoder: any Decoder) { value = try? Value(from: decoder) }
  }

  private struct Workers: Decodable {
    struct Worker: Decodable {
      struct Person: Decodable {
        struct Numbers: Decodable { let trakt: Int }
        let name: String
        let ids: Numbers
      }
      let person: Person
      let characters: [String]?
      let jobs: [String]?
    }
    let cast: [Lenient<Worker>]?
    let crew: [String: [Lenient<Worker>]]?
  }

  private struct Career: Decodable {
    let cast: [Entry]?
    let crew: [String: [Entry]]?
  }
}

extension Lead.Kind {
  /// The jobs themselves and where Trakt has them. An assistant, or who made up the characters, is
  /// in the same group.
  var jobs: (group: String, names: Set<String>)? {
    switch self {
    case .director: ("directing", ["Director"])
    case .creator: ("created by", ["Creator"])
    case .writer: ("writing", ["Screenplay", "Writer"])
    case .cinematographer: ("camera", ["Director of Photography"])
    case .composer: ("sound", ["Original Music Composer"])
    default: nil
    }
  }
}
