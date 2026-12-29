import Foundation

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

/// Asks Trakt about films and series, without a sign-in.
///
/// The addresses and answers are from <https://developer.trakt.tv/openapi.json>, 2026-12-28.
public enum Trakt {
  /// Public by design: it is the same in every copy of the app. There is no secret beside it.
  static let clientID = "USM_JoGj3zTkxuSPMrBR4pPoND-wyy5O3JYbumhuDwU"

  /// Trakt writes `watched_at` where Swift has `watchedAt`.
  static var decoder: JSONDecoder {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return decoder
  }

  static func request(_ path: String, _ query: [URLQueryItem]) -> URLRequest {
    var address = URLComponents(string: "https://api.trakt.tv/\(path)")!
    if !query.isEmpty { address.queryItems = query }
    // A plus is a space to many servers, and Foundation lets it stand.
    address.percentEncodedQuery = address.percentEncodedQuery?.replacing("+", with: "%2B")
    var request = URLRequest(url: address.url!)
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("2", forHTTPHeaderField: "trakt-api-version")
    request.setValue(clientID, forHTTPHeaderField: "trakt-api-key")
    return request
  }

  struct Media: Decodable {
    // The number from TMDB is there too. It may not be saved, so it is not read.
    struct Numbers: Decodable {
      let trakt: Int
      let imdb: String?
    }
    let title: String?
    let year: Int?
    let ids: Numbers
  }
}

extension Work {
  init(_ media: Trakt.Media, kind: Kind) {
    var numbers: [Service: String] = [.trakt: String(media.ids.trakt)]
    if let imdb = media.ids.imdb, !imdb.isEmpty { numbers[.imdb] = imdb }
    self.init(
      id: "trakt \(kind.rawValue) \(media.ids.trakt)", kind: kind, title: media.title,
      year: media.year, numbers: numbers)
  }
}
