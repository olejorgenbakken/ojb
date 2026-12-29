public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// Trakt gives the address of a picture together with everything else about a title. The app keeps
/// the pictures itself, since Trakt lets nobody show them straight from there:
/// <https://developer.trakt.tv/docs/images>, 2026-12-29.
extension Trakt {
  /// Asks about a film or a series, without a sign-in. Nothing when Trakt does not know it.
  public static func details(of work: Work) -> URLRequest? {
    let kind: String
    switch work.kind {
    case .film: kind = "movies"
    case .series: kind = "shows"
    case .episode, .game, .artist, .album, .song: return nil
    }
    // It becomes part of an address, and can come from a file one day.
    guard let number = work.numbers[.trakt].flatMap({ Int($0) }) else { return nil }
    return request("\(kind)/\(number)", [URLQueryItem(name: "extended", value: "full")])
  }

  /// Where the poster is, from the answer to ``details(of:)``.
  public static func poster(in answer: Data) throws -> URL? {
    try decoder.decode(Pictures.self, from: answer).poster
  }

  /// Where the posters are of what a search found.
  public static func posters(in answer: Data) throws -> [Work.ID: URL] {
    struct Found: Decodable {
      let movie: Pictures?, show: Pictures?
    }
    let found = try decoder.decode([Found].self, from: answer)
    let lines = try decoder.decode([Line].self, from: answer)
    return zip(lines, found).reduce(into: [:]) { posters, one in
      guard let work = one.0.item?.works()?.last else { return }
      posters[work.id] = one.1.movie?.poster ?? one.1.show?.poster
    }
  }

  private struct Pictures: Decodable {
    struct Addresses: Decodable { let poster: [String]? }
    let images: Addresses?

    /// Trakt leaves out `https://`. Another place than Trakt is not asked.
    var poster: URL? {
      guard let text = images?.poster?.first, let url = URL(string: "https://\(text)"),
        url.host()?.hasSuffix(".trakt.tv") == true
      else { return nil }
      return url
    }

    init(from decoder: any Decoder) throws {
      images = try? decoder.container(keyedBy: Key.self).decode(Addresses.self, forKey: .images)
    }

    enum Key: CodingKey { case images }
  }
}
