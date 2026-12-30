public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// Pages about a title or a person outside the app.
extension Trakt {
  public struct Link: Hashable, Identifiable, Sendable {
    public var id: String { name }
    /// The name of the service, or the host of an official page.
    public let name: String
    public let address: URL
  }

  /// Asks about a person, for the links.
  public static func about(_ person: Person) -> URLRequest {
    request("people/\(person.id)", [URLQueryItem(name: "extended", value: "full")])
  }

  /// The pages about a film or a series, from the answer to ``details(of:)``.
  public static func links(_ kind: Work.Kind, in answer: Data) throws -> [Link] {
    let known = try decoder.decode(Known.self, from: answer)
    let imdb = known.ids?.value?.imdb.flatMap { isIMDb($0, "tt") ? $0 : nil }
    // Trakt says no language for titles. 41 of 41 names were on the English one on 2026-12-30.
    return known.links(
      letterboxd: kind == .film
        ? imdb.flatMap { link("Letterboxd", "letterboxd.com", "imdb/\($0)/") } : nil,
      imdb: imdb.map { "title/\($0)/" }, language: "en", at: kind == .series ? "shows" : "movies")
  }

  /// The pages about a person, from the answer to ``about(_:)``.
  public static func links(ofPersonIn answer: Data) throws -> [Link] {
    let known = try decoder.decode(Known.self, from: answer)
    let imdb = known.ids?.value?.imdb.flatMap { isIMDb($0, "nm") ? $0 : nil }
    return known.links(
      letterboxd: nil, imdb: imdb.map { "name/\($0)/" },
      language: known.socialIds?.value?.wikipediaLanguage, at: "people")
  }

  /// `tt` stands before the number of a title, and `nm` before that of a person.
  static func isIMDb(_ text: String, _ kind: String) -> Bool {
    text.hasPrefix(kind) && text.dropFirst(kind.count).wholeMatch(of: /[0-9]{7,10}/) != nil
  }

  /// What a title or a person is called in an address at Trakt.
  static func isSlug(_ text: String) -> Bool { text.wholeMatch(of: /[a-z0-9_\-]+/) != nil }

  private static func link(_ name: String, _ host: String, _ path: String) -> Link? {
    var address = URLComponents()
    address.scheme = "https"
    address.host = host
    address.path = "/\(path)"
    return address.url.map { Link(name: name, address: $0) }
  }

  /// Its own address is the name, so that nobody is told it is something else.
  static func official(_ homepage: String, _ schemes: Set<String>) -> Link? {
    guard let address = URLComponents(string: homepage),
      let scheme = address.scheme?.lowercased(), schemes.contains(scheme),
      address.user == nil, address.password == nil, address.port == nil, let url = address.url,
      let host = address.encodedHost?.lowercased(),
      host.wholeMatch(of: /([a-z0-9\-]+\.)+[a-z][a-z0-9\-]+/) != nil
    else { return nil }
    return Link(name: host.hasPrefix("www.") ? String(host.dropFirst(4)) : host, address: url)
  }

  /// What leads to other pages. Anybody can have written it, so only what has the right form is used.
  private struct Known: Decodable {
    struct Numbers: Decodable { let imdb: String?, slug: String? }
    struct Social: Decodable {
      let wikipedia: String?, wikipediaLanguage: String?, instagram: String?
    }
    let ids: Lenient<Numbers>?
    let socialIds: Lenient<Social>?
    let homepage: Lenient<String>?

    func links(letterboxd: Link?, imdb: String?, language: String?, at kind: String) -> [Link] {
      [
        letterboxd, wikipedia(language), imdb.flatMap { link("IMDb", "www.imdb.com", $0) },
        homepage?.value.flatMap { official($0, ["https"]) }, instagram,
        ids?.value?.slug.flatMap { isSlug($0) ? link("Trakt", "trakt.tv", "\(kind)/\($0)") : nil },
      ].compactMap(\.self)
    }

    private func wikipedia(_ language: String?) -> Link? {
      guard let language, language.wholeMatch(of: /[a-z]{2,12}(-[a-z]{2,12})?/) != nil,
        let article = socialIds?.value?.wikipedia, article.utf8.count < 256,
        // What no article can have in its name.
        article.firstMatch(of: /[#<>\[\]{}|\p{Cc}]/) == nil,
        !article.split(separator: "/", omittingEmptySubsequences: false)
          .contains(where: { ["", ".", ".."].contains($0) })
      else { return nil }
      return link("Wikipedia", "\(language).wikipedia.org", "wiki/\(article)")
    }

    private var instagram: Link? {
      guard let name = socialIds?.value?.instagram, name.count <= 30,
        name.wholeMatch(of: /[A-Za-z0-9_]+(\.[A-Za-z0-9_]+)*/) != nil
      else { return nil }
      return link("Instagram", "www.instagram.com", "\(name)/")
    }

  }
}
