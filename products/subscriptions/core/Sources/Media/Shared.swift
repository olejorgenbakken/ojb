public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// What an address from another service says about which film or series it is.
public enum Shared: Equatable, Sendable {
  /// `tt` and a number.
  case imdb(String)
  case tmdb(Int, Work.Kind)
  /// What it is called in an address at Trakt.
  case trakt(String, Work.Kind)
  /// Words that can find several, so there is something to choose from.
  case words(String)
  /// The name of an article at Wikipedia, which can be about anything. It can be private, so the share sheet
  /// does not send it by itself.
  case article(String)

  /// If a text is an address, also one that cannot be read. It can say something private, so it is not
  /// searched for.
  public static func isAddress(_ text: String) -> Bool {
    text.prefixMatch(of: /https?:\/\//.ignoresCase()) != nil
  }

  /// Only reads the address, which is never opened. Nothing when it is not about one title.
  public init?(_ address: URL) {
    guard ["http", "https"].contains(address.scheme?.lowercased() ?? ""),
      let host = address.host()?.lowercased()
    else { return nil }
    let path = address.pathComponents.filter { $0 != "/" }
    func isAt(_ site: String) -> Bool { host == site || host.hasSuffix(".\(site)") }
    func part(after name: String) -> String? { path.drop { $0 != name }.dropFirst().first }
    func imdb(_ number: String?) -> Shared? {
      number.flatMap { Trakt.isIMDb($0, "tt") ? .imdb($0) : nil }
    }
    /// "278" or "278-a-name".
    func tmdb(_ part: String?, _ kind: Work.Kind) -> Shared? {
      part?.firstMatch(of: /^([0-9]+)(-|$)/).flatMap { Int($0.1) }.map { .tmdb($0, kind) }
    }
    let found: Shared?
    if isAt("imdb.com") {
      found = imdb(part(after: "title"))
    } else if isAt("themoviedb.org") {
      found = tmdb(part(after: "movie"), .film) ?? tmdb(part(after: "tv"), .series)
    } else if isAt("trakt.tv") {
      let kinds: [String: Work.Kind] = ["movies": .film, "shows": .series]
      guard let kind = kinds[path.first ?? ""], let slug = path.dropFirst().first,
        Trakt.isSlug(slug), !Self.lists.contains(slug)
      else { return nil }
      found = .trakt(slug, kind)
    } else if isAt("letterboxd.com") {
      found =
        imdb(part(after: "imdb")) ?? tmdb(part(after: "tmdb"), .film)
        ?? part(after: "film").flatMap {
          Trakt.isSlug($0) ? .words($0.replacing("-", with: " ")) : nil
        }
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
    case .trakt(let slug, let kind):
      return Trakt.request("\(kind == .series ? "shows" : "movies")/\(slug)", [full])
    case .words(let words), .article(let words): return Trakt.search(for: words)
    }
  }

  /// One title, or several to choose from after ``words(_:)`` and ``article(_:)``. An episode gives its series.
  public func titles(in answer: Data) throws -> [Trakt.Listed] {
    guard case .trakt(_, let kind) = self else {
      return try Trakt.listed(in: answer).compactMap(\.self)
    }
    let entry = try Trakt.decoder.decode(Trakt.Entry.self, from: answer)
    return entry.title.map { [Trakt.Listed($0, kind)] } ?? []
  }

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
