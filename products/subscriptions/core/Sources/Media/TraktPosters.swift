public import Foundation

#if canImport(FoundationNetworking)
  public import FoundationNetworking
#endif

/// Trakt gives the address of a picture together with everything else about a title. The app keeps
/// the pictures itself, since Trakt lets nobody show them straight from there:
/// <https://developer.trakt.tv/docs/images>, 2026-12-29.
extension Trakt {
  /// Asks about a film or a series. Nothing when Trakt does not know it.
  public static func details(of work: Work) -> URLRequest? {
    let kind: String
    switch work.kind {
    case .film: kind = "movies"
    case .series: kind = "shows"
    case .game, .artist, .album, .song: return nil
    }
    // It becomes part of an address, and can come from a file one day.
    guard let number = work.numbers[.trakt].flatMap({ Int($0) }) else { return nil }
    return request("\(kind)/\(number)", [URLQueryItem(name: "extended", value: "full")])
  }

  /// Where the poster is, from the answer to ``details(of:)``.
  public static func poster(in answer: Data) throws -> URL? {
    try decoder.decode(Pictures.self, from: answer).poster
  }

  struct Pictures: Decodable {
    struct Addresses: Decodable { let poster: [String]?, fanart: [String]? }
    let images: Addresses?

    var poster: URL? { Self.address(images?.poster) }
    /// A wide one, without the title in it.
    var wide: URL? { Self.address(images?.fanart) }

    /// Trakt leaves out `https://`. Another place than Trakt is not asked.
    private static func address(_ found: [String]?) -> URL? {
      guard let text = found?.first, let url = URL(string: "https://\(text)"),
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
