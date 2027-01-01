public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// What an address from another service says about which film, series or person it is.
public enum Shared: Equatable, Sendable {
  /// `tt` or `nm` and a number.
  case imdb(String)
  case tmdb(Int, Work.Kind)
  case tmdbPerson(Int)
  /// What it is called in an address at Trakt.
  case trakt(String, Work.Kind)
  case traktPerson(String)
  /// Words that can find several, so there is something to choose from.
  case words(String)
  /// The name of an article at Wikipedia, which can be about anything. It can be private, so it is
  /// words when it is shared.
  case article(String)

  /// If a text is an address, also one that cannot be read. It can say something private, so it is not
  /// searched for. A number at IMDb is one too. Other numbers are words, since "1917" is a title.
  public static func isAddress(_ text: String) -> Bool {
    text.prefixMatch(of: /https?:\/\//.ignoresCase()) != nil || isNumber(text)
  }

  private static func isNumber(_ text: String) -> Bool {
    Trakt.isIMDb(text, "tt") || Trakt.isIMDb(text, "nm")
  }

  /// What ``isAddress(_:)`` is about, whoever put it in the field.
  public init?(typed text: String) {
    if Self.isNumber(text) {
      self = .imdb(text)
    } else {
      guard let shared = URL(string: text).flatMap({ Shared($0) }) else { return nil }
      self = shared
    }
  }

  /// Only reads the address, which is never opened. Nothing when it is not about one title or person.
  public init?(_ address: URL) {
    guard ["http", "https"].contains(address.scheme?.lowercased() ?? ""),
      let host = address.host()?.lowercased()
    else { return nil }
    let path = address.pathComponents.filter { $0 != "/" }
    func isAt(_ site: String) -> Bool { host == site || host.hasSuffix(".\(site)") }
    func part(after name: String) -> String? { path.drop { $0 != name }.dropFirst().first }
    func imdb(_ number: String?, _ kind: String = "tt") -> Shared? {
      number.flatMap { Trakt.isIMDb($0, kind) ? .imdb($0) : nil }
    }
    /// "278" or "278-a-name".
    func number(_ part: String?) -> Int? {
      part?.firstMatch(of: /^([0-9]+)(-|$)/).flatMap { Int($0.1) }
    }
    func tmdb(_ part: String?, _ kind: Work.Kind) -> Shared? {
      number(part).map { .tmdb($0, kind) }
    }
    /// "the film" from "the-film".
    func words(_ part: String?) -> Shared? {
      part.flatMap { Trakt.isSlug($0) ? .words($0.replacing("-", with: " ")) : nil }
    }
    let found: Shared?
    if isAt("imdb.com") {
      found = imdb(part(after: "title")) ?? imdb(part(after: "name"), "nm")
    } else if isAt("themoviedb.org") {
      found =
        tmdb(part(after: "movie"), .film) ?? tmdb(part(after: "tv"), .series)
        ?? number(part(after: "person")).map { .tmdbPerson($0) }
    } else if isAt("trakt.tv") {
      let kinds: [String: Work.Kind] = ["movies": .film, "shows": .series]
      guard let slug = path.dropFirst().first, Trakt.isSlug(slug), !Self.lists.contains(slug)
      else { return nil }
      found =
        path.first == "people"
        ? .traktPerson(slug) : kinds[path.first ?? ""].map { .trakt(slug, $0) }
    } else if isAt("letterboxd.com") {
      found =
        imdb(part(after: "imdb")) ?? tmdb(part(after: "tmdb"), .film)
        ?? words(part(after: "film"))
        ?? (Self.jobs.contains(path.first ?? "") ? words(path.dropFirst().first) : nil)
    } else if isAt("wikipedia.org"), path.first == "wiki" {
      found = Self.words(inArticle: path.dropFirst().joined(separator: "/")).map { .article($0) }
    } else {
      found = nil
    }
    guard let found else { return nil }
    self = found
  }

  /// Asks Trakt for it. ``titles(in:)`` reads the answer.
  public var request: URLRequest {
    let full = URLQueryItem(name: "extended", value: "full")
    switch self {
    case .imdb(let number): return Trakt.request("search/imdb/\(number)", [full])
    case .tmdb(let number, let kind):
      // A film and a series can have the same number there.
      let type = URLQueryItem(name: "type", value: kind == .series ? "show" : "movie")
      return Trakt.request("search/tmdb/\(number)", [type, full])
    case .tmdbPerson(let number):
      return Trakt.request("search/tmdb/\(number)", [URLQueryItem(name: "type", value: "person"), full])
    case .traktPerson(let slug): return Trakt.request("people/\(slug)", [full])
    case .trakt(let slug, let kind):
      return Trakt.request("\(kind == .series ? "shows" : "movies")/\(slug)", [full])
    case .words(let words), .article(let words): return Trakt.search(for: words)
    }
  }

  /// One title, or several to choose from after ``words(_:)`` and ``article(_:)``. An episode gives its series.
  public func titles(in answer: Data) throws -> [Trakt.Listed] {
    if case .traktPerson = self { return [] }
    guard case .trakt(_, let kind) = self else {
      return try Trakt.listed(in: answer).compactMap(\.self)
    }
    let entry = try Trakt.decoder.decode(Trakt.Entry.self, from: answer)
    return entry.title.map { [Trakt.Listed($0, kind)] } ?? []
  }

  /// The person, with the address of their picture.
  public func people(in answer: Data) throws -> (leads: [Lead], portraits: [String: URL?]) {
    if case .trakt = self { return ([], [:]) }
    var answer = answer
    // The page of a person is the person alone, and a search has them in a list.
    if case .traktPerson = self {
      answer = Data(#"[{"person":"#.utf8) + answer + Data("}]".utf8)
    }
    return (try Trakt.leads(in: answer), try Trakt.portraits(in: answer))
  }

  /// What a person at Letterboxd is listed under.
  private static let jobs: Set = [
    "actor", "cinematography", "composer", "director", "producer", "writer",
  ]

  /// Pages at Trakt that stand where the name of a title does.
  private static let lists: Set = [
    "anticipated", "boxoffice", "collected", "favorited", "played", "popular", "recommended",
    "streaming", "trending", "watched",
  ]

  /// "The Film 1994" from `The_Film_(1994_film)`. The year helps the search, and the other words in the
  /// brackets make it find something else. Tried on 2026-12-30.
  private static func words(inArticle name: String) -> String? {
    let name = name.replacing("_", with: " ").trimmingCharacters(in: .whitespaces)
    guard !name.isEmpty, name.utf8.count < 256, name.firstMatch(of: /\p{Cc}/) == nil else {
      return nil
    }
    guard let parts = name.wholeMatch(of: /(.+) \(([^()]*)\)/) else { return name }
    let year = parts.2.firstMatch(of: /[0-9]{4}/).map { " \($0.0)" } ?? ""
    return parts.1 + year
  }
}
